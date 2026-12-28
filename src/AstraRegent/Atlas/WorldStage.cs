using Godot;
using System.IO.Compression;
using System.Runtime.InteropServices;
using GDArray=Godot.Collections.Array;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class Chart
    {
        // The three scenes are evaluated at render time. Only the noise lattice,
        // vertex attributes and triangle indices ship as binary data.
        static System.IO.Stream WorldFile(string name)=>typeof(MoonInterface).Assembly.GetManifestResourceStream(
            "AstraRegent.Atlas."+name)??throw new InvalidDataException("Missing sky resource "+name);
        static string TextFile(string name){
            using var f=WorldFile(name);
            using var reader=new StreamReader(f);
            return reader.ReadToEnd();
        }
        static ImageTexture? lattice;
        static ImageTexture NoiseField(){
            if(GodotObject.IsInstanceValid(lattice))return lattice!;
            using var f=WorldFile("World.Noise.bin");
            byte[] bytes=new byte[256*256*4];f.ReadExactly(bytes);
            using var image=Image.CreateFromData(256,256,false,Image.Format.Rgba8,bytes);
            return lattice=ImageTexture.CreateFromImage(image);
        }
        sealed record Surface(Vector3[] Positions,Vector3[] Normals,Vector2[] BoneXY,Vector2[] BoneZS,Color[] Paint,int[] Indices);
        static Surface DecodeBody(){
            using var file=WorldFile("World.Tianlong.bin");
            using var gzip=new GZipStream(file,CompressionMode.Decompress);
            using var reader=new BinaryReader(gzip);
            if(reader.ReadUInt32()!=0x32304c54)throw new InvalidDataException("Mesh version");
            int size=reader.ReadInt32(),count=reader.ReadInt32();
            if(size is <1 or >500000||count is <3 or >3000000||count%3!=0)throw new InvalidDataException("Mesh dimensions");
            var surface=new Surface(new Vector3[size],new Vector3[size],new Vector2[size],new Vector2[size],new Color[size],new int[count]);
            // Block reads keep the transient buffer small on first open.
            var block=new float[1024*14];
            for(int at=0;at<size;at+=1024){
                int n=Math.Min(1024,size-at);
                gzip.ReadExactly(MemoryMarshal.AsBytes(block.AsSpan(0,n*14)));
                for(int i=0;i<n;i++){
                    int index=at+i,k=14*i;
                    surface.Positions[index]=new(block[k],block[k+1],block[k+2]);
                    surface.Normals[index]=new(block[k+3],block[k+4],block[k+5]);
                    surface.BoneXY[index]=new(block[k+6],block[k+7]);
                    // The continuous spine coordinate and material ID share a
                    // float; use all eight bits of vertex alpha for strand flex.
                    float code=block[k+13]*8,part=MathF.Floor(code);
                    surface.BoneZS[index]=new(block[k+8],block[k+9]+2*part);
                    surface.Paint[index]=new(block[k+10],block[k+11],block[k+12],(code-part)/.875f);
                }
            }
            gzip.ReadExactly(MemoryMarshal.AsBytes(surface.Indices.AsSpan()));
            if(gzip.ReadByte()!=-1||surface.Indices.Any(i=>i<0||i>=size))throw new InvalidDataException("Mesh indices");
            return surface;
        }
        static Task<Surface>? loading;
        static ArrayMesh? tianlong;
        static void PrepareBody(){
            if(!GodotObject.IsInstanceValid(tianlong))loading??=Task.Run(DecodeBody);
        }
        static bool CreateBody(){
            if(GodotObject.IsInstanceValid(tianlong))return true;
            PrepareBody();
            if(loading?.IsCompleted!=true)return false;
            var data=loading.GetAwaiter().GetResult();
            using var arrays=new GDArray();
            arrays.Resize((int)Mesh.ArrayType.Max);
            arrays[(int)Mesh.ArrayType.Vertex]=data.Positions;
            arrays[(int)Mesh.ArrayType.Normal]=data.Normals;
            arrays[(int)Mesh.ArrayType.TexUV]=data.BoneXY;
            arrays[(int)Mesh.ArrayType.TexUV2]=data.BoneZS;
            arrays[(int)Mesh.ArrayType.Color]=data.Paint;
            arrays[(int)Mesh.ArrayType.Index]=data.Indices;
            var mesh=new ArrayMesh();
            mesh.AddSurfaceFromArrays(Mesh.PrimitiveType.Triangles,arrays);
            if(mesh.GetSurfaceCount()!=1)throw new InvalidDataException("Missing sky mesh");
            loading=null;tianlong=mesh;
            return true;
        }
        SubViewport? stage;
        ShaderMaterial? scales;
        int skyIndex=-1,quality=-1;
        static string WorldCode(string name){
            string Module(string file)=>TextFile("World."+file+".glsl");
            string kernel=name switch{
                "SkyDragon"=>Module("Swim")+"\n"+Module("Pearl"),
                "Gossamer" or "Summit"=>"",
                "Dragon"=>Module("Space")+"\n"+Module(name),
                _=>Module("Space")+"\n"+Module("Moon")+"\n"+Module(name)
            };
            var header=name is "SkyDragon" or "Gossamer" or "Summit"?name:"CloudSea";
            return TextFile(header+".gdshader").Replace("// WORLD_MATH",kernel);
        }
        void ReleaseSky(){
            if(GodotObject.IsInstanceValid(sea)&&sea.Material==weather)sea.Material=null;
            if(GodotObject.IsInstanceValid(stage)){
                stage!.RenderTargetUpdateMode=SubViewport.UpdateMode.Disabled;
                if(!stage.IsQueuedForDeletion()){
                    if(!stopped&&Live(stage)&&stage.GetParent()==sea)sea.RemoveChild(stage);
                    stage.QueueFree();
                }
            }
            scales=null;stage=null;weather=null;skyIndex=quality=-1;
        }
        // Limit the offscreen buffer to the pixels that the 16:9 picture
        // covers. Leave filtering, lens, camera, mesh and MSAA unchanged.
        Vector2I StageSize(int level){
            var size=source.Root.Size;
            int blocks=Math.Clamp(Math.Min((size.X+15)/16,(size.Y+8)/9),60,level>1?120:80);
            return new(16*blocks,9*blocks);
        }
        bool resized,prepared;
        void WindowChanged()=>resized=true;
        void PrepareSky(){
            if(prepared||Soft||run==null||run.CurrentActIndex!=0)return;
            try{
                // Only mesh upload here. Creating a viewport would keep
                // render targets alive while the map is closed.
                if(!CreateBody())return;
                prepared=true;
                if(RunTextures.Trace)GD.Print("PERF sky mesh ready at "+Time.GetTicksMsec());
            }catch(Exception e){
                prepared=true;still=true;
                GD.Print("UI56 map still backdrop "+e.Message);
            }
        }
        bool MountSky(int act,int level){
            if(weather!=null&&skyIndex==act){
                if(quality!=level||resized){
                    resized=false;
                    // Keep the same camera and texture when changing quality.
                    // Replacing a named child while the old viewport is queued
                    // for deletion would let the engine rename its successor.
                    if(stage!=null){
                        stage.Size=StageSize(level);
                        stage.Msaa3D=level>1?Viewport.Msaa.Msaa4X:Viewport.Msaa.Msaa2X;
                    }
                    weather.SetShaderParameter("detail_level",(float)level);
                    quality=level;
                }
                return true;
            }
            ReleaseSky();
            if(act==0&&!CreateBody())return false;
            string key=act==0?"Dragon":act==1?"Ring":"Sun";
            weather=new ShaderMaterial{Shader=Program(key)};
            weather.SetShaderParameter("chapter",act);
            weather.SetShaderParameter("detail_level",(float)level);
            weather.SetShaderParameter("turbulence",NoiseField());
            if(act==0){
                scales=new ShaderMaterial{Shader=Program("SkyDragon")};
                stage=new SubViewport{Name="AstraTianlong",OwnWorld3D=true,TransparentBg=true,GuiDisableInput=true,
                    Size=StageSize(level),
                    RenderTargetUpdateMode=SubViewport.UpdateMode.Disabled,
                    Msaa3D=level>1?Viewport.Msaa.Msaa4X:Viewport.Msaa.Msaa2X};
                sea.AddChild(stage);
                var lens=new Camera3D{Name="CelestialCamera",Position=new(0,0,1100),Projection=Camera3D.ProjectionType.Orthogonal,
                    Size=540,Near=1,Far=3000};
                stage.AddChild(lens);lens.Current=true;
                var body=new MeshInstance3D{Name="Tianlong",Mesh=tianlong,MaterialOverride=scales,
                    ExtraCullMargin=80,CastShadow=GeometryInstance3D.ShadowCastingSetting.Off};
                stage.AddChild(body);
                weather.SetShaderParameter("body",stage.GetTexture());
                stage.RenderTargetUpdateMode=SubViewport.UpdateMode.Once;
            }
            skyIndex=act;quality=level;resized=false;
            sea.Material=weather;sea.QueueRedraw();
            return true;
        }
    }
}

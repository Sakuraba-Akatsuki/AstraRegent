using System.Runtime.InteropServices;
using Godot;
using static System.MathF;

namespace AstraRegent;

// Bilinear evaluation of the five regular grids and the per-mesh keys.
// Texture coordinates, bindings and knot order use the original rig's pixel convention.
internal sealed class MeridianRig : IDisposable
{
    internal static Stream Data(string id)=>typeof(MeridianRig).Assembly.GetManifestResourceStream(id) ?? throw new InvalidDataException(id);
    internal static Image Decode(string id,Godot.Bitmap? mask=null){
        using var file=Data(id);
        var b=System.Buffers.ArrayPool<byte>.Shared.Rent(checked((int)file.Length));
        var img=new Image();
        try{
            var data=b.AsSpan(0,(int)file.Length);
            file.ReadExactly(data);
            if(img.LoadPngFromBuffer(data)!=Error.Ok)throw new InvalidDataException(id);
            if(mask!=null){mask.CreateFromImageAlpha(img,.16f);img.FixAlphaEdges();}
            if(img.GenerateMipmaps()!=Error.Ok)throw new InvalidDataException("Mipmap "+id);
            return img;
        }catch{img.Dispose();throw;}
        finally{System.Buffers.ArrayPool<byte>.Shared.Return(b);}
    }
    sealed class Field
    {
        readonly (string id,float[] keys)[] params_;
        readonly Vector2[][] data;
        readonly float[] op;
        internal float opacity;
        internal Vector2[] points;
        internal readonly Vector2[] uvs=[];
        internal readonly int[] triangles=[];
        internal readonly int rows,cols;
        internal readonly string name;
        public Field(BinaryReader r,bool grid) {
            if(grid){rows=r.ReadInt32();cols=r.ReadInt32();name="grid";}
            else name=r.ReadString();
            params_=new (string,float[])[r.ReadInt32()];
            for(int i=0;i<params_.Length;i++){
                var id=r.ReadString();
                float[] k=new float[r.ReadInt32()];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(k.AsSpan()));
                params_[i]=(id,k);
            }
            int n=r.ReadInt32(),m=r.ReadInt32();
            data=new Vector2[n][];points=new Vector2[m];
            for(int i=0;i<n;i++){data[i]=new Vector2[m];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(data[i].AsSpan()));}
            op=new float[n];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(op.AsSpan()));
            if(!grid){
                uvs=new Vector2[m];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(uvs.AsSpan()));
                triangles=new int[r.ReadInt32()];r.BaseStream.ReadExactly(MemoryMarshal.AsBytes(triangles.AsSpan()));
            }
        }
        public void Solve(Dictionary<string,float> p,Field? parent){
            Span<int> indices=stackalloc int[8];
            Span<float> factors=stackalloc float[8];
            indices[0]=0;factors[0]=1;
            int total=1,stride=1;
            foreach(var (id,ks) in params_){
                float u=p.GetValueOrDefault(id,0);
                int a=0;while(a<ks.Length-2 && u>ks[a+1])a++;
                float f=Math.Clamp((u-ks[a])/(ks[a+1]-ks[a]),0,1);
                for(int j=0;j<total;j++){
                    indices[j]+=stride*a;
                    indices[j+total]=indices[j]+stride;
                    factors[j+total]=factors[j]*f;factors[j]*=1-f;
                }
                total*=2;stride*=ks.Length;
            }
            opacity=0;
            for(int i=0;i<total;i++) opacity+=factors[i]*op[indices[i]];
            if(opacity<.001f)return;
            Array.Clear(points);
            for(int j=0;j<total;j++){
                var w=factors[j]; if(w<.000001f)continue;
                Vector2[] a=data[indices[j]];
                for(int i=0;i<points.Length;i++)points[i]+=a[i]*w;
            }
            if(parent==null){
                for(int i=0;i<points.Length;i++)points[i]=points[i]*1024f+new Vector2(512,768);
            }else{
                int w=parent.cols,h=parent.rows;
                var a=parent.points;
                for(int i=0;i<points.Length;i++){
                    float x=points[i].X*w,y=points[i].Y*h;
                    int ix=Math.Clamp((int)x,0,w-1),iy=Math.Clamp((int)y,0,h-1);
                    int pos=ix+iy*(w+1),down=pos+w+1;
                    Vector2 lo=a[pos].Lerp(a[pos+1],x-ix),hi=a[down].Lerp(a[down+1],x-ix);
                    points[i]=lo.Lerp(hi,y-iy);
                }
            }
        }
    }
    readonly Field[] grids,art;
    ImageTexture? atlas;
    Image? pixels;
    readonly Godot.Bitmap alpha=new();
    internal Vector3 SpeechWeights {
        get {
            Vector3 weights=Vector3.Zero;
            foreach(var f in art){
                if(f.name=="MeshSpeakA")weights.X=f.opacity;
                if(f.name=="MeshSpeakB")weights.Y=f.opacity;
                if(f.name=="MeshSpeakC")weights.Z=f.opacity;
            }
            return weights;
        }
    }
    public void Dispose(){pixels?.Dispose();atlas?.Dispose();alpha.Dispose();}
    readonly Color[] colors=[Colors.White];
    internal Vector2 StarPoint;
    internal Vector2 StarAxis;
    // Capture the crossing of the crystal facets in atlas space, then use
    // the same barycentric weights on every deformed pose. No first-frame
    // estimate from the arm's position or a nearby mesh vertex.
    readonly record struct Pin(int A,int B,int C,float U,float V){
        internal Vector2 At(Vector2[] vertices)=>vertices[A]*(1-U-V)+vertices[B]*U+vertices[C]*V;
        internal static Pin FromUv(Field f,Vector2 p){
            for(int i=0;i<f.triangles.Length;i+=3){
                int a=f.triangles[i],b=f.triangles[i+1],c=f.triangles[i+2];
                var ab=(f.uvs[b]-f.uvs[a])*2048;
                var ac=(f.uvs[c]-f.uvs[a])*2048;
                var ap=p-f.uvs[a]*2048;
                var det=ab.Cross(ac);
                if(MathF.Abs(det)<.001f)continue;
                float u=ap.Cross(ac)/det,v=ab.Cross(ap)/det;
                if(u>=-.0001f&&v>=-.0001f&&u+v<=1.0001f)return new Pin(a,b,c,u,v);
            }
            throw new InvalidDataException("Prism anchor outside atlas mesh");
        }
    }
    readonly Field prism,sphere,palm;
    readonly (Field mesh,int[] vertices)[] silhouette;
    internal float PalmTop,OrbBottom,OrbTop;
    readonly Pin centerPin,rightPin;
    public MeridianRig(){
        using var r=new BinaryReader(Data("Rig"));
        if(new string(r.ReadChars(4))!="AA01")throw new InvalidDataException();
        grids=new Field[r.ReadInt32()];
        for(int i=0;i<grids.Length;i++)grids[i]=new Field(r,true);
        art=new Field[r.ReadInt32()];
        for(int i=0;i<art.Length;i++)art[i]=new Field(r,false);
        if(r.BaseStream.Position!=r.BaseStream.Length)throw new InvalidDataException("Unexpected data");
        prism=art.Single(f=>f.name=="MeshPrism");
        sphere=art.Single(f=>f.name=="MeshSphere");
        palm=art.Single(f=>f.name=="MeshLiftPalm");
        centerPin=Pin.FromUv(prism,new(1974.5f,46.25f));
        rightPin=Pin.FromUv(prism,new(1990.5f,46.25f));
        pixels=Decode("Atlas",alpha);
        // Store opaque vertices once. They move with the source meshes, so
        // even a displaced curl can bound the width of the hovering plane.
        var maskSize=alpha.GetSize();
        var blockers=new List<(Field,int[])>();
        foreach(var part in art){
            if(part==sphere||part==prism||part==palm)continue;
            var ids=new List<int>();
            for(int j=0;j<part.uvs.Length;j++){
                var uv=part.uvs[j];
                if(alpha.GetBit(Math.Clamp((int)(uv.X*maskSize.X),0,maskSize.X-1),
                                Math.Clamp((int)(uv.Y*maskSize.Y),0,maskSize.Y-1)))ids.Add(j);
            }
            blockers.Add((part,ids.ToArray()));
        }
        silhouette=blockers.ToArray();
    }
    internal void Upload(){
        if(atlas!=null)return;
        atlas=ImageTexture.CreateFromImage(pixels!);
        pixels!.Dispose();pixels=null;
    }
    // Transform a click on the current deformed triangle back to the atlas.
    // Transparent areas between the cape, wing tips and tail remain inactive.
    internal string? Pick(Vector2 p){
        var size=alpha.GetSize();
        for(int n=art.Length-1;n>=0;--n){
            var f=art[n];
            if(f.opacity<.08f)continue;
            var q=f.points;
            var tris=f.triangles;
            for(int i=0;i<tris.Length;i+=3){
                int a=tris[i],b=tris[i+1],c=tris[i+2];
                var A=q[a];var B=q[b];var C=q[c];
                if(p.X<MathF.Min(A.X,MathF.Min(B.X,C.X))||p.X>MathF.Max(A.X,MathF.Max(B.X,C.X))||
                   p.Y<MathF.Min(A.Y,MathF.Min(B.Y,C.Y))||p.Y>MathF.Max(A.Y,MathF.Max(B.Y,C.Y)))continue;
                var e=B-A;var h=C-A;var delta=p-A;
                float area=e.Cross(h);
                if(MathF.Abs(area)<.0001f)continue;
                var u=delta.Cross(h)/area;var v=e.Cross(delta)/area;
                if(u<-.0001f||v<-.0001f||u+v>1.0001f)continue;
                var uv=f.uvs[a]*(1-u-v)+f.uvs[b]*u+f.uvs[c]*v;
                if(alpha.GetBit(Math.Clamp((int)(uv.X*size.X),0,size.X-1),Math.Clamp((int)(uv.Y*size.Y),0,size.Y-1))){
                    return f.name;
                }
            }
        }
        return null;
    }
    internal void Solve(Dictionary<string,float> p,float rise){
        Field? g=null;
        foreach(var field in grids){field.Solve(p,g);g=field;}
        foreach(var a in art)a.Solve(p,g);
        // All four bounds come from the deformed meshes. Include even the
        // transparent border vertices for a conservative clearance test.
        PalmTop=float.MaxValue;
        foreach(var v in palm.points)PalmTop=Min(PalmTop,v.Y);
        OrbTop=float.MaxValue;OrbBottom=float.MinValue;
        foreach(var v in sphere.points){OrbTop=Min(OrbTop,v.Y);OrbBottom=Max(OrbBottom,v.Y);}
        float climb=Min(154f,Max(0,OrbTop-16));
        var offset=new Vector2(-82*rise,-climb*rise);
        for(int i=0;i<sphere.points.Length;i++)sphere.points[i]+=offset;
        for(int i=0;i<prism.points.Length;i++)prism.points[i]+=offset;
        OrbBottom+=offset.Y;OrbTop+=offset.Y;
        StarPoint=centerPin.At(prism.points);
        StarAxis=(rightPin.At(prism.points)-StarPoint).Normalized();
    }
    internal float FitHalfWidth(Vector2 center,float width,float height){
        if(height<1||width<1)return 0;
        // A screen-space ellipse encloses the projected outline, including
        // the slight tilt at the far side. Leave a margin for mesh spacing.
        float h=height+7;
        foreach(var (part,ids) in silhouette){
            if(part.opacity<.05f)continue;
            var pts=part.points;
            foreach(int i in ids){
                var p=pts[i]-center;
                if(Abs(p.Y)>=h||Abs(p.X)>=width+12)continue;
                float y=p.Y/h;
                float span=Sqrt(Max(.00001f,1-y*y));
                width=Min(width,Max(0,Abs(p.X)-12)/span);
            }
        }
        return width;
    }
    // Only used by the separate local capture probe. The actual scene is
    // composited under the character's alpha regardless of this measurement.
    internal int CountForegroundSamples(Vector2 midpoint,Vector2 extents){
        int n=0;
        var size=alpha.GetSize();
        foreach(var f in art){
            if(f.opacity<.05f)continue;
            for(int i=0;i<f.points.Length;i++){
                var d=f.points[i]-midpoint;
                if(Abs(d.X)>extents.X||Abs(d.Y)>extents.Y)continue;
                var q=d/extents;
                if(q.LengthSquared()>.937f*.937f)continue;
                var uv=f.uvs[i];
                if(alpha.GetBit(Math.Clamp((int)(uv.X*size.X),0,size.X-1),Math.Clamp((int)(uv.Y*size.Y),0,size.Y-1)))n++;
            }
        }
        return n;
    }
    internal void Paint(Rid item){
        var tex=atlas!.GetRid();
        foreach(var a in art){
            if(a.opacity<.001f)continue;
            // The vertex shader reads the red channel as a material tag and
            // restores white before sampling the unmodified illustration.
            float material=a.name switch{
                "MeshPrism"=>.02f,"MeshSphere"=>.25f,"MeshLiftPalm" or "MeshLiftSleeve"=>.50f,
                "MeshMane" or "MeshCurl" or "MeshWingL"=>.75f,_=>1f
            };
            colors[0]=new Color(material,1,1,a.opacity);
            RenderingServer.CanvasItemAddTriangleArray(item,a.triangles,a.points,colors,a.uvs,null,null,tex);
        }
    }
}

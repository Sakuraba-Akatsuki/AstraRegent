using Godot;
using System.Threading.Tasks;
namespace AstraRegent;
internal static partial class MoonInterface
{
    // Decode only private CPU-side images in the worker. A texture is
    // uploaded and retained on the render-facing thread when it is needed.
    // The previews never replace or mutate the normal travel textures.
    static class StudioCache
    {
        static readonly Dictionary<string,Task<Image>> pending=new();
        static readonly Dictionary<string,ImageTexture> resident=new();
        static readonly string[] plates={"astral-b","harbor","landing","glade","vault","folio"};
        static readonly Rect2[] windows={new(.555f,.015f,.445f,.299f),new(.03f,.235f,.932f,.61f),
            new(.018f,.095f,.966f,.336f),new(0,.072f,.991f,.653f),new(.184f,.189f,.68f,.516f),
            new(.593f,.012f,.377f,.236f)};
        static Image Decode(string source,Rect2? portion,int width,int height){
            var im=FrontStills.Read(source);
            try{
                if(im.GetFormat()!=Image.Format.Rgba8)im.Convert(Image.Format.Rgba8);
                if(!portion.HasValue)return im;
                var box=portion.Value;
                var size=(Vector2)im.GetSize();
                var rect=new Rect2I((Vector2I)(box.Position*size),(Vector2I)(box.Size*size));
                var view=im.GetRegion(rect);
                try{view.Resize(width,height,Image.Interpolation.Bilinear);return view;}
                catch{view.Dispose();throw;}
            }catch{if(!portion.HasValue)im.Dispose();throw;}
            finally{if(portion.HasValue)im.Dispose();}
        }
        static void Queue(string key,Rect2? area,int w=0,int h=0){
            if(!pending.ContainsKey(key)&&!resident.ContainsKey(key))
                pending[key]=FrontStills.Run(()=>Decode(key,area,w,h));
        }
        internal static void Warm(){
            Queue("atelier",null);
            Queue("tokens",new Rect2(0,0,1,1),887,444);
            Queue("insignia",new Rect2(0,0,1,1),887,444);
        }
        internal static void Cards(){
            for(int i=0;i<plates.Length;i++)Queue(plates[i],windows[i],660,250);
        }
        internal static void Clear(){
            foreach(var task in pending.Values)FrontStills.Discard(task);
            pending.Clear();resident.Clear();
        }
        internal static Texture2D Get(string key){
            if(resident.TryGetValue(key,out var cached)&&GodotObject.IsInstanceValid(cached))return cached;
            resident.Remove(key);
            if(!pending.ContainsKey(key)){
                if(Array.IndexOf(plates,key)>=0)Cards();else Warm();
            }
            var ready=pending[key];pending.Remove(key);
            using var bmp=ready.GetAwaiter().GetResult();
            return resident[key]=ImageTexture.CreateFromImage(bmp);
        }
        internal static Texture2D Card(int index)=>Get(plates[index]);
        internal static void Symbol(Control c,int code,Vector2 p,Color tint){
            var atlas=Get(code>=8?"insignia":"tokens");
            var region=code>=8?ToolCrops[code-8]:CharmCrops[code];
            Vector2 scale=atlas.GetSize()/new Vector2(1774,887);
            var fit=region.Size*(66f/Math.Max(region.Size.X,region.Size.Y));
            c.DrawTextureRectRegion(atlas,new Rect2(p-fit/2,fit),
                new Rect2(region.Position*scale,region.Size*scale),tint);
        }
    }
}

using Godot;
namespace AstraRegent;
internal static partial class MoonInterface
{
    // Each worker owns its CPU Image until the render thread takes delivery.
    // The game tree, PCK reads, shared caches and texture uploads stay on main.
    sealed partial class Arrival
    {
        static bool shadersReady;
        Control? swatches;
        int primed;
        void PrepareGlass(){
            // On D3D12 the first draw can compile an entire canvas pipeline.
            // Draw tiny swatches behind the opaque opening still, before the
            // first camera tick. These use only the mod's own shared shaders.
            if(shadersReady)return;
            if(swatches!=null){
                if(++primed>=3){swatches.QueueFree();swatches=null;shadersReady=true;}
                return;
            }
            swatches=new Control{Name="AstraWarmGlass",MouseFilter=Control.MouseFilterEnum.Ignore,
                Size=new(24,8),Position=new(34,34),ShowBehindParent=true};
            still.AddChild(swatches);
            void Prime(ShaderMaterial mat,int index){
                swatches.AddChild(new ColorRect{Material=mat,Size=new(3,3),Position=new(4*index,0),
                    MouseFilter=Control.MouseFilterEnum.Ignore,FocusMode=Control.FocusModeEnum.None});
            }
            try{
                var gate=LensMaterial(ref portalFrame,PortalShader);
                gate.SetShaderParameter("extent",new Vector2(330,560));Prime(gate,0);
                var hinge=new ShaderMaterial{Shader=HingeFinish()};
                hinge.SetShaderParameter("socket_pose",new Vector4(1,1,1,1));Prime(hinge,1);
                var lens=LensMaterial(ref skyGlass,SkyShader);
                lens.SetShaderParameter("pulse",new Vector4(0,0,1,0));Prime(lens,2);
                var veil=LensMaterial(ref phaseGlass,CoverShader);
                veil.SetShaderParameter("frame_rect",new Vector4(1920,1080,0,0));Prime(veil,3);
                Prime(LensMaterial(ref shadeGlass,DeskShader),4);
                Prime(LensMaterial(ref faceGlass,PortraitMask),5);
            }catch(Exception e){GD.Print("UI56 stage preparation "+e.Message);}
        }
    }
    static class FrontStills
    {
        const string Lobby="orbit-01";
        static readonly Dictionary<string,Task<Image>> waiting=new();
        static readonly Queue<string> order=new();
        // The managed array only lives for the synchronous native buffer read.
        // A worker owns its Image, and never touches controls or a device.
        internal static Image Read(string key,byte[]? webp=null){
            var im=new Image();
            try{
                Error status;
                if(webp==null){
                    using var input=typeof(MoonInterface).Assembly.GetManifestResourceStream("AstraRegent.Astral."+key+".png")
                        ??throw new InvalidOperationException("Missing image "+key);
                    int length=checked((int)input.Length);
                    var pool=System.Buffers.ArrayPool<byte>.Shared;
                    var data=pool.Rent(length);
                    try{
                        var source=data.AsSpan(0,length);
                        input.ReadExactly(source);
                        status=im.LoadPngFromBuffer(source);
                    }finally{pool.Return(data);}
                }else status=im.LoadWebpFromBuffer(webp);
                if(status!=Error.Ok)throw new InvalidOperationException("Image "+key);
                return im;
            }catch{im.Dispose();throw;}
        }
        static Image Decode(string key,byte[]? webp=null){
            var im=Read(key,webp);
            try{
                if(im.GenerateMipmaps()!=Error.Ok)throw new InvalidOperationException("Mipmap "+key);
                return im;
            }catch{im.Dispose();throw;}
        }
        static readonly Task[] lanes={Task.CompletedTask,Task.CompletedTask};
        static int lane;
        static void Prepare(string key,byte[]? packed=null){
            if(art.ContainsKey(key)||waiting.ContainsKey(key))return;
            var task=Run(()=>Decode(key,packed));
            waiting.Add(key,task);order.Enqueue(key);
        }
        internal static Task<Image> Run(Func<Image> decode){
            int i=lane++&1;
            var job=lanes[i].ContinueWith(_=>decode(),CancellationToken.None,TaskContinuationOptions.None,TaskScheduler.Default);
            lanes[i]=job;
            return job;
        }
        public static void Schedule(string[] keys){
            foreach(var key in keys)Prepare(key);
        }
        public static void Forget(string[] keys){
            foreach(var key in keys){
                art.Remove(key);
                if(waiting.Remove(key,out var task))Discard(task);
            }
            Trim();
        }
        internal static void Discard(Task<Image> work){
            _=work.ContinueWith(t=>{
                if(t.IsCompletedSuccessfully)t.Result.Dispose();
                else if(t.IsFaulted)_=t.Exception;
            },CancellationToken.None,TaskContinuationOptions.ExecuteSynchronously,TaskScheduler.Default);
        }
        static void Trim(){
            if(waiting.Count==0)order.Clear();
            else if(order.Count>waiting.Count){
                int left=order.Count;
                while(left-->0){var key=order.Dequeue();if(waiting.ContainsKey(key))order.Enqueue(key);}
            }
            for(int i=0;i<lanes.Length;i++)if(lanes[i].IsCompleted)lanes[i]=Task.CompletedTask;
        }
        // CPU-only jobs for the three stills that the title consumes together.
        // FileAccess stays on the main thread, and GPU upload stays with the owner.
        static readonly Dictionary<string,Task<Image>> titleFrames=new();
        internal static void PrepareArrival(){
            try{
                foreach(var frameName in new[]{"first","last","close"}){
                    if(titleFrames.ContainsKey(frameName))continue;
                    var path=EntryPath+frameName+".webp";
                    if(!Godot.FileAccess.FileExists(path))continue;
                    byte[] packed=Godot.FileAccess.GetFileAsBytes(path);
                    if(packed.Length>=32)titleFrames[frameName]=Run(()=>Read(frameName,packed));
                }
                Schedule(["portents","tarot-rim","tarot-back"]);
            }catch(Exception err){GD.Print("UI56 optional title preload skipped "+err.Message);}
        }
        internal static Image TakeFrame(string name){
            if(titleFrames.Remove(name,out var task)){
                try{return task.GetAwaiter().GetResult();}
                catch(Exception){ /* Allow the normal loader to retry a transient read. */ }
            }
            return Read(name,Godot.FileAccess.GetFileAsBytes(EntryPath+name+".webp"));
        }
        static void DropFrames(){
            foreach(var frame in titleFrames.Values)Discard(frame);
            titleFrames.Clear();
        }
        public static void Clear(){
            DropFrames();
            foreach(var t in waiting.Values)Discard(t);
            waiting.Clear();art.Clear();Trim();vistaFirst=vistaLast=null;
        }
        static readonly string[] menu={"gate-01","gate-02","gate-03","gate-04","gate-05",Lobby,
           "lens-sphere","lens-etch","lens-night","lens-formation","lens-bezel","lens-back","lens-dial","gates"};
        static readonly string[] extras={"portents","spire-zh","spire-zt","spire-en","eclipse-gate","tarot-back","tarot-rim","voyage","archive","sanctum","dragon-sky"};
        public static void LeaveTitle(){
            DropFrames();
            Forget(menu);Forget(extras);
            vistaFirst=vistaLast=null;
        }
        static byte[]? Packed(string key)=>key==Lobby?Godot.FileAccess.GetFileAsBytes(EntryPath+"orbit01.webp"):null;
        public static void Warm(){
            // Only the all-characters theme owns the title. Do this while the
            // valley is on screen, never on the first frame of the tower push.
            foreach(var key in menu)if(!art.ContainsKey(key)&&!waiting.ContainsKey(key))Prepare(key,Packed(key));
        }
        public static ImageTexture Load(string key){
            var cached=waiting.Remove(key,out var task);
            ulong started=RunTextures.Trace?Time.GetTicksUsec():0;
            using var frame=cached?task!.GetAwaiter().GetResult():Decode(key,Packed(key));
            if(RunTextures.Trace)GD.Print($"PERF art {key} prefetched={cached} wait={(Time.GetTicksUsec()-started)*.001:F1}");
            return art[key]=ImageTexture.CreateFromImage(frame);
        }
        public static void Pump(){
            if(order.Count==0)return;
            while(order.TryPeek(out var key)){
                if(!waiting.TryGetValue(key,out var task)){order.Dequeue();continue;}
                if(!task.IsCompleted)return;
                order.Dequeue();
                try{Load(key);}catch(Exception e){GD.Print("UI56 menu prefetch "+key+" "+e.Message);}
                if(order.Count==0)Trim();
                return; // At most one new upload per frame.
            }
            Trim();
        }
        public static ImageTexture Scene(int mode){
            if(mode==1)return (ImageTexture)Texture(Lobby);
            using var img=Decode("orbit",Godot.FileAccess.GetFileAsBytes(EntryPath+"orbit"+mode.ToString("D2")+".webp"));
            return ImageTexture.CreateFromImage(img);
        }
    }
}

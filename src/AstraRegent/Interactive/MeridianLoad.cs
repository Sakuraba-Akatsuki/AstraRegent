using Godot;
using System.Runtime.CompilerServices;

namespace AstraRegent;

// The picker owns the decoded CPU images. Upload only after a local Regent
// selection, on the main thread. A fast back-out must also dispose late jobs.
internal sealed class MeridianLoad
{
    static readonly ConditionalWeakTable<Control,MeridianLoad> Waiting=new();
    // Decode privately while the mode choice is on screen. No GPU resources
    // are created until the player actually selects her. One pending pair at most.
    sealed class Images {
        internal readonly Task<MeridianRig> Model=Task.Run(()=>new MeridianRig());
        internal readonly Task<Image> Hall=Task.Run(()=>MeridianRig.Decode("Meridian.Hall"));
        internal void Release(){Discard(Model);Discard(Hall);}
    }
    static Images? pending;
    static ulong expires;
    static bool inMode;
    internal static void Mode(bool choosing,ulong now){
        if(choosing&&!inMode&&MeridianSlot.Enabled&&pending==null){
            pending=new Images();
            expires=now+18000;
        }
        if(!choosing&&inMode)expires=Math.Min(expires,now+1200);
        inMode=choosing;
        if(pending!=null&&(now>=expires||!MeridianSlot.Enabled)){
            pending.Release();pending=null;
        }
    }
    internal static void ResetMode(){
        inMode=false;pending?.Release();pending=null;
    }
    internal static bool HasPending=>inMode||pending!=null;
    readonly Control owner;
    readonly Task<MeridianRig> rig;
    readonly Task<Image> background;
    internal bool Ready=>rig.IsCompleted&&background.IsCompleted;
    internal bool ImageUploaded=>hall!=null;
    ImageTexture? hall;
    MeridianShaders? shaders;
    internal MeridianShaders Shaders=>shaders??=new MeridianShaders();
    bool disposed;
    MeridianLoad(Control picker){
        owner=picker;
        picker.VisibilityChanged+=Visibility;
        picker.TreeExiting+=Dispose;
        if(pending!=null&&(pending.Model.IsFaulted||pending.Hall.IsFaulted))ResetMode();
        var images=pending??new Images();
        pending=null;
        rig=images.Model;
        background=images.Hall;
    }
    internal static MeridianLoad For(Control picker)=>Waiting.GetValue(picker,p=>new MeridianLoad(p));
    internal static void Prepare(Control picker){
        if(!MeridianSlot.Enabled||!GodotObject.IsInstanceValid(picker)||!picker.IsInsideTree())return;
        if(picker.IsVisibleInTree())For(picker);
        else Callable.From(()=>{
            if(MeridianSlot.Enabled&&GodotObject.IsInstanceValid(picker)&&picker.IsInsideTree()&&picker.IsVisibleInTree())For(picker);
        }).CallDeferred();
    }
    void Visibility(){if(!owner.IsVisibleInTree())Dispose();}
    internal (MeridianRig,ImageTexture) Upload(){
        if(!Ready||disposed)throw new InvalidOperationException("Inactive selection");
        var model=rig.GetAwaiter().GetResult();
        model.Upload();
        if(hall==null){
            var im=background.GetAwaiter().GetResult();
            hall=ImageTexture.CreateFromImage(im);
            im.Dispose();
        }
        return (model,hall);
    }
    static void Discard<T>(Task<T> task) where T:IDisposable{
        _=task.ContinueWith(t=>{
            if(t.IsCompletedSuccessfully)t.Result.Dispose();
            else if(t.IsFaulted)_=t.Exception;
        },CancellationToken.None,TaskContinuationOptions.ExecuteSynchronously,TaskScheduler.Default);
    }
    void Dispose(){
        if(disposed)return;
        disposed=true;
        Waiting.Remove(owner);
        if(GodotObject.IsInstanceValid(owner)){
            owner.TreeExiting-=Dispose;
            owner.VisibilityChanged-=Visibility;
        }
        Discard(rig);
        shaders?.Dispose();shaders=null;
        if(hall==null)Discard(background);
        else hall.Dispose();
    }
}
internal static partial class MoonInterface
{
    sealed partial class ScopeSession
    {
        Vector2 PickerOrigin(){
            var offset=(extent-design)*.5f;
            if(!daily&&!custom&&offset.X<0)offset.X=0;
            return offset;
        }
    }
    // Share the actual UI56 ornaments. The menu releases its cache on exit.
    internal static Texture2D MeridianRim(string part)=>Texture("lens-"+part);
}

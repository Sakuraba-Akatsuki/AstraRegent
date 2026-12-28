using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using GLoad=Godot.ResourceLoader;

namespace AstraRegent;

// Decode only our own imported textures, never a scene, spine object, audio
// stream or game-owned canvas. The resource loader keeps its normal paths and
// caching. No Get on an InProgress request. Consumer scripts can still load
// normally when a room is reached before its texture has finished.
[HarmonyPatch]
internal static class RunTextures
{
    internal static readonly bool Trace=System.Environment.GetEnvironmentVariable("ASTRA_PERF")=="1";
    private const string Combat="res://astra_regent/spine/astra_combat.png";
    private const string Chair="res://astra_regent/vfx/a1_moon.png";
    private const string Select="res://astra_regent/spine/astra_select.png";
    private static readonly Dictionary<string,Texture2D> warm=new();
    private static readonly Queue<string> need=new();
    private readonly record struct Request(string Path,ulong Generation,ulong Started);
    private static readonly List<Request> inFlight=new(2);
    private static ulong generation;
    private static NTopBar? owner;
    private static bool isRegent,loaded;
    private static Player? local;
    private static readonly HashSet<string> desired=new();
    private static int options=-1,held,playing;
    private static ulong next,keepUntil;
    private static SceneTree? source;

    [HarmonyPostfix,HarmonyPatch(typeof(NCharacterSelectScreen),"OnSubmenuOpened")]
    private static void Roster(){
        if(!RegentSkin.Active||!AstraSettings.Current.EnableCharSelect||owner!=null)return;
#if ASTRA_REVIEW_UI
        if(!AstraSettings.Current.CharacterLayer)return;
#endif
        try{Offer(Select);}
        catch(Exception e){GD.Print("[AstraPerf] selection warmup skipped "+e.Message);}
    }
    internal static void Bind(NTopBar bar,IRunState state){
        if(!RegentSkin.Active||owner==bar&&loaded)return;
        Release();
        try{
            isRegent=state.Players.Any(p=>p.Character is Regent&&RegentSkin.ForPlayer(p));
            if(!isRegent)return;
            local=state.Players.FirstOrDefault(p=>p.Character is Regent&&LocalContext.IsMe(p)&&RegentSkin.ForPlayer(p));
            owner=bar;
            bar.TreeExiting+=Unbind;
            loaded=true;
            Poll(Time.GetTicksMsec());
        }catch(Exception e){
            GD.Print("[AstraPerf] run warmup skipped "+e.Message);
            Release();
        }
    }
    internal static void Poll(ulong now){
        if(!loaded||now<next)return;
        try{
            next=now+(local?.PlayerCombatState==null?200UL:50UL);
            Update(now);
        }catch(Exception e){
            GD.Print("[AstraPerf] using regular texture loading "+e.Message);
            Release();
        }
    }
    private static void Update(ulong now){
        if(!loaded||owner==null||!RegentSkin.Active)return;
        var settings=AstraSettings.Current;
        bool model=isRegent&&settings.EnableCombatModel;
        bool effects=settings.EnableCardVfx;
        bool cutin=isRegent&&settings.EnableCutin;
#if ASTRA_REVIEW_UI
        model&=settings.CharacterLayer;
        effects&=settings.PresentationLayer;
        cutin&=settings.PresentationLayer;
#endif
        int flags=!model?0:settings.CombatModelStyle==1?3:1;
        // Only visible local cards. Never look at another player's hand or
        // retain a card object beyond the life of a top bar.
        int cards=0;
        if(effects&&local?.PlayerCombatState?.Hand.Cards is {} hand)
            for(int i=0;i<hand.Count;i++)cards|=EffectArt.ForCard(hand[i].Id.Entry);
        // A played card can leave the hand before its effect is created.
        // Keep only the most recent departure through that short gap.
        if(cards!=held){
            if((held&~cards)!=0){playing=held&~cards;keepUntil=now+1350;}
            held=cards;
        }
        if(!effects||local?.PlayerCombatState==null||now>=keepUntil)playing=0;
        cards|=playing;
        if(cutin)flags|=4;
        // A single 30-frame atlas is slower to decode than the interval
        // between generating a card and autoplay. Reserve it while fighting.
        if(effects&&local?.PlayerCombatState!=null)flags|=8;
        flags|=cards<<4;
        if(flags==options)return;
        options=flags;need.Clear();desired.Clear();
        if(model)desired.Add(Combat);
        if((flags&2)!=0)desired.Add(Chair);
        if(cutin){
            desired.Add("res://astra_regent/vfx/sig_dust_galaxy.png");
            desired.Add("res://astra_regent/vfx/stellar_world.png");
        }
        if((flags&8)!=0)desired.Add("res://astra_regent/vfx/rp_v3_c7_sling.png");
        if(cards!=0)foreach(var (mask,path) in EffectArt.Map)if((cards&mask)!=0)desired.Add(path);
        // Dictionary.Remove does not invalidate the key collection enumerator
        // on the .NET runtime used by the game. Never dispose shared resources.
        foreach(var key in warm.Keys)if(!desired.Contains(key))warm.Remove(key);
        foreach(var path in desired)Offer(path);
        if(Trace)GD.Print($"PERF active model={model} effects={effects} cards={cards} reserve={desired.Count}");
    }
    private static void Offer(string name){
        if(warm.ContainsKey(name)||need.Contains(name))return;
        foreach(var r in inFlight)if(r.Path==name&&r.Generation==generation)return;
        need.Enqueue(name);
        if(source==null&&Engine.GetMainLoop() is SceneTree tree){
            source=tree;tree.ProcessFrame+=Pump;
        }
    }
    private static void Sleep(){
        if(GodotObject.IsInstanceValid(source))source!.ProcessFrame-=Pump;
        source=null;
    }
    private static void Unbind()=>Release();
    internal static void Release(){
        if(GodotObject.IsInstanceValid(owner))owner!.TreeExiting-=Unbind;
        owner=null;local=null;desired.Clear();isRegent=loaded=false;generation++;options=-1;
        warm.Clear();need.Clear();held=playing=0;next=keepUntil=0;
        // A request has to be drained even when ownership changed mid-load.
        if(inFlight.Count==0)Sleep();
    }
    private static void Pump(){
        try{
            for(int i=inFlight.Count-1;i>=0;i--){
                var job=inFlight[i];
                var status=GLoad.LoadThreadedGetStatus(job.Path);
                if(status==GLoad.ThreadLoadStatus.InProgress)continue;
                inFlight.RemoveAt(i);
                if(status==GLoad.ThreadLoadStatus.Loaded){
                    var texture=GLoad.LoadThreadedGet(job.Path) as Texture2D;
                    if(texture!=null&&job.Generation==generation&&RegentSkin.Active&&(!loaded||desired.Contains(job.Path)))
                        warm[job.Path]=texture;
                    if(Trace)GD.Print($"PERF loaded {job.Path} ms={(Time.GetTicksUsec()-job.Started)*.001:F1} generation={generation}");
                }else if(Trace)GD.Print("PERF unavailable "+job.Path);
            }
            // One large illustration at a time. Two small segments of a
            // multi-part rig may decode together. Never request the same key
            // twice during a provider change, including an older generation.
            while(inFlight.Count<2&&need.TryPeek(out var path)){
                foreach(var r in inFlight)
                    if(r.Path==path||Large(r.Path)||Large(path))return;
                need.Dequeue();
                if(!RegentSkin.Active||warm.ContainsKey(path)||!GLoad.Exists(path))continue;
                if(GLoad.HasCached(path)&&GLoad.GetCachedRef(path) is Texture2D tex){
                    warm[path]=tex;continue;
                }
                ulong started=Time.GetTicksUsec();
                if(GLoad.LoadThreadedRequest(path,"Texture2D",false,GLoad.CacheMode.Reuse)!=Error.Ok)continue;
                inFlight.Add(new(path,generation,started));
            }
            if(inFlight.Count==0&&need.Count==0)Sleep();
        }catch(Exception ex){
            Sleep();inFlight.Clear();need.Clear();
            GD.Print("[AstraPerf] warmup unavailable: "+ex.Message);
        }
    }
    private static bool Large(string path)=>path is Combat or Chair
        or "res://astra_regent/vfx/rp_v3_c7_sling.png"
        or "res://astra_regent/vfx/rp_v3_v5b_maul.png";
}

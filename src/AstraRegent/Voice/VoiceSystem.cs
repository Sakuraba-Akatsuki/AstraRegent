using Godot;
using MegaCrit.Sts2.Core.Saves;
namespace AstraRegent;

internal static partial class VoiceSystem {
    static AstraSettingsData Cfg=>AstraSettings.Current;
    internal static long Now=>(long)Time.GetTicksMsec();
    static VoicePolicy Policy=>VoicePolicy.For(Cfg.VoiceChance,Cfg.VoiceShort,Cfg.VoiceIdle);
    static readonly bool Diagnostic=System.Environment.GetEnvironmentVariable("ASTRA_VOICE_TRACE")=="1";
    static readonly VoiceRules battleRules=new();
    static readonly System.Random rolls=new();
    static readonly Dictionary<string,string> recent=new(StringComparer.Ordinal);
    static readonly HashSet<string> notices=new();
    static bool Available=>Cfg.VoiceEnabled&&Cfg.CharacterLayer&&RegentSkin.Active&&!blocked;
    static bool blocked,attached;
    static SceneTree? scene;
    static CanvasLayer? layer;
    static AudioStreamPlayer? player;
    static VoiceLine? saying;
    static VoiceKind currentKind;
    static bool currentBattle;
    static long startAt,endAt,fadeStart,fadeEnd;
    static float lineDb;
    static bool Busy=>saying is not null||queued!=null;
    static bool Key(VoiceKind k)=>k is VoiceKind.Key or VoiceKind.Shake or VoiceKind.Depart;
    sealed record Request(VoiceLine Line,VoiceKind Kind,bool Battle,long Due,long By,Func<bool>? Valid);
    static Request? queued;
    static bool Live(Node? n)=>GodotObject.IsInstanceValid(n)&&!n!.IsQueuedForDeletion()&&n.IsInsideTree();
    static bool Focused=>scene!=null&&(scene.Root.HasFocus()||Diagnostic&&System.Environment.GetEnvironmentVariable("ASTRA_SELECT_OUT")!=null);
    internal static void Trace(string s){if(Diagnostic)GD.Print($"[AV] {Now} {s}");}
    static void Fault(string where,Exception ex){
        if(notices.Count<15&&notices.Add(where))GD.Print($"[AstraVoice] {where}: {ex.GetType().Name} {ex.Message}");
    }
    static void Safe(string name,Action task){
        try{task();}catch(Exception e){Fault(name,e);}
    }
    static int Roll()=>rolls.Next(100);
    static VoiceLine? Pick(string bank,Func<VoiceLine,bool>? permit=null,bool combat=true){
        var all=VoiceBank.Group(bank);
        if(all==null)return null;
        var prev=recent.GetValueOrDefault(bank);
        VoiceLine? other=null,chosen=null;int total=0;
        foreach(var l in all){
            if(combat&&battleRules.Used(l.Id)||permit!=null&&!permit(l))continue;
            if(prev==l.Id){other=l;continue;}
            if(rolls.Next(++total)==0)chosen=l;
        }
        return chosen??other;
    }
    static VoiceLine? OneOf(IEnumerable<VoiceLine?> pool,bool combat=true){
        VoiceLine? chosen=null;
        int total=0;
        foreach(var l in pool)if(l!=null&&(!combat||!battleRules.Used(l.Id))&&rolls.Next(++total)==0)chosen=l;
        return chosen;
    }
    internal static void Attach(SceneTree tree){
        if(attached)return;
        scene=tree;attached=true;
        tree.ProcessFrame+=Frame;
        tree.Root.TreeExiting+=Shutdown;
        tree.Root.FocusExited+=LostFocus;
        tree.Root.FocusEntered+=ResetIdle;
        CfgInit();
        CombatAttach();
        Trace("ATTACH");
    }
    static void CfgInit(){if(Cfg.VoiceEnabled&&VoiceBank.Load())LipBank();}
    static void LostFocus(){
        if(Diagnostic&&System.Environment.GetEnvironmentVariable("ASTRA_SELECT_OUT")!=null)return;
        Safe("focus",()=>{Halt("background");ResetIdle();});
    }
    static void ResetIdle(){select.Moved(Now);BattleActivity(Now);}
    static void Shutdown(){
        if(!attached)return;
        if(scene!=null){
            scene.ProcessFrame-=Frame;
            scene.Root.TreeExiting-=Shutdown;
            scene.Root.FocusExited-=LostFocus;
            scene.Root.FocusEntered-=ResetIdle;
        }
        DropShop("shutdown");
        StopDust();dustPlayer=null;awaitingDeath=null;
        CombatDetach();
        Halt("exit");
        if(Live(layer))layer!.QueueFree();
        caption=englishCaption=null;player=null;layer=null;scene=null;captionFont=englishFont=null;attached=false;traces=null;VoiceBank.Shutdown();
    }
    static void Surface(){
        if(Live(layer)&&Live(player)&&Live(caption)&&Live(englishCaption))return;
        var root=scene!.Root;
        layer=new CanvasLayer{Name="AstraVoiceLayer",Layer=95,ProcessMode=Node.ProcessModeEnum.Always};
        player=new AudioStreamPlayer{Name="AstraSpeech",Bus="Master",MaxPolyphony=1};
        layer.AddChild(player);
        AddCaptions(layer);
        root.AddChild(layer);
    }
    static float Volume(){
        float master=1;
        try{master=Math.Clamp(SaveManager.Instance.SettingsSave.VolumeMaster,0f,1f);}catch{}
        float val=Cfg.VoiceVolume*.01f*master;
        return val<=.0001f?-80:Mathf.LinearToDb(val);
    }
    static void Halt(string why){
        queued=null;StopSound(why);
    }
    static void StopSound(string why){
        if(saying!=null){
            if(currentBattle&&Now<endAt)battleRules.EndEarly(currentKind,Now,Policy);
            Trace($"STOP {saying.Id} {why}");
        }
        if(Live(player)&&player!.Stream!=null){player.Stop();player.Stream=null;}
        if(saying?.AtShop==true)EndShopSpeech();
        ClearCaptions();
        MouthEnd();saying=null;fadeStart=fadeEnd=0;
    }
    static bool Muted=>blocked||AstraKillShowPatch.IsTakeoverActive;
    internal static void BeginShow()=>Safe("finisher",()=>{
        blocked=true;Halt("finisher");DropCombatEvents();Trace("FINISHER begin");
    });
    internal static void EndShow()=>Safe("end-show",()=>{
        if(blocked){Trace("FINISHER end");blocked=false;ResetIdle();}
    });
    static bool Speak(VoiceLine? line,VoiceKind kind,bool combat=false,Func<bool>? valid=null,int window=0){
        if(line==null||!Available||Muted||scene==null||!Focused||scene.Paused||(combat&&!Cfg.EnableCombatModel))return false;
        if(Cfg.VoiceVolume==0&&!Cfg.VoiceSubtitles)return false;
        var now=Now;
        if(!Key(kind)&&Busy){Trace($"DROP {line.Id} busy");return false;}
        if(combat){
            var reason=battleRules.Denied(kind,line.Id,now,Policy,VoiceRules.Limited(kind)?Roll():0);
            if(reason!=null){Trace($"DROP {line.Id} {reason}");return false;}
        }
        var req=new Request(line,kind,combat,now,now+window,valid);
        if(!Busy)return Begin(req);
        if(!Key(kind))return false;
        if(saying!=null&&currentKind==VoiceKind.Key&&kind==VoiceKind.Key){
            if(window<=0||queued!=null)return false;
            queued=req with {Due=endAt+15};Trace($"WAIT {line.Id} after {saying.Id}");
            return true;
        }
        if(queued!=null&&queued.Kind==VoiceKind.Key&&kind!=VoiceKind.Depart)return false;
        fadeStart=now;fadeEnd=now+120;
        queued=req with {Due=fadeEnd,By=Math.Max(now+750,req.By)};
        Trace($"FADE {saying?.Id} to {line.Id}");
        return true;
    }
    static bool Begin(Request r){
        if(!Available||Muted||r.Valid?.Invoke()==false)return false;
        Surface();
        var l=r.Line;
        if(r.Kind==VoiceKind.Depart)starNoted=false;
        var audio=VoiceBank.Audio(l);
        currentKind=r.Kind;currentBattle=r.Battle;
        player!.Stream=audio;player.VolumeDb=lineDb=Volume();
        player.Play();
        startAt=Now;endAt=startAt+l.Duration;
        saying=l;MouthBegin(l);
        if(l.AtShop)BeginShopSpeech(l);
        recent[l.Bank]=l.Id;
        if(currentBattle)battleRules.Start(currentKind,l.Id,startAt,endAt,Policy);
        LayoutCaption();ShowCaptions(Cfg.VoiceSubtitles);
        player.SetMeta("line_id",l.Id);
        Trace($"PLAY {l.Id} {r.Kind} duration={l.Duration} subtitle={caption!.Visible} voice={player.Playing}");
        return true;
    }
    static void Pump(long now){
        TrackEmbark(now);
        if(saying!=null){
            if(!Live(player)||!Live(caption)||!Live(englishCaption)){Halt("lost surface");return;}
            if(fadeEnd>0){
                if(now>=fadeEnd)StopSound("fade");
                else player!.VolumeDb=Math.Max(-80,lineDb-60f*(now-fadeStart)/Math.Max(1,fadeEnd-fadeStart));
            }else if(now>=endAt+45||now>=startAt+95&&!player!.Playing)StopSound("end");
            else{
                if(saying.Reply!=null)StepShopSpeech(saying);
                if(captionSize!=scene!.Root.GetVisibleRect().Size||!currentBattle&&(wardrobeRect!=WardrobeRect()||hadNativeRow!=NativeRow()))LayoutCaption();
                ShowCaptions(Cfg.VoiceSubtitles&&now-startAt<saying.Speech+230);
                float volume=Volume();
                if(Math.Abs(volume-lineDb)>.1f)player!.VolumeDb=lineDb=volume;
            }
        }
        if(queued!=null&&saying==null&&now>=queued.Due){
            var r=queued;queued=null;
            if(now>r.By||r.Valid?.Invoke()==false)Trace($"DROP {r.Line.Id} expired");
            else Begin(r);
        }
    }
    static void Frame(){
        try{
            if(!attached||scene==null)return;
            long now=Now;
            if(blocked&&!AstraKillShowPatch.IsTakeoverActive)EndShow();
            DefeatFrame(now);
            if(!Available||Muted||MoonInterface.QuickSettingsOpen||scene.Paused||!Focused||saying?.Scene!="defeat"&&battle!=null&&!over&&MegaCrit.Sts2.Core.Runs.RunManager.Instance.IsPaused){
                if(shopVisit!=null)shopVisit.Next=null;
                if(Busy)Halt("gate");
                Quiescent(now);
                return;
            }
            if((currentBattle||saying?.Scene=="defeat")&&!Cfg.EnableCombatModel&&Busy)Halt("model-off");
            Pump(now);
            if(shopVisit!=null)TickShop(now);
            TickPicker(now);
            TickBattle(now);
        }catch(Exception e){Fault("tick",e);}
    }
}

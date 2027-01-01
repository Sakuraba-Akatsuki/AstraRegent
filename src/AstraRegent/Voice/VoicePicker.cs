using Godot;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Multiplayer.Game.Lobby;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Screens.Blitz;
using MegaCrit.Sts2.Core.Nodes.Screens.Dread;
using MegaCrit.Sts2.Core.Nodes.Screens.CustomRun;
using MegaCrit.Sts2.Core.Nodes.Screens.DailyRun;
using MegaCrit.Sts2.Core.Nodes.Screens.Overlays;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Saves;
using System.Reflection;

namespace AstraRegent;

internal static partial class VoiceSystem {
    static readonly VoiceSelectionState select=new();
    static Control? picker;
    static long pickerSince,greetingAt,exitAt;
    static bool reselect,departed;
    static readonly FieldInfo? dailyLobby=typeof(NDailyRunScreen).GetField("_lobby",BindingFlags.NonPublic|BindingFlags.Instance);
    static StartRunLobby? Lobby(Control c)=>c switch {
        NCharacterSelectScreen page=>page.Lobby,
        NBlitzScreen page=>page.Lobby,
        NDreadScreen page=>page.Lobby,
        NCustomRunScreen page=>page.Lobby,
        NDailyRunScreen page=>dailyLobby?.GetValue(page) as StartRunLobby,
        _=>null
    };
    static bool Solo(StartRunLobby? lobby)=>lobby!=null&&lobby.NetService.Type==NetGameType.Singleplayer&&lobby.Players.Count==1;
    static bool Overlay()=>NModalContainer.Instance?.OpenModal!=null || NOverlayStack.Instance?.ScreenCount>0;
    static bool CanPick(Control? c)=>Live(c)&&c!.IsVisibleInTree()&&Solo(Lobby(c))&&
        Available&&Cfg.EnableCharSelect;
    static VoiceLine? SelectCue(string prefix)=>Pick("select."+prefix,l=>
        l.Id!="W01"&&(l.Id!="R02"||select.Chess)&&
        !(recent.GetValueOrDefault("select.S")=="S01"&&l.Id=="G05"),false);
    static void ClosePicker(Control? page){
        if(page==null||!ReferenceEquals(picker,page))return;
        if(!departed&&!currentBattle&&Busy)Halt("picker-exit");
        picker=null;greetingAt=exitAt=0;select.ClearPage(Now);
    }
    static void OnSelect(Control __instance,NCharacterSelectButton __0)=>Safe("selection",()=>{
        if(!Live(__instance)||!Live(__0))return;
        if(!CanPick(__instance)){ClosePicker(__instance);return;}
        if(__0.IsLocked)return;
        if(!__0.IsRandom&&__0.Character is Regent){
            Selected(__instance);
        }else if(ReferenceEquals(picker,__instance)&&select.Picked){
            long now=Now;select.Picked=false;select.ResetWing();
            exitAt=select.Seen&&now-pickerSince>=500?now+240:0;
            greetingAt=0;
            if(!currentBattle&&saying?.Bank=="select.T")Halt("switch-character");
            Trace("SELECT away");
        }
    });
    internal static void OnRigReady(Control page)=>Safe("rig",()=>{
        if(ReferenceEquals(picker,page)&&select.Picked||!CanPick(page))return;
        if(Lobby(page)?.LocalPlayer.character is Regent)Selected(page);
    });
    static void Selected(Control c){
        if(!ReferenceEquals(picker,c)){
            ClosePicker(picker);
            picker=c;select.ClearPage(Now);
        }
        if(select.Picked||!CanPick(c))return;
        departed=false;
        long now=Now;
        reselect=select.Seen;
        exitAt=0;select.Picked=true;pickerSince=now;
        select.Moved(now);select.ResetWing();
        greetingAt=now+(reselect?240:270);
        Trace($"SELECT enter {c.GetType().Name} reselect={reselect}");
    }
    static void OnSelectClose(Control __instance)=>Safe("selection-close",()=>ClosePicker(__instance));
    // One record per profile, updated only for a confirmed terminal result. Unknown/abandoned runs clear the hint.
    static string OutcomePath()=>ProjectSettings.GlobalizePath($"user://astra_last_outcome_{SaveManager.Instance.CurrentProfileId}.txt");
    static string Previous(){
        try{var f=OutcomePath();return File.Exists(f)?File.ReadAllText(f).Trim():"";}catch{return "";}
    }
    static void OnRunEnded(RunManager __instance,bool isVictory)=>Safe("outcome",()=>{
        if(__instance.NetService?.Type!=NetGameType.Singleplayer)return;
        var r=__instance.DebugOnlyGetState();
        if(r==null||r.Players.Count!=1)return;
        if(!isVictory&&!__instance.IsAbandoned&&r.Players[0].Creature.IsDead)
            Safe("end-farewell",()=>ConfirmDefeat(r.Players[0],"terminal"));
        string code=Available&&r.Players[0].Character is Regent&&!__instance.IsAbandoned?(isVictory?"V":"L"):"";
        if(!Cfg.VoiceEnabled&& !File.Exists(OutcomePath()))return;
        File.WriteAllText(OutcomePath(),code);
        Trace("OUTCOME "+code);
    });
    static void OnEmbark(Control __instance)=>Safe("embark",()=>{
        var lobby=Lobby(__instance);
        if(!Solo(lobby)||lobby!.LocalPlayer.character is not Regent||!Available||!Cfg.EnableCharSelect)return;
        if(departed&&ReferenceEquals(__instance,picker))return;
        BeginEmbark();
        departed=true;greetingAt=exitAt=0;
        select.Picked=false;select.ResetWing();
        bool first=select.Depart();
        if(!first&&Roll()>=Cfg.VoiceChance){Trace("DROP embark chance");return;}
        string prior=Previous();
        var group=prior is "L" or "V"?prior:lobby.Ascension>=8?"H":"G";
        var l=SelectCue(group);
        Speak(l,VoiceKind.Depart);
        Trace($"EMBARK group={group} first={first}");
    });
    internal static void TouchRig(Control owner,int target,int reaction)=>Safe("rig-input",()=>{
        if(!CanPick(owner)||!ReferenceEquals(owner,picker)||!select.Picked||departed||Overlay())return;
        long now=Now;
        select.Moved(now);
        var bank=VoiceSelectionState.Bank(target,reaction);
        if(bank.Length==0)return;
        Trace($"TOUCH {target} react={reaction} bank={bank}");
        greetingAt=0;
        if(bank=="LN"){
            select.ResetWing();
            Speak(SelectCue(bank),VoiceKind.Shake);
        }else if(!Busy){
            if(bank=="T"){
                var id=select.WingCandidate(now);
                if(id!=null&&Speak(VoiceBank.Id(id),VoiceKind.Touch))select.WingPlayed(endAt);
            }else{
                select.ResetWing();Speak(SelectCue(bank),VoiceKind.Touch);
            }
        }
    });
    static void TickPicker(long now){
        if(picker==null)return;
        if(!Live(picker)||!picker.IsVisibleInTree()){ClosePicker(picker);return;}
        if(departed)return;
        if(!CanPick(picker)){ClosePicker(picker);return;}
        if(Overlay()){select.Moved(now);return;}
        if(!select.Picked){
            if(exitAt>0&&now>=exitAt){
                exitAt=0;if(!Busy&&Roll()<Cfg.VoiceChance)Speak(SelectCue("X"),VoiceKind.Intro);
            }
            return;
        }
        if(greetingAt>0&&now>=greetingAt){
            var lens=picker.GetNodeOrNull<Control>("AstraTwinScope");
            if(Live(lens)&&lens!.IsVisibleInTree()&&lens.GetMeta("lens_time",2f).AsSingle()<1.55f&&now-pickerSince<2100)return;
            greetingAt=0;
            var lobby=Lobby(picker);
            if(lobby?.LocalPlayer.character is not Regent)return;
            bool first=select.Greeting();select.Seen=true;
            var bank=reselect?"R":"S";
            if(first||Roll()<Cfg.VoiceChance){
                var l=SelectCue(bank);
                if(Speak(l,VoiceKind.Intro)&&l?.Id=="S05")select.Chess=true;
            }else Trace("DROP selection chance");
        }
        if(Cfg.VoiceIdle&&!Busy&&select.Idle(now)){
            select.IdleUsed=true;select.ResetWing();
            Speak(SelectCue("W"),VoiceKind.Intro);
        }
    }
    static void UserInput(InputEvent __0){
        if(!attached||picker==null&&battle==null)return;
        if(__0 is InputEventMouseMotion motion&&motion.Relative.LengthSquared()<2f)return;
        if(__0 is InputEventJoypadMotion pad&&Math.Abs(pad.AxisValue)<.27f)return;
        if(__0 is not (InputEventMouseButton or InputEventKey or InputEventMouseMotion or InputEventJoypadButton or InputEventJoypadMotion or InputEventScreenTouch))return;
        long now=Now;select.Moved(now);BattleActivity(now);
        if(__0 is InputEventMouseButton {ButtonIndex:MouseButton.Left,Pressed:true} mouse&&battle!=null)
            Safe("tap-combat",()=>TouchBattle(mouse.Position));
    }
}

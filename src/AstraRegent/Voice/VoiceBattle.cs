using Godot;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;
namespace AstraRegent;
internal static partial class VoiceSystem {
    static CombatState? battle;
    static Player? hero;
    static bool won,over,skippedShow;
    static long freeMs,idleTick,idlePoll;
    static bool lastFree;
    static bool idleUsed;
    static bool VoidActive=>hero?.Creature.GetPower<VoidFormPower>() is {Amount:>0};
    static bool SoloRun=>RunManager.Instance.NetService?.Type==NetGameType.Singleplayer&&
        RunManager.Instance.IsSingleplayerOrFakeMultiplayer;
    static bool Ours(ICombatState? b)=>hero!=null&&battle!=null&&ReferenceEquals(b,battle)&&!over&&battle.Players.Count==1&&SoloRun;
    static void CombatAttach(){
        var c=CombatManager.Instance;
        c.CombatBegan+=OpenCombat;
        c.CombatWon+=WonCombat;
        c.CombatEnded+=EndCombat;
        c.TurnStarted+=BeginTurn;
    }
    static void CombatDetach(){
        var c=CombatManager.Instance;
        c.CombatBegan-=OpenCombat;
        c.CombatWon-=WonCombat;
        c.CombatEnded-=EndCombat;
        c.TurnStarted-=BeginTurn;
        ClearBattle();
    }
    static void ClearBattle(){
        battle=null;hero=null;won=over=skippedShow=false;
        battleRules.Clear();ClearEvents();
    }
    static void OpenCombat(CombatState state)=>Safe("combat-began",()=>{
        ClearBattle();
        if(!Cfg.EnableCombatModel||!SoloRun||state.Players.Count!=1||state.Players[0].Character is not Regent||!RegentSkin.Active)return;
        battle=state;hero=state.Players[0];BattleActivity(Now);
        if(currentBattle)Halt("new-battle");
        Trace($"COMBAT start {state.Encounter?.Id.Entry} HP={hero.Creature.CurrentHp} turn={state.RoundNumber}");
        SetEncounter();
    });
    static void WonCombat(CombatRoom room)=>Safe("won",()=>{
        if(!Ours(room.CombatState)||won)return;
        won=true;Trace("WIN");
        if(!skippedShow&&!Muted)FinishBattle(true);
    });
    static void EndCombat(CombatRoom room)=>Safe("end",()=>{
        if(battle==null||!ReferenceEquals(room.CombatState,battle))return;
        Trace("COMBAT end");over=true;ClearEvents();
    });
    static void BeginTurn(CombatState state)=>Safe("turn",()=>{
        if(!Ours(state))return;
        BattleActivity(Now);NewTurn();
    });
    static void BattleActivity(long now){freeMs=0;idleTick=now;idleUsed=false;}
    static void Quiescent(long now){
        if(select.Picked){select.Moved(now);greetingAt=0;}
        if(battle!=null){idleTick=now;lastFree=false;}
    }
    static void DropCombatEvents(){skippedShow=true;CancelEvents();}
    static bool Free(){
        var c=CombatManager.Instance;
        return Ours(battle)&&!won&&c.IsInProgress&&!c.IsPaused&&!c.PlayerActionsDisabled&&!c.IsEnemyTurnStarted&&
            !c.IsOverOrEnding&&battle!.CurrentSide==CombatSide.Player&&!RunManager.Instance.IsPaused&&
            NGame.Instance?.Transition.InTransition!=true&&NPlayerHand.Instance is {IsInCardSelection:false,InCardPlay:false}
            &&NCombatRoom.Instance is {Mode:CombatRoomMode.ActiveCombat}&&!Overlay();
    }
    static void TouchBattle(Vector2 p){
        if(!Available||Busy||Muted||!Free()||!VoidActive)return;
        var room=NCombatRoom.Instance;
        var visual=room?.GetCreatureNode(hero!.Creature);
        if(!Live(visual)||!Live(visual!.Hitbox)||!visual.IsVisibleInTree())return;
        var box=visual.Hitbox;
        var target=box.GetGlobalTransformWithCanvas().AffineInverse()*p;
        if(!new Rect2(Vector2.Zero,box.Size).HasPoint(target))return;
        var hover=scene!.Root.GuiGetHoveredControl();
        if(hover!=null&&hover!=box&&hover!=visual&&!visual.IsAncestorOf(hover))return;
        Speak(Pick("void.X12",l=>l.Id is "X123" or "X124" or "X125",false),VoiceKind.Touch,true);
    }
    static void TickBattle(long now){
        if(battle==null||over)return;
        if(!SoloRun||RunManager.Instance.IsCleaningUp){if(currentBattle)Halt("leave");ClearBattle();return;}
        if(now>=idlePoll){
            idlePoll=now+100;
            bool free=Cfg.VoiceIdle&&Free()&&!Busy&&!MovementBusy(now)&&Current==null&&enemyDepth==0;
            if(free&&lastFree&&!idleUsed)freeMs+=Math.Clamp(now-idleTick,0,500);
            lastFree=free;idleTick=now;
            if(free&&!idleUsed&&freeMs>=30000){
                idleUsed=true;Trace("IDLE battle eligible");
                Speak(VoidActive?Pick("void.X12",l=>l.Id is "X121" or "X122"):Pick("normal.W"),VoiceKind.Reminder,true);
            }
        }
        UpdateEvents(now);
    }
    static partial void SetEncounter();
    static partial void NewTurn();
    static partial void UpdateEvents(long now);
    static partial void CancelEvents();
    static partial void ClearEvents();
    static partial void FinishBattle(bool victory);
}

using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Entities.Merchant;
using MegaCrit.Sts2.Core.Events;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;
namespace AstraRegent;
internal static partial class VoiceSystem {
    // None of these hooks re-use a combat sentence. No matching recording means silence.
    static void BindTravel(Action<Type,string,string,bool> add){
        add(typeof(Hook),nameof(Hook.AfterRoomEntered),nameof(Entered),false);
        add(typeof(Hook),nameof(Hook.AfterRestSiteHeal),nameof(Rested),false);
        add(typeof(Hook),nameof(Hook.AfterRestSiteSmith),nameof(Smithed),false);
        BindShop(add);
        add(typeof(NTreasureRoom),"OpenChest",nameof(Chest),false);
        add(typeof(EventOption),nameof(EventOption.Chosen),nameof(Chosen),false);
    }
    static bool Here(IRunState? state,Player? p=null){
        if(!Available||Muted||state==null||!SoloRun||!RunManager.Instance.IsInProgress||RunManager.Instance.IsCleaningUp)return false;
        var current=RunManager.Instance.DebugOnlyGetState();
        return ReferenceEquals(state,current)&&current.Players.Count==1&&current.Players[0].Character is MegaCrit.Sts2.Core.Models.Characters.Regent&&
               (p==null||p==current.Players[0]);
    }
    static void Travel(string bank){
        if(!Available||Muted||Busy)return;
        var line=Pick(bank,null,false);
        if(line==null){Trace("UNVOICED "+bank);return;}
        if(Roll()<Cfg.VoiceChance)Speak(line,VoiceKind.Intro);
    }
    static async Task AfterChoice(Task completed,IRunState state,AbstractRoom room,string bank,Func<bool>? valid=null){
        try{
            // Observe the game's completion without replacing its Task or waiting on speech.
            await completed;
            if(Here(state)&&state.CurrentRoom==room&&valid?.Invoke()!=false)Travel(bank);
        }catch(OperationCanceledException){}catch(Exception ex){Fault("room-result",ex);}
    }
    static void Entered(IRunState runState,AbstractRoom room,Task __result)=>Safe("room",()=>{
        if(room is MerchantRoom merchant){
            // The merchant has her own dialogue and visitor scope. Keep other room hooks Regent-only.
            if(SoloRun&&Available&&!Muted)_=AfterMerchantEntered(__result,runState,merchant);
            return;
        }
        if(!Here(runState))return;
        if(room.RoomType is RoomType.Event or RoomType.RestSite or RoomType.Treasure)
            _=AfterChoice(__result,runState,room,"map."+room.RoomType+".enter");
    });
    static void Rested(IRunState runState,Player player,bool isMimicked,Task __result)=>Safe("rest",()=>{
        if(!isMimicked&&Here(runState,player)&&runState.CurrentRoom is RestSiteRoom r)
            _=AfterChoice(__result,runState,r,"map.RestSite.heal");
    });
    static void Smithed(IRunState runState,Player player,Task __result)=>Safe("smith",()=>{
        if(Here(runState,player)&&runState.CurrentRoom is RestSiteRoom r)
            _=AfterChoice(__result,runState,r,"map.RestSite.smith");
    });
    static void Chest(Task __result)=>Safe("chest",()=>{
        var s=RunManager.Instance.DebugOnlyGetState();
        if(Here(s)&&s!.CurrentRoom is TreasureRoom r)_=AfterChoice(__result,s,r,"map.Treasure.open");
    });
    static void Chosen(EventOption __instance,Task __result)=>Safe("event",()=>{
        var s=RunManager.Instance.DebugOnlyGetState();
        if(Here(s)&&s!.CurrentRoom is EventRoom r&&!__instance.IsProceed)
            _=AfterChoice(__result,s,r,"map.Event.resolve",()=>__instance.WasChosen);
    });
}

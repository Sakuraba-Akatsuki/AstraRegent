using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Merchant;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Screens.Map;
using MegaCrit.Sts2.Core.Nodes.Screens.Shops;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;
using System.Reflection;

namespace AstraRegent;

internal static partial class VoiceSystem {
    enum ShopBeat { Welcome=1,Look=2,Sale=3,Leave=4 }
    sealed record ShopPending(ShopBeat Beat,long Due,long Deadline);
    sealed class Visit(NStandardMerchantRoom view,MerchantRoom room){
        internal readonly NStandardMerchantRoom View=view;
        internal readonly MerchantRoom Room=room;
        internal ShopPending? Next;
        internal int Tried;
        // -1 means ineligible. 0–2 select a full pair. 3 is a Qwen-only visit.
        internal int Script=-1;
        internal bool WithAstra;
        internal bool Heard;
        internal bool Proceeded;
        internal bool Open=>Live(View)&&Live(View.Inventory)&&View.Inventory.IsOpen;
    }
    static Visit? shopVisit;
    // Each letter is a complete conversation. Draw without replacement, across audible visits only.
    static int shopRemaining,shopLast=-1;
    const int QwenSolo=3;
    static readonly VoiceCycle[] counterPool=[new(4),new(4),new(4),new(4)];
    static bool shopReplyShown;
    internal static float ShopCaptionTop=>saying?.AtShop==true&&Cfg.VoiceSubtitles&&Live(caption)&&caption!.Visible
        ?caption.GetGlobalTransformWithCanvas().Origin.Y:float.PositiveInfinity;
    static double shopLatency;
    static CanvasItem? hiddenBubble;
    static void BindShop(Action<Type,string,string,bool> observe){
        observe(typeof(NMerchantInventory),nameof(NMerchantInventory.Open),nameof(ShopOpened),false);
        observe(typeof(NMerchantInventory),nameof(NMerchantInventory.Close),nameof(ShopClosed),false);
        observe(typeof(NMerchantInventory),"OnPurchaseCompleted",nameof(ShopPaid),false);
        observe(typeof(RunManager),nameof(RunManager.Proceed),nameof(ShopExit),false);
        observe(typeof(NMerchantRoom),"_ExitTree",nameof(ShopFreed),true);
    }
    static bool AstraGuest(IRunState state)=>state.Players.Count==1&&
        state.Players[0].Character is Regent&&RegentSkin.ForPlayer(state.Players[0]);
    static bool CounterActive(IRunState? state,NStandardMerchantRoom? view){
        return state!=null&&Live(view)&&Cfg.ThemeMerchant&&Cfg.CharacterLayer&&Cfg.EnableMerchant&&
            MoonInterface.ThemeOn&&SoloRun&&RunManager.Instance.IsInProgress&&!RunManager.Instance.IsCleaningUp&&
            state.CurrentRoom is MerchantRoom&&state.Players.Count==1&&
            (MoonInterface.ShopForAllHeroes||AstraGuest(state));
    }
    static Visit? CurrentShop(){
        var rm=RunManager.Instance;
        if(!rm.IsInProgress||rm.IsCleaningUp)return null;
        var state=rm.DebugOnlyGetState();
        var view=NMerchantRoom.Instance as NStandardMerchantRoom;
        if(!CounterActive(state,view))return null;
        var room=(MerchantRoom)state!.CurrentRoom!;
        if(shopVisit==null||!ReferenceEquals(view,shopVisit.View)||!ReferenceEquals(room,shopVisit.Room)){
            DropShop("change");
            shopVisit=new Visit(view!,room){WithAstra=AstraGuest(state)};
        }
        return shopVisit;
    }
    static async Task AfterMerchantEntered(Task completed,IRunState state,MerchantRoom room){
        try{
            await completed;
            if(!Available||Muted||!RunManager.Instance.IsInProgress||RunManager.Instance.IsCleaningUp||
               !ReferenceEquals(RunManager.Instance.DebugOnlyGetState(),state)||!ReferenceEquals(state.CurrentRoom,room))return;
            var v=CurrentShop();
            if(v!=null&&v.Tried==0)OfferShop(v,ShopBeat.Welcome,385);
        }catch(OperationCanceledException){}catch(Exception e){Fault("merchant-enter",e);}
    }
    static void ShopOpened(NMerchantInventory __instance)=>Safe("merchant-open",()=>{
        var v=CurrentShop();
        if(v==null||v.Proceeded||!ReferenceEquals(v.View.Inventory,__instance)||!__instance.IsOpen)return;
        if(v.Next?.Beat==ShopBeat.Welcome)v.Next=null;
        OfferShop(v,ShopBeat.Look,720);
    });
    static void ShopClosed(NMerchantInventory __instance)=>Safe("merchant-close",()=>{
        var v=shopVisit;
        if(v!=null&&Live(v.View)&&ReferenceEquals(v.View.Inventory,__instance)&&v.Next?.Beat==ShopBeat.Look)
            v.Next=null;
    });
    static void ShopPaid(NMerchantInventory __instance,PurchaseStatus __0,MerchantEntry __1)=>Safe("merchant-sale",()=>{
        var v=CurrentShop();
        if(v==null||v.Proceeded||!ReferenceEquals(v.View.Inventory,__instance)||__1==null||
            __1.Player!=RunManager.Instance.DebugOnlyGetState()?.Players[0])return;
        if(__0!=PurchaseStatus.Success){Trace("SHOP rejected "+__0);return;}
        if(v.Next?.Beat==ShopBeat.Look)v.Next=null;
        OfferShop(v,ShopBeat.Sale,115);
    });
    static void ShopExit(RunManager __instance)=>Safe("merchant-leave",()=>{
        if(!ReferenceEquals(RunManager.Instance,__instance)||NMerchantRoom.Instance is not NStandardMerchantRoom)return;
        var v=CurrentShop();
        if(v==null||v.Proceeded||v.Open)return;
        v.Proceeded=true;v.Next=null;
        OfferShop(v,ShopBeat.Leave,100);
    });
    static void ShopFreed(NMerchantRoom __instance)=>Safe("merchant-free",()=>{
        if(ReferenceEquals(shopVisit?.View,__instance))DropShop("exit");
    });
    static int PickShopScript(){
        int mask=shopRemaining==0?7:shopRemaining;
        if(mask==7&&shopLast>=0)mask&=~(1<<shopLast);
        int choice=-1,count=0;
        for(int i=0;i<3;i++)if((mask&(1<<i))!=0&&rolls.Next(++count)==0)choice=i;
        return choice;
    }
    static void OfferShop(Visit v,ShopBeat beat,int delay){
        int bit=1<<(int)beat;
        if((v.Tried&bit)!=0)return;
        bool first=v.Tried==0;
        v.Tried|=bit;
        if(!Available||Muted||!Focused||scene==null||scene.Paused)return;
        if(first){
            int rate=Cfg.VoiceChance;
            // Other heroes only hear the shopkeeper. Do not roll or spend a pair.
            v.Script=v.WithAstra&&Roll()<rate?PickShopScript():QwenSolo;
            Trace($"SHOP guest astra={v.WithAstra}");
            Trace(v.Script==QwenSolo?$"SHOP visit solo rate={rate}":$"SHOP visit set={(char)('A'+v.Script)} rate={rate}");
        }
        if(v.Script<0)return;
        var now=Now;
        v.Next=new ShopPending(beat,now+delay,now+8500);
        Trace($"SHOP {beat} offered");
    }
    static void TickShop(long now){
        var v=shopVisit!;
        if(v.Next==null&&saying?.AtShop!=true)return;
        var manager=RunManager.Instance;
        var state=manager.IsInProgress?manager.DebugOnlyGetState():null;
        if(!CounterActive(state,v.View)||!ReferenceEquals(v.Room,state!.CurrentRoom)||
            !ReferenceEquals(NMerchantRoom.Instance,v.View)||(v.WithAstra&&!AstraGuest(state))){
            DropShop("left or switched");return;
        }
        var map=NMapScreen.Instance;
        bool onMap=Live(map)&&map!.IsOpen;
        if(manager.IsPaused||Overlay()||(onMap&&!v.Proceeded)||Live(map)&&map!.IsTraveling){
            v.Next=null;
            if(saying?.AtShop==true)Halt("shop-overlay");
            return;
        }
        if(v.Next is not {} job)return;
        if(now>job.Deadline||job.Beat==ShopBeat.Look&&!v.Open||
           job.Beat==ShopBeat.Welcome&&v.Open||job.Beat==ShopBeat.Leave&&!onMap&&now>job.Due+450){
            v.Next=null;Trace("SHOP expired "+job.Beat);return;
        }
        if(Busy||now<job.Due||NGame.Instance?.Transition.InTransition==true||
           job.Beat==ShopBeat.Leave&&!onMap)return;
        if(!onMap&&!v.View.IsVisibleInTree())return;
        v.Next=null;
        if(v.Script<0)return;
        if(v.Script==QwenSolo){
            var cycle=counterPool[(int)job.Beat-1];
            int pick=cycle.Pick(rolls);
            var solo=VoiceBank.Extra($"QS{(char)('D'+pick)}{(int)job.Beat}");
            if(Speak(solo,VoiceKind.Intro))cycle.Commit(pick);
            return;
        }
        var line=VoiceBank.Shop($"{(char)('A'+v.Script)}{(int)job.Beat}");
        if(Speak(line,VoiceKind.Intro)&&!v.Heard){
            v.Heard=true;
            shopRemaining=(shopRemaining==0?7:shopRemaining)&~(1<<v.Script);
            shopLast=v.Script;
        }
    }
    static void DropShop(string reason){
        if(saying?.AtShop==true)Halt("shop-"+reason);
        shopVisit=null;
    }
    static void BeginShopSpeech(VoiceLine line){
        shopReplyShown=false;shopLatency=Math.Clamp(AudioServer.GetOutputLatency(),0,.13);
        if(shopVisit is {} v&&Live(v.View)&&Live(v.View.Inventory)&&
           v.View.Inventory.GetNodeOrNull<CanvasItem>("Dialogue") is {Visible:true} bubble){
            hiddenBubble=bubble;bubble.Hide();
        }
        Trace($"SHOP line {line.Code} {line.Actor} cut={line.ReplyAt}");
    }
    static void EndShopSpeech(){
        if(Live(hiddenBubble))hiddenBubble!.Show();
        hiddenBubble=null;shopReplyShown=false;
    }
    static void StepShopSpeech(VoiceLine line){
        if(shopReplyShown||!player!.Playing)return;
        double ms=(player.GetPlaybackPosition()+Math.Clamp(AudioServer.GetTimeSinceLastMix(),0,.045)-shopLatency)*1000;
        if(ms<line.ReplyAt)return;
        shopReplyShown=true;LayoutCaption();
        Trace($"SHOP reply {line.Code} {line.Reply!.Actor} t={(int)ms}");
    }
    internal static bool KeepNativeMerchant(string path){
        if(path is not ("event:/sfx/npcs/merchant/merchant_welcome" or
            "event:/sfx/npcs/merchant/merchant_thank_yous" or "event:/sfx/npcs/merchant/merchant_dissapointment"))return true;
        try{
            if(!RunManager.Instance.IsInProgress||NMerchantRoom.Instance is not NStandardMerchantRoom view||
               !CounterActive(RunManager.Instance.DebugOnlyGetState(),view)||!VoiceBank.ShopReady())return true;
            Trace("SHOP muted native "+path);
            return false;
        }catch(Exception e){Fault("merchant-native",e);return true;}
    }
}
[HarmonyPatch]
internal static class MerchantVoicePatch {
    static IEnumerable<MethodBase> TargetMethods()=>typeof(SfxCmd).GetMethods(BindingFlags.Static|BindingFlags.Public)
        .Where(m=>m.Name==nameof(SfxCmd.Play)&&m.GetParameters() is [{ParameterType:var first},..]&&first==typeof(string));
    [HarmonyPrefix]static bool Keep(string __0)=>VoiceSystem.KeepNativeMerchant(__0);
}

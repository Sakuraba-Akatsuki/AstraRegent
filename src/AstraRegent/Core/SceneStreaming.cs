using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Map;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;
namespace AstraRegent;

internal static partial class MoonInterface
{
    // Optional, read-only hints. No waits, extra timers or changes to the room
    // task. Even a forced room entry or a third-party map can skip these hints.
    [HarmonyPrefix,HarmonyPatch(typeof(RunManager),nameof(RunManager.EnterMapPointInternal))]
    static void RouteChosen(MapPointType __1)=>SceneStream.Hint(__1);
    [HarmonyPrefix,HarmonyPatch(typeof(AbstractRoom),nameof(AbstractRoom.Enter))]
    static void RoomEntering(AbstractRoom __instance)=>SceneStream.Enter(__instance);

    static class SceneStream
    {
        static readonly string[] shop={"shopfront","qwen-l2d-side"};
        static readonly string[] counter={"purser","qwen-l2d-front"};
        static readonly string[] empty={"harbor","exchange"};
        static readonly string[] guest={"keeper","qwen-seated"};
        static readonly string[] camp={"glade","windfall","otherbank"};
        static readonly string[] charms={"tokens"};
        static readonly string[] forge={"smithy","temper","hammer"};
        static readonly string[] loot={"vault","cache"};
        static readonly string[] battle={"dragon-sky"};
        static readonly string[] story={"folio"};
        static readonly string[] signs={"star-mist","mist-chest"};
        static readonly string[] backdrops={"astral-a","astral-b","astral-c"};
        static readonly string[][] rooms={shop,counter,empty,guest,camp,forge,loot,story};
        static bool inRun;
        static bool Eligible=>ThemeOn&&run!=null&&Live(bar)&&(all||LocalRegent());
        internal static void Start(){
            inRun=true;
            FrontStills.LeaveTitle();
            StudioCache.Clear();
        }
        internal static void Stop(){
            if(!inRun)return;
            inRun=false;
            foreach(var group in rooms)FrontStills.Forget(group);
            FrontStills.Forget(battle);
            FrontStills.Forget(signs);FrontStills.Forget(backdrops);
        }
        internal static void Reset(){
            inRun=false;FrontStills.Clear();StudioCache.Clear();
        }
        internal static void Map(){
            if(Eligible&&AstraSettings.Current.ThemeMap)FrontStills.Schedule(signs);
        }
        static void Shop(){
            var cfg=AstraSettings.Current;
            if(cfg.ThemeShop)FrontStills.Schedule(cfg.ThemeMerchant?shop:empty);
            else if(cfg.ThemeMerchant)FrontStills.Schedule(guest);
        }
        internal static void Shelf(bool merchant){
            if(merchant&&AstraSettings.Current.ThemeShop)FrontStills.Schedule(counter);
        }
        static void Camp(){
            FrontStills.Schedule(camp);FrontStills.Schedule(charms);
        }
        internal static void Hint(MapPointType target){
            try{
                if(!Eligible)return;
                var cfg=AstraSettings.Current;
                if(target==MapPointType.Shop)Shop();
                if(target==MapPointType.RestSite&&cfg.ThemeCamp)Camp();
                if(target==MapPointType.Treasure&&cfg.ThemeRewards)FrontStills.Schedule(loot);
            }catch(Exception e){GD.Print("UI56 route warmup "+e.Message);}
        }
        internal static void Enter(AbstractRoom room){
            try{
                if(!inRun)return;
                if(!Eligible){foreach(var set in rooms)FrontStills.Forget(set);return;}
                var cfg=AstraSettings.Current;
                var kind=room.RoomType;
                if(RunTextures.Trace)GD.Print("PERF room "+kind+" at "+Time.GetTicksMsec());
                if(kind==RoomType.Shop){Shop();Shelf(cfg.ThemeMerchant);}
                else if(kind==RoomType.RestSite&&cfg.ThemeCamp)Camp();
                else if(kind==RoomType.Treasure&&cfg.ThemeRewards)FrontStills.Schedule(loot);
                else if(kind==RoomType.Event&&cfg.ThemeEvents)FrontStills.Schedule(story);
                // Keep a repeated shop/rest visit fast. Release their UI when
                // handing the GPU over to a fight; never dispose a game's RID.
                if(kind is RoomType.Monster or RoomType.Elite or RoomType.Boss){
                    foreach(var set in rooms)FrontStills.Forget(set);
                    FrontStills.Schedule(battle);
                }
            }catch(Exception e){GD.Print("UI56 room warmup "+e.Message);}
        }
        internal static void Trim(){
            if(!Eligible){foreach(var set in rooms)FrontStills.Forget(set);FrontStills.Forget(signs);FrontStills.Forget(backdrops);return;}
            var cfg=AstraSettings.Current;
            if(!cfg.ThemeMap){FrontStills.Forget(signs);FrontStills.Forget(backdrops);}
            if(!cfg.ThemeMerchant||!cfg.ThemeShop){FrontStills.Forget(shop);FrontStills.Forget(counter);}
            if(!cfg.ThemeMerchant||cfg.ThemeShop)FrontStills.Forget(guest);
            if(!cfg.ThemeShop||cfg.ThemeMerchant)FrontStills.Forget(empty);
            if(!cfg.ThemeCamp){FrontStills.Forget(camp);FrontStills.Forget(forge);}
            if(!cfg.ThemeRewards)FrontStills.Forget(loot);
            if(!cfg.ThemeEvents)FrontStills.Forget(story);
        }
    }
}

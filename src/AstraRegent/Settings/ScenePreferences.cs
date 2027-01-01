using Godot;
using MegaCrit.Sts2.Core.Localization;


namespace AstraRegent;

// All three settings hosts write the same scene preferences. No extra config
// file, no second global power switch and no implicit mod detection.
internal static class ScenePreferences
{
    internal sealed record Option(ScenePart Part,string Setting,string Key,
        string Chinese,string Traditional,string English,string Desc,string DescTW,string DescEN,
        Func<AstraSettingsData,bool> Read,Action<AstraSettingsData,bool> Write){
        internal string Label(string lang)=>lang switch{"zhs"=>Chinese,"zht"=>Traditional,_=>English};
        internal string Help(string lang)=>lang switch{"zhs"=>Desc,"zht"=>DescTW,_=>DescEN};
    }
    internal static readonly Option Selector=new(ScenePart.Selector,"ThemeSelector","theme_selector",
        "星盘选人","星盤選人","Star dial",
        "Ctrl+U 切换选人布局。关闭后恢复原布局，保留龙姬立绘、互动与配音。ArkUI 的选人模块开启时优先使用 ArkUI。",
        "Ctrl+U 切換選人佈局。關閉後恢復原佈局，保留龍姬立繪、互動與配音。ArkUI 的選人模組開啟時優先使用 ArkUI。",
        "Ctrl+U switches the character selection layout. Keep Astra's portrait, interactions and voice. ArkUI's character selector takes priority when active.",
        c=>c.ThemeSelector,(c,b)=>c.ThemeSelector=b);
    internal static readonly Option[] Cards=[
        new(ScenePart.Map,"ThemeMap","theme_map","地图","地圖","Map",
            "航图、路线、节点与图例。使用其他地图模组时可关闭。",
            "航圖、路線、節點與圖例。使用其他地圖模組時可關閉。",
            "Map, paths, nodes and legend. Turn off for other map mods.",
            c=>c.ThemeMap,(c,b)=>c.ThemeMap=b),
        new(ScenePart.Shop,"ThemeShop","theme_shop","商店场景","商店場景","Shop",
            "店铺、货架、价格提示与删牌界面。店主外观另设。",
            "店鋪、貨架、價格提示與刪牌介面。店主外觀另設。",
            "Room, shelves, prices and card removal. The merchant is independent.",
            c=>c.ThemeShop,(c,b)=>c.ThemeShop=b),
        new(ScenePart.Merchant,"ThemeMerchant","theme_merchant","商人外观","商人外觀","Merchant",
            "由千问担任店主。关闭可使用原版或其他商人皮肤，保留商店场景与玩家立绘。",
            "由千問擔任店主。關閉可使用原版或其他商人外觀，保留商店場景與玩家立繪。",
            "Qwen as shopkeeper. Turn off to use the native merchant or another skin. The shop and player stay the same.",
            c=>c.ThemeMerchant,(c,b)=>c.ThemeMerchant=b),
        new(ScenePart.Camp,"ThemeCamp","theme_camp","休息场景","休息場景","Rest site",
            "湖边营火、休息选项和营火锻造。保留玩家角色外观设置。",
            "湖邊營火、休息選項和營火鍛造。保留玩家角色外觀設定。",
            "Campsite, choices and smithing here. Player appearance is separate.",
            c=>c.ThemeCamp,(c,b)=>c.ThemeCamp=b),
        new(ScenePart.Rewards,"ThemeRewards","theme_rewards","战利品","戰利品","Loot",
            "奖励陈列和宝箱。关闭后沿用原有奖励界面，不影响选牌。",
            "獎勵陳列與寶箱。關閉後沿用原有獎勵介面，不影響選牌。",
            "Rewards and treasure rooms. Card selection is separate.",
            c=>c.ThemeRewards,(c,b)=>c.ThemeRewards=b),
        new(ScenePart.Events,"ThemeEvents","theme_events","事件","事件","Events",
            "事件卷宗、正文和选项。关闭后恢复原有事件页面。",
            "事件卷宗、正文與選項。關閉後恢復原有事件頁面。",
            "Story folio, description and choices. Turn off to restore the regular event layout.",
            c=>c.ThemeEvents,(c,b)=>c.ThemeEvents=b)
    ];
    internal static readonly Option[] Items=[..Cards,Selector];
    internal static ScenePart Mask{
        get{
            var c=AstraSettings.Current;
            return (c.ThemeSelector?ScenePart.Selector:0)|(c.ThemeMap?ScenePart.Map:0)|(c.ThemeShop?ScenePart.Shop:0)|
                   (c.ThemeMerchant?ScenePart.Merchant:0)|(c.ThemeCamp?ScenePart.Camp:0)|
                   (c.ThemeRewards?ScenePart.Rewards:0)|(c.ThemeEvents?ScenePart.Events:0);
        }
    }
    internal static string Section(string lang)=>lang switch{"zhs"=>"场景外观","zht"=>"場景外觀",_=>"Scene skins"};
    internal static void Localize(LocManager loc){
        // The optional BaseLib host reads its names from this table. Restrict
        // the merge to our namespaced rows and repeat after language changes.
        try{
            var lang=loc.Language;
            var table=loc.GetTable("settings_ui");
            if(table==null)return;
            var names=new Dictionary<string,string>{
                ["ASTRA_REGENT-SCENE_SKINS.title"]=Section(lang),
                ["ASTRA_REGENT-VISUALS.title"]=lang switch{"zhs"=>"角色外观","zht"=>"角色外觀",_=>"Character appearance"},
                ["ASTRA_REGENT-ENABLE_UI_ICONS.title"]=lang switch{"zhs"=>"头像、玩家标记、战斗与遗物图标","zht"=>"頭像、玩家標記、戰鬥與遺物圖示",_=>"Portraits, player markers, HUD and relic icons"},
                ["ASTRA_REGENT-CHARACTER_LAYER.title"]=lang switch{"zhs"=>"龙姬形象总开关","zht"=>"龍姬形象總開關",_=>"Character appearance"},
                ["ASTRA_REGENT-ENABLE_ASTRAL_WINGS.title"]=lang switch{"zhs"=>"辉星星翼","zht"=>"輝星星翼",_=>"Star Wings"},
                ["ASTRA_REGENT-ENABLE_ASTRAL_WINGS.description"]=lang switch{"zhs"=>"6 颗连星，12 颗展翼，消耗时星光归掌。","zht"=>"6 顆連星，12 顆展翼，消耗時星光歸掌。",_=>"Stars link at 6 and unfurl into wings at 12. Spent Stars return to the hand."},
                ["ASTRA_REGENT-PRESENTATION_LAYER.title"]=lang switch{"zhs"=>"战斗演出总开关","zht"=>"戰鬥演出總開關",_=>"Combat presentation"},
                ["ASTRA_REGENT-ENABLE_MERCHANT.title"]=lang switch{"zhs"=>"商店里的玩家立绘","zht"=>"商店裡的玩家立繪",_=>"Player in shop"},
                ["ASTRA_REGENT-ENABLE_REST_SITE.title"]=lang switch{"zhs"=>"休息时的玩家立绘","zht"=>"休息時的玩家立繪",_=>"Player at rest"}
            };
            foreach(var opt in Items){
                var stem="ASTRA_REGENT-"+opt.Key.ToUpperInvariant();
                names[stem+".title"]=opt.Label(lang);
                names[stem+".description"]=opt.Help(lang);
            }
            if(names.Any(p=>!table.IsLocalKey(p.Key)||table.GetRawText(p.Key)!=p.Value))table.MergeWith(names);
        }catch(Exception ex){GD.Print("UI56 settings labels unavailable: "+ex.Message);}
    }
}

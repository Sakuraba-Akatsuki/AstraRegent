using Godot;
using MegaCrit.Sts2.Core.Rooms;
namespace AstraRegent;

[Flags]
internal enum ScenePart { None=0,Map=1,Shop=2,Merchant=4,Camp=8,Rewards=16,Events=32,Selector=64 }

internal static partial class MoonInterface {
    // ArkUI snapshots its modules at startup. Read the same choices once,
    // never load its assembly ourselves, call a setter or save its preferences.
    static readonly HashSet<string> arkDisabled=new(StringComparer.Ordinal);
    static void LoadArkModules(){
        arkDisabled.Clear();
        if(!ArkUIActive||!Godot.FileAccess.FileExists("user://ArkUI.cfg"))return;
        try{
            using var cfg=new ConfigFile();
            if(cfg.Load("user://ArkUI.cfg")!=Error.Ok||!cfg.HasSection("modules"))return;
            foreach(var key in cfg.GetSectionKeys("modules")){
                var v=cfg.GetValue("modules",key,true);
                if(v.VariantType==Variant.Type.Bool&&!v.AsBool())arkDisabled.Add(key);
            }
            // Older files only have the menus choice. ArkUI 1.0.8 inherits
            // that value until charselect is explicitly set.
            if(!cfg.HasSectionKey("modules","charselect")&&arkDisabled.Contains("menus"))
                arkDisabled.Add("charselect");
        }catch(Exception e){
            arkDisabled.Clear();
            GD.Print("[AstraRegent] ArkUI preferences unavailable, using defaults: "+e.GetType().Name);
        }
    }
    static bool Ark(string key)=>ArkUIActive&&!arkDisabled.Contains(key);
    internal static bool ArkFrames=>Ark("cardframes");
    internal static bool ArkHud=>Ark("hud");
    internal static bool ArkSelector=>Ark("charselect");
    // Areas without an Astra scene switch defer to the matching ArkUI module.
    // The individual scene switches below have priority over whole-room groups.
    static bool UsesArkLayout(Control host){
        if(!ArkUIActive)return false;
        return host.GetType().Name switch{
            "NMainMenu" or "NMainMenuTextButton" or "NMainMenuContinueButton" or
            "NMultiplayerHostSubmenu" or "NSingleplayerSubmenu" or "NMultiplayerSubmenu" or
            "NSubmenuButton" or "NTimelineScreen"=>Ark("menus"),
            "NCharacterSelectScreen" or "NCharacterSelectButton" or "NBlitzScreen" or
            "NDreadScreen" or "NCustomRunScreen" or "NDailyRunScreen"=>ArkSelector,
            "NGameOverScreen"=>Ark("gameover"),
            "NCompendiumSubmenu" or "NCompendiumBottomButton" or "NShortSubmenuButton"=>Ark("compendium"),
            "NSettingsTab" or "NSettingsScreen" or "NSettingsPanel" or "NPauseMenu" or "NPauseMenuButton"=>Ark("settings"),
            "NTopBar" or "NHealthBar" or "NEndTurnButton" or "NinePatchRect"=>ArkHud,
            "NRelicInventoryHolder" or "NEnergyCounter" or "NDeckViewScreen" or "NDrawPileButton" or "NDiscardPileButton"=>Ark("character"),
            "NCombatStartBanner" or "NPlayerTurnBanner" or "NEnemyTurnBanner"=>Ark("banners"),
            "NConfirmButton" or "NBackButton" or "NProceedButton" when LensParent(host)=>ArkSelector,
            _=>true
        };
    }
    static bool ArkFallback(ScenePart part)=>part switch{
        ScenePart.Map=>Ark("map"),ScenePart.Events=>Ark("events"),
        ScenePart.Merchant=>false,ScenePart.Selector=>ArkSelector,
        _=>Ark("rooms")
    };
    // Only mask visual decorations in the region covered by this lease.
    // The other renderer stays attached. Its drawing, selections and updates
    // are available as soon as Astra gives up the scene. Never write ArkUI.cfg.
    static void ShareScene(Lease owner){
        var host=owner.Host;
        var kind=host.GetType().Name;
        if(kind is not ("NMapScreen" or "NEventLayout" or "NStandardMerchantRoom" or "NRewardsScreen" or
            "NTreasureRoom" or "NRestSiteRoom" or "NCardRewardSelectionScreen"))return;
        if(kind=="NStandardMerchantRoom"&&!AstraSettings.Current.ThemeShop)return;
        if(tree is not {} source)return;
        var saved=new Dictionary<CanvasItem,uint>();
        void Cover(Node node){
            if(node is not CanvasItem c||c.VisibilityLayer==0||!host.IsAncestorOf(c))return;
            string id=c.Name.ToString();
            if(!id.StartsWith("Ark",StringComparison.Ordinal))return;
            bool decorate=kind switch{
                "NMapScreen"=>id is "ArkMapUnder" or "ArkMapDiorama" or "ArkMapLines" or "ArkMapFog" or "ArkMapNear" or
                    "ArkPaper" or "ArkLightDim" or "ArkActTitle" or "ArkActBand" or "ArkFrame" or "ArkPulse" or "ArkReticle" or
                    "ArkLegendCard" or "ArkLegendRow" or "ArkShare" or "ArkToolCell" or "ArkToolTray",
                "NStandardMerchantRoom"=>id is "ArkProcurement" or "ArkPriceTag",
                "NEventLayout"=>id is "ArkOption" or "ArkEventPanel" or "ArkEventPaper",
                "NRestSiteRoom"=>id=="ArkFacility",
                "NRewardsScreen" or "NTreasureRoom" or "NCardRewardSelectionScreen"=>id is "ArkMissionStrip" or "ArkReportPanel",
                _=>false
            };
            if(!decorate)return;
            saved.TryAdd(c,c.VisibilityLayer);
            c.VisibilityLayer=0;
        }
        void Added(Node node){
            if(node is CanvasItem item&&item.Name.ToString().StartsWith("Ark",StringComparison.Ordinal))Cover(item);
        }
        void Removed(Node node){
            if(node is CanvasItem c&&saved.Remove(c,out var mask)&&c.VisibilityLayer==0)c.VisibilityLayer=mask;
        }
        source.NodeAdded+=Added;
        source.NodeRemoved+=Removed;
        owner.Retain(()=>{
            if(GodotObject.IsInstanceValid(source)){
                source.NodeAdded-=Added;
                source.NodeRemoved-=Removed;
            }
            foreach(var (item,mask) in saved)
                if(GodotObject.IsInstanceValid(item)&&item.VisibilityLayer==0)item.VisibilityLayer=mask;
            saved.Clear();
        });
        foreach(var node in host.FindChildren("Ark*","",true,false))Cover(node);
    }
    // An overlay can live outside the current room (notably an upgrade,
    // removal, or an open map). Follow the actual owner of each control.
    static ScenePart SceneParts(Control n){
        if(n.GetType().Name is "NCharacterSelectScreen" or "NBlitzScreen" or "NDreadScreen" or
           "NCustomRunScreen" or "NDailyRunScreen" or "NCharacterSelectButton" || LensParent(n))return ScenePart.Selector;
        switch(n.GetType().Name){
            case "NMapScreen":return ScenePart.Map;
            case "NEventLayout":return ScenePart.Events;
            case "NAncientDialogueLine" when ArkUIActive:return ScenePart.Events;
            case "NCardRewardSelectionScreen" or "NCardRewardAlternativeButton" when ArkUIActive:return ScenePart.Rewards;
            case "NRewardsScreen":case "NRewardButton":
            case "NTreasureRoom":case "NTreasureRoomRelicHolder":
                return ScenePart.Rewards;
            case "NStandardMerchantRoom":case "NMerchantInventory":
                return ScenePart.Shop|ScenePart.Merchant;
            case "NRestSiteRoom":case "NRestSiteButton":
                return ScenePart.Camp;
            case "NBackButton":case "NConfirmButton":case "NProceedButton":
            case "NCardGrid":case "NCardViewSortButton":case "NUpgradePreview":
            case "NDeckUpgradeSelectScreen":case "NDeckCardSelectScreen":case "NCommonBanner":
                for(Node? owner=n;owner!=null;owner=owner.GetParent()){
                    switch(owner.GetType().Name){
                        case "NMapScreen":return ScenePart.Map;
                        case "NMerchantInventory":case "NStandardMerchantRoom":return ScenePart.Shop;
                        case "NRestSiteRoom":return ScenePart.Camp;
                        case "NDeckUpgradeSelectScreen":case "NDeckCardSelectScreen":
                            return run?.CurrentRoom?.RoomType switch{
                                RoomType.RestSite=>ScenePart.Camp, RoomType.Shop=>ScenePart.Shop, _=>ScenePart.None
                            };
                        case "NRewardsScreen":case "NTreasureRoom":return ScenePart.Rewards;
                        case "NCardRewardSelectionScreen" when ArkUIActive:return ScenePart.Rewards;
                        case "NDeckViewScreen":case "NCardRewardSelectionScreen":return ScenePart.None;
                    }
                }
                break;
        }
        return ScenePart.None;
    }
}

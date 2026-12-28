using Godot;
using MegaCrit.Sts2.Core.Rooms;
namespace AstraRegent;

[Flags]
internal enum ScenePart { None=0,Map=1,Shop=2,Merchant=4,Camp=8,Rewards=16,Events=32 }

internal static partial class MoonInterface {
    // An overlay can live outside the current room (notably an upgrade,
    // removal, or an open map). Follow the actual owner of each control.
    static ScenePart SceneParts(Control n){
        switch(n.GetType().Name){
            case "NMapScreen":return ScenePart.Map;
            case "NEventLayout":return ScenePart.Events;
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
                        case "NDeckViewScreen":case "NCardRewardSelectionScreen":return ScenePart.None;
                    }
                }
                break;
        }
        return ScenePart.None;
    }
}

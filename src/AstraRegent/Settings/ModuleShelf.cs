using Godot;
using MegaCrit.Sts2.Core.Localization;


namespace AstraRegent;

internal static partial class MoonInterface
{
    // Module definitions shared by the dedicated settings page.

    sealed record SwitchInfo(ModuleArea Feature,int Icon,string Cn,string Tw,string En);
    static readonly SwitchInfo[] ShelfOptions=[
        new(ModuleArea.Characters,6,"龙姬形象","龍姬形象","Character"),
        new(ModuleArea.Presentation,1,"战斗演出","戰鬥演出","Combat effects"),
        new(ModuleArea.Art,12,"卡牌插画","卡牌插畫","Card art"),
        new(ModuleArea.Frames,7,"卡牌边框","卡牌邊框","Card frames"),
        new(ModuleArea.Theme,11,"界面主题","介面主題","Interface theme"),
        new(ModuleArea.Icons,8,"界面图标","介面圖示","UI icons"),
        new(ModuleArea.Sound,5,"专属音效","專屬音效","Sound effects"),
        new(ModuleArea.Text,15,"简中剧情","簡中劇情","Chinese text")
    ];
    static string SummaryOf(ModuleArea feature,string lang){
        var prefs=AstraSettings.Current;
        string L(string cn,string tw,string en)=>lang switch{"zhs"=>cn,"zht"=>tw,_=>en};
        return feature switch{
            ModuleArea.Theme or ModuleArea.Frames when ArkUIActive=>L("由 ArkUI 管理","由 ArkUI 管理","Managed by ArkUI"),
            ModuleArea.Characters when !prefs.CharacterLayer||!prefs.EnableCombatModel=>L("原版储君","原版儲君","Regent"),
            ModuleArea.Characters=>prefs.CombatModelStyle==1?L("月辉王座 HD","月輝王座 HD","Moon Throne HD"):L("工坊经典","工坊經典","Classic"),
            ModuleArea.Presentation=>(prefs.FxTier switch{0=>L("柔和","柔和","Soft"),2=>L("华丽","華麗","Radiant"),_=>L("标准","標準","Standard")})+
                L(" · 斩杀 "," · 斬殺 "," · Finisher ")+(prefs.KillShowSpeedPct/100m).ToString("0.##",System.Globalization.CultureInfo.InvariantCulture)+"×",
            ModuleArea.Art when !ModulePolicy.ArtPresent=>L("未安装卡面包","未安裝卡面包","Card art pack not installed"),
            ModuleArea.Art when prefs.CardArtStyle==CardArtStyles.Vanilla=>L("原版插画","原版插畫","Original art"),
            ModuleArea.Art=>prefs.CardArtStyle==5?L("星穹绘卷 HD","星穹繪卷 HD","Star Scroll HD"):L("星穹一瞬","星穹一瞬","Stellar Moment"),
            ModuleArea.Frames when prefs.CardFrameStyle==2=>L("原版边框","原版邊框","Original frames"),
            ModuleArea.Frames=>prefs.CardFrameStyle==1?L("月白星银","月白星銀","Moon Silver"):L("星夜靛蓝","星夜靛藍","Midnight Indigo"),
            ModuleArea.Theme=>all?L("全部角色","全部角色","All characters"):L("仅储君","僅儲君","Regent only"),
            ModuleArea.Icons=>ModulePolicy.ExtraIconsPresent?L("头像、战斗图标和遗物","頭像、戰鬥圖示和遺物","Portraits, HUD and relics"):L("头像、战斗图标 · 未装图标包","頭像、戰鬥圖示 · 未裝圖示包","Portraits and HUD · no relic pack"),
            ModuleArea.Sound=>L("音效 ","音效 ","FX ")+prefs.SfxVolume+"% · "+L("语音 ","語音 ","Voice ")+(prefs.VoiceEnabled?prefs.VoiceChance+"%":L("关","關","Off")),
            ModuleArea.Text when !ModulePolicy.TextPresent=>L("未安装文本包","未安裝文字包","Text pack not installed"),
            ModuleArea.Text=>L("角色介绍、台词与时间线","僅簡體中文生效","Simplified Chinese only"),
            _=>""
        };
    }
    static void SoundIcon(Control c,Vector2 p,bool on){
        var gold=on?Col("ebbf79"):Col("8c96ae");
        var light=on?Col("ffe7b0"):Col("c2cada");
        var blue=on?Col("697ba9"):Col("515972");
        Vector2 P(int x,int y)=>p+new Vector2(x,y);
        Vector2[] horn=[P(-24,-7),P(-16,-7),P(-4,-17),P(-1,-17),P(-1,17),P(-4,17),P(-16,7),P(-24,7),P(-24,-7)];
        c.DrawColoredPolygon(horn[..^1],blue);
        c.DrawPolyline(horn,gold,2.3f,true);
        c.DrawLine(P(-16,-7),P(-16,7),light,2,true);
        c.DrawLine(P(-6,-12),P(-6,12),Alpha(light,.79f),1.8f,true);
        foreach(int r in new[]{11,19,27})c.DrawArc(p-new Vector2(3,0),r,-.74f,.74f,20,r==19?light:gold,2.75f,true);
    }
}

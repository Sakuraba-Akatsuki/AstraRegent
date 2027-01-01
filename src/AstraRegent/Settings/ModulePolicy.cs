using Godot;
namespace AstraRegent;

// These are runtime interests, not additional installation packages.
[Flags]
internal enum ModuleArea {
    None=0, Characters=1, Presentation=2, Art=4, Frames=8, Icons=16,
    Theme=32, Sound=64, Text=128, Scenes=256, Counters=512, Detail=1024, Wardrobe=2048,
    EnergySkin=4096,
    Script=Characters|Presentation|Art|Frames|Icons|Sound|Text|Counters|Detail|EnergySkin,
    All=Script|Theme|Scenes|Wardrobe
}

internal static class ModulePolicy {
    internal static bool Effects=>AstraSettings.Current.PresentationLayer&&AstraSettings.Current.EnableCardVfx;
    internal static bool Finishers=>AstraSettings.Current.PresentationLayer&&AstraSettings.Current.EnableKillShow;
    internal static bool ArtPresent=>Godot.FileAccess.FileExists("res://astra_regent_cards/vanilla_map.json")||
        ResourceLoader.Exists("res://astra_regent_cards/seven_stars.png");
    internal static bool TextPresent=>Godot.FileAccess.FileExists("res://astra_regent_text/swap.json");
    internal static bool ExtraIconsPresent=>Godot.FileAccess.FileExists("res://astra_regent/relics/divine_right.ctex");
    internal static ModuleArea Changes(AstraSettingsData a,AstraSettingsData b){
        var m=ModuleArea.None;
        if(a.CharacterLayer!=b.CharacterLayer||a.EnableCombatModel!=b.EnableCombatModel||
           a.CombatModelStyle!=b.CombatModelStyle||a.EnableSovereignBlade!=b.EnableSovereignBlade||
           a.EnableMerchant!=b.EnableMerchant||a.EnableRestSite!=b.EnableRestSite||a.EnableCharSelect!=b.EnableCharSelect)
            m|=ModuleArea.Characters;
        if(a.PresentationLayer!=b.PresentationLayer||a.EnableCardVfx!=b.EnableCardVfx||a.EnableAstralWings!=b.EnableAstralWings||
           a.RegentFxCompat!=b.RegentFxCompat||a.EnableCutin!=b.EnableCutin||a.EnableKillShow!=b.EnableKillShow||
           a.KillShowMinDamage!=b.KillShowMinDamage||a.KillShowSpeedPct!=b.KillShowSpeedPct||
           a.KillShowReportSeconds!=b.KillShowReportSeconds||a.EnableDeathShow!=b.EnableDeathShow)
            m|=ModuleArea.Presentation;
        if(a.FxTier!=b.FxTier)m|=ModuleArea.Detail;
        if(a.CardFrameStyle!=b.CardFrameStyle)m|=ModuleArea.Frames;
        if(a.CardArtStyle!=b.CardArtStyle)m|=ModuleArea.Art;
        if(a.EnableUiIcons!=b.EnableUiIcons)m|=ModuleArea.Icons;
        if(a.EnableSfx!=b.EnableSfx||a.SfxVolume!=b.SfxVolume||a.VoiceEnabled!=b.VoiceEnabled||a.VoiceVolume!=b.VoiceVolume||a.VoiceChance!=b.VoiceChance||a.VoiceSubtitles!=b.VoiceSubtitles||a.VoiceIdle!=b.VoiceIdle||a.VoiceShort!=b.VoiceShort)m|=ModuleArea.Sound;
        if(a.EnableCustomText!=b.EnableCustomText)m|=ModuleArea.Text;
        if(a.EnableEnergyOrb!=b.EnableEnergyOrb)m|=ModuleArea.EnergySkin;
        if(a.EnableStarCounter!=b.EnableStarCounter||
           a.EnableUiDragZoom!=b.EnableUiDragZoom||a.OrbOffsetX!=b.OrbOffsetX||a.OrbOffsetY!=b.OrbOffsetY||
           a.OrbScalePct!=b.OrbScalePct||a.StarOffsetX!=b.StarOffsetX||a.StarOffsetY!=b.StarOffsetY||
           a.StarScalePct!=b.StarScalePct)m|=ModuleArea.Counters;
        if(a.HideSelectControls!=b.HideSelectControls)m|=ModuleArea.Wardrobe;
        if(a.ThemeSelector!=b.ThemeSelector||a.ThemeMap!=b.ThemeMap||a.ThemeShop!=b.ThemeShop||a.ThemeMerchant!=b.ThemeMerchant||a.ThemeCamp!=b.ThemeCamp||
           a.ThemeRewards!=b.ThemeRewards||a.ThemeEvents!=b.ThemeEvents)
            m|=ModuleArea.Scenes;
        return m;
    }
    internal static bool Enabled(ModuleArea part){
        var c=AstraSettings.Current;
        return part switch{
            ModuleArea.Characters=>c.CharacterLayer,
            ModuleArea.Presentation=>c.PresentationLayer,
            ModuleArea.Art=>c.CardArtStyle!=CardArtStyles.Vanilla&&ArtPresent,
            ModuleArea.Frames=>!MoonInterface.ArkFrames&&c.CardFrameStyle!=2,
            ModuleArea.Icons=>c.EnableUiIcons,
            ModuleArea.Theme=>MoonInterface.ThemeOn,
            ModuleArea.Sound=>c.EnableSfx,
            ModuleArea.Text=>c.EnableCustomText&&TextPresent,
            _=>false
        };
    }
    internal static void Set(ModuleArea part,bool on){
        var c=AstraSettings.Current;
        switch(part){
            case ModuleArea.Characters:c.CharacterLayer=on;break;
            case ModuleArea.Presentation:c.PresentationLayer=on;break;
            case ModuleArea.Art:
                if(!ArtPresent)return;
                c.CardArtStyle=on?c.LastCardArtStyle:CardArtStyles.Vanilla;break;
            case ModuleArea.Frames:c.CardFrameStyle=on?c.LastCardFrameStyle:2;break;
            case ModuleArea.Icons:c.EnableUiIcons=on;break;
            case ModuleArea.Theme:MoonInterface.SetTheme(on);return;
            case ModuleArea.Sound:c.EnableSfx=on;break;
            case ModuleArea.Text:
                if(!TextPresent)return;
                c.EnableCustomText=on;break;
            default:throw new ArgumentOutOfRangeException(nameof(part));
        }
        AstraSettings.NotifyChanged();
    }
}

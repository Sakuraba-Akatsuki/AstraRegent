using STS2RitsuLib.Settings;
using STS2RitsuLib.Utils.Persistence;

namespace AstraRegent.RitsuBridge;

public sealed class RitsuSettingsBridge
{
    private static bool _registered;
    private RitsuSettingsBridge() { }

    private static IModSettingsValueBinding<bool> BoolBind(string key, Func<bool> get, Action<bool> set) =>
        ModSettingsBindings.Callback(AstraSettings.ModId, key, get, v => { set(v); AstraSettings.NotifyChanged(); }, AstraSettings.Save, SaveScope.Global);

    private static IModSettingsValueBinding<int> IntBind(string key, Func<int> get, Action<int> set) =>
        ModSettingsBindings.Callback(AstraSettings.ModId, key, get, v => { set(v); AstraSettings.NotifyChanged(); }, AstraSettings.Save, SaveScope.Global);

    public static void Register()
    {
        if (_registered) return;

        ModSettingsRegistry.RegisterModDisplayName(AstraSettings.ModId, ModSettingsText.Literal("Astra（星穹龙姬）"));
        // BaseLib inspects field types even when RitsuLib isn't installed. An
        // instance method group keeps Ritsu-specific delegates local to registration.
        ModSettingsRegistry.Register(AstraSettings.ModId, new RitsuSettingsBridge().BuildPage, "main");
        _registered = true;
    }

    private void BuildPage(ModSettingsPageBuilder page)
    {
        page.WithTitle(ModSettingsText.Literal("Astra（星穹龙姬）· 储君外观设置"))
            .WithDescription(ModSettingsText.Literal("可单独切换角色外观、战斗特效、卡面、卡框和音效。启用卡面包后，也可在卡牌详情页切换整套插画。"))
            .AddSection("visuals", Visuals)
            .AddSection("scene_skins", SceneSkins)
            .AddSection("combat_fx", CombatFx)
            .AddSection("ui_frames", UiFrames)
            .AddSection("audio_text", AudioText);
    }

    private void SceneSkins(ModSettingsSectionBuilder sec)
    {
        var lang=MegaCrit.Sts2.Core.Localization.LocManager.Instance?.Language??"zhs";
        sec.WithTitle(ModSettingsText.Literal(ScenePreferences.Section(lang)));
        foreach(var part in ScenePreferences.Items)
            sec.AddToggle(part.Key, ModSettingsText.Literal(part.Label(lang)),
                BoolBind(part.Key,()=>part.Read(AstraSettings.Current),v=>part.Write(AstraSettings.Current,v)),
                ModSettingsText.Literal(part.Help(lang)));
    }

    private void Visuals(ModSettingsSectionBuilder sec)
    {
        sec.WithTitle(ModSettingsText.Literal("角色外观"))
           .AddToggle("character_layer",ModSettingsText.Literal("龙姬形象总开关"),
               BoolBind("character_layer",()=>AstraSettings.Current.CharacterLayer,v=>AstraSettings.Current.CharacterLayer=v),
               ModSettingsText.Literal("保留模型、圣剑、选人、商店与营火角色的分项设置。"))
           .AddToggle("enable_combat_model", ModSettingsText.Literal("启用龙姬战斗模型"),
               BoolBind("enable_combat_model", () => AstraSettings.Current.EnableCombatModel, v => AstraSettings.Current.EnableCombatModel = v),
               ModSettingsText.Literal("关闭后战斗形象切回原版储君。"))
           .AddChoice("combat_model_style", ModSettingsText.Literal("龙姬战斗模型"),
               IntBind("combat_model_style", () => AstraSettings.Current.CombatModelStyle, v => AstraSettings.Current.CombatModelStyle = v),
               new[] {
                   new ModSettingsChoiceOption<int>(0, ModSettingsText.Literal("工坊经典")),
                   new ModSettingsChoiceOption<int>(1, ModSettingsText.Literal("月辉王座 HD"))
               })
           .AddToggle("enable_sovereign_blade", ModSettingsText.Literal("星轨圣剑（君王之剑外观）"),
               BoolBind("enable_sovereign_blade", () => AstraSettings.Current.EnableSovereignBlade, v => AstraSettings.Current.EnableSovereignBlade = v),
               ModSettingsText.Literal("替换为银白星晶星轨圣剑与旋转天体仪羽翼光环。"))
           .AddToggle("enable_char_select", ModSettingsText.Literal("选人界面星海背景"),
               BoolBind("enable_char_select", () => AstraSettings.Current.EnableCharSelect, v => AstraSettings.Current.EnableCharSelect = v))
           .AddToggle("enable_rest_site", ModSettingsText.Literal("休息时的玩家立绘"),
               BoolBind("enable_rest_site", () => AstraSettings.Current.EnableRestSite, v => AstraSettings.Current.EnableRestSite = v))
           .AddToggle("enable_merchant", ModSettingsText.Literal("商店里的玩家立绘"),
               BoolBind("enable_merchant", () => AstraSettings.Current.EnableMerchant, v => AstraSettings.Current.EnableMerchant = v));
    }

    private void CombatFx(ModSettingsSectionBuilder sec)
    {
        sec.WithTitle(ModSettingsText.Literal("战斗演出与特效"))
           .AddToggle("presentation_layer",ModSettingsText.Literal("战斗演出总开关"),
               BoolBind("presentation_layer",()=>AstraSettings.Current.PresentationLayer,v=>AstraSettings.Current.PresentationLayer=v),
               ModSettingsText.Literal("统一停用或恢复出牌特效、特写、斩杀和战败演出。"))
           .AddToggle("enable_card_vfx", ModSettingsText.Literal("出牌星轨特效与拖尾"),
               BoolBind("enable_card_vfx", () => AstraSettings.Current.EnableCardVfx, v => AstraSettings.Current.EnableCardVfx = v))
           .AddToggle("enable_astral_wings",ModSettingsText.Literal("辉星星翼"),
               BoolBind("enable_astral_wings",()=>AstraSettings.Current.EnableAstralWings,v=>AstraSettings.Current.EnableAstralWings=v),
               ModSettingsText.Literal("6 颗连星，12 颗展翼，消耗时星光归掌。保留原辉星计数。"))
           .AddChoice("fx_tier", ModSettingsText.Literal("特效画质与亮度档位"),
               IntBind("fx_tier", () => AstraSettings.Current.FxTier, v => AstraSettings.Current.FxTier = v),
               new[]
               {
                   new ModSettingsChoiceOption<int>(0, ModSettingsText.Literal("柔和（低）")),
                   new ModSettingsChoiceOption<int>(1, ModSettingsText.Literal("标准（中）")),
                   new ModSettingsChoiceOption<int>(2, ModSettingsText.Literal("华丽（高）")),
               },
               ModSettingsText.Literal("战斗中也可在能量球或星辰仪上点右键快捷切换。"))
           .AddToggle("regentfx_compat", ModSettingsText.Literal("RegentFX（万象辉星）共存模式"),
               BoolBind("regentfx_compat", () => AstraSettings.Current.RegentFxCompat, v => AstraSettings.Current.RegentFxCompat = v),
               ModSettingsText.Literal("开启后让出敌人侧大型卡牌特效给 RegentFX，仅保留 Astra 本体动作、圣剑、星环与表情切入。"))
           .AddToggle("enable_cutin", ModSettingsText.Literal("5 种核心半身表情 Cut-in 切入"),
               BoolBind("enable_cutin", () => AstraSettings.Current.EnableCutin, v => AstraSettings.Current.EnableCutin = v))
           .AddToggle("enable_kill_show", ModSettingsText.Literal("王剑与星辰 · 全屏斩杀演出"),
               BoolBind("enable_kill_show", () => AstraSettings.Current.EnableKillShow, v => AstraSettings.Current.EnableKillShow = v),
               ModSettingsText.Literal("单人清场并达到总伤门槛时，星空题材触发星海成局，其余触发君王之剑。可用键鼠或手柄跳过。"))
           .AddIntSlider("kill_show_min_damage", ModSettingsText.Literal("斩杀演出最低总伤阈值"),
               IntBind("kill_show_min_damage", () => AstraSettings.Current.KillShowMinDamage, v => AstraSettings.Current.KillShowMinDamage = v),
               0, 300, 5, v => v == 0 ? "任意伤害" : $"{v}+ 总伤",
               ModSettingsText.Literal("整次致死攻击结算总伤害（含多段总和与溢出伤害）达到此阈值时统一触发神罚演出；设为 0 则任意终结伤害均可触发。"))
           .AddIntSlider("kill_show_speed_pct", ModSettingsText.Literal("斩杀播放速度"),
               IntBind("kill_show_speed_pct", () => AstraSettings.Current.KillShowSpeedPct, v => AstraSettings.Current.KillShowSpeedPct = v),
               100, 150, 25, v => v switch { 125 => "1.25×", 150 => "1.5×", _ => "1×（原速）" },
               ModSettingsText.Literal("王剑和星辰共用此设置，下次斩杀生效。战斗速度和战报停留时间不变。"))
           .AddIntSlider("kill_show_report_seconds", ModSettingsText.Literal("斩杀战报停留时间"),
               IntBind("kill_show_report_seconds", () => AstraSettings.Current.KillShowReportSeconds, v => AstraSettings.Current.KillShowReportSeconds = v),
               2, 10, 1, v => $"{v} 秒",
               ModSettingsText.Literal("战报出现后按所选秒数返回奖励。可提前按空格或 Esc 跳过。"))
           .AddToggle("enable_death_show", ModSettingsText.Literal("战败演出"),
               BoolBind("enable_death_show", () => AstraSettings.Current.EnableDeathShow, v => AstraSettings.Current.EnableDeathShow = v),
               ModSettingsText.Literal("月辉王座 HD 阵亡时，龙姬和王座依次化作星尘。关闭后龙姬淡出，保留空王座。工坊经典沿用原有战败动画，关闭后不播放星环和镜头特效。"));
    }

    private void UiFrames(ModSettingsSectionBuilder sec)
    {
        sec.WithTitle(ModSettingsText.Literal("战斗界面与卡框配色"))
           .AddToggle("enable_energy_orb", ModSettingsText.Literal("星盘能量核（能量球）"),
               BoolBind("enable_energy_orb", () => AstraSettings.Current.EnableEnergyOrb, v => AstraSettings.Current.EnableEnergyOrb = v))
           .AddToggle("enable_star_counter", ModSettingsText.Literal("土星环星辰仪（星辰计数器）"),
               BoolBind("enable_star_counter", () => AstraSettings.Current.EnableStarCounter, v => AstraSettings.Current.EnableStarCounter = v))
           .AddToggle("enable_ui_drag_zoom", ModSettingsText.Literal("允许拖拽、滚轮缩放与右键切档"),
               BoolBind("enable_ui_drag_zoom", () => AstraSettings.Current.EnableUiDragZoom, v => AstraSettings.Current.EnableUiDragZoom = v))
           .AddChoice("card_frame_style", ModSettingsText.Literal("储君卡框配色"),
               IntBind("card_frame_style", () => AstraSettings.Current.CardFrameStyle, v => AstraSettings.Current.CardFrameStyle = v),
               new[]
               {
                   new ModSettingsChoiceOption<int>(0, ModSettingsText.Literal("星夜靛蓝（推荐）")),
                   new ModSettingsChoiceOption<int>(1, ModSettingsText.Literal("月白星银")),
                   new ModSettingsChoiceOption<int>(2, ModSettingsText.Literal("储君原版")),
               })
           .AddChoice("card_art_style", ModSettingsText.Literal("储君卡面风格"),
               IntBind("card_art_style", () => AstraSettings.Current.CardArtStyle, v => AstraSettings.Current.CardArtStyle = v),
               new[]
               {
                   new ModSettingsChoiceOption<int>(0, ModSettingsText.Literal("星穹一瞬")),
                   new ModSettingsChoiceOption<int>(5, ModSettingsText.Literal("星穹绘卷·高清")),
                   new ModSettingsChoiceOption<int>(6, ModSettingsText.Literal("储君原版")),
               },
                ModSettingsText.Literal("需启用卡面包。星穹一瞬和高清星穹绘卷各覆盖 95 张牌，卡面与卡框可分开切换。"))
           .AddToggle("enable_ui_icons", ModSettingsText.Literal("头像、玩家标记、战斗与遗物图标"),
               BoolBind("enable_ui_icons", () => AstraSettings.Current.EnableUiIcons, v => AstraSettings.Current.EnableUiIcons = v));
    }

    private void AudioText(ModSettingsSectionBuilder sec)
    {
        sec.WithTitle(ModSettingsText.Literal("音效与文本"))
           .AddToggle("enable_sfx", ModSettingsText.Literal("星穹专属音效"),
               BoolBind("enable_sfx", () => AstraSettings.Current.EnableSfx, v => AstraSettings.Current.EnableSfx = v))
           .AddIntSlider("sfx_volume", ModSettingsText.Literal("专属音效音量"),
               IntBind("sfx_volume", () => AstraSettings.Current.SfxVolume, v => AstraSettings.Current.SfxVolume = v),
               10, 130, 5, v => $"{v}%")
           .AddToggle("enable_custom_text", ModSettingsText.Literal("简体中文 Astra 人设与时间线文本"),
               BoolBind("enable_custom_text", () => AstraSettings.Current.EnableCustomText, v => AstraSettings.Current.EnableCustomText = v));
    }
}

using System.Reflection;
using BaseLib.Config;
using HarmonyLib;

namespace AstraRegent.BaseLibBridge;

// A plain property surface. Deriving a mod type from SimpleModConfig would make
// Assembly.GetTypes() fail at game startup for anyone without BaseLib.
public static class AstraBaseLibConfig
{
    public enum FxTierEnum { Soft = 0, Standard = 1, Radiant = 2 }
    public enum ModelChoice { WorkshopClassic = 0, MoonThrone = 1 }
    public enum CardFrameEnum { StarryIndigo = 0, MoonlitSilver = 1, VanillaOrange = 2 }

    private static AstraSettingsData Values => AstraSettings.Current;

    private static void ValueChanged()
    {
        AstraSettings.NotifyChanged();
    }

    [ConfigSection("Visuals")]
    public static bool CharacterLayer
    {
        get => Values.CharacterLayer;
        set { Values.CharacterLayer = value; ValueChanged(); }
    }

    public static bool EnableCombatModel
    {
        get => Values.EnableCombatModel;
        set { Values.EnableCombatModel = value; ValueChanged(); }
    }

    public static ModelChoice CombatModelStyle
    {
        get => (ModelChoice)Values.CombatModelStyle;
        set { Values.CombatModelStyle = (int)value; ValueChanged(); }
    }

    public static bool EnableSovereignBlade
    {
        get => Values.EnableSovereignBlade;
        set { Values.EnableSovereignBlade = value; ValueChanged(); }
    }

    public static bool EnableCharSelect
    {
        get => Values.EnableCharSelect;
        set { Values.EnableCharSelect = value; ValueChanged(); }
    }

    public static bool EnableRestSite
    {
        get => Values.EnableRestSite;
        set { Values.EnableRestSite = value; ValueChanged(); }
    }

    public static bool EnableMerchant
    {
        get => Values.EnableMerchant;
        set { Values.EnableMerchant = value; ValueChanged(); }
    }

    [ConfigSection("SceneSkins")]
    public static bool ThemeMap
    {
        get => Values.ThemeMap;
        set { Values.ThemeMap = value; ValueChanged(); }
    }
    public static bool ThemeShop
    {
        get => Values.ThemeShop;
        set { Values.ThemeShop = value; ValueChanged(); }
    }
    public static bool ThemeMerchant
    {
        get => Values.ThemeMerchant;
        set { Values.ThemeMerchant = value; ValueChanged(); }
    }
    public static bool ThemeCamp
    {
        get => Values.ThemeCamp;
        set { Values.ThemeCamp = value; ValueChanged(); }
    }
    public static bool ThemeRewards
    {
        get => Values.ThemeRewards;
        set { Values.ThemeRewards = value; ValueChanged(); }
    }
    public static bool ThemeEvents
    {
        get => Values.ThemeEvents;
        set { Values.ThemeEvents = value; ValueChanged(); }
    }

    public static bool ThemeSelector
    {
        get => Values.ThemeSelector;
        set { Values.ThemeSelector = value; ValueChanged(); }
    }

    [ConfigSection("CombatFX")]
    public static bool PresentationLayer
    {
        get => Values.PresentationLayer;
        set { Values.PresentationLayer = value; ValueChanged(); }
    }

    public static bool EnableCardVfx
    {
        get => Values.EnableCardVfx;
        set { Values.EnableCardVfx = value; ValueChanged(); }
    }

    public static bool EnableAstralWings
    {
        get => Values.EnableAstralWings;
        set { Values.EnableAstralWings = value; ValueChanged(); }
    }

    public static FxTierEnum FxTier
    {
        get => (FxTierEnum)Math.Clamp(Values.FxTier, 0, 2);
        set { Values.FxTier = (int)value; ValueChanged(); }
    }

    public static bool RegentFxCompat
    {
        get => Values.RegentFxCompat;
        set { Values.RegentFxCompat = value; ValueChanged(); }
    }

    public static bool EnableCutin
    {
        get => Values.EnableCutin;
        set { Values.EnableCutin = value; ValueChanged(); }
    }

    public static bool EnableKillShow
    {
        get => Values.EnableKillShow;
        set { Values.EnableKillShow = value; ValueChanged(); }
    }

    [ConfigSlider(0, 300, 5)]
    public static int KillShowMinDamage
    {
        get => Math.Clamp(Values.KillShowMinDamage, 0, 300);
        set { Values.KillShowMinDamage = Math.Clamp(value, 0, 300); ValueChanged(); }
    }

    [ConfigSlider(100, 150, 25)]
    public static int KillShowSpeedPct
    {
        get => Values.KillShowSpeedPct;
        set { Values.KillShowSpeedPct = value; ValueChanged(); }
    }

    [ConfigSlider(2, 10, 1)]
    public static int KillShowReportSeconds
    {
        get => Values.KillShowReportSeconds;
        set { Values.KillShowReportSeconds = value; ValueChanged(); }
    }

    public static bool EnableDeathShow
    {
        get => Values.EnableDeathShow;
        set { Values.EnableDeathShow = value; ValueChanged(); }
    }

    [ConfigSection("UIAndAudio")]
    public static bool EnableEnergyOrb
    {
        get => Values.EnableEnergyOrb;
        set { Values.EnableEnergyOrb = value; ValueChanged(); }
    }

    public static bool EnableStarCounter
    {
        get => Values.EnableStarCounter;
        set { Values.EnableStarCounter = value; ValueChanged(); }
    }

    public static bool EnableUiDragZoom
    {
        get => Values.EnableUiDragZoom;
        set { Values.EnableUiDragZoom = value; ValueChanged(); }
    }

    public static CardFrameEnum CardFrameStyle
    {
        get => (CardFrameEnum)Math.Clamp(Values.CardFrameStyle, 0, 2);
        set { Values.CardFrameStyle = (int)value; ValueChanged(); }
    }

    public static CardArtChoice CardArtStyle
    {
        get => (CardArtChoice)Values.CardArtStyle;
        set { Values.CardArtStyle = (int)value; ValueChanged(); }
    }

    public static bool EnableSfx
    {
        get => Values.EnableSfx;
        set { Values.EnableSfx = value; ValueChanged(); }
    }

    [ConfigSlider(10, 130, 5)]
    public static int SfxVolume
    {
        get => Values.SfxVolume;
        set { Values.SfxVolume = Math.Clamp(value, 10, 130); ValueChanged(); }
    }

    public static bool EnableUiIcons
    {
        get => Values.EnableUiIcons;
        set { Values.EnableUiIcons = value; ValueChanged(); }
    }

    public static bool EnableCustomText
    {
        get => Values.EnableCustomText;
        set { Values.EnableCustomText = value; ValueChanged(); }
    }
}

public static class BaseLibSettingsBridge
{
    private const string HostId = "com.astraregent.menu";
    private static object? _menu;
    [ThreadStatic] private static bool _creating;
    private static Type? _simple;

    // BaseLib v3 builds its form from static properties on the runtime type.
    // Scope both hooks to our one new menu. No other mod's config is edited.
    private static bool InitOurs(object __instance)
    {
        if (!_creating || __instance.GetType() != _simple || _menu != null) return true;
        _menu = __instance;
        return false; // AstraSettings already loaded JSON or migrated the legacy .cfg
    }

    private static void UseOurProperties(object __instance, ref Type __0)
    {
        if (ReferenceEquals(__instance, _menu)) __0 = typeof(AstraBaseLibConfig);
    }

    public static void Register()
    {
        if (_menu != null) return;
        _simple = typeof(SimpleModConfig);
        var baseType = typeof(ModConfig);
        var init = AccessTools.DeclaredMethod(baseType, "Init", Type.EmptyTypes)
            ?? throw new MissingMethodException("ModConfig.Init");
        var members = AccessTools.DeclaredMethod(_simple, "GetFilteredMembers", [typeof(Type)])
            ?? throw new MissingMethodException("SimpleModConfig.GetFilteredMembers");
        FieldInfo Field(string name) => AccessTools.Field(baseType, name) ?? throw new MissingFieldException(name);
        var path = Field("_path");
        var name = Field("_modConfigName");
        var properties = Field("ConfigProperties");
        var defaults = Field("_defaultValues");
        var visible = Field("_hasVisibleSettings");
        var prefix = AccessTools.PropertySetter(baseType, "ModPrefix") ?? throw new MissingMemberException("ModPrefix");
        var harmony = new Harmony(HostId);
        try
        {
            // Suppress only this construction's default file I/O. The regular menu
            // generates all of its rows, slider bindings and reset action itself.
            harmony.Patch(init, prefix: new HarmonyMethod(typeof(BaseLibSettingsBridge), nameof(InitOurs)));
            SimpleModConfig config;
            try
            {
                _creating = true;
                config = new SimpleModConfig();
            }
            finally
            {
                _creating = false;
                harmony.Unpatch(init, HarmonyPatchType.Prefix, HostId);
            }
            if (!ReferenceEquals(_menu, config)) throw new InvalidOperationException("Unexpected BaseLib init sequence.");
            var cfgPath = Godot.ProjectSettings.GlobalizePath("user://mod_configs/AstraRegent.cfg");
            path.SetValue(config, cfgPath);
            name.SetValue(config, AstraSettings.ModId);
            // settings_ui keys use the BaseLib "PREFIX-NAME.title" convention.
            prefix.Invoke(config, ["ASTRA_REGENT-"]);
            var propertyList = (List<PropertyInfo>)properties.GetValue(config)!;
            var reset = (Dictionary<string, object>)defaults.GetValue(config)!;
            var initial = new AstraSettingsData();
            propertyList.Clear();
            foreach (var property in typeof(AstraBaseLibConfig).GetProperties(BindingFlags.Static | BindingFlags.Public))
            {
                object value = typeof(AstraSettingsData).GetProperty(property.Name)!.GetValue(initial)!;
                reset[property.Name] = property.PropertyType.IsEnum ? Enum.ToObject(property.PropertyType, value) : value;
                propertyList.Add(property);
            }
            visible.SetValue(config, true);
            harmony.Patch(members, prefix: new HarmonyMethod(typeof(BaseLibSettingsBridge), nameof(UseOurProperties)));
            ModConfigRegistry.Register(AstraSettings.ModId, config);
            AstraSettings.Changed += () => config.SaveDebounced(250);
        }
        catch
        {
            harmony.Unpatch(members, HarmonyPatchType.Prefix, HostId);
            _menu = null;
            throw;
        }
    }
}

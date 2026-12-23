using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.Json.Serialization;
using Godot;

namespace AstraRegent;

public sealed class AstraSettingsData
{
    public bool EnableCombatModel { get; set; } = true;
    // 0 retains the existing workshop skin when loading a profile from 0.3.6.
    private int _combatModelStyle;
    public int CombatModelStyle { get => _combatModelStyle; set => _combatModelStyle = value == 1 ? 1 : 0; }
    public bool EnableSovereignBlade { get; set; } = true;
    public bool EnableCardVfx { get; set; } = true;
    public bool RegentFxCompat { get; set; } = false;
    public int FxTier { get; set; } = 1; // 0=柔和, 1=标准, 2=华丽
    public bool EnableCutin { get; set; } = true;
    public bool EnableKillShow { get; set; } = true;
    public int KillShowMinDamage { get; set; } = 80;
    // Shared by the two solo finishers. Presentation timing never changes the battle clock.
    public int KillShowSpeedPct { get; set; } = 100;
    public int KillShowReportSeconds { get; set; } = 10;
    public bool EnableDeathShow { get; set; } = true;
    public bool EnableEnergyOrb { get; set; } = true;
    public bool EnableStarCounter { get; set; } = true;
    public bool EnableUiDragZoom { get; set; } = true;
    public int CardFrameStyle { get; set; } = 0; // 0=星夜靛蓝, 1=月白星银, 2=储君原版
    public bool EnableCharSelect { get; set; } = true;
    public bool HideSelectControls { get; set; }
    public bool EnableRestSite { get; set; } = true;
    public bool EnableMerchant { get; set; } = true;
    public bool EnableUiIcons { get; set; } = true;
    public bool EnableSfx { get; set; } = true;
    public int SfxVolume { get; set; } = 85;
    public bool EnableCustomText { get; set; } = true;
    // Keep writing the original toggle for older builds and script consumers.
    public bool EnableCustomCards
    {
        get => CardArtStyle != (int)CardArtChoice.VanillaRegent;
        set
        {
            if (!value) CardArtStyle = (int)CardArtChoice.VanillaRegent;
            else if (!EnableCustomCards) CardArtStyle = (int)CardArtChoice.StellarMoment;
        }
    }

    private int _cardArtStyle;
    public int CardArtStyle
    {
        get => _cardArtStyle;
        set => _cardArtStyle = CardArtStyles.Lookup(value).Id;
    }

    public int OrbOffsetX { get; set; } = 0;
    public int OrbOffsetY { get; set; } = 0;
    public int OrbScalePct { get; set; } = 100;
    public int StarOffsetX { get; set; } = 0;
    public int StarOffsetY { get; set; } = 0;
    public int StarScalePct { get; set; } = 100;
}

public static class AstraSettings
{
    public const string ModId = "AstraRegent";
    private const string SettingsFileName = "astra_regent_settings.json";

    public static AstraSettingsData Current { get; private set; } = new();
    public static event Action? Changed;

    private static readonly JsonSerializerOptions JsonOpts = new()
    {
        WriteIndented = true,
        PropertyNameCaseInsensitive = true,
        DefaultIgnoreCondition = JsonIgnoreCondition.Never
    };

    private static string ResolveSettingsPath()
    {
        try
        {
            var userDir = ProjectSettings.GlobalizePath("user://");
            if (!string.IsNullOrWhiteSpace(userDir) && Directory.Exists(userDir))
                return Path.Combine(userDir, SettingsFileName);
        }
        catch { }

        var asmDir = Path.GetDirectoryName(typeof(AstraSettings).Assembly.Location);
        return Path.Combine(string.IsNullOrWhiteSpace(asmDir) ? "." : asmDir, SettingsFileName);
    }

    public static void Load()
    {
        try
        {
            var path = ResolveSettingsPath();
            if (File.Exists(path))
            {
                var loaded = ReadSettings(File.ReadAllText(path), out bool cardsOnly);
                if (cardsOnly)
                {
                    // Cards alone can create this minimal file before the core's first run.
                    ImportLegacySettings();
                    Current.CardArtStyle = loaded.CardArtStyle;
                    return;
                }
                Current = loaded;
            }
            else
            {
                ImportLegacySettings();
                Save();
            }
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Settings load failed: {ex.Message}");
            Current = new AstraSettingsData();
        }
    }

    private static AstraSettingsData ReadSettings(string text, out bool cardsOnly)
    {
        var json = JsonNode.Parse(text, new JsonNodeOptions { PropertyNameCaseInsensitive = true })?.AsObject()
            ?? throw new JsonException("Expected a settings object.");
        const string styleKey = nameof(AstraSettingsData.CardArtStyle);
        const string toggleKey = nameof(AstraSettingsData.EnableCustomCards);
        // An explicit valid style wins regardless of JSON property order. The
        // standalone module also accepts string values from legacy configs.
        int style = CardArtStyles.Read(json[styleKey]?.ToString(), json[toggleKey]?.ToString());
        bool hasCardPreference = json.Remove(styleKey) | json.Remove(toggleKey);
        cardsOnly = hasCardPreference && json.Count == 0;
        var loaded = json.Deserialize<AstraSettingsData>(JsonOpts)!;
        loaded.CardArtStyle = style;
        Normalize(loaded);
        return loaded;
    }

    public static void Save()
    {
        try
        {
            var path = ResolveSettingsPath();
            var dir = Path.GetDirectoryName(path);
            if (!string.IsNullOrEmpty(dir)) Directory.CreateDirectory(dir);
            File.WriteAllText(path, JsonSerializer.Serialize(Current, JsonOpts));
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Settings save failed: {ex.Message}");
        }
    }

    public static void NotifyChanged()
    {
        Normalize(Current);
        Save();
        Changed?.Invoke();
    }

    private static void Normalize(AstraSettingsData data)
    {
        data.FxTier = Math.Clamp(data.FxTier, 0, 2);
        data.CardFrameStyle = Math.Clamp(data.CardFrameStyle, 0, 2);
        data.KillShowMinDamage = Math.Clamp(data.KillShowMinDamage, 0, 300);
        data.KillShowSpeedPct = data.KillShowSpeedPct switch { 125 => 125, 150 => 150, _ => 100 };
        data.KillShowReportSeconds = Math.Clamp(data.KillShowReportSeconds, 2, 10);
        data.SfxVolume = Math.Clamp(data.SfxVolume, 10, 130);
        data.OrbScalePct = Math.Clamp(data.OrbScalePct, 60, 160);
        data.StarScalePct = Math.Clamp(data.StarScalePct, 60, 160);
    }

    // The old menu used JSON strings in user://mod_configs/AstraRegent.cfg.
    // Import once before creating the standalone file, even after uninstalling the library.
    private static void ImportLegacySettings()
    {
        string path = ProjectSettings.GlobalizePath("user://mod_configs/AstraRegent.cfg");
        if (!File.Exists(path)) return;
        try
        {
            using var json = JsonDocument.Parse(File.ReadAllText(path));
            if (json.RootElement.ValueKind != JsonValueKind.Object) return;
            var restored = new AstraSettingsData();
            foreach (var prop in typeof(AstraSettingsData).GetProperties())
            {
                if (!prop.CanWrite || !json.RootElement.TryGetProperty(prop.Name, out var value)) continue;
                string raw = value.ToString();
                if (prop.PropertyType == typeof(bool) && bool.TryParse(raw, out var toggle))
                    prop.SetValue(restored, toggle);
                if (prop.PropertyType != typeof(int)) continue;
                if (int.TryParse(raw, out int number)) prop.SetValue(restored, number);
                else if (prop.Name == nameof(restored.CombatModelStyle)) restored.CombatModelStyle = raw == "MoonThrone" ? 1 : 0;
                else if (prop.Name == nameof(restored.FxTier))
                    restored.FxTier = raw switch { "Soft" => 0, "Radiant" => 2, _ => 1 };
                else if (prop.Name == nameof(restored.CardFrameStyle))
                    restored.CardFrameStyle = raw switch { "MoonlitSilver" => 1, "VanillaOrange" => 2, _ => 0 };
            }
            var prefs = JsonNode.Parse(json.RootElement.GetRawText(), new JsonNodeOptions { PropertyNameCaseInsensitive = true })!.AsObject();
            restored.CardArtStyle = CardArtStyles.Read(prefs["CardArtStyle"]?.ToString(), prefs["EnableCustomCards"]?.ToString());
            Normalize(restored);
            Current = restored;
            GD.Print("[AstraRegent] Imported previous menu settings into standalone JSON.");
        }
        catch (JsonException ex)
        {
            GD.PushWarning($"[AstraRegent] Invalid legacy configuration: {ex.Message}");
        }
    }

    public static void ResetDefaults()
    {
        Current = new AstraSettingsData();
        NotifyChanged();
    }

    public static Godot.Collections.Dictionary ToGodotDict()
    {
        var c = Current;
        return new Godot.Collections.Dictionary
        {
            ["enable_combat_model"] = c.EnableCombatModel,
            ["combat_model_style"] = c.CombatModelStyle,
            ["enable_sovereign_blade"] = c.EnableSovereignBlade,
            ["enable_card_vfx"] = c.EnableCardVfx,
            ["regentfx_compat"] = c.RegentFxCompat,
            ["fx_tier"] = c.FxTier,
            ["enable_cutin"] = c.EnableCutin,
            ["enable_kill_show"] = c.EnableKillShow,
            ["kill_show_min_damage"] = c.KillShowMinDamage,
            ["kill_show_speed_pct"] = c.KillShowSpeedPct,
            ["kill_show_report_seconds"] = c.KillShowReportSeconds,
            ["enable_death_show"] = c.EnableDeathShow,
            ["enable_energy_orb"] = c.EnableEnergyOrb,
            ["enable_star_counter"] = c.EnableStarCounter,
            ["enable_ui_drag_zoom"] = c.EnableUiDragZoom,
            ["card_frame_style"] = c.CardFrameStyle,
            ["enable_char_select"] = c.EnableCharSelect,
            ["enable_rest_site"] = c.EnableRestSite,
            ["enable_merchant"] = c.EnableMerchant,
            ["enable_ui_icons"] = c.EnableUiIcons,
            ["enable_sfx"] = c.EnableSfx,
            ["sfx_volume"] = c.SfxVolume,
            ["enable_custom_text"] = c.EnableCustomText,
            ["enable_custom_cards"] = c.EnableCustomCards,
            ["card_art_style"] = c.CardArtStyle,
            ["orb_offset_x"] = c.OrbOffsetX,
            ["orb_offset_y"] = c.OrbOffsetY,
            ["orb_scale_pct"] = c.OrbScalePct,
            ["star_offset_x"] = c.StarOffsetX,
            ["star_offset_y"] = c.StarOffsetY,
            ["star_scale_pct"] = c.StarScalePct,
        };
    }

    public static void SetFromScript(string key, Variant value)
    {
        var c = Current;
        switch (key)
        {
            case "kill_show_speed_pct": c.KillShowSpeedPct = value.AsInt32(); break;
            case "kill_show_report_seconds": c.KillShowReportSeconds = value.AsInt32(); break;
            case "fx_tier": c.FxTier = Math.Clamp(value.AsInt32(), 0, 2); break;
            case "card_art_style": c.CardArtStyle = value.AsInt32(); break;
            case "orb_offset_x": c.OrbOffsetX = value.AsInt32(); break;
            case "orb_offset_y": c.OrbOffsetY = value.AsInt32(); break;
            case "orb_scale_pct": c.OrbScalePct = Math.Clamp(value.AsInt32(), 60, 160); break;
            case "star_offset_x": c.StarOffsetX = value.AsInt32(); break;
            case "star_offset_y": c.StarOffsetY = value.AsInt32(); break;
            case "star_scale_pct": c.StarScalePct = Math.Clamp(value.AsInt32(), 60, 160); break;
            case "enable_sfx": c.EnableSfx = value.AsBool(); break;
            case "enable_card_vfx": c.EnableCardVfx = value.AsBool(); break;
            case "combat_model_style": c.CombatModelStyle = value.AsInt32(); break;
            case "enable_combat_model": c.EnableCombatModel = value.AsBool(); break;
            case "regentfx_compat": c.RegentFxCompat = value.AsBool(); break;
            default: return;
        }
        NotifyChanged();
    }
}

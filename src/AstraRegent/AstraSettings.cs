using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.Json.Serialization;
using Godot;

namespace AstraRegent;

public sealed class AstraSettingsData
{
    [JsonExtensionData]
    public Dictionary<string,JsonElement>? Extra { get; set; }
    // Group preferences never rewrite individual character or animation
    // choices. Only the values published to the running game are gated.
    public bool CharacterLayer { get; set; } = true;
    public bool PresentationLayer { get; set; } = true;
    public int LastCardArtStyle { get; set; }
    public int LastCardFrameStyle { get; set; }
    internal AstraSettingsData Snapshot() => (AstraSettingsData)MemberwiseClone();
    public bool EnableCombatModel { get; set; } = true;
    // 0 retains the existing workshop skin when loading a profile from 0.3.6.
    private int _combatModelStyle;
    public int CombatModelStyle { get => _combatModelStyle; set => _combatModelStyle = value == 1 ? 1 : 0; }
    public bool EnableSovereignBlade { get; set; } = true;
    public bool EnableCardVfx { get; set; } = true;
    public bool EnableAstralWings { get; set; } = true;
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
    // The room art and its NPC are independently replaceable. The older
    // EnableMerchant / EnableRestSite flags still refer to the player model.
    public bool ThemeSelector { get; set; } = true;
    public bool ThemeMap { get; set; } = true;
    public bool ThemeShop { get; set; } = true;
    public bool ThemeMerchant { get; set; } = true;
    public bool ThemeCamp { get; set; } = true;
    public bool ThemeRewards { get; set; } = true;
    public bool ThemeEvents { get; set; } = true;
    public bool EnableUiIcons { get; set; } = true;
    public bool EnableSfx { get; set; } = true;
    public int SfxVolume { get; set; } = 85;
    public bool VoiceEnabled { get; set; } = true;
    public bool VoiceSubtitles { get; set; } = true;
    public bool VoiceIdle { get; set; } = true;
    public bool VoiceShort { get; set; } = true;
    public int VoiceVolume { get; set; } = 90;
    public int VoiceChance { get; set; } = 30;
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
    internal static event Action<ModuleArea>? Applied;
    private static AstraSettingsData _before = new();

    internal static void Dispatch(ModuleArea areas)
    {
        if(areas==ModuleArea.None||Applied==null)return;
        foreach(Action<ModuleArea> handler in Applied.GetInvocationList()){
            try{handler(areas);}
            catch(Exception ex){GD.PrintErr($"[AstraRegent] Module update error ({handler.Method.Name}): {ex.Message}");}
        }
    }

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
        finally
        {
            Normalize(Current);
            _before=Current.Snapshot();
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
        // Old versions tied the detailed indigo frame to the icon switch.
        // Preserve a previously hidden frame on the first migration only.
        MigrateFrames(json,loaded);
        Normalize(loaded);
        return loaded;
    }

    private static void MigrateFrames(JsonObject json,AstraSettingsData settings)
    {
        if(!json.ContainsKey(nameof(AstraSettingsData.LastCardFrameStyle)) &&
            !settings.EnableUiIcons && settings.CardFrameStyle==0)
            settings.CardFrameStyle=2;
    }

    internal static bool LastSaveSucceeded { get; private set; }=true;
    public static void Save()
    {
        try
        {
            var path = ResolveSettingsPath();
            var dir = Path.GetDirectoryName(path);
            if (!string.IsNullOrEmpty(dir)) Directory.CreateDirectory(dir);
            var temp=path+"."+System.Environment.ProcessId+".tmp";
            File.WriteAllText(temp,JsonSerializer.Serialize(Current,JsonOpts));
            File.Move(temp,path,true);
            LastSaveSucceeded=true;
        }
        catch (Exception ex)
        {
            LastSaveSucceeded=false;
            GD.PrintErr($"[AstraRegent] Settings save failed: {ex.Message}");
        }
    }

    public static void NotifyChanged()
    {
        Normalize(Current);
        var changes=ModulePolicy.Changes(_before,Current);
        _before=Current.Snapshot();
        Save();
        Dispatch(changes);
        Changed?.Invoke();
    }

    private static void Normalize(AstraSettingsData data)
    {
        data.FxTier = Math.Clamp(data.FxTier, 0, 2);
        data.CardFrameStyle = Math.Clamp(data.CardFrameStyle, 0, 2);
        if(data.CardFrameStyle!=2)data.LastCardFrameStyle=data.CardFrameStyle;
        else data.LastCardFrameStyle=Math.Clamp(data.LastCardFrameStyle,0,1);
        if(data.CardArtStyle!=CardArtStyles.Vanilla)data.LastCardArtStyle=data.CardArtStyle;
        else if(data.LastCardArtStyle!=5)data.LastCardArtStyle=CardArtStyles.Default;
        data.KillShowMinDamage = Math.Clamp(data.KillShowMinDamage, 0, 300);
        data.KillShowSpeedPct = data.KillShowSpeedPct switch { 125 => 125, 150 => 150, _ => 100 };
        data.KillShowReportSeconds = Math.Clamp(data.KillShowReportSeconds, 2, 10);
        data.SfxVolume = Math.Clamp(data.SfxVolume, 10, 130);
        data.VoiceVolume = Math.Clamp(data.VoiceVolume, 0, 130);
        data.VoiceChance = Math.Clamp(data.VoiceChance, 0, 100);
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
            MigrateFrames(prefs,restored);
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
        // ArkUI owns the live counters and health bars. Keep the player's
        // saved choices intact for the next launch without it.
        bool ownHud = !MoonInterface.ArkHud;
        return new Godot.Collections.Dictionary
        {
            ["enable_combat_model"] = c.CharacterLayer && c.EnableCombatModel,
            ["combat_model_style"] = c.CombatModelStyle,
            ["enable_sovereign_blade"] = c.CharacterLayer && c.EnableSovereignBlade,
            ["enable_card_vfx"] = c.PresentationLayer && c.EnableCardVfx,
            ["enable_astral_wings"] = c.PresentationLayer && c.EnableCardVfx && c.EnableAstralWings,
            ["regentfx_compat"] = c.RegentFxCompat,
            ["fx_tier"] = c.FxTier,
            ["enable_cutin"] = c.PresentationLayer && c.EnableCutin,
            ["enable_kill_show"] = c.PresentationLayer && c.EnableKillShow,
            ["kill_show_min_damage"] = c.KillShowMinDamage,
            ["kill_show_speed_pct"] = c.KillShowSpeedPct,
            ["kill_show_report_seconds"] = c.KillShowReportSeconds,
            ["enable_death_show"] = c.PresentationLayer && c.EnableDeathShow,
            ["enable_energy_orb"] = ownHud && c.EnableEnergyOrb,
            ["enable_star_counter"] = ownHud && c.EnableStarCounter,
            ["enable_ui_drag_zoom"] = c.EnableUiDragZoom,
            ["card_frame_style"] = MoonInterface.ArkFrames ? 2 : c.CardFrameStyle,
            ["enable_char_select"] = c.CharacterLayer && c.EnableCharSelect,
            ["enable_rest_site"] = c.CharacterLayer && c.EnableRestSite,
            ["enable_merchant"] = c.CharacterLayer && c.EnableMerchant,
            ["enable_ui_icons"] = ownHud && c.EnableUiIcons,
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
            case "enable_astral_wings": c.EnableAstralWings = value.AsBool(); break;
            case "combat_model_style": c.CombatModelStyle = value.AsInt32(); break;
            case "enable_combat_model": c.EnableCombatModel = value.AsBool(); break;
            case "regentfx_compat": c.RegentFxCompat = value.AsBool(); break;
            default: return;
        }
        NotifyChanged();
    }
}

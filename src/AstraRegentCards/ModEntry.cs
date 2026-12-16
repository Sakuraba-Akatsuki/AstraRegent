using System.Text.Json;
using System.Text.Json.Nodes;
using AstraRegent;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Modding;
using MegaCrit.Sts2.Core.Models;

namespace AstraRegentCards;

[ModInitializer(nameof(Initialize))]
public static class ModEntry
{
    private const string Owner = "com.astraregent.cards";
    private const string CoreOwner = "com.astraregent.skin";
    private const string SettingsFile = "user://astra_regent_settings.json";
    private const string LegacyFile = "user://mod_configs/AstraRegent.cfg";
    private static readonly JsonNodeOptions NodeOptions = new() { PropertyNameCaseInsensitive = true };
    internal static int Style { get; private set; }

    public static void Initialize()
    {
        // All mod initializers run before the deferred call. This also recognizes
        // older cores that already patch Portrait and own the live skin setting.
        Callable.From(InstallIfStandalone).CallDeferred();
    }

    private static void InstallIfStandalone()
    {
        var portrait = AccessTools.PropertyGetter(typeof(CardModel), nameof(CardModel.Portrait));
        var owners = Harmony.GetPatchInfo(portrait)?.Owners;
        if (owners != null && (owners.Contains(CoreOwner) || owners.Contains(Owner))) return;
        Style = ReadStyle();
        new Harmony(Owner).PatchAll(typeof(ModEntry).Assembly);
        if (Engine.GetMainLoop() is SceneTree tree && tree.Root != null)
            AstraCardPortraitPatch.Refresh(tree.Root);
        GD.Print("[AstraRegentCards] Standalone card portraits enabled.");
    }

    private static JsonObject ReadObject(string path) =>
        JsonNode.Parse(File.ReadAllText(path), NodeOptions) as JsonObject
        ?? throw new JsonException("Expected a settings object.");

    private static int ReadStyle()
    {
        try
        {
            string path = ProjectSettings.GlobalizePath(SettingsFile);
            if (!File.Exists(path)) path = ProjectSettings.GlobalizePath(LegacyFile);
            if (!File.Exists(path)) return 0;
            var json = ReadObject(path);
            return CardArtStyles.Read(json["CardArtStyle"]?.ToString(), json["EnableCustomCards"]?.ToString());
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[AstraRegentCards] Could not read the card style: {ex.Message}");
        }
        return 0;
    }

    // Called only while the main module is absent. Re-read the file on each
    // explicit change to avoid resetting unrelated or newer settings.
    internal static void SetStyle(int style)
    {
        Style = style = CardArtStyles.Lookup(style).Id;
        try
        {
            string path = ProjectSettings.GlobalizePath(SettingsFile);
            var json = File.Exists(path) ? ReadObject(path) : new JsonObject(NodeOptions);
            json["CardArtStyle"] = style;
            json["EnableCustomCards"] = style != AstraCardPortraitPatch.VanillaStyle;
            string pending = path + ".cards.tmp";
            File.WriteAllText(pending, json.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
            File.Move(pending, path, overwrite: true);
        }
        catch (Exception ex)
        {
            // Keep the current session usable without replacing malformed JSON.
            GD.PushWarning($"[AstraRegentCards] Could not save the card style: {ex.Message}");
        }
    }
}

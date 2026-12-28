using System.Runtime.CompilerServices;
using System.Text.Json;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Assets;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Timeline;

#if ASTRA_ICONS_STANDALONE
namespace AstraRegentIcons;
#else
namespace AstraRegent;
#endif

// AtlasResourceLoader resolves sprites from the shared game sheets before consulting
// standalone .tres files. Only the Regent's entries are changed, never the sheet itself.
[HarmonyPatch]
public static class AstraRelicAndIconPatch
{
    private sealed record Sprite(string AtlasName, string Key, string CustomPath);
    private sealed record OriginalSprite(Texture2D Atlas, string LoadPath, Rect2 Region, Rect2 Margin);
    private sealed record TextureSwap(string VanillaPath, string CustomPath);

    private static readonly string[] RelicIds =
    {
        "divine_right", "divine_destiny", "fencing_manual", "galactic_dust", "lunar_pastry",
        "mini_regent", "orange_dough", "regalite", "vitruvian_minion", "yummy_cookie_regent"
    };

    private const string MetadataPath = "res://astra_regent/icons_vanilla_map.json";
    private const string EnergyTexture = "res://astra_regent/icons/energy_regent_74.ctex";
    private static readonly Dictionary<string, Sprite> Sprites = BuildSprites();
    private static readonly ConditionalWeakTable<AtlasTexture, OriginalSprite> Originals = new();
    private static readonly Dictionary<string, Texture2D> Textures = new(StringComparer.Ordinal);
    private static Dictionary<string, TextureSwap>? _direct;
    private static bool _packFound;
    private static bool? _lastEnabled;
    private static ulong _lastRootId;

    private static Dictionary<string, Sprite> BuildSprites()
    {
        var result = new Dictionary<string, Sprite>(StringComparer.OrdinalIgnoreCase);
        void Add(string atlas, string key, string path) => result[$"{atlas}:{key}"] = new Sprite(atlas, key, path);
        foreach (string id in RelicIds)
        {
            Add("relic_atlas", id, $"res://astra_regent/relics/{id}.ctex");
            Add("relic_outline_atlas", id, $"res://astra_regent/relics/{id}_outline.ctex");
        }
        Add("ui_atlas", "card/energy_regent", EnergyTexture);
        for (int i = 1; i <= 7; i++)
            Add("epoch_atlas", $"regent{i}_epoch", $"res://astra_regent/epochs/regent{i}_epoch_thumb.ctex");
        return result;
    }

    private static Dictionary<string, TextureSwap> ReadDirectTextures()
    {
        var result = new Dictionary<string, TextureSwap>(StringComparer.Ordinal);
        if (!Godot.FileAccess.FileExists(MetadataPath)) return result;
        try
        {
            using var doc = JsonDocument.Parse(Godot.FileAccess.GetFileAsString(MetadataPath));
            var entries = doc.RootElement.GetProperty("textures");
            void Add(string logical, string custom)
            {
                if (entries.TryGetProperty(logical, out var value) && value.GetString() is { Length: > 0 } original)
                    result[logical] = new TextureSwap(original, custom);
            }
            foreach (string id in RelicIds)
            {
                string custom = $"res://astra_regent/relics_big/{id}.ctex";
                Add($"res://images/relics/{id}.png", custom);
                Add($"res://images/relics/beta/{id}.png", custom);
            }
            for (int i = 1; i <= 7; i++)
            {
                string custom = $"res://astra_regent/epochs/regent{i}_epoch.ctex";
                Add($"res://images/timeline/epoch_portraits/regent{i}_epoch.png", custom);
                Add($"res://images/timeline/epoch_portraits/placeholder/regent{i}_epoch.png", custom);
            }
            Add("res://images/packed/common_ui/card/energy_regent.png", EnergyTexture);
            Add("res://images/packed/sprite_fonts/regent_energy_icon.png", "res://astra_regent/icons/regent_energy_icon_24.ctex");
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegentIcons] Could not read original icon paths: {ex.Message}");
        }
        return result;
    }

    // A negative check during core initialization can precede mounting the optional PCK.
    private static bool PackLoaded() =>
        _packFound || (_packFound = Godot.FileAccess.FileExists("res://astra_regent/relics/divine_right.ctex"));

#if ASTRA_ICONS_STANDALONE
    private static bool Enabled => true;
#else
    private static bool Enabled => RegentSkin.Active && AstraSettings.Current.EnableUiIcons;
#endif

    private static Texture2D? LoadTexture(string path)
    {
        // A scene transition can dispose the managed wrapper even while the
        // corresponding resource is still in the engine cache.
        if (Textures.TryGetValue(path, out var tex))
        {
            if (GodotObject.IsInstanceValid(tex)) return tex;
            Textures.Remove(path);
        }
        if (!ResourceLoader.Exists(path)) return null;
        tex = ResourceLoader.Load<Texture2D>(path);
        if (!GodotObject.IsInstanceValid(tex)) return null;
        Textures[path] = tex;
        return tex;
    }

    private static void ApplySprite(Sprite spec, AtlasTexture sprite, bool enabled)
    {
        if (!GodotObject.IsInstanceValid(sprite) ||
            sprite.Atlas is not CompressedTexture2D atlas || !GodotObject.IsInstanceValid(atlas)) return;
        if (!enabled)
        {
            if (atlas.LoadPath != spec.CustomPath || !Originals.TryGetValue(sprite, out var saved)) return;
            var original = GodotObject.IsInstanceValid(saved.Atlas) ? saved.Atlas : LoadTexture(saved.LoadPath);
            if (original == null) return;
            sprite.Atlas = original;
            sprite.Region = saved.Region;
            sprite.Margin = saved.Margin;
            Originals.Remove(sprite);
            return;
        }

        // A different texture supplied by another skin must remain that skin's property.
        if (!atlas.LoadPath.StartsWith($"res://.godot/imported/{spec.AtlasName}.png-", StringComparison.Ordinal))
            return;
        if (LoadTexture(spec.CustomPath) is not { } custom) return;
        Originals.AddOrUpdate(sprite, new OriginalSprite(atlas, atlas.LoadPath, sprite.Region, sprite.Margin));
        sprite.Atlas = custom;
        sprite.Region = new Rect2(Vector2.Zero, custom.GetSize());
        sprite.Margin = default;
    }

    // Imported PNGs retain the logical path after remapping. Reload the existing texture
    // in place so cached game resources, sprites and inline RichTextLabel images all change.
    private static void ApplyDirect(CompressedTexture2D texture, TextureSwap swap, bool enabled)
    {
        string target = enabled ? swap.CustomPath : swap.VanillaPath;
        string previous = enabled ? swap.VanillaPath : swap.CustomPath;
        if (texture.LoadPath != previous || !Godot.FileAccess.FileExists(target)) return;
        var error = texture.Load(target);
        if (error != Error.Ok)
            GD.PrintErr($"[AstraRegentIcons] Could not switch {texture.ResourcePath} to {target}: {error}");
    }

    [HarmonyPatch(typeof(AtlasManager), nameof(AtlasManager.GetSprite))]
    [HarmonyPostfix]
    private static void GetSpritePostfix(string atlasName, string spriteName, ref AtlasTexture? __result)
    {
        if (__result == null || string.IsNullOrEmpty(spriteName)) return;
        string key = spriteName.Replace('\\', '/').Trim('/');
        if (key.EndsWith(".png", StringComparison.OrdinalIgnoreCase)) key = key[..^4];
        if (Sprites.TryGetValue($"{atlasName}:{key}", out var sprite) && PackLoaded())
            ApplySprite(sprite, __result, Enabled);
    }

    [HarmonyPatch(typeof(RelicModel), "get_Icon")]
    [HarmonyPostfix]
    private static void IconPostfix(RelicModel __instance, Texture2D __result) =>
        ApplyRelic(__instance, __result, "relic_atlas");

    [HarmonyPatch(typeof(RelicModel), "get_IconOutline")]
    [HarmonyPostfix]
    private static void OutlinePostfix(RelicModel __instance, Texture2D __result) =>
        ApplyRelic(__instance, __result, "relic_outline_atlas");

    private static void ApplyRelic(RelicModel model, Texture2D texture, string atlas)
    {
        if (texture is not AtlasTexture sprite) return;
        string key = Path.GetFileNameWithoutExtension(model.PackedIconPath);
        if (Sprites.TryGetValue($"{atlas}:{key}", out var spec) && PackLoaded())
            ApplySprite(spec, sprite, Enabled);
    }

    [HarmonyPatch(typeof(RelicModel), "get_BigIcon")]
    [HarmonyPostfix]
    private static void BigIconPostfix(Texture2D __result) => SyncImportedTexture(__result);

    [HarmonyPatch(typeof(EpochModel), "get_RealPortrait")]
    [HarmonyPostfix]
    private static void EpochPostfix(Texture2D __result) => SyncImportedTexture(__result);

    private static void SyncImportedTexture(Texture2D texture)
    {
        if (texture is not CompressedTexture2D image || !GodotObject.IsInstanceValid(image) || !PackLoaded()) return;
        _direct ??= ReadDirectTextures();
        if (_direct.TryGetValue(image.ResourcePath, out var swap)) ApplyDirect(image, swap, Enabled);
    }

    public static void Refresh(Window root, bool active)
    {
        if (!PackLoaded()) return;
        bool enabled = active && Enabled;
        ulong rootId = root.GetInstanceId();
        if (_lastEnabled == enabled && _lastRootId == rootId) return;
        _lastEnabled = null; // Never treat a partially refreshed atlas as complete.

        foreach (var spec in Sprites.Values)
        {
            // The game and the ResourceLoader keep separate caches. Either may have
            // been populated before the standalone initializer was called.
            if (AtlasManager.IsAtlasLoaded(spec.AtlasName))
                AtlasManager.GetSprite(spec.AtlasName, spec.Key);
            string path = $"res://images/atlases/{spec.AtlasName}.sprites/{spec.Key}.tres";
            if (ResourceLoader.HasCached(path) && ResourceLoader.GetCachedRef(path) is AtlasTexture cached)
                ApplySprite(spec, cached, enabled);
        }

        _direct ??= ReadDirectTextures();
        foreach (var (logical, swap) in _direct)
        {
            if (LoadTexture(logical) is CompressedTexture2D image)
                ApplyDirect(image, swap, enabled);
        }
        _lastEnabled = enabled;
        _lastRootId = rootId;
    }
}

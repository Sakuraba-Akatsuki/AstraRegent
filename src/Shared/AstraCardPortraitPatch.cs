using System.Text.Json;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Screens;

namespace AstraRegent;

/// <summary>
/// Shared by the main and standalone modules. A style change only updates NCard
/// textures. New cards (including reused pool entries) read the same two getters.
/// </summary>
[HarmonyPatch(typeof(CardModel))]
public static class AstraCardPortraitPatch
{
    private sealed record VanillaCardInfo(string Key, string? Atlas, Rect2? Region, string? Big)
    {
        // Imported atlas pages in the game PCK include the MD5 of the logical
        // resource path, followed by a platform-dependent compression suffix.
        public string? ImportedPage { get; } = Atlas == null ? null :
            $"res://.godot/imported/{Path.GetFileName(Atlas)}-{Atlas.Md5Text()}.";
        public string FileSuffix { get; } = $"/{Key}.ctex";
    }
    private sealed record PortraitPaths(string Small, string Hd);

    private const string PackRoot = "res://astra_regent_cards/";
    internal const int VanillaStyle = CardArtStyles.Vanilla;
    private const int HdLimit = 12;
    private static readonly Dictionary<(int Style, string Key), PortraitPaths?> Paths = new();
    private static readonly Dictionary<string, Texture2D> SmallCache = new(StringComparer.Ordinal);
    private static readonly Dictionary<string, (Texture2D Texture, LinkedListNode<string> Node)> HdCache = new(StringComparer.Ordinal);
    private static readonly LinkedList<string> HdRecency = new();
    private static Dictionary<string, VanillaCardInfo>? _vanillaMap;
    private static bool _vanillaMapLoaded;
    private static int _lastStyle = -1;
    private static ulong _lastRootId;

#if ASTRA_CARDS_STANDALONE
    internal static int Style => AstraRegentCards.ModEntry.Style;
#else
    internal static int Style => RegentSkin.Active ? AstraSettings.Current.CardArtStyle : CardArtStyles.Vanilla;
#endif

    internal static void SelectStyle(int style)
    {
        style = CardArtStyles.Lookup(style).Id;
        if (style == Style) return;
#if ASTRA_CARDS_STANDALONE
        AstraRegentCards.ModEntry.SetStyle(style);
        if (Engine.GetMainLoop() is SceneTree tree && tree.Root != null) Refresh(tree.Root);
#else
        AstraSettings.Current.CardArtStyle = style;
        AstraSettings.NotifyChanged(); // The portrait subscriber refreshes the live cards.
#endif
    }

    private static void EnsureVanillaMap()
    {
        if (_vanillaMapLoaded) return;
        try
        {
            const string mapPath = "res://astra_regent_cards/vanilla_map.json";
            if (!Godot.FileAccess.FileExists(mapPath)) return;
            _vanillaMapLoaded = true;
            using var f = Godot.FileAccess.Open(mapPath, Godot.FileAccess.ModeFlags.Read);
            if (f == null) return;
            var json = f.GetAsText();
            using var doc = JsonDocument.Parse(json);
            var map = new Dictionary<string, VanillaCardInfo>(StringComparer.OrdinalIgnoreCase);
            foreach (var prop in doc.RootElement.EnumerateObject())
            {
                string? atlas = prop.Value.TryGetProperty("atlas", out var a) ? a.GetString() : null;
                string? big = prop.Value.TryGetProperty("big", out var b) ? b.GetString() : null;
                Rect2? rect = null;
                if (prop.Value.TryGetProperty("rect", out var r) && r.ValueKind == JsonValueKind.Array && r.GetArrayLength() == 4)
                    rect = new Rect2(r[0].GetSingle(), r[1].GetSingle(), r[2].GetSingle(), r[3].GetSingle());
                map[prop.Name] = new VanillaCardInfo(prop.Name, atlas, rect, big);
            }
            _vanillaMap = map;
        }
        catch { }
    }

    // Key HD entries by physical path, so a fallback never retains two slots.
    // Drop references only. Nodes, the renderer and the game can still own them.
    private static Texture2D? LoadHd(string path)
    {
        if (HdCache.TryGetValue(path, out var cached))
        {
            HdRecency.Remove(cached.Node);
            if (GodotObject.IsInstanceValid(cached.Texture))
            {
                HdRecency.AddFirst(cached.Node);
                return cached.Texture;
            }
            HdCache.Remove(path);
        }
        if (!ResourceLoader.Exists(path) || ResourceLoader.Load<Texture2D>(path) is not { } loaded)
            return null;
        if (HdCache.Count >= HdLimit)
        {
            HdCache.Remove(HdRecency.Last!.Value);
            HdRecency.RemoveLast();
        }
        HdCache.Add(path, (loaded, HdRecency.AddFirst(path)));
        return loaded;
    }

    private static PortraitPaths? FindPair(int style, string key)
    {
        var cacheKey = (style, key);
        // A partial preview can omit an entire card. Do not show different
        // styles in the hand and on the inspect screen when a file is missing.
        if (!Paths.TryGetValue(cacheKey, out var paths))
        {
            if (CardArtStyles.Lookup(style).Folder is not { } subdir) return null;
            string folder = PackRoot + subdir;
            string hd = $"{folder}{key}.ctex", small = $"{folder}atlas/{key}.ctex";
            paths = Paths[cacheKey] = ResourceLoader.Exists(hd) && ResourceLoader.Exists(small)
                ? new PortraitPaths(small, hd) : null;
        }
        return paths;
    }

    private static Texture2D? TryGetAstraCardTexture(int style, string key, bool big)
    {
        var paths = FindPair(style, key);
        if (paths != null)
        {
            try
            {
                if (big)
                {
                    if (LoadHd(paths.Hd) is { } large) return large;
                }
                else
                {
                    if (SmallCache.TryGetValue(paths.Small, out var cached) && GodotObject.IsInstanceValid(cached))
                        return cached;
                    if (ResourceLoader.Load<Texture2D>(paths.Small) is { } small)
                        return SmallCache[paths.Small] = small;
                }
            }
            catch (Exception ex)
            {
                GD.PushWarning($"[AstraRegentCards] Could not load {key} in style {style}: {ex.Message}");
            }
            Paths[(style, key)] = null;
            SmallCache.Remove(paths.Small);
        }
        return style == 0 ? null : TryGetAstraCardTexture(0, key, big);
    }

    internal static bool IsFallback(string key) => Style is not (CardArtStyles.Default or VanillaStyle) &&
        FindPair(Style, key.ToLowerInvariant()) == null;

    private static Texture2D? TryGetVanillaCardTexture(VanillaCardInfo info, bool big)
    {
        try
        {
            if (big && info.Big is { } hd && LoadHd(hd) is { } large) return large;
            if (SmallCache.TryGetValue(info.Key, out var cached) && GodotObject.IsInstanceValid(cached))
                return cached;
            if (info.Atlas != null && info.Region is { } region && ResourceLoader.Exists(info.Atlas) &&
                ResourceLoader.Load<Texture2D>(info.Atlas) is { } page)
                return SmallCache[info.Key] = new AtlasTexture { Atlas = page, Region = region };
        }
        catch { }
        return null;
    }

    private static string? PhysicalPath(Texture2D? texture)
    {
        // The AtlasTexture's path is the original game's .tres even when the pack shadows it.
        // A compressed portrait likewise retains its logical .png path after import remapping.
        if (texture is AtlasTexture atlas) texture = atlas.Atlas;
        return texture is CompressedTexture2D compressed ? compressed.LoadPath : texture?.ResourcePath;
    }

    // Read one small illustration for comparison. Opening a picker must not
    // change the configured style or repaint a card in the active run.
    internal static Texture2D? SettingsSample(int style)
    {
        EnsureVanillaMap();
        if (_vanillaMap?.GetValueOrDefault("seven_stars") is not { } card) return null;
        if (style == VanillaStyle) return TryGetVanillaCardTexture(card, false);
        return FindPair(style, card.Key) != null ? TryGetAstraCardTexture(style, card.Key, false) : null;
    }

    private static VanillaCardInfo? CardInfo(CardModel? model)
    {
        EnsureVanillaMap();
        return model?.Id?.Entry is { Length: > 0 } id ? _vanillaMap?.GetValueOrDefault(id) : null;
    }

    private static bool IsManaged(Texture2D? texture, VanillaCardInfo info, out bool ours)
    {
        ours = false;
        if (texture == null) return true;
        if (!GodotObject.IsInstanceValid(texture)) return false;
        string? path = PhysicalPath(texture);
        if (string.IsNullOrEmpty(path)) return false;
        if (path.StartsWith(PackRoot, StringComparison.Ordinal) && path.EndsWith(info.FileSuffix, StringComparison.Ordinal))
        {
            // The pack's own .tres uses its entire loose texture. Respect custom crops.
            ours = texture is not AtlasTexture local || local.Region == new Rect2(Vector2.Zero, local.Atlas.GetSize());
            return ours;
        }
        if (texture is not AtlasTexture atlas) return path == info.Big;
        return atlas.Region == info.Region && (path == info.Atlas ||
            (info.ImportedPage != null && path.StartsWith(info.ImportedPage, StringComparison.Ordinal)));
    }

    internal static bool CanSelect(NCard card)
    {
        if (card.Model is not { } model || CardInfo(model) is not { } info) return false;
        string name = model.Rarity == CardRarity.Ancient ? "AncientPortrait" : "Portrait";
        var image = card.GetNodeOrNull<TextureRect>("CardContainer/PortraitCanvasGroup/" + name);
        return image?.Texture is { } current && IsManaged(current, info, out _);
    }

    private static Texture2D? ResolveTexture(CardModel model, Texture2D? current, bool big)
    {
        if (CardInfo(model) is not { } info || !IsManaged(current, info, out bool ours)) return null;
        if (Style == VanillaStyle)
            return ours ? TryGetVanillaCardTexture(info, big) : null;
        // Retain portraits supplied by unrelated mods, including remapped textures.
        return TryGetAstraCardTexture(Style, info.Key, big);
    }

    public static void Refresh(Window root)
    {
        int style = Style;
        ulong rootId = root.GetInstanceId();
        if (_lastStyle == style && _lastRootId == rootId) return;
        EnsureVanillaMap();
        if (_vanillaMap == null) return;
        // Keep references to only the selected set and its fallback cards.
        if (_lastStyle != style)
        {
            Paths.Clear();
            SmallCache.Clear();
            HdCache.Clear();
            HdRecency.Clear();
        }

        // The game assigns these textures once. Re-read the patched getters on a
        // transition so other skins can supply their own art when Astra steps aside.
        foreach (var node in root.FindChildren("*Portrait", "TextureRect", recursive: true, owned: false))
        {
            if (node is not TextureRect { Owner: NCard card, Texture: { } current } ||
                card.Model is not { } model || !card.IsNodeReady() || card.IsQueuedForDeletion())
                continue;
            if (node.Name != (model.Rarity == CardRarity.Ancient ? "AncientPortrait" : "Portrait"))
                continue;
            if (!_vanillaMap.TryGetValue(model.Id.Entry, out var info)) continue;

            var inspection = InspectionScreen(card);
            if (IsManaged(current, info, out _))
            {
                var texture = inspection != null ? model.BigPortrait : model.Portrait;
                if (texture != null && texture != current) card.SetPortraitTexture(texture);
            }
            if (inspection != null) AstraCardStylePicker.Update(inspection);
        }
        _lastRootId = rootId;
        _lastStyle = style;
    }

    private static NInspectCardScreen? InspectionScreen(NCard card)
    {
        for (var parent = card.GetParent(); parent != null; parent = parent.GetParent())
            if (parent is NInspectCardScreen screen) return screen;
        return null;
    }

    [HarmonyPatch("get_Portrait")]
    [HarmonyPostfix]
    private static void PortraitPostfix(CardModel __instance, ref Texture2D __result)
    {
        var tex = ResolveTexture(__instance, __result, big: false);
        if (tex != null) __result = tex;
    }

    [HarmonyPatch("get_BigPortrait")]
    [HarmonyPostfix]
    private static void BigPortraitPostfix(CardModel __instance, ref Texture2D __result)
    {
        var tex = ResolveTexture(__instance, __result, big: true);
        if (tex != null) __result = tex;
    }
}

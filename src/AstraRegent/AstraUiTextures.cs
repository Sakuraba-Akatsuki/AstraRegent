using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Screens.Map;
using MegaCrit.Sts2.Core.Nodes.Screens.RunHistoryScreen;
using MegaCrit.Sts2.Core.Nodes.Screens.StatsScreen;
using MegaCrit.Sts2.Core.Nodes.Screens.TreasureRoomRelic;
using MegaCrit.sts2.Core.Nodes.TopBar;

namespace AstraRegent;

[HarmonyPatch]
internal static class AstraUiTextures
{
    private const string AstraDirectory = "res://astra_regent/ui/";
    private const string SleeveExtPath = AstraDirectory + "multiplayer_hand_regent_sleeve_ext.png";
    private const string SleeveExtNodeName = "AstraSleeveExt";
    private static readonly StringName HandGroup = new("astra_regent_player_hands");
    private static readonly StringName PortraitGroup = new("astra_regent_portrait_rects");
    private static readonly string[] IconPaths =
    {
        "res://images/ui/top_panel/character_icon_regent.png",
        "res://images/ui/top_panel/character_icon_regent_outline.png",
        "res://images/packed/character_select/char_select_regent.png",
        "res://images/packed/character_select/char_select_regent_locked.png",
        "res://images/packed/map/icons/map_marker_regent.png",
    };
    private static readonly string[] HandPaths =
    {
        "res://images/ui/hands/multiplayer_hand_regent_point.png",
        "res://images/ui/hands/multiplayer_hand_regent_rock.png",
        "res://images/ui/hands/multiplayer_hand_regent_paper.png",
        "res://images/ui/hands/multiplayer_hand_regent_scissors.png",
    };
    private static readonly Dictionary<string, string> ToAstra =
        IconPaths.ToDictionary(path => path, path => AstraDirectory + Path.GetFileName(path));
    private static readonly Dictionary<string, string> ToVanilla =
        ToAstra.ToDictionary(pair => pair.Value, pair => pair.Key);
    private static readonly Dictionary<string, string> HandToAstra =
        HandPaths.ToDictionary(path => path, path => AstraDirectory + Path.GetFileName(path));
    private static readonly Dictionary<string, string> HandToVanilla =
        HandToAstra.ToDictionary(pair => pair.Value, pair => pair.Key);
    private static bool? _lastEnabled;
    private static ulong _lastRootId;
    private static bool _active = true;
    private static bool Enabled => _active && RegentSkin.Active && AstraSettings.Current.EnableUiIcons;

    [HarmonyTargetMethods]
    private static IEnumerable<MethodBase> TargetMethods()
    {
        foreach (var name in new[] { "IconTexturePath", "IconOutlineTexturePath", "CharacterSelectIconPath",
            "CharacterSelectLockedIconPath", "MapMarkerPath" })
            yield return AccessTools.PropertyGetter(typeof(CharacterModel), name);
    }

    [HarmonyPostfix]
    private static void ChooseTexturePath(ref string __result)
    {
        if (Enabled && __result != null && ToAstra.TryGetValue(__result, out var customPath))
            __result = customPath;
    }

    // A cache or a scene can assign a texture directly, bypassing the model getters.
    // This includes both Icon and IconAdd on locked, ordinary and rotating buttons.
    private static void SyncPortrait(TextureRect rect)
    {
        if (!GodotObject.IsInstanceValid(rect) || rect.IsQueuedForDeletion()) return;
        var current = rect.Texture;
        if (current == null || !GodotObject.IsInstanceValid(current)) return;
        string path = current.ResourcePath;
        if (!ToAstra.ContainsKey(path) && !ToVanilla.ContainsKey(path)) return;
        if (!rect.IsInGroup(PortraitGroup)) rect.AddToGroup(PortraitGroup);
        SwapKnownTexture(rect, current, Enabled ? ToAstra : ToVanilla);
    }

    private static void SwapKnownTexture(TextureRect rect, Texture2D current, Dictionary<string, string> paths)
    {
        if (!paths.TryGetValue(current.ResourcePath, out var next)) return;
        // A third-party import may retain a vanilla ResourcePath but resolve to its own file.
        if (current is CompressedTexture2D compressed &&
            current.ResourcePath.StartsWith("res://images/", StringComparison.Ordinal) &&
            !compressed.LoadPath.StartsWith("res://.godot/imported/", StringComparison.Ordinal)) return;
        // Load the literal original path on rollback. A model getter might already be patched.
        if (ResourceLoader.Exists(next) && ResourceLoader.Load<Texture2D>(next) is { } replacement)
            rect.Texture = replacement;
    }

    private static void SyncSubtree(Node host)
    {
        if (!GodotObject.IsInstanceValid(host) || host.IsQueuedForDeletion()) return;
        if (host is TextureRect self) SyncPortrait(self); // NMapMarker is a TextureRect itself.
        foreach (var node in host.FindChildren("*", "TextureRect", recursive: true, owned: false))
            if (node is TextureRect rect) SyncPortrait(rect);

        // Init and UnlockIfPossible only assign %Icon. The scene leaves the hidden
        // additive pass on its Ironclad placeholder until the first highlight.
        if (host is not NCharacterSelectButton button ||
            button.GetNodeOrNull<TextureRect>("%Icon")?.Texture is not { } main ||
            button.GetNodeOrNull<TextureRect>("%IconAdd") is not { } overlay) return;
        var original = ToVanilla.GetValueOrDefault(main.ResourcePath, main.ResourcePath);
        if (original != IconPaths[2] && original != IconPaths[3]) return;
        if (!overlay.IsInGroup(PortraitGroup)) overlay.AddToGroup(PortraitGroup);
        if (overlay.Texture == null || overlay.Texture is CompressedTexture2D extra &&
            (extra.LoadPath.StartsWith("res://.godot/imported/char_select_ironclad.png-", StringComparison.Ordinal) ||
             extra.LoadPath.StartsWith("res://.godot/imported/char_select_regent", StringComparison.Ordinal) ||
             ToVanilla.ContainsKey(extra.ResourcePath)))
            overlay.Texture = main;
    }

    [HarmonyPatch]
    private static class PortraitAssignedPatch
    {
        [HarmonyTargetMethods]
        private static IEnumerable<MethodBase> TargetMethods()
        {
            (Type Host, string Method)[] assignments =
            {
                (typeof(NCharacterSelectButton), "Init"),
                (typeof(NCharacterSelectButton), "InitAsRotating"),
                (typeof(NCharacterSelectButton), "UnlockIfPossible"),
                (typeof(NTopBarPortrait), "Initialize"),
                (typeof(NMapMarker), "Initialize"),
                (typeof(NRunHistoryPlayerIcon), "LoadRun"),
                (typeof(NCharacterStats), "_Ready"),
                (typeof(NCharacterStats), "LoadStats")
            };
            foreach (var (host, method) in assignments)
                if (AccessTools.DeclaredMethod(host, method) is { } target)
                    yield return target;
        }

        [HarmonyPostfix, HarmonyPriority(Priority.Last)]
        private static void Postfix(Node __instance)
        {
            SyncSubtree(__instance);
            // Some controls finish mounting their icon with a deferred AddChild.
            Callable.From(() => SyncSubtree(__instance)).CallDeferred();
        }
    }

    // One full pass at startup or on a setting change, never on the frame timer.
    public static void Refresh(Window root, bool active)
    {
        _active = active;
        bool enabled = Enabled;
        ulong rootId = root.GetInstanceId();
        if (_lastEnabled == enabled && _lastRootId == rootId) return;
        SyncSubtree(root);
        RefreshHands(root.GetTree());
        _lastEnabled = enabled;
        _lastRootId = rootId;
    }

    public static void RefreshHands(SceneTree tree)
    {
        // Recheck only tracked controls if a later layout/reload has restored the vanilla icon.
        if (tree.HasGroup(PortraitGroup))
            foreach (var node in tree.GetNodesInGroup(PortraitGroup))
                if (node is TextureRect rect) SyncPortrait(rect);
        if (!tree.HasGroup(HandGroup)) return;
        foreach (var node in tree.GetNodesInGroup(HandGroup))
            if (node is NHandImage hand) RefreshHand(hand);
    }

    private static void RefreshHand(NHandImage hand)
    {
        if (hand.GetNodeOrNull<TextureRect>("TextureRect") is not { } rect) return;
        if (rect.Texture is { } texture && GodotObject.IsInstanceValid(texture))
            SwapKnownTexture(rect, texture, Enabled ? HandToAstra : HandToVanilla);
        SyncHandSleeveExtension(rect);
    }

    private static void SyncHandSleeveExtension(TextureRect rect)
    {
        bool isAstraHand = rect.Texture?.ResourcePath is { } texPath && HandToVanilla.ContainsKey(texPath);
        var existing = rect.GetNodeOrNull<TextureRect>(SleeveExtNodeName);
        if (!isAstraHand)
        {
            if (existing != null && GodotObject.IsInstanceValid(existing))
                existing.Visible = false;
            return;
        }
        if (existing == null || !GodotObject.IsInstanceValid(existing))
        {
            if (ResourceLoader.Load<Texture2D>(SleeveExtPath) is not { } extTex) return;
            existing = new TextureRect
            {
                Name = SleeveExtNodeName,
                MouseFilter = Control.MouseFilterEnum.Ignore,
                ShowBehindParent = true,
                ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
                StretchMode = TextureRect.StretchModeEnum.KeepAspectCentered,
                Texture = extTex,
            };
            rect.AddChild(existing);
        }
        var sz = rect.Size;
        if (sz.X < 10f || sz.Y < 10f)
            sz = new Vector2(383f, 1072f);
        existing.Position = new Vector2(0f, sz.Y - 2f);
        existing.Size = sz;
        existing.Visible = true;
    }

    [HarmonyPatch]
    private static class HandImageTexturePatch
    {
        [HarmonyTargetMethods]
        private static IEnumerable<MethodBase> TargetMethods()
        {
            foreach (var name in new[] { nameof(NHandImage._Ready), "SetTextureToFightMove", "SetFrozenForRelicAwards" })
                yield return AccessTools.Method(typeof(NHandImage), name);
        }

        [HarmonyPostfix]
        private static void Postfix(NHandImage __instance)
        {
            if (!__instance.IsInGroup(HandGroup)) __instance.AddToGroup(HandGroup);
            RefreshHand(__instance);
        }
    }
}

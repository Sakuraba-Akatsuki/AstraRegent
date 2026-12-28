using System.Runtime.CompilerServices;
using System.Text.Json;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.addons.mega_text;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Modding;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;

namespace AstraRegent;

/// <summary>
/// Live Regent card frame tinting (星夜靛蓝 / 月白星银 / 储君原版) + live Simplified Chinese text hot-swap.
/// </summary>
public static class AstraVisualAndTextSync
{
    private const string FrameMatPath = "res://materials/cards/frames/card_frame_orange_mat.tres";
    private const string SwapJsonPath = "res://astra_regent_text/swap.json";
    private const string TextLocaleDir = "res://AstraRegentText/localization/zhs/";

    // Godot caches resources weakly. Keep the tinted instance alive until cards acquire it.
    private static ShaderMaterial? _frameMaterial;
    private static int _lastFrameApplied = -1;
    private static readonly ConditionalWeakTable<LocTable, Dictionary<string, string>> OriginalText = new();
    private static Dictionary<string, Dictionary<string, string[]>>? _swaps;
    private static bool _scopedTextPack;

    private static Vector3? baseTint, ownTint;
    private static Vector3 Tint(ShaderMaterial mat)=>new(mat.GetShaderParameter("h").AsSingle(),mat.GetShaderParameter("s").AsSingle(),mat.GetShaderParameter("v").AsSingle());
    internal static void ReleaseTint(){
        if(_frameMaterial is {} mat && GodotObject.IsInstanceValid(mat) && baseTint.HasValue && ownTint.HasValue && Tint(mat).IsEqualApprox(ownTint.Value)){
            mat.SetShaderParameter("h",baseTint.Value.X);
            mat.SetShaderParameter("s",baseTint.Value.Y);
            mat.SetShaderParameter("v",baseTint.Value.Z);
        }
        baseTint=ownTint=null; _frameMaterial=null; _lastFrameApplied=-1;
    }
    public static void ApplyCardFrame()
    {
        if(!RegentSkin.Active||MoonInterface.ArkUIActive)return;
        int wanted = AstraSettings.Current.CardFrameStyle; // 2 = vanilla
        try
        {
            if (!ResourceLoader.Exists(FrameMatPath)) return;
            if (ResourceLoader.Load(FrameMatPath) is not ShaderMaterial mat) return;
            if (mat == _frameMaterial && wanted == _lastFrameApplied) return;

            if(RegentSkin.Managed && (_frameMaterial!=mat||!baseTint.HasValue))baseTint=Tint(mat);
            switch (wanted)
            {
                case 0: // 星夜靛蓝 (Astra Default: deep starry indigo + cool silver-violet)
                    mat.SetShaderParameter("h", 0.64f);
                    mat.SetShaderParameter("s", 0.90f);
                    mat.SetShaderParameter("v", 0.96f);
                    break;
                case 1: // 月白星银 (Moonlit silver-white with lavender sheen)
                    mat.SetShaderParameter("h", 0.68f);
                    mat.SetShaderParameter("s", 0.22f);
                    mat.SetShaderParameter("v", 1.22f);
                    break;
                default: // 储君原版 (Exact STS2 vanilla values)
                    mat.SetShaderParameter("h", 0.12f);
                    mat.SetShaderParameter("s", 1.50f);
                    mat.SetShaderParameter("v", 1.20f);
                    break;
            }
            _frameMaterial = mat;
            _lastFrameApplied = wanted;
            if(RegentSkin.Managed)ownTint=Tint(mat);
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Card frame sync warning: {ex.Message}");
        }
    }

    public static void ApplyLocalization()
    {
        var manager = LocManager.Instance;
        if(manager!=null)ScenePreferences.Localize(manager);
        if (manager != null && ApplyText(manager) && manager.CultureInfo != null)
        {
            RefreshLocalizedControls(manager);
            RefreshSelectedRegent(manager);
        }
        if(RegentSkin.Managed&&manager?.Language=="zhs"&&_swaps!=null&&_swaps.TryGetValue("characters",out var names)
            &&names.TryGetValue("REGENT.title",out var pair)&&pair.Length==2){
            var table=manager.GetTable("characters");
            var current=table.GetRawText("REGENT.title");
            RegentSkin.RefreshLocalLabel(current,pair[0],pair[1]);
        }
    }

    // The selection screen caches these labels when its button is selected.
    // A settings change leaves the button selected. Update only the old text
    // we just swapped, without selecting the character again or changing lobby state.
    private static void RefreshSelectedRegent(LocManager manager)
    {
        if (_swaps == null || !_swaps.TryGetValue("characters", out var entries) ||
            Engine.GetMainLoop() is not SceneTree tree ||
            tree.Root.FindChild("CharacterSelectScreen", true, false) is not NCharacterSelectScreen screen ||
            !screen.IsVisibleInTree() || !screen.FindChildren("*", "Control", true, false)
                .OfType<NCharacterSelectButton>().Any(b => b.IsSelected && !b.IsRandom && b.Character is Regent)) return;

        var table = manager.GetTable("characters");
        bool NeedsUpdate(string key, string current) =>
            entries.TryGetValue(key, out var pair) && pair.Length == 2 && table.IsLocalKey(key) &&
            current != table.GetRawText(key) && (current == pair[0] || current == pair[1] ||
                (OriginalText.TryGetValue(table, out var originals) && originals.GetValueOrDefault(key) == current));
        const string info = "InfoPanel/VBoxContainer/";
        if (screen.GetNodeOrNull<MegaLabel>(info + "Name") is { } name && NeedsUpdate("REGENT.title", name.Text))
            name.SetTextAutoSize(table.GetRawText("REGENT.title"));
        if (screen.GetNodeOrNull<MegaRichTextLabel>(info + "DescriptionLabel") is { } desc &&
            NeedsUpdate("REGENT.description", desc.Text))
            desc.SetTextAutoSize(table.GetRawText("REGENT.description"));
    }

    [UnsafeAccessor(UnsafeAccessorKind.Method, Name = "TriggerLocaleChange")]
    private static extern void RefreshLocalizedControls(LocManager manager);

    // Standalone installs use the game's ordinary mod table merge. With the core
    // loaded, apply the same keys after the other translations so toggling off
    // can restore the actual text contributed by this installation.
    [HarmonyPatch(typeof(ModManager), nameof(ModManager.GetModdedLocTables))]
    private static class StandaloneTextPatch
    {
        [HarmonyPostfix]
        private static void Postfix(string language, string file, ref IEnumerable<string> __result)
        {
            if (language != "zhs" || file is not ("characters.json" or "epochs.json")) return;
            EnsureSwapsLoaded();
            if (_swaps != null && _scopedTextPack)
                __result = __result.Where(path => path != TextLocaleDir + file);
        }
    }

    // The game replaces its tables even on a same-language reload. Update fresh tables
    // before its normal locale-change callbacks read them to redraw the interface.
    [HarmonyPatch(typeof(LocManager), "TriggerLocaleChange")]
    private static class LocaleChangedPatch
    {
        [HarmonyPrefix]
        private static void Prefix(LocManager __instance){
            ScenePreferences.Localize(__instance);
            ApplyText(__instance);
        }
    }

    private static bool ApplyText(LocManager manager)
    {
        if (!string.Equals(manager.Language, "zhs", StringComparison.OrdinalIgnoreCase)) return false;
        EnsureSwapsLoaded();
        if (_swaps == null) return false;

        bool changed = false;
        bool wantCustom = RegentSkin.Active && AstraSettings.Current.EnableCustomText;
        try
        {
            foreach (var (tableName, entries) in _swaps)
            {
                var table = manager.GetTable(tableName);
                var originals = OriginalText.GetOrCreateValue(table);
                var updates = new Dictionary<string, string>();
                foreach (var (key, pair) in entries)
                {
                    if (pair is not { Length: 2 } || !table.IsLocalKey(key)) continue;
                    string current = table.GetRawText(key);
                    if (wantCustom && current != pair[0])
                    {
                        originals[key] = current;
                        updates[key] = pair[0];
                    }
                    else if (!wantCustom && current == pair[0])
                    {
                        // Older text packs replace the base table itself.
                        if (!originals.TryGetValue(key, out var original))
                        {
                            if (_scopedTextPack) continue;
                            original = pair[1];
                        }
                        if (current != original) updates[key] = original;
                    }
                }
                if (updates.Count > 0)
                {
                    table.MergeWith(updates);
                    changed = true;
                }
            }
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Localization sync notice: {ex.Message}");
        }
        return changed;
    }

    private static void EnsureSwapsLoaded()
    {
        if (_swaps != null) return;
        try
        {
            if (!Godot.FileAccess.FileExists(SwapJsonPath)) return;
            using var fa = Godot.FileAccess.Open(SwapJsonPath, Godot.FileAccess.ModeFlags.Read);
            if (fa == null) return;
            var txt = fa.GetAsText();
            _scopedTextPack = Godot.FileAccess.FileExists(TextLocaleDir + "characters.json");
            _swaps = JsonSerializer.Deserialize<Dictionary<string, Dictionary<string, string[]>>>(txt);
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Failed reading swap.json: {ex.Message}");
        }
    }
}

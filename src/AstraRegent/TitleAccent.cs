using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Nodes.Cards;

namespace AstraRegent;

internal static partial class RoyalCardFrame
{
    // Keyword and replay changes can update just the title, without UpdateVisuals.
    [HarmonyPatch(typeof(NCard), "UpdateTitleLabel")]
    static class TitleRefresh
    {
        [HarmonyPostfix, HarmonyPriority(Priority.Last)]
        static void AfterTitle(NCard __instance)
        {
            if (Skins.TryGetValue(__instance, out var skin)) skin.SyncTitleAccent();
        }
    }

    sealed partial class Skin
    {
        static readonly NodePath AccentPath = new("MintyUpgradeAccent");
        Label? _nativeAccent;

        public void SyncTitleAccent()
        {
            if (_face == null) return;
            // Minty Spire 2 adds a second copy of the native glyphs on demand.
            // SelfModulate on TitleLabel hides only its own glyphs, not its children.
            // Leave Minty's Show/Hide state intact for a return to native frames.
            var accent = _title.GetNodeOrNull<Label>(AccentPath);
            if (accent == null || accent == _nativeAccent) return;
            _nativeAccent = accent;
            var saved = accent.SelfModulate;
            accent.SelfModulate = new Color(saved, 0);
            _restore.Add(() => {
                if (GodotObject.IsInstanceValid(accent)) accent.SelfModulate = saved;
                _nativeAccent = null;
            });
        }
    }
}

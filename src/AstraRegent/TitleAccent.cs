using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Cards;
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
            if (Skins.TryGetValue(__instance, out var skin) && __instance.Model is { } model)
            {
                var levelChanged = skin.LastTitleLevel is int previous && previous != model.CurrentUpgradeLevel;
                skin.SyncTitle(model);
                // A title-only host update may change the upgrade level in place.
                // A normal UpdateVisuals cancels this deferred fallback in its postfix.
                if (levelChanged && __instance.DisplayingPile == PileType.None && __instance.IsInsideTree())
                {
                    var ticket = PendingPreviews.GetValue(__instance, static _ => new object());
                    QueuePreviewRefresh(__instance, ticket);
                }
            }
        }
    }

    sealed partial class Skin
    {
        static readonly NodePath AccentPath = new("MintyUpgradeAccent");
        Label? _nativeAccent;
        int _accentTint = -1;

        public void SyncTitleAccent()
        {
            if (_face == null) return;
            // Minty Spire 2 adds a second copy of the native glyphs on demand.
            // SelfModulate on TitleLabel hides only its own glyphs, not its children.
            // Leave Minty's Show/Hide state intact for a return to native frames.
            var accent = _title.GetNodeOrNull<Label>(AccentPath);
            if (accent == null) return;
            var tint = accent.SelfModulate;
            if (accent == _nativeAccent && tint.A == 0) return;
            // The host can recolour or replace this label without refreshing
            // the rest of the card. Restore its latest tint when we leave.
            if (_accentTint < 0)
            {
                _accentTint = SaveNative(accent, CanvasItem.PropertyName.SelfModulate, tint);
                _restore.Add(() => { _nativeAccent = null; _accentTint = -1; });
            }
            else _native![_accentTint] = tint;
            _nativeAccent = accent;
            if (tint.A != 0) accent.SelfModulate = new Color(tint, 0);
        }
    }
}

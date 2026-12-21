using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;

namespace AstraRegent;

// Let the game's large projectile run its own sequence and WaitTime.
// Suppress only its visual when this exact Bombardment has a live replacement.
[HarmonyPatch]
internal static class OrbitalShot
{
    private static bool Enabled => AstraSettings.Current.EnableCardVfx &&
        !AstraSettings.Current.RegentFxCompat && !AstraKillShowPatch.IsTakeoverActive &&
        SaveManager.Instance.PrefsSave.FastMode != FastModeType.Instant;

    [HarmonyPostfix, HarmonyPatch(typeof(NLargeMagicMissileVfx), nameof(NLargeMagicMissileVfx.Create),
        new[] { typeof(Vector2), typeof(Color) })]
    private static void AfterCreate(Color __1, NLargeMagicMissileVfx? __result)
    {
        if (__result != null && __1.IsEqualApprox(Color.FromHtml("50b598")) &&
            AstraCastAudio.CurrentCard is Bombardment card)
            HideIfOwned(card, __result, "bombardment", __result.WaitTime);
    }

    [HarmonyPostfix, HarmonyPatch(typeof(NSmallMagicMissileVfx), nameof(NSmallMagicMissileVfx.Create),
        new[] { typeof(Vector2), typeof(Color) })]
    private static void AfterStar(Color __1, NSmallMagicMissileVfx? __result)
    {
        if (__result != null && __1.IsEqualApprox(Color.FromHtml("50b598")) &&
            AstraCastAudio.CurrentCard is GuidingStar card)
            HideIfOwned(card, __result, "guiding_star", __result.WaitTime);
    }

    // SpikeSplash sends its four images to two different scene roots.
    // Their visibility is independent of the orchestration node.
    [HarmonyPostfix, HarmonyPatch(typeof(NFgGroundSpikeVfx), nameof(NFgGroundSpikeVfx.Create))]
    private static void AfterFrontSpike(NFgGroundSpikeVfx? __result) => CheckSpike(__result);

    [HarmonyPostfix, HarmonyPatch(typeof(NBgGroundSpikeVfx), nameof(NBgGroundSpikeVfx.Create))]
    private static void AfterBackSpike(NBgGroundSpikeVfx? __result) => CheckSpike(__result);

    private static void CheckSpike(NBgGroundSpikeVfx? __result)
    {
        if (__result != null && AstraCastAudio.CurrentCard is CrushUnder card)
            HideIfOwned(card, __result, "crush_under", 0);
    }

    private static void HideIfOwned(MegaCrit.Sts2.Core.Models.CardModel card, CanvasItem visual, string id, float wait)
    {
        if (card.Owner?.Character is not Regent || !Enabled) return;
        var owner = card.Owner.Creature;
        var combat = owner.CombatState;
        int key = AstraPerformanceEvents.Key(card);
        if (combat == null || key == 0) return;
        // CardPlayStarted enqueues the director's setup first on this queue.
        Callable.From(() =>
        {
            if (owner.CombatState != combat || !Enabled || !GodotObject.IsInstanceValid(visual) ||
                visual.IsQueuedForDeletion()) return;
            var director = NCombatRoom.Instance?.GetCreatureNode(owner)?.Visuals?.GetNodeOrNull("AstraDirector");
            if (director == null || !director.IsInsideTree() || !director.HasMethod("_cp_shot_ready") ||
                !director.Call("_cp_shot_ready",key,id).AsBool()) return;
            visual.Hide();
            if (OS.GetEnvironment("ASTRA_PREVIEW_TRACE") == "1")
                GD.Print($"ASTRA_CP owns {id} key={key} native_visible={visual.Visible} wait={wait}");
        }).CallDeferred();
    }
}

using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.GameActions;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;
using System.Globalization;

namespace AstraRegent;

// The native game places the local player first visually on every peer.
// Neither the leftmost creature nor the first slot identifies a card's owner.
[HarmonyPatch]
internal static class PartyPresentation
{
    private static string Seat(Player player) => player.NetId.ToString(CultureInfo.InvariantCulture);

    [HarmonyPostfix, HarmonyPatch(typeof(NCreature), nameof(NCreature.Create))]
    private static void BindView(NCreature? __result)
    {
        if (__result?.Entity?.Player is not { Character: Regent } player ||
            __result.Visuals?.GetNodeOrNull("AstraDirector") is not { } director ||
            !director.HasMethod("_bind_party_view")) return;
        var count = player.RunState?.Players.Count ?? 1;
        if (count <= 1) return;
        bool local = LocalContext.IsMe(player);
        // Local moon stays at its solo position. Reserve distinct lanes for allies.
        int lane = local ? 0 : 1 + player.RunState!.Players.TakeWhile(p=>p != player).Count(p=>!LocalContext.IsMe(p));
        director.Call("_bind_party_view", count, local, Seat(player), lane);
    }

    [HarmonyPostfix, HarmonyPatch(typeof(NSovereignBladeVfx), nameof(NSovereignBladeVfx.Create))]
    private static void BindEffect(CardModel __0, NSovereignBladeVfx? __result)
    {
        if (__result != null && __0.Owner is { Character: Regent } player && player.RunState?.Players.Count > 1)
            __result.SetMeta("astra_seat", Seat(player));
    }

    // Tutor ends its PlayCardAction before the recipient responds. For the
    // later choice use the game's action source and the actual successful move.
    [HarmonyPostfix, HarmonyPatch(typeof(CardPileCmd), nameof(CardPileCmd.Add),
        new[] { typeof(CardModel), typeof(PileType), typeof(CardPilePosition), typeof(AbstractModel), typeof(bool) })]
    private static void OnMove(CardModel __0, PileType __1, Task<CardPileAddResult> __result)
    {
        if (__1 != PileType.Hand || RunManager.Instance.ActionExecutor?.CurrentlyRunningAction
            is not GenericHookGameAction { ChoiceContext: { Source: Tutor source, Owner: { } recipient } }
            || recipient != __0.Owner || source.Owner?.Character is not Regent ||
            AstraPerformanceEvents.Key(source) != 0 || recipient.Creature.CombatState is not { } state) return;
        var caster = source.Owner.Creature;
        async Task Observe()
        {
            CardPileAddResult result;
            try { result = await __result; }
            catch (Exception) { return; } // The original operation owns its failures.
            if (!result.success || result.cardAdded != __0 || result.oldPile?.Type != PileType.Draw ||
                result.targetPile != PileType.Hand) return;
            Callable.From(() =>
            {
                if (caster.CombatState != state || recipient.Creature.CombatState != state ||
                    SaveManager.Instance.PrefsSave.FastMode == FastModeType.Instant ||
                    NCombatRoom.Instance is not { } room ||
                    room.GetCreatureNode(caster)?.Visuals is not { } actor ||
                    actor.GetNodeOrNull("AstraDirector") is not { } director ||
                    !director.HasMethod("_party_tutor_arrival") ||
                    room.GetCreatureNode(recipient.Creature)?.Hitbox is not { } box) return;
                director.Call("_party_tutor_arrival", actor.ToLocal(box.GetGlobalTransform() * (box.Size * .5f)));
            }).CallDeferred();
        }
        _ = Observe();
    }
}

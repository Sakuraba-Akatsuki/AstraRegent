using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;

namespace AstraRegent;

[HarmonyPatch]
internal static class AstraCosmosBridge
{
    private static readonly AsyncLocal<OrbitPower?> OrbitSource = new();
    private static readonly int[] Empty = [0, 0];
    private static readonly int[] Suspended = [-1, 0];
    private static bool Instant => SaveManager.Instance.PrefsSave.FastMode == FastModeType.Instant;

    // Slot 0 is the first Orbit's remaining cost, slot 1 is Black Hole's
    // stack. Further Orbit instances have their own counters, even across turns.
    internal static int[] ReadPowers(Creature actor)
    {
        if (Instant || actor.CombatState == null || !actor.IsAlive) return Suspended;
        var powers = actor.Powers;
        int hole = 0, count = 0;
        Span<int> rings = powers.Count <= 16 ? stackalloc int[16] : new int[powers.Count];
        for (int i = 0; i < powers.Count; i++)
        {
            if (powers[i] is BlackHolePower singularity) hole = Math.Max(0, singularity.Amount);
            else if (powers[i] is OrbitPower { Amount: > 0 } orbit)
                rings[count++] = Math.Clamp(orbit.DisplayAmount, 1, 4);
        }
        if (hole == 0 && count == 0) return Empty;
        int[] result = new int[Math.Max(2, count + 1)];
        result[0] = count > 0 ? rings[0] : 0;
        result[1] = hole;
        if (count > 1) rings[1..count].CopyTo(result.AsSpan(2));
        return result;
    }

    // Keep the scope across the original async continuation without changing
    // its Task. Observe the credited amount after modifiers, not the spend.
    [HarmonyPrefix, HarmonyPatch(typeof(OrbitPower), nameof(OrbitPower.AfterEnergySpent))]
    private static void BeginRefund(OrbitPower __instance, out OrbitPower? __state)
    {
        __state = OrbitSource.Value;
        OrbitSource.Value = __instance;
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(OrbitPower), nameof(OrbitPower.AfterEnergySpent))]
    private static void EndRefund(OrbitPower? __state) => OrbitSource.Value = __state;

    [HarmonyPrefix, HarmonyPatch(typeof(PlayerCombatState), nameof(PlayerCombatState.GainEnergy))]
    private static void BeforeCredit(PlayerCombatState __instance, out int __state) => __state = __instance.Energy;

    [HarmonyPostfix, HarmonyPatch(typeof(PlayerCombatState), nameof(PlayerCombatState.GainEnergy))]
    private static void AfterCredit(PlayerCombatState __instance, int __state)
    {
        var source = OrbitSource.Value;
        if (source?.Owner is not { Player.Character: Regent } owner ||
            !ReferenceEquals(owner.Player.PlayerCombatState, __instance) ||
            owner.CombatState is not { } combat || Instant || AstraKillShowPatch.IsTakeoverActive) return;
        int gained = __instance.Energy - __state;
        if (gained <= 0) return;
        Callable.From(() =>
        {
            if (owner.CombatState != combat || Instant || AstraKillShowPatch.IsTakeoverActive) return;
            var node=NCombatRoom.Instance?.GetCreatureNode(owner)?.Visuals?.GetNodeOrNull("AstraDirector");
            if (node == null) return;
            // Resolve the instance at presentation time, in exactly ReadPowers' order.
            // A refunded satellite must never reset the other systems' lights.
            int index=0;
            foreach(var power in owner.Powers)
            {
                if (power is not OrbitPower { Amount: > 0 }) continue;
                if (ReferenceEquals(power,source))
                {
                    if (node.HasMethod("_on_orbit_credit_at")) node.Call("_on_orbit_credit_at",gained,index);
                    else node.Call("_on_orbit_refund",gained);
                    return;
                }
                index++;
            }
        }).CallDeferred();
    }
}

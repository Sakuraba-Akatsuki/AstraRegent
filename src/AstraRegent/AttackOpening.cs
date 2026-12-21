using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.ValueProps;
using MegaCrit.Sts2.Core.Combat.History;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Localization.DynamicVars;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace AstraRegent;

internal static partial class AstraKillShowPatch
{
    // Only a play already accepted by the game can reserve the opening. The preview API
    // works on the live combat state without playing the card or choosing random targets.
    [HarmonyPrefix, HarmonyPriority(Priority.First)]
    [HarmonyPatch(typeof(CombatHistory),nameof(CombatHistory.CardPlayStarted))]
    private static void BeforeCardVisuals(ICombatState combatState, CardPlay cardPlay)
    {
        if (_pending != null || _confirmedCombat == combatState || IsTakeoverActive ||
            cardPlay.Card.Type != CardType.Attack || cardPlay.Player.Character is not Regent ||
            !Enabled(combatState)) return;
        try
        {
            var actor = cardPlay.Player.Creature;
            if (!LocalContext.IsMe(actor) || actor.CombatState != combatState) return;
            var card = cardPlay.Card;
            var living = combatState.Enemies.Where(e => e.IsPrimaryEnemy && e.IsAlive).ToArray();
            if (living.Length == 0 || living.Any(e => !e.IsHittable)) return;
            if (card.TargetType == TargetType.AnyEnemy)
            {
                if (living.Length != 1 || !ReferenceEquals(living[0],cardPlay.Target)) return;
            }
            else if (card.TargetType == TargetType.RandomEnemy)
            {
                // No RNG or target sampling. A random target is knowable only if it is unique.
                if (living.Length!=1 || combatState.Enemies.Count(e=>e.IsAlive&&e.IsHittable)!=1) return;
            }
            else if (card.TargetType != TargetType.AllEnemies) return;

            // An AOE tooltip is not a preview for each creature. One enemy can have
            // Buffer while the card still shows full damage against the group.
            DynamicVar? damage = null;
            int hits = 1;
            foreach (var v in card.DynamicVars.Values)
            {
                if ((v.Name == "Damage" && v is DamageVar) ||
                    (v.Name == "CalculatedDamage" && v is CalculatedDamageVar))
                {
                    if (damage != null) return; // Ambiguous payload; use the actual attack command.
                    damage = v;
                }
                if (v.Name == "HitCount")
                    hits = (int)Math.Clamp(decimal.Floor(v.PreviewValue),0m,1000m);
            }
            if (damage == null || damage.PreviewValue<1 || hits<1) return;
            var props = damage is DamageVar flat ? flat.Props : ((CalculatedDamageVar)damage).Props;
            var totals = DamageByAction.GetOrCreateValue(cardPlay);
            long sum=0;
            foreach (var unit in living)
            {
                decimal amount = damage.PreviewValue;
                // For a nontargeted attack, ask the normal card-preview pipeline about the
                // actual defender. Never feed a buffed tooltip into the modifier chain again.
                if (card.TargetType != TargetType.AnyEnemy && damage is DamageVar basic)
                    amount = Hook.ModifyDamage(combatState.RunState,combatState,unit,actor,basic.BaseValue,
                        props,card,cardPlay,ModifyDamageHookType.All,CardPreviewMode.Normal,out _);
                if (!WouldFinish(combatState,actor,unit,card,props,amount,hits,out long expected))
                {
                    totals.OpeningVetoed=true;
                    return;
                }
                sum += expected;
            }
            if (sum < AstraSettings.Current.KillShowMinDamage || Hook.ShouldStopCombatFromEnding(combatState))
            {
                totals.OpeningVetoed=true;
                return;
            }
            // Withhold all numbers until OnVictory sees the real results, including overkill.
            var p = CapturePresentation(combatState,actor,living.MaxBy(e=>e.MaxHp)!,living,card,
                null,totals,cardPlay,0,0,0);
            if (p == null) return;
            Start(p);
            if (System.Environment.GetEnvironmentVariable("BLADE_TRACE") == "1")
                GD.Print($"[BladeShow] opening {card.Id.Entry} before card FX t={Time.GetTicksUsec()} preview={damage.PreviewValue} hits={hits} targets={living.Length}");
        }
        catch (Exception ex)
        {
            if (ReferenceEquals(_pending?.Forecast,cardPlay)) DiscardPending();
            GD.PrintErr($"[AstraRegent] Attack opening bypassed: {ex.Message}");
        }
    }

    private static bool WouldFinish(ICombatState state,Creature dealer,Creature target,
        CardModel? card,ValueProp props,decimal amount,int hits,out long loss)
    {
        loss=0;
        if (amount<1 || hits<1) return false;
        long perWave=0;
        bool killed=false;
        foreach (var r in CreatureCmd.GetDamageResultsPreview(state.RunState,state,target,amount,props,
            dealer,card,DamagePreviewTiming.Immediate))
        {
            if (!ReferenceEquals(r.Receiver,target)) continue;
            perWave += (long)r.TotalDamage + r.OverkillDamage;
            killed |= r.WasTargetKilled;
        }
        if (perWave<=0 || (hits==1&&!killed)) return false;
        long block = (props & ValueProp.Unblockable)!=0 ? 0 : target.Block;
        long required = (long)target.CurrentHp + block;
        long waves = (required+perWave-1)/perWave;
        if (waves>hits || (waves==1&&!killed)) return false;
        loss=perWave*waves-block;
        return true;
    }

    // Card presentation is reversible. Store only the visual callbacks for this exact
    // play; a rollback must never call TryManualPlay, the damage command or any hook.
    internal static bool ReserveCue(CardPlay play,Action cue)
    {
        if (_pending is not { } p || !ReferenceEquals(p.Forecast,play)) return false;
        p.Cues.Add(cue);
        return true;
    }

    internal static void ReserveContact(CardModel? card,Action cue)
    {
        if (_pending is {Forecast:CardPlay play} p && ReferenceEquals(play.Card,card))
            p.Cues.Add(cue);
    }

    private static void RestorePresentation(Prepared p)
    {
        if (p.Cues.Count==0 || p.Forecast is not CardPlay play ||
            play.Player.Creature.CombatState!=p.Combat || NCombatRoom.Instance!=_room ||
            !GodotObject.IsInstanceValid(p.Director) || !p.Director.IsInsideTree()) return;
        if (System.Environment.GetEnvironmentVariable("BLADE_TRACE") == "1")
            GD.Print($"[BladeShow] restore ordinary {play.Card.Id.Entry} cues={p.Cues.Count}");
        foreach (var cue in p.Cues) Callable.From(cue).CallDeferred();
        p.Cues.Clear();
    }

    [HarmonyPrefix, HarmonyPriority(Priority.First)]
    [HarmonyPatch(typeof(CombatHistory),nameof(CombatHistory.CardPlayFinished))]
    private static void ConfirmPlay(CardPlay cardPlay)
    {
        if (_pending is not { } p || !ReferenceEquals(p.Forecast,cardPlay)) return;
        if (!p.SawFinalKill || HasLivingPrimary(p.Combat) ||
            p.Totals.Damage < AstraSettings.Current.KillShowMinDamage)
            DiscardPending();
    }
}

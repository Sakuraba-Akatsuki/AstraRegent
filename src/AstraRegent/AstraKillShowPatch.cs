using System.Reflection;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Commands.Builders;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Audio;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;
using MegaCrit.Sts2.Core.ValueProps;

namespace AstraRegent;

[HarmonyPatch]
internal static partial class AstraKillShowPatch
{
    private const string ShowScript = "res://astra_regent/scripts/astra_kill_show.gd";

    private static readonly FieldInfo? HitCountField = AccessTools.Field(typeof(AttackCommand), "_hitCount");
    private static readonly FieldInfo? BaseDamageField = AccessTools.Field(typeof(AttackCommand), "_damagePerHit");
    private static readonly FieldInfo? CalculatedDamageField = AccessTools.Field(typeof(AttackCommand), "_calculatedDamageVar");
    private static readonly FieldInfo? BeforeDamageField = AccessTools.Field(typeof(AttackCommand), "_beforeDamage");

    private sealed class Totals
    {
        // Combat visuals have their own counters. Never use local-only finisher hit totals for them.
        internal int PresentationSteps;
        internal bool OpeningVetoed;
        public int Damage, Hits, Overkill;
        public void Add(DamageResult result, bool firstTarget)
        {
            Damage = Clamp((long)Damage + result.UnblockedDamage + result.OverkillDamage);
            Overkill = Clamp((long)Overkill + result.OverkillDamage);
            if (firstTarget) Hits = Clamp((long)Hits + 1);
        }
    }

    private sealed class DamageBatch(Totals totals, BlackHolePower? power)
    {
        public int Step;
        public readonly HashSet<Creature> Targets = new(ReferenceEqualityComparer.Instance);
        public Totals Totals { get; } = totals;
        public BlackHolePower? Power { get; } = power;
        public bool Counted { get; set; }
        public Creature? KilledPrimary { get; set; }
        // Damage is applied to the complete wave before the individual callbacks are dispatched.
        // Keep the pre-wave participants, never enumerate the game's lazy damage inputs twice.
        public Creature[] PrimaryAtStart { get; init; } = [];
    }

    private sealed record Prepared(ICombatState Combat, Creature Target, Node Director, CanvasLayer Show,
        Godot.Collections.Dictionary Info, Totals Totals, object? Forecast)
    {
        public bool SawFinalKill { get; set; }
        public List<Action> Cues { get; } = new();
    }

    private static readonly ConditionalWeakTable<object, Totals> DamageByAction = new();
    private static readonly AsyncLocal<AttackCommand?> CurrentAttack = new();
    private static readonly AsyncLocal<BlackHolePower?> CurrentBlackHole = new();
    private static readonly AsyncLocal<DamageBatch?> CurrentBatch = new();
    // A power hit has no card source. Restrict the visual to its own damage batch,
    // including when a different card is still being resolved.
    internal static bool IsHolePulse(Creature actor) => CurrentBatch.Value?.Power?.Owner == actor;
    internal static (int Step, bool Primary) RegisterVisualHit(Creature target)
    {
        var batch = CurrentBatch.Value;
        if (batch == null) return (1, true);
        if (!batch.Targets.Add(target)) return (0, false);
        bool first = batch.Step == 0;
        if (first) batch.Step = ++batch.Totals.PresentationSteps;
        return (batch.Step, first);
    }
    private static Prepared? _pending;
    private static ICombatState? _confirmedCombat;
    private static NCombatRoom? _room;
    private static CanvasLayer? _activeShow;
    private static string? _deferredMusic;
    private static readonly List<(string Param, string Value)> DeferredMusicParams = new();

    internal static bool IsTakeoverActive => _activeShow is { } show && GodotObject.IsInstanceValid(show)
        && !show.IsQueuedForDeletion() && show.Visible;

    private static bool Enabled(ICombatState combat) =>
        RegentSkin.Active && combat.Players.Count == 1 && RunManager.Instance.IsSingleplayerOrFakeMultiplayer &&
        ModulePolicy.Finishers &&
        SaveManager.Instance.PrefsSave.FastMode != FastModeType.Instant &&
        NCombatRoom.Instance is { Mode: CombatRoomMode.ActiveCombat };

    private static int Clamp(long n) => (int)Math.Clamp(n, 0, int.MaxValue);
    private static Totals ForAttack(AttackCommand attack) =>
        DamageByAction.GetOrCreateValue((object?)attack.CardPlay ?? attack);

    private static void ReleaseAudio(CanvasLayer show)
    {
        if (!ReferenceEquals(_activeShow, show)) return;
        _activeShow = null;
        VoiceSystem.EndShow();
        string? music = _deferredMusic;
        var parameters = DeferredMusicParams.ToArray();
        _deferredMusic = null;
        DeferredMusicParams.Clear();
        try
        {
            var manager = NAudioManager.Instance;
            if (manager == null || !GodotObject.IsInstanceValid(manager)) return;
            if (music != null) manager.PlayMusic(music);
            foreach (var (param, value) in parameters) manager.UpdateMusicParameter(param, value);
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Deferred music restore skipped: {ex.Message}");
        }
    }

    private static void DiscardPending(bool restore = true)
    {
        var p = _pending;
        _pending = null;
        if (p == null) return;
        try
        {
            if (!GodotObject.IsInstanceValid(p.Show)) return;
            if (p.Forecast != null && p.Show.HasMethod("cancel_forecast"))
                p.Show.Call("cancel_forecast"); // Its hidden layer may still own a pressed key.
            else if (!p.Show.IsQueuedForDeletion())
                p.Show.QueueFree();
        }
        catch (Exception ex) { GD.PrintErr($"[AstraRegent] Could not discard finisher: {ex.Message}"); }
        finally { ReleaseAudio(p.Show); if (restore) RestorePresentation(p); }
    }

    private static Godot.Collections.Array CollectTransientCombatUi(NCombatRoom room) =>
        BladeCaptureUi(room);

    private static Godot.Collections.Array BladeCaptureUi(NCombatRoom room)
    {
        var ui = AstraCombatBridge.CaptureUi(room);
        if (room.BackCombatVfxContainer is { } back && GodotObject.IsInstanceValid(back)) ui.Add(back);
        return ui;
    }

    private static (Vector2 Feet, Vector2 Center, float Height) MeasureEnemyScreenGeometry(NCreature? foeNode)
    {
        Vector2 feet = new(1380f, 700f);
        float height = 280f;
        if (foeNode != null && GodotObject.IsInstanceValid(foeNode))
        {
            feet = foeNode.Visuals != null
                ? foeNode.Visuals.GetGlobalTransformWithCanvas().Origin
                : foeNode.GetGlobalTransformWithCanvas().Origin;
            Vector2 center = feet + new Vector2(0f, -140f);
            if (foeNode.Visuals?.GetNodeOrNull("Bounds") is Control bounds)
            {
                Rect2 r = (bounds.GetGlobalTransformWithCanvas() * new Rect2(Vector2.Zero, bounds.Size)).Abs();
                if (r.Size.Y > 24f)
                {
                    center = r.GetCenter();
                    height = r.Size.Y;
                    feet = new Vector2(center.X, r.End.Y);
                }
            }
            return (feet, center, height);
        }
        return (feet, feet + new Vector2(0f, -140f), height);
    }

    private static bool HasLivingPrimary(ICombatState combat) =>
        combat.Enemies.Any(e => e.IsPrimaryEnemy && e.IsAlive);

    private static void WriteStats(Prepared p)
    {
        p.Info["damage"] = p.Totals.Damage;
        p.Info["overkill"] = p.Totals.Overkill;
        p.Info["hits"] = Math.Max(1, p.Totals.Hits);
        if (p.Forecast != null && GodotObject.IsInstanceValid(p.Show) && p.Show.HasMethod("update_settled_stats"))
            p.Show.Call("update_settled_stats", p.Info);
    }

    private static Prepared? CapturePresentation(ICombatState combat, Creature dealer, Creature focal,
        IReadOnlyList<Creature> targets, CardModel? source, BlackHolePower? power, Totals totals,
        object? forecast, int damage, int hits, int overkill)
    {
        var room = NCombatRoom.Instance;
        var actor = room?.GetCreatureNode(dealer);
        var director = actor?.Visuals?.GetNodeOrNull("AstraDirector");
        if (room == null || actor == null || director == null) return null;
        var bodies = new Godot.Collections.Array();
        var focalNode = room.GetCreatureNodeIncludingDying(focal);
        if (focalNode?.Visuals is { } focalBody) bodies.Add(focalBody);
        foreach (var other in targets)
            if (other != focal && room.GetCreatureNodeIncludingDying(other)?.Visuals is { } body) bodies.Add(body);

        var (feet, center, height) = MeasureEnemyScreenGeometry(focalNode);
        var info = new Godot.Collections.Dictionary
        {
            ["card_id"] = power != null ? "black_hole" : source?.Id.Entry.ToLowerInvariant() ?? "",
            ["card_title"] = power?.Title.GetFormattedText() ?? source?.Title ?? "",
            ["damage"] = damage, ["overkill"] = overkill, ["hits"] = Math.Max(1, hits),
            ["round"] = combat.RoundNumber, ["stars"] = dealer.Player?.PlayerCombatState?.Stars ?? 0,
            ["is_boss_or_elite"] = combat.RunState.CurrentRoom?.RoomType is RoomType.Elite or RoomType.Boss,
            ["actor_feet"] = actor.GetGlobalTransformWithCanvas().Origin,
            ["foe_feet"] = feet, ["foe_center"] = center, ["foe_height"] = height, ["forecast"] = forecast != null, ["opening"] = forecast is CardPlay
        };
        if (ResourceLoader.Load<GDScript>(ShowScript)?.New().AsGodotObject() is not CanvasLayer show) return null;
        var p = new Prepared(combat, focal, director, show, info, totals, forecast);
        _room = room;
        _pending = p;
        show.Name = "AstraKillShow";
        room.AddChild(show);
        show.TreeExiting += () => ReleaseAudio(show);
        show.VisibilityChanged += () =>
        {
            if (!show.Visible)
            {
                ReleaseAudio(show);
                if (p.Forecast is CardPlay && ReferenceEquals(_pending,p) && !p.SawFinalKill)
                    DiscardPending();
            }
        };
        show.Call("prepare", info, bodies, CollectTransientCombatUi(room));
        return p;
    }

    private static void Start(Prepared p)
    {
        _activeShow = p.Show;
        VoiceSystem.BeginShow();
        if (p.Forecast!=null && p.Show.HasMethod("reserve_opening"))
            p.Show.Call("reserve_opening", p.Director, p.Info);
        else
            p.Director.Call("_play_kill_show", p.Show, p.Info);
    }

    [HarmonyPostfix, HarmonyPatch(typeof(Hook), nameof(Hook.BeforeAttack))]
    private static void OnBeforeAttack(ICombatState combatState, AttackCommand command, ref Task __result)
        => __result = BeforeAttackAsync(__result, combatState, command);

    private static async Task BeforeAttackAsync(Task original, ICombatState combat, AttackCommand command)
    {
        await original;
        try
        {
            var p = TryAnticipate(combat, command);
            if (p == null) return;
            Start(p);
            GD.Print($"[AstraRegent] Pre-attack finisher: {p.Info["card_id"]} (awaiting damage resolution)");
            if (Engine.GetMainLoop() is not SceneTree tree) return;
            ulong deadline = Time.GetTicksMsec() + 260;
            while (GodotObject.IsInstanceValid(p.Show) && p.Show.IsInsideTree() &&
                p.Show.Get("_capturing").AsBool() && Time.GetTicksMsec() < deadline)
                await tree.ToSignal(tree, SceneTree.SignalName.ProcessFrame);
        }
        catch (Exception ex)
        {
            if (ReferenceEquals(_pending?.Forecast, command)) DiscardPending();
            GD.PrintErr($"[AstraRegent] Pre-attack finisher skipped: {ex.Message}");
        }
    }

    // Only a presentation estimate. Never run damage modifiers, calculated damage callbacks,
    // hit-count modifiers or death hooks on behalf of the game. The real result owns victory.
    private static Prepared? TryAnticipate(ICombatState combat, AttackCommand command)
    {
        if (_pending != null || _confirmedCombat == combat || IsTakeoverActive || !Enabled(combat)) return null;
        var dealer = command.Attacker;
        if (dealer?.Player?.Character is not Regent || !LocalContext.IsMe(dealer)) return null;
        if (HitCountField?.GetValue(command) is not int hits || hits <= 0 ||
            BaseDamageField?.GetValue(command) is not decimal rawDamage || rawDamage < 1 ||
            CalculatedDamageField == null || CalculatedDamageField.GetValue(command) != null ||
            BeforeDamageField == null || BeforeDamageField.GetValue(command) != null) return null;
        if (Hook.ShouldStopCombatFromEnding(combat)) return null;

        var living = combat.Enemies.Where(e => e.IsAlive && e.IsPrimaryEnemy).ToList();
        if (living.Count == 0) return null;
        var targets = command.SingleTarget is { } only ? new List<Creature> { only } :
            command.IsMultiTargeted ? combat.Enemies.Where(e => e.IsHittable && e.IsAlive).ToList() : new List<Creature>();
        // Random attacks also report IsMultiTargeted. No prediction can choose their target.
        if (command.IsRandomlyTargeted && targets.Count != 1) return null;
        if (living.Any(e => !targets.Contains(e)) || targets.Any(e => !e.IsHittable || !e.IsAlive)) return null;

        var totals = ForAttack(command);
        if (totals.OpeningVetoed) return null;
        long projectedDamage = totals.Damage;
        long projectedOverkill = totals.Overkill;
        long waves = 0;
        long perHit = (long)Math.Min(int.MaxValue, decimal.Floor(rawDamage));
        foreach (var target in targets)
        {
            long block = (command.DamageProps & ValueProp.Unblockable) != 0 ? 0 : target.Block;
            long lethalWave = (target.CurrentHp + block + perHit - 1) / perHit;
            long applied = Math.Min(hits, lethalWave);
            long hpLoss = Math.Max(0L, applied * perHit - block);
            if (target.IsPrimaryEnemy && (hpLoss < target.CurrentHp ||
                !WouldFinish(combat,dealer,target,command.ModelSource as CardModel ?? command.CardPlay?.Card,
                    command.DamageProps,rawDamage,hits,out _))) return null;
            projectedDamage = Clamp(projectedDamage + hpLoss);
            projectedOverkill = Clamp(projectedOverkill + Math.Max(0L, hpLoss - target.CurrentHp));
            waves = Math.Max(waves, applied);
        }
        if (projectedDamage < AstraSettings.Current.KillShowMinDamage) return null;
        var focal = living.OrderByDescending(e => e.MaxHp).First();
        return CapturePresentation(combat, dealer, focal, targets, command.ModelSource as CardModel ?? command.CardPlay?.Card,
            null, totals, command, Clamp(projectedDamage), Clamp(totals.Hits + waves), Clamp(projectedOverkill));
    }

    [HarmonyPatch(typeof(AttackCommand), "ExecuteInternal")]
    private static class AttackScope
    {
        [HarmonyPrefix]
        private static void Prefix(AttackCommand __instance, out AttackCommand? __state)
        {
            __state = CurrentAttack.Value;
            CurrentAttack.Value = __instance;
        }

        [HarmonyPostfix]
        private static void After(AttackCommand __instance, ref Task __result)
            => __result = Complete(__result, __instance);

        private static async Task Complete(Task original, AttackCommand command)
        {
            try { await original; }
            catch
            {
                if (ReferenceEquals(_pending?.Forecast, command)) DiscardPending();
                throw;
            }
            if (_pending is not { } p || !ReferenceEquals(p.Forecast, command)) return;
            try { ValidateForecast(p); }
            catch (Exception ex)
            {
                DiscardPending();
                GD.PrintErr($"[AstraRegent] Could not reconcile finisher: {ex.Message}");
            }
        }

        [HarmonyFinalizer]
        private static void Finalizer(AttackCommand? __state) => CurrentAttack.Value = __state;
    }

    [HarmonyPrefix, HarmonyPatch(typeof(BlackHolePower), "DealDamageToAllEnemies")]
    private static void EnterBlackHole(BlackHolePower __instance, out BlackHolePower? __state)
    {
        __state = CurrentBlackHole.Value;
        CurrentBlackHole.Value = __instance;
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(BlackHolePower), "DealDamageToAllEnemies")]
    private static void LeaveBlackHole(BlackHolePower? __state) => CurrentBlackHole.Value = __state;

    [HarmonyPatch(typeof(CreatureCmd), nameof(CreatureCmd.Damage), new[]
    {
        typeof(PlayerChoiceContext), typeof(IEnumerable<DamageTargetData>), typeof(decimal), typeof(ValueProp),
        typeof(Creature), typeof(CardModel), typeof(CardPlay), typeof(ModifyDamageHookType)
    })]
    private static class DamageScope
    {
        [HarmonyPrefix]
        private static void Prefix(Creature? dealer, CardModel? cardSource, CardPlay? cardPlay, out DamageBatch? __state)
        {
            __state = CurrentBatch.Value;
            CurrentBatch.Value = null;
            if (dealer?.Player?.Character is not Regent) return;
            var power = CurrentBlackHole.Value;
            if (power?.Owner != dealer || cardSource != null || ReferenceEquals(__state?.Power, power)) power = null;
            var attack = CurrentAttack.Value;
            Totals totals;
            if (power == null && cardPlay == null && _pending is { Forecast: CardPlay opening } pending &&
                ReferenceEquals(opening.Card,cardSource) && ReferenceEquals(opening.Player.Creature,dealer)) totals=pending.Totals;
            else if (power == null && cardPlay != null) totals = DamageByAction.GetOrCreateValue(cardPlay);
            else if (power == null && attack?.Attacker == dealer && ReferenceEquals(attack.ModelSource, cardSource))
                totals = ForAttack(attack);
            else totals = new Totals();
            CurrentBatch.Value = new DamageBatch(totals, power)
            {
                PrimaryAtStart = dealer.CombatState is { } state && state.Players.Count == 1 &&
                    ModulePolicy.Finishers
                    ? state.Enemies.Where(x => x.IsPrimaryEnemy && x.IsAlive).ToArray()
                    : []
            };
        }

        [HarmonyFinalizer]
        private static void Finalizer(DamageBatch? __state) => CurrentBatch.Value = __state;
    }

    [HarmonyPrefix, HarmonyPatch(typeof(Hook), nameof(Hook.AfterDamageGiven))]
    private static void OnDamage(ICombatState combatState, Creature? dealer, DamageResult results, CardModel? cardSource)
    {
        try
        {
            var receiver = results.Receiver;
            var batch = CurrentBatch.Value;
            if (batch == null || !receiver.IsEnemy || dealer?.Player?.Character is not Regent || !LocalContext.IsMe(dealer)) return;
            // CreatureCmd.Damage dispatches this hook for each target and redirect in one hit.
            // Count the damage for each enemy but the hit only once, including an AoE wave.
            if (!batch.Counted && _pending is {Forecast: CardPlay} early && ReferenceEquals(early.Totals,batch.Totals) &&
                GodotObject.IsInstanceValid(early.Show) && early.Show.HasMethod("attack_progress"))
                early.Show.Call("attack_progress");
            batch.Totals.Add(results, !batch.Counted);
            batch.Counted = true;
            if (results.WasTargetKilled && receiver.IsPrimaryEnemy) batch.KilledPrimary = receiver;
            if (batch.KilledPrimary is not { } victim || _confirmedCombat == combatState ||
                HasLivingPrimary(combatState) || !Enabled(combatState)) return;

            if (_pending is { } previous && (previous.Combat != combatState || previous.Totals != batch.Totals))
                DiscardPending();
            // AoE results arrive separately. If a later target pushes the same hit over the
            // threshold, its killing primary remains available. Below-threshold kills need no capture.
            if (Hook.ShouldStopCombatFromEnding(combatState))
            {
                DiscardPending();
                return;
            }
            if (batch.Totals.Damage < AstraSettings.Current.KillShowMinDamage) return;
            // CapturePresentation puts the actual last victim first even if a death hook removed it.
            var p = _pending ?? CapturePresentation(combatState, dealer, victim, batch.PrimaryAtStart, cardSource, batch.Power,
                batch.Totals, null, batch.Totals.Damage, batch.Totals.Hits, batch.Totals.Overkill);
            if (p != null) p.SawFinalKill = true;
        }
        catch (Exception ex)
        {
            DiscardPending();
            GD.PrintErr($"[AstraRegent] Settled finisher capture skipped: {ex.Message}");
        }
    }

    private static bool Eligible(Prepared p) =>
        p.SawFinalKill && !HasLivingPrimary(p.Combat) && p.Target.IsDead &&
        p.Totals.Damage >= AstraSettings.Current.KillShowMinDamage && Enabled(p.Combat);

    private static void ValidateForecast(Prepared p)
    {
        if (!Eligible(p) || Hook.ShouldStopCombatFromEnding(p.Combat)) DiscardPending();
        else WriteStats(p);
    }

    [HarmonyPrefix, HarmonyPatch(typeof(Hook), nameof(Hook.AfterPreventingDeath))]
    private static void OnDeathPrevented(ICombatState combatState, Creature creature)
    {
        if (_pending?.Combat == combatState && creature.IsPrimaryEnemy) DiscardPending();
    }

    [HarmonyPrefix, HarmonyPatch(typeof(Hook), nameof(Hook.AfterCreatureAddedToCombat))]
    private static void OnCreatureAdded(ICombatState combatState, Creature creature)
    {
        if (_pending?.Combat == combatState && creature.IsPrimaryEnemy && creature.IsAlive) DiscardPending();
    }

    [HarmonyPrefix, HarmonyPatch(typeof(Hook), nameof(Hook.AfterCombatVictory))]
    private static void OnVictory(ICombatState combatState)
    {
        var p = _pending;
        if (p == null || p.Combat != combatState) return;
        try
        {
            if (!Eligible(p)) { DiscardPending(); return; }
            WriteStats(p);
            if (p.Forecast == null)
            {
                if (!GodotObject.IsInstanceValid(p.Director) || !p.Director.IsInsideTree() ||
                    !GodotObject.IsInstanceValid(p.Show) || !p.Show.IsInsideTree()) { DiscardPending(); return; }
                Start(p);
            }
            // A skipped forecast has already played. Confirm it without creating a new layer.
            p.Cues.Clear();
            _confirmedCombat = combatState;
            _pending = null;
            GD.Print($"[AstraRegent] Confirmed finisher: {p.Info["card_id"]} ({p.Totals.Damage} damage, {p.Totals.Hits} hits, {p.Totals.Overkill} overkill)");
        }
        catch (Exception ex)
        {
            DiscardPending();
            GD.PrintErr($"[AstraRegent] Finisher confirmation skipped: {ex.Message}");
        }
    }

    [HarmonyPrefix, HarmonyPatch(typeof(NCombatRoom), nameof(NCombatRoom._ExitTree))]
    private static void OnRoomExit(NCombatRoom __instance)
    {
        if (!ReferenceEquals(_room, __instance)) return;
        ResetCombat();
    }

    [HarmonyPrefix, HarmonyPatch(typeof(CombatManager), nameof(CombatManager.SetUpCombat))]
    private static void ResetCombat()
    {
        // A track requested by the previous room must not play over its successor.
        _deferredMusic = null;
        DeferredMusicParams.Clear();
        DiscardPending(false);
        if (_activeShow is { } show)
        {
            _activeShow = null;
            if (GodotObject.IsInstanceValid(show) && !show.IsQueuedForDeletion()) show.QueueFree();
        }
        _confirmedCombat = null;
        _room = null;
        DamageByAction.Clear();
    }

    [HarmonyPrefix, HarmonyPatch(typeof(NAudioManager), nameof(NAudioManager.PlayOneShot), new[] { typeof(string), typeof(Dictionary<string, float>), typeof(float) })]
    private static bool SuppressVanillaSfxWithParams() => !IsTakeoverActive;

    [HarmonyPrefix, HarmonyPatch(typeof(NAudioManager), nameof(NAudioManager.PlayOneShot), new[] { typeof(string), typeof(float) })]
    private static bool SuppressVanillaSfxSimple() => !IsTakeoverActive;

    // The reward fanfare bypasses NAudioManager.PlayOneShot and otherwise overlaps the quiet cut.
    [HarmonyPrefix, HarmonyPatch(typeof(MegaCrit.Sts2.Core.Audio.Debug.NDebugAudioManager), "Play")]
    private static bool SuppressEarlyFanfare(string __0, ref int __result)
    {
        if (!IsTakeoverActive || !string.Equals(__0, "victory.mp3", StringComparison.OrdinalIgnoreCase))
            return true;
        __result = -1;
        return false;
    }

    [HarmonyPrefix, HarmonyPatch(typeof(NAudioManager), nameof(NAudioManager.PlayMusic), new[] { typeof(string) })]
    private static bool DeferVictoryMusic(string music)
    {
        if (!IsTakeoverActive) return true;
        _deferredMusic = music;
        DeferredMusicParams.Clear();
        return false;
    }

    [HarmonyPrefix, HarmonyPatch(typeof(NAudioManager), nameof(NAudioManager.UpdateMusicParameter), new[] { typeof(string), typeof(string) })]
    private static bool DeferVictoryMusicParam(string parameter, string value)
    {
        if (!IsTakeoverActive) return true;
        DeferredMusicParams.Add((parameter, value));
        return false;
    }

    [HarmonyPrefix, HarmonyPatch(typeof(NAudioManager), nameof(NAudioManager.StopMusic))]
    private static void OnMusicStopped()
    {
        _deferredMusic = null;
        DeferredMusicParams.Clear();
    }
}

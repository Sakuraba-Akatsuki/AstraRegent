using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Combat.History;
using MegaCrit.Sts2.Core.Commands.Builders;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;
using System.Reflection;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Cards.Holders;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using System.Runtime.CompilerServices;
using MegaCrit.Sts2.Core.ValueProps;

namespace AstraRegent;

[HarmonyPatch]
internal static class AstraCombatBridge
{
    // The base game owns both counters. Never predict them from hand size, cost or damage.
    private static readonly FieldInfo? InternalData = AccessTools.Field(typeof(PowerModel), "_internalData");
    private static readonly FieldInfo? Played = typeof(VoidFormPower)
        .GetNestedType("Data", BindingFlags.Public | BindingFlags.NonPublic)?
        .GetField("cardsPlayedThisTurn", BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
    private static readonly PropertyInfo? BladeDamage = AccessTools.Property(typeof(SovereignBlade), "CurrentDamage");
    private static bool Instant => SaveManager.Instance.PrefsSave.FastMode == FastModeType.Instant;
    private static Vector2I VoidStars(Creature owner)
    {
        if (owner.CombatState == null || owner.GetPower<VoidFormPower>() is not { Amount: > 0 } form)
            return Vector2I.Zero;
        var data = InternalData?.GetValue(form);
        if (data == null || Played?.DeclaringType?.IsInstanceOfType(data) != true ||
            Played.GetValue(data) is not int spent) return Vector2I.Zero;
        return new Vector2I(Math.Clamp(form.Amount - spent, 0, form.Amount), form.Amount);
    }
    private static int Strength(CardModel card)
    {
        if (card is not SovereignBlade) return 0;
        try { return BladeDamage?.GetValue(card) is decimal value ? (int)Math.Clamp(value, 0m, 999m) : 0; }
        catch (TargetInvocationException) { return 0; }
    }

    // Capture only the battlefield. The hand, enemy intent and health bars live
    // in separate branches, and the run HUD is a sibling of the combat room.
    internal static Godot.Collections.Array CaptureUi(NCombatRoom room)
    {
        var items = new Godot.Collections.Array();
        void Include(CanvasItem? item)
        {
            if (GodotObject.IsInstanceValid(item) && item!.IsVisibleInTree())
                items.Add(item);
        }

        Include(room.Ui);
        // Banners and floating numbers are siblings of CombatUi. An early
        // kill can otherwise bake the turn announcement into the backdrop.
        Include(room.CombatVfxContainer);
        Include(room.ProceedButton);
        foreach (var child in room.GetChildren())
        {
            if (child is NCombatStartBanner or NPlayerTurnBanner or NEnemyTurnBanner)
                Include((Control)child);
        }
        Include(NRun.Instance?.GlobalUi);
        if (NGame.Instance?.HoverTipsContainer is { } tips)
        {
            foreach (var tip in tips.GetChildren().OfType<CanvasItem>())
                Include(tip);
        }
        foreach (var creature in room.CreatureNodes.Concat(room.RemovingCreatureNodes).Distinct())
        {
            if (!GodotObject.IsInstanceValid(creature)) continue;
            Include(creature.IntentContainer);
            Include(creature.GetNodeOrNull<NCreatureStateDisplay>("HealthBar"));
        }
        return items;
    }

    [HarmonyPostfix]
    [HarmonyPatch(typeof(NCreature), nameof(NCreature.Create))]
    internal static void BindDirector(NCreature? __result)
    {
        if (__result?.Visuals?.GetNodeOrNull("AstraDirector") is not { } director) return;
        var entity = __result.Entity;
        // One disposable presentation per local Regent. It does not alter card costs or the HUD.
        AstralWings.Attach(__result, entity, director);
        director.Set("_read_hovered_card", Callable.From<Control, Variant>(hovered => ReadHoveredCard(hovered, entity)));
        director.Set("_in_card_play", Callable.From(() => NPlayerHand.Instance?.InCardPlay == true));
        director.Set("_read_hp_ratio", Callable.From(() => (float)entity.CurrentHp / Math.Max(1, entity.MaxHp)));
        director.Set("_read_void_stars", Callable.From(() => VoidStars(entity)));
        director.Set("_rp_read_badges", Callable.From(() => AstraPerformanceEvents.Badges(entity)));
        director.Set("_read_cosmos", Callable.From(() => AstraCosmosBridge.ReadPowers(entity)));
        director.Set("_read_back_layer", Callable.From(() =>
        {
            var room = NCombatRoom.Instance;
            return room?.GetCreatureNode(entity) == __result ? room?.BackCombatVfxContainer : null;
        }));
    }

    private static Variant ReadHoveredCard(Control hovered, Creature entity)
    {
        for (Node? node = hovered; node != null; node = node.GetParent())
        {
            if (node is not NHandCardHolder holder) continue;
            var card = holder.CardModel;
            if (card == null || card.Owner?.Creature != entity) break;
            var rect = holder.GetGlobalRect();
            return new Godot.Collections.Dictionary
            {
                ["id"] = card.Id.Entry.ToLowerInvariant(),
                ["type"] = card.Type.ToString().ToLowerInvariant(),
                ["center_x"] = rect.Position.X + rect.Size.X * 0.5f,
                ["center_y"] = rect.Position.Y + rect.Size.Y * 0.5f,
                ["show_cutin"] = card.Rarity is CardRarity.Rare or CardRarity.Ancient or CardRarity.Token
            };
        }
        return default;
    }

    private static Vector2 ImpactGlobal(NCreature node)
    {
        if (node.Hitbox is { } box && GodotObject.IsInstanceValid(box) && box.Size.Y > 0)
            return box.GetGlobalTransform() * (box.Size * new Vector2(.5f, .55f));
        return (node.Visuals?.GlobalPosition ?? node.GetGlobalTransform().Origin) + new Vector2(0f, -120f);
    }

    private static Vector2 ToVisualsLocal(NCreature actor, Vector2 globalPt) =>
        actor.Visuals != null
            ? actor.Visuals.ToLocal(globalPt)
            : globalPt - actor.GetGlobalTransformWithCanvas().Origin;

    private static Vector2 ResolveTargetOffset(NCreature actor, Creature owner, Creature? target)
    {
        var room = NCombatRoom.Instance;
        if (room != null)
        {
            if (target != null && room.GetCreatureNodeIncludingDying(target) is { } targetNode)
                return ToVisualsLocal(actor, ImpactGlobal(targetNode));

            var aliveEnemies = owner.CombatState?.Enemies
                .Where(e => e.IsPrimaryEnemy && e.IsAlive)
                .Select(e => room.GetCreatureNode(e))
                .Where(n => n != null)
                .ToList();
            if (aliveEnemies is { Count: > 0 })
            {
                Vector2 sum = Vector2.Zero;
                foreach (var n in aliveEnemies)
                    sum += ImpactGlobal(n!);
                return ToVisualsLocal(actor, sum / aliveEnemies.Count);
            }
        }
        return new Vector2(540f, -155f);
    }

    // A draw or transform cannot start a cast. Resolve a hit against the
    // card instance responsible for the play, even when actions overlap.
    private static int CastKey(CardModel card) =>
        card is MinionStrike or MinionDiveBomb or MinionSacrifice or KinglyPunch or KinglyKick or KnockoutBlow
            or Comet or GammaBlast or DyingStar
            ? RuntimeHelpers.GetHashCode(card) : AstraPerformanceEvents.Key(card);

    [HarmonyPostfix]
    [HarmonyPatch(typeof(CombatHistory), nameof(CombatHistory.CardPlayStarted))]
    private static void OnCardPlayStarted(CardPlay cardPlay)
    {
        if (!RegentSkin.ForPlayer(cardPlay.Player)) return;
        var owner = cardPlay.Player.Creature;
        var id = cardPlay.Card.Id.Entry.ToLowerInvariant();
        int token = AstraPerformanceEvents.Handles(id) ? AstraPerformanceEvents.Start(cardPlay) : CastKey(cardPlay.Card);
        bool isAttack = cardPlay.Card.Type == CardType.Attack;
        var target = cardPlay.Target;
        var combat = owner.CombatState;
        // Use the game's recorded value only for the opening gesture. Hits
        // remain driven by damage events, including early ends and modifiers.
        int strength = cardPlay.Card is Stardust ? cardPlay.Resources.StarValue : Strength(cardPlay.Card);
        void PlayCast()
        {
            if (AstraKillShowPatch.IsTakeoverActive || combat == null || owner.CombatState != combat) return;
            var actor = NCombatRoom.Instance?.GetCreatureNode(owner);
            var director = actor?.Visuals?.GetNodeOrNull("AstraDirector");
            if (actor == null || director == null) return;
            Vector2 targetOffset = ResolveTargetOffset(actor, owner, target);
            director.Call("_on_card_played_ex", id, isAttack, targetOffset, strength, Instant, token);
        }
        if (!AstraKillShowPatch.ReserveCue(cardPlay,PlayCast))
            Callable.From(PlayCast).CallDeferred();
    }

    [HarmonyPostfix, HarmonyPatch(typeof(CombatHistory), nameof(CombatHistory.CardPlayFinished))]
    private static void OnCardFinished(ICombatState combatState, CardPlay cardPlay)
    {
        if (!RegentSkin.ForPlayer(cardPlay.Player)) return;
        int token = AstraPerformanceEvents.Handles(cardPlay.Card.Id.Entry.ToLowerInvariant()) ? AstraPerformanceEvents.End(cardPlay) : CastKey(cardPlay.Card);
        var owner = cardPlay.Player.Creature;
        var id = cardPlay.Card.Id.Entry.ToLowerInvariant();
        Callable.From(() =>
        {
            if (owner.CombatState != combatState || AstraKillShowPatch.IsTakeoverActive) return;
            var director=NCombatRoom.Instance?.GetCreatureNode(owner)?.Visuals?.GetNodeOrNull("AstraDirector");
            if (director==null) return;
            if (id=="particle_wall" && token>0 && !Instant && director.HasMethod("_rp_watch_return"))
                director.Call("_rp_watch_return",token,HandCheck(cardPlay.Card));
            director.Call("_on_astra_cast_finished", id, token);
        }).CallDeferred();
    }

    // Particle Wall changes piles outside the OnPlay audio scope. Give only
    // this cast's short-lived effect a read-only view of the actual instance.
    // No timers, no references to the room, no reward or input changes.
    private static Callable HandCheck(CardModel card)
    {
        var model=new WeakReference<CardModel>(card);
        return Callable.From(() => model.TryGetTarget(out var c) && c.Pile?.Type==PileType.Hand &&
            c.Owner?.PlayerCombatState?.Hand.Cards.Any(item=>ReferenceEquals(item,c))==true);
    }

    // Use the recorded, post-modifier block and the exact card that supplied it.
    // Other block gained in the same action must not create a second shield.
    [HarmonyPostfix, HarmonyPatch(typeof(CombatHistory), nameof(CombatHistory.BlockGained))]
    private static void OnMinionGuard(ICombatState __0, Creature __1, int __2, CardPlay? __4)
    {
        if (__2 <= 0 || __4?.Card is not MinionSacrifice card || __1.Player?.Character is not Regent ||
            card.Owner?.Creature != __1 || Instant || AstraKillShowPatch.IsTakeoverActive) return;
        Callable.From(() =>
        {
            if (__1.CombatState != __0 || AstraKillShowPatch.IsTakeoverActive) return;
            NCombatRoom.Instance?.GetCreatureNode(__1)?.Visuals?.GetNodeOrNull("AstraDirector")?
                .Call("_on_minion_guard", CastKey(card), __2);
        }).CallDeferred();
    }

    // Comet owns its own launch sequence. Let it run (including its waits),
    // hiding the stock image only when this cast already has a live substitute.
    [HarmonyPostfix, HarmonyPatch(typeof(NSmallMagicMissileVfx), nameof(NSmallMagicMissileVfx.Create),
        new[] {typeof(Vector2),typeof(Color)})]
    private static void OnCometMissile(Color __1, NSmallMagicMissileVfx? __result)
    {
        if (__result == null || AstraCastAudio.CurrentCard is not Comet card ||
            card.Owner?.Character is not Regent || card.Owner.Creature.CombatState == null ||
            !ModulePolicy.Effects || AstraSettings.Current.RegentFxCompat ||
            Instant || AstraKillShowPatch.IsTakeoverActive || !__1.IsEqualApprox(Color.FromHtml("50b598"))) return;
        var director = NCombatRoom.Instance?.GetCreatureNode(card.Owner.Creature)?.Visuals?.GetNodeOrNull("AstraDirector");
        if (director == null || !director.IsInsideTree() || !director.HasMethod("_comet_launch")) return;
        if (director.Call("_comet_launch", CastKey(card), __result.WaitTime).AsBool())
            __result.Hide();
    }

    // Hide only the stock dive belonging to this Regent's play. The original
    // sequence retains ownership of its timing and cleanup, including fast play.
    [HarmonyPostfix, HarmonyPatch(typeof(NMinionDiveBombVfx), nameof(NMinionDiveBombVfx.Create),
        new[] { typeof(Creature), typeof(Creature) })]
    private static void OnStockDive(Creature __0, NMinionDiveBombVfx? __result)
    {
        if (__result == null || AstraCastAudio.CurrentCard is not MinionDiveBomb card ||
            __0.Player?.Character is not Regent || __0 != card.Owner?.Creature ||
            !ModulePolicy.Effects || AstraSettings.Current.RegentFxCompat ||
            Instant || AstraKillShowPatch.IsTakeoverActive) return;
        var director = NCombatRoom.Instance?.GetCreatureNode(__0)?.Visuals?.GetNodeOrNull("AstraDirector");
        if (director == null || !director.IsInsideTree() || !director.HasMethod("_play_minion")) return;
        __result.Hide();
        if (System.Environment.GetEnvironmentVariable("ASTRA_PREVIEW_TRACE") == "1")
            GD.Print("ASTRA_R6 stock dive hidden");
    }

    [HarmonyPostfix]
    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterStarsGained))]
    private static void OnVenerate(ICombatState combatState, int amount, Player gainer)
    {
        // Do not attach a flight to unrelated gains, suppressed cards or a teammate's counter.
        if (amount <= 0 || AstraCastAudio.CurrentCard is not { } source ||
            source is not (Venerate or KnockoutBlow) ||
            source.Owner != gainer || gainer.Character is not Regent || Instant) return;
        var owner = gainer.Creature;
        bool local = LocalContext.IsMe(gainer);
        Callable.From(() =>
        {
            if (owner.CombatState != combatState || AstraKillShowPatch.IsTakeoverActive) return;
            var director = NCombatRoom.Instance?.GetCreatureNode(owner)?.Visuals?.GetNodeOrNull("AstraDirector");
            if (source is KnockoutBlow)
                director?.Call("_on_orion_gain", CastKey(source), amount, local);
            else director?.Call("_on_venerate_gain", amount, local);
        }).CallDeferred();
    }

    [HarmonyPostfix]
    [HarmonyPatch(typeof(AttackCommand), nameof(AttackCommand.HitVfx), MethodType.Getter)]
    private static void ReplaceStarterFlash(AttackCommand __instance, ref string? __result)
    {
        // Only the stock strike/star burst belonging to this card. Keep the normal
        // damage number, impact sound, block, debuff, and any other mod's custom FX.
        if (__result is not ("vfx/vfx_attack_slash" or "vfx/vfx_starry_impact" or "vfx/vfx_attack_blunt" or "vfx/vfx_giant_horizontal_slash" or "vfx/vfx_heavy_blunt")) return;
        var card = __instance.CardPlay?.Card ?? __instance.ModelSource as CardModel;
        if (!ReferenceEquals(card, AstraCastAudio.CurrentCard) || card == null ||
            !ModulePolicy.Effects || AstraSettings.Current.RegentFxCompat ||
            AstraKillShowPatch.IsTakeoverActive || Instant) return;
        var newId = card.Id.Entry.ToLowerInvariant();
        var signature = newId switch {
            "astral_pulse" or "celestial_might" or "shining_strike" or "radiate" or "crescent_spear" or "make_it_so" => "vfx/vfx_starry_impact",
            "heavenly_drill" => "vfx/vfx_giant_horizontal_slash",
            "solar_strike" or "supermassive" or "photon_cut" or "hegemony" => "vfx/vfx_attack_slash",
            "beat_into_shape" or "wrought_in_war" or "devastate" or "bombardment" or "collision_course" => "vfx/vfx_attack_blunt",
            "crash_landing" or "crush_under" => "vfx/vfx_heavy_blunt", _ => null
        };
        if (signature!=__result && (card is not (StrikeRegent or MinionStrike or KinglyPunch or KinglyKick) || __result != "vfx/vfx_attack_slash") &&
            (card is not KnockoutBlow || __result != "vfx/vfx_attack_blunt") &&
            (card is not GammaBlast || __result != "vfx/vfx_giant_horizontal_slash") &&
            (card is not (FallingStar or Stardust or DyingStar or SevenStars) || __result != "vfx/vfx_starry_impact")) return;
        if (__instance.Attacker is not { Player.Character: Regent } dealer || dealer != card.Owner?.Creature) return;
        var visuals = NCombatRoom.Instance?.GetCreatureNode(dealer)?.Visuals;
        if (visuals?.GetNodeOrNull("AstraDirector") is not { } director || !director.IsInsideTree() ||
            !director.HasMethod("_on_attack_hit")) return;
        if (card is SevenStars && (!director.HasMethod("_north_ready") || !director.Call("_north_ready").AsBool())) return;
        if (signature!=null && (!director.HasMethod("_rp_owns") || !director.Call("_rp_owns",newId).AsBool())) return;
        __result = null;
    }

    // Display-only scope, set only while this actor's Reflect response runs.
    // The original task's continuation inherits it; concurrent retaliations
    // never share a mutable global target. No new damage or card command.
    private sealed class Bounce(Creature actor, Creature target) {
        public Creature Actor { get; } = actor;
        public Creature Target { get; } = target;
        public int Reported;
    }
    private static readonly AsyncLocal<Bounce?> ActiveBounce = new();

    [HarmonyPrefix, HarmonyPatch(typeof(ReflectPower), nameof(ReflectPower.AfterDamageReceived))]
    private static void MarkBounce(ReflectPower __instance, Creature target, DamageResult result,
        Creature? dealer, out Bounce? __state)
    {
        __state = ActiveBounce.Value;
        ActiveBounce.Value = null;
        if (Instant || AstraKillShowPatch.IsTakeoverActive || result.BlockedDamage <= 0) return;
        if (target != __instance.Owner || target.Player?.Character is not Regent || dealer?.IsEnemy != true) return;
        ActiveBounce.Value = new Bounce(target, dealer);
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(ReflectPower), nameof(ReflectPower.AfterDamageReceived))]
    private static void CloseBounce(Bounce? __state) => ActiveBounce.Value = __state;

    private static void EchoWhenConfirmed(ICombatState battle, Creature? dealer, DamageResult result)
    {
        var bounce = ActiveBounce.Value;
        if (bounce == null || Instant || bounce.Actor.CombatState != battle ||
            result.Receiver != bounce.Target || result.TotalDamage <= 0 ||
            (dealer != null && dealer != bounce.Actor) ||
            Interlocked.Exchange(ref bounce.Reported, 1) != 0) return;
        var amount = result.TotalDamage;
        Callable.From(() => {
            if (Instant || AstraKillShowPatch.IsTakeoverActive || bounce.Actor.CombatState != battle) return;
            var room = NCombatRoom.Instance;
            var actor = room?.GetCreatureNode(bounce.Actor);
            var director = actor?.Visuals?.GetNodeOrNull("AstraDirector");
            if (room == null || actor == null || director == null || !director.HasMethod("_v5_reflect")) return;
            var receiver = room.GetCreatureNodeIncludingDying(bounce.Target);
            if (receiver == null || !GodotObject.IsInstanceValid(receiver)) return;
            var point = ToVisualsLocal(actor,ImpactGlobal(receiver));
            director.Call("_v5_reflect",point,amount);
        }).CallDeferred();
    }

    [HarmonyPostfix]
    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterDamageGiven))]
    private static void OnAfterDamageGiven(ICombatState combatState, Creature? dealer,
        DamageResult results, CardModel? cardSource)
    {
        if (AstraKillShowPatch.IsTakeoverActive)
        {
            AstraKillShowPatch.ReserveContact(cardSource,()=>OnAfterDamageGiven(combatState,dealer,results,cardSource));
            return;
        }
        EchoWhenConfirmed(combatState, dealer, results);
        if (dealer?.Player?.Character is not Regent) return;
        bool hole = cardSource == null && AstraKillShowPatch.IsHolePulse(dealer);
        if (!hole && cardSource?.Type != CardType.Attack) return;
        var receiver = results.Receiver;
        if (receiver == dealer || !receiver.IsEnemy) return;
        var (step, primary) = AstraKillShowPatch.RegisterVisualHit(receiver);
        if (step == 0) return;
        int strength = cardSource == null ? 0 : Strength(cardSource);
        if(cardSource is CrescentSpear or Supermassive)strength=Math.Clamp(results.TotalDamage,0,999);
        string id = hole ? "black_hole" : cardSource!.Id.Entry.ToLowerInvariant();
        int minionKey = cardSource == null ? 0 : CastKey(cardSource);
        int receiverKey = System.Runtime.CompilerServices.RuntimeHelpers.GetHashCode(receiver);
        Callable.From(() =>
        {
            if (AstraKillShowPatch.IsTakeoverActive || dealer.CombatState != combatState) return;
            var room = NCombatRoom.Instance;
            var actor = room?.GetCreatureNode(dealer);
            var director = actor?.Visuals?.GetNodeOrNull("AstraDirector");
            if (room == null || actor == null || director == null) return;
            var victim = room.GetCreatureNodeIncludingDying(receiver);
            Vector2 hitOffset = victim != null
                ? ToVisualsLocal(actor, ImpactGlobal(victim))
                : ResolveTargetOffset(actor, dealer, receiver);
            Vector2 foot = victim?.Visuals is { } visual && GodotObject.IsInstanceValid(visual)
                ? ToVisualsLocal(actor, visual.GlobalPosition) : hitOffset + new Vector2(0, 72);
            director.Call("_on_attack_hit", id, hitOffset, receiverKey, step, primary, strength, Instant, foot, minionKey);
        }).CallDeferred();
    }
}

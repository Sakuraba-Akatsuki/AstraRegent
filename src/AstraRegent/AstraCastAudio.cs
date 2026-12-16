using System.Threading;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;

namespace AstraRegent;

// Scope only the game's voice for this play. The themed cards keep their normal movement,
// enemy impacts, UI, block/forge and death sounds, even while other players act.
[HarmonyPatch]
internal static class AstraCastAudio
{
    private static readonly AsyncLocal<CardModel?> Playing = new();
    internal static CardModel? CurrentCard => Playing.Value;
    private static readonly bool Trace = Environment.GetEnvironmentVariable("ASTRA_PREVIEW_TRACE") == "1";

    [HarmonyPrefix, HarmonyPatch(typeof(CardModel), nameof(CardModel.OnPlayWrapper))]
    private static void Enter(CardModel __instance, out CardModel? __state)
    {
        __state = Playing.Value;
        Playing.Value = __instance;
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(CardModel), nameof(CardModel.OnPlayWrapper))]
    private static void Exit(CardModel? __state) => Playing.Value = __state;

    [HarmonyPrefix, HarmonyPatch(typeof(SfxCmd), nameof(SfxCmd.Play), new[] { typeof(string), typeof(float) })]
    private static bool KeepOriginal(string __0)
    {
        if (__0 is not ("event:/sfx/characters/regent/regent_attack" or "event:/sfx/characters/regent/regent_cast"
            or "event:/sfx/characters/regent/regent_sovereign_blade")) return true;
        var card = Playing.Value;
        if (card == null || !AstraSettings.Current.EnableSfx || AstraKillShowPatch.IsTakeoverActive) return true;
        var cue = card switch
        {
            StrikeRegent => "strike", DefendRegent => "guard", FallingStar => "fall", Venerate => "venerate",
            MinionStrike => "pounce", MinionDiveBomb => "dive",
            Orbit => "orbit", BlackHole => "hole", Stardust => "dust",
            KinglyPunch => "leo", KinglyKick => "pegasus", KnockoutBlow => "orion",
            Comet => "comet", GammaBlast => "gamma", DyingStar => "nova",
            SevenStars => "seven", MeteorShower => "rain", LunarBlast => "lunar",
            SovereignBlade => "blade", HeirloomHammer => "hammer", VoidForm => "void", _ => AstraPerformanceEvents.Handles(card.Id.Entry.ToLowerInvariant()) ? "rp_"+card.Id.Entry.ToLowerInvariant() : null
        };
        if (cue == null || card.Owner?.Character is not Regent hero ||
            SaveManager.Instance.PrefsSave.FastMode == FastModeType.Instant) return true;
        string expected = card switch
        {
            VoidForm or Venerate or DefendRegent or MinionDiveBomb or Comet => hero.CastSfx,
            Orbit or BlackHole => hero.PowerUpSfx,
            SovereignBlade => "event:/sfx/characters/regent/regent_sovereign_blade",
            _ => hero.AttackSfx
        };
        if (card.Owner.Creature.CombatState == null) return true;
        if(cue.StartsWith("rp_",StringComparison.Ordinal)){
            if(__0!=hero.AttackSfx && __0!=hero.CastSfx && __0!=hero.PowerUpSfx)return true;
        }else if(__0!=expected)return true;
        var visuals = NCombatRoom.Instance?.GetCreatureNode(card.Owner.Creature)?.Visuals;
        if (visuals?.GetNodeOrNull("AstraDirector") is not { } director || !director.IsInsideTree()
            || !Godot.FileAccess.FileExists($"res://astra_regent/sfx/battle_{cue}_cast.wav")) return true;
        if (Trace) Godot.GD.Print($"ASTRA020 replace {cue} {__0}");
        return false;
    }
}

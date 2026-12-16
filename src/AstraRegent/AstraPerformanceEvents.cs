using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Combat.History;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Random;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;
using System.Runtime.CompilerServices;
namespace AstraRegent;

[HarmonyPatch]
internal static class AstraPerformanceEvents
{
    private static readonly HashSet<string> Cards = new(StringComparer.Ordinal) { "astral_pulse", "celestial_might", "heavenly_drill", "solar_strike", "shining_strike", "radiate", "cloak_of_stars", "particle_wall", "neutron_aegis", "big_bang", "supermassive", "quasar", "beat_into_shape", "wrought_in_war", "bulwark", "refine_blade", "seeking_edge", "parry", "summon_forth", "conqueror", "sword_sage", "furnace", "the_smith", "hammer_time", "begone", "charge", "guards", "alignment", "convergence", "hidden_cache", "glow", "glimmer", "glitterstream", "photon_cut", "crescent_spear", "devastate", "bombardment", "collision_course", "crash_landing", "guiding_star", "hegemony", "make_it_so", "crush_under", "know_thy_place", "monarchs_gaze", "genesis", "pillar_of_creation", "arsenal", "the_sealed_throne", "tyranny", "monologue", "gather_light", "child_of_the_stars", "patter", "reflect", "i_am_invincible", "cosmic_indifference", "bundle_of_joy", "spectrum_shift", "manifest_authority", "prophesize", "foregone_conclusion", "decisions_decisions", "pale_blue_dot", "terraforming", "resonance", "royal_gamble", "spoils_of_battle", "royalties", "constellation", "largesse", "tutor", "plot" };
    private static readonly HashSet<string> Persistent = new(StringComparer.Ordinal) {
        "neutron_aegis","parry","sword_sage","furnace","hammer_time","monarchs_gaze","genesis","pillar_of_creation",
        "arsenal","the_sealed_throne","tyranny","monologue","child_of_the_stars","reflect","spectrum_shift",
        "pale_blue_dot","royalties","plot"
    };
    private static bool Instant => SaveManager.Instance.PrefsSave.FastMode == FastModeType.Instant;
    private static readonly ConditionalWeakTable<CardModel,List<(CardPlay Play,int Token)>> Active = new();
    private static int serial;
    internal static bool Handles(string id) => Cards.Contains(id);
    private static string Id(CardModel card) => card.Id.Entry.ToLowerInvariant();

    internal static int Start(CardPlay play) {
        var ids=Active.GetOrCreateValue(play.Card);
        int token=Interlocked.Increment(ref serial);
        lock(ids) ids.Add((play,token));
        return token;
    }
    internal static int Key(CardModel card) {
        if(!Active.TryGetValue(card,out var ids))return 0;
        lock(ids) return ids.Count>0?ids[^1].Token:0;
    }
    internal static int End(CardPlay play) {
        if(!Active.TryGetValue(play.Card,out var ids))return 0;
        lock(ids){
            int i=ids.FindLastIndex(x=>ReferenceEquals(x.Play,play));
            if(i<0)return 0;
            int key=ids[i].Token;
            ids.RemoveAt(i);
            return key;
        }
    }

    private static Creature? Recipient(CardModel? card){
        if(card==null || !Active.TryGetValue(card,out var list))return null;
        lock(list)return list.Count==0?null:list[^1].Play.Target;
    }
    private sealed record Origin(string Card, WeakReference<Creature> Owner);
    private static readonly ConditionalWeakTable<PowerModel, Origin> Credit = new();
    private static string? PowerId(PowerModel power) {
        if(Credit.TryGetValue(power,out var source) && Persistent.Contains(source.Card))return source.Card;
        var id=power.Id.Entry.ToLowerInvariant();
        if(id.EndsWith("_power",StringComparison.Ordinal))id=id[..^6];
        if(id=="plating")return null; // Only count plating credited to Neutron Aegis.
        return Persistent.Contains(id)?id:null;
    }
    // Only mark powers actually observed on the current Regent.
    internal static string[] Badges(Creature actor) {
        if(Instant || actor.CombatState==null || !actor.IsAlive)return [];
        return actor.Powers.Select(PowerId).OfType<string>().Distinct().Order().ToArray();
    }
    private static void Report(Creature owner,string id,int key,string kind,int amount) {
        if(amount<=0 || Instant || owner.Player?.Character is not Regent || owner.CombatState is not {} state ||
           AstraKillShowPatch.IsTakeoverActive || !Cards.Contains(id))return;
        Callable.From(()=>{
            if(owner.CombatState!=state || Instant || AstraKillShowPatch.IsTakeoverActive)return;
            var d=NCombatRoom.Instance?.GetCreatureNode(owner)?.Visuals?.GetNodeOrNull("AstraDirector");
            if(d!=null && d.HasMethod("_rp_confirm"))d.Call("_rp_confirm",id,key,kind,amount);
        }).CallDeferred();
    }
    private static void Confirm(CardModel? source,string kind,int amount) {
        if(source?.Owner?.Character is not Regent || Key(source) is not >0)return;
        Report(source.Owner.Creature,Id(source),Key(source),kind,amount);
    }
    [HarmonyPostfix,HarmonyPatch(typeof(CombatHistory),nameof(CombatHistory.BlockGained))]
    private static void Block(Creature receiver,int amount,CardPlay? cardPlay) {
        if(cardPlay!=null && (cardPlay.Player.Creature==receiver || (Id(cardPlay.Card)=="constellation" && cardPlay.Target==receiver)))
            Confirm(cardPlay.Card,"block",amount);
        else if(AstraCastAudio.CurrentCard is {} giving && Id(giving)=="constellation" && Recipient(giving)==receiver)
            Confirm(giving,"block",amount);
    }
    [HarmonyPostfix,HarmonyPatch(typeof(Hook),nameof(Hook.AfterForge))]
    private static void Forge(decimal amount, Player forger, AbstractModel? source){
        if(source is CardModel card && card.Owner==forger)Confirm(card,"forge",(int)amount);
        if(source is PowerModel p && PowerId(p) is { } id && id is ("hammer_time" or "furnace") && p.Owner is {} owner)
            Report(owner,id,0,"trigger",(int)amount);
    }
    [HarmonyPostfix,HarmonyPatch(typeof(CombatHistory),nameof(CombatHistory.CardGenerated))]
    private static void Made(Player creator,CardModel card) {
        var src=AstraCastAudio.CurrentCard;
        if(src==null)return;
        if(Id(src)=="largesse"){
            if(Recipient(src)?.Player==card.Owner)Confirm(src,"generate",1);
        }else if(src.Owner==creator && card.Owner==creator)Confirm(src,"generate",1);
    }
    [HarmonyPostfix,HarmonyPatch(typeof(CombatHistory),nameof(CombatHistory.CardDrawn))]
    private static void Draw(CardModel card,bool fromHandDraw) {
        var src=AstraCastAudio.CurrentCard;
        if(!fromHandDraw && src!=null && (src.Owner==card.Owner || (Id(src)=="constellation" && Recipient(src)?.Player==card.Owner)))Confirm(src,"draw",1);
    }
    [HarmonyPostfix,HarmonyPatch(typeof(Hook),nameof(Hook.AfterStarsGained))]
    private static void Stars(int amount,Player gainer) {
        var src=AstraCastAudio.CurrentCard;
        if(src?.Owner==gainer)Confirm(src,"stars",amount);
    }
    [HarmonyPrefix,HarmonyPatch(typeof(PlayerCombatState),nameof(PlayerCombatState.GainEnergy))]
    private static void BeforeEnergy(PlayerCombatState __instance,out int __state)=>__state=__instance.Energy;
    [HarmonyPostfix,HarmonyPatch(typeof(PlayerCombatState),nameof(PlayerCombatState.GainEnergy))]
    private static void Energy(PlayerCombatState __instance,int __state){
        var src=AstraCastAudio.CurrentCard;
        if(src!=null && (src.Owner?.PlayerCombatState==__instance ||
            (Id(src)=="constellation" && Recipient(src)?.Player?.PlayerCombatState==__instance)))
            Confirm(src,"energy",__instance.Energy-__state);
    }
    [HarmonyPostfix,HarmonyPatch(typeof(Hook),nameof(Hook.AfterPowerAmountChanged))]
    private static void Power(CardModel? cardSource,PowerModel power,decimal amount, Creature? applier) {
        if(amount>0 && cardSource?.Owner?.Character is Regent && cardSource.Owner.Creature is {} ownerForCredit){
            string id=Id(cardSource);
            if(id is "refine_blade" or "guiding_star" or "convergence" or "hidden_cache" or "glow" or "glitterstream" or "hegemony" or "plot" or "neutron_aegis")
                Credit.AddOrUpdate(power,new Origin(id,new WeakReference<Creature>(ownerForCredit)));
        }
        if(power.Id.Entry=="MONARCHS_GAZE_STRENGTH_DOWN_POWER" && amount>0 && applier?.Player?.Character is Regent)
            Report(applier,"monarchs_gaze",0,"trigger",(int)amount);
        if(cardSource!=null && amount>0)Confirm(cardSource,"power",(int)amount);
        if(PowerId(power)=="neutron_aegis" && amount<0 && power.Owner is {} owner)
            Report(owner,"neutron_aegis",0,"trigger",(int)-amount);
    }
    [HarmonyPostfix,HarmonyPatch(typeof(PowerModel),"Flash",new Type[0])]
    private static void Pulse(PowerModel __instance){
        if(Credit.TryGetValue(__instance,out var link) && link.Owner.TryGetTarget(out var giver) && giver.CombatState==__instance.Owner?.CombatState){
            Report(giver,link.Card,0,Persistent.Contains(link.Card)?"trigger":"deferred",Math.Max(1,__instance.Amount));
            return;
        }
        if(PowerId(__instance) is {} id && __instance.Owner is {} owner)
            Report(owner,id,0,"trigger",Math.Max(1,__instance.Amount));
    }
    [HarmonyPostfix,HarmonyPatch(typeof(Hook),nameof(Hook.AfterCardChangedPiles))]
    private static void Moved(CardModel card,PileType oldPile) {
        var src=AstraCastAudio.CurrentCard;
        var to=card.Pile?.Type;
        if(to==null || src?.Owner?.Character is not Regent)return;
        var id=Id(src);
        if(id=="tutor" && oldPile==PileType.Draw && to==PileType.Hand && Recipient(src)?.Player==card.Owner)
            Confirm(src,"draw",1);
        if(src.Owner!=card.Owner)return;
        if((id is "glimmer" or "photon_cut" && oldPile==PileType.Hand && to==PileType.Draw) ||
           (id=="cosmic_indifference" && oldPile==PileType.Discard && to==PileType.Hand) ||
           (id=="summon_forth" && card.Id.Entry=="SOVEREIGN_BLADE" && to==PileType.Hand) ||
           (card==src && id=="shining_strike" && to==PileType.Draw))
            Confirm(src,"move",1);
    }
    [HarmonyPostfix,HarmonyPatch(typeof(CardCmd),nameof(CardCmd.Transform),new[]{typeof(IEnumerable<CardTransformation>),typeof(Rng),typeof(MegaCrit.Sts2.Core.Nodes.CommonUi.CardPreviewStyle)})]
    private static void Changed(Task<IEnumerable<CardPileAddResult>> __result) {
        var src=AstraCastAudio.CurrentCard;
        if(src==null || Id(src) is not ("begone" or "charge" or "guards") || src.Owner?.Character is not Regent)return;
        int key=Key(src);
        if(key>0)_=Observe(__result,src.Owner.Creature,Id(src),key);
    }
    private static async Task Observe(Task<IEnumerable<CardPileAddResult>> operation,Creature owner,string id,int key){
        try{
            var result=await operation;
            int count=result.Count(entry=>entry.success);
            if(count>0)Report(owner,id,key,"transform",count);
        }catch(Exception){ /* Original game task owns the outcome. */ }
    }
}


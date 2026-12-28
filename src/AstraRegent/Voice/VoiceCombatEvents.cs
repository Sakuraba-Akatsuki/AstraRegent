using Godot;
using HarmonyLib;
using System.Reflection;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Combat.History;
using MegaCrit.Sts2.Core.Commands.Builders;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Entities.Powers;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Nodes.Rooms;
namespace AstraRegent;

internal static partial class VoiceSystem {
    sealed class ActionLine {
        public required string Id;
        public required CardModel Card;
        public bool Void,FirstVoid,Fifth,FirstForge,BigBlade,BigHit,FirstStar,Minion,Strong;
        public int Amount,Spent,Hits,Energy;
        public HashSet<Creature>? Killed;
    }
    sealed class Hurt {
        public int Loss,Hits,Pending;
        public bool Break,Full;
    }
    sealed record Opportunity(VoiceLine Line,VoiceKind Kind,int Rank,long At,long Expires,Func<bool>? Check);
    static readonly Dictionary<CardModel,ActionLine> cards=new();
    static readonly HashSet<string> handSeen=new(StringComparer.Ordinal);
    static readonly HashSet<string> moments=new(StringComparer.Ordinal);
    static readonly PropertyInfo? bladePower=AccessTools.Property(typeof(SovereignBlade),"CurrentDamage");
    static readonly List<ActionLine> actions=new();
    static readonly Hurt pain=new();
    static Opportunity? offer;
    static int spentPlays,hp,maxHp,turns,enemyDepth;
    static bool gotStar,gotForge,bladeReady,transformed,criticalUsed,lostHealth;
    static long damageAt,turnAt,cardClock,voidAt;
    static VoiceLine? Normal(string id)=>Pick("normal."+id);
    static VoiceLine? VoidBank(string id)=>Pick("void.X"+id);
    static ActionLine? Current=>actions.Count>0?actions[^1]:null;
    static bool Eligible=>battle!=null&&hero!=null&&!over&&!won&&Cfg.EnableCombatModel&&Available&&!Muted&&SoloRun&&hero.Creature.IsAlive;
    static partial void BindCombat(Action<Type,string,string,bool> add){
        void History(string method,string tap)=>add(typeof(CombatHistory),method,tap,false);
        void Hooked(string method,string tap,bool before=false)=>add(typeof(Hook),method,tap,before);
        History(nameof(CombatHistory.CardPlayStarted),nameof(Played));
        History(nameof(CombatHistory.CardPlayFinished),nameof(Resolved));
        History(nameof(CombatHistory.DamageReceived),nameof(Damage));
        History(nameof(CombatHistory.BlockGained),nameof(Block));
        History(nameof(CombatHistory.CardGenerated),nameof(Generated));
        History(nameof(CombatHistory.CardDrawn),nameof(Drew));
        History(nameof(CombatHistory.MonsterPerformedMove),nameof(MoveReported));
        Hooked(nameof(Hook.BeforeAttack),nameof(BeforeHit),true);
        Hooked(nameof(Hook.AfterAttack),nameof(AfterHit));
        Hooked(nameof(Hook.AfterStarsSpent),nameof(Spend));
        Hooked(nameof(Hook.AfterStarsGained),nameof(Gained));
        Hooked(nameof(Hook.AfterForge),nameof(Forged));
        Hooked(nameof(Hook.AfterCardChangedPiles),nameof(Piled));
        Hooked(nameof(Hook.AfterPowerAmountChanged),nameof(PowerChanged));
        Hooked(nameof(Hook.AfterCurrentHpChanged),nameof(HealthChanged));
        Hooked(nameof(Hook.AfterDeath),nameof(Death));
        Hooked(nameof(Hook.AfterPreventingDeath),nameof(Saved));
        Hooked(nameof(Hook.AfterCreatureAddedToCombat),nameof(Arrived));
        Hooked(nameof(Hook.AfterCombatVictory),nameof(Concluded));
        add(typeof(MonsterModel),nameof(MonsterModel.PerformMove),nameof(Moving),true);
        add(typeof(CombatState),nameof(CombatState.CreatureEscaped),nameof(Escaped),false);
        add(typeof(NCombatRoom),"_ExitTree",nameof(Leaving),true);
    }
    static void ZeroPain(){pain.Hits=pain.Loss=pain.Pending=0;pain.Full=pain.Break=false;damageAt=0;}
    static partial void CancelEvents(){
        actions.Clear();cards.Clear();ZeroPain();offer=null;
        enemyDepth=0;turnAt=voidAt=cardClock=0;
        ClearEnemyEvents();
    }
    static partial void ClearEvents(){
        CancelEvents();handSeen.Clear();moments.Clear();
        spentPlays=hp=turns=0;
        gotStar=gotForge=bladeReady=transformed=criticalUsed=lostHealth=false;
        pendingCritical=false;criticalDeadline=0;
        ClearEnemies();
    }
    static partial void SetEncounter(){
        hp=hero!.Creature.CurrentHp;maxHp=hero.Creature.MaxHp;
        transformed=VoidActive;
        turns=Math.Max(1,battle!.RoundNumber);
        BeginEnemies();
    }
    static partial void NewTurn(){
        if(battle!.CurrentSide!=CombatSide.Player)return;
        turns=Math.Max(turns,battle.RoundNumber);
        spentPlays=0;
        if(turns>=2)turnAt=Now+360;
    }
    // Brief coalescing window for results from the same command. Never enqueue missed ordinary lines.
    static void Offer(VoiceLine? line,int rank=10,int lag=85,VoiceKind kind=VoiceKind.Daily,Func<bool>? check=null){
        if(!Eligible||line==null||Busy||!Cfg.EnableCombatModel)return;
        var now=Now;
        if(offer!=null&&now<=offer.Expires&&offer.Rank>=rank)return;
        offer=new Opportunity(line,kind,rank,now+lag,now+lag+800,check);
        Trace($"CANDIDATE {line.Id} {rank}");
    }
    static void Important(VoiceLine? l,int ttl,Func<bool> valid){
        offer=null;
        if(!Eligible||l==null)return;
        var state=battle;
        Speak(l,VoiceKind.Key,true,()=>state==battle&&Eligible&&valid(),ttl);
    }
    static void ApplyVoid(){
        if(!Eligible||transformed||!VoidActive)return;
        transformed=true;offer=null;
        if(Current is {} p)p.FirstVoid=true;
        int pick=rolls.Next(2);
        if(pick==0)Important(VoidBank("01"),1350,()=>VoidActive);
        else voidAt=Now+530;
        Trace($"TRANSFORM step={pick}");
    }
    static void Played(ICombatState combatState,CardPlay cardPlay)=>Safe("card-start",()=>{
        if(!Ours(combatState)||!Eligible||cardPlay.Player!=hero)return;
        var c=cardPlay.Card;
        string id=c.Id.Entry;
        if(cardPlay.IsFirstInSeries||!cards.TryGetValue(c,out var p)){
            p=new ActionLine{Card=c,Id=id,Void=VoidActive,Energy=cardPlay.Resources.EnergySpent,Spent=Math.Max(0,cardPlay.Resources.StarsSpent)};
            if(!cardPlay.IsAutoPlay&&!c.IsClone&&!c.IsDupe&&cardPlay.IsFirstInSeries)p.Fifth=++spentPlays==5;
            if(c is SovereignBlade&&ReadBlade(c)>=30)p.BigBlade=true;
            cards[c]=p;
        }
        actions.Add(p);
        BattleActivity(Now);turnAt=0;cardClock=Now;
        if(id=="VOID_FORM"&&!transformed&&!p.Void&&cardPlay.IsFirstInSeries){
            p.FirstVoid=true;
            if(rolls.Next(3)==0){
                transformed=true;
                Important(VoiceBank.Id("C0910"),850,()=>Current==p&&!VoidActive);
            }
        }
        Trace($"PLAYCARD {id} #{spentPlays} auto={cardPlay.IsAutoPlay} first={cardPlay.IsFirstInSeries} last={cardPlay.IsLastInSeries} void={p.Void}");
    });
    static void Resolved(ICombatState combatState,CardPlay cardPlay)=>Safe("card-finish",()=>{
        if(combatState!=battle||cardPlay.Player!=hero)return;
        var c=cardPlay.Card;
        if(!cards.TryGetValue(c,out var p))return;
        int pos=actions.LastIndexOf(p);if(pos>=0)actions.RemoveAt(pos);
        if(!cardPlay.IsLastInSeries)return;
        cards.Remove(c);
        if(!Eligible)return;
        if(p.FirstVoid){ApplyVoid();return;}
        if(!p.Void&&VoidActive){ApplyVoid();return;}
        if(p.Void!=VoidActive||skippedShow||CombatManager.Instance.IsOverOrEnding)return;
        var l=PickAction(p);
        Trace($"RESOLVE {p.Id} high={p.BigHit} stars={p.Amount} spent={p.Spent} kills={p.Killed?.Count??0} -> {l?.Id??"-"}");
        Offer(l,55,95,l?.Id=="AA01"?VoiceKind.Short:VoiceKind.Daily,()=>VoidActive==p.Void);
    });
    static VoiceLine? PickAction(ActionLine p){
        if(p.Void){
            if(p.Id=="VOID_FORM")return OneOf(new[]{VoiceBank.Id("V0910"),VoidBank("03")});
            if(p.Id=="SOVEREIGN_BLADE")return VoiceBank.Id("X112");
            if(p.Minion)return VoiceBank.Id("X114");
            if(p.FirstForge||p.BigBlade)return VoiceBank.Id("X113");
            if(p.Amount>0)return VoiceBank.Id("X111");
            var line=VoiceBank.Card("card.void",p.Id);
            if(line!=null)return line;
            // No normal-form bark for borrowed or currently uncovered cards.
            if(p.Card.Type is CardType.Curse or CardType.Status)return null;
            return p.Card.Type==CardType.Attack?VoidBank("04"):VoidBank("05");
        }
        if(p.Killed?.Count>=2)return Normal("M10");
        if(p.BigBlade)return Normal(p.Id=="SOVEREIGN_BLADE"?"M06":"M05");
        if(p.FirstForge)return Normal("M04");
        if(p.BigHit)return Normal("M09");
        if(p.Fifth)return Normal("M11");
        if(p.Minion)return Normal("M07");
        if(p.Id is "MINION_STRIKE" or "MINION_DIVE_BOMB"&&p.Hits>0)return Normal("M08");
        if(p.Amount>=3)return Normal("M02");
        if(p.FirstStar)return Normal("M01");
        if(p.Spent>=3)return Normal("M03");
        if(p.Strong)return Normal("FZ");
        var card=VoiceBank.Card("card",p.Id);
        if(card!=null)return card;
        if(p.Card.Type==CardType.Attack){
            if(p.Hits>1)return Normal("C");
            if(p.Hits>0&&p.Energy>=2)return Normal("B");
            return p.Hits>0?Normal("A"):null;
        }
        return p.Card.Type is CardType.Skill or CardType.Power?Normal("D"):null;
    }
    static decimal ReadBlade(CardModel? c)=>c is SovereignBlade&&bladePower?.GetValue(c) is decimal d?d:0m;
    static void Forged(ICombatState combatState,decimal amount,Player forger)=>Safe("forge",()=>{
        if(!Ours(combatState)||forger!=hero||!Eligible||amount<=0)return;
        var blade=hero!.PlayerCombatState?.AllCards.FirstOrDefault(c=>c is SovereignBlade);
        var size=ReadBlade(blade);
        if(blade==null||size<=0)return;
        bool first=!gotForge,large=!bladeReady&&size>=30;
        gotForge=true;bladeReady|=large;
        if(Current is {} p){p.FirstForge|=first;p.BigBlade|=large;}
        else if(first||large)Offer(VoidActive?VoiceBank.Id("X113"):Normal(large?"M05":"M04"),45);
        Trace($"FORGE {amount} blade={size} first={first}");
    });
    static void Gained(ICombatState combatState,int amount,Player gainer)=>Safe("stars",()=>{
        if(!Ours(combatState)||gainer!=hero||!Eligible||amount<=0)return;
        var first=!gotStar;gotStar=true;
        if(Current is {} p){p.Amount=Math.Max(p.Amount,amount);p.FirstStar|=first;}
        else if(VoidActive||first||amount>=3)Offer(VoidActive?VoiceBank.Id("X111"):Normal(amount>=3?"M02":"M01"),40);
    });
    static void Spend(ICombatState combatState,int amount,Player spender)=>Safe("spend",()=>{
        if(!Ours(combatState)||spender!=hero||!Eligible||amount<3)return;
        if(Current is {} p)p.Spent=Math.Max(p.Spent,amount);
        // Payment often precedes CardPlayStarted. The paid amount is carried on CardPlay.Resources.
        // A charge during resolution is attached to the current action, never a second throw.
    });
    static void Minion(CardModel card){
        if(card.Owner!=hero||!Eligible||card.Id.Entry is not ("MINION_STRIKE" or "MINION_DIVE_BOMB" or "MINION_SACRIFICE"))return;
        if(Current is {} p)p.Minion=true;
        else Offer(VoidActive?VoiceBank.Id("X114"):Normal("M07"),45);
    }
    static void Generated(ICombatState combatState,Player creator,CardModel card)=>Safe("generated",()=>{
        if(Ours(combatState)&&creator==hero)Minion(card);
    });
    static void EnterHand(CardModel c){
        if(!Eligible||c.Owner!=hero||c.Pile?.Type!=PileType.Hand)return;
        var id=c.Id.Entry;var l=VoiceBank.Card("hand",id);
        if(l==null||!handSeen.Add(id)||VoidActive)return;
        Offer(l,30,230,VoiceKind.Daily,()=>!VoidActive&&c.Pile?.Type==PileType.Hand);
    }
    static void Piled(ICombatState combatState,CardModel card,PileType oldPile)=>Safe("pile",()=>{
        if(!Ours(combatState)||card.Owner!=hero)return;
        if(oldPile!=PileType.Hand)EnterHand(card);
        if(Current?.Id is "BEGONE" or "GUARDS" or "CHARGE")Minion(card);
    });
    static void Drew(ICombatState combatState,CardModel card)=>Safe("draw",()=>{if(Ours(combatState))EnterHand(card);});
    static void Block(ICombatState combatState,Creature receiver,int amount,CardPlay? cardPlay)=>Safe("block",()=>{
        if(Ours(combatState)&&Eligible&&receiver==hero!.Creature&&amount>0&&cardPlay==null&&Current==null)
            Offer(VoidActive?VoidBank("05"):Normal("E"),14);
    });
    static void PowerChanged(ICombatState combatState,PowerModel power,decimal amount,Creature? applier)=>Safe("power",()=>{
        if(!Ours(combatState)||amount==0||!Eligible||power.Owner!=hero!.Creature)return;
        if(power is VoidFormPower){ApplyVoid();return;}
        if(power is StrengthPower&&amount>=3&&!VoidActive){
            if(Current is {} p)p.Strong=true;else Offer(Normal("FZ"),43);
        }
        if(applier?.IsEnemy==true&&amount>0&&power.TypeForCurrentAmount==PowerType.Debuff&&power.Amount>0){
            EnemyDebuff();
            if(VoidActive)return;
            string? extra=power switch{WeakPower=>"AN04",VulnerablePower=>"AN05",FrailPower=>"AN06",_=>null};
            Offer(Pick("normal.N",l=>l.Id is "AN01" or "AN02" or "AN03"||l.Id==extra),25,160);
        }
    });
}

using Godot;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Commands.Builders;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Runs;
namespace AstraRegent;

internal static partial class VoiceSystem {
    static long deathAt,criticalDeadline;
    static bool pendingCritical;
    static void BeforeHit(ICombatState combatState,AttackCommand command)=>Safe("attack-start",()=>{
        if(!Ours(combatState)||command.Attacker?.IsEnemy!=true)return;
        if(enemyDepth==0&&pain.Pending>0)ResolvePain();
        enemyDepth++;BattleActivity(Now);
        Trace($"ATTACK begin {command.Attacker.ModelId.Entry} depth={enemyDepth}");
    });
    static void AfterHit(ICombatState combatState,AttackCommand command)=>Safe("attack-end",()=>{
        if(!Ours(combatState)||command.Attacker?.IsEnemy!=true)return;
        enemyDepth=Math.Max(0,enemyDepth-1);
        if(enemyDepth==0){
            if(pain.Pending>0)damageAt=Now+55;
            if(pendingCritical)criticalDeadline=Now+45;
        }
        Trace($"ATTACK end pending={pain.Pending}");
    });
    static void Damage(ICombatState combatState,Creature receiver,Creature? dealer,DamageResult result,CardModel? cardSource)=>Safe("damage",()=>{
        if(!Ours(combatState)||Muted||hero==null)return;
        if(receiver==hero.Creature){
            if(dealer?.IsEnemy!=true)return;
            int loss=Math.Max(0,result.UnblockedDamage-result.OverkillDamage);
            if(loss==0&&!result.WasFullyBlocked&&!result.WasBlockBroken)return;
            pain.Pending++;
            if(loss>0){pain.Loss+=loss;pain.Hits++;EnemyLanded();}
            if(result.WasBlockBroken&&loss>0)pain.Break=true;
            if(result.WasFullyBlocked)pain.Full=true;
            damageAt=Now+(enemyDepth>0?10000:195);
            Trace($"DAMAGE hp={receiver.CurrentHp} loss={loss} guard={result.BlockedDamage} break={pain.Break} count={pain.Pending}");
            return;
        }
        if(!receiver.IsEnemy||dealer!=hero.Creature&&cardSource?.Owner!=hero)return;
        int dealt=Math.Max(0,result.UnblockedDamage-result.OverkillDamage);
        if(dealt>0)struck.Add(receiver);
        var p=cardSource!=null&&cards.TryGetValue(cardSource,out var action)?action:Current;
        if(p!=null){
            p.Hits++;
            p.BigHit|=dealt>=30;
            if(result.WasTargetKilled&&receiver.IsDead&&RealKill(receiver))(p.Killed??=new()).Add(receiver);
        }else if(dealt>=30&&!VoidActive&&!result.WasTargetKilled)Offer(Normal("M09"),45);
        Trace($"OUT dmg={dealt} source={p?.Id??"-"}");
    });
    static void HealthChanged(ICombatState combatState,Creature creature,decimal delta)=>Safe("hp",()=>{
        if(!Ours(combatState)||hero!.Creature!=creature||delta==0||won)return;
        int current=creature.CurrentHp;
        int prev=hp;hp=current;
        int oldMax=maxHp;maxHp=creature.MaxHp;
        if(delta<0)lostHealth=true;
        Trace($"HP {prev}->{current}/{creature.MaxHp} delta={delta}");
        if(current<=0){offer=null;deathAt=Now+320;pendingCritical=false;return;}
        if(!Eligible)return;
        if(delta<0){
            if(!criticalUsed&&VoiceRules.Crossed(prev,current,creature.MaxHp,25)){
                pendingCritical=true;
                offer=null;
                criticalDeadline=Now+(enemyDepth>0?10000:58);
            }else if(!VoidActive&&current*4>creature.MaxHp&&VoiceRules.Crossed(prev,current,creature.MaxHp,50)){
                Offer(Normal("M"),64,215);
            }
        }else if(prev>0&&prev<oldMax&&current>prev&&maxHp==oldMax){
            deathAt=0;
            Offer(VoidActive?VoidBank("09"):Normal("P"),34,150);
        }
    });
    static void ConfirmCritical(){
        if(!pendingCritical||!Eligible)return;
        pendingCritical=false;
        if(criticalUsed||hero!.Creature.CurrentHp*4>hero.Creature.MaxHp)return;
        criticalUsed=true;ZeroPain();
        bool v=VoidActive;
        Important(v?VoidBank("08"):Normal("Z"),2850,()=>hero!=null&&hero.Creature.IsAlive&&
            VoidActive==v&&hero.Creature.CurrentHp*4<=hero.Creature.MaxHp);
        Trace("CRITICAL");
    }
    static void ResolvePain(){
        if(!Eligible||Muted){ZeroPain();return;}
        var unit=hero!.Creature;
        bool heavy=VoiceRules.Heavy(pain.Loss,unit.MaxHp);
        bool real=pain.Loss>0;
        bool v=VoidActive;
        VoiceLine? phrase=null;
        int rank=24;
        if(v){
            if(heavy||pain.Break){phrase=VoidBank("07");rank=79;}
            else if(real)phrase=VoidBank("06");
        }else if(heavy){phrase=Normal("J");rank=79;}
        else if(pain.Hits>=2){phrase=Normal("K");rank=66;}
        else if(pain.Break){phrase=Normal("G");rank=57;}
        else if(real)phrase=Normal("I");
        else if(pain.Full)phrase=Normal("F");
        Trace($"IMPACT segments={pain.Pending} hits={pain.Hits} loss={pain.Loss} heavy={heavy} eligible={phrase?.Id??"-"}");
        ZeroPain();
        Offer(phrase,rank,75,VoiceKind.Daily,()=>hero?.Creature.IsAlive==true&&v==VoidActive);
    }
    static void Saved(ICombatState combatState,Creature creature)=>Safe("saved",()=>{
        if(!Ours(combatState))return;
        if(creature==hero!.Creature){deathAt=0;hp=creature.CurrentHp;ZeroPain();return;}
        Prevented(creature);
    });
    static void Death(ICombatState combatState,Creature creature,bool wasRemovalPrevented)=>Safe("death",()=>{
        if(!Ours(combatState)||won)return;
        if(wasRemovalPrevented){Saved(combatState,creature);return;}
        if(creature==hero!.Creature){
            if(creature.IsDead)deathAt=Now+160;
        }else if(creature.IsEnemy)EnemyFell(creature);
    });
    static void Concluded(ICombatState combatState)=>Safe("victory",()=>{
        if(!Ours(combatState)||won)return;
        won=true;
        if(!Muted&&!skippedShow)FinishBattle(true);
    });
    static void Leaving(NCombatRoom __instance)=>Safe("leaving",()=>{
        if(battle==null||NCombatRoom.Instance!=__instance)return;
        if(!won&&currentBattle&&!over)Halt("leave-combat");
        ClearBattle();
    });
    static partial void FinishBattle(bool victory){
        offer=null;
        if(skippedShow||Muted||!Available||battle==null)return;
        if(victory){
            var l=VoidActive?VoidBank("13"):WinLine();
            Trace($"VICTORY candidate={l?.Id} turn={turns} intact={!lostHealth}");
            Speak(l,VoiceKind.Victory,true);
        }else{
            // No normal-form defeat recording in this bank; never substitute a low HP line.
            var l=transformed?VoidBank("14"):null;
            Trace("DEFEAT "+(l?.Id??"silent"));
            if(l!=null)Speak(l,VoiceKind.Key,true,()=>hero?.Creature.IsDead==true,2600);
            else if(currentBattle)Halt("defeat");
        }
    }
    static partial void UpdateEvents(long now){
        if(hero==null||battle==null||won)return;
        if(deathAt>0&&now>=deathAt){
            if(hero.Creature.IsAlive){deathAt=0;}
            else if(RunManager.Instance.IsGameOver||RunManager.Instance.HasRunEnded||battle.RunState.IsGameOver){
                deathAt=0;FinishBattle(false);over=true;return;
            }
        }
        if(!Eligible)return;
        if(!transformed&&VoidActive)ApplyVoid();
        if(voidAt>0&&now>=voidAt){
            voidAt=0;
            if(VoidActive)Important(VoidBank("02"),1500,()=>VoidActive);
        }
        if(cardClock>0&&now-cardClock>12000){actions.Clear();cards.Clear();cardClock=0;}
        if(pendingCritical&&now>=criticalDeadline)ConfirmCritical();
        if(damageAt>0&&now>=damageAt){enemyDepth=0;ResolvePain();}
        TickEnemies(now);
        if(turnAt>0&&now>=turnAt){
            if(now-turnAt>6000||battle.CurrentSide!=CombatSide.Player)turnAt=0;
            else if(Free()){
                turnAt=0;
                if(!VoidActive&&spentPlays==0)Offer(Normal("Y"),5,45);
            }
        }
        if(offer!=null&&now>=offer.At){
            var q=offer;
            if(now>q.Expires||Busy||q.Check?.Invoke()==false||!hero.Creature.IsAlive||CombatManager.Instance.IsOverOrEnding){
                offer=null;return;
            }
            if(pain.Pending>0&&q.Rank<80||Current!=null&&q.Rank<55||pendingCritical||MovementBusy(now))return;
            offer=null;
            if(q.Line.Bank.StartsWith("normal.",StringComparison.Ordinal)&&VoidActive)return;
            if(q.Kind!=VoiceKind.Opening&&battle.Enemies.Count>0&&!battle.Enemies.Any(e=>e.IsAlive))return;
            Speak(q.Line,q.Kind,true);
        }
    }
}

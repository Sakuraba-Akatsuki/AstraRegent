using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Monsters;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.MonsterMoves.MonsterMoveStateMachine;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Runs;
using System.Reflection;

namespace AstraRegent;
internal static partial class VoiceSystem {
    static readonly HashSet<string> earlier=new(StringComparer.Ordinal);
    static readonly HashSet<Creature> present=new(),escaped=new(),prevented=new(),struck=new();
    static readonly HashSet<string> originalRoster=new(StringComparer.Ordinal);
    static readonly PropertyInfo? respawns=AccessTools.Property(typeof(TestSubject),"Respawns");
    static object? runTag;
    static List<VoiceLine>? cast;
    static string encounterCode="";
    static long opening,scanDue;
    static bool opened,disguised,initialRepeat,secondPhase;
    static int resurrected;
    static bool enemyHit,enemyAfflicted;
    static long knightReply;
    static Creature? knight;
    static bool stolen,hatched;
    static int goldBefore,relicsBefore,rosterBefore;
    static MonsterModel? acting;
    static long actingSince;
    static bool MovementBusy(long now)=>acting!=null&&now-actingSince<6000&&(acting.IsPerformingMove||movement!=null);
    static readonly HashSet<Creature> enemyActed=new();
    sealed record MoveNote(MonsterModel Monster,string Key,bool Landed,bool Affected,int Count,long Time);
    static MoveNote? movement;
    static readonly List<(Creature actor,long due)> removals=new();
    static void BeginEnemies(){
        var b=battle!;
        if(!ReferenceEquals(runTag,b.RunState)){earlier.Clear();runTag=b.RunState;}
        encounterCode=b.Encounter?.Id.Entry??"";
        cast=VoiceBank.Encounter(encounterCode);
        foreach(var c in b.Enemies){
            var id=MonsterId(c);
            present.Add(c);originalRoster.Add(id);
            if(earlier.Contains(id))initialRepeat=true;
            if(c.Monster is TestSubject test)resurrected=Lives(test);
            if(c.Monster is CeremonialBeast beast)secondPhase=beast.IsInSecondPhase;
        }
        Trace($"ENCOUNTER {encounterCode} types={string.Join(',',originalRoster)} candidates={cast?.Count??0}");
        if(Diagnostic)foreach(var c in b.Enemies)Trace("FOE "+MonsterId(c)+" powers="+string.Join(',',c.Powers.Select(p=>p.Id.Entry)));
        opening=Now+420;scanDue=Now;
        goldBefore=hero!.Gold;relicsBefore=hero.Relics.Count;
    }
    static void ClearEnemyEvents(){knight=null;knightReply=0;opening=0;removals.Clear();movement=null;acting=null;}
    static void ClearEnemies(){
        if(opened)earlier.UnionWith(originalRoster);
        present.Clear();originalRoster.Clear();escaped.Clear();prevented.Clear();struck.Clear();enemyActed.Clear();
        cast=null;encounterCode="";opened=disguised=initialRepeat=secondPhase=stolen=hatched=enemyHit=enemyAfflicted=false;
        knight=null;knightReply=0;
        resurrected=0;scanDue=0;deathAt=0;
    }
    static int Lives(TestSubject test)=>respawns?.GetValue(test) is int n?n:0;
    static string MonsterId(Creature? c)=>c?.Monster?.Id.Entry??"";
    static bool Exists(string type)=>battle!=null&&battle.Enemies.Any(c=>MonsterId(c)==type&&c.IsAlive&&!escaped.Contains(c));
    static bool Was(string type)=>originalRoster.Contains(type);
    static bool Listed(string id)=>cast!=null&&cast.Exists(l=>l.Id==id);
    static bool CanAddress(VoiceLine r){
        if(r.Actor.Length>0&&!Exists(r.Actor))return false;
        var all=battle!.Enemies;
        return r.Id switch {
            "N02-A"=>Exists("FLYCONID")&&(Exists("LEAF_SLIME_M")||Exists("TWIG_SLIME_M")),
            "N07-A"=>all.Count(e=>e.IsAlive&&MonsterId(e)=="NIBBIT")==2,
            "N08-A"=>all.Count(e=>e.IsAlive)==1&&Exists("NIBBIT"),
            "N21-A" or "U049-I"=>Exists("GREMLIN_MERC")&&!disguised,
            "N25-A"=>Exists("SEAPUNK")&&Exists("CALCIFIED_CULTIST"),
            "N33-A"=>all.Count(e=>e.IsAlive&&MonsterId(e)=="CHOMPER")==2,
            "N46-A"=>Exists("PUNCH_CONSTRUCT")&&Exists("CUBEX_CONSTRUCT"),
            "N55-A"=>Exists("THE_LOST")&&Exists("THE_FORGOTTEN"),
            "B04-A" or "N40-A" or "U092-I"=>all.Any(c=>c.IsAlive&&c.Powers.Any(p=>
                p.Id.Entry is "ASLEEP_POWER" or "SLUMBER_POWER")),
            "U056-I"=>Exists("KIN_PRIEST")&&Exists("KIN_FOLLOWER"),
            "U080-I"=>Exists("PHROG_PARASITE")&&enemyAfflicted,
            "U118-I"=>all.Any(c=>MonsterId(c)!="TURRET_OPERATOR"&&c.IsAlive),
            "U037-I" or "U094-I"=>disguised,
            _=>true
        };
    }
    static VoiceLine? ChooseEncounter(string bank,Func<VoiceLine,bool>? allow=null){
        if(cast==null)return null;
        return OneOf(cast.Where(l=>l.Bank==bank&&(allow==null||allow(l))));
    }
    static bool ByRoom(VoiceLine l,bool victory){
        var boss=encounterCode.EndsWith("_BOSS",StringComparison.Ordinal);
        var elite=encounterCode.EndsWith("_ELITE",StringComparison.Ordinal);
        int n=int.Parse(l.Id.AsSpan(2),System.Globalization.CultureInfo.InvariantCulture);
        if(n<=3)return !boss&&!elite;
        if(n<=5)return elite;
        return n<=7&&boss;
    }
    static VoiceLine? OpeningLine(){
        if(VoidActive)return null;
        var c=hero!.Creature;
        var local=ChooseEncounter("battle.enter",CanAddress);
        var members=ChooseEncounter("enemy.present",CanAddress);
        VoiceLine? condition=null;
        if(c.CurrentHp*4<=c.MaxHp)condition=Pick("generic.CA",l=>l.Id is "CA09" or "CA10");
        else if(initialRepeat)condition=Pick("generic.CA",l=>l.Id is "CA11" or "CA12");
        else if(c.CurrentHp>=c.MaxHp)condition=VoiceBank.Id("CA08");
        if(local!=null&&Roll()<65)return local;
        return OneOf(new[]{local,members,condition})??Pick("generic.CA",l=>ByRoom(l,false));
    }
    static VoiceLine? WinLine(){
        var c=hero!.Creature;
        var specific=ChooseEncounter("battle.won",r=>r.Id switch{
            "N21-V"=>disguised,
            "N43-V"=>!escaped.Any(t=>MonsterId(t)=="THIEVING_HOPPER"),
            "N02-V"=>Was("FLYCONID")&&(Was("LEAF_SLIME_M")||Was("TWIG_SLIME_M")),
            _=>true
        });
        var situation=Pick("generic.CV",r=>r.Id switch{
            "CV08" or "CV09"=>!lostHealth,
            "CV10" or "CV11"=>turns==1,
            "CV12" or "CV13"=>c.CurrentHp*4<=c.MaxHp,
            "CV14" or "CV15"=>turns>=8,
            _=>false
        });
        return OneOf(new[]{specific,situation})??Pick("generic.CV",l=>ByRoom(l,true));
    }
    static void Moving(MonsterModel __instance)=>Safe("enemy-move",()=>{
        if(!Eligible||__instance.Creature.CombatState!=battle)return;
        acting=__instance;actingSince=Now;enemyHit=enemyAfflicted=false;
        rosterBefore=battle!.Enemies.Count(c=>c.IsAlive);
        if(__instance is ThievingHopper){goldBefore=hero!.Gold;relicsBefore=hero.Relics.Count;}
        Trace($"MOVE start {__instance.Id.Entry}/{__instance.NextMove?.Id}");
    });
    static void EnemyDebuff()=>enemyAfflicted=true;
    static void EnemyLanded()=>enemyHit=true;
    static void MoveReported(ICombatState combatState,MonsterModel monster,MoveState move)=>Safe("report-move",()=>{
        if(!Ours(combatState)||!Eligible)return;
        var key=move.Id;
        if(string.IsNullOrWhiteSpace(key))key=move.StateId;
        var m=key.Split('.').Last().ToUpperInvariant();
        if(m.EndsWith("_MOVE",StringComparison.Ordinal))m=m[..^5];
        movement=new(monster,m,enemyHit,enemyAfflicted,rosterBefore,Now);
        if(monster is ThievingHopper&&(hero!.Gold<goldBefore||hero.Relics.Count<relicsBefore))stolen=true;
        if(monster is ToughEgg&&m=="HATCH")hatched=true;
        enemyActed.Add(monster.Creature);
        Trace($"MOVE report {monster.Id.Entry}/{m} running={monster.IsPerformingMove}");
    });
    static void EnemyDialogue(string text,Creature speaker,double secondsToDisplay)=>Safe("enemy-dialogue",()=>{
        if(!Eligible||!opened||speaker.CombatState!=battle||speaker.Monster is not MechaKnight||!Listed("E11-P"))return;
        string Message(string key)=>new MegaCrit.Sts2.Core.Localization.LocString("monsters","MECHA_KNIGHT."+key+".dialogue").GetFormattedText();
        if(text==Message("SHIELDS_UP")){knight=null;knightReply=0;return;}
        if(text!=Message("SHIELDS_DOWN")||VoidActive)return;
        knight=speaker;knightReply=Now+(long)(Math.Clamp(secondsToDisplay,.25,4.0)*1000);
        Trace("E11 shield announcement");
    });
    static void ResolvedMove(MoveNote m){
        if(VoidActive||!opened||cast==null||!Eligible||m.Monster is TestSubject&&m.Key=="RESPAWN")return;
        var id=m.Monster.Id.Entry;
        var line=ChooseEncounter("enemy.move.resolved",l=>l.Actor==id&&l.Move==m.Key);
        if(line==null||!moments.Add(line.Id))return;
        bool hit=m.Landed||enemyHit,affected=m.Affected||enemyAfflicted;
        if(line.Id=="E03-M"&&affected&&Listed("U080-I")&&Exists("PHROG_PARASITE"))
            line=OneOf(new[]{line,VoiceBank.Id("U080-I")})??line;
        bool proven=line.Id switch{
            "B06-P"=>hit,
            "B08-P"=>affected||hero!.PlayerCombatState?.AllCards.Any(c=>c.Id.Entry.Contains("KNOWLEDGE",StringComparison.Ordinal))==true,
            "E06-M"=>hit||affected,
            "E07-M"=>battle!.Enemies.Count(e=>e.IsAlive)>m.Count,
            "N39-P"=>hatched&&battle!.Enemies.Any(c=>c.IsAlive&&c!=m.Monster.Creature),
            _=>true
        };
        if(proven)Offer(line,47,line.Id=="E08-M"?480:90,VoiceKind.Daily,()=>!VoidActive);
    }
    static void Arrived(ICombatState combatState,Creature creature)=>Safe("arrival",()=>{
        if(!Ours(combatState)||!creature.IsEnemy||!opened)return;
        // Check actual membership and visibility in TickEnemies, after the game has installed it.
        scanDue=Now;
    });
    static void OnArrival(Creature unit){
        if(!Eligible||!opened)return;
        var id=MonsterId(unit);
        if(Was("GREMLIN_MERC")&&Exists("FAT_GREMLIN")&&Exists("SNEAKY_GREMLIN")&&!disguised){
            disguised=true;
            if(!VoidActive)Offer(ChooseEncounter("gremlin.disguise_off"),53);
            return;
        }
        if(VoidActive){Offer(VoidBank("10"),46,160);return;}
        if(id=="KIN_FOLLOWER"&&Listed("B02-P")&&moments.Add("B02-P")){Offer(VoiceBank.Id("B02-P"),50);return;}
        var r=ChooseEncounter("enemy.arrived",l=>l.Actor==id&&CanAddress(l));
        if(r!=null&&moments.Add(r.Id))Offer(r,20,175,VoiceKind.Daily,()=>unit.IsAlive&&!VoidActive);
    }
    static void Prevented(Creature c){
        prevented.Add(c);removals.RemoveAll(v=>v.actor==c);
    }
    static bool RealKill(Creature c)=>!escaped.Contains(c)&&!prevented.Contains(c)&&
        c.Monster is not TestSubject and not GremlinMerc&&c.IsDead;
    static void EnemyFell(Creature c){
        if(!RealKill(c))return;
        if(Current is {} a)(a.Killed??=new()).Add(c);
        removals.Add((c,Now+190));
    }
    static void ConfirmDeath(Creature c){
        if(!RealKill(c)||!Eligible||VoidActive)return;
        var type=MonsterId(c);
        if((type=="CRUSHER"&&Exists("ROCKET")||type=="ROCKET"&&Exists("CRUSHER"))&&Listed("B07-P")){
            if(moments.Add("B07-P"))Offer(VoiceBank.Id("B07-P"),51);return;
        }
        if(type=="TORCH_HEAD_AMALGAM"&&Exists("QUEEN")&&Listed("B11-P")){
            if(moments.Add("B11-P"))Offer(VoiceBank.Id("B11-P"),51,660);return;
        }
        var r=ChooseEncounter("enemy.defeated",l=>l.Actor==type);
        if(r==null||r.Id=="U005-D"&&!enemyActed.Contains(c)||r.Id is "U044-D" or "U115-D"&&!struck.Contains(c))return;
        if(moments.Add(r.Id))Offer(r,19);
    }
    static void Escaped(CombatState __instance,Creature creature)=>Safe("escape",()=>{
        if(!Ours(__instance)||!creature.IsEnemy)return;
        escaped.Add(creature);
        if(!VoidActive&&creature.Monster is ThievingHopper&&Listed("N43-P")&&
            (stolen||hero!.Gold<goldBefore||hero.Relics.Count<relicsBefore))Offer(VoiceBank.Id("N43-P"),38);
    });
    static void Phase(string id,Creature c){
        if(!Listed(id)||!moments.Add(id))return;
        if(VoidActive){Trace("SILENT void lacks "+id);return;}
        Trace("PHASE "+id);
        Important(VoiceBank.Id(id),2400,()=>c.IsAlive&&!VoidActive);
    }
    static void TickEnemies(long now){
        if(!Eligible||battle==null)return;
        if(opening>0&&now>=opening){
            if(NGameBusy()||NCombatRoom.Instance==null||!battle.Enemies.Any(c=>c.IsAlive))return;
            opening=0;opened=true;
            if(spentPlays==0&&!Busy){
                var l=OpeningLine();Trace("OPEN "+l?.Id);
                if(l!=null){offer=null;Speak(l,VoiceKind.Opening,true);}
            }
        }
        if(!opened||now<scanDue)return;
        scanDue=now+115;
        if(knightReply>0&&now>=knightReply){
            var c=knight;knightReply=0;knight=null;
            if(c?.IsAlive==true&&!VoidActive&&c.CombatState==battle&&moments.Add("E11-P"))
                Offer(VoiceBank.Id("E11-P"),42,65,VoiceKind.Daily,()=>c.IsAlive&&!VoidActive);
        }
        if(movement!=null&&now-movement.Time>=80&&!movement.Monster.IsPerformingMove){
            var last=movement;movement=null;ResolvedMove(last);acting=null;
        }
        for(int i=removals.Count-1;i>=0;i--){
            if(removals[i].due>now)continue;
            var c=removals[i].actor;removals.RemoveAt(i);ConfirmDeath(c);
        }
        foreach(var c in battle.Enemies){
            if(!c.IsAlive||c.Monster==null)continue;
            if(present.Add(c))OnArrival(c);
            if(c.Monster is CeremonialBeast beast&&beast.IsInSecondPhase&&!secondPhase&&!beast.IsPerformingMove){
                secondPhase=true;Phase("B01-P",c);
            }else if(c.Monster is TestSubject test&&!test.IsPerformingMove){
                int stage=Lives(test);
                if(stage>resurrected){resurrected=stage;Phase(stage>=2?"B12-P":"B12-M",c);}
            }
        }
    }
    static bool NGameBusy()=>MegaCrit.Sts2.Core.Nodes.NGame.Instance?.Transition.InTransition==true;
}

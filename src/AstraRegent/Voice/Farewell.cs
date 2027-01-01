using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Saves;
using System.Globalization;
using System.Reflection;

namespace AstraRegent;

// This is the character death sound only. Never filter a strike, enemy, result
// screen, or another player's SFX. Leave the game path intact on any failure.
[HarmonyPatch(typeof(SfxCmd),nameof(SfxCmd.PlayDeath),new[]{typeof(Player)})]
internal static class RegentDeathSound {
    [HarmonyPrefix]
    static bool Prefix(Player __0)=>VoiceSystem.KeepDeathSound(__0);
}

internal static partial class VoiceSystem {
    static readonly string[] endings=["D2","D5","D6"];
    static readonly VoiceCycle endingPool=new(3);
    static readonly FieldInfo? runStartTime=AccessTools.Field(typeof(RunManager),"_startTime");
    static AudioStreamPlayer? dustPlayer;
    static WeakReference<IRunState>? voiceRun;
    static WeakReference<Player>? awaitingDeath;
    static long deathDue,deathLimit;
    static bool pendingEmbark,heardNext,heardStar,farewellDone,starNoted;
    static string memoryFile="",runStamp="";

    static void BeginEmbark(){
        pendingEmbark=true;
        heardNext=false;
    }

    // Only mark playback after G02 has actually been started on an audible
    // channel. A line picked and then suppressed or queued is not enough.
    static void TrackEmbark(long now){
        if(starNoted||currentKind!=VoiceKind.Depart||saying?.Id!="G02"||now-startAt<130||
           !Live(player)||!player!.Playing||player.StreamPaused||player.VolumeDb<=-79||!Focused)return;
        starNoted=true;
        if(pendingEmbark)heardNext=true;
        else if(voiceRun!=null&&voiceRun.TryGetTarget(out var active)&&
                ReferenceEquals(active,RunManager.Instance.DebugOnlyGetState())){
            heardStar=true;
            SaveVoiceHistory();
        }
        Trace($"STAR heard G02 pending={pendingEmbark}");
    }
    static void RegisterRun(IRunState state,bool loaded,string? savedStamp=null){
        StopDust();
        if(saying?.Scene=="defeat")Halt("new-run");
        voiceRun=new(state);farewellDone=false;awaitingDeath=null;
        heardStar=!loaded&&pendingEmbark&&heardNext;
        pendingEmbark=heardNext=false;
        memoryFile=runStamp="";
        if(state.Players.Count!=1||state.Players[0].Character is not Regent)return;
        try{
            string key=ProjectSettings.GlobalizePath($"user://astra_farewell_{SaveManager.Instance.CurrentProfileId}.txt");
            var stamp=runStartTime?.GetValue(RunManager.Instance);
            runStamp=savedStamp??(stamp==null?"":Convert.ToString(stamp,CultureInfo.InvariantCulture)+"|"+state.Rng.StringSeed);
            string[] memo=File.Exists(key)?File.ReadAllLines(key):[];
            memoryFile=key;
            endingPool.Reset();
            if(memo.Length>=2&&int.TryParse(memo[0],out var remain)&&int.TryParse(memo[1],out var last)){
                endingPool.Restore(remain,last);
                if(loaded&&memo.Length>=3&&runStamp.Length>0)heardStar=memo[2]==runStamp;
            }
            if(!loaded&&(heardStar||memo.Length>=3))SaveVoiceHistory();
        }catch(Exception e){Fault("farewell-read",e);}
        Trace($"FAREWELL run loaded={loaded} G02={heardStar} pool={endingPool.Remaining}");
    }
    static void SaveVoiceHistory(){
        if(memoryFile.Length==0)return;
        try{
            string[] memo=[endingPool.Remaining.ToString(),endingPool.Last.ToString(),heardStar?runStamp:""];
            string temp=memoryFile+".tmp";
            File.WriteAllLines(temp,memo);File.Move(temp,memoryFile,true);
        }catch(Exception e){Fault("farewell-write",e);}
    }
    static void StartVoiceRun(RunManager __instance)=>Safe("farewell-new",()=>{
        if(__instance.DebugOnlyGetState() is {} state)RegisterRun(state,false);
    });
    // The load call returns a Task. Its postfix can run before InitializeShared
    // sets the manager clock, so bind only after completion to the saved identity.
    static void ResumeVoiceRun(RunManager __instance,IRunState __0,SerializableRun __1,Task __result){
        _=AfterResumeVoice(__instance,__0,__1,__result);
    }
    static async Task AfterResumeVoice(RunManager manager,IRunState state,SerializableRun save,Task task){
        try{
            await task;
            if(manager.IsCleaningUp||!ReferenceEquals(manager.DebugOnlyGetState(),state))return;
            string identity=save.StartTime.ToString(CultureInfo.InvariantCulture)+"|"+save.SerializableRng.Seed;
            RegisterRun(state,true,identity);
        }catch(OperationCanceledException){}catch(Exception e){Fault("farewell-resume",e);}
    }
    static bool OurDeath(Player p){
        var rm=RunManager.Instance;
        return p.Character is Regent&&p.Creature.IsDead&&rm.NetService?.Type==NetGameType.Singleplayer&&
            !rm.IsCleaningUp&&!rm.IsAbandoned&&p.RunState.Players.Count==1&&
            ReferenceEquals(rm.DebugOnlyGetState(),p.RunState)&&ReferenceEquals(p.RunState.Players[0],p)&&
            Cfg.CharacterLayer&&Cfg.EnableCombatModel&&RegentSkin.Active&&RegentSkin.ForPlayer(p);
    }
    static bool HasDeathVoice=>Cfg.VoiceEnabled&&(Cfg.VoiceVolume>0||Cfg.VoiceSubtitles);
    internal static bool KeepDeathSound(Player p){
        try{
            if(!OurDeath(p)||!HasDeathVoice&&!Cfg.EnableSfx||VoiceBank.Extra("MoonDust")==null)return true;
            if(!farewellDone){
                // Actual death animation starts after the game's death prevention
                // checks. The terminal flag can still arrive one frame later.
                RequestDefeat(p,"animation");
                if(p.RunState.IsGameOver)ConfirmDefeat(p,"animation");
            }
            Trace("FAREWELL replaced regent_die");
            return false;
        }catch(Exception e){Fault("regent-death-sfx",e);return true;}
    }
    static void RequestDefeat(Player p,string reason){
        if(farewellDone||!OurDeath(p))return;
        if(awaitingDeath==null){
            awaitingDeath=new(p);deathDue=Now+35;deathLimit=Now+1400;
            Trace($"FAREWELL pending {reason} gameOver={p.RunState.IsGameOver}");
        }
    }
    static void DefeatFrame(long now){
        if(Live(dustPlayer)&&dustPlayer!.Playing){
            if(!Cfg.EnableSfx||!Cfg.EnableCombatModel||!Cfg.CharacterLayer||!RegentSkin.Active||Muted||!Focused)StopDust();
            else dustPlayer.VolumeDb=DeathFxGain();
        }
        if(awaitingDeath==null||now<deathDue)return;
        if(now>deathLimit||!awaitingDeath.TryGetTarget(out var p)||!OurDeath(p)){awaitingDeath=null;return;}
        if(p.RunState.IsGameOver||RunManager.Instance.IsGameOver||RunManager.Instance.HasRunEnded)
            ConfirmDefeat(p,"frame");
    }
    static void ConfirmDefeat(Player p,string source){
        if(farewellDone||!OurDeath(p))return;
        if(voiceRun==null||!voiceRun.TryGetTarget(out var game)||!ReferenceEquals(game,p.RunState))
            RegisterRun(p.RunState,true);
        awaitingDeath=null;
        if(farewellDone)return;
        farewellDone=true;
        bool prefer=heardStar;
        heardStar=false;
        if(!Focused||scene==null||scene.Paused||Muted||skippedShow){SaveVoiceHistory();Trace("FAREWELL gated");return;}
        offer=null;ZeroPain();deathAt=0;
        if(Busy)Halt("defeat");
        bool fx=false;
        if(Cfg.EnableSfx&&VoiceBank.Extra("MoonDust") is {} cue){
            Surface();
            if(!Live(dustPlayer)){
                dustPlayer=new AudioStreamPlayer{Name="AstraMoonDust",Bus="Master",MaxPolyphony=1};
                layer!.AddChild(dustPlayer);
            }
            dustPlayer!.VolumeDb=DeathFxGain();
            dustPlayer.Stream=VoiceBank.Audio(cue);dustPlayer.Play();fx=dustPlayer.Playing;
        }
        var index=prefer?2:endingPool.Pick(rolls);
        bool play=false;
        if(HasDeathVoice&&VoiceBank.Extra("Farewell"+endings[index]) is {} line){
            // Let the speech outlive disposal of the combat node, but keep the
            // normal voice volume, subtitle and focus controls.
            play=Speak(line,VoiceKind.Key);
            if(play){
                endingPool.Commit(index);
            }
        }
        SaveVoiceHistory();
        Trace($"FAREWELL start via={source} G02={prefer} voice={(play?endings[index]:"off")} fx={fx} left={endingPool.Remaining}");
    }
    static float DeathFxGain(){
        var v=SaveManager.Instance.SettingsSave;
        float volume=Cfg.SfxVolume*.01f*Math.Clamp(v.VolumeMaster,0f,1f)*Math.Clamp(v.VolumeSfx,0f,1f);
        return volume<=.0001f?-80:Mathf.LinearToDb(volume);
    }
    static void StopDust(){
        if(!Live(dustPlayer))return;
        dustPlayer!.Stop();dustPlayer.Stream=null;
    }
}

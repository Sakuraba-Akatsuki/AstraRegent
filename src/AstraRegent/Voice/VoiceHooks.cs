using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Combat.History;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Screens.Blitz;
using MegaCrit.Sts2.Core.Nodes.Screens.Dread;
using MegaCrit.Sts2.Core.Nodes.Screens.CustomRun;
using MegaCrit.Sts2.Core.Nodes.Screens.DailyRun;
using MegaCrit.Sts2.Core.Runs;
using System.Reflection;
namespace AstraRegent;

internal static partial class VoiceSystem {
    // Independently guarded observers. A missing optional hook cannot disable the existing game patches.
    internal static void Bind(Harmony h){
        int n=0;
        void Observe(Type type,string method,string handler,bool before=false){
            try{
                var target=type.GetMethods(BindingFlags.Instance|BindingFlags.Static|BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.DeclaredOnly)
                    .SingleOrDefault(m=>m.Name==method);
                if(target==null)throw new MissingMethodException(type.Name,method);
                var hook=new HarmonyMethod(typeof(VoiceSystem),handler){priority=before?Priority.First:Priority.Last};
                if(before)h.Patch(target,prefix:hook);else h.Patch(target,postfix:hook);
                n++;
            }catch(Exception ex){Fault(type.Name+"."+method,ex);}
        }
        foreach(var t in new[]{typeof(NCharacterSelectScreen),typeof(NDreadScreen),typeof(NBlitzScreen),typeof(NCustomRunScreen)}){
            Observe(t,"SelectCharacter",nameof(OnSelect));
            Observe(t,"OnSubmenuClosed",nameof(OnSelectClose),true);
            Observe(t,"StartNewSingleplayerRun",nameof(OnEmbark),true);
        }
        Observe(typeof(NDailyRunScreen),"StartNewSingleplayerRun",nameof(OnEmbark),true);
        Observe(typeof(NGame),"_Input",nameof(UserInput),true);
        Observe(typeof(RunManager),"OnEnded",nameof(OnRunEnded),true);
        Observe(typeof(RunManager),nameof(RunManager.SetUpNewSingleplayer),nameof(StartVoiceRun));
        Observe(typeof(RunManager),nameof(RunManager.SetUpSavedSingleplayer),nameof(ResumeVoiceRun));
        BindCombat(Observe);
        BindTravel(Observe);
        try{
            var bubble=typeof(MegaCrit.Sts2.Core.Nodes.Vfx.NSpeechBubbleVfx).GetMethods(BindingFlags.Static|BindingFlags.Public|BindingFlags.NonPublic)
                .Single(m=>m.Name=="Create"&&m.GetParameters().Length==4&&m.GetParameters()[1].ParameterType==typeof(MegaCrit.Sts2.Core.Entities.Creatures.Creature));
            h.Patch(bubble,postfix:new HarmonyMethod(typeof(VoiceSystem),nameof(EnemyDialogue)));
            n++;
        }catch(Exception ex){Fault("enemy dialogue",ex);}
        GD.Print($"[AstraVoice] observers={n}");
    }
    static partial void BindCombat(Action<Type,string,string,bool> add);
}

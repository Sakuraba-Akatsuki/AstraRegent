using Godot;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Screens.Settings;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Runs;

namespace AstraRegent;

internal static partial class MoonInterface
{
    internal static bool QuickSettingsOpen=>currentScene is {FromShortcut:true,IsShowing:true};

    static void ToggleQuickSettings()
    {
        if(currentScene is {IsShowing:true} active){
            active.Exit(true);
            return;
        }
        if(tree==null||!RegentSkin.Active||Editable()||NGame.Instance is not {} game||
           game.Transition.InTransition||NModalContainer.Instance?.OpenModal!=null)return;

        // If the player is already looking at Settings, reuse that screen and
        // its active tab exactly like a click on the Astra entry.
        foreach(var screen in hosts.Keys.OfType<NSettingsScreen>()){
            if(!Live(screen)||!screen.IsVisibleInTree())continue;
            if(screen.GetNodeOrNull<Godot.Button>("AstraSettingsEntry") is {Visible:true} button){
                button.EmitSignal(Godot.Button.SignalName.Pressed);
                return;
            }
        }
        var manager=RunManager.Instance;
        bool inRun=manager.IsInProgress;
        if(inRun&&(manager.IsCleaningUp||manager.IsChangingRooms||manager.HasRunEnded||
                   manager.IsGameOver||AstraKillShowPatch.IsTakeoverActive))return;
        Node? origin=inRun?game.CurrentRunNode:game.MainMenu;
        if(!Live(origin))return;
        var previous=tree.Root.GuiGetFocusOwner();
        var state=inRun?manager.DebugOnlyGetState():null;
        bool pause=inRun&&!manager.IsPaused&&manager.NetService?.Type==NetGameType.Singleplayer;
        var layer=new CanvasLayer{Name="AstraQuickSettings",Layer=115,ProcessMode=Node.ProcessModeEnum.Always};
        var panel=new Control{Name="Panel",MouseFilter=Control.MouseFilterEnum.Stop,MouseForcePassScrollEvents=false};
        bool released=false,didPause=false;
        void Release(){
            if(released)return;
            released=true;
            if(GodotObject.IsInstanceValid(layer)&&!layer.IsQueuedForDeletion()){
                layer.Hide();
                layer.QueueFree();
            }
            if(didPause&&manager.IsPaused&&!manager.IsCleaningUp&&manager.IsInProgress&&
               ReferenceEquals(manager.DebugOnlyGetState(),state))manager.IsPaused=false;
            GD.Print($"[AstraSettings] shortcut closed releasedPause={didPause}");
        }
        try{
            StudioCache.Warm();
            origin!.AddChild(layer);
            layer.AddChild(panel);
            panel.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
            if(pause){manager.IsPaused=true;didPause=true;}
            var ui=new SettingsRoom(panel,previous,Release);
            currentScene=ui;
            ui.Enter();
            GD.Print($"[AstraSettings] shortcut opened run={inRun} pause={didPause}");
        }catch(Exception e){
            if(ReferenceEquals(currentScene?.Owner,panel))currentScene!.Exit(false);
            Release();
            GD.Print("UI56 ERROR direct settings "+e);
        }
    }
}

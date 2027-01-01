using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Screens.Settings;
using Button=Godot.Button;

namespace AstraRegent;

// The built-in list and the layout of other mods are left intact. Both the
// main menu and pause screen use this same settings screen.
[HarmonyPatch]
internal static class SettingsEntrance
{
    [HarmonyPostfix,HarmonyPatch(typeof(NSettingsScreen),"OnSubmenuOpened")]
    private static void Opened(NSettingsScreen __instance)=>MoonInterface.OfferSettings(__instance);

    [HarmonyPostfix,HarmonyPatch(typeof(NSettingsScreen),"OnSubmenuShown")]
    private static void Shown(NSettingsScreen __instance)=>MoonInterface.OfferSettings(__instance);

    [HarmonyPrefix,HarmonyPatch(typeof(NSettingsScreen),"OnSubmenuClosed")]
    private static void Closed(NSettingsScreen __instance)=>MoonInterface.DismissSettings(__instance);

    [HarmonyPrefix,HarmonyPatch(typeof(NSettingsScreen),"OnSubmenuHidden")]
    private static void Hidden(NSettingsScreen __instance)=>MoonInterface.DismissSettings(__instance);

    [HarmonyPrefix,HarmonyPriority(Priority.First),HarmonyPatch(typeof(NGame),nameof(NGame._Input))]
    private static bool Route(InputEvent __0)=>!MoonInterface.ConsumePageKey(__0);
}

internal static partial class MoonInterface
{
    static SettingsRoom? currentScene;
    static bool CustomSettingsOpen=>currentScene is {IsShowing:true};
    internal static bool ConsumePageKey(InputEvent input)=>currentScene?.Handle(input)==true;
    internal static void DismissSettings(NSettingsScreen owner){
        if(currentScene?.Owner==owner)currentScene.Exit(false);
    }
    internal static void OfferSettings(NSettingsScreen owner){
        if(!RegentSkin.Active)return;
        if(!Live(owner))return;
        StudioCache.Warm();
        var entry=owner.GetNodeOrNull<Button>("AstraSettingsEntry");
        if(entry==null){
            var button=SettingsRoom.ActionButton(owner,"AstraSettingsEntry",Vector2.Zero,new(258,86));
            button.TooltipText=TraditionalText?"Alt+U 直接開啟星穹龍姬設定":Zh?"Alt+U 直接打开星穹龙姬设置":"Alt+U opens Astra settings directly";
            button.Draw+=()=>{
                bool hot=button.IsHovered()||button.HasFocus();
                var s=button.Size;var center=s*.5f;
                Rail(button,new Rect2(2,2,s.X-4,s.Y-4),Col(hot?"35375b":"161b36f5"),hot?Linen:Trim,16);
                var p=new Vector2(45,center.Y);
                SettingsRoom.DialStar(button,p,18,hot?Linen:Trim);
                Print(button,center+new Vector2(10,0),TraditionalText?"星穹龍姬":Zh?"星穹龙姬":"Astra",28,s.X-106,Linen,!Zh);
                var tip=new Vector2(s.X-26,center.Y);
                button.DrawPolyline(new[]{tip+new Vector2(-4,-8),tip+new Vector2(4,0),tip+new Vector2(-4,8)},Trim,2.3f,true);
            };
            void Position(){
                if(!Live(owner)||!Live(button))return;
                // Existing setups with a notification layer occupy the right
                // margin. Never cover an existing tab, move one, or hide a toast.
                var tabs=owner.GetNodeOrNull<Control>("SettingsTabManager");
                var items=tabs?.GetChildren().OfType<Control>().Where(t=>t.Visible&&t.Size.X>70&&t.Size.Y>40).ToArray();
                if(items==null||items.Length==0||owner.Size.X<600)return;
                var first=items.MinBy(t=>ToLocal(owner,t,Vector2.Zero).X)!;
                var last=items.MaxBy(t=>ToLocal(owner,t,new Vector2(t.Size.X,0)).X)!;
                var start=ToLocal(owner,first,Vector2.Zero);
                var finish=ToLocal(owner,last,new(last.Size.X,0));
                // ArkUI adds its tab to the settings screen itself, outside
                // SettingsTabManager. Reserve its side even if that tab is
                // mounted after this button or RitsuLib is not installed.
                bool reserveRight=ArkUIActive||owner.HasNode("ArkUITab")||
                    NGame.Instance?.HasNode("RitsuToastHost")==true;
                float leftRoom=start.X-36,rightRoom=owner.Size.X-finish.X-36;
                bool left=leftRoom>=195&&(reserveRight||rightRoom<195);
                float w=Math.Clamp(left?leftRoom:rightRoom,195f,258f);
                button.Size=new(w,86);
                button.Position=left?new(start.X-18-w,start.Y+2):
                    !reserveRight&&rightRoom>=195?new(finish.X+18,finish.Y+2):new(22,Math.Max(191,start.Y+118));
                button.FocusNeighborLeft=left?new NodePath("."):button.GetPathTo(last);
                button.FocusNeighborRight=left?button.GetPathTo(first):new NodePath(".");
            }
            button.Pressed+=()=>{
                if(CustomSettingsOpen||!Live(owner)||!owner.IsVisibleInTree())return;
                try{
                    var room=new SettingsRoom(owner,button);
                    currentScene=room;
                    room.Enter();
                }catch(Exception e){
                    GD.Print("UI56 ERROR opening settings "+e);
                    DismissSettings(owner);
                }
            };
            owner.Resized+=Position;
            owner.VisibilityChanged+=()=>{
                if(!owner.IsVisibleInTree())DismissSettings(owner);
                else Position();
            };
            owner.TreeExiting+=()=>DismissSettings(owner);
            // Native tabs enter from outside the window. Track the transform
            // of the strip as well as the animated last tab.
            if(owner.GetNodeOrNull<Control>("SettingsTabManager") is {} strip){
                strip.ItemRectChanged+=Position;
                foreach(var original in strip.GetChildren().OfType<Control>())original.ItemRectChanged+=Position;
                strip.ChildOrderChanged+=Position;
            }
            Callable.From(Position).CallDeferred();
            Position();entry=button;
        }
        entry.TooltipText=TraditionalText?"開啟星穹龍姬設定":Zh?"打开星穹龙姬设置":"Open Astra settings";
        entry.QueueRedraw();
    }
}

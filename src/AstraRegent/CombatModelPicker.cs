using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Nodes.Screens.Settings;

namespace AstraRegent;

// Add one real row inside the game's scrolling settings content. Both the
// main menu and an in-progress run use the same screen. No global input
// hook and no external settings mod are needed.
[HarmonyPatch(typeof(NSettingsScreen), "OnSubmenuOpened")]
internal static class CombatModelPicker
{
    const string ParentPath = "ScrollContainer/Mask/Clipper/GeneralSettings/VBoxContainer";
    const string RowName = "AstraCombatModels";
    static readonly string[] Keys = ["Classic", "Moon", "Vanilla"];

    [HarmonyPostfix]
    private static void Postfix(NSettingsScreen __instance) => Populate(__instance);

    internal static void Populate(NSettingsScreen screen)
    {
        if (!GodotObject.IsInstanceValid(screen) || screen.IsQueuedForDeletion()) return;
        var box = screen.GetNodeOrNull<VBoxContainer>(ParentPath);
        if (box == null) return;
        var row = box.GetNodeOrNull<Control>(RowName);
        if (row == null)
        {
            var next = box.GetNodeOrNull<Control>("Screenshake");
            int insert = next?.GetIndex() ?? box.GetChildCount();
            row = new Control { Name=RowName, CustomMinimumSize=new Vector2(0,64), MouseFilter=Control.MouseFilterEnum.Ignore };
            box.AddChild(row);
            box.MoveChild(row,insert);
            var divider = new ColorRect {
                Name="AstraCombatModelDivider", Color=new Color("8f8b833d"),
                CustomMinimumSize=new Vector2(0,2), MouseFilter=Control.MouseFilterEnum.Ignore
            };
            box.AddChild(divider);
            box.MoveChild(divider,insert+1);
            var label = new Label {
                Name="Title", VerticalAlignment=VerticalAlignment.Center,
                AnchorBottom=1, OffsetLeft=12, AnchorRight=1, OffsetRight=-615,
                MouseFilter=Control.MouseFilterEnum.Ignore
            };
            label.AddThemeFontSizeOverride("font_size",27);
            label.AddThemeColorOverride("font_color",new Color("e6dfce"));
            label.AddThemeColorOverride("font_outline_color",new Color("18141f"));
            label.AddThemeConstantOverride("outline_size",4);
            row.AddChild(label);
            // Language, library settings changes and the reset action can
            // re-enter an already constructed page. Subscribe for its lifetime.
            void Sync() {
                if (GodotObject.IsInstanceValid(row) && row.IsInsideTree()) Refresh(row);
            }
            for(int n=0;n<Keys.Length;n++)
            {
                int index=n;
                var control=new Button{
                    Name=Keys[n], AnchorLeft=1,AnchorRight=1,AnchorBottom=1,
                    OffsetLeft=-607+index*202,OffsetRight=-414+index*202,OffsetTop=5,OffsetBottom=-5,
                    ToggleMode=true,FocusMode=Control.FocusModeEnum.All,
                    MouseDefaultCursorShape=Control.CursorShape.PointingHand,
                    MouseFilter=Control.MouseFilterEnum.Stop
                };
                control.AddThemeColorOverride("font_color",new Color("d0d8dd"));
                control.AddThemeColorOverride("font_hover_color",Colors.White);
                foreach(string s in new[]{"font_pressed_color","font_hover_pressed_color","font_focus_color"})
                    control.AddThemeColorOverride(s,new Color("ffe39c"));
                foreach(string state in new[]{"normal","hover","pressed","hover_pressed","focus"}){
                    bool on=state.Contains("pressed"), focus=state=="focus", hover=state.StartsWith("hover");
                    var panel=new StyleBoxFlat{
                        BgColor=new Color(on?"304151":hover?"2a4049":"192b34"),
                        DrawCenter=!focus, BorderColor=new Color(focus?"97e9fa":on?"e5be6c":hover?"86c7d2":"42525b")
                    };
                    panel.SetBorderWidthAll(on||focus?2:1);
                    panel.SetCornerRadiusAll(8);
                    if(focus)panel.SetExpandMarginAll(3);
                    control.AddThemeStyleboxOverride(state,panel);
                }
                control.Pressed+=()=>{
                    var cfg=AstraSettings.Current;
                    if((cfg.EnableCombatModel?cfg.CombatModelStyle:2)==index){Refresh(row);return;}
                    cfg.EnableCombatModel=index!=2;
                    if(index!=2)cfg.CombatModelStyle=index;
                    AstraSettings.NotifyChanged();
                };
                row.AddChild(control);
            }
            AstraSettings.Changed+=Sync;
            row.VisibilityChanged+=Sync;
            row.TreeExiting+=()=>AstraSettings.Changed-=Sync;
        }
        Refresh(row);
    }

    private static void Refresh(Control row)
    {
        bool zh=LocManager.Instance.Language is "zhs" or "zht";
        var cfg=AstraSettings.Current;
        int selected=cfg.EnableCombatModel?cfg.CombatModelStyle:2;
        string[] labels=zh?["工坊经典","月辉王座 HD","原版储君"]:["Classic","Moon Throne HD","Vanilla Regent"];
        row.GetNode<Label>("Title").Text=zh?"星穹龙姬 · 战斗模型":"Astra · Battle model";
        for(int i=0;i<Keys.Length;i++){
            var button=row.GetNode<Button>(Keys[i]);
            button.AddThemeFontSizeOverride("font_size",zh?23:20);
            button.Text=labels[i];
            button.SetPressedNoSignal(i==selected);
        }
    }
}

[HarmonyPatch(typeof(NSettingsScreen),"OnSubmenuShown")]
internal static class RefreshCombatModelPicker
{
    [HarmonyPostfix]
    private static void Postfix(NSettingsScreen __instance)=>CombatModelPicker.Populate(__instance);
}

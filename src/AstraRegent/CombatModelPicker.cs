using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Nodes.Screens.Settings;

namespace AstraRegent;

// Add appearance and finisher controls inside the game's scrolling settings content. Both the
// main menu and an in-progress run use the same screen. No global input
// hook and no external settings mod are needed.
[HarmonyPatch(typeof(NSettingsScreen), "OnSubmenuOpened")]
internal static class CombatModelPicker
{
    const string ParentPath = "ScrollContainer/Mask/Clipper/GeneralSettings/VBoxContainer";
    const string RowName = "AstraCombatModels";
    static readonly string[] ModelKeys = ["Classic", "Moon", "Vanilla"];
    static int[] Rates => FinisherSpeedPicker.Rates;

    [HarmonyPostfix]
    private static void Postfix(NSettingsScreen __instance) => Populate(__instance);

    internal static void Populate(NSettingsScreen screen)
    {
        if (!GodotObject.IsInstanceValid(screen) || screen.IsQueuedForDeletion()) return;
        var box = screen.GetNodeOrNull<VBoxContainer>(ParentPath);
        if (box == null) return;
        var models = box.GetNodeOrNull<Control>(RowName);
        if (models == null)
        {
            int insert = box.GetNodeOrNull<Control>("Screenshake")?.GetIndex() ?? box.GetChildCount();
            models = AddRow(box, RowName, "AstraCombatModelDivider", insert);
            var speed = AddRow(box, "AstraFinisherSpeed", "AstraFinisherSpeedDivider", insert+2);
            var report = AddRow(box, "AstraReportDuration", "AstraReportDurationDivider", insert+4);
            for (int i = 0; i < ModelKeys.Length; i++)
            {
                int index = i;
                AddButton(models, ModelKeys[i], i, true, () => {
                    var cfg = AstraSettings.Current;
                    if ((cfg.EnableCombatModel ? cfg.CombatModelStyle : 2) == index) { Refresh(box); return; }
                    cfg.EnableCombatModel = index != 2;
                    if (index != 2) cfg.CombatModelStyle = index;
                    AstraSettings.NotifyChanged();
                });
            }
            for (int i = 0; i < Rates.Length; i++)
            {
                var rate = Rates[i];
                AddButton(speed, "Rate"+rate, i, true, () => {
                    if (AstraSettings.Current.KillShowSpeedPct == rate) { Refresh(box); return; }
                    FinisherSpeedPicker.Select(rate);
                });
            }
            AddButton(report,"Shorter",0,false,()=>ChangeDuration(-1));
            AddButton(report,"Longer",2,false,()=>ChangeDuration(1));
            var seconds = new Label {
                Name="Seconds", HorizontalAlignment=HorizontalAlignment.Center,
                VerticalAlignment=VerticalAlignment.Center, AnchorLeft=1, AnchorRight=1, AnchorBottom=1,
                OffsetLeft=-405, OffsetRight=-212, MouseFilter=Control.MouseFilterEnum.Ignore
            };
            StyleLabel(seconds,26);
            report.AddChild(seconds);
            void Sync()
            {
                if (GodotObject.IsInstanceValid(models) && models.IsInsideTree()) Refresh(box);
            }
            AstraSettings.Changed += Sync;
            models.VisibilityChanged += Sync;
            models.TreeExiting += () => AstraSettings.Changed -= Sync;
        }
        Refresh(box);
    }

    private static void ChangeDuration(int step)
    {
        var cfg = AstraSettings.Current;
        int next = Math.Clamp(cfg.KillShowReportSeconds+step, 2, 10);
        if (next == cfg.KillShowReportSeconds) return;
        cfg.KillShowReportSeconds = next;
        AstraSettings.NotifyChanged();
    }

    private static void StyleLabel(Label label, int size)
    {
        label.AddThemeFontSizeOverride("font_size", size);
        label.AddThemeColorOverride("font_color", new Color("e6dfce"));
        label.AddThemeColorOverride("font_outline_color", new Color("18141f"));
        label.AddThemeConstantOverride("outline_size", 4);
    }

    private static Control AddRow(VBoxContainer box,string name,string dividerName,int index)
    {
        var row=new Control {Name=name, CustomMinimumSize=new Vector2(0,64), MouseFilter=Control.MouseFilterEnum.Ignore};
        var divider=new ColorRect {
            Name=dividerName, Color=new Color("8f8b833d"),
            CustomMinimumSize=new Vector2(0,2), MouseFilter=Control.MouseFilterEnum.Ignore
        };
        box.AddChild(row);
        box.MoveChild(row,index);
        box.AddChild(divider);
        box.MoveChild(divider,index+1);
        var title=new Label {
            Name="Title", VerticalAlignment=VerticalAlignment.Center, AnchorBottom=1,
            OffsetLeft=12, AnchorRight=1, OffsetRight=-615, MouseFilter=Control.MouseFilterEnum.Ignore
        };
        StyleLabel(title,27);
        row.AddChild(title);
        return row;
    }

    private static void AddButton(Control row,string key,int index,bool toggle,Action press)
    {
        var control=new Button{
            Name=key, AnchorLeft=1,AnchorRight=1,AnchorBottom=1,
            OffsetLeft=-607+index*202,OffsetRight=-414+index*202,OffsetTop=5,OffsetBottom=-5,
            ToggleMode=toggle,FocusMode=Control.FocusModeEnum.All,
            MouseDefaultCursorShape=Control.CursorShape.PointingHand,
            MouseFilter=Control.MouseFilterEnum.Stop
        };
        control.AddThemeColorOverride("font_color",new Color("d0d8dd"));
        control.AddThemeColorOverride("font_hover_color",Colors.White);
        foreach(string s in new[]{"font_pressed_color","font_hover_pressed_color","font_focus_color"})
            control.AddThemeColorOverride(s,new Color("ffe39c"));
        foreach(string state in new[]{"normal","hover","pressed","hover_pressed","focus","disabled"}){
            bool on=state.Contains("pressed"), focus=state=="focus", hover=state.StartsWith("hover");
            var panel=new StyleBoxFlat{
                BgColor=new Color(on?"304151":hover?"2a4049":"192b34"),
                DrawCenter=!focus, BorderColor=new Color(state=="disabled"?"31424b":focus?"97e9fa":on?"e5be6c":hover?"86c7d2":"42525b")
            };
            panel.SetBorderWidthAll(on||focus?2:1);
            panel.SetCornerRadiusAll(8);
            if(focus)panel.SetExpandMarginAll(3);
            control.AddThemeStyleboxOverride(state,panel);
        }
        control.AddThemeColorOverride("font_disabled_color",new Color("7c8b96"));
        control.Pressed += press;
        row.AddChild(control);
    }

    private static void Refresh(VBoxContainer box)
    {
        bool zh=LocManager.Instance.Language is "zhs" or "zht";
        var cfg=AstraSettings.Current;
        var models=box.GetNode<Control>(RowName);
        var speed=box.GetNode<Control>("AstraFinisherSpeed");
        var report=box.GetNode<Control>("AstraReportDuration");
        int selected=cfg.EnableCombatModel?cfg.CombatModelStyle:2;
        string[] labels=zh?["工坊经典","月辉王座 HD","原版储君"]:["Classic","Moon Throne HD","Vanilla Regent"];
        models.GetNode<Label>("Title").Text=zh?"星穹龙姬 · 战斗模型":"Astra · Battle model";
        speed.GetNode<Label>("Title").Text=zh?"星穹龙姬 · 斩杀速度":"Astra · Finisher speed";
        report.GetNode<Label>("Title").Text=zh?"星穹龙姬 · 战报停留":"Astra · Report duration";
        for(int i=0;i<ModelKeys.Length;i++){
            var button=models.GetNode<Button>(ModelKeys[i]);
            button.AddThemeFontSizeOverride("font_size",zh?23:20);
            button.Text=labels[i];
            button.SetPressedNoSignal(i==selected);
        }
        foreach(int rate in Rates){
            var button=speed.GetNode<Button>("Rate"+rate);
            button.AddThemeFontSizeOverride("font_size",25);
            button.Text=FinisherSpeedPicker.Format(rate);
            button.SetPressedNoSignal(cfg.KillShowSpeedPct==rate);
        }
        var down=report.GetNode<Button>("Shorter");
        var up=report.GetNode<Button>("Longer");
        down.AddThemeFontSizeOverride("font_size",23);
        up.AddThemeFontSizeOverride("font_size",23);
        down.Text=zh?"− 1 秒":"− 1 s";
        up.Text=zh?"+ 1 秒":"+ 1 s";
        down.Disabled=cfg.KillShowReportSeconds<=2;
        up.Disabled=cfg.KillShowReportSeconds>=10;
        report.GetNode<Label>("Seconds").Text=cfg.KillShowReportSeconds+(zh?" 秒":" s");
    }
}

[HarmonyPatch(typeof(NSettingsScreen),"OnSubmenuShown")]
internal static class RefreshCombatModelPicker
{
    [HarmonyPostfix]
    private static void Postfix(NSettingsScreen __instance)=>CombatModelPicker.Populate(__instance);
}

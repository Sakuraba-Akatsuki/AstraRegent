using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Saves;
using MegaCrit.Sts2.Core.Settings;
using System.Runtime.CompilerServices;

namespace AstraRegent;

// Both shortcuts and the settings menu write one local preference. The
// finisher reads it when it starts, so changing it never seeks a playing film.
internal sealed class FinisherSpeedPicker
{
    internal static readonly int[] Rates = [100, 125, 150];
    internal static string Format(int rate) => rate switch {125 => "1.25×", 150 => "1.5×", _ => "1×"};
    internal static bool Zh => LocManager.Instance.Language is "zhs" or "zht";
    internal readonly Control Root;
    readonly Button[] buttons = new Button[Rates.Length];
    readonly Label? title;
    readonly Action? done;
    readonly bool small;

    internal FinisherSpeedPicker(Control parent, bool compact, Action? close = null)
    {
        small = compact;
        done = close;
        Root = new Control {
            Name = "AstraFinisherRates",
            Size = small ? new Vector2(316,54) : new Vector2(700,68),
            MouseFilter = Control.MouseFilterEnum.Stop, MouseForcePassScrollEvents = false
        };
        Root.Draw += DrawBack;
        parent.AddChild(Root);
        if (!small)
        {
            title = new Label {
                Name="Title", Position=new(59,0), Size=new(207,68), ClipText=true,
                VerticalAlignment=VerticalAlignment.Center, MouseFilter=Control.MouseFilterEnum.Ignore
            };
            title.AddThemeColorOverride("font_color",new Color("f6deaa"));
            title.AddThemeColorOverride("font_outline_color",new Color("090e28"));
            title.AddThemeConstantOverride("outline_size",3);
            Root.AddChild(title);
        }
        for(int i=0;i<Rates.Length;i++)
        {
            int rate=Rates[i];
            var b=MakeButton("Rate"+rate,small?23:26);
            b.Text=Format(rate);
            b.Position=small ? new(7+102*i,6) : new(267+141*i,10);
            b.Size=small ? new(98,42) : new(134,48);
            b.ToggleMode=true;
            b.Pressed+=()=>{
                if (!Root.IsVisibleInTree()) return;
                Select(rate);
                Refresh();
                done?.Invoke();
            };
            buttons[i]=b;
            Root.AddChild(b);
        }
        Refresh();
    }

    internal static void Select(int rate)
    {
        var cfg=AstraSettings.Current;
        if(cfg.KillShowSpeedPct==rate) return;
        cfg.KillShowSpeedPct=rate;
        AstraSettings.NotifyChanged();
    }

    internal void Refresh()
    {
        if(title!=null){
            title.Text=Zh?"斩杀速度":"Finisher speed";
            title.AddThemeFontSizeOverride("font_size",Zh?26:23);
        }
        var rate=AstraSettings.Current.KillShowSpeedPct;
        for(int i=0;i<buttons.Length;i++)buttons[i].SetPressedNoSignal(Rates[i]==rate);
    }

    internal static Button MakeButton(string name,int size,bool subtle=false)
    {
        var b=new Button{
            Name=name,ClipText=true,FocusMode=Control.FocusModeEnum.All,
            MouseDefaultCursorShape=Control.CursorShape.PointingHand,
            MouseFilter=Control.MouseFilterEnum.Stop,MouseForcePassScrollEvents=false
        };
        foreach(string state in new[]{"normal","hover","pressed","hover_pressed","focus"}){
            bool selected=state.Contains("pressed"), hover=state.StartsWith("hover"),focus=state=="focus";
            var style=new StyleBoxFlat{
                BgColor=new Color(selected?"3d3454":hover?"283053":subtle?"101530f8":"171f3e"),
                BorderColor=new Color(selected?"e7c381":hover?"a89370":subtle?"a991605b":"838bb65c"),
                DrawCenter=!focus
            };
            style.SetCornerRadiusAll(8);
            style.SetContentMarginAll(0);
            // Reserve the chevron's space even when the digit count changes.
            if(subtle)style.ContentMarginLeft=18;
            if(!focus)style.SetBorderWidthAll(selected?2:1);
            else{style.BorderColor=new Color("e3cdf878");style.SetBorderWidthAll(2);}
            b.AddThemeStyleboxOverride(state,style);
        }
        b.AddThemeFontSizeOverride("font_size",size);
        b.AddThemeColorOverride("font_color",new Color(subtle?"d8d4ce":"d4dbf3"));
        b.AddThemeColorOverride("font_hover_color",new Color("fff0c2"));
        b.AddThemeColorOverride("font_pressed_color",new Color("ffdf94"));
        b.AddThemeColorOverride("font_hover_pressed_color",new Color("ffebb1"));
        b.AddThemeColorOverride("font_focus_color",new Color("fff0ce"));
        b.AddThemeConstantOverride("outline_size",2);
        b.AddThemeColorOverride("font_outline_color",new Color("07091cdb"));
        return b;
    }

    private void DrawBack()
    {
        var n=Root;
        void Edge(float inset,Color line){
            float d=small?10:14,x=inset,y=inset,r=n.Size.X-inset,b=n.Size.Y-inset;
            Vector2[] rim=[new(x+d,y),new(r-d,y),new(r,y+d),new(r,b-d),new(r-d,b),new(x+d,b),new(x,b-d),new(x,y+d),new(x+d,y)];
            if(inset==0)n.DrawColoredPolygon(rim[..8],new Color("0c1129f5"));
            n.DrawPolyline(rim,line,1.55f,true);
        }
        Edge(0,new Color(small?"c1a877b3":"c5a66f"));
        if(small)return;
        Edge(5,new Color("635580aa"));
        var gold=new Color("efcb87");
        n.DrawArc(new(35,34),13,-2.36f,2.36f,32,gold,1.6f,true);
        n.DrawPolyline([new(35,26),new(35,34),new(41,37)],gold,2.1f,true);
        n.DrawLine(new(31,17),new(39,17),gold,2.1f,true);
        n.DrawLine(new(17,30),new(25,30),gold,1.8f,true);
        n.DrawLine(new(15,36),new(24,36),gold,1.8f,true);
        n.DrawLine(new(245,19),new(245,49),new Color("88749a9c"),1.4f,true);
        n.DrawColoredPolygon([new(245,27),new(248,34),new(245,41),new(242,34)],gold);
    }
}

// One control belongs to a single run's top bar. Keep the whole popover in
// spare space on that bar when possible; never reflow native HUD elements.
[HarmonyPatch]
internal static class FinisherTopBar
{
    private static readonly ConditionalWeakTable<NTopBar, InRunPicker> Bars = new();

    [HarmonyPostfix, HarmonyPatch(typeof(NTopBar),nameof(NTopBar.Initialize))]
    private static void Create(NTopBar __instance, IRunState __0)
    {
        if(__0.Players.Count!=1 || __0.Players[0].Character is not Regent)return;
        try {
            Bars.GetValue(__instance,b=>new InRunPicker(b,__0));
        } catch(Exception e){
            GD.PrintErr("[AstraRegent] Could not attach finisher control: "+e.Message);
        }
    }

    // Only handle cancel while our popover is open. A click elsewhere closes
    // it without diverting the click from the underlying game control.
    [HarmonyPrefix, HarmonyPatch(typeof(NTopBar),nameof(NTopBar._Input))]
    private static bool BeforeInput(NTopBar __instance,InputEvent __0)
        => !Bars.TryGetValue(__instance,out var view) || !view.ConsumeCancel(__0);

    private sealed class InRunPicker
    {
        readonly NTopBar bar;
        readonly IRunState state;
        readonly Control root;
        readonly Button toggle;
        readonly FinisherSpeedPicker picker;
        bool expanded,attached,shortLabel;
        Control? timerArea,saveArea,modifiers,blitz;
        (float left,float right,float mid,bool zh)? lastBounds;

        public InRunPicker(NTopBar top,IRunState active)
        {
            bar=top;
            state=active;
            root=new Control{Name="AstraFinisherControl",Visible=false,MouseFilter=Control.MouseFilterEnum.Ignore};
            toggle=FinisherSpeedPicker.MakeButton("SpeedToggle",22,true);
            toggle.Size=new(158,48);
            root.AddChild(toggle);
            picker=new FinisherSpeedPicker(root,true,Close);
            picker.Root.Hide();
            toggle.Draw+=DrawArrow;
            toggle.MouseEntered+=toggle.QueueRedraw;
            toggle.MouseExited+=toggle.QueueRedraw;
            toggle.Pressed+=Toggle;
            root.TreeEntered+=Attach;
            root.TreeExiting+=Detach;
            bar.AddChild(root);
        }

        void Attach()
        {
            if(attached)return;
            attached=true;
            timerArea=bar.RightContainer.GetNodeOrNull<Control>("TimerContainer");
            saveArea=bar.RightContainer.GetNodeOrNull<Control>("SaveIndicator");
            modifiers=bar.LeftContainer.GetNodeOrNull<Control>("Modifiers");
            blitz=bar.GetNodeOrNull<Control>("BlitzMap/BlitzMapContainer");
            // The timer and the save notification can change during this
            // frame's tweens. Measure them after those updates, before drawing.
            RenderingServer.FramePreDraw+=Step;
            AstraSettings.Changed+=Refresh;
            Refresh();
        }

        void Detach()
        {
            if(!attached)return;
            attached=false;
            RenderingServer.FramePreDraw-=Step;
            AstraSettings.Changed-=Refresh;
            lastBounds=null;
            expanded=false;
            picker.Root.Hide();
            root.Hide();
        }

        void Refresh()
        {
            if(!attached)return;
            bool zh=FinisherSpeedPicker.Zh;
            picker.Refresh();
            string current=FinisherSpeedPicker.Format(AstraSettings.Current.KillShowSpeedPct);
            toggle.AddThemeFontSizeOverride("font_size",shortLabel?18:zh?22:20);
            toggle.Text=shortLabel ? current : expanded ? (zh?"斩杀速度":"Finisher") : (zh?"斩杀  ":"Finisher  ")+current;
            toggle.TooltipText=shortLabel&&!expanded?(zh?"斩杀速度":"Finisher speed"):"";
            toggle.QueueRedraw();
        }

        void DrawArrow()
        {
            var p=new Vector2(16,toggle.Size.Y*.5f);
            float d=expanded?1:-1;
            var c=new Color(toggle.IsHovered()||expanded?"ffdf98":"b99866");
            toggle.DrawPolyline([p+new Vector2(-d*3,-6),p+new Vector2(d*3,0),p+new Vector2(-d*3,6)],c,2,true);
        }
        void Toggle()
        {
            if(expanded){Close();return;}
            if(!root.IsVisibleInTree()||!CanShow())return;
            expanded=true;
            Refresh();
            Layout();
            picker.Root.Visible=root.Visible;
        }
        void Close()
        {
            if(!expanded)return;
            expanded=false;
            picker.Root.Hide();
            if(toggle.HasFocus())toggle.ReleaseFocus();
            Refresh();
        }
        internal bool ConsumeCancel(InputEvent e)
        {
            if(!attached||!expanded||!root.IsVisibleInTree()||!e.IsPressed()||e.IsEcho())return false;
            if(e is InputEventKey { Keycode:Key.Escape } || e.IsActionPressed("ui_cancel")){
                Close();
                bar.GetViewport().SetInputAsHandled();
                return true;
            }
            if(e is InputEventMouseButton or InputEventScreenTouch){
                var where=e is InputEventMouseButton click?click.Position:((InputEventScreenTouch)e).Position;
                if(!toggle.GetGlobalRect().HasPoint(where)&&!picker.Root.GetGlobalRect().HasPoint(where))Close();
            }
            return false;
        }

        bool CanShow()
        {
            if(!AstraSettings.Current.EnableKillShow||state.IsGameOver||AstraKillShowPatch.IsTakeoverActive||
               !bar.IsVisibleInTree()||!bar.Map.IsVisibleInTree()||root.GetTree().Paused)return false;
            var ui=NRun.Instance?.GlobalUi;
            if(ui==null||ui.TopBar!=bar||ui.Overlays?.ScreenCount>0||
               ui.CapstoneContainer?.InUse==true||NModalContainer.Instance?.OpenModal!=null)return false;
            if(NTargetManager.Instance?.IsInSelection==true||NPlayerHand.Instance is {InCardPlay:true} or {IsInCardSelection:true})return false;
            return RunManager.Instance.IsSingleplayerOrFakeMultiplayer && SaveManager.Instance.PrefsSave.FastMode!=FastModeType.Instant;
        }

        void Step()
        {
            if(!attached||!GodotObject.IsInstanceValid(bar)||bar.IsQueuedForDeletion())return;
            try{
                if(!CanShow()){
                    Close();
                    if(root.Visible)root.Hide();
                    return;
                }
                Layout();
            }catch(Exception ex){
                root.Hide();
                Detach();
                GD.PrintErr("[AstraRegent] Finisher control disabled for this run: "+ex.Message);
            }
        }

        static bool Visible(Control? control) =>
            GodotObject.IsInstanceValid(control) && control!.IsVisibleInTree();

        void Layout()
        {
            Vector2 origin=bar.GlobalPosition;
            Rect2 map=bar.Map.GetGlobalRect();
            float left=bar.RoomIconsContainer.GetGlobalRect().End.X-origin.X+14;
            float right=map.Position.X-origin.X-40;
            if(Visible(modifiers)) left=Math.Max(left,modifiers!.GetGlobalRect().End.X-origin.X+12);
            if(Visible(timerArea) && timerArea!.Modulate.A>.001f)
                right=Math.Min(right,timerArea.GetGlobalRect().Position.X-origin.X-12);
            if(Visible(saveArea) && saveArea!.Modulate.A>.001f)
                right=Math.Min(right,saveArea.GetGlobalRect().Position.X-origin.X-12);
            float gap=right-left;
            if(gap<95 || (Visible(blitz) && blitz!.Size.X>=80)){
                Close();
                if(root.Visible)root.Hide();
                return;
            }
            bool zh=FinisherSpeedPicker.Zh;
            float mid=map.GetCenter().Y-origin.Y;
            if(root.Visible && lastBounds==(left,right,mid,zh))return;
            bool languageChanged=lastBounds?.zh!=zh;
            lastBounds=(left,right,mid,zh);
            float normal=zh?158:180;
            bool narrow=gap<normal;
            if(narrow!=shortLabel||languageChanged){shortLabel=narrow;Refresh();}
            float width=narrow?94:normal;
            root.Size=toggle.Size=new Vector2(width,48);
            root.Position=new Vector2(right-width,mid-24).Round();
            picker.Root.Position=gap>=width+326 ? new Vector2(-326,-3) : new Vector2(width-316,61);
            if(!root.Visible)root.Show();
        }
    }
}

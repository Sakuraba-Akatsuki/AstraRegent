using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Runs;

namespace AstraRegent;

// The wardrobe and combat effects menu share one speed preference. The
// finisher reads it when it starts, so changing it never seeks a playing film.
internal sealed partial class FinisherSpeedPicker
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
        if(small||stackRates)return;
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

// Keep the run-scoped texture lifecycle independent of any HUD controls.
[HarmonyPatch(typeof(NTopBar),nameof(NTopBar.Initialize))]
internal static class RunTextureBinding
{
    [HarmonyPostfix]
    static void Bind(NTopBar __instance, IRunState __0)=>RunTextures.Bind(__instance,__0);
}

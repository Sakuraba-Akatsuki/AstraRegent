using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.Dread;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
namespace AstraRegent;
internal static partial class MoonInterface
{
    static void DreadPage(Lease skin){
        if(skin.Host is not NDreadScreen n)return;
        if(n.GetNodeOrNull<Control>("CharSelectButtons") is {} rail){
            InstallCameoMotion(skin,rail);
            skin.Layer(rail,(c,s)=>{
                if(rail.GetNodeOrNull<Control>("ButtonContainer") is not {} block||block.Size.X<20)return;
                Box(c,block.GetRect().GrowIndividual(17,7,17,10),Col("100e1dea"),Col("db887ea8"),25);
            });
        }
        // Respect the vanilla desaturation, streak counter, rotating hint,
        // multiplayer labels and construction warning. Draw behind the controls.
        var native=n.GetNodeOrNull<Control>("SubViewportContainer");
        if(native==null)return;
        var veil=skin.Layer(n,(c,s)=>{},false,false)!;
        veil.Name="AstraDreadVeil";
        n.MoveChild(veil,Math.Min(native.GetIndex()+1,n.GetChildCount()-1));
        var emblem=skin.Layer(veil,(c,s)=>{
            c.DrawTextureRect(Texture("eclipse-gate"),new Rect2(Vector2.Zero,s),false);
        },false,false)!;
        emblem.Name="AstraBlackSun";
        emblem.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.TopLeft);
        emblem.Position=new Vector2(97,94);emblem.Size=new Vector2(482,964);
        emblem.Material=new ShaderMaterial{Shader=new Shader{Code="""
          shader_type canvas_item;
          render_mode unshaded;
          void fragment() {
              vec2 p=(UV-vec2(0.50,0.365))*vec2(1.,2.);
              float edge=1.-smoothstep(0.36,0.501,length(p));
              float corona=1.-smoothstep(.32,.49,length(p-vec2(0.,-.045)));
              COLOR.a*=edge;
              COLOR.rgb*=vec3(0.86,0.90,1.0)*(0.73+0.27*corona);
          }
          """}};
        emblem.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
        var remote=n.GetNodeOrNull<Control>("RemotePlayerContainer");
        var ember=Col("ff8e79");var mist=Col("b4bde5");
        ulong seat=0;
        float change=Clock;
        Animated(skin,veil,(c,s,t)=>{
            bool compact=remote!=null&&Live(remote)&&remote.IsVisibleInTree();
            emblem.Visible=!compact;
            if(compact)return;
            var center=new Vector2(338,449);
            var eye=new Vector2(338,505);
            var row=n.GetNodeOrNull<Control>("CharSelectButtons/ButtonContainer");
            if(row!=null)foreach(var child in row.GetChildren()){
                if(child is not NCharacterSelectButton b||!b.IsSelected)continue;
                ulong id=b.GetInstanceId();
                if(id!=seat){seat=id;change=t;}
                break;
            }
            float k=Mathf.Clamp((t-change)/.82f,0,1);
            float ring=Soft?0:MathF.Sin(k*Mathf.Pi);
            c.SetMeta("ui18_dread",k);
            float pulse=Soft?.5f:Wave(t*1.6f);
            Compass(c,center,238+7*ring,.49f+.30f*ring,.06f*t);
            Ellipse(c,center,new Vector2(307,108),-.58f,Alpha(ember,.31f+.26f*ring));
            Ellipse(c,center,new Vector2(306,111),-.58f,Alpha(mist,.25f),1);
            for(int j=0;j<2;j++){
                var u=Vector2.FromAngle(t*.29f+j*Mathf.Pi);
                var p=center+(u*new Vector2(307,108)).Rotated(-.58f);
                Fire(c,p,26,ember,.85f);
            }
            if(ring>0){
                c.DrawArc(center,223+55*k,-1.22f,1.92f,90,Alpha(ember,.72f*ring),1.9f,true);
                c.DrawArc(center,223+55*k,2.04f,4.92f,90,Alpha(Ice,.38f*ring),1.9f,true);
            }
            Light(c,eye,51+32*ring,Col("3ceffe"),.12f+.17f*pulse+.33f*ring);
            Fire(c,eye,22+12*pulse+43*ring,Ice,.73f);
            if(!Soft)FineGrain(c,center,32,6.3f,444,ember,t);
            var title=center+new Vector2(0,273);
            Tracery(c,title,182,100,27,ember);
            Print(c,title,Zh?"恐  惧":"D R E A D",Zh?50:33,195,Col("ffe1c7"),!Zh);
            if(Zh)Print(c,title+new Vector2(0,49),"D  R  E  A  D",21,209,Col("ebae9b"),true);
        },false,40);
        if(n.GetNodeOrNull<Control>("RotatingTickbox") is {} tick){
            if(Zh&&tick.GetNodeOrNull<RichTextLabel>("Container/RotatingExplanation") is {} explanation&&
                explanation.GetParsedText().Trim().Equals("Begin Rotating Streak",StringComparison.OrdinalIgnoreCase)){
                var original=explanation.Text;
                var translated=original.Replace("Begin Rotating Streak","开始轮换连胜",StringComparison.OrdinalIgnoreCase);
                explanation.Text=translated;
                skin.Retain(()=>{if(GodotObject.IsInstanceValid(explanation)&&explanation.Text==translated)explanation.Text=original;});
            }
            skin.Layer(tick,(c,s)=>{
                Box(c,new Rect2(Vector2.Zero,s).GrowIndividual(17,0,17,1),Col("0b101fdd"),Col("987872aa"),18);
            });
        }
    }
}

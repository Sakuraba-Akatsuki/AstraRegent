using Godot;
using MegaCrit.Sts2.Core.ControllerInput;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.GodotExtensions;

namespace AstraRegent;

internal static partial class MoonInterface
{
    static Shader? hingeMetal;

    static bool SettingsNavigation(Control n){
        for(var p=n.GetParent();p!=null;p=p.GetParent())
            if(p.GetType().Name is "NPauseMenu" or "NSettingsScreen" or "NSettingsPanel")return true;
        return false;
    }
    static Shader? HingeFinish(){
        if(!GodotObject.IsInstanceValid(hingeMetal)){
            var metal=new Shader{Code=HingeShader};
            using var uniforms=metal.GetShaderUniformList(false);
            if(uniforms.Count<4){metal.Dispose();return null;}
            hingeMetal=metal;
        }
        return hingeMetal;
    }
    static void Nav(Lease skin){
        if(tree==null||skin.Host is not NClickableControl button||
           button is not (NBackButton or NConfirmButton))return;
        var face=button.GetNodeOrNull<TextureRect>("Image");
        var icon=face?.GetNodeOrNull<TextureRect>("Icon");
        var rim=button.GetNodeOrNull<TextureRect>("Outline");
        var shade=button.GetNodeOrNull<TextureRect>("Shadow");
        if(face==null||icon==null||rim==null||shade==null)return;
        // Other mods can use the same native class with a different symbol.
        // Only replace the four original textures of the matching assembly.
        static bool Stock(TextureRect part,string name){
            var path=part.Texture?.ResourcePath;
            return path!=null&&path.StartsWith("res://images/atlases/",StringComparison.Ordinal)
                &&path.EndsWith("/"+name+".tres",StringComparison.Ordinal);
        }
        bool confirm=button is NConfirmButton;
        string family=confirm?"confirm_button":"back_button";
        if(!Stock(face,family)||!Stock(rim,family+"_outline")||!Stock(shade,family))return;
        string kind=confirm?(Stock(icon,"confirm_button_tick")?"confirm":"")
            :Stock(icon,"back_button_arrow")?"back":Stock(icon,"back_button_x")?"cancel":"";
        if(kind=="")return;

        if(HingeFinish()==null)return;
        var layer=skin.Layer(face,(c,s)=>c.DrawRect(new Rect2(Vector2.Zero,s),Colors.White),false,true)!;
        layer.Name="AstraHinge";
        layer.FocusMode=Control.FocusModeEnum.None;
        layer.SetMeta("ui19_kind",kind);
        var grip=new Hinge(skin,tree,button,layer,face,icon,rim,shade,kind,hingeMetal!);
        skin.Retain(grip.Stop);
        grip.Attach();
    }

    // Only the Image branch is painted. Native position, scale, alpha, hotkeys,
    // navigation neighbours and the controller glyph stay with the original UI.
    sealed class Hinge
    {
        readonly Lease lease;
        readonly SceneTree clock;
        readonly NClickableControl button;
        readonly Control layer;
        readonly TextureRect image,icon;
        readonly ShaderMaterial finish;
        readonly (TextureRect item,Texture2D original,Color old,Color mask)[] pieces;
        readonly int mark;
        bool stopped,watching,over,held,pad;
        float hover,press;
        Vector2 cursor,reflected;
        ulong last;
        public Hinge(Lease owner,SceneTree source,NClickableControl host,Control ink,TextureRect face,
            TextureRect sign,TextureRect border,TextureRect shadow,string kind,Shader shader){
            lease=owner;clock=source;button=host;layer=ink;image=face;icon=sign;
            mark=kind=="back"?0:kind=="confirm"?1:2;
            pieces=new[]{face,sign,border,shadow}.Select(part=>
                (part,part.Texture,part.SelfModulate,Alpha(part.SelfModulate,0))).ToArray();
            finish=new ShaderMaterial{Shader=shader};
            layer.Material=finish;
        }
        public void Attach(){
            var target=button.GetViewport().GuiGetHoveredControl();
            pad=NControllerManager.Instance?.IsUsingDirectionalNavigation==true;
            over=pad?button.HasFocus():target!=null&&(target==button||button.IsAncestorOf(target));
            Push();
            button.MouseEntered+=Enter;
            button.MouseExited+=Leave;
            button.Focused+=Focus;
            button.Unfocused+=Blur;
            button.MousePressed+=Down;
            button.MouseReleased+=Up;
            button.Released+=Released;
            button.GuiInput+=Read;
            image.VisibilityChanged+=Visibility;
            image.ItemRectChanged+=Wake;
            button.ItemRectChanged+=Wake;
            icon.ItemRectChanged+=Wake;
            foreach(var p in pieces){
                // Do not hide the parent tree. Pads and prompts often sit under Image.
                p.item.SelfModulate=p.mask;
                p.item.Draw+=CheckSource;
            }
            Wake();
        }
        void CheckSource(){
            if(stopped||!lease.Active)return;
            foreach(var p in pieces)if(!GodotObject.IsInstanceValid(p.item)||p.item.Texture!=p.original){
                Stop();return;
            }
        }
        public void Stop(){
            if(stopped)return;
            stopped=true;Sleep();
            if(GodotObject.IsInstanceValid(button)){
                button.MouseEntered-=Enter;
                button.MouseExited-=Leave;
                button.Focused-=Focus;
                button.Unfocused-=Blur;
                button.MousePressed-=Down;
                button.MouseReleased-=Up;
                button.Released-=Released;
                button.GuiInput-=Read;
                button.ItemRectChanged-=Wake;
            }
            if(GodotObject.IsInstanceValid(image)){
                image.VisibilityChanged-=Visibility;
                image.ItemRectChanged-=Wake;
            }
            if(GodotObject.IsInstanceValid(icon))icon.ItemRectChanged-=Wake;
            foreach(var p in pieces){
                if(!GodotObject.IsInstanceValid(p.item))continue;
                p.item.Draw-=CheckSource;
                if(p.item.SelfModulate==p.mask)p.item.SelfModulate=p.old;
            }
            if(GodotObject.IsInstanceValid(layer)){
                layer.Hide();
                if(layer.Material==finish)layer.Material=null;
            }
            finish.Dispose();
        }
        void Enter(){pad=false;over=true;Wake();}
        void Leave(){if(!pad){over=false;held=false;}Wake();}
        void Focus(NClickableControl _){
            pad=NControllerManager.Instance?.IsUsingDirectionalNavigation==true;
            over=true;if(pad)cursor=Vector2.Zero;Wake();
        }
        void Blur(NClickableControl _){over=held=false;Wake();}
        void Down(InputEvent ev){
            if(ev is InputEventMouseButton {ButtonIndex:MouseButton.Left}&&button.IsEnabled){
                held=true;over=true;Wake();
            }
        }
        void Up(InputEvent ev){if(ev is InputEventMouseButton {ButtonIndex:MouseButton.Left}){held=false;Wake();}}
        void Released(NClickableControl _){held=false;Wake();}
        void Read(InputEvent ev){
            if(ev is InputEventMouseMotion move){
                var size=button.Size;
                if(size.X<1||size.Y<1)return;
                pad=false;
                cursor=(move.Position/size*2-Vector2.One).Clamp(-Vector2.One,Vector2.One);
                over=new Rect2(Vector2.Zero,size).HasPoint(move.Position);
                if(!over)held=false;
                Wake();
            }else if(button.HasFocus()&&button.IsEnabled){
                // Match NClickableControl's action map, including rebinding.
                if(ev.IsActionPressed(MegaInput.select))held=true;
                else if(ev.IsActionReleased(MegaInput.select))held=false;
                else return;
                pad=true;over=true;cursor=Vector2.Zero;Wake();
            }
        }
        void Visibility(){
            if(stopped||!lease.Active)return;
            if(image.IsVisibleInTree()){Wake();return;}
            Sleep();held=over=false;hover=press=0;cursor=reflected=Vector2.Zero;
            if(Live(layer)&&Live(icon))Push();
        }
        void Wake(){
            if(stopped||watching||!lease.Active||!Live(layer)||!layer.IsVisibleInTree())return;
            last=0;watching=true;clock.ProcessFrame+=Tick;
        }
        void Sleep(){
            if(!watching)return;
            watching=false;
            if(GodotObject.IsInstanceValid(clock))clock.ProcessFrame-=Tick;
        }
        static float Slide(float a,float b,float k){
            float h=Mathf.Lerp(a,b,k);
            return Math.Abs(h-b)<.0025f?b:h;
        }
        void Tick(){
            if(stopped||!lease.Active||!Live(button)||!Live(layer)||!Live(icon)||!layer.IsVisibleInTree()){
                Sleep();return;
            }
            var now=Time.GetTicksUsec();
            bool quiet=Soft;
            if(last>0&&now-last<(quiet?30000UL:11000UL))return;
            float dt=last==0?1/60f:Math.Min(.081f,(now-last)*.000001f);
            last=now;
            if(!button.IsEnabled)held=over=false;
            float light=over?1f:0f,depth=over&&held?1f:0f;
            var point=over&&!quiet&&!pad?cursor:Vector2.Zero;
            hover=Slide(hover,light,1-MathF.Exp(-dt*(over?17:14)));
            press=Slide(press,depth,1-MathF.Exp(-dt*(held?33:24)));
            float w=1-MathF.Exp(-dt*18);
            reflected=new(Slide(reflected.X,point.X,w),Slide(reflected.Y,point.Y,w));
            Push();
            if(hover==light&&press==depth&&reflected==point)Sleep();
        }
        void Push(){
            var at=icon.GetTransform()*(icon.Size*.5f);
            if(at.X<1||at.Y<1)at=image.Size*new Vector2(.478f,.453f);
            finish.SetShaderParameter("socket_pose",new Vector4(at.X,at.Y,mark==1?-1:1,mark));
            finish.SetShaderParameter("state_mix",new Vector4(hover,press,button.IsEnabled?1:0,Soft?1:0));
            finish.SetShaderParameter("gaze",reflected);
            layer.SetMeta("ui19_hover",hover);
            layer.SetMeta("ui19_press",press);
        }
    }
}

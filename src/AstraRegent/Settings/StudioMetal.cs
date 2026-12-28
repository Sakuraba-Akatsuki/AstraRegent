using Godot;
using Button=Godot.Button;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class SettingsRoom
    {
        // Retain the existing input objects and their focus order. Only the
        // enamel, yoke, contact shadow and metal inlay are mounted here.
        sealed class Inset(Button owner,ShaderMaterial finish,bool wide){
            public readonly Button Host=owner;
            public Vector2 Offset;
            float hover,press;
            Vector2 reflection;
            public void Step(bool keyboard,float dt){
                bool over=!Host.Disabled&&(keyboard?Host.HasFocus():Host.IsHovered());
                bool down=over&&Host.ButtonPressed;
                var target=over&&!keyboard&&!Soft?(Host.GetLocalMousePosition()/Host.Size-Vector2.One*.5f)*1.6f:Vector2.Zero;
                float mix=Soft?1:1-Mathf.Exp(-dt*19);
                float h=Mathf.Lerp(hover,over?1:0,mix);
                float p=Mathf.Lerp(press,down?1:0,Soft?1:1-Mathf.Exp(-dt*36));
                if(Math.Abs(h-(over?1:0))<.003f)h=over?1:0;
                if(Math.Abs(p-(down?1:0))<.003f)p=down?1:0;
                var r=reflection.Lerp(target,mix);
                if(r.DistanceSquaredTo(target)<.00001f)r=target;
                if(hover==h&&press==p&&reflection==r)return;
                hover=h;press=p;reflection=r;
                finish.SetShaderParameter("state_mix",new Vector4(h,p,Host.Disabled?0:1,Soft?1:0));
                finish.SetShaderParameter("gaze",r);
                if(wide){
                    float lift=h*(Soft?.69f:1);
                    Offset=new Vector2((8*lift-5.6f*p)*.37f,4.5f*p-1.8f*lift)*.65f;
                    Host.QueueRedraw();
                }
            }
        }
        readonly List<Inset> metals=new();
        ulong metalClock;
        void AnimateMetal(ulong now){
            float dt=metalClock==0?.016f:Math.Min(.08f,(now-metalClock)*.001f);
            metalClock=now;
            foreach(var metal in metals)
                if(metal.Host.IsVisibleInTree())metal.Step(keyboard,dt);
        }
        static ColorRect? Enamel(Button b,Vector2 center,Vector2 size,int form,bool behind){
            if(HingeFinish() is not {} shader)return null;
            bool wide=form==0;
            var finish=new ShaderMaterial{Shader=shader};
            float scale=wide?.65f:size.Y/124;
            float offset=wide?-86/scale:0;
            finish.SetShaderParameter("socket_pose",new Vector4(size.X*.5f,size.Y*.5f-1.6f,1,form));
            finish.SetShaderParameter("mount_fit",new Vector4(scale,size.X*.5f/scale-18,offset,wide?1:2));
            finish.SetShaderParameter("state_mix",new Vector4(0,0,1,Soft?1:0));
            var metal=new ColorRect{Name="AstraHinge",Position=center-size*.5f,Size=size,Material=finish,
                MouseFilter=Control.MouseFilterEnum.Ignore,FocusMode=Control.FocusModeEnum.None,
                ShowBehindParent=behind};
            metal.SetMeta("ui19_kind",wide?"back":form==2?"cancel":"confirm");
            b.AddChild(metal);
            return metal;
        }
        Inset? FitButton(Button b,int form){
            if(Enamel(b,b.Size*.5f,b.Size,form,true) is not {} metal)return null;
            var inset=new Inset(b,(ShaderMaterial)metal.Material,form==0);
            metals.Add(inset);
            return inset;
        }
    }
}

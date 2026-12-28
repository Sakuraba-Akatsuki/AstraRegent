using Godot;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Screens.Dread;
namespace AstraRegent;

internal static partial class MoonInterface
{
    // One clock per visible rail. The same button scene also appears on the
    // Dread screen. Never infer a character, slot count or lock from its index.
    static readonly Dictionary<NCharacterSelectButton,CourtCameo> courtFaces=new();

    static void InstallCameoMotion(Lease owner,Control rail){
        if(tree==null)return;
        var orbit=new CourtOrbit(owner,rail,tree);
        owner.Retain(orbit.Stop);
    }

    sealed class CourtCameo
    {
        public readonly NCharacterSelectButton Button;
        readonly Control plate,crown;
        readonly Control? art;
        float raised,velocity,chosen,choiceSpeed,lift;
        float baseY,writtenY;
        bool displaced,started,locked,remote,pendant;
        ulong glintTime;

        public CourtCameo(Lease skin,NCharacterSelectButton button){
            Button=button;
            art=button.GetNodeOrNull<Control>("MarginContainer");
            plate=skin.Layer(button,DrawPlate)!;
            crown=skin.Layer(button,DrawCrown,false,false)!;
            crown.Name="AstraCameoCrown";
            locked=button.IsLocked;
            plate.SetMeta("ui18_lift",0f);
        }
        // Exact critically damped step. A reversal keeps its velocity, even if
        // a pointer crosses several buttons between two rendered frames.
        static void Ease(ref float x,ref float v,float target,float speed,float dt){
            float error=x-target, decay=MathF.Exp(-speed*dt);
            float d=(v+speed*error)*dt;
            v=(v-speed*d)*decay;
            x=target+(error+d)*decay;
            if(Math.Abs(x-target)<.001f&&Math.Abs(v)<.05f){x=target;v=0;}
        }
        // MarginContainer contains the real mask, portrait, shadow, and the
        // game's selection outlines. Leave the NButton, focus rect, multiplayer
        // badges and its parent Container exactly where the game put them.
        void Place(float height){
            if(!Live(art))return;
            var pos=art!.Position;
            if(!displaced||Math.Abs(pos.Y-writtenY)>.02f)baseY=pos.Y;
            float y=baseY-height;
            if(pos.Y!=y){
                art.Position=new(pos.X,y);
                writtenY=art.Position.Y;
            }else writtenY=pos.Y;
            displaced=height>0;
        }
        public void Reset(){
            if(!started&&!displaced)return;
            if(displaced&&GodotObject.IsInstanceValid(art)&&Math.Abs(art!.Position.Y-writtenY)<.02f)
                art.Position=new(art.Position.X,baseY);
            displaced=started=false;
            raised=chosen=velocity=choiceSpeed=lift=0;
            if(Live(plate)){plate.SetMeta("ui18_lift",0f);plate.QueueRedraw();}
            if(Live(crown))crown.QueueRedraw();
        }
        public void Step(Control? cursor,float dt,ulong now,bool soft,bool below){
            var n=Button;
            var isLocked=n.IsLocked;
            var isRemote=n.RemoteSelectedPlayers?.Count>0;
            bool selected=n.IsSelected&&!isLocked;
            bool over=!isLocked&&(n.IsEnabled||selected)&&cursor!=null&&(cursor==n||n.IsAncestorOf(cursor));
            float oldRaise=raised,oldChosen=chosen;
            Ease(ref raised,ref velocity,over?1:0,over?30:23,dt);
            Ease(ref chosen,ref choiceSpeed,selected?1:0,selected?23:19,dt);
            if(isLocked)raised=chosen=velocity=choiceSpeed=0;
            bool changed=!started||pendant!=below||locked!=isLocked||remote!=isRemote||raised!=oldRaise||chosen!=oldChosen;
            pendant=below;locked=isLocked;remote=isRemote;started=true;
            float travel=soft?10:17;
            float desired=Live(art)?(travel*raised+4*chosen)*(remote?.50f:1):0;
            if(desired!=lift||displaced){
                Place(desired);
                if(lift!=desired)plate.SetMeta("ui18_lift",desired);
                lift=desired;
            }
            if(changed)plate.QueueRedraw();
            if(changed||(!soft&&chosen+raised>.01f&&now-glintTime>=44)){
                glintTime=now;crown.QueueRedraw();
            }
        }
        public Vector2 Crest(Transform2D local){
            var p=new Vector2(Button.Size.X*.5f,pendant?Button.Size.Y+18:-14-lift);
            return local*(Button.GetGlobalTransformWithCanvas()*p);
        }
        void DrawPlate(Control c,Vector2 size){
            float light=Math.Max(chosen,raised);
            var edge=Brass.Lerp(Ice,raised).Lerp(Bright,chosen);
            var fill=Col("191936").Lerp(Col("576383"),raised).Lerp(Col("c2a36e"),chosen);
            var shape=new Rect2(2,3-lift,size.X-4,size.Y-6);
            if(lift>1){
                Box(c,new Rect2(4,6,size.X-8,size.Y-11),Alpha(Ink,.75f),Alpha(Brass,.28f),11);
                Light(c,shape.GetCenter(),size.X*1.15f,edge,.21f*light);
            }
            Box(c,shape,fill,locked?Alpha(Brass,.45f):edge,12);
        }
        void DrawCrown(Control c,Vector2 s){
            float open=Math.Max(raised,chosen);
            if(open<.01f||locked)return;
            // Rotation and ascension leave very little space above the rail.
            // Hang the jewel from the stationary socket, even during a lift.
            var p=new Vector2(s.X*.5f,pendant?s.Y+3:-lift-3);
            float x=Math.Min(s.X*.33f,32);
            float span=x*(.54f+open*.46f);
            var hue=Ice.Lerp(Gold,chosen);
            var metal=Alpha(hue,open);
            var high=Alpha(Milk,open*.92f);
            var pin=p+new Vector2(0,(pendant?15:-14)*open);
            Light(c,p,pendant?42:57,hue,.33f*open);
            foreach(int side in new[]{-1,1}){
                Vector2 P(float a,float h)=>p+new Vector2(side*a*span,h*open*(pendant?-1:1));
                var root=P(.66f,0);var tip=P(1,pendant?-4:-18);var fold=P(.34f,pendant?-16:-9);
                c.DrawColoredPolygon(new[]{root,tip,fold},Alpha(Ink,open*.89f));
                c.DrawLine(root,tip,metal,1.7f,true);
                c.DrawLine(tip,fold,high,1.5f,true);
                c.DrawLine(fold,P(0,-27),metal,1.7f,true);
                c.DrawLine(root,P(0,-2),metal,1.5f,true);
                c.DrawLine(fold,P(.55f,-3),Alpha(hue,.58f*open),1.2f,true);
                Fire(c,tip,8,hue,.64f*open);
                if(raised>.02f){
                    var at=new Vector2(p.X+side*(s.X/2-2),12-lift+(s.Y-34)*(1-raised));
                    c.DrawLine(at,at+Vector2.Down*13,Alpha(Pearl,raised*.91f),1.6f,true);
                    Fire(c,at,15,Milk,.87f*raised);
                }
            }
            HaloMark(c,pin,12*open,high,Mathf.Pi/2);
            Fire(c,pin,16+5*Wave(Clock*3),Milk,.96f*open);
            if(chosen>.01f&&!remote&&!pendant)Star(c,p.X,s.Y-lift+4,8,Alpha(Gold,chosen));
        }
    }

    sealed partial class CourtOrbit
    {
        readonly Lease lease;
        readonly Control rail,layer;
        readonly SceneTree source;
        readonly Control? info;
        readonly Control? ascension;
        bool below;
        readonly Vector2[] ribbon=new Vector2[22];
        CourtCameo? target;
        Vector2 origin,other,destination,head;
        float time=1,height;
        int serial;
        ulong last,begin;
        bool first,shown,stopped,quiet;
        public CourtOrbit(Lease owner,Control buttons,SceneTree clock){
            lease=owner;rail=buttons;source=clock;ascension=owner.Host.GetNodeOrNull<Control>("AscensionPanel");
            transit=InstallTransit(owner);
            layer=owner.Layer(owner.Host,Draw,false,false)!;
            layer.Name="AstraSelectionOrbit";
            layer.SetMeta("ui18_selection",0);
            layer.SetMeta("ui18_phase",1f);
            if(owner.Host is NCharacterSelectScreen)
                info=owner.Host.GetNodeOrNull<Control>("InfoPanel/NinePatchRect");
            source.ProcessFrame+=Update;
        }
        public void Stop(){
            if(stopped)return;
            stopped=true;
            source.ProcessFrame-=Update;
            Leave();
        }
        void Leave(){
            if(!shown)return;
            shown=false;target=null;last=0;time=1;
            if(Live(rail))foreach(var (n,f) in courtFaces)
                if(Live(n)&&rail.IsAncestorOf(n))f.Reset();
            if(Live(layer)){layer.SetMeta("ui18_phase",1f);layer.QueueRedraw();if(Live(transit))transit!.QueueRedraw();}
        }
        void Update(){
            if(stopped||!lease.Active)return;
            try{
                if(!Live(rail)||!Live(layer)||!rail.IsVisibleInTree()||!layer.IsVisibleInTree()){
                    Leave();return;
                }
                below=lease.Host is NDreadScreen||(Live(ascension)&&ascension!.IsVisibleInTree());
                var now=Time.GetTicksMsec();
                if(last!=0&&now-last<(Soft?31UL:12UL))return;
                float dt=last==0?1/60f:Math.Min(.08f,(now-last)*.001f);
                last=now;shown=true;
                Step(now,dt);
            }catch(Exception e){
                Stop();GD.Print("UI56 ERROR portrait motion "+e.Message);
            }
        }
        void Step(ulong now,float dt){
            var viewport=rail.GetViewport();
            var cursor=NControllerManager.Instance?.IsUsingDirectionalNavigation==true
                ?viewport.GuiGetFocusOwner():viewport.GuiGetHoveredControl();
            var local=layer.GetGlobalTransformWithCanvas().AffineInverse();
            CourtCameo? selected=null;
            float min=float.PositiveInfinity,max=float.NegativeInfinity;
            var soft=Soft;
            foreach(var (n,f) in courtFaces){
                if(!Live(n)||!rail.IsAncestorOf(n))continue;
                if(!n.IsVisibleInTree()){f.Reset();continue;}
                f.Step(cursor,dt,now,soft,below);
                if(n.IsSelected&&!n.IsLocked)selected=f;
                var anchor=f.Crest(local);
                min=Math.Min(min,anchor.X);max=Math.Max(max,anchor.X);
            }
            if(selected==null){
                if(time<1){time=1;layer.SetMeta("ui18_phase",1f);layer.QueueRedraw();if(Live(transit))transit!.QueueRedraw();}
                return;
            }
            var next=selected.Crest(local);
            if(selected!=target){
                first=target==null||!Live(target.Button);
                // Interrupt at the moving star instead of stacking tweens or
                // drawing a stale character over the native background.
                origin=first?new(Math.Max(20,min-78),next.Y):time<.66f?head:destination;
                other=new(Math.Min(layer.Size.X-20,max+78),next.Y);
                target=selected;head=origin;time=0;begin=now;
                Attune(selected.Button);
                layer.SetMeta("ui18_selection",++serial);
            }
            destination=next;
            if(time>=1)return;
            quiet=soft;
            time=Math.Min(1,(now-begin)/(soft?580f:first?1020f:940f));
            var host=lease.Host;
            bool compact=host is not NCharacterSelectScreen||
                host.GetNodeOrNull<Control>("RemotePlayerContainer")?.IsVisibleInTree()==true||
                host.GetNodeOrNull<Control>("AstraWardrobe/Panel")?.IsVisibleInTree()==true;
            float gap=Math.Abs(destination.X-origin.X);
            height=below
                ?-Math.Min(16,Math.Max(0,layer.Size.Y-Math.Max(origin.Y,destination.Y)-21))
                :Math.Min(Math.Max(0,Math.Min(origin.Y,destination.Y)-18),Math.Min(compact?22:86,31+gap*.13f));
            head=Point(origin,Advance(time),height);
            layer.SetMeta("ui18_phase",time);layer.QueueRedraw();if(Live(transit))transit!.QueueRedraw();
        }
        static float Ease(float v){
            v=Math.Clamp(v,0,1);return v*v*(3-2*v);
        }
        static float Advance(float v)=>Ease(v/.66f);
        Vector2 Point(Vector2 start,float k,float arch)=>
            start.Lerp(destination,k)+Vector2.Up*(MathF.Sin(Mathf.Pi*k)*arch);
        void Draw(Control c,Vector2 _){
            if(!shown||stopped||time>=1||target==null)return;
            if(first)Trail(c,other,time-.055f,height*.76f,Ice,.71f);
            Trail(c,origin,time,height,Gold,1);
            if(time>.52f){
                float k=(time-.52f)/.48f;
                float amount=MathF.Sin(Mathf.Pi*k);
                var p=destination;
                var reach=11+44*Ease(k);
                Light(c,p,89,Gold,amount*.46f);
                foreach(int d in new[]{-1,1}){
                    var at=p+new Vector2(reach*d,(below?9:-12)*amount);
                    var inner=p+new Vector2(reach*d*.40f,below?2:-2);
                    c.DrawLine(inner,at,Alpha(Milk,amount*.91f),1.65f,true);
                    Fire(c,at,15,Gold,amount);
                }
            }
            if(!quiet&&Live(info)&&info!.IsVisibleInTree()&&
                lease.Host.GetNodeOrNull<Control>("RemotePlayerContainer")?.IsVisibleInTree()!=true&&
                lease.Host.GetNodeOrNull<Control>("AstraWardrobe/Panel")?.IsVisibleInTree()!=true)
                Instrument(c,info,time);
        }
        void Trail(Control c,Vector2 start,float clock,float arch,Color hue,float power){
            if(clock<=0||clock>=.86f)return;
            float at=Advance(clock);
            float tail=Ease((clock-.18f)/.67f);
            float alpha=power*Ease(clock/.10f)*(1-Ease((clock-.57f)/.29f));
            if(alpha<.004f||at-tail<.001f)return;
            var tip=Point(start,at,arch);
            for(int i=0;i<ribbon.Length;i++){
                float k=i/(float)(ribbon.Length-1);
                ribbon[i]=Point(start,Mathf.Lerp(tail,at,k),arch);
            }
            c.DrawPolyline(ribbon,Alpha(Ink,.38f*alpha),6.5f,true);
            c.DrawPolyline(ribbon,Alpha(hue,.93f*alpha),2.1f,true);
            if(!quiet){
                float bow=(below?-6:8)*MathF.Sin(Mathf.Pi*at);
                for(int i=1;i<ribbon.Length-1;i++)
                    ribbon[i].Y+=bow*MathF.Sin(Mathf.Pi*i/(ribbon.Length-1));
                c.DrawPolyline(ribbon,Alpha(Pearl,.67f*alpha),1.25f,true);
            }
            Light(c,tip,53,hue,alpha*.55f);
            Fire(c,tip,28,Milk,alpha);
            HaloMark(c,tip,12,Alpha(hue,alpha),Mathf.Pi/2);
        }
        // Unfold around the existing nameplate instrument. Its coordinates
        // follow the native InfoPanel tween, never a cached screen position.
        static void Instrument(Control c,Control panel,float v){
            if(v<=.06f)return;
            float k=(v-.06f)/.94f;
            float amount=MathF.Sin(Mathf.Pi*k);
            var local=c.GetGlobalTransformWithCanvas().AffineInverse()*panel.GetGlobalTransformWithCanvas();
            var p=local*new Vector2(panel.Size.X*.5f,-74);
            if(p.Y<58||panel.Size.X<80)return;
            float unfold=1-MathF.Pow(1-k,3);
            float radius=62+unfold*71;
            var span=new Vector2(radius,radius*.45f);
            var spin=(1-unfold)*.79f-.17f;
            Light(c,p,198,Ice,.33f*amount);
            foreach(int sign in new[]{-1,1}){
                float angle=sign*spin;
                var color=sign<0?Ice:Gold;
                Ellipse(c,p,span,angle,Alpha(color,amount*.92f),1.65f,0,Mathf.Tau,72);
                var sat=p+(Vector2.FromAngle(k*3.87f+(sign<0?Mathf.Pi:0))*span).Rotated(angle);
                Fire(c,sat,25,color,amount);
                HaloMark(c,sat,9,Alpha(Milk,amount),Mathf.Pi/2);
                var tip=p+new Vector2(sign*(69+207*unfold),0);
                var from=p+new Vector2(sign*(59+176*Ease((k-.23f)/.76f)),0);
                c.DrawLine(from,tip,Alpha(Milk,amount),2.3f,true);
                Light(c,tip,51,color,amount*.58f);
                Fire(c,tip,24,color,amount);
            }
        }
    }
}

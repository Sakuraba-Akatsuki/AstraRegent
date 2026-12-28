using Godot;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class ScopeSession{
        static float Sat(float v)=>Math.Clamp(v,0f,1f);
        static float Ramp(float a,float b,float t){var k=Sat((t-a)/(b-a));return k*k*(3-2*k);}
        static float Quint(float a,float b,float t){var x=Sat((t-a)/(b-a));return x*x*x*(x*(x*6-15)+10);}
        static Vector2 Aim(int i)=>new(i*Mathf.Tau/7f,Declination[i]);
        static float Sin(float v)=>MathF.Sin(v);
        static float Mix(float a,float b,float t)=>a+(b-a)*t;
        readonly record struct Pose(Vector2 Angle,Vector2 Center,float K,float Spin,float Twist,float Pitch,float Bend,float Lock){
            public static Pose Rest(int i,bool dread)=>new(Aim(i),dread?new(318,310):new(314,244),.49f,0,0,0,0,0);
        }
        Pose pose,from;
        float azimuth,roll,direction;
        bool covered;
        float seconds;
        Vector2 seatPoint;
        int latest=-1;
        ulong retainedAt;
        void RememberStage(){
            // The old background may already have been freed on this input frame. Keep a
            // short-lived crop of the previous game viewport, never the desktop or saves.
            if(prior!=null||Soft||custom||written==0||time<1.77f||inPanel||!Live(world))return;
            var vp=page.GetViewport();
            if(vp==null||Math.Abs(extent.X/extent.Y-16f/9f)>.002f)return;
            var texture=vp.GetTexture();
            if(texture==null||texture.GetWidth()<920)return;
            using var image=texture.GetImage();
            if(image==null||image.IsEmpty())return;
            var size=image.GetSize();
            var box=new Rect2I(size.X/4,0,size.X-size.X/4,size.Y);
            using var region=image.GetRegion(box);
            prior=ImageTexture.CreateFromImage(region);retainedAt=Time.GetTicksUsec();
            veil!.SetShaderParameter("prior",prior);
            veil.SetShaderParameter("use_prior",true);
        }
        void Begin(ulong token,int sign){
            initialImage=target>=Constellations.Length?1f:Ramp(1.335f,1.635f,chartAge);
            RememberStage();
            written=token;
            var now=Time.GetTicksUsec();
            from=pose;target=sign;
            azimuth=Mathf.Wrap(Aim(sign).X-from.Angle.X,-Mathf.Pi,Mathf.Pi);
            direction=azimuth<0?-1:1;
            roll=direction*(Math.Max(1,Mathf.RoundToInt(Math.Abs(azimuth)*7/Mathf.Tau))+1)*Mathf.Pi/2;
            start=now;jumps++;
            world!.SetMeta("lens_target",choice);
            world.SetMeta("lens_jumps",jumps);
            world.SetMeta("lens_start",(long)now);
            ink!.QueueRedraw();
            if(player!=null){
                if(!player.IsPlaying())player.Play();
                player.Paused=false;
            }
            covered=true;
        }
        ulong start;
        // Overlap the end of the engraving and the portrait exposure. Keep the
        // first turn and the return to rest at their authored speeds.
        const float OverlapDelay=.50f;
        float chartAge=4f,initialImage=1;
        bool HasPattern=>written!=0&&target>=0&&target<Constellations.Length;
        Pose Track(float t){
            float pan=Quint(.064f,.632f,t),turn=Sin(Mathf.Pi*Ramp(.035f,.618f,t));
            float ease=Ramp(0,.353f,t),close=Quint(1.568f,2.044f,time),settle=Sin(Mathf.Pi*Sat((time-1.94f)/.14f));
            float over=Sin(Mathf.Pi*Sat((t-.42f)/.281f))*.016f,carry=1-Ramp(0,.248f,t);
            float tilt=Math.Clamp((Declination[target]-from.Angle.Y)*.98f,-.5f,.5f);
            var at=new Vector2(from.Angle.X+azimuth*pan+direction*over+(Math.Abs(azimuth)<.08f?.295f*turn:0),
                               Mix(from.Angle.Y,Declination[target],pan)+.078f*turn);
            var home=multiplayer?RoomHome:custom?new Vector2(336,317):abyss?new Vector2(318,310):new Vector2(314,244);
            var large=multiplayer?RoomFocus:custom?new Vector2(463,328):abyss?new Vector2(464,454):new Vector2(530,374);
            var center=from.Center.Lerp(large,ease).Lerp(home,close)-new Vector2(settle*2,49*Sin(Mathf.Pi*close)+19*turn);
            float k=Mix(Mix(from.K,multiplayer?FocusScale:custom?.594f:abyss?.83f:1f,ease),multiplayer?RoomScale:custom?.41f:.49f,close)+.036f*turn-.009f*settle;
            return new(at,center,k,from.Spin+roll*Ramp(.025f,.617f,t)+direction*(3*over+close*Mathf.Pi*.5f),
                  direction*turn+from.Twist*carry,turn*(tilt*24-9)+from.Pitch*carry,turn,
                  Ramp(.508f,.674f,t)*(1-Ramp(.676f,.898f,t)));
        }
        void AdvanceBoard(){
            // Daily has no picker. Keep the game's daily character, ranking and countdown intact.
            if(extent!=page.Size){extent=page.Size;origin=(extent-design)*.5f;}
            brass!.Visible=motes!.Visible=ink!.Visible=hand!.Visible=false;
            if(player!=null&&player.GetVideoTexture() is {} frame&&frame.GetWidth()>4&&player.StreamPosition>.016&&cover!.Texture!=frame)cover.Texture=frame;
            veil!.SetShaderParameter("phase",new Vector4(3,0,0,2));
            veil.SetShaderParameter("frame_rect",new Vector4(extent.X,extent.Y,0,0));
            dimmer!.SetShaderParameter("dims",new Vector4(extent.X,extent.Y,.42f,2));
            world!.SetMeta("lens_video",cover!.Texture!=still);
            world.SetMeta("lens_world",true);
            world.SetMeta("lens_time",3f);
            world.SetMeta("lens_target","DAILY_FIXED");
            world.SetMeta("lens_zoom",0f);
        }
        void Advance(int idx){
            ulong now=Time.GetTicksUsec();
            seconds=(now-epoch)*.000001f;
            bool valid=written!=0&&idx>=0;
            chartAge=valid&&!Soft?Math.Min(4.2f,(now-start)*.000001f):4.2f;
            time=HasPattern?chartAge-OverlapDelay*Ramp(.20f,1.24f,chartAge):chartAge;
            if(valid)pose=Track(chartAge);
            float age=prior!=null?(now-retainedAt)*.000001f:1;
            if(age>.49f&&prior!=null){
                veil!.SetShaderParameter("use_prior",false);
                veil.SetShaderParameter("prior",default(Variant));prior=null;
            }
            bool panel=Ctrl("AstraWardrobe/Panel")?.IsVisibleInTree()==true;
            if(inPanel!=panel){inPanel=panel;ink!.QueueRedraw();}
            brass!.Visible=multiplayer||!inPanel;
            brass.Position=origin+pose.Center-new Vector2(400,400);
            brass.Scale=Vector2.One*pose.K;
            interior!.SetShaderParameter("direction",new Vector4(pose.Angle.X,pose.Angle.Y,chartAge,pose.Spin));
            interior.SetShaderParameter("optics",new Vector4(pose.Bend,pose.Twist,pose.Pitch,Soft?0:seconds));
            float reticle=Ramp(.02f,.31f,chartAge)*(1-Ramp(.46f,.71f,chartAge));
            interior.SetShaderParameter("pulse",new Vector4(pose.Lock*(HasPattern?.36f:1),reticle,pose.K,0));
            interior.SetShaderParameter("story",new Vector4(target,HasPattern?1:0,initialImage,Soft?1:0));
            bool show=custom||!valid||time<1.72f;
            if(player!=null){
               if(covered&&!show){player.Paused=true;covered=false;}
               if(show&&player.Paused){player.Paused=false;covered=true;}
               if(show&&player.GetVideoTexture() is {} frame&&frame.GetWidth()>4&&player.StreamPosition>.016&&cover!.Texture!=frame)
                 cover.Texture=frame;
            }
            cover!.Visible=show;
            if(show){
              veil!.SetShaderParameter("phase",new Vector4(time,0,0,custom?5:0));
              veil.SetShaderParameter("frame_rect",new Vector4(extent.X,extent.Y,age,multiplayer?1:0));
            }
            dimmer!.SetShaderParameter("dims",new Vector4(extent.X,extent.Y,pose.K,0));
            if(idx>=0)seatPoint=Seat(idx);
            if(idx!=latest){latest=idx;ink!.QueueRedraw();}
            ink!.Modulate=new Color(1,1,1,Ramp(.081f,.209f,time));
            motes!.Visible=(multiplayer||!inPanel)&&!Soft;
            if(motes.Visible)motes.QueueRedraw();
            hand!.QueueRedraw();
            world!.SetMeta("lens_time",time);
            world.SetMeta("chart_age",chartAge);
            world.SetMeta("chart_links",HasPattern?Constellations[target].Edges.Length:0);
            world.SetMeta("chart_draw",HasPattern?Ramp(.677f,1.292f,chartAge):1);
            world.SetMeta("chart_art",HasPattern?Ramp(1.322f,1.638f,chartAge):1);
            world.SetMeta("lens_zoom",pose.K);
            world.SetMeta("lens_angle",pose.Angle);
            world.SetMeta("lens_world",show);
            world.SetMeta("lens_video",cover.Texture!=still);
            world.SetMeta("lens_cam",pose.Center);
        }
        static readonly float[] DustNumbers=Numbers();
        static float[] Numbers(){
            var r=new Random(37473);
            var a=new float[5200];for(int i=0;i<a.Length;i++)a[i]=r.NextSingle();
            return a;
        }
        static float D(int i)=>DustNumbers[i%5200];
        void PaintMotes(Control c){
            if(!ready||!Live(c))return;
            c.DrawSetTransform(origin);
            TracePattern(c);
            // The only click response outside the glass stays on the chosen seat.
            // No screen-spanning particle paths, flare or starbursts on the face.
            if(written==0||chartAge>=.38f)return;
            float f=Ramp(.015f,.38f,chartAge);
            var r=52+10*f;
            c.DrawArc(seatPoint,r,0,Mathf.Tau,64,Alpha(Gold,(1-f)*.66f),1.6f,true);
        }
    }
}

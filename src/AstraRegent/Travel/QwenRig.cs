using Godot;
using static System.MathF;
using System.Globalization;
namespace AstraRegent;

internal sealed partial class QwenRig {
    readonly Field[] grids,art;
    readonly bool front;
    readonly Color[] colors=[Colors.White];
    readonly Dictionary<string,float> param=new(StringComparer.Ordinal);
    readonly string tag;
    readonly bool inspect;
    Texture2D? atlas;
    double last=-1,started=-1,elapsed;
    float pend,pendV,braid,braidV,wave,waveV,fan,fanV,glance,glanceY,lastTilt,brief;
    string? lastLine;
    int record;
    internal QwenRig(bool near){
        front=near;tag=near?"Front":"Side";
        using var data=typeof(QwenRig).Assembly.GetManifestResourceStream("Qwen."+tag+".Keys")??throw new IOException("no Qwen rig");
        using var r=new BinaryReader(data);
        if(new string(r.ReadChars(4))!="QW01")throw new InvalidDataException("Qwen format");
        grids=new Field[r.ReadInt32()];
        for(int j=0;j<grids.Length;j++)grids[j]=new Field(r,true);
        art=new Field[r.ReadInt32()];
        for(int j=0;j<art.Length;j++)art[j]=new Field(r,false);
        if(data.Position!=data.Length||art.Length<30||art[^1].name!="MeshPageHand"||art[^2].name!="MeshPageArm")throw new InvalidDataException("Qwen layers");
        inspect=System.Environment.GetEnvironmentVariable("ASTRA_VOICE_TRACE")=="1";
        if(inspect)GD.Print("QWEN MODEL "+tag+" meshes="+art.Length+" fields="+grids.Length);
    }
    static float Limit(float x)=>Math.Clamp(x,-1f,1f);
    static float Sat(float x)=>Math.Clamp(x,0f,1f);
    static float S(float a,float b,float t){float p=Sat((t-a)/(b-a));return p*p*(3-2*p);}
    static float Arc(float t,float t0,float t1,float t2,float t3)=>S(t0,t1,t)*(1-S(t2,t3,t));
    static void Swing(ref float value,ref float velocity,float goal,float speed,float damping,float delta){
        while(delta>0){
            float h=Min(delta,1f/120);
            velocity+=(speed*speed*(goal-value)-2*speed*damping*velocity)*h;
            value+=velocity*h;delta-=h;
        }
    }
    internal void Pose(Control c,Texture2D sheet,bool soft,float age,bool potion,float lean,bool paused){
        atlas=sheet;
        double now=Time.GetTicksUsec()*1e-6;
        if(started<0)started=now;
        float dt=last<0||paused?0f:Math.Clamp((float)(now-last),0,.065f);last=now;
        if(paused&&elapsed>.02)return;
        elapsed+=dt;
        float watch=(float)(elapsed%1024);
        var voice=VoiceSystem.AtCounter();
        float t=voice.Time;
        if(lastLine!=voice.Code){lastLine=voice.Code;brief=0;}
        brief=Min(1,brief+dt*8);
        var code=voice.Code;
        bool line=!string.IsNullOrEmpty(code);
        float breath=.5f-.42f*Cos(watch*1.61f)-.08f*Cos(watch*3.22f+.54f);
        float phase=watch%14.7f;
        float blink=Max(Max(Arc(phase,2.34f,2.43f,2.49f,2.63f),Arc(phase,6.51f,6.6f,6.68f,6.82f)),Max(Arc(phase,10.84f,10.93f,11.00f,11.13f),Arc(phase,11.21f,11.29f,11.32f,11.43f)*.74f));
        float x=0,y=0,z=0,look=0,down=0,bow=0,lift=0,twist=0,smile=0,wink=0,brows=0;
        float sway=.19f*Sin(watch*1.01f-.7f)+.075f*Sin(watch*1.78f-.4f);
        float leaf=Arc(watch%11.8f,2.79f,3.34f,5.68f,6.25f);
        float check=Arc(watch%12.55f,6.9f,7.38f,8.92f,9.83f);
        float scan=0;
        if(!line){
            if(front){
                var mouse=c.GetLocalMousePosition();
                if(mouse.X>450&&mouse.X<c.Size.X-28&&mouse.Y>135&&mouse.Y<815){scan=.57f;down=(mouse.Y-410)*.0011f;}
                x=check*7.7f+glance*7.5f;look=.63f*check+glance;y=glanceY*6;
                z=-2.3f*check;
            }else{
                down=.89f*check;look=.37f*check-.22f*lean;y=13*check-4*lean;
                x=5*check-5*lean;z=-3.8f*lean+2*check;sway-=lean*.25f;
            }
            lift=leaf*(front?.26f:.19f);
            twist=leaf*(.16f+.43f*Sin(watch*6.68f));
        }else{
            // One continuous line can straddle two views. Never restart a gesture on a shelf reopen.
            float A(float a,float b,float d,float e)=>Arc(t,a,b,d,e);
            switch(code){
                case "D1":case "E1":case "F1":case "G1":
                    brows=.76f*A(0,.18f,.41f,.83f);
                    smile=.82f*A(0,.23f,.96f,1.63f);
                    bow=(code=="E1"?.71f:.26f)*A(.08f,.49f,.62f,1.01f);
                    x=-7*A(.17f,.55f,.84f,1.46f);z=5*A(.29f,.66f,.92f,1.47f);
                    lift=.25f*A(.4f,.68f,1.20f,1.66f);break;
                case "D2":case "E2":case "F2":case "G2":
                    x=9*A(.04f,.34f,.71f,1.26f);
                    look=.8f*A(0,.28f,.75f,1.09f);down=.48f*A(.04f,.34f,.64f,.98f);
                    z=-6*A(.36f,.71f,.93f,1.4f);smile=.75f*A(.52f,.95f,1.18f,1.64f);
                    if(code=="G2")wink=.88f*A(.97f,1.17f,1.29f,1.59f);
                    lift=.22f*A(.11f,.4f,.71f,1.12f);break;
                case "D3":case "E3":case "F3":case "G3":
                    bow=.26f*A(0,.24f,.31f,.66f);smile=.8f*A(0,.19f,.42f,.76f);
                    if(code=="F3"){down=.49f*A(.03f,.28f,.60f,.86f);y=6*down;}break;
                case "A1":
                    bow=A(.04f,.66f,.91f,1.68f);lift=.25f*A(.08f,.6f,1.15f,1.83f);
                    y=13*bow-12*A(1.32f,1.72f,2.1f,2.68f);z=-8*A(1.42f,2.02f,3.32f,3.94f);
                    brows=.79f*A(1.5f,1.92f,2.7f,3.7f)+.8f*A(4.74f,5.07f,5.63f,6.07f);
                    down=.57f*bow-.58f*A(1.25f,1.54f,2,2.5f);blink=Max(blink,A(.52f,.71f,.82f,1.04f));
                    twist=-.56f*A(4.77f,5.1f,5.54f,6.08f);break;
                case "B1":
                    y=-9*A(.45f,.94f,2.1f,2.74f);look=-.86f*A(.16f,.54f,2.56f,3.1f);
                    down=-.79f*A(.23f,.65f,2,2.63f);lift=.56f*A(2.67f,3.22f,3.7f,4.46f);
                    twist=-.93f*A(2.7f,3.16f,3.54f,4.48f);z=6*A(2.72f,3.27f,3.79f,4.48f);
                    bow=.37f*A(4.29f,4.59f,4.66f,5.21f);smile=.9f*A(4.32f,4.58f,4.98f,5.32f);break;
                case "C1":
                    y=14*A(-1,-.3f,.04f,.48f)-9*A(.28f,.6f,.84f,1.53f);
                    down=.62f*A(-1,-.1f,0,.37f);brows=.83f*A(0,.3f,.63f,1.52f)+A(4.63f,5.02f,5.37f,6.23f);
                    z=-8*A(.4f,.94f,2.45f,3.41f);sway-=.39f*A(.22f,1,2.2f,3.19f);
                    lift=-.26f*A(.12f,.72f,2.32f,3.08f);smile=.98f*A(5.38f,5.73f,6.2f,6.72f);break;
                case "A2":
                    look=.85f*A(.14f,.42f,1.1f,1.58f);x=10*A(.15f,.62f,1.14f,1.81f);
                    brows=.95f*A(1.14f,1.42f,2.32f,3.21f);z=6*A(2.07f,2.48f,2.83f,3.19f)-6*A(3.07f,3.44f,3.52f,4.07f);
                    lift=.45f*A(2.09f,2.51f,3.09f,3.76f);twist=-.82f*A(2.22f,2.52f,2.89f,3.45f);
                    smile=A(4.14f,4.46f,4.86f,5.39f);break;
                case "B2":
                    x=12*A(0,.47f,1.56f,2.47f);look=.95f*A(0,.22f,1.38f,2.12f);
                    down=.73f*A(1.01f,1.34f,1.69f,2.12f);y=10*down;z=7.7f*A(1.6f,2.22f,3.11f,3.74f);
                    brows=.66f*A(1.98f,2.22f,2.91f,3.32f);wink=A(2.64f,2.84f,3.06f,3.31f);
                    smile=.91f*A(4.5f,4.78f,5.26f,5.78f);twist=.56f*A(3.01f,3.33f,4.7f,5.45f);break;
                case "C2":
                    x=8*A(0,.64f,1,1.97f);look=.75f*A(0,.21f,.88f,1.52f);
                    brows=.95f*A(2.16f,2.49f,2.81f,3.35f);z=-11*A(2.21f,2.93f,4.61f,5.82f);
                    lift=.96f*A(2.85f,3.66f,4.83f,6.08f);twist=.38f*A(2.95f,3.55f,4.1f,4.91f)-.45f*A(4.63f,5.11f,5.52f,6.07f);
                    wink=A(4.78f,5.01f,5.17f,5.48f);y=7*A(3.15f,3.6f,4.63f,5.5f);break;
                case "A3":
                    y=-6*A(1.7f,2.42f,2.72f,3.18f);bow=.79f*A(2.88f,3.32f,3.54f,3.96f);
                    lift=.46f*A(2.31f,2.93f,3.56f,4.19f);brows=A(3.74f,3.95f,4.26f,4.77f);
                    z=10*A(3.72f,4.12f,4.52f,5.11f);twist=-.72f*A(3.82f,4.1f,4.25f,4.7f);
                    smile=A(4.8f,5.04f,5.43f,5.79f);lift+=.4f*A(4.7f,5.09f,5.28f,5.77f);break;
                case "B3":
                    down=.95f*A(.86f,1.44f,3.61f,4.28f);y=13*down;look=-.46f*A(1.38f,1.72f,2.1f,2.65f)+.38f*A(2.61f,3.01f,3.53f,3.86f);
                    bow=.28f*A(2.61f,2.92f,3.11f,3.5f);brows=.73f*A(3.87f,4.2f,4.54f,4.99f);
                    lift=.36f*A(3.95f,4.49f,4.98f,5.85f);twist=-.84f*A(4.23f,4.64f,4.94f,5.62f);
                    z=-7*A(4.05f,4.54f,5.26f,6.13f);break;
                case "C3":
                    y=-14*A(2.02f,2.47f,3.28f,3.99f);down=-.94f*A(1.96f,2.26f,3.07f,3.78f);
                    brows=A(2.09f,2.47f,3.18f,3.89f);z=7.6f*A(2.14f,2.56f,3.21f,4.14f);
                    x=12*Sin((t-3.84f)*5)*A(3.84f,4.18f,5.03f,5.55f);smile=A(4.65f,5,5.33f,5.78f);
                    twist=.55f*A(4.1f,4.59f,5.06f,5.68f);break;
            }
            if(!front&&code![1]!='1'||front&&code![1]=='1'){lift*=.5f;twist*=.6f;bow*=.5f;}
        }
        glance=Mathf.Lerp(glance,scan,1-Exp(-dt*5));
        glanceY=Mathf.Lerp(glanceY,down,1-Exp(-dt*10));
        float confirm=Arc(age,0,.27f,.37f,1.08f);
        if(age>0&&age<1.55f){
            float glow=Arc(age,.008f,.135f,.60f,1.03f);
            if(potion)wink=Max(wink,glow);else smile=Max(smile,glow);
            lift+=.33f*confirm;bow+=.48f*confirm;twist+=.38f*confirm;
        }
        float live=soft?.12f:1f;
        float lip=voice.Qwen?voice.Open:0,round=voice.Qwen?voice.Round:0;
        float tilt=z+1.58f*Sin(watch*1.33f)-3.7f*bow;
        float impulse=dt>.001f?Limit((tilt-lastTilt)/Max(.33f,dt*33f)):0;lastTilt=tilt;
        Swing(ref fan,ref fanV,Limit(lift+.037f*Sin(watch*1.87f-.5f)),15,.86f,dt);
        Swing(ref pend,ref pendV,Limit(-tilt*.023f+.37f*bow-.48f*impulse+.095f*Sin(watch*1.88f)),11,.43f,dt);
        Swing(ref braid,ref braidV,Limit(-tilt*.029f+.64f*bow-.21f*sway),8.1f,.57f,dt);
        Swing(ref wave,ref waveV,Limit(.24f*Sin(watch*1.33f-.57f)-.66f*sway-.018f*tilt-.34f*impulse),6.6f,.61f,dt);
        float sh=Sat(Max(smile,wink));
        // Do not let the normal blink close the second eye during a deliberate wink.
        float open=1-Sat(Max(blink*(1-Sat(wink*2)),smile));
        param["ParamEyeROpen"]=Min(1-Sat(wink),open);
        param["ParamEyeLOpen"]=open;
        param["ParamEyeSmile"]=sh;
        param["ParamEyeBallX"]=Limit(look)*(soft?.45f:1);
        param["ParamEyeBallY"]=Limit(glanceY)*(soft?.45f:1);
        param["ParamBrowLY"]=Limit(brows+.24f*sh);param["ParamBrowRY"]=Limit(.74f*brows+.36f*sh);
        param["ParamMouthOpenY"]=Sat(lip);param["ParamMouthRound"]=Sat(round);
        param["ParamBreath"]=Sat(breath)*live;param["ParamBow"]=Sat(bow)*live;
        param["ParamBodyAngleX"]=Limit(sway)*live;
        param["ParamAngleX"]=Math.Clamp(x+2.48f*Sin(watch*.81f),-29,29)*live;
        param["ParamAngleY"]=Math.Clamp(y+1.6f*Cos(watch*1.51f)+1.7f*lip,-28,28)*live;
        param["ParamAngleZ"]=Math.Clamp(tilt,-28,28)*live;
        param["ParamFanLift"]=Limit(fan)*live;
        param["ParamFanTurn"]=Limit(twist+.068f*Sin(watch*2.19f))*live;
        param["ParamCloth"]=Limit(wave+fan*.20f)*live;param["ParamBraid"]=Limit(braid)*live;
        param["ParamEarring"]=Limit(pend+.18f*Sin(watch*2.01f))*live;param["ParamTassel"]=Limit(1.33f*pend)*live;
        param["ParamHairFront"]=Limit(pend+.16f*Sin(watch*2.44f))*live;
        param["ParamHairBack"]=Limit(wave)*live;
        Field? parent=null;
        foreach(var g in grids){g.Solve(param,parent);parent=g;}
        foreach(var mesh in art){
            mesh.Solve(param,parent);
            if(!front||mesh.opacity<.001f)continue;
            // Smooth transition from the upper portrait to the actual book plane used by UI 44.
            var q=mesh.points;
            for(int i=0;i<q.Length;i++){
                var a=q[i];float weight=S(742,1154,a.Y);
                if(weight>0)q[i]=a+new Vector2(33-.028f*a.X,41-.054f*a.Y)*(weight/.408f);
            }
        }
        if(inspect&&++record%2==1){
            GD.Print(FormattableString.Invariant($"QWEN POSE {Time.GetTicksMsec()} {tag} {code??"-"} {t:F3} {(voice.Qwen?1:0)} {lip:F3} {round:F3} {fan*live:F3} {smile:F3} {wink:F3} {bow*live:F3} {blink:F3} {age:F2} {tilt*live:F2}"));
        }
    }
    internal void Draw(Control c,bool above){
        var item=c.GetCanvasItem();var tex=atlas!.GetRid();
        int n=art.Length-2;
        for(int i=above?n:0;i<(above?art.Length:n);i++){
            var mesh=art[i];if(mesh.opacity<.001f)continue;
            colors[0]=new Color(1,1,1,mesh.opacity);
            RenderingServer.CanvasItemAddTriangleArray(item,mesh.triangles,mesh.points,colors,mesh.uvs,null,null,tex);
        }
    }
}

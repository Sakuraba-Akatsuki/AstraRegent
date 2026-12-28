using Godot;
using MegaCrit.Sts2.Core.Rooms;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static readonly Dictionary<string,Shader> forgePrograms=new();
    static Shader ForgeProgram(string name){
        if(forgePrograms.TryGetValue(name,out var item)&&GodotObject.IsInstanceValid(item))return item;
        using var input=typeof(MoonInterface).Assembly.GetManifestResourceStream("AstraRegent.Forge."+name+".gdshader");
        using var reader=new System.IO.StreamReader(input??throw new InvalidOperationException("Missing forge material "+name));
        return forgePrograms[name]=new Shader{Code=reader.ReadToEnd()};
    }
    static bool AttachForge(Lease skin,Control plate,Texture2D furnace){
        // An identical card preview can be reached in an event or via another
        // mod. The hearth owns this animation, never the card/preview itself.
        if(tree==null||run?.CurrentRoom?.RoomType!=RoomType.RestSite||
           skin.Host.GetNodeOrNull<Control>("UpgradeSinglePreviewContainer/Confirm") is not {} button)return false;
        var source=tree;
        ForgeFlow? flow=null;
        bool failed=false;
        void Stop(){flow?.Dispose();flow=null;}
        void Update(){
            if(failed||!skin.Active||!Live(plate)||!Live(button))return;
            try{
                if(Soft||!AstraSettings.Current.ThemeCamp){Stop();return;}
                if(source.Paused)return;
                flow??=new ForgeFlow(plate,button,furnace,Texture("hammer"),ForgeProgram);
                flow.Frame();
            }catch(Exception ex){
                failed=true;Stop();
                GD.Print("UI56 forge fallback "+ex.Message);
            }
        }
        source.ProcessFrame+=Update;
        skin.Retain(()=>{
            if(GodotObject.IsInstanceValid(source))source.ProcessFrame-=Update;
            Stop();
        });
        Update();
        return true;
    }
}

// The pour leads, then a short lift, a weighted impact and a damped release.
// No input filtering, gameplay timer, sound, RNG or upgrade command is added.
internal sealed class ForgeFlow : IDisposable
{
    internal const float ContactTime=.785f;
    const float Lead=.152f,Impact=Lead+ContactTime;
    readonly Control plate,confirm,canvas,fx;
    readonly ShaderMaterial surface,afterglow;
    readonly ForgeHammer hammer;
    readonly Texture2D soft;
    double birth=-1,trigger=-1,warmed=-1,removed=-1;
    bool hot,armed,closed;
    float t,phase,flash,fire,hover,residual;
    static double Now=>Time.GetTicksUsec()*.000001;
    static Color Alpha(Color c,float a)=>new(c.R,c.G,c.B,Mathf.Clamp(a,0,1));
    static Color Tint(string hex)=>Color.FromHtml("#"+hex);
    static float S(float lo,float hi,float x)=>Mathf.SmoothStep(lo,hi,x);
    static float Pulse(float x,float start,float at,float hold,float end)=>S(start,at,x)*(1-S(hold,end,x));
    static Control Layer(Control node,string key,Vector2 origin,Vector2 size,ShaderMaterial? material=null){
        Control c=material==null?new Control():new ColorRect{Color=Colors.White,Material=material};
        c.Name=key;c.MouseFilter=Control.MouseFilterEnum.Ignore;c.FocusMode=Control.FocusModeEnum.None;
        c.Position=origin;c.Size=size;
        node.AddChild(c);
        return c;
    }
    static GradientTexture2D Halo(){
        var ramp=new Gradient{Offsets=[0,.12f,.3f,.55f,.8f,1],
            Colors=[Colors.White,new(1,1,1,.9f),new(1,1,1,.52f),new(1,1,1,.15f),new(1,1,1,.033f),new(1,1,1,0)]};
        return new GradientTexture2D{Fill=GradientTexture2D.FillEnum.Radial,Gradient=ramp,
            FillFrom=new(.5f,.5f),FillTo=new(1,.5f),Width=96,Height=96};
    }
    internal ForgeFlow(Control owner,Control button,Texture2D furnace,Texture2D mallet,Func<string,Shader> code){
        plate=owner;confirm=button;
        surface=new ShaderMaterial{Shader=code("furnace")};
        surface.SetShaderParameter("plate",furnace);
        surface.SetShaderParameter("extent",new Vector2(1920,1080));
        afterglow=new ShaderMaterial{Shader=code("reflection")};
        afterglow.SetShaderParameter("tone",Tint("ffa341"));
        var metal=code("metal");
        soft=Halo();
        canvas=Layer(plate,"AstraCrucible",Vector2.Zero,new(1920,1080));
        canvas.Visible=false;
        try{
            Layer(canvas,"MoltenSteel",new(640,246),new(640,834),surface);
            Layer(canvas,"ReflectedLight",new(1187,250),new(510,580),afterglow);
            hammer=new ForgeHammer(canvas,mallet,metal);
            fx=Layer(canvas,"Embers",Vector2.Zero,new(1920,1080));
            fx.Draw+=Draw;
        }catch{
            canvas.QueueFree();throw;
        }
    }
    void Reset(){
        birth=trigger=warmed=removed=-1;
        hot=armed=false;residual=hover=0;
        hammer.Hide();canvas.Visible=false;
    }
    internal void Frame(){
        if(closed||!GodotObject.IsInstanceValid(canvas)||canvas.IsQueuedForDeletion())return;
        var extent=plate.Size;
        if(!plate.IsVisibleInTree()||extent.X<1600||Math.Abs(extent.Y-1080)>1){
            if(birth>=0)Reset();
            return;
        }
        double now=Now;
        if(birth<0){
            birth=trigger=now;
            canvas.Visible=true;
        }
        var cursor=confirm.GetViewport().GuiGetHoveredControl();
        bool over=confirm.IsVisibleInTree()&&(cursor==confirm||(cursor!=null&&confirm.IsAncestorOf(cursor))||
                   (cursor==null&&confirm.HasFocus()));
        if(over&&!hot){warmed=now;armed=true;}
        if(!over&&hot){removed=now;residual=hover;}
        if(!over)armed=false;
        if(armed&&now-trigger>=1.86&&now-warmed>=.035){
            // Ignore a stale hover that started at entry, and never queue hits.
            if(now-warmed<.74)trigger=now;
            armed=false;
        }
        hot=over;
        t=(float)(now-birth);
        phase=(float)(now-trigger);
        hover=over?S(0,.33f,(float)(now-warmed)):0;
        if(removed>=0)hover=Mathf.Max(hover,residual*(1-S(0,.37f,(float)(now-removed))));
        canvas.Position=new((extent.X-1920)*.5f,0);
        float tap=phase-Impact;
        // The dragon breath heats the billet, narrows before contact, then
        // briefly flares as the hammer comes back off the metal.
        float pour=Pulse(phase,.01f,.369f,.528f,.882f);
        float flare=Pulse(tap,.046f,.18f,.211f,.57f);
        float iron=Pulse(phase,.098f,.527f,.798f,1.53f);
        flash=tap<0?0:MathF.Exp(-11.3f*tap);
        fire=.084f+.889f*pour+.288f*flare+.048f*hover;
        float energy=.094f+.74f*iron+.195f*hover+.27f*flash;
        hammer.Move(t,phase-Lead,energy,flash);
        float weight=hammer.Fade*(1-S(0,168,Math.Abs(hammer.Head.Y-680)));
        surface.SetShaderParameter("t",t);
        surface.SetShaderParameter("flame",fire);
        surface.SetShaderParameter("heat",energy);
        surface.SetShaderParameter("shock",flash);
        surface.SetShaderParameter("ring",S(0,.36f,tap));
        surface.SetShaderParameter("weight",weight);
        surface.SetShaderParameter("contact",hammer.Head);
        surface.SetShaderParameter("extent",extent);
        float bloom=Pulse(tap,.018f,.185f,.36f,.99f);
        afterglow.SetShaderParameter("phase",S(0,.82f,tap));
        afterglow.SetShaderParameter("strength",.68f*bloom+.154f*hover);
        fx.QueueRedraw();
    }
    static float Noise(int k){
        uint q=unchecked((uint)k*2654435761u+2463534242);
        q^=q>>16;q=unchecked(q*0x7feb352du);q^=q>>15;
        return (q&65535)/65535f;
    }
    void Light(Vector2 p,float width,float height,Color tint,float alpha){
        if(alpha<.001f)return;
        var size=new Vector2(width,height);
        fx.DrawTextureRect(soft,new Rect2(p-size*.5f,size),false,Alpha(tint,alpha));
    }
    static readonly Color gold=Tint("ff9b37"),light=Tint("ffffb8"),red=Tint("ff5810");
    void Ember(Vector2 at,Vector2 end,float width,float a,Color color){
        if(a<.006f||at.X<647||at.X>1275||at.Y<267||at.Y>1040)return;
        Light(at,width*13,width*12,color,.31f*a);
        var delta=end-at;
        if(delta.LengthSquared()>2.5f){
            var n=delta.Orthogonal().Normalized()*width*.68f;
            fx.DrawColoredPolygon(new[]{at-n,at+n,end},Alpha(color,a));
            fx.DrawCircle(at,width*.46f,Alpha(color,a),true,-1,true);
        }else fx.DrawCircle(at,width*.59f,Alpha(color,a),true,-1,true);
        if(width>1.15f)fx.DrawLine(at,at.Lerp(end,.6f),Alpha(light,a*.92f),width*.56f,true);
    }
    void Draw(){
        if(closed)return;
        // Sparse ash lifts at all times. Newly heated iron emits a denser
        // ballistic fan and the falling shower bounces once on the table.
        int count=16;
        for(int i=0;i<count;i++){
            float u=(t*(.39f+.55f*Noise(i+200))+Noise(i+50))%1;
            float side=i%2==0?1:-1;
            float x=side*(12+Noise(i)*94);
            float range=59+Noise(i+79)*159;
            Vector2 Spot(float q)=>new(963+x*(.42f+.95f*q)+MathF.Sin(t*5.5f+7*q+i)*7,670-range*q*(.4f+.6f*q));
            Ember(Spot(u),Spot(u-.014f),.77f+Noise(i+15)*1.37f,(.27f+.41f*fire)*MathF.Sin(u*MathF.PI),gold);
        }
        // Lighter embers from the pour precede the collision and quickly cool.
        Scatter(11,62,phase-.225f,new(961,684),.62f,.64f,false);
        Scatter(10,145,phase-.394f,new(961,684),.59f,.63f,false);
        float afterHit=phase-Impact;
        if(afterHit>=0){
            Light(new(1009,680),209,81,gold,flash*.53f);
            Light(new(1009,680),91,36,light,flash*.82f);
            Scatter(44,155,afterHit,new(1009,680),1,.99f,true);
        }
    }
    void Scatter(int n,int seed,float age,Vector2 source,float strength,float amount,bool collision){
        if(age<0||age>1.11f)return;
        for(int i=0;i<n;i++){
            int id=seed+11*i;
            float sec=age-Noise(id)*.046f;
            float life=(.37f+.59f*Noise(id+1))*strength;
            if(sec<0||sec>life)continue;
            float dir=i%2==0?1:-1;
            float vx=(108+Noise(id+2)*471)*dir*strength;
            float vy=(64+MathF.Pow(Noise(id+3),1.65f)*514)*strength;
            float g=1080+361*Noise(id+4);
            var origin=source+new Vector2((Noise(id+5)-.5f)*55,Noise(id+6)*5-2);
            float hit=(vy+MathF.Sqrt(vy*vy+40*g))/g;
            bool bounce=collision&&i%3!=0&&origin.X+vx*hit is >699 and <1158;
            Vector2 Path(float x){
                float a=x-hit;
                if(a>0&&bounce)return new(origin.X+vx*(hit+.53f*a),origin.Y+20-a*.32f*vy+.5f*g*a*a);
                return origin+new Vector2(vx*x,-vy*x+.5f*g*x*x);
            }
            var p=Path(sec);
            float alpha=amount*(1-S(.055f*life,life,sec));
            if(bounce&&sec>hit)alpha*=1-S(hit+.044f,hit+.19f,sec);
            float width=(.67f+1.91f*Noise(id+8))*(1-.47f*sec/life);
            Ember(p,Path(Math.Max(0,sec-(.003f+.014f*Noise(id+9)))),width,alpha,red.Lerp(gold,Noise(id+7)));
        }
    }
    public void Dispose(){
        if(closed)return;
        closed=true;
        if(GodotObject.IsInstanceValid(fx))fx.Draw-=Draw;
        if(GodotObject.IsInstanceValid(canvas)&&!canvas.IsQueuedForDeletion()){
            canvas.Visible=false;canvas.QueueFree();
        }
    }
}

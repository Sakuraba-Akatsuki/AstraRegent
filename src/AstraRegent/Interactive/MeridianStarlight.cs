using Godot;
using static System.MathF;
using RS=Godot.RenderingServer;

namespace AstraRegent;

internal sealed partial class MeridianStarlight : IDisposable
{
    static readonly Color Pearl=new("fff4dc"),Amber=new("ffbd64"),Champagne=new("ffdf9c"),
        Frost=new("94cbff"),Violet=new("9b67ff"),Orchid=new("de95ff"),Ice=new("cbe5ff");
    readonly StarlightBatch back,front;
    readonly ShaderMaterial character,particles;
    readonly Rid distant,figure,near;
    readonly MeridianSeal grand;
    Vector2 starTap;
    internal Vector4 Clearance(MeridianRig rig)=>grand.Drawn?
        new Vector4(rig.OrbBottom,grand.Center.Y-grand.Extent.Y,grand.Center.Y+grand.Extent.Y,rig.PalmTop):Vector4.Zero;
    internal int Foreground(MeridianRig rig)=>grand.Drawn?rig.CountForegroundSamples(grand.Center,grand.Extent):0;
    internal bool RepeatStarTap(Vector2 p)=>lastTime-castStart<1.36f&&p.DistanceSquaredTo(starTap)<37*37;
    float lastTime,castStart=-40;
    bool disposed;

    internal MeridianStarlight(Control surface,MeridianShaders shaders){
        back=shaders.Back;front=shaders.Front;
        back.Clear();front.Clear();
        character=new ShaderMaterial{Shader=shaders.Figure};
        particles=new ShaderMaterial{Shader=shaders.Optics};
        Rid List(int order,ShaderMaterial material){
            var item=RS.CanvasItemCreate();
            RS.CanvasItemSetParent(item,surface.GetCanvasItem());
            RS.CanvasItemSetDrawIndex(item,order);
            RS.CanvasItemSetMaterial(item,material.GetRid());
            RS.CanvasItemSetDefaultTextureFilter(item,RS.CanvasItemTextureFilter.LinearWithMipmaps);
            return item;
        }
        distant=List(0,particles);figure=List(2,character);near=List(6,particles);
        var parent=surface.GetCanvasItem();
        grand=new MeridianSeal(parent,shaders.Seal);
    }
    public void Dispose(){
        if(disposed)return;
        disposed=true;
        grand.Dispose();RS.FreeRid(distant);RS.FreeRid(figure);RS.FreeRid(near);
        particles.Dispose();character.Dispose();
    }
    static float Sat(float x)=>Math.Clamp(x,0,1);
    static float S(float a,float b,float x){float f=Sat((x-a)/(b-a));return f*f*(3-2*f);}
    static float Gate(float a,float b,float c,float d,float t)=>S(a,b,t)*(1-S(c,d,t));
    static float Pulse(float t,float at,float spread){float q=(t-at)/spread;return Exp(-q*q);}
    static float Frac(float x)=>x-Floor(x);
    static float Noise(int i){
        uint h=unchecked((uint)i*0x27d4eb2du+0xabc98388u);
        h^=h>>16;h=unchecked(h*0x7feb352du);h^=h>>15;
        return (h&65535)/65535f;
    }
    internal void ActivateStar(Vector2 p,float t,int tier){
        starTap=p;
        grand.Ignite(t,tier);
        castStart=t;
    }
    internal void StopCast(float t){
        grand.Fold(t);
        starTap=Vector2.Inf;
    }
    internal void Draw(MeridianRig rig,MeridianMotion m,Vector2 origin,float scale,float unit,int tier){
        float t=m.t,age=t-castStart,dt=Math.Clamp(t-lastTime,0,.067f);
        lastTime=t;
        rig.Solve(m.pose,grand.Lift(t));
        var tr=new Transform2D(0,new Vector2(scale*unit,scale*unit),0,origin*unit);
        RS.CanvasItemSetTransform(distant,tr);
        RS.CanvasItemSetTransform(figure,tr);
        RS.CanvasItemSetTransform(near,tr);
        grand.Paint(rig,t,dt,tr,tier);

        float cast=grand.Glow;
        float inhale=Gate(-.02f,.11f,.13f,.34f,age);
        float flash=Pulse(age,.46f,.114f)+.7f*Pulse(age,2.21f,.103f)*S(.05f,.22f,cast);
        float rotation=t*.58f-.5f+S(.04f,2.16f,age)*Tau;
        float energy=(.055f+.048f*Sin(2.05f*t)+cast*.52f+flash*.22f)*(tier==0?.45f:1);
        var star=rig.StarPoint;
        var axis=rig.StarAxis;
        character.SetShaderParameter("prism",new Vector4(star.X,star.Y,axis.X,axis.Y));
        character.SetShaderParameter("light",new Vector4(energy,rotation,cast,inhale));
        character.SetShaderParameter("reflection",new Vector4(grand.Center.X,grand.Center.Y,
            grand.Extent.X,grand.Drawn?cast:0f));
        RS.CanvasItemClear(figure);
        rig.Paint(figure);
        if(tier!=0)Dust(t,tier);
        if(cast>.001f&&grand.Drawn){
            float k=tier==0?.58f:1;
            // Separate the remote scenery from the active crystal and light
            // the space between the suspended plane and the crystal.
            back.Fog(star,204,new Color("0d0b26"),.91f*cast);
            back.Stamp(0,grand.Center,grand.Extent.X*1.32f,grand.Extent.Y*2.32f,0,new Color("4f5ad2"),.53f*cast*k);
            back.Stamp(0,grand.Center.Lerp(star,.37f),82,196,0,new Color("72bdff"),.31f*cast*k);
            back.Stamp(0,grand.Center,grand.Extent.X*.68f,grand.Extent.Y*1.33f,0,new Color("97bfff"),.26f*cast*k);
        }
        Crystal(star,axis.Angle(),t,age,cast,inhale,flash,tier);
        back.Flush(distant);
        front.Flush(near);
    }
    void Dust(float time,int tier){
        // Slow distant pinpoints at different focal distances. Do not stamp
        // opaque four-point stars on the character's face.
        int n=tier==2?39:21;
        for(int i=1;i<=n;i++){
            float depth=Noise(i*5),cycle=Frac(time*(.005f+.008f*depth)+Noise(i*5+1));
            float x=502+(Noise(i*5+2)-.5f)*1760+16*Sin(2*depth+time*.21f);
            var p=new Vector2(x,1570-1590*cycle);
            float twinkle=Pow(.5f+.5f*Sin(time*(.52f+depth)+Noise(i*5+3)*Tau),3);
            float fade=Gate(0,.09f,.92f,1,cycle);
            var c=i%5==0?Frost:i%3==0?Orchid:Champagne;
            back.Dot(p,1.4f+depth*3.1f,c,fade*(.14f+.38f*twinkle));
            if(i%9==0)back.Star(p,5+9*depth,c,fade*.29f*twinkle,.13f);
        }
    }

    void Crystal(Vector2 p,float angle,float time,float age,float cast,float inhale,float flash,int tier){
        float breathe=.5f+.5f*Sin(time*2.1f-.36f);
        float strength=tier==0?.48f:1;
        float lift=(.72f*cast+.28f*flash)*strength;
        float idle=(.8f+.2f*breathe)*(1-.7f*inhale)*strength;
        // Local scatter behind the brass and a much tighter caustic in front.
        back.Fog(p,139+74*lift,Violet,.23f*idle+.26f*lift);
        back.Fog(p,74+64*lift,Orchid,.11f*idle+.15f*lift);
        front.Fog(p,75+45*lift,Violet,.076f*idle+.117f*lift);
        front.Fog(p,31+35*lift,Orchid,.062f*idle+.084f*lift);
        front.Fog(p,13+13*lift,Amber,.058f*idle+.125f*lift);
        front.Dot(p,10+8*lift,Pearl,.31f*idle+.23f*lift);
        front.Stamp(2,p,32+52*lift,46+63*lift,angle,Ice,.34f*idle+.32f*lift);
        front.Stamp(2,p,14+32*lift,23+35*lift,angle+.7854f,Champagne,.07f*idle+.19f*lift);
        if(tier==0)return;
        front.Stamp(5,p,54+137*lift,4+6*lift,-.123f,Pearl,.064f*idle+.26f*lift+.23f*flash);
        if(tier==2){
            front.Stamp(5,p,118+117*lift,20+14*lift,-.123f,Orchid,.037f*idle+.048f*lift);
            front.Stamp(2,p,70,83,angle+.22f-.68f*flash,Pearl,.18f*flash);
        }
        // Two very small metal catches on the spindles, only while turning.
        var pole=Vector2.FromAngle(angle+PI*.5f);
        front.Star(p-pole*74,13+18*lift,Champagne,.41f*Pulse(age,.38f,.085f)*cast,angle);
        front.Star(p+pole*94,17,Ice,.59f*Pulse(age,1.08f,.11f)*cast,angle);
    }

}

using Godot;
using static System.MathF;
using RS=Godot.RenderingServer;
namespace AstraRegent;

// The sole seal belongs to the armillary. No actor part owns a seal.
internal sealed partial class MeridianSeal : IDisposable
{
    readonly Rid item;
    readonly ShaderMaterial material;
    readonly Vector2[] corners=new Vector2[4];
    static readonly Vector2[] tex=[new(0,0),new(1,0),new(1,1),new(0,1)];
    static readonly Color[] white=[Colors.White];
    static readonly int[] triangles=[0,1,2,0,2,3];
    bool visible;
    float start=-40,end=0,forced=-20,initial,power,angle,radius;
    float lifted,initialLift,dropFrom;
    Vector2 center,extent;
    internal Vector2 Center=>center;
    internal Vector2 Extent=>extent;
    internal bool Drawn {get;private set;}
    internal float Glow=>power;
    internal MeridianSeal(Rid parent,Shader shader){
        material=new ShaderMaterial{Shader=shader};
        item=RS.CanvasItemCreate();
        RS.CanvasItemSetParent(item,parent);
        RS.CanvasItemSetDrawIndex(item,1);
        RS.CanvasItemSetMaterial(item,material.GetRid());
    }
    internal void Ignite(float t,int tier){
        start=t;
        end=t+2.52f*(tier==0?.82f:1);
        forced=end;
        initialLift=lifted;
        initial=visible?power:0;
        if(!visible)angle=0;
        radius=154f*(tier==0?.87f:1);
    }
    internal void Fold(float t){
        if(t<end&&t<forced){forced=t;dropFrom=lifted;}
    }
    static float Ease(float x){
        x=Math.Clamp(x,0,1);
        return x*x*(3-2*x);
    }
    internal float Lift(float t){
        if(forced<end&&t>=forced)return lifted=dropFrom*(1-Ease((t-forced-.09f)/.39f));
        if(t>=end)return lifted=0;
        float u=(t-start)/(end-start);
        float f=initialLift+(1-initialLift)*Ease(u/.252f);
        return lifted=f*(1-Ease((u-.737f)/.263f));
    }
    internal void Paint(MeridianRig rig,float t,float dt,Transform2D transform,int tier){
        Drawn=false;
        float age=t-start,duration=end-start;
        if(t>=end||t>=forced+.195f||age<0){
            if(visible){RS.CanvasItemClear(item);visible=false;}
            power=0;return;
        }
        float phase=age/duration;
        float open=Ease((phase-.102f)/.241f);
        float close=Ease((phase-.598f)/.225f);
        float release=Ease((t-forced)/.195f);
        float draw=(initial+(1-initial)*open)*(1-close)*(1-release);
        float breath=Ease(phase/.32f)*(1-Ease((phase-.32f)/.17f));
        power=draw;
        float flare=Exp(-Pow((phase-.29f)/.082f,2))+Exp(-Pow((phase-.79f)/.084f,2))*.4f;
        float size=radius*(.055f+.945f*draw)*(1+.027f*breath);
        float alpha=Ease(draw/.32f)*.97f;
        if(tier==0)alpha*=.68f;
        const float step=.25f;
        angle+=dt*(step+1.43f*(1-draw))*(tier==0?.28f:1);
        // Draw only in the free interval above the palm, under the
        // floating sphere and clear of the moving outline of the hair.
        float top=rig.OrbBottom+7f,bottom=rig.PalmTop-7f;
        float room=(bottom-top)*.5f;
        if(room<2){alpha=0;size=0;}
        var point=new Vector2(rig.StarPoint.X-18*draw,(top+bottom)*.5f);
        var ext=new Vector2(size*1.17f,Max(.01f,Min(size*.62f,room)));
        if(alpha>.006f){
            ext.X=rig.FitHalfWidth(point,ext.X,ext.Y);
            if(ext.X<1||point.Y-ext.Y<rig.OrbBottom+6.9f||point.Y+ext.Y>rig.PalmTop-6.9f)alpha=0;
        }
        center=point;extent=ext;
        Drawn=alpha>=.006f;
        corners[0]=point-ext;
        corners[1]=point+new Vector2(ext.X,-ext.Y);
        corners[2]=point+ext;
        corners[3]=point+new Vector2(-ext.X,ext.Y);
        visible=true;
        var energy=new Vector4(alpha,angle,draw,flare);
        RS.CanvasItemSetTransform(item,transform);
        RS.CanvasItemClear(item);
        if(!Drawn)return;
        material.SetShaderParameter("envelope",energy);
        material.SetShaderParameter("cast_progress",phase);
        RS.CanvasItemAddTriangleArray(item,triangles,corners,white,tex);
    }
    public void Dispose(){
        RS.FreeRid(item);
        material.Dispose();
    }
}

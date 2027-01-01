using Godot;
using static System.MathF;
namespace AstraRegent;

internal sealed partial class AstralWings
{
    static readonly Color Pearl=new("fffbf5"),Gold=new("ffd784"),Honey=new("fff1bd"),Ice=new("94d8ff"),
        Lilac=new("bb91ff"),Frost=new("d5bcff"),Bright=new("8aeaff"),Violet=new("806de1"),Mist=new("9f95f9");
    static readonly Color[] Hues=[new("ffc46c"),new("94ceff"),new("d4b4ff"),new("fff1b9"),new("98edff"),new("ffd995")];
    float filled,join,veil,shine,ray,phaseTime,fade,volume,level,opacity;
    bool gain,pay,crossed;
    int sampleCount,visual;
    readonly Vector2[] curve=new Vector2[15];
    readonly Sparks points=new();
    readonly float[] brightness=new float[5];
    static Color Fade(Color c,float a)=>new(c,Clamp01(a));
    void Pose(){
        gain=last<balance&&age<1.96f;pay=last>balance&&age<1.86f;
        var u=pay?Ease(.41f,1.10f,age):gain?Ease(.021f,.706f,age):1f;
        level=Mix(last,balance,u);
        crossed=pay&&last>=6&&balance<6;
        var n=crossed?last:level;
        filled=Ease(5,12,n);join=Ease(5,6,n);
        volume=Clamp01(Log(1+Math.Max(0,n-12)/20)*.52f);
        veil=Ease(6,12,n)*(.66f+.34f*Ease(10.85f,12,n));
        float fume=Window(firstAge,.03f,.255f,.29f,.57f);
        shine=Window(firstAge,.294f,.676f,.786f,1.73f);
        ray=Window(firstAge,.235f,.62f,1.03f,1.94f);
        fade=crossed?1-Ease(.39f,1.013f,age):1;
        var shock=pay?Window(age,.17f,.5f,.6f,1.03f):0;
        float strength=soft?.35f:1;
        phaseTime=soft?time*.53f:time;
        foreach(var b in wings)b.Solve(phaseTime,filled,volume,fume*strength,shine*strength,shock*strength,firstAge,strength,stance,effort);
        // Once the spent points have faded, stop iterating their addresses;
        // the wing spars and single handoff have independent clocks.
        visual=pay&&age<.62f?last:balance;
        sampleCount=Math.Min(visual,quality==2?MaxStars:quality==1?2050:770);
        opacity=(quality==2?1f:quality==1?.88f:.71f)*(1-.19f*Clamp01(effort));
    }
    // Five quadratic web panels are rebuilt in place. Topology and UV arrays
    // survive across frames; no image sequence or per-star scene nodes.
    sealed class Mesh{
        const int U=10,V=16,Stride=(U+1)*(V+1),Size=5*Stride;
        readonly Vector2[] xy=new Vector2[Size],uv=new Vector2[Size];
        readonly Color[] tint=new Color[Size],mist=new Color[Size];
        readonly int[] ix=new int[5*U*V*6];
        static readonly Color Iris=new("8975da"),Blue=new("8fb5ed"),Depth=new("514596"),Star=new("e1d7ff");
        public Mesh(){
            int n=0;
            for(int j=0;j<5;j++)for(int v=0;v<V;v++)for(int u=0;u<U;u++){
                int a=j*Stride+v*(U+1)+u,b=a+U+1;
                ix[n++]=a;ix[n++]=a+1;ix[n++]=b;ix[n++]=a+1;ix[n++]=b+1;ix[n++]=b;
            }
        }
        public void Paint(Node2D canvas,Wing wing,float a,float power,float breath,float volume,float flash,float[] lit){
            float w=wing.Near?1.05f:.76f;
            float incline=wing.Near?-.182f:-.248f;
            float roll=wing.Near?.026f:-.04f;
            float det=w-incline*roll;
            float phase=Sin(breath*.79f+wing.Sign*.3f);
            for(int j=0;j<5;j++){
                float visibility=lit[j]*a;
                for(int y=0;y<=V;y++){
                    float v=y/(float)V;
                    for(int x=0;x<=U;x++){
                        float u=x/(float)U;
                        int i=j*Stride+y*(U+1)+x;
                        var pos=wing.Web(j,u,v);
                        xy[i]=pos;
                        var d=(pos-wing.Wrist)/wing.Span;
                        float sx=(d.X-d.Y*roll)*wing.Sign/det;
                        float sy=(w*d.Y-incline*d.X)/det;
                        uv[i]=new Vector2(Clamp01((sx+239-16*wing.Sign*phase)/477),Clamp01((sy+126-10*Sin(.66f*breath))/431));
                        float rib=Pow(Abs(2*u-1),6)*.16f;
                        float rim=Ease(.74f,.997f,v);
                        float glint=.11f*Bell(v,flash*1.62f-.19f,.15f);
                        float joint=.48f*(1-Ease(.0f,.38f,v));
                        float glow=joint+.27f*rim+rib+glint;
                        var ink=Depth.Lerp(Iris,.63f+.21f*phase).Lerp(Blue,.78f*rim+.13f*joint);
                        var color=ink.Lerp(Star,Clamp01(glow*.85f));
                        float inner=j==4?1f-.67f*Ease(.57f,.99f,u)*Ease(.26f,.97f,v):1f;
                        tint[i]=Fade(color,visibility*inner*(.31f+.36f*glow+.11f*volume));
                        mist[i]=Fade(new Color(1.12f,1.21f,1.27f),visibility*inner*(.86f+.16f*volume+.21f*power));
                    }
                }
            }
            RenderingServer.CanvasItemAddTriangleArray(canvas.GetCanvasItem(),ix,xy,tint);
            RenderingServer.CanvasItemAddTriangleArray(canvas.GetCanvasItem(),ix,xy,mist,uv,null,null,atlas!.Field.GetRid());
        }
    }
    // Reusable triangle fans. The CPU budget is bounded even for debug balances
    // in the millions. Logical Stars and spending never use the sample count.
    sealed class Sparks {
        int n;
        int[] ix=Array.Empty<int>();
        Vector2[] verts=Array.Empty<Vector2>();
        Color[] color=Array.Empty<Color>();
        public void Begin(int need){
            n=0;
            if(verts.Length>=need*9&&verts.Length<=(need*4+64)*9)return;
            int cap=64;
            while(cap<need)cap*=2;
            verts=new Vector2[cap*9];color=new Color[cap*9];ix=new int[cap*24];
            for(int i=0;i<cap;i++)for(int j=0;j<8;j++){
                int k=24*i+j*3;
                ix[k]=9*i;ix[k+1]=9*i+1+j;ix[k+2]=9*i+1+((j+1)&7);
            }
        }
        public void Add(Vector2 p,float r,Color col,float a,float rot=0){
            if(a<.009f||r<.23f||n*9+8>=verts.Length)return;
            int start=n*9;
            var x=new Vector2(Cos(rot),Sin(rot))*r;
            var y=x.Orthogonal()*1.30f;
            var m=(x+y)*.197f;var l=(x-y)*.197f;
            verts[start]=p;
            verts[start+1]=p+x;verts[start+2]=p+m;verts[start+3]=p+y;verts[start+4]=p-l;
            verts[start+5]=p-x;verts[start+6]=p-m;verts[start+7]=p-y;verts[start+8]=p+l;
            var light=Fade(col,a);
            color[start]=Fade(Pearl,a);for(int j=1;j<=8;j++)color[start+j]=light;
            n++;
        }
        public void Submit(Node2D g){
            if(n==0)return;
            // Never leave a triangle from a preceding frame active.
            Array.Clear(verts,n*9,verts.Length-n*9);
            RenderingServer.CanvasItemAddTriangleArray(g.GetCanvasItem(),ix,verts,color);
        }
    }
    void Glow(Node2D g,Vector2 p,float r,Color ink,float a){
        if(a<.006f||r<=.0f)return;
        var d=new Vector2(r,r);
        g.DrawTextureRect(atlas!.Halo,new Rect2(p-d,d*2),false,Fade(ink,a));
    }
    void Qline(Node2D g,Vector2 a,Vector2 ctrl,Vector2 b,Color color,float opacity,float width){
        if(opacity<.009f)return;
        for(int i=0;i<curve.Length;i++)curve[i]=Quad(a,ctrl,b,i/(float)(curve.Length-1));
        g.DrawPolyline(curve,Fade(color,opacity),width,true);
    }
    void Spar(Wing b,Vector2 a,Vector2 c,Vector2 end,Color ink,float power,float width){
        if(power<.01f)return;
        if(!soft)Qline(rear!,a,c,end,Violet,power*.29f,width*4.4f);
        Qline(rear!,a,c,end,Mist,power*.53f,width*2.08f);
        Qline(rear!,a,c,end,ink,power*.96f,width);
    }
    void Surface(Wing b,float amount,float alpha){
        if(join<.001f||alpha<.002f)return;
        float a=alpha*join;
        float skin=a*(soft?.62f:1f)*(.033f+.90f*veil)*(b.Near?1f:.84f);
        float Finger(int j)=>j==5?1:Clamp01(amount-AtFinger[j]);
        for(int j=0;j<5;j++){
            float x=Finger(j),y=Finger(j+1);brightness[j]=Clamp01(.49f+.17f*(x+y)+.17f*x*y);
        }
        if(skin>.008f)b.Skin.Paint(rear!,b,skin,shine,phaseTime,volume,firstAge,brightness);
        var w=b.Wrist;
        var faint=a*(1-veil);
        if(faint>.005f){
            Qline(rear!,b.Root,b.Path0,b.Elbow,Honey,faint*.76f,1.34f);
            Qline(rear!,b.Elbow,b.Path1,w,Honey,faint*.76f,1.34f);
            int prev=-1;
            for(int j=0;j<5;j++)if(Finger(j)>.001f){
                if(prev>=0)Qline(rear!,b.Ends[prev],((b.Ends[prev]+b.Ends[j])*.5f).Lerp(w,.27f),b.Ends[j],Lilac,.41f*faint*Min(Finger(prev),Finger(j)),1.12f);
                prev=j;
            }
        }
        float bone=a*veil;
        Spar(b,b.Root,b.Path0,b.Elbow,Honey,.96f*bone,2.4f);
        Spar(b,b.Elbow,b.Path1,w,Pearl,.96f*bone,2.45f);
        if(bone>.01f){
            Qline(rear!,b.Root,b.Path0+new Vector2(0,14*b.Span),b.Elbow+new Vector2(0,7),Lilac,.8f*bone,1.45f);
            Qline(rear!,b.Elbow+new Vector2(0,7),b.Path1+new Vector2(6*b.Sign,17)*b.Span,w,Ice,.8f*bone,1.29f);
            Qline(rear!,w,b.Digit+new Vector2(6*b.Sign,19),b.Digit,Honey,1f*bone,1.49f);
            Qline(rear!,w,b.Digit+new Vector2(-13*b.Sign,21),b.Digit,Frost,.81f*bone,1.26f);
            Glow(rear!,b.Digit,10,Ice,.43f*bone);Glow(rear!,b.Elbow,24,Frost,.5f*bone);
        }
        for(int j=0;j<5;j++){
            var p=b.Ends[j];var c=b.Ends[j+1];float x=Finger(j);float y=Finger(j+1);
            if(faint*x>.01f)Qline(rear!,w,b.Ribs[j],p,Honey,.81f*faint*x,1.46f);
            Spar(b,w,b.Ribs[j],p,j==0?Honey:Frost,(.31f+.69f*x)*bone,j==0?2.25f:1.59f);
            if(j==0)Qline(rear!,w,b.Ribs[0]+new Vector2(1,-11),p,Honey,bone*.67f,1.28f);
            float bridge=a*(.55f+.45f*x*y);
            if(x*y>0)Qline(rear!,p,b.Hems[j],c,Ice,bridge*.47f*(1-veil),1.03f);
            if(veil>0){
                if(!soft)Qline(rear!,p,b.Hems[j],c,Lilac,bridge*veil*.38f,4.21f);
                Qline(rear!,p,b.Hems[j],c,new Color("d1e5ff"),bridge*veil*.92f,1.57f);
                Qline(rear!,p.Lerp(w,.048f),b.Hems[j].Lerp(w,.074f),c.Lerp(w,.048f),Ice,bridge*veil*.46f,1f);
            }
            if(ray>.015f&&!soft){
                var u=(firstAge-.332f-.032f*j)/.49f;
                TraceLight(rear!,w,b.Ribs[j],p,u,.39f,Pearl,3.1f,ray*.93f*a);
                Glow(rear!,p,62,Honey,Bell(u,1,.225f)*.64f*a);
            }
            int flecks=quality==2?28:quality==1?12:0;
            for(int k=0;k<flecks;k++){
                int seed=j*59+303+k+b.Sign*18;
                var at=b.Web(j,Rand(seed),Sqrt(Rand(seed+161)));
                points.Add(at,.74f+1.04f*Rand(seed+297),k%4!=0?Pearl:Honey,skin*(.48f+.27f*volume+.18f*Sin(1.61f*time+k)));
            }
        }
        if(shine>.001f){
            Glow(rear!,w,86,Frost,.41f*shine*a);Glow(rear!,b.Elbow,91,Lilac,.26f*shine*a);
        }
    }
}

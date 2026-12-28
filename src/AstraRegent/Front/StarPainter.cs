using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static readonly Dictionary<string,ImageTexture> art=new();
    static readonly Color Milk=Col("fff6dc"),Ice=Col("aee4ff"),Pearl=Col("deddfc"),Bright=Col("ffe19c");
    static Texture2D Texture(string name)
    {
        if(art.TryGetValue(name,out var cached)&&GodotObject.IsInstanceValid(cached))return cached;
        return FrontStills.Load(name);
    }
    static bool Soft=>AstraSettings.Current.FxTier==0;
    static float Clock=>(Time.GetTicksMsec()%10800000)/1000f;
    static float Wave(float t)=>.5f+.5f*MathF.Sin(t);
    static Color Alpha(Color c,float a)=>new(c.R,c.G,c.B,Math.Clamp(a,0,1));
    static void Stamp(Control c,string name,Vector2 p,float radius,Color tone){
        if(radius>0&&tone.A>.002f)c.DrawTextureRect(Texture(name),new Rect2(p-Vector2.One*radius,Vector2.One*(radius*2)),false,tone);
    }
    static void Light(Control c,Vector2 p,float r,Color color,float power=1)=>Stamp(c,"glow",p,r,Alpha(color,power));
    static void Fire(Control c,Vector2 p,float r,Color color,float power=1)=>Stamp(c,"nova",p,r,Alpha(color,power));
    static void Rosette(Control c,Vector2 p,float r,Color tone,int count=6,float angle=0){
        c.DrawArc(p,r,0,Mathf.Tau,84,tone,1.5f,true);
        for(int j=0;j<count;j++){
            var v=Vector2.FromAngle(j*Mathf.Tau/count+angle);
            var a=p+v*r;
            c.DrawLine(a-v*5,a+v*7,tone,1.3f,true);
            Star(c,a.X,a.Y,5,tone);
        }
    }
    static void Ellipse(Control c,Vector2 p,Vector2 radius,float angle,Color color,float weight=1,float start=0,float end=Mathf.Tau,int steps=110)
    {
        var pts=new Vector2[steps+1];
        for(int i=0;i<=steps;i++)pts[i]=p+(Vector2.FromAngle(start+(end-start)*i/steps)*radius).Rotated(angle);
        c.DrawPolyline(pts,color,weight,true);
    }
    static void Compass(Control c,Vector2 p,float r,float a,float angle=0)
    {
        var rim=Alpha(Gold,a);
        Rosette(c,p,r,rim,8,angle);
        c.DrawArc(p,r*.944f,0,Mathf.Tau,128,Alpha(Pearl,.65f*a),1.1f,true);
        c.DrawArc(p,r*.875f,0,Mathf.Tau,128,rim,1.6f,true);
        for(int i=0;i<96;i++){
            var u=Vector2.FromAngle(Mathf.Tau*i/96f+angle);
            float length=i%12==0?.155f:i%3==0?.085f:.042f;
            c.DrawLine(p+u*(r*.993f),p+u*(r*(.993f-length)),rim,i%12==0?2f:1f,true);
        }
    }
    static SystemFont? song,latin;
    static Font Face(bool english)
    {
        if(english)return latin??=new SystemFont{FontNames=new[]{"Georgia","Times New Roman"}};
        return song??=new SystemFont{FontNames=new[]{"Noto Serif SC","Microsoft YaHei","Noto Sans CJK SC"},FontWeight=600};
    }
    static void Print(Control c,Vector2 p,string message,int size,float w,Color col,bool english=false,HorizontalAlignment align=HorizontalAlignment.Center)
    {
        var f=Face(english);
        while(size>15&&f.GetStringSize(message,HorizontalAlignment.Left,-1,size).X>w)size--;
        var a=p+new Vector2(align==HorizontalAlignment.Center?-w*.5f:0,size*.36f);
        c.DrawString(f,a+new Vector2(0,3),message,align,w,size,Alpha(Ink,col.A*.88f));
        c.DrawString(f,a,message,align,w,size,col);
    }
    static void HaloMark(Control c,Vector2 p,float radius,Color metal,float rotation=0){
        float a=rotation;
        var main=Vector2.FromAngle(a)*radius;
        var side=main.Orthogonal()*.7f;
        foreach(var sign in new[]{1,-1}){
            var tip=p+main*sign;var tip2=p+side*sign;
            c.DrawColoredPolygon(new Vector2[]{p,tip,p+side*.2f*sign},metal);
            c.DrawColoredPolygon(new Vector2[]{p,tip,p-side*.2f*sign},Alpha(Ivory,metal.A*.88f));
            c.DrawColoredPolygon(new Vector2[]{p,tip2,p+main*.14f*sign},Alpha(Ivory,metal.A*.88f));
            c.DrawColoredPolygon(new Vector2[]{p,tip2,p-main*.14f*sign},metal);
        }
    }
    static void SkyDots(Control c,Vector2 s,int count,int seed,Color hue,float amount)
    {
        var r=new Random(seed);
        for(int i=0;i<count;i++){
            Vector2 pos=new(r.NextSingle()*s.X,r.NextSingle()*s.Y);
            var a=.13f+r.NextSingle()*.78f;
            if(i%18==0)Fire(c,pos,5+r.NextSingle()*12,hue,.83f*amount);
            else c.DrawCircle(pos,.5f+r.NextSingle()*1.1f,Alpha(hue,a*amount),true,-1,true);
        }
    }
    static void PaintCover(Control c,Vector2 s,string key,Color color)
    {
        var tex=Texture(key);
        float f=Math.Max(s.X/tex.GetWidth(),s.Y/tex.GetHeight());
        var dim=tex.GetSize()*f;
        c.DrawTextureRect(tex,new Rect2((s-dim)*.5f,dim),false,color);
    }
    static void PaintFill(Control c,Vector2 s,string key,Color color)=>c.DrawTextureRect(Texture(key),new Rect2(Vector2.Zero,s),false,color);
    static void FineGrain(Control c,Vector2 p,int count,float period,float range,Color hue,float t)
    {
        for(int i=0;i<count;i++){
            float k=Mathf.PosMod((i+1)*.618034f+t/period,1);
            float a=Mathf.Tau*Mathf.PosMod((i+1)*.30957f,1f)+k*1.8f;
            float r=range*(.33f+.67f*Wave(i*137.34f));
            var pt=p+new Vector2(MathF.Sin(a)*r*.7f,(.5f-k)*r);
            Fire(c,pt,6+5*Wave(i*127),hue,.7f*MathF.Sin(k*Mathf.Pi));
        }
    }
    static void Animated(Lease skin,Control? owner,Action<Control,Vector2,float> action,bool behind=false,int rate=30)
    {
        if(owner==null||tree==null)return;
        var layer=skin.Layer(owner,(c,s)=>action(c,s,Clock),false,behind);
        if(layer==null)return;
        var source=tree;ulong last=0;
        void Repaint(){
            if(!skin.Active||!Live(layer)||!layer.IsVisibleInTree())return;
            ulong now=Time.GetTicksMsec();
            if(now-last<(ulong)(1000/(Soft?Math.Min(12,rate):rate)))return;
            last=now;layer.QueueRedraw();
        }
        source.ProcessFrame+=Repaint;
        skin.Retain(()=>source.ProcessFrame-=Repaint);
    }
}

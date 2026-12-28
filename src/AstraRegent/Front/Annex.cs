using Godot;
namespace AstraRegent;
internal static partial class MoonInterface
{
    // The moon phase scale is ornamental, independent of the run clock.
    static void Phases(Control c,Vector2 origin,float size,int count,float start,float angle,float radius=16)
    {
        for(int i=0;i<count;i++){
            var u=Vector2.FromAngle(start+angle*i/(count-1));
            var p=origin+u*size;
            c.DrawCircle(p,radius+3,Ink);c.DrawArc(p,radius+2,0,Mathf.Tau,45,Brass,1.3f,true);
            float a=(i/(float)(count-1)-.5f)*2;
            if(Math.Abs(a)<.01f){
                c.DrawCircle(p,radius,Milk);Light(c,p,46,Bright,.34f);Fire(c,p,radius*.91f,Gold);
            }else{
                float sign=a<0?1:-1;
                var poly=new Vector2[42];
                for(int j=0;j<=20;j++){
                    float q=-Mathf.Pi/2+j*Mathf.Pi/20;
                    float v=MathF.Sin(q)*radius,h=MathF.Cos(q)*radius;
                    poly[j]=p+new Vector2(h*sign,v);
                    poly[41-j]=p+new Vector2(h*sign*(Math.Abs(a)*1.73f-1),v);
                }
                // Do not feed duplicate tip vertices to triangulation.
                c.DrawColoredPolygon(poly.Where((v,j)=>j!=0&&j!=21).ToArray(),Gold);
            }
        }
    }
    static void SetupHall(Lease skin){
        var n=skin.Host;
        var layer=skin.Layer(n,(c,s)=>{
            PaintFill(c,s,"sanctum",Col("6e7490"));
            c.DrawRect(new Rect2(Vector2.Zero,s),Col("090b25a3"));
            SkyDots(c,s,240,919,Milk,.67f);
            Compass(c,new(s.X/2,s.Y*.60f),720,.29f,.225f);
        });
        Animated(skin,layer,(c,s,t)=>{
            foreach(float sign in new[]{1f,-1f}){
                var p=s*new Vector2(.5f+.37f*sign,.225f);
                Fire(c,p,30+13*Wave(t*1.8f),Ice,.9f);
                var lamp=s*new Vector2(.5f+.473f*sign,.444f);
                Light(c,lamp,74+10*Wave(t*2.3f),Ice,.26f);
            }
        },false,15);
    }
    static void TimelineSky(Lease skin){
        var n=skin.Host;
        skin.Layer(n,(c,s)=>{
            PaintFill(c,s,"dragon-sky",Col("81879f"));SkyDots(c,s,288,183,Pearl,.58f);
            var p=s*.5f;
            Compass(c,p,409,.32f,-.5f);
            Ellipse(c,p,new Vector2(652,266),.28f,Col("b698cd62"));
            Ellipse(c,p,new Vector2(543,290),-.44f,Col("e7c58959"));
            Phases(c,p,457,7,-2.45f,1.75f,11);
        });
    }
    static void Coda(Lease skin){
        // Leave both the game's result text and the project defeat animation in front.
        var n=skin.Host.GetNodeOrNull<Control>("Backstop");
        if(n==null)return;
        Animated(skin,n,(c,s,t)=>{
            float intensity=n.SelfModulate.A;
            if(intensity<.05f)return;
            var p=s*.5f;
            c.DrawTextureRect(Texture("dragon-sky"),new Rect2(Vector2.Zero,s),false,new Color(.59f,.53f,.72f,intensity*.70f));
            Compass(c,p,382,.29f*intensity,t*.017f);
            Ellipse(c,p,new Vector2(599,183),-.29f,Alpha(Gold,.31f*intensity));
            if(!Soft)foreach(float sign in new[]{-1f,1f})
                FineGrain(c,p+new Vector2(534*sign,0),18,9,594,Pearl,t+sign);
        },false,18);
    }
}

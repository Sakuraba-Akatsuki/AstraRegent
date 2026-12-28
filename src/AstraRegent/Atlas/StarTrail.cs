using Godot;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class Chart
    {
        static GradientTexture2D? pin,roomShadow;
        static void ShadeRoom(Control c,Vector2 at,float radius){
            if(!GodotObject.IsInstanceValid(roomShadow)){
                roomShadow=new GradientTexture2D{
                    Width=160,Height=160,Fill=GradientTexture2D.FillEnum.Radial,
                    FillFrom=new(.5f,.5f),FillTo=new(1,.5f),
                    Gradient=new Gradient{Offsets=[0,.26f,.46f,.61f,.82f,1],
                        Colors=[Colors.White,new(1,1,1,.98f),new(1,1,1,.86f),
                            new(1,1,1,.50f),new(1,1,1,.108f),new(1,1,1,0)]}
                };
            }
            var extent=Vector2.One*(radius*1.96f);
            c.DrawTextureRect(roomShadow,new Rect2(at-extent,2*extent),false,Col("050b1bd7"));
        }
        static void Pin(Control c,Vector2 p,float radius,Color color){
            if(!GodotObject.IsInstanceValid(pin)){
                pin=new GradientTexture2D{
                    Width=48,Height=48,Fill=GradientTexture2D.FillEnum.Radial,
                    FillFrom=new(.5f,.5f),FillTo=new(1,.5f),UseHdr=false,
                    Gradient=new Gradient{Offsets=[0,.27f,.385f,.51f,.67f,1],
                        Colors=[Colors.White,Colors.White,new(1,1,1,.91f),new(1,1,1,.28f),
                            new(1,1,1,.094f),new(1,1,1,0)]}
                };
            }
            c.DrawTextureRect(pin,new Rect2(p-new Vector2(radius,radius),Vector2.One*(2*radius)),false,color);
        }
        static void PaintTrail(Control c,Wire edge,int order,bool hit,bool exit,bool done,bool next,bool legendOn,bool preview){
            // One set of positions per edge. Progress and preview are expressed
            // through size, value and warmth, including at reduced effect levels.
            var hue=hit?(exit?Col("fdd7ae"):Col("fff1c2")):
                done?Col("deb672"):next?Col("8effed"):Col("d5d6ec");
            float opacity=legendOn?(done?.48f:.24f):
                preview?hit?(exit?.92f:1):done?.55f:next?.79f:.19f:
                order==1?1f:.56f;
            float size=hit?(exit?7.1f:9.3f):next?9.1f:done?6.5f:5.5f;
            if(preview&&!done&&!hit)size*=.90f;
            var dots=edge.Dots;
            if(next&&!legendOn&&dots.Length>1){
                var path=hit?Col("fff3b1"):Col("65f6e5");
                c.DrawPolyline(dots,Col("051025c9"),6.8f,true);
                c.DrawPolyline(dots,Alpha(path,.49f),2.6f,true);
            }
            int offset=(edge.A.Model.coord.col+edge.B.Model.coord.row)%4;
            for(int i=0;i<dots.Length;i++){
                int cadence=(i+offset)%4;
                float r=size*(cadence switch{0=>1.13f,2=>1f,_=>.89f});
                Pin(c,dots[i],r+3.6f,Alpha(Col("0a081b"),Math.Min(.92f,opacity*1.06f)));
                Pin(c,dots[i],r,Alpha(hue,opacity*(cadence==0?1:.94f)));
                if(cadence==0&&(hit||next)&&!legendOn)
                    Pin(c,dots[i],r*.55f,Alpha(Col("ffffee"),opacity));
            }
        }
        static void BrushLoop(Control c,Vector2 at,float radius,float opacity){
            // A single tapered pen gesture with an open overlap. The symbol
            // stays readable at the centre, even over a very bright nebula.
            const int steps=80;
            var outline=new Vector2[steps+1];
            var widths=new float[steps+1];
            for(int i=0;i<=steps;i++){
                float t=i/(float)steps;
                float a=-.56f+Mathf.Tau*1.098f*t;
                float wobble=1+.019f*MathF.Cos(3*a+.32f)+.011f*MathF.Sin(6*a)-.008f*MathF.Cos(9*a);
                var pt=Vector2.FromAngle(a)*new Vector2(1.035f,.932f)*radius*wobble;
                outline[i]=at+pt.Rotated(-.19f)+new Vector2(5*(t-.5f),7.7f*(.5f-t));
                float weight=3.9f+1.35f*MathF.Sin(2*a+.12f)+.51f*MathF.Sin(5*a);
                widths[i]=Math.Max(.4f,weight*Mathf.SmoothStep(0,.075f,t)*(1-Mathf.SmoothStep(.85f,1,t)));
            }
            c.DrawPolyline(outline,Alpha(Col("0a101e"),opacity*.8f),6.8f,true);
            for(int i=1;i<=steps;i++){
                var v=(outline[i]-outline[i-1]).Normalized()*.44f;
                c.DrawLine(outline[i-1]-v,outline[i]+v,Alpha(Col("ffda79"),opacity),widths[i],true);
            }
        }
    }
}

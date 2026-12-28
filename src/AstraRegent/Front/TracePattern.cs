using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    sealed partial class ScopeSession
    {
        // Points and rays sit on the optical axis once the motion of the barrel
        // has settled. The constellation never scales independently of the glass.
        void TracePattern(Control c){
            if(!HasPattern||Soft||chartAge<.52f)return;
            var shape=Constellations[target];
            float u=Sat((chartAge-.677f)/.615f);
            float walk=u*u*(3-2*u)*.28f+.72f*u;
            // As the engraving grows, put the glints away before the two light passes overlap.
            float joined=1-Ramp(1.309f,1.503f,chartAge);
            float glints=target==2?.90f:1f;
            float incoming=Ramp(.526f,.681f,chartAge);
            float k=pose.K;
            var warm=Col("f1ce96");
            var cold=Col("b9d3ec");
            var white=Col("f7ead3");
            var center=pose.Center;
            if(joined>.001f&&walk>.0001f){
                foreach(var link in shape.Edges){
                    var a=shape.Pins[link.A];var b=shape.Pins[link.B];
                    if(walk<=a.Time)continue;
                    float f=Sat((walk-a.Time)/(b.Time-a.Time));
                    var start=center+a.At*k;
                    var end=center+a.At.Lerp(b.At,f)*k;
                    var travel=end-start;
                    if(travel.LengthSquared()<.08f)continue;
                    float w=Math.Max(.86f,1.27f*k);
                    c.DrawLine(start,end,Alpha(warm,.057f*joined),w*3.85f,true);
                    c.DrawLine(start,end,Alpha(warm,.211f*joined),w*1.72f,true);
                    c.DrawLine(start,end,Alpha(white,.525f*joined),w,true);
                    if(f<.9999f){
                        var tangent=(b.At-a.At).Normalized();
                        var side=new Vector2(-tangent.Y,tangent.X);
                        var tail=end-tangent*Math.Min(travel.Length(),23*k);
                        c.DrawLine(tail,end,Alpha(Milk,.32f),w*1.31f,true);
                        Light(c,end,20*k,warm,.38f*glints);
                        Fire(c,end,16*k,Milk,.65f*glints);
                        for(int i=0;i<8;i++){
                            float p=D(19*link.B+8*i);
                            var pt=end-tangent*(p*24*k)+side*(p*(D(47*link.B+11*i)-.5f)*12*k);
                            c.DrawCircle(pt,Math.Max(.6f,1.34f*k*(1-p)),Alpha(i%3==0?cold:warm,.77f*(1-p)));
                        }
                    }
                }
            }
            for(int j=0;j<shape.Pins.Length;j++){
                var star=shape.Pins[j];
                float reveal=Ramp(.506f+.094f*star.Time,.608f+.095f*star.Time,chartAge);
                float touch=Ramp(-.012f,.009f,walk-star.Time)*Ramp(.658f,.701f,chartAge);
                float since=walk-star.Time;
                float flash=touch*(1-Ramp(.002f,.125f,since))*(1-Ramp(1.31f,1.52f,chartAge));
                var p=center+star.At*k;
                float glimmer=MathF.Pow(Wave(2.25f*seconds+j*2.399f),5);
                float active=joined*reveal;
                float idle=target==2?0:.195f*glimmer*Ramp(1.53f,1.93f,chartAge);
                if(active<.004f&&idle<.004f)continue;
                float power=(active*(.46f+touch*.09f+glimmer*.109f)+idle)*glints;
                float r=(j==0||star.Time>.98f?15.4f:11.3f)*k;
                Light(c,p,1.82f*r,touch>.5f?warm:cold,.33f*power);
                Fire(c,p,r*(1+flash*.33f),touch>.5f?white:cold,power);
                if(active>.02f){
                    c.DrawCircle(p,Math.Max(.88f,(1.52f+touch*.32f+flash*.47f)*k),Alpha(white,.69f*reveal*incoming*joined*glints));
                    if(flash>.001f){
                       Light(c,p,23*k,Gold,.30f*flash*glints);
                       Fire(c,p,16*k,Milk,.48f*flash*glints);
                       c.DrawArc(p,(5+12*(1-flash))*k,0,Mathf.Tau,32,Alpha(Gold,.32f*flash),1.03f,true);
                    }
                }
            }
            if(chartAge>1.25f&&chartAge<1.735f){
               float t=Sat((chartAge-1.25f)/.422f);
               float fade=Mathf.Sin(t*Mathf.Pi);
               float r=k*(137+44*Ramp(0,1,t));
               c.DrawArc(center,r,0,Mathf.Tau,128,Alpha(Gold,.45f*fade),1.2f,true);
               for(int i=0;i<4;i++){
                  var p=center+r*Vector2.FromAngle(i*Mathf.Tau/4+t*.42f);
                  Fire(c,p,k*17,Gold,.49f*fade);
               }
            }
        }
    }
}

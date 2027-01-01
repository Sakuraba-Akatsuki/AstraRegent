using Godot;
using static System.MathF;

namespace AstraRegent;

// 04 projection in actor-centred units. Elbow, wrist and five struts rotate
// in three dimensions; the scalloped web shares those same boundary curves.
internal sealed partial class AstralWings
{
    const int Slots=2048, MaxStars=Slots*2+12;
    const float Pi=MathF.PI, Tau=2*Pi, Deg=Pi/180;
    static readonly float Az=55*Deg, Pitch=9.5f*Deg;
    static readonly float Ca=Cos(Az),Sa=Sin(Az),Cp=Cos(Pitch),Sp=Sin(Pitch);
    static readonly float[] FingerLength=[232,270,268,242,224],Elevation=[.303f,-.129f,-.559f,-1.056f,-1.425f],
        SweepDelta=[-.051f,-.032f,-.066f,-.089f,-.109f],RibFlex=[-19,-7,1,9,16,7],
        RibBend=[.3f,-.17f,-.59f,-1.10f,-1.53f,-2.26f],RibY=[4,13,11,6,0,3],
        RimPull=[.416f,.41f,.35f,.27f],RimY=[4,7,8,10,5];
    static readonly int[] Order=[-1,0,3,1,4,2], AtFinger=[1,3,5,2,4];
    static readonly Vector2[] LooseL=[new(-141,-68),new(-245,-140),new(-175,46)],
        LooseR=[new(94,-125),new(180,-237),new(164,-65)];
    readonly record struct Address(int J,float U,float V);
    sealed class StarAtlas{
        public readonly Address[] Places=new Address[Slots*2];
        public readonly ImageTexture Field;
        public readonly GradientTexture2D Halo;
        public StarAtlas(){
            using var stream=typeof(AstralWings).Assembly.GetManifestResourceStream("Astra.Stars04")!;
            using var rd=new BinaryReader(stream);
            for(int i=0;i<Places.Length;i++)Places[i]=new(rd.ReadByte(),rd.ReadSingle(),rd.ReadSingle());
            byte[] b=rd.ReadBytes(522*484*4);
            if(b.Length!=522*484*4||stream.Position!=stream.Length)throw new InvalidDataException("Stars04 field");
            using var image=Image.CreateFromData(522,484,false,Image.Format.Rgba8,b);
            image.GenerateMipmaps();
            Field=ImageTexture.CreateFromImage(image);
            Halo=new GradientTexture2D{
                Width=80,Height=80,Fill=GradientTexture2D.FillEnum.Radial,
                FillFrom=new(.5f,.5f),FillTo=new(1f,.5f),
                Gradient=new Gradient{
                  Offsets=[0f,.112f,.26f,.49f,.76f,1f],
                  Colors=[Colors.White,new(1,1,1,.82f),new(1,1,1,.45f),new(1,1,1,.16f),new(1,1,1,.045f),new(1,1,1,0)]
                }
            };
        }
    }
    static StarAtlas? atlas;
    static float Clamp01(float x)=>Math.Clamp(x,0f,1f);
    static float Mix(float a,float b,float t)=>a+(b-a)*t;
    static float Ease(float a,float b,float u){var v=Clamp01((u-a)/(b-a));return v*v*(3-2*v);}
    static float Window(float u,float a,float b,float c,float d)=>Ease(a,b,u)*(1-Ease(c,d,u));
    static float Bell(float v,float peak,float width){var u=(v-peak)/width;return Exp(-u*u);}
    static float Rand(int key){double v=Math.Sin(key*737.87+12.3128)*48371;return (float)(v-Math.Floor(v));}
    static Vector2 Quad(Vector2 a,Vector2 b,Vector2 c,float u)=>a.Lerp(b,u).Lerp(b.Lerp(c,u),u);
    static Vector2 Bow(Vector2 a,Vector2 b,float offset){
        var d=(b-a).Normalized();return (a+b)*.5f+new Vector2(-d.Y,d.X)*offset;
    }
    static int Half(int n,int side)=>n/2+(side>0?n%2:0);
    static Vector3 Arm(Vector3 origin,float side,float length,float az,float el,float bank=0){
        var x=length*Cos(el);var z=length*Sin(el);
        return origin+new Vector3(side*(x*Cos(az)-z*Sin(az)*Sin(bank)),x*Sin(az)+z*Cos(az)*Sin(bank),z*Cos(bank));
    }
    sealed class Wing(int side){
        public readonly int Sign=side;
        public bool Near=>Sign<0;
        public Vector2 Root,Elbow,Wrist,Digit,Path0,Path1;
        public readonly Vector2[] Ends=new Vector2[6],Ribs=new Vector2[6],Hems=new Vector2[5];
        readonly Vector3[] rays=new Vector3[6];
        public float Span;
        public readonly Mesh Skin=new();
        public Vector2 Project(Vector3 pt,float face){
            // In the standing pose open the rear shoulder a little. The
            // seated pose uses the exact 55° / 9.5° / 12° calibration.
            float d=Sa*pt.X+Ca*pt.Y;
            var x=Ca*pt.X-Sa*pt.Y;
            return new(x+face*(.061f*pt.X+.74f*pt.Y),-Sp*d-Cp*pt.Z+face*(.118f*pt.X+.072f*pt.Y));
        }
        public void Solve(float t,float filled,float volume,float coil,float flare,float flick,float cycle,float soft,float posture,float cast){
            var wave=Sin(t*1.53f);var drift=Sin(t*1.53f-.40f);
            var sweep=12*Deg-.036f*posture;
            var inner=sweep+.437f+.04f*coil+.108f*(1-filled)+soft*.019f*wave;
            var outer=sweep-.393f-.2324f*coil-.0102f*(1-filled)+.022f*flick+soft*.024f*drift;
            float span=(.753f+.224f*filled+.051f*volume-.031f*flick)*(1-.08f*coil+.013f*flare);
            Span=span;
            var socket=new Vector3(17.45f*Sign,0,-3+.7f*soft*wave);
            var upper=Arm(socket,Sign,137*span,inner,.156f+.174f*filled-.142f*coil+.045f*flare+soft*.038f*wave+.038f*cast);
            var hinge=Arm(upper,Sign,180*span,outer,.751f+.092f*filled+.096f*coil-.032f*flick+soft*.023f*drift+.051f*cast);
            Root=Project(socket,posture);Elbow=Project(upper,posture);Wrist=Project(hinge,posture);
            for(int j=0;j<5;j++){
                float f=cycle-.022f*j;
                float tuck=Window(f,.03f,.265f,.28f,.63f),open=Window(f,.34f,.657f,.722f,1.29f);
                float after=Sin(t*1.53f-.65f-.21f*j);
                float elev=Elevation[j]+(j==4?.184f*tuck+.0059f*(1-filled):0)-(.201f-.042f*j)*(1-filled)
                         +soft*(-(.46f-.087f*j)*tuck+(.029f-.008f*j)*open-.071f*flick+.034f*after);
                float turn=sweep+SweepDelta[j]+soft*(tuck*(.088f-.025f*j)+.017f*after-.019f*open);
                rays[j]=Arm(hinge,Sign,FingerLength[j]*span*(.782f+.218f*filled),turn,elev,.083f+.013f*j);
            }
            rays[5]=socket+new Vector3(Sign*4,6,-47*span);
            for(int j=0;j<6;j++){
                var point=rays[j];Ends[j]=Project(point,posture);
                var c=hinge.Lerp(point,.51f);
                c.X+=Sign*RibFlex[j]*span*Sin(RibBend[j]);c.Z-=RibFlex[j]*span*Cos(RibBend[j]);c.Y-=span*RibY[j];
                Ribs[j]=Project(c,posture);
                if(j==5)continue;
                var mid=point.Lerp(rays[j+1],.5f).Lerp(hinge,j<4?RimPull[j]:(Near?.315f:.183f));
                mid.Y+=span*RimY[j];Hems[j]=Project(mid,posture);
            }
            Path0=Bow(Root,Elbow,Sign*10*span);Path1=Bow(Elbow,Wrist,-Sign*16*span);
            Digit=Project(Arm(hinge,Sign,43*span,sweep,1.624f-.28f*coil,.075f),posture);
        }
        public Vector2 Joint(int j)=>j==0?Wrist:Ends[Order[j]];
        public Vector2 Axis(float v)=>v<.497f?Quad(Wrist,Path1,Elbow,v/.497f):
            v<.89f?Quad(Elbow,Path0,Root,(v-.497f)/.393f):Root.Lerp(Ends[5],(v-.89f)/.11f);
        public Vector2 Web(int j,float u,float v){
            var l=Quad(Wrist,Ribs[j],Ends[j],v);
            var r=j==4?Axis(v):Quad(Wrist,Ribs[j+1],Ends[j+1],v);
            var rim=Quad(Ends[j],Hems[j],Ends[j+1],u);
            return l.Lerp(r,u)+(rim-Ends[j].Lerp(Ends[j+1],u))*v*v;
        }
        public Address Slot(int index)=>atlas!.Places[(Near?0:Slots)+index-6];
        public Vector2 Point(int i,float t,float join,float soft){
            if(i<6){
                var p=Joint(i);
                if(i>=3||join>.999f)return p;
                float a=i*1.71f+Sign*2.6f;
                var home=(Near?LooseL:LooseR)[i]+soft*new Vector2(14*Cos(.88f*t+a),12*Sin(1.24f*t+a)+7*Cos(.72f*t+4*a));
                return home.Lerp(p,join);
            }
            var q=Slot(i);float u=q.U;
            if(q.J==4)u*=Near?1-.405f*Ease(.47f,.94f,q.V):.48f-.155f*Ease(.46f,.89f,q.V);
            return Web(q.J,u,q.V);
        }
    }
}

using Godot;
using static System.MathF;
namespace AstraRegent;

// Same five-grid rig as the full-length pilot. In the selector the only input
// is the pointer. There is no separate panel, timer dialogue or keyboard binding.
internal sealed class MeridianMotion
{
    internal float t,stamp=-30;
    float nextBlink=2.1f,lastBlink=-5,openEye=1;
    internal int act=-1;
    int lastAct=-1,hitCount;
    internal readonly Dictionary<string,float> pose=new(32);
    readonly float[] sp=new float[24],vel=new float[20];
    internal void React(int target){
        // Both wings share target 2. Every wing tap spreads the wings and breaks any prior streak.
        hitCount=target==2 ? 0 : (lastAct==target&&t-stamp<1.35f ? hitCount+1 : 1);
        lastAct=target;
        act=hitCount==3 ? 7 : target;
        if(act==7)hitCount=0;
        stamp=t; nextBlink=t+3.12f;
    }
    static float Clamp01(float v)=>System.Math.Clamp(v,0f,1f);
    static float E(float v){v=Clamp01(v);return v*v*(3-2*v);}
    static float Win(float v,float a,float b,float c,float d)=>E((v-a)/(b-a))*(1-E((v-c)/(d-c)));
    float Spring(int k,float wanted,float hz,float damping,float dt){
        int n=System.Math.Max(1,(int)Ceiling(dt*150));float h=dt/n,w=hz*2*PI;
        for(int i=0;i<n;i++){
            vel[k]+=(w*w*(wanted-sp[k])-2*damping*w*vel[k])*h;sp[k]+=vel[k]*h;
        }
        return sp[k];
    }
    internal void Update(float dt,Vector2 mouse,Vector2 eye,bool tracking){
        t+=dt;
        if(t>nextBlink){lastBlink=t;nextBlink=t+3.6f+1.4f*Abs(Sin(17*t));}
        float age=t-stamp;
        float R(int m,float a,float b,float c,float d)=>act==m?Win(age,a,b,c,d):0;
        float horn=R(1,0,.23f,.78f,1.92f),wand=R(0,.04f,.60f,1.34f,2.65f),wing=R(2,.16f,.63f,1.45f,2.75f);
        float face=R(3,.02f,.31f,.95f,1.92f),hand=R(5,0,.44f,1.45f,2.2f),moon=R(4,0,.43f,1.22f,2.25f);
        float shake=R(7,.05f,.21f,1.47f,2.16f),listen=R(6,0,.4f,1.5f,2.65f),rest=R(9,.09f,.7f,1.85f,3.2f);
        float tap=R(1,.035f,.119f,.242f,.392f)+R(7,.41f,.52f,.72f,.89f)+R(2,.2f,.304f,.405f,.61f)+R(9,.14f,.26f,.415f,.63f);
        float wink=R(3,.16f,.26f,.475f,.69f);
        float swat=R(13,.03f,.35f,1.58f,2.51f);
        float palm=R(8,0,.36f,.78f,1.61f);
        float track=1-(act is 0 or 4 or 5 or 13?Win(age,0,.3f,.9f,1.75f):0);
        if(!tracking)track=0;
        float dx=System.Math.Clamp((mouse.X-eye.X)/617,-1,1)*track-.94f*wand+.67f*hand+.38f*moon+.68f*swat;
        float dy=System.Math.Clamp((mouse.Y-eye.Y)/440,-1,1)*track+.27f*wand+.59f*hand+.77f*moon+.57f*swat;
        float x=Spring(0,dx*15-5*listen+shake*Sin(9.9f*age)*10+Sin(t*.79f)*3+horn*9,1.62f,.84f,dt);
        float y=Spring(1,dy*11.8f+Sin(t*1.36f)*2.3f-11*horn+12*rest-6*wing+face*4-shake*6,1.67f,.8f,dt);
        float neck=Spring(2,Sin(t*.77f)*2.8f-dx*3.2f+horn*13.8f+face*10.5f-wand*6.6f-listen*13.4f+shake*Sin(8*age)*6+rest*6,1.6f,.7f,dt);
        float mov=Spring(3,Sin(t*.66f)*.116f+.16f*dx-.38f*horn+.36f*face+.35f*hand-.3f*wing+.18f*moon,1.18f,.75f,dt);
        float wave=.14f*Sin(t*2.4f);
        float ws=R(2,.15f,.54f,1.23f,2.53f)*(.89f+.112f*Sin((age-.34f)*8))-.22f*R(2,0,.13f,.2f,.31f);
        float left=Spring(8,ws+.068f*Sin(t*1.45f),2.28f,.59f,dt);
        openEye=Clamp01(1-MathF.Max(tap,Win(t-lastBlink,0,.087f,.135f,.281f))-.14f*rest-.1f*shake);
        void V(string id,float value)=>pose[id]=value;
        V("ParamAngleX",x);V("ParamAngleY",y);V("ParamAngleZ",neck);V("ParamBodyAngleX",mov);
        V("ParamEyeLOpen",openEye);V("ParamEyeROpen",openEye-wink);
        V("ParamEyeBallX",Spring(4,dx*.87f-.23f*shake,3.8f,.9f,dt));V("ParamEyeBallY",Spring(5,dy*.83f+rest*.42f,3.8f,.88f,dt));
        V("ParamBreath",.49f-.43f*Cos(t*1.59f)+.18f*wing);
        V("ParamWingL",left);V("ParamWingR",Spring(9,left,3,.76f,dt));
        V("ParamSmile",Clamp01(.06f+face*.91f+wand*.47f+moon*.41f+wing*.55f+listen*.48f+palm*.46f));
        // Expression at rest. Timed speech overrides just the lips and smile in the selector.
        float lip=R(1,.04f,.17f,.32f,.72f)*.41f+R(13,.05f,.22f,.34f,.85f)*.33f+
                  R(7,.08f,.21f,.45f,.97f)*.56f+R(2,.29f,.56f,.67f,1.02f)*.19f;
        V("ParamMouthOpenY",Spring(14,lip,6.8f,.88f,dt));
        V("ParamMouthRound",.75f*horn+.52f*swat);
        V("ParamHairFront",Spring(6,-.13f*Sin(2.24f*t)+vel[0]*.009f+vel[2]*.0057f+wing*.43f,2.05f,.38f,dt));
        V("ParamHairBack",Spring(7,.29f*Sin(t*1.25f-.7f)+vel[0]*.0027f+vel[2]*.004f-vel[3]*.09f+wing*Sin(5.6f*age)*.48f,.9f,.76f,dt));
        V("ParamHairFar",Spring(15,.24f*Sin(t*1.17f-1.55f)+vel[0]*.0021f+vel[2]*.0047f-vel[3]*.07f+wing*Sin(5.6f*age-.84f)*.52f,.74f,.79f,dt));
        V("ParamMoon",Spring(10,wave-.67f*vel[3]+moon*.84f*Sin(12*age),1.57f,.25f,dt));
        V("ParamEarring",Spring(11,-.075f*Sin(t*2.15f)-neck/35+vel[2]*.015f+listen*Sin(13*age),1.9f,.26f,dt));
        V("ParamCuff",Spring(12,.1f*Sin(t*1.59f)+hand*.89f+.38f*wing,1.46f,.67f,dt));
        float flick=R(13,.05f,.27f,1.5f,2.55f)*Sin(6.35f*age+.5f)*Exp(-.43f*Max(0,age-.64f));
        float tail=Spring(16,.16f*Sin(t*.96f)-.13f*mov+.98f*flick-.36f*wing,1.95f,.61f,dt);
        V("ParamTail",tail);V("ParamTip",Spring(17,.14f*Sin(t*.96f-1.02f)-.83f*tail+.19f*wing,1.43f,.51f,dt));
        V("ParamOrbit",.21f*Sin(t*1.47f)+.82f*wand*Sin(4.9f*age-1.57f));
        V("ParamFloat",.19f*Sin(t*2.37f)+.76f*wand);
        float swish=R(9,0,.21f,1.07f,2.63f)*Sin(4.63f*age)*Exp(-.45f*age);
        V("ParamHem",Spring(18,.16f*Sin(t*1.44f)+.6f*wing*Sin(4.7f*age)+.33f*flick+.86f*swish,.99f,.61f,dt));
        V("ParamSilk",Spring(19,.14f*Sin(t*1.2f)+.23f*wing+.16f*vel[13]-.46f*swish,1.4f,.46f,dt));
        V("ParamLift",Spring(13,wave*.27f+wand*.87f-.18f*R(0,0,.12f,.17f,.43f)-horn*.2f+shake*.36f+listen*.1f+palm*.63f,1.92f,.86f,dt));
    }
}

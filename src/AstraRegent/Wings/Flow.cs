using Godot;
using static System.MathF;

namespace AstraRegent;

internal sealed partial class AstralWings
{
    void TraceLight(Node2D g,Vector2 a,Vector2 b,Vector2 c,float head,float length,Color ink,float width,float alpha){
        if(head<=0||head>1+length||alpha<.008f)return;
        float lo=Max(0,head-length),hi=Min(1,head);
        var lastPoint=Quad(a,b,c,lo);
        for(int j=1;j<=9;j++){
            float f=Mix(lo,hi,j/9f),hot=Clamp01(1-(head-f)/length);
            var next=Quad(a,b,c,f);
            g.DrawLine(lastPoint,next,Fade(ink,alpha*(.09f+.9f*hot)),Max(.55f,width*(.21f+.79f*hot)),true);
            lastPoint=next;
        }
    }
    void Pull(Wing b,int idx,Vector2 pos,float u,float factor){
        if(u<=0||u>.589f)return;
        var w=b.Wrist;
        var start=pos;Vector2 via,finish=w;
        if(last<6){finish=b.Root;via=Bow(pos,finish,b.Sign*18);}
        else if(idx==0){finish=b.Elbow;via=b.Path1;}
        else if(idx<6)via=b.Ribs[Order[idx]];
        else{
            var addr=b.Slot(idx);
            via=w.Lerp(b.Ribs[addr.J],addr.V);
        }
        float speed=u*(last<6?1.9f:2.51f);
        TraceLight(rear!,start,via,finish,speed,.46f,Violet,7.9f,.42f*factor);
        TraceLight(rear!,start,via,finish,speed,.35f,Honey,3.1f,.87f*factor);
        if(speed<1)Glow(rear!,Quad(start,via,finish,speed),22,Gold,.35f*factor);
    }
    void Return(Wing b,int quantity,float a){
        if(age<=.245f||age>1.18f||quantity<=0)return;
        float width=soft?2.1f:2.8f+1.8f*Min(1,Log(1f+quantity)/3);
        var begin=b.Wrist;
        for(int j=0;j<2;j++){
            float u=(age*1.67f-.42f)*2.16f-j;
            var end=j==0?b.Elbow:b.Root;
            var via=j==0?b.Path1:b.Path0;
            if(!soft)TraceLight(rear!,begin,via,end,u,.9f,Violet,width*3.6f,.32f*a);
            TraceLight(rear!,begin,via,end,u,.8f,Gold,width*1.66f,.66f*a);
            TraceLight(rear!,begin,via,end,u,.7f,Pearl,width,.92f*a);
            if(u>0&&u<1)Glow(rear!,Quad(begin,via,end,u),48,Honey,.57f*a);
            begin=end;
        }
    }
    void Embers(Wing b,float a){
        if(!soft&&ray>.002f){
            for(int j=0;j<(quality==2?45:22);j++){
                int seed=37*j+995+b.Sign;
                float u=(firstAge-.38f-.4f*Rand(seed))/.9f;
                if(u<=0||u>=1)continue;
                var p=b.Ends[j%5]+new Vector2((12+55*Rand(seed+1))*b.Sign*u,72*(Rand(seed+2)-.73f)*u+24*u*u);
                points.Add(p,2.1f+4*Rand(seed+3),j%3==0?Honey:Pearl,Sin(u*Pi)*.86f*a,j);
            }
            var v=Clamp01((firstAge-.35f)/1.1f);
            rear!.DrawArc(b.Wrist+new Vector2(17*b.Sign,18),22+v*63,0,Tau,48,Fade(Honey,.47f*Sin(v*Pi)*a),1.48f,true);
            Glow(rear!,b.Wrist,124,Gold,.24f*ray*a);
        }
        if(!pay||age<.23f||age>1.82f||!(crossed||balance==0))return;
        int n=soft?16:22+(int)(49*Ease(2,12,last)+Min(46,last*.65f));
        for(int j=0;j<n;j++){
            var seed=897*b.Sign+79*j;
            float u=(age-.24f-Rand(seed)*.55f)/(.54f+.45f*Rand(seed+57));
            if(u<=0||u>=1)continue;
            var start=last<6?b.Point(j%Math.Max(Half(last,b.Sign),1),phaseTime,0,soft?.25f:1):
                          b.Web(j%5,Rand(seed+10),Sqrt(Rand(seed+32)));
            var p=start+new Vector2((18+72*Rand(seed+19))*b.Sign*u+18*u*Sin(seed+5*u),(-63*Rand(seed+67)-35)*u+18*u*u);
            var tint=j%4==0?Gold:j%2==0?Ice:Pearl;
            var k=Pow(Sin(u*Pi),.75f)*a;
            if(j%4==0)Glow(rear!,p,14,tint,k*.59f);
            points.Add(p,(1.8f+4*Rand(seed+1))*(1-.45f*u),tint,k,time*.52f+j);
        }
    }
    void Mark(Vector2 p,int id,int i,float a,bool focus,float spark){
        if(a<.002f)return;
        bool prime=i<12;
        float radius=prime?(i<2?12.4f:10.3f):Max(.98f,Min(6.8f,47f/Sqrt(11f+visual)))*(.81f+.22f*Rand(i*51));
        float size=radius*(.954f+(soft?.028f:.065f)*Sin(phaseTime*1.89f+i*3.263f))*(1+(focus?.39f:0)+.21f*shine+.32f*spark);
        var ink=focus?Honey:prime?(i<2?Gold:i%3==0?Bright:Frost):Hues[(i+3)%6];
        if(size>=2.52f){
            Glow(rear!,p,size*3.46f,ink,a*(.37f+(focus?.31f:0)+.17f*shine+.28f*spark));
            Glow(rear!,p,size*1.69f,ink,.78f*a);
        }
        if(focus&&i<256)rear!.DrawArc(p,Max(3.1f,size*1.14f),0,Tau,20,Fade(Gold,.96f*a),1.68f,true);
        if(spark>.04f&&i<128&&!soft){
            Glow(rear!,p,36,Ice,spark*.32f);
            for(int l=0;l<4;l++){
                float angle=Tau*(.25f*l+Rand(id*4)*.7f);
                points.Add(p+Vector2.FromAngle(angle)*(13+21*(1-spark)),3.1f,Pearl,spark*a,angle);
            }
        }
        if(size>=4)points.Add(p,size*.64f,Pearl,.78f*a,-.72f);
        points.Add(p,size,ink,a,.15f*Sin(.67f*phaseTime+i*4.2f));
        if(prime)points.Add(p,size*.77f,Pearl,a);
    }
    void DrawRear(){
        try{
            if(!displayed||rear==null||atlas==null||(sampleCount==0&&!pay))return;
            int flecks=join>.001f?(quality==2?280:soft?0:120):0;
            int burst=(ray>.002f?90:0)+(gain&&!soft?4*Math.Min(128,sampleCount):0)+(pay?232:0);
            points.Begin(sampleCount+Math.Min(sampleCount,128)+Math.Min(sampleCount,12)+flecks+burst+8);
            int shown=0,chosen=0;
            float fraction=pay?Ease(.41f,1.1f,age):gain?Ease(.021f,.706f,age):1;
            float factor=Min(1,5/Sqrt(Abs((float)last-balance)+3))*(soft?.65f:1);
            foreach(var b in wings){
                int dir=b.Near?1:0;
                int side=Half(sampleCount,b.Sign);
                int loss=Half(last,b.Sign)-Half(balance,b.Sign);
                float amount=Mix(Half(last,b.Sign),Half(balance,b.Sign),crossed?0:fraction);
                float a=opacity*(b.Near?1:.815f);
                Surface(b,amount,a*fade);
                Embers(b,a);
                for(int j=0;j<side;j++){
                    int i=2*j+dir;
                    // Keep slots 0..n-1 stable across the density boundary.
                    // Sampling a very large *old* balance must not thin the
                    // small surviving balance on a drop such as 5000 -> 3.
                    int id=i;
                    int kept=Math.Min(sampleCount,balance);
                    bool paid=pay&&i>=kept;
                    bool lit=preview>0&&!paid&&i>=kept-Math.Min(preview,kept);
                    bool compressedPay=pay&&age<.62f&&balance>=sampleCount&&last>sampleCount&&
                        i>=sampleCount-Math.Min(last-balance,sampleCount);
                    var point=b.Point(j,phaseTime,join,soft?.25f:1);
                    if(crossed&&!paid)point=point.Lerp(b.Point(j,phaseTime,0,soft?.25f:1),Ease(.48f,1.31f,age));
                    float lag=(id%2==1?.023f:0)+.16f*Rand(unchecked(id+129));
                    float alpha=gain&&id>=last?Ease(.01f+lag,.30f+lag,age):paid?1-Ease(.04f+lag,.38f+lag,age):1;
                    float spark=gain&&id>=last?Bell(age,.267f+lag,.146f):0;
                    if((paid||compressedPay)&&(sampleCount<=128||i%((sampleCount+127)/128)==0||i>=sampleCount-2))Pull(b,j,point,age-.71f*lag,factor*a);
                    if(!paid&&alpha>.006f)shown++;
                    if(lit)chosen++;
                    Mark(point,id,i,alpha*(b.Near?.99f:.91f),lit,spark);
                }
                if(pay&&loss>0&&last>=6)Return(b,loss,a);
            }
            points.Submit(rear);
            if(QA){rear.SetMeta("drawn",shown);rear.SetMeta("highlight",chosen);}
        }catch(Exception e){Fault(e);}
    }
    readonly Sparks handDots=new();
    void DrawHand(){
        try{
            if(relay==null||!pay||!displayed||age<.46f)return;
            float weight=soft?.57f:1, hit=Bell(age,.861f,.106f);
            float light=Window(age,.55f,.825f,.90f,1.39f)*weight;
            float power=Min(1,Log2(1f+last-balance)/4);
            var target=palm+new Vector2(5,-9*Clamp01((age-.68f)*2.7f));
            float u=(age-.567f)*3.64f;
            var begin=new Vector2(23f,8f);
            var via=begin.Lerp(target,.56f)+new Vector2(5,22);
            TraceLight(relay,begin,via,target,u,.79f,Lilac,8.9f,.51f*weight);
            TraceLight(relay,begin,via,target,u,.67f,Pearl,3.2f,weight);
            Glow(relay,target,66+27*power,Lilac,.48f*light);
            Glow(relay,target,21+26*power,Honey,.82f*light);
            handDots.Begin(24);
            handDots.Add(target,(10+11*hit+7*power)*weight,Honey,light,.22f);
            handDots.Add(target,10+6*hit,Pearl,light,-.56f);
            if(hit>.03f)relay.DrawLine(target-new Vector2(29*hit,0),target+new Vector2(33*hit,0),Fade(Honey,hit*weight*.73f),1.2f,true);
            if(!soft)for(int j=0;j<16;j++){
                var k=Clamp01((age-.78f-Rand(j)*.063f)/.56f);float ang=-2.24f+Rand(j+15)*3.7f;
                var p=target+new Vector2(Cos(ang)*59*k,Sin(ang)*43*k-38*k*k);
                handDots.Add(p,1.6f+3.2f*Rand(j*2),j%2==0?Honey:Pearl,.94f*Sin(k*Pi),ang*.32f);
            }
            handDots.Submit(relay);
        }catch(Exception e){Fault(e);}
    }
}

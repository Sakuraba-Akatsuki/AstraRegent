using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Screens.Dread;
namespace AstraRegent;
internal static partial class MoonInterface
{
    // One star emerges from the portrait, forks around the illustration and
    // reunites. Keep all moving light under the native controls and text.
    sealed partial class CourtOrbit
    {
        readonly Control? transit;
        readonly Vector2[] beam=new Vector2[49];
        readonly Color[] ink=new Color[49];
        Color metal,silk;
        bool royal,dread;
        Control? InstallTransit(Lease owner){
            var host=owner.Host;
            dread=host is NDreadScreen;
            var sky=host.GetNodeOrNull<Control>(dread?"SubViewportContainer":"AnimatedBg");
            if(sky==null)return null;
            var plane=owner.Layer(host,Transit,false,false)!;
            plane.Name="AstraTransit";
            host.MoveChild(plane,Math.Min(sky.GetIndex()+1,host.GetChildCount()-1));
            return plane;
        }
        void Attune(NCharacterSelectButton current){
            var key=current.Character?.Id.Entry;
            if(current.IsRandom&&lease.Host is NDreadScreen screen&&screen.Lobby is {} lobby&&lobby.LocalPlayer.isRotatingDread)
                key=lobby.LocalPlayer.character?.Id.Entry;
            royal=key=="REGENT";
            (metal,silk)=dread?(Col("ff917e"),Col("9cdfea")):key switch{
                "IRONCLAD"=>(Col("ffa776"),Col("ffe7ae")),
                "SILENT"=>(Col("92ecd2"),Col("e0f8ae")),
                "DEFECT"=>(Col("85daff"),Col("e3faff")),
                "NECROBINDER"=>(Col("e6b7ff"),Col("ffcbaf")),
                "FOOL"=>(Col("ffda9e"),Col("85defc")),
                _=>(Col("ffe1a5"),Col("c3d6ff"))
            };
        }
        void Transit(Control c,Vector2 s){
            if(!shown||quiet||stopped||time>=1||target==null||s.X<10||s.Y<10)return;
            // The selected game's actual portrait and all hit boxes stay in
            // place. Use the artwork's horizon, not screen-space pixels.
            var k=s.Y/1080;
            var center=s*.5f+new Vector2(dread?488:438,-125)*k;
            var radial=new Vector2(414,354)*k;
            var wish=royal?center+new Vector2(dread?201:190,-191)*k:center+new Vector2(279,-228)*k;
            var entry=destination-new Vector2(0,below?146:0);
            const float start=2.14f;
            Vector2 Rim(float a,float r=1)=>center+(Vector2.FromAngle(a)*radial*r).Rotated(-.21f);
            var divide=Rim(start);
            float t=time;
            float energy=Ease(t/.13f)*(1-Ease((t-.71f)/.29f));
            if(energy<.006f)return;
            for(int side=-1;side<=1;side+=2){
                var tone=side==1?metal:silk;
                Vector2 Trace(float q){
                    if(q<.238f){
                        float m=q/.238f;
                        return entry.BezierInterpolate(entry+new Vector2(44,-180)*k,divide+new Vector2(-128,76)*k,divide,m);
                    }
                    if(q<.677f){
                        float m=(q-.238f)/.439f;
                        float a=start+Mathf.Pi*side*m;
                        return Rim(a,1+MathF.Sin(Mathf.Pi*m)*.032f);
                    }
                    var high=Rim(start+Mathf.Pi);
                    return high.BezierInterpolate(high+new Vector2(108*side,16)*k,wish+new Vector2(28*side,-64)*k,wish,Ease((q-.677f)/.156f));
                }
                if(side==1&&t<.235f)continue;
                float head=Math.Min(t,.833f),tail=Math.Min(.833f,Math.Max(0,t-.353f));
                for(int i=0;i<beam.Length;i++){
                    float m=i/(float)(beam.Length-1);
                    beam[i]=Trace(Mathf.Lerp(tail,head,m));
                    ink[i]=Alpha(tone.Lerp(Milk,MathF.Pow(m,4)),energy*m);
                }
                c.DrawPolyline(beam,Alpha(Ink,.19f*energy),6.3f*k,true);
                c.DrawPolylineColors(beam,ink,2.5f*k,true);
                var pin=beam[^1];
                Light(c,pin,133*k,tone,.64f*energy);
                Fire(c,pin,(48+21*MathF.Sin(t*Mathf.Pi))*k,Milk,energy);
                for(int j=0;j<16;j++){
                    float seed=j*.618034f,age=(seed+t*2.0f)%1;
                    float previous=t-age*.265f;
                    if(previous<=.225f||previous>.8f)continue;
                    var pos=Trace(previous)+Vector2.FromAngle(j*2.4f)*(15+age*83)*k;
                    Fire(c,pos,(4+8*(j%3))*k,tone,energy*(1-age));
                }
                // Graduations catch the light just after the bright tip.
                for(int j=1;j<43;j++){
                    float m=j/43f,angle=start+side*m*Mathf.Pi;
                    float age=t-(.238f+.439f*m);
                    if(age<=0||age>.416f)continue;
                    float amount=energy*Ease(age/.074f)*(1-Ease((age-.10f)/.316f));
                    float size=j%7==0?.075f:j%2==0?.034f:.018f;
                    var inner=Rim(angle,1.048f);var outer=Rim(angle,1.048f+size*amount);
                    c.DrawLine(inner,outer,Alpha(tone,.87f*amount),j%7==0?2:1.1f,true);
                    if(j%7==0){
                        Fire(c,outer,17*k,tone,amount);
                        HaloMark(c,outer,6*k,Alpha(Milk,amount),angle);
                    }
                    if(j%7!=6)c.DrawLine(outer,Rim(angle+side*.073f,1.052f),Alpha(Milk,.49f*amount),1,true);
                }
            }
            if(t<.70f)return;
            float final=(t-.70f)/.30f;
            float flash=MathF.Sin(Mathf.Pi*final);
            float radius=(19+76*Ease(final))*k;
            Light(c,wish,radius*2.1f,metal,.74f*flash);
            Fire(c,wish,radius*1.78f,Milk,flash);
            Rosette(c,wish,radius,Alpha(metal,flash*.95f),4,.40f*final);
            HaloMark(c,wish,radius*.82f,Alpha(silk,flash),-.66f*final);
        }
    }
}

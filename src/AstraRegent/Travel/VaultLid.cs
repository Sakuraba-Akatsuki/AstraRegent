using Godot;

namespace AstraRegent;
internal static partial class MoonInterface
{
    // Original timber, curved bands and scales on a hinged barrel lid.
    // Units are based on the painted end cap. +d is towards the viewer,
    // h points up. Only the small end-cap calibration below is asset-specific.
    sealed class VaultLid
    {
        static readonly Vector2 origin=new(488,172);
        static readonly Vector2 frame=new(1672,941);
        static readonly Vector2 a=new(53,278),b=new(558,317),d=new(286,205),e=new(767,247);
        const float depth=314;
        const float BoardFull=.899f, EndReveal=1.02f;
        // Once the inner panel fills the viewport, draw exactly one sheet. CanvasItem
        // modulation fades each draw call separately and can expose the retired chest.
        internal static void RewardSheet(Control c,Vector2 size,Texture2D backing,float opacity=1){
            c.DrawTextureRect(backing,new Rect2(0,69,size.X,size.Y-69),false,new Color(.94f,.91f,.98f,opacity));
        }
        static readonly Color[] neutral=[Colors.White];
        static readonly (Vector2 l,Vector2 r)[] sweep=[
            (a,b),(new(59,256),new(559,295)),(new(68,225),new(562,264)),
            (new(76,199),new(569,234)),(new(86,176),new(577,208)),
            (new(101,152),new(588,182)),(new(118,133),new(599,162)),
            (new(139,114),new(613,148)),(new(163,99),new(627,135)),
            (new(190,87),new(640,125)),(new(219,79),new(654,117)),
            (new(250,77),new(670,112))
        ];
        static readonly Vector2[] side=[..sweep.Select(p=>p.r),new(694,117),new(716,132),new(735,157),
            new(747,183),new(754,206),new(760,222),e];
        static readonly Vector2[] apron=[
            new(38,279),new(50,272),new(54,250),new(65,221),new(75,239),new(84,253),new(96,264),
            new(109,254),new(120,267),new(136,275),new(137,282),new(229,289),new(243,286),
            new(249,273),new(264,268),new(291,245),new(316,267),new(332,276),new(349,297),new(471,306),
            new(480,297),new(500,290),new(514,280),new(531,277),new(555,251),new(579,287),new(589,290),
            new(597,304),new(730,258),new(742,238),new(750,237),new(756,208),new(766,235),new(772,248),
            new(773,282),new(559,367),new(38,323)
        ];
        static readonly Vector2[] extension=[new(249,77),new(280,79),new(308,88),new(326,98),
            new(369,98),new(398,95),new(437,104),new(482,103),new(514,109),
            new(557,111),new(593,115),new(620,106),new(642,104),new(670,112)];
        readonly Texture2D lid,lining;
        readonly Lease lease;
        readonly Control box,glass;
        readonly SceneTree clock;
        readonly bool trace =System.Environment.GetEnvironmentVariable("ASTRA_VOICE_TRACE")=="1";
        bool armed,triggered,watching,soft;
        ulong began,last;
        float age,cs,sn;
        internal static void Attach(Lease lease,Control collection,Texture2D lid,Texture2D velvet){
            if(tree!=null&&Live(collection))_=new VaultLid(lease,collection,lid,velvet,tree);
        }
        VaultLid(Lease skin,Control collection,Texture2D top,Texture2D lining,SceneTree scene){
            lease=skin;box=collection;lid=top;this.lining=lining;clock=scene;
            glass=skin.Layer(skin.Host,Draw,false,false)!;
            glass.Name="AstraHingedLid";glass.Visible=false;
            glass.ClipContents=true;
            // While the cinematic covers the native choices, a second press reveals
            // them instead of picking an unseen relic through the lid.
            glass.MouseFilter=Control.MouseFilterEnum.Stop;
            glass.FocusMode=Control.FocusModeEnum.None;
            glass.GuiInput+=Skip;
            armed=!collection.Visible;
            scene.ProcessFrame+=Tick;box.VisibilityChanged+=OnChange;
            watching=true;skin.Retain(Stop);
        }
        void Mark(string value){if(trace&&Live(lease.Host))lease.Host.SetMeta("vault_phase",value);}
        void Skip(InputEvent ev){
            if(!triggered||!watching)return;
            if(ev is InputEventMouseButton {Pressed:true,ButtonIndex:MouseButton.Left}
                or InputEventScreenTouch {Pressed:true}){
                glass.AcceptEvent();
                Mark("skipped");Stop();
            }
        }
        void Stop(){
            if(!watching)return;
            watching=false;
            if(GodotObject.IsInstanceValid(clock))clock.ProcessFrame-=Tick;
            if(GodotObject.IsInstanceValid(box))box.VisibilityChanged-=OnChange;
            if(GodotObject.IsInstanceValid(glass)){glass.GuiInput-=Skip;glass.MouseFilter=Control.MouseFilterEnum.Ignore;glass.Visible=false;glass.QueueRedraw();}
        }
        void OnChange(){
            if(!watching||!lease.Active||!Live(box)||!Live(lease.Host))return;
            // The real reward collection is authoritative, including another player's open.
            if(!box.Visible){if(!triggered)armed=true;return;}
            if(!armed||triggered||!box.IsVisibleInTree())return;
            triggered=true;soft=Soft;began=Time.GetTicksUsec();
            glass.Visible=true;glass.QueueRedraw();Mark("unlock");
        }
        void Tick(){
            if(!watching)return;
            if(!lease.Active||!Live(box)||!Live(glass)){Stop();return;}
            if(!triggered){OnChange();return;}
            ulong now=Time.GetTicksUsec();
            age=(now-began)*.000001f*(soft?1.7f:1);
            if(age>=EndReveal||!box.IsVisibleInTree()||!glass.IsVisibleInTree()){
                Mark("done");Stop();return;
            }
            if(now-last<(soft?30000UL:11000UL))return;
            last=now;
            Mark(age<.09f?"unlock":age<.56f?"swing":age<.68f?"open":age<BoardFull?"reveal":"handoff");
            glass.QueueRedraw();
        }
        static float Ease(float x,float y,float t)=>Mathf.SmoothStep(x,y,t);
        static float Fraction(Vector2 p)=>(e.X-p.X)/(e.X-b.X);
        // Solve the rest projection once for each strip, rotate its profile as
        // a rigid cross-section, then project the two ends with depth taper.
        Vector2 Hinge(Vector2 p,float f){
            var l=d.Lerp(a,f);var r=e.Lerp(b,f);
            var u=(p.X-l.X)/(r.X-l.X);
            var back=d.Lerp(e,u);var forward=a.Lerp(b,u)-back;
            float h=back.Y+forward.Y*f-p.Y;
            return back+forward*(f*cs-h/depth*sn)-Vector2.Down*(depth*f*sn+h*cs);
        }
        static Vector2 Uv(Vector2 p)=>(origin+p)/frame;
        static void Face(Control c,Vector2 p,Vector2 q,Vector2 r,Vector2 s,Vector2 t,Vector2 u,Vector2 v,Vector2 w,Texture2D source,Color tone){
            c.DrawPrimitive([p,q,r,s],[tone,tone,tone,tone],[t,u,v,w],source);
        }
        void Skyline(Control c){
            // Project the unoccluded far bank behind the lid. Blend only in the clear
            // part of the sky, avoiding a second copy of the island and its silhouette.
            ReadOnlySpan<float> columns=[14,35,78,154,253,352,520,558,698,759,777];
            Vector2 Sky(float x,float y){
                float shift=Math.Clamp((x-14)/252,0,1);
                float source=14+17*MathF.Sin(shift*2.57f);
                float v=y-shift*(12+3*MathF.Sin(y*.041f));
                if(x>690){source=776+(777-x)*.08f;v=y;}
                return Uv(new(source,v));
            }
            float End(float x)=>x<=558?281+(x-53)*.078f:321-(x-558)*.336f;
            float Upper(float x)=>x<460?65:86;
            for(int i=1;i<columns.Length;i++){
                float l=columns[i-1],r=columns[i];
                float u0=Upper(l),u1=Upper(r);
                var p=new Vector2(l,u0);var q=new Vector2(r,u1);
                var v=p+Vector2.Up*45;var w=q+Vector2.Up*45;
                float left=i==1?0:1,rt=i==columns.Length-1?0:1;
                var cl=new Color(1,1,1,left);var cr=new Color(1,1,1,rt);
                c.DrawPrimitive([v,w,q,p],[new Color(1,1,1,0),new Color(1,1,1,0),cr,cl],
                    [Sky(l,v.Y),Sky(r,w.Y),Sky(r,q.Y),Sky(l,p.Y)],lid);
                c.DrawPrimitive([p,q,new Vector2(r,End(r)),new Vector2(l,End(l))],
                    [cl,cr,cr,cl],[Sky(l,p.Y),Sky(r,q.Y),Sky(r,End(r)),Sky(l,End(l))],lid);
            }
        }
        void Exterior(Control c){
            var metal=new Color(.91f+.09f*cs,.90f+.10f*cs,.98f);
            // The upper profile crest is slightly raised above the last strip.
            float back=Fraction(sweep[^1].r);
            for(int i=0;i+1<extension.Length;i++){
                var u=extension[i]+new Vector2(0,1.45f);var v=extension[i+1]+new Vector2(0,1.45f);
                var p=new Vector2(u.X,77+(u.X-249)*.084f+3);var q=new Vector2(v.X,77+(v.X-249)*.084f+3);
                Face(c,Hinge(u,back),Hinge(v,back),Hinge(q,back),Hinge(p,back),Uv(u),Uv(v),Uv(q),Uv(p),lid,metal);
            }
            for(int i=sweep.Length-1;i>2;i--){
                var top=sweep[i];var low=sweep[i-1];
                float ht=Fraction(top.r),hb=Fraction(low.r);
                var p=Hinge(top.l,ht);var q=Hinge(top.r,ht);var r=Hinge(low.r,hb);var s=Hinge(low.l,hb);
                if((q-p).Cross(s-p)<=0)continue;
                Face(c,p,q,r,s,Uv(top.l),Uv(top.r),Uv(low.r),Uv(low.l),lid,metal);
            }
            // Front bevel. The jeweled lock and corner guards belong to the fixed
            // apron and must not appear again on the moving edge.
            var l0=Hinge(a,1);var r0=Hinge(b,1);
            var seam=sweep[2];
            var l1=Hinge(seam.l,Fraction(seam.r));var r1=Hinge(seam.r,Fraction(seam.r));
            var l2=l0.Lerp(l1,.31f);var r2=r0.Lerp(r1,.31f);
            if((r1-l1).Cross(l0-l1)>0){
                Face(c,l1,r1,r2,l2,Uv(new(143,251)),Uv(new(209,257)),Uv(new(207,287)),Uv(new(143,281)),lid,metal);
                Face(c,l2,r2,r0,l0,Uv(new(143,286)),Uv(new(197,290)),Uv(new(197,318)),Uv(new(143,314)),lid,metal);
                for(int j=0;j<2;j++){
                    float start=j==0?0:.876f,end=j==0?.108f:1;
                    var h=l1.Lerp(r1,start);var k=l1.Lerp(r1,end);
                    var m=l2.Lerp(r2,start);var n=l2.Lerp(r2,end);
                    var tx=seam.l.Lerp(seam.r,start);var ty=seam.l.Lerp(seam.r,end);
                    // Match the arched rails at the exact projection seam.
                    Face(c,h,k,n,m,Uv(tx),Uv(ty),Uv(ty+new Vector2(-4,10)),Uv(tx+new Vector2(-3,10)),lid,metal);
                    c.DrawLine(m,n,Col("f8d694"),1.8f,true);
                }
                c.DrawLine(l1,r1,Col("805128"),2.8f,true);
                c.DrawLine(l1,r1,Col("ffe2a0"),1.55f,true);
                c.DrawLine(l2,r2,Col("f9cf8d"),1.9f,true);
                c.DrawLine(l0,r0,Col("542c25"),3.8f,true);
                for(int i=0;i<8;i++){
                    var peg=l0.Lerp(r0,(i+.5f)/8).Lerp(l2.Lerp(r2,(i+.5f)/8),.56f);
                    c.DrawCircle(peg,3.1f,Col("8c562d"));c.DrawCircle(peg+Vector2.Up*.8f,2.25f,Col("ffdd9e"));
                }
            }
            var mid=new Vector2(659,222);var hub=Hinge(mid,Fraction(mid));
            for(int i=0;i<side.Length;i++){
                var p=side[i];var q=side[(i+1)%side.Length];
                c.DrawPrimitive(new Vector2[]{hub,Hinge(p,Fraction(p)),Hinge(q,Fraction(q))},new Color[]{Colors.White,Colors.White,Colors.White},new Vector2[]{Uv(mid),Uv(p),Uv(q)},lid);
            }
        }
        static void Basin(Control c,float hot){
            c.DrawColoredPolygon([a,b,e,d],Col("8e593a"));
            var center=(a+b+e+d)*.25f;
            var inner=new[]{a.Lerp(center,.075f),b.Lerp(center,.075f),e.Lerp(center,.075f),d.Lerp(center,.075f)};
            c.DrawColoredPolygon(inner,Col("201430"));
            c.DrawPolyline([..inner,inner[0]],Col("ffe2a2"),3f,true);
            c.DrawLine(d,e,Col("ffc88a"),6f,true);
            var sparkle=Col("ebbd68");
            Span<Vector2> ring=stackalloc Vector2[15];
            for(int i=0;i<38;i++){
                float u=.05f+(i*37%101)*.0089f;
                float v=.13f+(i*67%97)*.0077f;
                var at=inner[3].Lerp(inner[2],u).Lerp(inner[0].Lerp(inner[1],u),v);
                float r=7+(i*17%14);
                var shine=(.16f+.71f*hot)*(.68f+.32f*MathF.Sin(i*3.4f));
                var face=Col("634029").Lerp(sparkle,shine);
                for(int j=0;j<ring.Length;j++){
                    float t=j*Mathf.Tau/(ring.Length-1);
                    ring[j]=at+new Vector2(MathF.Cos(t)*r,MathF.Sin(t)*r*.33f).Rotated(.16f*MathF.Cos(i));
                }
                var metal=ring.ToArray();
                c.DrawPolyline(metal,Col("53291c"),3.8f,true);
                c.DrawColoredPolygon(metal[..^1],face);
                c.DrawPolyline(metal[..8],face.Lightened(.28f),1.5f,true);
            }
        }
        void Panel(Control c,Vector2 p,Vector2 q,Vector2 r,Vector2 s,float lift){
            if((q-p).Cross(s-p)<80)return;
            Color shade=Col("e3cffa").Lerp(new Color(.94f,.91f,.98f,1),lift);
            Vector2 inset=new(.113f*(1-lift),.046f*(1-lift));
            float y1=.81f+.19f*lift;
            Face(c,p,q,r,s,inset,new(1-inset.X,inset.Y),new(1-inset.X,y1),new(inset.X,y1),lining,shade);
            float spec=1-lift;
            if(spec<.01f)return;
            c.DrawPolyline([p,q,r,s,p],Alpha(Col("4a2415"),spec),15,true);
            c.DrawPolyline([p,q,r,s,p],Alpha(Col("ab6d3d"),spec),11,true);
            c.DrawPolyline([p,q,r,s,p],Alpha(Col("ffd897"),spec),4,true);
            var x=((q-p)+(r-s))*.5f;
            var y=((s-p)+(r-q))*.5f;
            foreach(var corner in new[]{p,q,r,s}){
                var at=corner.Lerp((p+q+r+s)*.25f,.054f);
                c.DrawCircle(at,4.2f,Alpha(Col("864928"),spec));
                c.DrawCircle(at,2.9f,Alpha(Col("ffe7a8"),spec));
            }
            var center=(p+q+r+s)*.25f+y*.011f;
            Vector2 Ray(float t,float radius)=>center+x*(MathF.Cos(t)*radius*.147f)+y*(MathF.Sin(t)*radius*.237f);
            var ink=Alpha(Col("eeb970"),.74f*spec);
            for(int j=1;j<=54;j++){
                float angle=j*Mathf.Tau/54;
                c.DrawLine(Ray(angle,1),Ray((j-1)*Mathf.Tau/54,1),ink,1.65f,true);
            }
            for(int i=0;i<12;i++){
                float angle=i*Mathf.Tau/12;
                c.DrawLine(Ray(angle,.78f),Ray(angle,i%3==0?1.18f:1.04f),ink,1.76f,true);
            }
            for(int i=0;i<8;i++){
                float angle=i*Mathf.Tau/8;
                var edge=Ray(angle,i%2==0?.94f:.52f);
                var u=Ray(angle-.39f,.22f);var v=Ray(angle+.39f,.22f);
                c.DrawPrimitive([center,u,edge],[ink,ink,ink],[Vector2.Zero,Vector2.Zero,Vector2.Zero]);
                c.DrawPrimitive([center,edge,v],[ink,ink,Alpha(Col("fff3c2"),spec)],[Vector2.Zero,Vector2.Zero,Vector2.Zero]);
            }
        }
        void Lights(Control c,float hot,float t){
            var center=new Vector2(397,256);
            if(hot<=.001f)return;
            for(int j=-2;j<=2;j++)Light(c,center+new Vector2(j*66,j*6),156,Col("ffb054"),hot*.61f);
            Light(c,center,313,Col("fff2be"),hot*.73f);
            Fire(c,center,76,Col("fff4bd"),hot*.52f);
            if(soft)return;
            for(int j=0;j<17;j++){
                float progress=Math.Clamp((t-.16f-(j%5)*.035f)*1.9f,0,1);
                float phi=(j*2.39996f);
                var start=center+new Vector2(MathF.Sin(phi)*154,MathF.Cos(phi)*17);
                var tip=start+new Vector2(MathF.Sin(phi)*74*progress,-progress*(196+67*MathF.Cos(phi)));
                float alpha=hot*MathF.Sin(progress*Mathf.Pi);
                if(alpha<=.01f)continue;
                Fire(c,tip,11+(j%4)*4,Col("ffe199"),alpha*.98f);
                c.DrawCircle(tip,1.3f+j%3*.49f,Alpha(Col("fff8c5"),alpha));
            }
        }
        void Draw(Control c,Vector2 size){
            if(!watching||age>=EndReveal)return;
            try{
                if(age>=BoardFull){
                    RewardSheet(c,size,lining,1-Ease(BoardFull,EndReveal,age));
                    return;
                }
                var scale=new Vector2(size.X/frame.X,(size.Y-78)/frame.Y);
                Vector2 offset=origin*scale+new Vector2(0,78);
                c.DrawSetTransform(offset,0,scale);
                c.DrawTextureRect(lid,new Rect2(-origin,frame),false);
                float t=age;
                float angle=1.675f*Ease(.085f,.483f,t)-.104f*Ease(.483f,.596f,t);
                cs=MathF.Cos(angle);sn=MathF.Sin(angle);
                float hot=Ease(.13f,.39f,t)*(1-Ease(.56f,.85f,t));
                float lift=Ease(.539f,BoardFull,t);
                if(angle>.001f){
                    Skyline(c);Basin(c,hot);
                    Exterior(c);
                    var left=Hinge(a,1);var right=Hinge(b,1);
                    var lowLeft=d;var lowRight=e;
                    if((right-left).Cross(lowLeft-left)>80){
                        Panel(c,left,right,lowRight,lowLeft,0);
                        c.DrawLine(d,e,Col("c68f53"),8,true);
                        c.DrawLine(d,e,Col("ffe1a2"),2.6f,true);
                    }
                    Lights(c,hot,t);
                    c.DrawPolygon(apron,neutral,apron.Select(Uv).ToArray(),lid);
                    if(lift>.0001f){
                        var corner=-origin+new Vector2(0,-9/scale.Y);
                        var ext=frame+new Vector2(0,9/scale.Y);
                        Panel(c,left.Lerp(corner,lift),right.Lerp(corner+Vector2.Right*ext.X,lift),
                            lowRight.Lerp(corner+ext,lift),lowLeft.Lerp(corner+Vector2.Down*ext.Y,lift),lift);
                    }
                }
                float release=(1-Ease(.14f,.38f,t))*Ease(0,.079f,t);
                if(release>.002f){
                    Vector2 lockAt=new(287,349);
                    Light(c,lockAt,126,Col("cd72ff"),release*.92f);
                    Fire(c,lockAt,86,Col("fff1e5"),release);
                    c.DrawArc(lockAt,36+58*Ease(.055f,.334f,t),0,Mathf.Tau,60,Alpha(Col("ffdf9d"),release*.72f),2.2f,true);
                }
            }catch(Exception ex){GD.Print("UI56 ERROR vault "+ex.Message);Stop();}
        }
    }
}

using Godot;
using Button=Godot.Button;
namespace AstraRegent;

internal static partial class MoonInterface
{
    sealed partial class SettingsRoom
    {
        const float Left=92,Width=912,Bottom=888;
        readonly Color FaceInk=Col("f7f4ee"),Metal=Col("ebc081"),Muted=Col("afbcd8"),SoftLine=Col("a49fc452");
        readonly Dictionary<Button,float> knob=new();
        readonly List<(Button B,Func<bool> On)> levers=new();
        static SystemFont? textFace;
        static Font Sans=>textFace??=new SystemFont{FontNames=new[]{"Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Arial"},FontWeight=500};
        void Word(Control c,string text,Vector2 p,int px,float w,Color tint,bool center=false,bool serif=false){
            Font face=serif?Face(English):Sans;
            while(px>15&&face.GetStringSize(text,HorizontalAlignment.Left,-1,px).X>w)px--;
            var origin=p+new Vector2(center?-w*.5f:0,(face.GetAscent(px)-face.GetDescent(px))*.5f);
            var align=center?HorizontalAlignment.Center:HorizontalAlignment.Left;
            c.DrawString(face,origin+new Vector2(0,2),text,align,w,px,Col("04091e95"));
            c.DrawString(face,origin,text,align,w,px,tint);
        }
        static void Wash(Control c,Rect2 r,Color a,Color b){
            var v=r.Position;var e=r.End;
            c.DrawPolygon(new[]{v,new Vector2(e.X,v.Y),e,new Vector2(v.X,e.Y)},new[]{a,b,b,a});
        }
        internal static void DialStar(Control c,Vector2 p,float r,Color metal){
            c.DrawArc(p,r,-1.22f,3.8f,46,Alpha(metal,.9f),r*.079f,true);
            c.DrawArc(p,r*.79f,1.8f,4.35f,28,Alpha(metal,.78f),r*.041f,true);
            HaloMark(c,p,r*.74f,metal);
            var q=p+Vector2.FromAngle(4.28f)*r;
            c.DrawCircle(q,r*.115f,metal);
            c.DrawCircle(p+new Vector2(.89f,-.56f)*r,r*.074f,Snow);
        }
        void PaintBackdrop(Texture2D illustration){
            if(finished)return;
            paper.DrawTextureRect(illustration,new Rect2(Vector2.Zero,LayoutSize),false);
            var navy=Col("070f25");
            Wash(paper,new(0,0,650,1080),Alpha(navy,.54f),Alpha(navy,.45f));
            Wash(paper,new(650,0,364,1080),Alpha(navy,.45f),Alpha(navy,.87f));
            Wash(paper,new(1014,0,191,1080),Alpha(navy,.87f),Alpha(navy,0));
            DialStar(paper,new(128,108),34,Straw);
            Word(paper,L("星穹龙姬","星穹龍姬","Astra"),new(185,103),58,355,Snow,false,true);
            float split=English?360:456;
            Line(paper,split,88,split,126,Alpha(Trim,.65f),1.5f);
            Word(paper,L("设置","設定","Settings"),new(split+29,109),30,263,Metal,false,true);
            Word(paper,"Alt + U",new(Left+Width-99,109),22,96,Muted);
            Line(paper,Left,162,Left+Width,162,SoftLine,1.4f);
            Word(paper,L("场景外观","場景外觀","Scenes"),new(Left+3,668),28,164,Metal,false,true);
            if(ArkSelector)Word(paper,L("选人当前由 ArkUI 接管","選人目前由 ArkUI 接管","ArkUI controls character select"),
                new(Left+155,669),21,389,Muted);
            else if(ArkUIActive&&ThemeOn)Word(paper,L("开启用龙姬，关闭交给 ArkUI 或原版","開啟用龍姬，關閉交給 ArkUI 或原版","Enable for Astra, disable for ArkUI or original"),
                new(Left+155,669),21,389,Muted);
            else if(ThemeOn)Line(paper,Left+145,670,Left+Width-372,670,SoftLine);
            else Word(paper,L("主题已关，重新开启后生效","主題已關，重新開啟後生效","Theme off · choices apply when re-enabled"),
                new(Left+155,669),21,389,Muted);
            Line(paper,Left,Bottom,Left+Width,Bottom,SoftLine,1.5f);
        }
        void PaintSky(Control c,Vector2 s){
            if(finished)return;
            // These lights stay on the instrument and the night sky. Nothing
            // moves the portrait, hand or desk illustration.
            float t=Clock;
            if(!Soft){
                Contact(c,new(1202,799),new(98,93),0,Alpha(Col("ffd785"),.12f+.11f*Wave(t*1.55f)));
                for(int i=0;i<8;i++){
                    float x=1195+(i*119)%685;
                    float y=34+(i*207)%469;
                    if(x>1326&&x<1770)continue;
                    c.DrawCircle(new(x,y),1.2f,Alpha(Linen,.18f+.48f*Wave(t*.9f+i)));
                }
            }
            ulong age=Time.GetTicksMsec()-changedAt;
            bool recent=changedAt!=0&&age<1600;
            bool saved=themeSaved&&AstraSettings.LastSaveSucceeded;
            var hint=!saved?L("设置保存失败","設定儲存失敗","Could not save"):
                recent?L("已保存","已儲存","Saved"):L("更改自动保存","變更自動儲存","Changes save automatically");
            var light=!saved?Col("ffac91"):recent?Foam:Muted;
            float start=Left+Width-Sans.GetStringSize(hint,HorizontalAlignment.Left,-1,22).X;
            var p=new Vector2(start-26,962);
            if(saved)c.DrawPolyline(new[]{p+new Vector2(-9,0),p+new Vector2(-3,7),p+new Vector2(10,-8)},light,2.2f,true);
            else Word(c,"!",p,24,24,light,true);
            Word(c,hint,new(start,962),22,305,light);
        }
        void BuildBack(){
            Inset? back=null;
            var b=Put(paper,"Back",Left,922,262,82,()=>Exit(true),(c,s,hot)=>{
                if(back==null)Rail(c,new Rect2(1,4,s.X-2,s.Y-8),Col("111a33d9"),Linen,16);
                var p=back?.Offset??Vector2.Zero;
                Word(c,FromShortcut?L("返回","返回","Back"):L("返回设置","返回設定","Back"),new Vector2(129,40)+p,26,121,hot?Snow:Linen,true);
                Word(c,"Esc",new Vector2(211,41)+p,19,54,hot?Linen:Dusk,true);
            });
            back=FitButton(b,0);
        }
        static void Pill(Control c,Vector2 p,float w,float h,Color ink){
            float half=w*.5f,r=h*.5f;
            c.DrawRect(new Rect2(p.X-half+r,p.Y-r,w-h,h),ink);
            c.DrawCircle(p-new Vector2(half-r,0),r,ink,true,-1,true);
            c.DrawCircle(p+new Vector2(half-r,0),r,ink,true,-1,true);
        }
        void Toggle(Control c,Vector2 p,bool on,bool disabled=false,float scale=1){
            float f=knob.TryGetValue((Button)c,out var t)?t:(on?1f:0f);
            if(disabled){Line(c,p.X-12,p.Y,p.X+12,p.Y,Col("8391ac"),2);return;}
            if(scale!=1){c.DrawSetTransform(p,0,Vector2.One*scale);p=Vector2.Zero;}
            Pill(c,p,78,38,Col("5b6b88").Lerp(Col("ffdf9b"),f));
            Pill(c,p,75,35,Col("1b2943").Lerp(Col("d5ad68"),f));
            var core=p+new Vector2(40*(f-.5f),0);
            c.DrawCircle(core,13,Col("8191b1").Lerp(Col("18223b"),f),true,-1,true);
            if(on){
                var a=p-new Vector2(17,0);
                c.DrawPolyline(new[]{a+new Vector2(-6,0),a+new Vector2(-2,5),a+new Vector2(7,-5)},Col("4d3521"),2.4f,true);
            }else Line(c,p.X+11,p.Y,p.X+23,p.Y,Muted,1.9f);
            if(scale!=1)c.DrawSetTransform(Vector2.Zero);
        }
        void LinkToggle(Button b,Func<bool> on,Func<bool>? missing=null){
            b.ToggleMode=true;
            knob[b]=on()?1:0;levers.Add((b,on));
            sync.Add(()=>{
                b.SetPressedNoSignal(on());
                b.Disabled=missing?.Invoke()==true;
                b.MouseDefaultCursorShape=b.Disabled?Control.CursorShape.Arrow:Control.CursorShape.PointingHand;
                if(!b.IsVisibleInTree()||Soft)knob[b]=on()?1:0;
            });
        }
        void AnimateControls(){
            foreach(var (b,read) in levers){
                if(!Live(b)||!b.IsVisibleInTree())continue;
                float target=b.ButtonPressed?1:0;
                if(knob[b]==target)continue;
                knob[b]=Soft?target:Mathf.MoveToward(knob[b],target,.28f);
                b.QueueRedraw();
            }
        }
    }
}

using Godot;
using Button=Godot.Button;

namespace AstraRegent;

internal static partial class MoonInterface
{
    sealed partial class SettingsRoom
    {
        // Two integer values. The separate "Regent" control toggles the layer.
        static readonly string[] ModelKeys = ["Classic", "Moon"];
        // A settings visit has one overview and at most one open menu. The
        // screen, game input blocker and original scroll position never change.
        Tween? reveal;
        readonly Dictionary<(ModuleArea,int),Texture2D?> samples=new();

        void OpenMenu(ModuleArea id){
            if(detail!=ModuleArea.None||!menus.TryGetValue(id,out var pane))return;
            detail=id;
            pane.Show();
            veil.Show();
            Refresh();
            FirstFocus();
            if(!Soft){
                veil.Modulate=new Color(1,1,1,.22f);
                reveal=veil.CreateTween();
                reveal.SetPauseMode(Tween.TweenPauseMode.Process);
                reveal.TweenProperty(veil,"modulate",Colors.White,.115).SetTrans(Tween.TransitionType.Sine).SetEase(Tween.EaseType.Out);
            }
        }
        void Dismiss(){
            if(detail==ModuleArea.None)return;
            if(GodotObject.IsInstanceValid(reveal)&&reveal!.IsValid())reveal.Kill();
            var opener=launchers[detail];
            veil.Hide();veil.Modulate=Colors.White;
            menus[detail].Hide();
            detail=ModuleArea.None;
            Refresh();
            if(CanUse(opener))opener.GrabFocus();else FirstFocus();
        }
        void BuildMenus(){
            paper.AddChild(veil);
            veil.Draw+=()=>{
                veil.DrawRect(new Rect2(0,0,984,1080),Col("0408199c"));
                Wash(veil,new Rect2(984,0,936,1080),Col("0408199c"),Col("04081933"));
            };
            // Consume the click before dismissing, including over another
            // switch. Releasing the mouse must not activate the row beneath.
            veil.GuiInput+=e=>{
                if(e is not InputEventMouseButton{ButtonIndex:MouseButton.Left,Pressed:true})return;
                veil.AcceptEvent();Dismiss();
            };
            string WhenOff(ModuleArea area)=>ModulePolicy.Enabled(area)?"":L("已关闭，设置将保留","已關閉，設定將保留","Off · preferences kept");
            int[] art=[CardArtStyles.Default,(int)CardArtChoice.ScrollRemaster,CardArtStyles.Vanilla];
            Menu(ModuleArea.Characters,new(Left,278),new(796,356),L("战斗模型","戰鬥模型","Battle model"),
                pane=>Options(pane,ModuleArea.Characters,[L("工坊经典","工坊經典","Classic"),L("月辉王座 HD","月輝王座 HD","Moon Throne HD"),L("原版储君","原版儲君","Regent")],
                    ()=>Cfg.CharacterLayer&&Cfg.EnableCombatModel?Cfg.CombatModelStyle:2,value=>{
                        Cfg.EnableCombatModel=value<ModelKeys.Length;
                        if(value<ModelKeys.Length){Cfg.CombatModelStyle=value;Cfg.CharacterLayer=true;}
                        AstraSettings.NotifyChanged();
                    },OutfitView.LoadModelImage));
            Menu(ModuleArea.Presentation,new(Left-24,278),new(Width+48,521),L("战斗演出","戰鬥演出","Combat effects"),Performance,
                ()=>WhenOff(ModuleArea.Presentation));
            Menu(ModuleArea.Art,new(Left,396),new(796,333),L("卡牌插画","卡牌插畫","Card art"),
                pane=>Options(pane,ModuleArea.Art,[L("星穹一瞬","星穹一瞬","Stellar Moment"),L("星穹绘卷 HD","星穹繪卷 HD","Star Scroll HD"),L("原版插画","原版插畫","Original")],
                    ()=>Array.IndexOf(art,Cfg.CardArtStyle),i=>AstraCardPortraitPatch.SelectStyle(art[i]),
                    i=>AstraCardPortraitPatch.SettingsSample(art[i])));
            Menu(ModuleArea.Frames,new(Left+Pitch-25,396),new(Cell+25,342),L("卡牌边框","卡牌邊框","Card frames"),
                pane=>Options(pane,ModuleArea.Frames,[L("星夜靛蓝","星夜靛藍","Midnight Indigo"),L("月白星银","月白星銀","Moon Silver"),L("原版边框","原版邊框","Original")],
                    ()=>Cfg.CardFrameStyle,v=>{Cfg.CardFrameStyle=v;AstraSettings.NotifyChanged();}));
            Menu(ModuleArea.Theme,new(Left,514),new(492,268),L("主题范围","主題範圍","Theme scope"),
                pane=>Options(pane,ModuleArea.Theme,[L("仅储君","僅儲君","Regent only"),L("全部角色","全部角色","All characters")],
                    ()=>all?1:0,v=>{if(all!=(v==1))Switch(true);}),()=>"Shift + U");
            Menu(ModuleArea.Sound,new(Left-24,152),new(Width+48,722),L("音效与配音","音效與配音","Sound and voice"),Volume,
                ()=>L("单人 · 星穹龙姬","單人 · 星穹龍姬","Astra · Single player"));
        }
        void Menu(ModuleArea id,Vector2 pos,Vector2 size,string title,Action<Control> build,Func<string>? hint=null){
            var pane=new Control{Name=id.ToString(),Position=pos,Size=size,Visible=false,
                MouseFilter=Control.MouseFilterEnum.Stop,MouseForcePassScrollEvents=false};
            veil.AddChild(pane);menus.Add(id,pane);
            pane.Draw+=()=>{
                var r=new Rect2(1,1,size.X-2,size.Y-2);
                Rail(pane,new Rect2(3,11,size.X+3,size.Y+4),Col("02061668"),Colors.Transparent,20);
                Rail(pane,r,Col("111932"),Col("c9ac7a"),18);
                Wash(pane,new Rect2(10,11,size.X-20,66),Col("6a569c4a"),Col("54476c00"));
                HaloMark(pane,new(37,44),12,Straw);
                Word(pane,title,new(64,43),32,Math.Min(303,size.X-153),Snow,false,true);
                string sub=hint?.Invoke()??"";
                if(sub.Length!=0){
                    float span=Math.Min(size.X-282,Sans.GetStringSize(sub,HorizontalAlignment.Left,-1,20).X+4);
                    Word(pane,sub,new(size.X-92-span,45),20,span,Dusk);
                }
                Line(pane,24,81,size.X-24,81,SoftLine);
            };
            sync.Add(pane.QueueRedraw);
            build(pane);
            Inset? exit=null;
            var close=Put(pane,"Close",size.X-76,12,62,62,Dismiss,(c,s,h)=>{
                if(exit!=null)return;
                var tint=h?Snow:Dusk;
                if(h)c.DrawCircle(s*.5f,25,Col("919ed636"),true,-1,true);
                Line(c,21,21,41,41,tint,2.8f);Line(c,41,21,21,41,tint,2.8f);
            });
            exit=FitButton(close,2);
        }
        Texture2D? Sample(ModuleArea area,int index,Func<int,Texture2D?> load){
            if(samples.TryGetValue((area,index),out var t))return t;
            try{t=load(index);}
            catch(Exception e){GD.Print("UI56 sample unavailable "+area+" "+e.Message);}
            return samples[(area,index)]=t;
        }
        void Options(Control pane,ModuleArea area,string[] labels,Func<int> get,Action<int> set,Func<int,Texture2D?>? load=null){
            bool gallery=load!=null;
            for(int i=0;i<labels.Length;i++){
                int k=i;
                float x=gallery?24+254*i:16,y=gallery?102:90+80*i;
                float width=gallery?240:pane.Size.X-32,height=gallery?pane.Size.Y-126:77;
                ColorRect? tick=null;
                var b=Put(pane,"Choice"+k,x,y,width,height,()=>{
                    if(k!=get())set(k);
                    Dismiss();
                },(c,s,hot)=>{
                    bool active=k==get();
                    var edge=active?Straw:hot?Snow:Col("647699a3");
                    var ink=active?Straw:hot?Snow:FaceInk;
                    if(gallery){
                        var bounds=new Rect2(1,1,s.X-2,s.Y-2);
                        Rail(c,bounds,Col(active?"37304e":hot?"2c3859":"1b2645"),edge,11);
                        if(Sample(area,k,load!) is not {} t)DialStar(c,new(s.X/2,(s.Y-54)/2),37,edge);
                        else if(area==ModuleArea.Art){
                            var frame=new Vector2(s.X-14,s.Y-62);
                            var src=t.GetSize();
                            var dim=src*Math.Min(frame.X/src.X,frame.Y/src.Y);
                            c.DrawTextureRect(t,new Rect2((frame-dim)*.5f+new Vector2(7,8),dim),false);
                        }
                        Word(c,labels[k],new(s.X*.5f,s.Y-29),24,s.X-22,ink,true);
                    }else{
                        if(active||hot)Wash(c,new(1,2,s.X-2,s.Y-4),Col(active?"6d52779e":"49598083"),Col("4335531a"));
                        if(area==ModuleArea.Frames){
                            var color=Col(k switch{0=>"655596",1=>"c2c8e0",_=>"ca7336"});
                            var point=new Vector2(44,s.Y/2);
                            c.DrawCircle(point,19,edge,true,-1,true);
                            c.DrawCircle(point,16,color,true,-1,true);
                            HaloMark(c,point,11,Snow);
                        }
                        float left=area==ModuleArea.Frames?86:28;
                        Word(c,labels[k],new(left,s.Y/2),27,s.X-left-72,ink);
                    }
                    if(active&&tick==null){
                        var pt=new Vector2(s.X-(gallery?25:37),gallery?25:s.Y/2);
                        c.DrawCircle(pt,17,Straw,true,-1,true);
                        c.DrawPolyline(new[]{pt+new Vector2(-8,0),pt+new Vector2(-2,6),pt+new Vector2(9,-7)},Col("221e39"),3,true);
                    }
                });
                b.ToggleMode=true;
                tick=Enamel(b,new Vector2(width-(gallery?26:37),gallery?26:height*.5f),new Vector2(48,48),1,false);
                sync.Add(()=>{
                    bool chosen=k==get();
                    b.SetPressedNoSignal(chosen);
                    if(tick!=null)tick.Visible=chosen;
                });
                if(area==ModuleArea.Characters){
                    var sprite=new TextureRect{Name="Portrait",Position=new(42,8),Size=new(156,height-62),
                        ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,StretchMode=TextureRect.StretchModeEnum.KeepAspectCentered,
                        TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps,MouseFilter=Control.MouseFilterEnum.Ignore};
                    if(k!=2)sprite.Material=OutfitView.ModelCutout();
                    b.AddChild(sprite);
                    pane.VisibilityChanged+=()=>{
                        if(pane.IsVisibleInTree()&&sprite.Texture==null)sprite.Texture=Sample(area,k,load!);
                    };
                }
            }
        }
    }
}

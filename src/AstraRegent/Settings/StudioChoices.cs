using Godot;
using Button=Godot.Button;
namespace AstraRegent;

internal static partial class MoonInterface
{
    sealed partial class SettingsRoom
    {
        static AstraSettingsData Cfg=>AstraSettings.Current;
        const float Cell=441,Pitch=471;
        const float Start=169,StepY=118,RowHeight=112,PickWidth=334;
        void Modules(Control root){
            for(int i=0;i<ShelfOptions.Length;i++){
                var slot=ShelfOptions[i];var id=slot.Feature;
                int row=i/2;
                float x=Left+Pitch*(i%2),y=Start+row*StepY;
                var title=L(slot.Cn,slot.Tw,slot.En);
                bool On()=>ModulePolicy.Enabled(id);
                bool Missing()=>id==ModuleArea.Art&&!ModulePolicy.ArtPresent||id==ModuleArea.Text&&!ModulePolicy.TextPresent||
                    ArkFrames&&id==ModuleArea.Frames;
                bool expandable=id is not (ModuleArea.Icons or ModuleArea.Text);
                var image=id switch{
                    ModuleArea.Characters=>ResourceLoader.Load<Texture2D>("res://astra_regent/ui/character_icon_regent.png"),
                    ModuleArea.Frames=>ResourceLoader.Load<Texture2D>("res://astra_regent/ui/royal_card_starter.png"),
                    _=>null
                };
                void Label(Control c,Vector2 s,bool hot){
                    bool live=On();
                    bool pick=expandable&&!Missing();
                    if(hot)Wash(c,new(0,3,s.X,s.Y-6),Col("8271c54a"),Col("869ee115"));
                    if(row<3)Line(c,4,s.Y+2,Cell-6,s.Y+2,SoftLine);
                    var at=new Vector2(39,56);
                    var tint=live?Colors.White:Col("aeb8cdca");
                    if(id==ModuleArea.Sound)SoundIcon(c,at,live);
                    else if(image!=null){
                        var dim=image.GetSize()*(64f/Math.Max(image.GetWidth(),image.GetHeight()));
                        c.DrawTextureRect(image,new Rect2(at-dim*.5f,dim),false,tint);
                    }else StudioCache.Symbol(c,slot.Icon,at,tint);
                    float w=s.X-(pick?124:88);
                    Word(c,title,new(86,36),30,w,hot?Straw:live?FaceInk:Dusk);
                    Word(c,SummaryOf(id,lang),new(86,77),21,w,hot?Snow:live?Dusk:Col("99a8c2"));
                    if(pick){
                        float textWidth=Math.Min(w,Sans.GetStringSize(title,HorizontalAlignment.Left,-1,30).X);
                        var p=new Vector2(86+textWidth+24,hot?40:37);
                        c.DrawPolyline(new[]{p+new Vector2(-8,-3),p+new Vector2(0,4),p+new Vector2(8,-3)},hot?Snow:Metal,2.25f,true);
                    }
                }
                if(expandable){
                    var pick=Put(root,id+"Options",x,y,PickWidth,RowHeight,()=>OpenMenu(id),Label);
                    launchers.Add(id,pick);
                    sync.Add(()=>{
                        pick.Disabled=Missing();
                        pick.MouseDefaultCursorShape=pick.Disabled?Control.CursorShape.Arrow:Control.CursorShape.PointingHand;
                    });
                }else{
                    var text=Plane(root,id+"Label",(c,s)=>Label(c,s,false));
                    text.Position=new(x,y);text.Size=new(PickWidth,RowHeight);
                    sync.Add(text.QueueRedraw);
                }
                var b=Put(root,id.ToString(),x+PickWidth,y,Cell-PickWidth,RowHeight,
                    ()=>ModulePolicy.Set(id,!On()),(c,s,hot)=>{
                        var p=s*.5f;
                        if(hot)Pill(c,p,91,51,Col("b6cdff38"));
                        Toggle(c,p,c.ButtonPressed,c.Disabled);
                    });
                LinkToggle(b,On,Missing);
                sync.Add(()=>b.TooltipText=b.Disabled?SummaryOf(id,lang):"");
            }
        }
        void Scenes(Control root){
            var opt=ScenePreferences.Selector;
            var dial=Put(root,opt.Setting,Left+Width-350,640,350,56,FlipSelector,(c,s,hot)=>{
                var tint=hot?Snow:c.ButtonPressed?Straw:Linen;
                var rect=new Rect2(1,2,s.X-2,s.Y-4);
                Wash(c,rect,Col(hot?"47406dcc":"252447ba"),Col("192443d8"));
                c.DrawRect(rect,hot?Snow:Alpha(Trim,.58f),false,1.25f);
                DialStar(c,new(22,28),9,tint);
                Word(c,opt.Label(lang),new(43,28),23,121,tint);
                Word(c,"Ctrl + U",new(178,28),19,85,Muted);
                Toggle(c,new(s.X-43,28),c.ButtonPressed,scale:.75f);
            });
            LinkToggle(dial,()=>Cfg.ThemeSelector);
            dial.TooltipText=opt.Help(lang);
            const float gap=10;
            float tile=(Width-gap*(ScenePreferences.Cards.Length-1))/ScenePreferences.Cards.Length;
            for(int i=0;i<ScenePreferences.Cards.Length;i++){
                int index=i;
                var part=ScenePreferences.Cards[i];
                bool On()=>part.Read(Cfg);
                var b=Put(root,part.Setting,Left+(tile+gap)*i,705,tile,158,()=>{
                    part.Write(Cfg,!On());AstraSettings.NotifyChanged();
                },(c,s,hot)=>{
                    bool on=c.ButtonPressed;
                    bool light=on&&ThemeOn;
                    var art=StudioCache.Card(index);
                    c.DrawRect(new Rect2(0,0,s.X,s.Y),Col("0e1831ee"));
                    if(part.Part==ScenePart.Merchant)c.DrawTextureRect(StudioCache.Card(1),new Rect2(1,1,s.X-2,98),false,Col("9195b2"));
                    c.DrawTextureRect(art,new Rect2(1,1,s.X-2,98),false,light||hot?Colors.White:Col("7d8aa4"));
                    ShadeEnd(c,new Rect2(1,58,s.X-2,42),Col("0e1831"),false);
                    if(part.Part==ScenePart.Map){
                        var path=new Vector2[]{new(18,73),new(48,48),new(83,60),new(108,23)};
                        var ink=light||hot?Straw:Muted;
                        for(int i=1;i<path.Length;i++)
                            c.DrawDashedLine(path[i-1],path[i],Alpha(ink,.76f),1.6f,5);
                        foreach(var node in path){
                            c.DrawCircle(node,6,Col("151e40"),true,-1,true);
                            c.DrawCircle(node,4,ink,true,-1,true);
                        }
                    }
                    var edge=hot?Snow:light?Col("cfb782a0"):Col("556584a8");
                    c.DrawRect(new Rect2(1,1,s.X-2,s.Y-2),edge,false,hot?2:1);
                    if(ArkUIActive){
                        var provider=light?(part.Part==ScenePart.Merchant?L("千问","千問","Qwen"):L("龙姬","龍姬","Astra"))
                            :ArkFallback(part.Part)?"ArkUI":part.Part==ScenePart.Merchant?L("原商人","原商人","Default"):L("原版","原版","Original");
                        c.DrawRect(new Rect2(1,64,s.X-2,34),Col("080f24ec"));
                        Word(c,provider,new(10,81),20,s.X-16,light?Straw:Snow);
                    }
                    Word(c,part.Label(lang),new(9,124),20,s.X-69,hot?Straw:light?Snow:Dusk);
                    Toggle(c,new(s.X-31,124),on,scale:.61f);
                });
                LinkToggle(b,On);
                b.TooltipText=part.Help(lang);
            }
        }
        void Setting(Control root, string title,string note,float y,float space,bool last=false,Func<string>? subtitle=null){
            var line=Plane(root,"");
            line.Position=new(24,y);line.Size=new Vector2(Width,space);
            line.Draw+=()=>{
                var cy=space*.5f;
                Word(line,title,new(3,cy-16),29,258,FaceInk);
                Word(line,subtitle?.Invoke()??note,new(3,cy+21),20,268,Muted);
                if(!last)Line(line,2,space-1,Width-2,space-1,SoftLine);
            };
            if(subtitle!=null)sync.Add(line.QueueRedraw);
        }
        void Segments(Control pane,string id,float y,float space,string[] labels,Func<int> get,Action<int> set,Func<bool>? unavailable=null){
            float length=624,section=length/labels.Length;
            var wrap=new Control{Name=id,Position=new(24+Width-length,y+space*.5f-35),Size=new(length,70),MouseFilter=Control.MouseFilterEnum.Ignore};
            pane.AddChild(wrap);
            for(int i=0;i<labels.Length;i++){
                int index=i;
                var b=Put(wrap,"Choice"+i,i*section,0,section-6,70,()=>{
                    if(get()!=index)set(index);else Refresh();
                },(c,s,h)=>{
                    bool selected=get()==index;
                    var rect=new Rect2(1,3,s.X-2,s.Y-6);
                    var color=c.Disabled?Col("8490a8"):selected?Straw:h?Snow:Pewter;
                    Rail(c,rect,selected?Col("443956f2"):Col(h?"23345cef":"121e3bd9"),
                        selected?Metal:Alpha(color,h?.89f:.35f),12);
                    Word(c,labels[index],s*.5f,English?23:25,s.X-15,color,true);
                    if(selected&&!c.Disabled){
                        var p=new Vector2(s.X*.5f,s.Y-4);
                        c.DrawCircle(p,7,Col("251f39"));
                        HaloMark(c,p,8,Metal);
                    }
                });
                b.ToggleMode=true;
                sync.Add(()=>{b.Disabled=unavailable?.Invoke()==true;b.SetPressedNoSignal(get()==index);});
            }
        }
    }
}

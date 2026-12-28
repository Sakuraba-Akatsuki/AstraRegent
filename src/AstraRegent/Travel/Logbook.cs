using Godot;
using MegaCrit.Sts2.Core.Nodes.Events;

namespace AstraRegent;
internal static partial class MoonInterface
{
    // The game keeps its original layout, story, buttons, focus, vote widgets
    // and callbacks. This lease only owns presentation of a standard event.
    static void EventPaper(Lease owner){
        if(tree is not {} clock||
           owner.Host.GetNodeOrNull<Control>("VBoxContainer") is not {} page||
           page.GetNodeOrNull<RichTextLabel>("EventDescription") is not {} text||
           page.GetNodeOrNull<Label>("Title") is not {} title||
           page.GetNodeOrNull<VBoxContainer>("OptionsContainer") is not {} options)return;
        var folio=new StoryFolio(owner.Host,page,title,text,options);
        bool pending=true,failed=false;
        void Reflow(){pending=true;}
        void Sync(){
            if(!owner.Active||failed||!Live(owner.Host)||!Live(page)||!Live(options)||!Live(text)||!Live(title))return;
            try{
                if(pending){
                    pending=false;
                    folio.Rebind();
                }
                folio.Frame();
            }catch(Exception ex){
                failed=true;folio.Release();
                GD.Print("UI56 event restored to original "+ex.Message);
            }
        }
        options.ChildOrderChanged+=Reflow;
        owner.Host.Resized+=Reflow;
        clock.ProcessFrame+=Sync;
        owner.Retain(()=>{
            clock.ProcessFrame-=Sync;
            if(GodotObject.IsInstanceValid(options))options.ChildOrderChanged-=Reflow;
            if(GodotObject.IsInstanceValid(owner.Host))owner.Host.Resized-=Reflow;
            folio.Release();
        });
        Sync();
    }

    sealed class StoryFolio(Control host,Control page,Label title,RichTextLabel text,VBoxContainer options)
    {
        readonly Lease skin=new(host);
        readonly List<Choice> choices=new();
        readonly Label? shared=page.GetNodeOrNull<Label>("SharedEventLabel");
        Control? artwork;
        float x,y;
        string chapter="",body="";
        int lastCount=-1;
        bool compact;
        // Store property pairs under the same lifetime as their owner. On exit
        // containers reflow from their current text, never a saved event state.
        static void Bounds(Lease lease,Control c){
            var at=c.Position;var scale=c.Scale;var size=c.Size;var min=c.CustomMinimumSize;
            lease.Retain(()=>{
                if(!GodotObject.IsInstanceValid(c))return;
                c.Scale=scale;c.CustomMinimumSize=min;c.Size=size;c.Position=at;
                if(c.GetParent() is Container parent&&Live(parent))parent.QueueSort();
            });
        }
        static void Place(Control c,Vector2 at,float scale=1){
            var zoom=Vector2.One*scale;
            if(!c.Scale.IsEqualApprox(zoom))c.Scale=zoom;
            var delta=at-c.GetGlobalTransformWithCanvas().Origin;
            if(delta.LengthSquared()>.01f)c.Position+=delta;
        }
        static void Constant(Lease lease,Control c,string key,int value){
            bool present=c.HasThemeConstantOverride(key);
            int initial=c.GetThemeConstant(key);
            c.AddThemeConstantOverride(key,value);
            lease.Retain(()=>{
                if(!GodotObject.IsInstanceValid(c))return;
                if(present)c.AddThemeConstantOverride(key,initial);else c.RemoveThemeConstantOverride(key);
            });
        }
        static void BodyFont(Lease lease,RichTextLabel c,string key,int size){
            bool present=c.HasThemeFontSizeOverride(key);
            int initial=c.GetThemeFontSize(key);
            c.AddThemeFontSizeOverride(key,size);
            lease.Retain(()=>{
                if(!GodotObject.IsInstanceValid(c))return;
                if(present)c.AddThemeFontSizeOverride(key,initial);else c.RemoveThemeFontSizeOverride(key);
            });
        }
        static void ScrollAppearance(Lease lease,VScrollBar scroll){
            Bounds(lease,scroll);
            scroll.CustomMinimumSize=new(6,0);
            foreach(string key in new[]{"scroll","grabber","grabber_highlight","grabber_pressed"}){
                var had=scroll.HasThemeStyleboxOverride(key);
                var old=scroll.GetThemeStylebox(key);
                var fill=key=="scroll"?"ffffff20":key=="grabber"?"e7c589":"ffe6ac";
                var style=new StyleBoxFlat{BgColor=Col(fill),CornerRadiusTopLeft=3,CornerRadiusBottomLeft=3,
                    CornerRadiusTopRight=3,CornerRadiusBottomRight=3,ContentMarginLeft=3,ContentMarginRight=3,ContentMarginTop=7,ContentMarginBottom=7};
                scroll.AddThemeStyleboxOverride(key,style);
                lease.Retain(()=>{
                    if(!GodotObject.IsInstanceValid(scroll)||scroll.GetThemeStylebox(key)!=style)return;
                    if(had)scroll.AddThemeStyleboxOverride(key,old);else scroll.RemoveThemeStyleboxOverride(key);
                });
            }
        }
        internal void Release(){
            skin.Clear();choices.Clear();artwork=null;
            chapter="";body="";lastCount=-1;
        }
        internal void Rebind(){
            var scroll=text.GetVScrollBar();
            double top=body==text.Text?scroll.Value:0;
            Release();
            if(host.Size.X<1620||host.Size.Y<920||host.Size.X>2700)return;
            var rows=new List<NEventOptionButton>();
            foreach(var child in options.GetChildren()){
                if(child.IsQueuedForDeletion()||child is not Control option||!option.Visible)continue;
                if(option is not NEventOptionButton b||b.GetNodeOrNull<RichTextLabel>("Text")==null)return;
                if(b.Size.X>834||b.CustomMinimumSize.X>834)return;
                rows.Add(b);
            }
            // A foreign composition or a very large vote list should retain
            // its own layout instead of gaining buttons outside the paper.
            if(rows.Count>6)return;
            skin.Active=true;
            compact=rows.Count>=4;
            var book=Texture("folio");
            artwork=skin.Layer(host,(c,s)=>{
                if(page.IsVisibleInTree())Paint(c,s,book);
            },false,false)!;
            artwork.Name="AstraVoyageJournal";
            artwork.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
            host.MoveChild(artwork,page.GetIndex());
            if(host.GetNodeOrNull<TextureRect>("Portrait") is {} actor){
                Bounds(skin,actor);
                var origin=actor.GetGlobalTransformWithCanvas().Origin;
                actor.Scale*=1.03f;
                var desired=origin*1.03f+new Vector2(-45,-39);
                actor.Position+=desired-actor.GetGlobalTransformWithCanvas().Origin;
                skin.Tint(actor,new Color(1.38f,1.42f,1.45f,1));
            }
            skin.Tint(title,Colors.Transparent);
            Bounds(skin,text);Bounds(skin,options);
            if(shared!=null)Bounds(skin,shared);
            var h=text.HorizontalAlignment;var v=text.VerticalAlignment;
            var clipping=text.ClipContents;var fitting=text.FitContent;var active=text.ScrollActive;
            skin.Retain(()=>{
                if(!GodotObject.IsInstanceValid(text))return;
                text.HorizontalAlignment=h;text.VerticalAlignment=v;text.ClipContents=clipping;
                text.FitContent=fitting;text.ScrollActive=active;
            });
            text.HorizontalAlignment=HorizontalAlignment.Left;text.VerticalAlignment=VerticalAlignment.Top;
            text.FitContent=false;text.ScrollActive=true;text.ClipContents=true;text.CustomMinimumSize=Vector2.Zero;
            skin.Tint(text,Col("fcfbff"));
            Constant(skin,text,"line_separation",compact||rows.Count==1?5:7);
            foreach(var key in new[]{"normal_font_size","bold_font_size","italics_font_size"})BodyFont(skin,text,key,compact?26:28);
            ScrollAppearance(skin,scroll);
            Constant(skin,options,"separation",compact?7:15);
            foreach(var b in rows)choices.Add(new Choice(skin,b,choices.Count));
            body=text.Text;
            text.ScrollToLine(0);
            if(top>0)scroll.Value=top;
        }
        internal void Frame(){
            if(!skin.Active||artwork==null||!host.IsVisibleInTree()||!page.IsVisibleInTree())return;
            float center=Mathf.Clamp(host.Size.X-1920f,-205,500);
            float offset=Math.Clamp(host.Size.Y-1080,-160,160);
            bool vote=shared!=null&&shared.Visible;
            float voteHeight=vote?Math.Max(48,shared!.Size.Y)+7:0;
            int count=choices.Count;
            var origin=host.GetGlobalTransformWithCanvas().Origin;
            float top=origin.Y;
            if(lastCount!=count||chapter!=title.Text||Math.Abs(x-center)>.01f||Math.Abs(y-top)>.01f){
                lastCount=count;chapter=title.Text;x=center;y=top;
                artwork.QueueRedraw();
            }
            if(body!=text.Text){body=text.Text;text.ScrollToLine(0);}
            float total=0;
            foreach(var item in choices){
                if(!Live(item.Button)||!Live(item.Caption))return;
                total+=item.Measure();
            }
            total+=Math.Max(0,count-1)*(compact?7:15);
            float zoom=1.026f;
            var reserve=count==1?150f:count==2?85f:0f;
            float descY=compact?262:302;
            float bottom=925+offset;
            if(total>0)zoom=Math.Min(zoom,(bottom-descY-119-voteHeight)/total);
            if(zoom<.79f){Release();return;}
            float listTop=Math.Min(572+reserve,bottom-zoom*total);
            if(count==0)listTop=bottom;
            float space=Math.Max(72,listTop-descY-(compact?22:28)-voteHeight);
            var size=new Vector2(802,space);
            if(!text.Size.IsEqualApprox(size))text.Size=size;
            Place(text,new(x+941,descY));
            if(vote)Place(shared!,new(x+943,listTop-voteHeight));
            Place(options,new(x+932+(820.8f-800*zoom)*.5f,listTop),zoom);
        }
        void Paint(Control c,Vector2 size,Texture2D paper){
            var dx=x;var dy=-y;
            c.DrawPolygon([new(0,84+dy),new(size.X,84+dy),new(size.X,size.Y+dy),new(0,size.Y+dy)],
                [Col("00051106"),Col("0e153596"),Col("0e153596"),Col("00051106")]);
            var rect=new Rect2(dx+779,99+dy,1146,975+Math.Clamp(size.Y-1080,-160,160));
            c.DrawTextureRect(paper,new Rect2(rect.Position+new Vector2(-8,11),rect.Size),false,Col("020316c0"));
            c.DrawTextureRect(paper,rect,false,Col("e1dbce"));
            if(!title.Visible||chapter.Length==0)return;
            var ink=Col("ffdfa3");
            float w=755;int px=55;
            var font=Face(!Zh);
            while(px>20&&font.GetStringSize(chapter,HorizontalAlignment.Left,-1,px).X>w)px--;
            var width=font.GetStringSize(chapter,HorizontalAlignment.Left,-1,px).X;
            float start=dx+939,baseline=dy+(compact?199:228);
            c.DrawString(font,new(start,baseline+px*.357f),chapter,HorizontalAlignment.Left,w,px,ink);
            if(width+65<w){
                Star(c,start+width+34,baseline,7,ink);
                float a=start+width+52, b=start+w;
                var hue=Col("edc5799c");var end=new Color(ink,0);
                c.DrawPolygon([new(a,baseline-1),new(b,baseline-1),new(b,baseline+.6f),new(a,baseline+.6f)],[hue,end,end,hue]);
            }
        }
        sealed class Choice
        {
            internal readonly NEventOptionButton Button;
            internal readonly RichTextLabel Caption;
            readonly int number;
            readonly float minY;
            readonly Vector2 oldMin;
            readonly Control plate;
            bool locked;
            public Choice(Lease skin,NEventOptionButton button,int index){
                Button=button;number=index+1;
                Caption=button.GetNode<RichTextLabel>("Text");
                minY=Math.Max(100,button.CustomMinimumSize.Y);
                oldMin=button.CustomMinimumSize;
                locked=button.Option?.IsLocked==true;
                var originalColor=Caption.Modulate;
                Bounds(skin,Caption);
                skin.Retain(()=>{
                    if(GodotObject.IsInstanceValid(button)){
                        button.CustomMinimumSize=oldMin;
                        if(button.GetParent() is Container parent&&Live(parent))parent.QueueSort();
                    }
                    if(GodotObject.IsInstanceValid(Caption)&&Caption.Modulate==Colors.White)Caption.Modulate=originalColor;
                });
                foreach(var key in new[]{"Image","Shadow","Outline"})skin.Tint(button.GetNodeOrNull<Control>(key),Colors.Transparent);
                foreach(var con in new[]{"outline_size","shadow_outline_size","shadow_offset_x","shadow_offset_y"})Constant(skin,Caption,con,0);
                plate=skin.Layer(button,Draw,false,true,button)!;
                plate.Name="AstraFolioOption";
                void Redraw(){if(Live(plate))plate.QueueRedraw();}
                button.FocusEntered+=Redraw;button.FocusExited+=Redraw;
                skin.Retain(()=>{
                    if(!GodotObject.IsInstanceValid(button))return;
                    button.FocusEntered-=Redraw;button.FocusExited-=Redraw;
                });
            }
            internal float Measure(){
                var blocked=Button.Option?.IsLocked==true;
                if(locked!=blocked){locked=blocked;plate.QueueRedraw();}
                if(blocked&&Caption.Modulate.A<.94f)Caption.Modulate=Colors.White;
                float icon=79,right=76;
                float required=Math.Max(minY,Caption.GetContentHeight()+16f);
                var min=new Vector2(oldMin.X,required);
                if(!Button.CustomMinimumSize.IsEqualApprox(min))Button.CustomMinimumSize=min;
                var target=new Vector2(Math.Max(100,Button.Size.X-icon-right),required-16);
                if(!Caption.Size.IsEqualApprox(target))Caption.Size=target;
                var at=new Vector2(icon,8);
                if(!Caption.Position.IsEqualApprox(at))Caption.Position=at;
                return required;
            }
            void Draw(Control c,Vector2 s){
                bool hot=!locked&&AtInk(Button);
                var accent=locked?Col("9095a7"):hot?Col("ffebc3"):Col("d5af75");
                var fill=locked?Col("0b1328af"):hot?Col("34476bf2"):Col("182946eb");
                var line=locked?Col("78778977"):hot?accent:Col("948b995c");
                Rail(c,new Rect2(Vector2.Zero,s),fill,line,10);
                float mid=s.Y*.5f;
                c.DrawString(Face(false),new(16,mid+8),number.ToString("00"),HorizontalAlignment.Center,46,25,accent);
                Line(c,67,mid-25,67,mid+26,new Color(accent,.44f),1.1f);
                if(hot)Line(c,1,17,1,s.Y-17,accent,4);
                float x=s.X-43;
                if(locked){
                    c.DrawArc(new(x,mid-5),7.8f,Mathf.Pi,Mathf.Tau,30,accent,2.5f,true);
                    Line(c,x-7.8f,mid-5,x-7.8f,mid+2,accent,2.5f);
                    Line(c,x+7.8f,mid-5,x+7.8f,mid+2,accent,2.5f);
                    c.DrawRect(new Rect2(x-11,mid-1,22,15),accent,false,2.4f,true);
                    c.DrawCircle(new(x,mid+5),2.2f,accent,true,-1,true);
                    Line(c,x,mid+5,x,mid+9,accent,2);
                }else{
                    Line(c,x-12,mid,x+8,mid,accent,2.1f);
                    c.DrawPolyline([new(x+1,mid-8),new(x+9,mid),new(x+1,mid+8)],accent,2.1f,true);
                }
            }
        }
    }
}

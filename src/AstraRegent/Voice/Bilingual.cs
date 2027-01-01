using Godot;
namespace AstraRegent;

internal static partial class VoiceSystem {
    static Label? caption,englishCaption;
    static SystemFont? captionFont,englishFont;
    static Vector2 captionSize;
    static Rect2 wardrobeRect;
    static bool hadNativeRow;
    static bool NativeRow()=>Live(picker)&&picker!.IsVisibleInTree()&&
        (!MoonInterface.ThemeOn||!AstraSettings.Current.ThemeSelector||MoonInterface.ArkSelector);
    static Rect2 WardrobeRect(){
        if(currentBattle||!Live(picker))return default;
        var button=picker!.GetNodeOrNull<Control>("AstraWardrobe/Compact");
        if(button==null||!button.IsVisibleInTree())return default;
        return button.GetGlobalTransformWithCanvas()*new Rect2(Vector2.Zero,button.Size);
    }
    static void ClearWardrobe(Rect2 occupied,Vector2 size){
        if(!occupied.HasArea())return;
        float pad=Math.Clamp(size.Y*.013f,9,22);
        float LeftGap(Label row){
            var bounds=row.GetRect();
            if(bounds.End.Y<occupied.Position.Y-pad||bounds.Position.Y>occupied.End.Y+pad)return 0;
            float width=row.GetMinimumSize().X;
            return Math.Max(0,occupied.End.X+pad-(bounds.GetCenter().X-width*.5f));
        }
        float move=MathF.Ceiling(Math.Max(LeftGap(caption!),LeftGap(englishCaption!)));
        if(move<1)return;
        var adjust=new Vector2(move,0);
        caption!.Position+=adjust;
        englishCaption!.Position+=adjust;
    }

    static void AddCaptions(CanvasLayer parent){
        captionFont??=new SystemFont{FontNames=["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Arial"],FontWeight=550};
        englishFont??=new SystemFont{FontNames=["Segoe UI","Arial","Noto Sans"],FontWeight=550};
        Label Row(string name,Font face,Color color){
            var line=new Label{Name=name,Visible=false,MouseFilter=Control.MouseFilterEnum.Ignore,
                FocusMode=Control.FocusModeEnum.None,HorizontalAlignment=HorizontalAlignment.Center,
                VerticalAlignment=VerticalAlignment.Center,AutoTranslateMode=Node.AutoTranslateModeEnum.Disabled,
                AutowrapMode=TextServer.AutowrapMode.Off,TextDirection=Control.TextDirection.Ltr};
            line.AddThemeFontOverride("font",face);
            line.AddThemeColorOverride("font_color",color);
            line.AddThemeColorOverride("font_outline_color",new Color("050919fa"));
            line.AddThemeColorOverride("font_shadow_color",new Color("020612d9"));
            line.AddThemeConstantOverride("shadow_offset_y",2);
            line.AddThemeConstantOverride("shadow_offset_x",0);
            line.AddThemeConstantOverride("line_spacing",0);
            parent.AddChild(line);
            return line;
        }
        caption=Row("AstraSubtitles",captionFont,new Color("fff0ce"));
        englishCaption=Row("AstraSubtitlesEnglish",englishFont,new Color("e1edff"));
    }

    // Most lines fit without wrapping. Split very long spoken English near its natural
    // pause, keeping the full original wording and avoiding a single trailing word.
    static (string text,int font) FitLine(string source,Font face,int preferred,int minimum,float width,bool english){
        float Measure(string t,int font)=>face.GetStringSize(t,HorizontalAlignment.Left,-1,font).X;
        int scale=preferred;
        while(scale>minimum&&Measure(source,scale)>width)scale--;
        if(Measure(source,scale)<=width)return (source,scale);
        float best=float.PositiveInfinity;
        int at=-1;
        for(int i=2;i<source.Length-2;i++){
            if(english&&source[i]!=' ')continue;
            if(!english&&"，。！？、；：…」』）".Contains(source[i]))continue;
            var left=source[..i];var right=source[i..].TrimStart();
            float a=Measure(left,preferred),b=Measure(right,preferred);
            float score=Math.Max(a,b)+.18f*Math.Abs(a-b);
            if(Math.Max(a,b)<=width){
                if(".?!。？！".Contains(left[^1]))score*=.63f;
                else if(",;:，、".Contains(left[^1]))score*=.87f;
            }
            if(score<best){best=score;at=i;}
        }
        if(at<0)return (source,scale);
        string first=source[..at],second=source[at..].TrimStart();
        scale=preferred;
        while(scale>minimum&&Math.Max(Measure(first,scale),Measure(second,scale))>width)scale--;
        return (first+"\n"+second,scale);
    }

    static void LayoutCaption(){
        if(saying==null)return;
        Vector2 size=scene!.Root.GetVisibleRect().Size;
        if(size.X<1||size.Y<1)return;
        var part=shopReplyShown&&saying.Reply!=null?saying.Reply:saying;
        if(saying.AtShop){
            part=part with { Caption=part.Actor+"  ·  "+part.Caption };
        }
        hadNativeRow=NativeRow();
        LayoutPair(part,currentBattle,size);
        wardrobeRect=WardrobeRect();
        ClearWardrobe(wardrobeRect,size);
        captionSize=size;
    }
    static void LayoutPair(VoiceLine line,bool combat,Vector2 size){
        var scale=Mathf.Clamp(Math.Min(size.Y/1080f,size.X/1632f),.53f,1.55f);
        // The lower left of the selection screen has the wardrobe shortcut.
        // Combat's bottom edge stays above the hand and the health bar row.
        float width=MathF.Floor(size.X*(combat?.68f:line.Scene=="shop"?.61f:.448f));
        float Place(Label line,Font face,string words,int preferred,int limit,bool english,float bottom){
            var (text,font)=FitLine(words,face,Math.Max(12,Mathf.RoundToInt(scale*preferred)),
                Math.Max(11,Mathf.RoundToInt(scale*limit)),width-16*scale,english);
            line.AddThemeFontSizeOverride("font_size",font);
            line.AddThemeConstantOverride("outline_size",Math.Max(4,Mathf.RoundToInt(font*.235f)));
            line.Text=text;
            float height=MathF.Ceiling(face.GetHeight(font))*(text.Contains('\n')?2:1);
            height=Math.Max(height,line.GetCombinedMinimumSize().Y);
            line.Size=new Vector2(width,height);
            line.Position=new Vector2(MathF.Round((size.X-line.Size.X)*.5f),MathF.Round(bottom-line.Size.Y));
            return line.Position.Y;
        }
        // ArkUI puts the character portraits across the bottom of its page.
        bool arkRow=!combat&&MoonInterface.ArkUIActive&&Live(picker)&&
            picker!.IsVisibleInTree()&&picker.HasNode("ArkStageFrame");
        bool variants=picker?.GetType().Name is "NDreadScreen" or "NBlitzScreen";
        float anchor=combat?.690f:arkRow?.775f:hadNativeRow?(variants?.269f:.786f):.966f;
        float y=Place(englishCaption!,englishFont!,line.English,26,22,true,size.Y*anchor);
        Place(caption!,captionFont!,line.Caption,32,27,false,y-scale*1.5f);
        caption!.AddThemeColorOverride("font_color",new Color(line.Scene=="shop"&&line.Actor=="Astra"?"eedcff":"fff0ce"));
    }
    static void ShowCaptions(bool visible){
        if(caption!.Visible!=visible)caption.Visible=visible;
        if(englishCaption!.Visible!=visible)englishCaption.Visible=visible;
    }
    static void ClearCaptions(){
        if(Live(caption)){caption!.Hide();caption.Text="";}
        if(Live(englishCaption)){englishCaption!.Hide();englishCaption.Text="";}
    }
}

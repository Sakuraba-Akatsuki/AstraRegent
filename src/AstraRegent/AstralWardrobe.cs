using Godot;
using HarmonyLib;
using System.Runtime.CompilerServices;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.UI;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using Button=Godot.Button;
using GFile=Godot.FileAccess;
namespace AstraRegent;

// Nothing here changes the selected character, unlocks, lobby or combat state.
[HarmonyPatch(typeof(NCharacterSelectScreen),"SelectCharacter")]
internal static class AstralWardrobe
{
    static readonly ConditionalWeakTable<NCharacterSelectScreen,OutfitView> Windows=new();
    [HarmonyPrefix, HarmonyPriority(Priority.First)]
    static void BeforeSelection(NCharacterSelectScreen __instance,NCharacterSelectButton __0)
    {
        // Retire the old controls before another skin replaces the background.
        if(__0 is not {IsRandom:false,IsLocked:false,Character:Regent})Close(__instance);
    }
    [HarmonyPostfix]
    static void Postfix(NCharacterSelectScreen __instance,NCharacterSelectButton __0)
    {
        Update(__instance,__0);
    }
    internal static void Update(NCharacterSelectScreen screen,NCharacterSelectButton? who=null)
    {
        if(!GodotObject.IsInstanceValid(screen)||!screen.IsInsideTree()||screen.IsQueuedForDeletion())return;
        try{
            if(!RegentSkin.Active){Close(screen);return;}
            who??=screen.FindChildren("*","Control",true,false).OfType<NCharacterSelectButton>().FirstOrDefault(x=>x.IsSelected);
            if(who is {IsRandom:false,IsLocked:false,Character:Regent})
                Windows.GetValue(screen,k=>new OutfitView(k)).Track(who);
            else Close(screen);
        }catch(Exception ex){GD.PrintErr("ASTRA_SELECT selector unavailable: "+ex);}
    }
    // A selector can restore the character after our Harmony callback or
    // replace its button while the lobby stays open. Reuse the same view,
    // and never select a character or change the active skin here.
    internal static void Reconcile(NCharacterSelectScreen screen,NCharacterSelectButton? current)
    {
        if(!RegentSkin.Managed||!RegentSkin.Active)return;
        if(current is not {IsRandom:false,IsLocked:false,Character:Regent}||
           screen.Lobby?.LocalPlayer.character is not Regent)current=null;
        if(Windows.TryGetValue(screen,out var view)){
            if(!view.Tracks(current))view.Track(current);
        }else if(current!=null)Update(screen,current);
    }
    internal static void Close(NCharacterSelectScreen screen)
    {
        if(!GodotObject.IsInstanceValid(screen))return;
        screen.SetMeta("astra_outfit",false);
        if(Windows.TryGetValue(screen,out var view))view.Track(null);
    }
    internal static void Forget(NCharacterSelectScreen screen)=>Windows.Remove(screen);
}

[HarmonyPatch(typeof(NCharacterSelectScreen),"OnSubmenuOpened")]
internal static class ReopenAstralWardrobe {
    [HarmonyPostfix]static void Postfix(NCharacterSelectScreen __instance){MeridianLoad.Prepare(__instance);AstralWardrobe.Update(__instance);}
}
[HarmonyPatch(typeof(NCharacterSelectScreen),"OnSubmenuClosed")]
internal static class CloseAstralWardrobe {
    [HarmonyPrefix]static void Prefix(NCharacterSelectScreen __instance)=>AstralWardrobe.Close(__instance);
}

internal sealed class OutfitView
{
    readonly NCharacterSelectScreen parent;
    readonly Control root, panel, decor;
    readonly FinisherSpeedPicker speed;
    readonly Button reveal, enlarge;
    readonly Label title;
    readonly Label[] tags=new Label[3];
    readonly Button[] picks=new Button[3];
    readonly Button[,] arrows=new Button[3,2];
    readonly TextureRect model;
    readonly Texture2D?[] models=new Texture2D?[3];
    readonly Control sample;
    readonly Control large;
    readonly Control illustration;
    readonly Label largeTitle;
    readonly NinePatchRect? backdrop;
    readonly Control? remote;
    readonly Control? backstop;
    readonly Control? readyPanel;
    readonly Label fallback;
    bool selected,disposed,zoomed,blockInput,hoverPreview;
    bool compact,partyOpen;
    NCharacterSelectButton? tracked;
    static readonly NodePath RegentScene=new("AnimatedBg/REGENT_bg");
    NCard? card;
    int modelId=-1,previousArt=-1,previousFrame=-1;
    readonly string[] rowNames={"Battle","Artwork","Frame"};
    static bool Zh=>LocManager.Instance.Language is "zhs" or "zht";
    static Color Col(string v)=>new(v);
    static bool Live(Node? n)=>n!=null&&GodotObject.IsInstanceValid(n)&&!n.IsQueuedForDeletion()&&n.IsInsideTree();
    static Control Box(Node owner,string name,float x,float y,float w,float h)
    {
        var c=new Control{Name=name,Position=new Vector2(x,y),Size=new Vector2(w,h),MouseFilter=Control.MouseFilterEnum.Ignore};
        owner.AddChild(c);return c;
    }
    static Label Caption(Control owner,string name,float x,float y,float w,float h,int px,Color color,HorizontalAlignment align=HorizontalAlignment.Left)
    {
        var l=new Label{Name=name,Position=new(x,y),Size=new(w,h),MouseFilter=Control.MouseFilterEnum.Ignore,HorizontalAlignment=align,VerticalAlignment=VerticalAlignment.Center,ClipText=true};
        l.AddThemeFontSizeOverride("font_size",px);
        l.AddThemeColorOverride("font_color",color);
        l.AddThemeColorOverride("font_shadow_color",Col("090718bf"));
        l.AddThemeConstantOverride("shadow_offset_y",2);
        owner.AddChild(l);return l;
    }
    static Button Key(Control owner,string name,float x,float y,float w,float h,int px=26)
    {
        var b=new Button{Name=name,Position=new(x,y),Size=new(w,h),ClipText=true,
            MouseDefaultCursorShape=Control.CursorShape.PointingHand,FocusMode=Control.FocusModeEnum.All,
            MouseFilter=Control.MouseFilterEnum.Stop, MouseForcePassScrollEvents=false};
        foreach(var part in new[]{"normal","hover","pressed","hover_pressed","disabled","focus"}){
            var style=new StyleBoxFlat{
                BgColor=Col(part switch{"hover"=>"43568b66","pressed"=>"936e4170","hover_pressed"=>"96764355",_=>"00000000"}),
                CornerRadiusTopLeft=7,CornerRadiusTopRight=7,CornerRadiusBottomLeft=7,CornerRadiusBottomRight=7
            };
            style.SetContentMarginAll(0);
            if(part=="focus"){style.BorderColor=Col("f0cf8080");style.SetBorderWidthAll(1);}
            b.AddThemeStyleboxOverride(part,style);
        }
        b.AddThemeFontSizeOverride("font_size",px);
        b.AddThemeColorOverride("font_color",Col("fbf1dd"));
        b.AddThemeColorOverride("font_hover_color",Col("ffda88"));
        b.AddThemeColorOverride("font_focus_color",Col("ffe2ab"));
        b.AddThemeColorOverride("font_pressed_color",Col("ffea95"));
        b.AddThemeConstantOverride("outline_size",3);
        b.AddThemeColorOverride("font_outline_color",Col("080e29bc"));
        owner.AddChild(b);return b;
    }
    static TextureRect Art(Node owner,string name)
    {
        var view=new TextureRect{Name=name,ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,
            StretchMode=TextureRect.StretchModeEnum.KeepAspectCentered, MouseFilter=Control.MouseFilterEnum.Ignore,
            TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps};
        owner.AddChild(view);return view;
    }
    public OutfitView(NCharacterSelectScreen screen)
    {
        parent=screen;
        remote=parent.GetNodeOrNull<Control>("RemotePlayerContainer");
        backstop=parent.GetNodeOrNull<Control>("CharacterUnlockAnimationBackstop");
        readyPanel=parent.GetNodeOrNull<Control>("ReadyAndWaitingPanel");
        backdrop=parent.GetNodeOrNull<NinePatchRect>("InfoPanel/NinePatchRect");
        root=Box(screen,"AstraWardrobe",0,0,700,246);
        root.Visible=false;
        if(backstop!=null)screen.MoveChild(root,Math.Max(0,backstop.GetIndex()));
        panel=Box(root,"Panel",0,0,700,246);
        panel.MouseFilter=Control.MouseFilterEnum.Stop;
        panel.Draw+=()=>DrawPanel(panel);
        title=Caption(panel,"Title",69,10,262,42,28,Col("f2d7a3"));
        for(int i=0;i<3;i++){
            int ri=i;
            float y=54+58*i;
            var tag=tags[i]=Caption(panel,rowNames[i],65,y,89,55,24,Col("c7cfeb"));
            var b=picks[i]=Key(panel,rowNames[i]+"Value",191,y,176,54,25);
            b.Pressed+=()=>Advance(ri,1);
            b.GuiInput+=ev=>{
                if(ev is InputEventMouseButton mb&&mb.Pressed&&mb.ButtonIndex==MouseButton.Right){b.AcceptEvent();Advance(ri,-1);}
                if(ev is InputEventKey key&&key.Pressed&&!key.Echo&&key.Keycode is Godot.Key.Left or Godot.Key.Right){
                    b.AcceptEvent();Advance(ri,key.Keycode==Godot.Key.Left?-1:1);}
            };
            for(int j=0;j<2;j++){
                int dir=j==0?-1:1;
                Button arrow=arrows[i,j]=Key(panel,rowNames[i]+(dir<0?"Prev":"Next"),dir<0?140:367,y+1,49,52);
                arrow.Draw+=()=>Chevron(arrow,dir);
                arrow.Pressed+=()=>Advance(ri,dir);
                arrow.MouseEntered+=arrow.QueueRedraw;arrow.MouseExited+=arrow.QueueRedraw;
            }
        }
        illustration=Box(root,"Examples",420,17,272,211);
        model=Art(illustration,"ModelPreview");
        sample=Box(illustration,"CardPreview",0,0,272,211);
        fallback=Caption(sample,"CardFallback",130,46,135,105,20,Col("e5d7b4"),HorizontalAlignment.Center);
        fallback.Visible=false;
        enlarge=Key(panel,"Inspect",421,16,265,212);
        enlarge.Pressed+=()=>SetZoom(!zoomed);
        enlarge.MouseEntered+=()=>{hoverPreview=true;panel.QueueRedraw();};
        enlarge.MouseExited+=()=>{hoverPreview=false;panel.QueueRedraw();};
        large=Box(root,"Details",0,266,700,402);
        large.Visible=false;
        large.MouseFilter=Control.MouseFilterEnum.Stop;
        large.Draw+=()=>DrawDetails(large);
        largeTitle=Caption(large,"Current",36,9,611,46,23,Col("f5da9a"));
        var xButton=Key(large,"Close",633,8,55,48,30);xButton.Text="×";xButton.Pressed+=()=>SetZoom(false);
        reveal=Key(root,"Compact",0,0,266,56,25);
        reveal.Pressed+=ToggleControls;
        reveal.Visible=false;
        foreach(var state in new[]{"normal","hover","focus","pressed"}){
            var style=new StyleBoxFlat{BgColor=Col(state=="normal"?"0d1633ec":"202c55fc"),BorderColor=Col(state=="normal"?"ad8859":"ffe6a7")};
            style.SetCornerRadiusAll(12);style.SetBorderWidthAll(2);style.SetContentMarginAll(0);
            reveal.AddThemeStyleboxOverride(state,style);
        }
        speed=new FinisherSpeedPicker(root,false);
        decor=Box(root,"InfoTrim",0,250,700,410);
        decor.Draw+=()=>DrawTrim(decor);
        root.MoveChild(illustration,root.GetChildCount()-1);
        root.TreeExiting+=Detach;
        // Let Godot finish propagating a replacement menu's Show() to the
        // children before hiding the whole group. A nested Hide() can leave
        // the rate buttons marked visible even though the parent is hidden.
        root.VisibilityChanged+=()=>{
            if(root.IsVisibleInTree())Callable.From(GuardVisibility).CallDeferred();
        };
        screen.Resized+=Layout;
        if(remote!=null)remote.VisibilityChanged+=Layout;
        if(readyPanel!=null)readyPanel.VisibilityChanged+=Layout;
        if(backstop!=null)backstop.VisibilityChanged+=Layout;
        if(backdrop!=null)backdrop.Resized+=Layout;
        AstraSettings.Applied+=UpdateSelection;
        foreach(var btn in picks)btn.FocusEntered+=()=>panel.QueueRedraw();
        panel.GuiInput+=ev=>{if(ev is InputEventMouseButton m&&m.Pressed)SetZoom(false);};
    }
    void Detach()
    {
        if(disposed)return;
        Track(null);
        root.Hide();
        disposed=true;AstraSettings.Applied-=UpdateSelection;
        if(GodotObject.IsInstanceValid(parent)){
            parent.Resized-=Layout;
            if(GodotObject.IsInstanceValid(remote))remote!.VisibilityChanged-=Layout;
            if(GodotObject.IsInstanceValid(readyPanel))readyPanel!.VisibilityChanged-=Layout;
            if(GodotObject.IsInstanceValid(backdrop))backdrop!.Resized-=Layout;
            if(GodotObject.IsInstanceValid(backstop))backstop!.VisibilityChanged-=Layout;
            AstralWardrobe.Forget(parent);
        }
        // A detached submenu may be cached and re-added. Never leave a
        // visible, disconnected instance next to the newly attached panel.
        if(!root.IsQueuedForDeletion()&&GodotObject.IsInstanceValid(parent)&&!parent.IsQueuedForDeletion())root.QueueFree();
    }

    internal bool Tracks(NCharacterSelectButton? button)=>ReferenceEquals(tracked,button);
    internal void Track(NCharacterSelectButton? button)
    {
        if(disposed)return;
        if(tracked==null && button!=null)RenderingServer.FramePreDraw+=CheckSelection;
        if(tracked!=null && button==null)RenderingServer.FramePreDraw-=CheckSelection;
        tracked=button;
        CheckSelection();
    }

    bool MatchesSelection()
    {
        if(!RegentSkin.Active)return false;
        // A custom picker can update the lobby without clicking the native
        // button. Neither a stale Regent button nor a teammate is sufficient.
        if(!Live(tracked)||!tracked!.IsSelected||tracked.IsRandom||tracked.IsLocked||tracked.Character is not Regent||
            !Live(parent)||!parent.IsVisibleInTree()||parent.Lobby?.LocalPlayer.character is not Regent)return false;
        if(!tracked.IsVisibleInTree()&&(!Live(backdrop)||!backdrop!.IsVisibleInTree()))return false;
        var scene=parent.GetNodeOrNull<Control>(RegentScene);
        return Live(scene)&&scene!.IsVisibleInTree()&&scene.Modulate.A>.001f;
    }

    void GuardVisibility()
    {
        if(!disposed&&Live(root)&&root.Visible&&(!selected||blockInput||!MatchesSelection()))root.Hide();
    }

    readonly MeridianSlot meridian=new();
    readonly MoonInterface.SkinPlacement arkPicker=new();
    bool starPanel, lastTheme, lastDial;
    bool PopupWardrobe=>MoonInterface.ThemeOn||MoonInterface.ArkSelector;
    void CheckSelection()
    {
        if(disposed)return;
        if(lastTheme!=MoonInterface.ThemeOn||lastDial!=AstraSettings.Current.ThemeSelector){
            lastTheme=MoonInterface.ThemeOn;lastDial=AstraSettings.Current.ThemeSelector;
            starPanel=false;SetZoom(false);if(selected)Sync();else Layout();
        }
        bool active=MatchesSelection();
        meridian.Sync(parent, active ? parent.GetNodeOrNull<Control>(RegentScene) : null);
        if(active==selected)return;
        selected=active;
        if(active&&MoonInterface.ArkSelector)arkPicker.Apply(parent,(parent.Size-new Vector2(1920,1080))*.5f);
        else arkPicker.Release();
        // MeridianSlot controls the old movie only when fallback is needed.
        if(!active){starPanel=false;
            root.Hide();
            hoverPreview=false;
            SetZoom(false);
            return;
        }
        // The real preview is created in Sync once the panel is requested.
        Sync();
    }

    void ToggleControls()
    {
        if(!selected||blockInput||!MatchesSelection())return;
        SetZoom(false);
        if(compact)partyOpen=!partyOpen; else if(PopupWardrobe)starPanel=!starPanel;
        else{
            var cfg=AstraSettings.Current;
            cfg.HideSelectControls=!cfg.HideSelectControls;
            AstraSettings.Save();
        }
        reveal.ReleaseFocus(); if(PopupWardrobe){Sync();return;}
        Layout();
    }
    void Advance(int section,int dir)
    {
        if(section==2&&MoonInterface.ArkFrames)return;
        if(!selected||disposed||blockInput||!root.IsVisibleInTree()||!MatchesSelection())return;
        var cfg=AstraSettings.Current;
        if(section==0){
            int modelId=cfg.CharacterLayer&&cfg.EnableCombatModel?cfg.CombatModelStyle:2;
            int v=(modelId+3+dir)%3;
            cfg.EnableCombatModel=v!=2;
            if(v<2){cfg.CharacterLayer=true;cfg.CombatModelStyle=v;}
        }else if(section==1)cfg.CardArtStyle=CardArtStyles.Next(cfg.CardArtStyle,dir);
        else cfg.CardFrameStyle=(Math.Clamp(cfg.CardFrameStyle,0,2)+3+dir)%3;
        AstraSettings.NotifyChanged();
    }
    void SetupCard()
    {
        if(Live(card))return;
        try{
            var model=ModelDb.Card<SevenStars>();
            card=NCard.Create(model,ModelVisibility.Visible);
            if(card==null){fallback.Visible=true;return;}
            card.Name="AstraSample";
            sample.AddChild(card);
            card.UpdateVisuals(PileType.None,CardPreviewMode.None);
            card.MouseFilter=Control.MouseFilterEnum.Ignore;
            foreach(var c in card.FindChildren("*","Control",true,false).OfType<Control>())
                c.MouseFilter=Control.MouseFilterEnum.Ignore;
            fallback.Visible=false;
        }catch(Exception e){
            if(GodotObject.IsInstanceValid(card))card!.Hide();
            fallback.Visible=true;GD.PrintErr("ASTRA_SELECT card sample: "+e.Message);
        }
    }
    void UpdateSelection(ModuleArea areas){
        if((areas&(ModuleArea.Characters|ModuleArea.Art|ModuleArea.Frames|ModuleArea.Presentation|ModuleArea.Theme|ModuleArea.Wardrobe))!=0)Sync();
    }
    void Sync()
    {
        if(disposed||!selected||!Live(root))return;
        var cfg=AstraSettings.Current;
        bool zh=Zh;
        if(PopupWardrobe && !starPanel && !partyOpen && remote?.Visible!=true){Layout();return;} SetupCard(); speed.Refresh();
        title.Text=zh?"外观搭配":"Appearance";
        string[] captions=zh?["模型","卡面","卡框"]:["Model","Art","Frame"];
        var choice=CardArtStyles.Lookup(cfg.CardArtStyle);
        var character=cfg.CharacterLayer&&cfg.EnableCombatModel?cfg.CombatModelStyle:2;
        string[] names=zh?["工坊经典","月辉王座 HD","原版储君"]:["Classic","Moon Throne HD","Regent"];
        string[] borders=zh?["星夜靛蓝","月白星银","储君原版"]:["Midnight Indigo","Moon Silver","Original"];
        bool artAvailable=ResourceLoader.Exists("res://astra_regent_cards/seven_stars.png");
        string[] texts=[names[character],artAvailable?(zh?choice.Zh:choice.En):(zh?"未装卡面包":"No art pack"),borders[cfg.CardFrameStyle]];
        if(MoonInterface.ArkFrames)texts[2]="ArkUI";
        for(int i=0;i<3;i++){
            tags[i].Text=captions[i];
            tags[i].AddThemeFontSizeOverride("font_size",zh?25:21);
            Button v=picks[i];v.Text=texts[i];
            v.AddThemeFontSizeOverride("font_size",zh?(i==1?23:25):20);
            v.Disabled=i==1&&!artAvailable||i==2&&MoonInterface.ArkFrames;
            v.TooltipText=i==1&&!artAvailable?(zh?"安装卡面包后可切换":"Install the card art pack to enable this option"):"";
            arrows[i,0].Disabled=v.Disabled;arrows[i,1].Disabled=v.Disabled;
        }
        fallback.Text=zh?"七星":"Seven Stars";
        enlarge.TooltipText=zh?"查看外观预览":"Inspect appearance";
        largeTitle.Text=names[character]+"   ·   "+texts[1]+"   ·   "+texts[2];
        largeTitle.AddThemeFontSizeOverride("font_size",zh?24:20);
        if(character!=modelId||model.Texture==null){
            modelId=character;model.Texture=ModelImage(character);
            model.Modulate=Colors.White;
            model.Material=modelId!=2?ModelCutout():null;
        }
        if(previousArt!=cfg.CardArtStyle||previousFrame!=cfg.CardFrameStyle){
            previousArt=cfg.CardArtStyle;previousFrame=cfg.CardFrameStyle;
            if(Live(card)){
                try{card!.UpdateVisuals(PileType.None,CardPreviewMode.None);}
                catch(Exception e){GD.PrintErr("ASTRA_SELECT card update: "+e.Message);}
            }
        }
        Layout();panel.QueueRedraw();
    }
    static ShaderMaterial? PortraitMaterial;
    internal static ShaderMaterial ModelCutout()
    {
        const string silhouette="""
            shader_type canvas_item;
            render_mode unshaded;
            void fragment(){
              vec4 paint=texture(TEXTURE,UV);
              float a=smoothstep(.018,.097,length(paint.rgb-vec3(19.,22.,39.)/255.));
              COLOR=vec4(paint.rgb,a*paint.a);
            }
            """;
        return PortraitMaterial??=new ShaderMaterial{Shader=new Shader{Code=silhouette}};
    }
    Texture2D? ModelImage(int id)=>models[id]??=LoadModelImage(id);
    internal static Texture2D? LoadModelImage(int id)
    {
        if(id==2)return ResourceLoader.Load<Texture2D>("res://images/packed/character_select/char_select_regent.png");
        string path="res://astra_regent/observatory/"+(id==0?"classic":"hd")+".png";
        if(!GFile.FileExists(path))return null;
        using var im=Image.CreateEmpty(1,1,false,Image.Format.Rgba8);
        if(im.LoadPngFromBuffer(GFile.GetFileAsBytes(path))!=Error.Ok)return null;
        im.GenerateMipmaps();
        return ImageTexture.CreateFromImage(im);
    }
    void SetZoom(bool value)
    {
        if(zoomed==value||disposed)return;
        zoomed=value;
        enlarge.Text=value?(Zh?"返回角色介绍":"Back to details"):"";
        enlarge.TooltipText=value?"":(Zh?"放大预览":"Inspect appearance");
        large.Visible=value;
        Layout();
        panel.QueueRedraw();
    }
    void PositionExamples()
    {
        illustration.Position=zoomed?large.Position:new Vector2(424,18);
        model.Position=zoomed?new Vector2(43,72):new Vector2(0,12);
        model.Size=zoomed?new Vector2(282,309):new Vector2(134,179);
        if(modelId==2){
            model.Position=zoomed?new Vector2(74,79):new Vector2(18,26);
            model.Size=zoomed?new Vector2(210,292):new Vector2(100,151);
        }
        if(Live(card)){
            card!.Scale=Vector2.One*(zoomed?.733f:.396f);
            card.RotationDegrees=0;
            card.Position=zoomed?new Vector2(518,229):new Vector2(197,106);
        }
    }
    void Layout()
    {
        if(disposed||!Live(root))return;
        blockInput=backstop?.Visible==true||readyPanel?.Visible==true;
        root.Visible=selected&&!blockInput;
        if(!root.Visible)return;
        var vp=parent.Size;
        float left=backdrop!=null?backdrop.GlobalPosition.X:209f;
        // Avoid moving the native information panel or the party roster.
        left=Math.Clamp(left,32,Math.Max(32,vp.X-730));
        bool party=remote?.Visible==true;
        if(party!=compact){compact=party;partyOpen=false;}
        float top=backdrop!=null?backdrop.GlobalPosition.Y:321f;
        if(top<230||top>vp.Y*.6f)top=321f+(vp.Y-1080f)*.5f;
        root.Position=new Vector2(left,Math.Max(14f,top-266f));
        bool expanded=compact?partyOpen:PopupWardrobe?starPanel:!AstraSettings.Current.HideSelectControls;
        bool ark=MoonInterface.ArkUIActive&&!compact&&parent.HasNode("ArkStageFrame");
        if(ark&&expanded)root.Position=new Vector2(Math.Max(20,(vp.X-700)*.5f),Math.Max(14,(vp.Y-360)*.5f));
        panel.Visible=expanded;
        reveal.Visible=true;
        float shift=0;
        if(compact&&expanded){
           float right=(remote!.GetGlobalRect().End.X+16f)-parent.GlobalPosition.X;
           shift=Math.Max(0,Math.Min(vp.X-719,right)-left);
           root.Position=new Vector2(left+shift,Math.Max(10f,top-261f));
        }
        if(compact){
            reveal.Position=new Vector2(6-shift,top+413-root.Position.Y);
            reveal.Size=new Vector2(266,56);
            reveal.Text=expanded?(Zh?"收起外观":"Close panel"):(Zh?"外观搭配":"Appearance");
        }else{
            reveal.Position=expanded?new Vector2(295,10):new Vector2(MoonInterface.ThemeOn?50:0,(MoonInterface.ThemeOn?top+423:top-68)-root.Position.Y);
            if(!ark&&!expanded&&MoonInterface.ThemeOn&&!AstraSettings.Current.ThemeSelector)
                reveal.Position=new Vector2(Math.Max(202,(vp.X-1920)*.5f+262f),vp.Y-332)-root.Position;
            if(ark&&!expanded)reveal.Position=new Vector2(Math.Max(235,vp.X*.15f),vp.Y-331)-root.Position;
            reveal.Size=expanded?new Vector2(105,43):new Vector2(Zh?197:220,54);
            reveal.Text=expanded?(Zh?"隐藏":"Hide"):(Zh?"外观与调速":"Show controls");
        }
        reveal.AddThemeFontSizeOverride("font_size",compact?25:expanded?22:24);
        illustration.Visible=panel.Visible;
        if(!panel.Visible&&zoomed){zoomed=false;large.Hide();enlarge.Text="";}
        // Stay below the information / expanded preview. The same space is
        // reserved for the outfit toggle when a party lobby is shown.
        float lower=Math.Max(top+402,backdrop?.GetGlobalRect().End.Y??top+402)+14;
        if(ark)lower=root.Position.Y+256;
        speed.FitToWardrobe(!compact && (PopupWardrobe || parent.GetNodeOrNull<Control>("AscensionPanel")?.IsVisibleInTree()==true)); speed.Root.Position=new Vector2(-shift,lower-root.Position.Y);
        speed.Root.Visible=expanded && !compact && lower+speed.Root.Size.Y<=vp.Y-158;
        decor.Visible=expanded&&!compact&&!zoomed&&!PopupWardrobe;
        decor.Position=new Vector2(.0f,top-root.Position.Y);
        decor.Size=new Vector2(700,backdrop?.Size.Y??402f);
        decor.QueueRedraw();
        large.Position=new Vector2(-shift,top-root.Position.Y);
        PositionExamples();
    }
    static void Line(Control n,float a,float b,float x,float y,Color c,float w=1.3f)
        =>n.DrawLine(new Vector2(a,b),new Vector2(x,y),c,w,true);
    static void Star(Control c,float x,float y,float l,Color hue)
    {
        var points=new Vector2[8];var origin=new Vector2(x,y);
        for(int i=0;i<8;i++)points[i]=origin+Vector2.FromAngle(i*Mathf.Pi/4)*((i&1)==0?l:l*.264f);
        c.DrawColoredPolygon(points,hue);
    }
    static Vector2[] Corners(float x,float y,float w,float h,float d)
        =>[new(x+d,y),new(x+w-d,y),new(x+w,y+d),new(x+w,y+h-d),new(x+w-d,y+h),new(x+d,y+h),new(x,y+h-d),new(x,y+d),new(x+d,y)];
    static void Outline(Control n,float x,float y,float w,float h,float d,Color background,Color line)
    {
        var p=Corners(x,y,w,h,d);
        if(background.A>.0f)n.DrawColoredPolygon(p[..8],background);
        n.DrawPolyline(p,line,1.5f,true);
    }
    static void Chevron(Button b,int d)
    {
        Color c=b.Disabled?Col("6e7796"):(b.IsHovered()||b.HasFocus()?Col("fff4ca"):Col("dfbe86"));
        float x=b.Size.X*.5f,y=b.Size.Y*.5f;
        b.DrawPolyline([new(x-5*d,y-9),new(x+4*d,y),new(x-5*d,y+9)],c,3,true);
    }
    static void Symbol(Control n,int row,Vector2 center)
    {
        var metal=Col("ecc786");
        Vector2 V(float x,float y)=>center+new Vector2(x,y);
        if(row==0){
           n.DrawPolyline([V(-13,-7),V(-6,0),V(0,-11),V(6,0),V(13,-7),V(9,7),V(-9,7),V(-13,-7)],metal,1.9f,true);
           n.DrawLine(V(-8,11),V(8,11),metal,1.9f,true);
        }else if(row==1){
           n.DrawPolyline([V(-10,-10),V(10,-10),V(10,10),V(-10,10),V(-10,-10)],metal,1.9f,true);
           n.DrawPolyline([V(-9,5),V(-2,-2),V(6,7)],metal,1.9f,true);
           n.DrawPolyline([V(2,3),V(6,0),V(10,4)],metal,1.9f,true);
           n.DrawCircle(V(4,-4),2.2f,metal);
        }else{
           n.DrawPolyline([V(-9,-7),V(-5,-11),V(5,-11),V(9,-7),V(9,8),V(6,11),V(-6,11),V(-9,8),V(-9,-7)],metal,1.8f,true);
           Star(n,center.X,center.Y,7,metal);
        }
    }
    void DrawPanel(Control n)
    {
        Outline(n,0,0,700,246,18,Col("0c1128f0"),Col("c5a66f"));
        Outline(n,5,5,690,236,16,Colors.Transparent,Col("635580aa"));
        var g=Col("ddbd82");
        for(int i=0;i<44;i++){
            float x=430+(i*79%242),y=17+(i*27%211);
            n.DrawCircle(new Vector2(x,y),.6f+i%3*.37f,Col("b6c9ea5a"));
        }
        Line(n,415,22,415,224,Col("88749a8a"));
        Star(n,415,123,6.4f,g);
        Star(n,37,31,13,g);
        n.DrawCircle(new Vector2(37,31),8.9f,g,false,1.1f,true);
        float end=compact?386:276;
        Line(n,Zh?198:243,32,end,32,Col("a892717b"));
        Star(n,end,32,4,g);
        for(int i=0;i<3;i++){
           float y=54+58*i;
           Symbol(n,i,new Vector2(36,y+28));
           Outline(n,141,y+4,273,46,9,Col("24305964"),Col("7d84b637"));
        }
        if(zoomed){
            var cn=Col("ecd597");
            Line(n,481,73,527,73,Col("b89e705c"));
            Line(n,582,73,628,73,Col("b89e705c"));
            n.DrawCircle(new Vector2(554,73),13,cn,false,1.5f,true);
            Star(n,554,73,12,cn);
            Line(n,482,173,625,173,Col("9984c066"));
            Star(n,554,173,4,cn);
        }else{
           // A brass and starlight cradle for the model preview.
           var dock=new Vector2(491,198);
           for(int i=0;i<2;i++){
             var arc=new Vector2[81];
             for(int k=0;k<=80;k++){
               float a=Mathf.Tau*k/80f;
               arc[k]=dock+new Vector2((51-9*i)*Mathf.Cos(a),(7.9f-2*i)*Mathf.Sin(a));
             }
             n.DrawPolyline(arc,Col(i==0?"c497638a":"818ddf87"),1.37f,true);
           }
           Star(n,440,198,3.8f,g);
           var accent=hoverPreview?Col("fff0b5"):Col("c7cae7b7");
           n.DrawCircle(new Vector2(664,220),7.8f,accent,false,2.3f,true);
           Line(n,670,226,677,233,accent,2.35f);
           Line(n,660,220,668,220,accent,1.55f);
           Line(n,664,216,664,224,accent,1.55f);
        }
    }
    void DrawDetails(Control n)
    {
        n.DrawRect(new Rect2(-1,-1,702,404),Col("090e23"));
        Outline(n,0,0,700,402,20,Col("10172d"),Col("dcbe82"));
        Outline(n,5,5,690,392,17,Colors.Transparent,Col("716b996e"));
        Line(n,25,63,675,63,Col("997545"));
        Line(n,351,83,351,379,Col("8672a467"));
        Star(n,351,63,7,Col("fae6b1"));
        for(int i=0;i<82;i++){
           var pos=new Vector2(26+(i*79%621),88+(i*43%285));
           n.DrawCircle(pos,.69f+(i%3)*.33f,Col("d2d5fd4c"));
        }
    }
    void DrawTrim(Control n)
    {
        float w=n.Size.X,h=n.Size.Y;
        if(h<=80)return;
        Outline(n,0,0,w,h,20,Colors.Transparent,Col("a8916c9c"));
        Line(n,23,0,121,0,Col("eadcb6ca"),2);
        Line(n,w-121,0,w-23,0,Col("eadcb6ca"),2);
        Star(n,w*.5f,0,8,Col("fce0a6"));
        Star(n,w*.5f,h,6,Col("fce0a6"));
    }
}

using Godot;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Screens.MainMenu;
namespace AstraRegent;

internal static partial class MoonInterface
{
    const string EntryPath="res://astra_regent/starway/";
    static ImageTexture? vistaFirst,vistaLast;
    static ImageTexture VistaFrame(bool end){
        var cached=end?vistaLast:vistaFirst;
        if(cached!=null&&GodotObject.IsInstanceValid(cached))return cached;
        using var pixels=FrontStills.TakeFrame(end?"last":"first");
        var tex=ImageTexture.CreateFromImage(pixels);
        return end?vistaLast=tex:vistaFirst=tex;
    }
    sealed partial class Arrival
    {
        readonly Lease lease;
        readonly NMainMenu main;
        readonly Control bg;
        readonly VBoxContainer list;
        readonly SceneTree source;
        Control stage=null!,line=null!,mast=null!;
        TextureRect still=null!;
        VideoStreamPlayer? film,drift;
        bool driftFailed;
        ulong readySince;
        CanvasItem? logo;
        bool detached,oldLogo,begun,landed,submerged,wasDown;
        ulong began,prev,redrawn,heldAt;
        float opening;
        string language="";
        ImageTexture? mark;
        float t,progress;
        const float seconds=3;
        public Arrival(Lease skin,NMainMenu menu,Control background,VBoxContainer holder){
            lease=skin;main=menu;bg=background;list=holder;source=tree!;
        }
        public void Mount(){
            // Decode the idle and opening stills before suppressing the native
            // mark. The fallback frame remains valid during the first upload.
            FrontStills.Warm();
            var first=VistaFrame(false);
            _=VistaFrame(true);
            stage=lease.Layer(bg,(_,_)=>{},false,false)!;
            stage.Name="AstraEntry";
            stage.SetMeta("ui19_progress",0f);
            stage.SetMeta("ui19_state","ready");
            still=new TextureRect{Name="AstraEntryStill",Texture=first,MouseFilter=Control.MouseFilterEnum.Ignore,
                ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,StretchMode=TextureRect.StretchModeEnum.KeepAspectCovered,
                FocusMode=Control.FocusModeEnum.None,TextureFilter=CanvasItem.TextureFilterEnum.Linear};
            stage.AddChild(still);still.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
            logo=bg.GetNodeOrNull<CanvasItem>("BgContainer/Control/Logo");
            if(logo!=null){oldLogo=logo.Visible;logo.Hide();}
            // The original reticles track the old label offset. The moving
            // horizon star now communicates the same focus, including on pad.
            foreach(var side in new[]{"ButtonReticleLeft","ButtonReticleRight"})
                lease.Tint(main.GetNodeOrNull<CanvasItem>(side),Colors.Transparent);
            line=lease.Layer(stage,DrawBase,false,false)!;
            mast=lease.Layer(stage,DrawTitle,false,false)!;
            mast.Name="AstraMasthead";
            mast.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.TopLeft);
            mast.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
            ConfigureTitle();
            BuildPath();
            PrimeCameras();
            BindRows();
            DealFromMenu(lease,stage,list);
            wasDown=Pressed();
            source.ProcessFrame+=Frame;
            stage.TreeExiting+=Detach;
            Frame();
        }
        void ConfigureTitle(){
            language=LocManager.Instance.Language;
            string words=language switch{"zhs"=>"杀戮尖塔 2","zht"=>"殺戮尖塔 2",_=>"Slay the Spire 2"};
            mark=(ImageTexture)Texture(language switch{"zhs"=>"spire-zh","zht"=>"spire-zt",_=>"spire-en"});
            mast.SetMeta("ui19_title",words);
            mast.QueueRedraw();
        }
        void PlaceTitle(){
            var s=stage.Size;
            var k=Math.Min(s.X/1920f,s.Y/1080f);
            if(k<=.01f)return;
            var dims=(new Vector2(678,181)*k).Round();
            var pos=(s*.5f+new Vector2(-762,-416)*k).Round();
            if(mast.Size!=dims) mast.Size=dims;
            if(mast.Position!=pos)mast.Position=pos;
        }
        void DrawTitle(Control c,Vector2 size){
            if(mark==null||submerged)return;
            c.DrawTextureRect(mark,new Rect2(Vector2.Zero,size),false);
        }
        void Start(){
            if(begun||detached)return;
            begun=true;began=Time.GetTicksMsec();
            try{
                if(!Godot.FileAccess.FileExists(EntryPath+"flight.ogv")||!ClassDB.ClassExists("VideoStreamTheora")){
                    Land("no-codec");return;
                }
                film=TakeCamera(ref openingDeck,"flight.ogv","AstraEntryFlight",stage);
                film.Finished+=Finished;
                film.Play();
                stage.SetMeta("ui19_state","flight");
                stage.SetMeta("ui19_started",(long)began);
            }catch(Exception e){
                GD.Print("UI56 video fallback "+e.Message);Land("unavailable");
            }
        }
        void Finished()=>Land("complete");
        void StopFilm(){
            if(!GodotObject.IsInstanceValid(film))return;
            var old=film!;film=null;
            old.Finished-=Finished;
            old.Hide();old.Paused=true;old.QueueFree();
        }
        void Land(string reason){
            if(landed||detached)return;
            landed=begun=true;progress=1;
            readySince=Time.GetTicksMsec();
            if(began==0)began=readySince;
            if(Live(still))still.Texture=VistaFrame(true);
            if(Live(stage)){
                stage.SetMeta("ui19_progress",1f);
                stage.SetMeta("ui19_state","idle");
                stage.SetMeta("ui19_end",reason);
                stage.SetMeta("ui19_elapsed",(long)(Time.GetTicksMsec()-began));
            }
            StopFilm();Drop(ref openingDeck);
            if(Live(line))line.QueueRedraw();
        }
        static bool Pressed()=>Input.IsMouseButtonPressed(MouseButton.Left)||Input.IsKeyPressed(Key.Space);
        static bool Covered(){
            // On first boot the menu is in the tree behind a loading fade or
            // a native disclaimer. Do not consume the shot, suppress a dialog
            // or grab keys intended for the dialog.
            if(NGame.Instance?.Transition is {} transition&&Live(transition)){
                if(transition.InTransition)return true;
                // On the first boot InTransition clears before the native
                // gradient opens. Observe its own fade without touching it.
                if(transition.IsVisibleInTree()&&transition.Material is ShaderMaterial blend){
                    var value=blend.GetShaderParameter("threshold");
                    if(value.VariantType==Variant.Type.Float&&value.AsSingle()>.065f)return true;
                }
            }
            if(NModalContainer.Instance is not {} modal||!Live(modal)||!modal.IsVisibleInTree())return false;
            if(modal.OpenModal!=null)return true;
            var shade=modal.GetNodeOrNull<ColorRect>("Backstop");
            return shade!=null&&shade.IsVisibleInTree()&&shade.Color.A*shade.Modulate.A>.08f;
        }
        void PauseDrift(){
            // Keep one paused valley frame during the round trip. Destroying
            // and re-creating its decoder was blocking the first camera tick.
            if(!Live(drift)||!drift!.Visible)return;
            drift.Paused=true;
            drift.Hide();
        }
        void StopDrift(){
            if(!GodotObject.IsInstanceValid(drift))return;
            var last=drift!;drift=null;
            last.Hide();last.Paused=true;last.QueueFree();
        }
        void Ambient(ulong now){
            if(Soft||driftFailed||main.GetWindow().Mode==Window.ModeEnum.Minimized){
                StopDrift();return;
            }
            if(now<readySince+165)return;
            try{
                if(!Live(drift)){
                    if(!ClassDB.ClassExists("VideoStreamTheora")||!Godot.FileAccess.FileExists(EntryPath+"night.ogv")){
                        driftFailed=true;return;
                    }
                    drift=new VideoStreamPlayer{
                        Name="AstraNightDrift",Autoplay=false,Expand=true,Loop=true,VolumeDb=-80,
                        MouseFilter=Control.MouseFilterEnum.Ignore,FocusMode=Control.FocusModeEnum.None,
                        TextureFilter=CanvasItem.TextureFilterEnum.Linear,SelfModulate=Colors.Transparent,
                        Stream=new VideoStreamTheora{File=EntryPath+"night.ogv"}};
                    stage.AddChild(drift);stage.MoveChild(drift,1);
                    drift.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
                    drift.Play();
                }else{
                    if(!drift!.Visible)drift.Show();
                    if(drift.Paused)drift.Paused=false;
                    if(drift.SelfModulate.A<1&&drift.StreamPosition>.017&&drift.GetVideoTexture()?.GetWidth()>1)
                        drift.SelfModulate=Colors.White;
                }
            }catch(Exception exc){
                driftFailed=true;StopDrift();GD.Print("UI56 sky fallback: "+exc.Message);
            }
        }
        void Frame(){
            if(detached||!lease.Active)return;
            try{
                if(!Live(stage)||!Live(main)||!Live(bg)||!Live(list)){Detach();return;}
                PrepareGlass();
                FrontStills.Pump();
                var now=Time.GetTicksMsec();
                float dt=prev==0?.016667f:Math.Clamp((now-prev)*.001f,0,.09f);
                prev=now;t+=dt;
                bool hidden=!list.IsVisibleInTree()||main.SubmenuStack?.SubmenusOpen==true||!main.IsVisibleInTree();
                bool changed=submerged!=hidden;
                if(hidden!=submerged){
                    submerged=hidden;
                    mast.Visible=!hidden;line.Visible=!hidden;
                    if(!hidden)mast.QueueRedraw();
                }
                bool down=Pressed();
                ChangeView(now);
                if(hidden){
                    if(!landed&&main.SubmenuStack?.SubmenusOpen==true)Land("action");
                    if(inside&&!Soft&&main.IsVisibleInTree()&&landing.Visible)PauseDrift();
                    else StopDrift();
                    wasDown=down;return;
                }
                if(Live(logo)&&logo!.Visible)logo.Hide();
                if(language!=LocManager.Instance.Language)ConfigureTitle();
                PlaceTitle();
                UpdateRail(dt,changed);
                if(Covered()){
                    opening=0;wasDown=down;
                    if(Live(drift)&&!drift!.Paused)drift.Paused=true;
                    if(Live(film)&&heldAt==0){heldAt=now;film!.Paused=true;}
                    return;
                }
                if(landed&&walkState=="far")Ambient(now);
                if(Live(film)&&heldAt!=0){
                    film!.Paused=false;began+=now-heldAt;heldAt=0;wasDown=down;
                }
                if(!begun&&ready&&main.IsVisibleInTree()&&bg.IsVisibleInTree()&&
                    main.Modulate.A>.80f&&list.Modulate.A>.80f){
                    opening+=dt;
                    if(opening>=.10f)Start();
                }
                if(begun&&!landed&&Live(film)){
                    if(down&&!wasDown&&!RowPressed()&&main.GetViewport().GuiGetFocusOwner() is not (LineEdit or TextEdit))Land("skip");
                    else{
                        var elapsed=(now>=began?now-began:0)*.001f;
                        float clock=(float)film!.StreamPosition;
                        if(clock>.0005f&&film.GetVideoTexture()?.GetWidth()>1)film.SelfModulate=Colors.White;
                        if(!float.IsFinite(clock)||elapsed>4.5f||(!film.IsPlaying()&&elapsed>.25f)){
                            Land("timeout");
                        }else{
                            progress=Math.Clamp(clock/seconds,0f,1f);
                            stage.SetMeta("ui19_progress",progress);
                        }
                    }
                }
                wasDown=down;
                if(changed||now-redrawn>(Soft?78UL:25UL)){redrawn=now;line.QueueRedraw();}
            }catch(Exception ex){
                GD.Print("UI56 ERROR main menu "+ex);
                Detach();
            }
        }
        public void Detach(){
            if(detached)return;
            detached=true;
            source.ProcessFrame-=Frame;
            if(GodotObject.IsInstanceValid(stage)){
                stage.TreeExiting-=Detach;
                stage.Hide();
            }
            StopFilm();StopDrift();ReleasePath();
            ClearRows();
            if(GodotObject.IsInstanceValid(logo))logo!.Visible=oldLogo;
        }
    }
}

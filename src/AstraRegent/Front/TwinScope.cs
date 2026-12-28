using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.Blitz;
using MegaCrit.Sts2.Core.Nodes.Screens.DailyRun;
using MegaCrit.Sts2.Core.Nodes.Screens.CustomRun;
using MegaCrit.Sts2.Core.Multiplayer.Game.Lobby;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Screens.Dread;
using MegaCrit.Sts2.Core.Models.Characters;

namespace AstraRegent;
internal static partial class MoonInterface
{
    static Control? lensPage;
    static bool LensParent(Control n){
        for(Node? p=n.GetParent();p!=null;p=p.GetParent())
            if(p is NCharacterSelectScreen or NDreadScreen or NBlitzScreen or NDailyRunScreen or NCustomRunScreen)return true;
        return false;
    }
    static bool OtherLensVisible(){
        foreach(var host in hosts.Keys)if(host is NBlitzScreen or NCustomRunScreen or NDailyRunScreen&&Live(host)&&host.IsVisibleInTree())return true;
        return false;
    }
    static StartRunLobby? LensLobby(Control screen)=>screen switch{
        NCharacterSelectScreen a=>a.Lobby, NDreadScreen b=>b.Lobby,
        NBlitzScreen c=>c.Lobby, NCustomRunScreen d=>d.Lobby, _=>null
    };
    static Control? LensRegentPage(){
        lensPage=null;
        foreach(var host in hosts.Keys){
            if(host is not NBlitzScreen and not NCustomRunScreen||!Live(host)||!host.IsVisibleInTree())continue;
            if(LensLobby(host)?.LocalPlayer.character is not Regent)continue;
            foreach(var n in hosts.Keys)
                if(n is NCharacterSelectButton b&&Live(b)&&host.IsAncestorOf(b)&&b.IsVisibleInTree()&&b.IsSelected&&
                   !b.IsRandom&&!b.IsLocked&&b.Character is Regent)return lensPage=host;
        }
        return null;
    }
    static void InstallLens(Lease skin,bool abyss){
        if(tree==null)return;
        // Dread composites every portrait and its live background under one
        // grayscale pass. Leave the viewport, character art and rotation alone.
        if(abyss && skin.Host is NDreadScreen dread &&
           dread.GetNodeOrNull<ColorRect>("SubViewportContainer/SubViewport/GrayScaler") is { Visible:true } gray){
            gray.Hide();
            skin.Retain(()=>{
                if(GodotObject.IsInstanceValid(gray)&&!gray.Visible)gray.Show();
            });
        }
        var scope=new ScopeSession(skin,tree,abyss);
        skin.Retain(scope.Stop);
        scope.Start();
    }
    static readonly string[] Starsigns={"IRONCLAD","SILENT","REGENT","NECROBINDER","DEFECT","FOOL","RANDOM_CHARACTER"};
    static readonly string[] WorldTitles={"","标准模式","每日挑战","极速模式","恐惧模式","自订模式"};
    static readonly string[] WorldEn={"","Standard","Daily","Blitz","Dread","Custom"};
    static readonly Color[] Beacons={Col("ff9a57"),Col("60efb5"),Col("d296ff"),Col("cf9eff"),Col("62daff"),Col("ffb775"),Col("9ac2ff")};
    static readonly float[] Declination={.19f,-.16f,.10f,-.27f,.29f,-.065f,.08f};
    // Record before the first layout pass. Native hover tweens run on top of our scale,
    // so sampling the animated transform again would keep a partial press on teardown.
    sealed class LensPlace(Control target){
        readonly Vector2 native=target.Position,scale=target is NCharacterSelectButton?Vector2.One:target.Scale;
        bool placed;
        public void Put(Control parent,Vector2 dst,Vector2 factors,Vector2 pivot){
            if(!Live(target)||!Live(parent)||target.GetParent() is not CanvasItem holder)return;
            var tr=holder.GetGlobalTransform().AffineInverse()*parent.GetGlobalTransform();
            var aim=tr*dst;
            var current=target.GetTransform()*pivot;
            if(!target.Scale.IsEqualApprox(factors)){
                target.Scale=factors;
                current=target.GetTransform()*pivot;
            }
            if(current.DistanceSquaredTo(aim)>.0001f)target.Position+=aim-current;
            placed=true;
        }
        public void Clear(){
            if(!placed||!GodotObject.IsInstanceValid(target))return;
            if(!target.Scale.IsEqualApprox(scale))target.Scale=scale;
            // The edge buttons slide horizontally during page transitions.
            var p=target.Name.ToString() is "BackButton" or "ConfirmButton" or "UnreadyButton"?new Vector2(target.Position.X,native.Y):native;
            if(!target.Position.IsEqualApprox(p))target.Position=p;
            if(target.GetParent() is Container layout)layout.QueueSort();
            placed=false;
        }
    }
    sealed partial class ScopeSession{
        readonly Control page;
        readonly Lease owner;
        readonly SceneTree clock;
        readonly bool abyss,custom,daily,blitz;
        readonly Dictionary<Control,Control.MouseFilterEnum> filters=new();
        void LetPass(Control? n){
            if(n==null||!Live(n)||n.MouseFilter==Control.MouseFilterEnum.Ignore)return;
            filters.TryAdd(n,n.MouseFilter);n.MouseFilter=Control.MouseFilterEnum.Ignore;
        }
        readonly Dictionary<Control,LensPlace> moved=new();
        readonly Dictionary<CanvasItem,Color> muted=new();
        readonly List<NCharacterSelectButton> seats=new();
        readonly List<Control> ports=new();
        readonly List<ShaderMaterial> masks=new();
        Control? row,scene,world,ink,motes,info,hand;
        TextureRect? cover;
        ColorRect? brass;
        VideoStreamPlayer? player;
        ImageTexture? still,prior;
        ShaderMaterial? interior,veil,dimmer;
        bool stopped,ready,inPanel;
        int mode,target=6,jumps,visit;
        ulong written,epoch;
        float time=3;
        Vector2 extent,origin;
        string choice="";
        readonly Vector2 design=new(1920,1080);
        internal ScopeSession(Lease scope,SceneTree frame,bool dreadMode){
            owner=scope;clock=frame;abyss=dreadMode;page=scope.Host;custom=page is NCustomRunScreen;daily=page is NDailyRunScreen;blitz=page is NBlitzScreen;
        }
        T? Find<T>(string path)where T:Node=>page.GetNodeOrNull<T>(path);
        Control? Ctrl(string path)=>Find<Control>(path);
        static T Layer<T>(Control parent,string name,T layer,bool fill=true)where T:Control{
            layer.Name=name;layer.MouseFilter=Control.MouseFilterEnum.Ignore;
            layer.FocusMode=Control.FocusModeEnum.None;
            layer.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
            parent.AddChild(layer);
            if(fill)layer.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
            return layer;
        }
        void Place(Control? n,Vector2 p,Vector2 scale,bool center=false){
            if(n==null||!Live(n))return;
            if(!moved.TryGetValue(n,out var hold))moved[n]=hold=new LensPlace(n);
            hold.Put(page,origin+p,scale,center?n.Size*.5f:Vector2.Zero);
        }
        void Release(Control? n){
            if(n!=null&&moved.Remove(n,out var hold))hold.Clear();
        }
        void Mute(CanvasItem? n){
            if(n==null||!Live(n))return;
            if(!muted.ContainsKey(n)||n.Modulate!=Colors.Transparent)muted[n]=n.Modulate;
            n.Modulate=Colors.Transparent;
        }
        void Unmute(CanvasItem? n){
            if(n!=null&&muted.Remove(n,out var tone)&&GodotObject.IsInstanceValid(n)&&n.Modulate==Colors.Transparent)n.Modulate=tone;
        }
        void Restore(){
            foreach(var p in moved.Values)p.Clear();
            moved.Clear();
            foreach(var (n,f) in filters)if(GodotObject.IsInstanceValid(n)&&n.MouseFilter==Control.MouseFilterEnum.Ignore)n.MouseFilter=f;
            filters.Clear();
            foreach(var (n,c) in muted)if(GodotObject.IsInstanceValid(n)&&n.Modulate==Colors.Transparent)n.Modulate=c;
            muted.Clear();
            if(row is Container shelf&&Live(shelf))shelf.QueueSort();
        }
        public void Start(){if(!daily&&!custom)MeridianLoad.Prepare(page);clock.ProcessFrame+=Tick;Tick();}
        public void Stop(){
            if(stopped)return;
            stopped=true;
            if(GodotObject.IsInstanceValid(clock))clock.ProcessFrame-=Tick;
            Leave();
        }
        // Standard already has a selection signal from the original wardrobe.
        // For the two other portrait pages only, pass the matching native selection
        // to our original scene script. It owns the one player and its fallback.
        readonly MeridianSlot meridian=new();
        Control? activeFilmHost;
        void SyncLiveScene(bool selected){
            if(!blitz&&!abyss)return;
            // Dread uses RegentBg in a SubViewport. Blitz uses the standard REGENT_bg name.
            Control? host=null;
            if(selected){
                if(Live(activeFilmHost)&&activeFilmHost!.IsVisibleInTree()){meridian.Sync(page,activeFilmHost);return;}
                var field=Ctrl(abyss?"SubViewportContainer/SubViewport/AnimatedBg":"AnimatedBg");
                if(field!=null)foreach(var child in field.GetChildren())
                    if(child is Control layer&&layer.GetType().Name=="NRegentCharacterSelectBg"&&layer.IsVisibleInTree()){
                        host=layer;break;
                    }
            }
            if(host==activeFilmHost)return;
            if(GodotObject.IsInstanceValid(activeFilmHost))activeFilmHost!.RemoveMeta("astra_lens_selected");
            activeFilmHost=host;
            meridian.Sync(page,host);
        }
        void Leave(){
            SyncLiveScene(false);
            DisconnectCrew();
            Restore();
            if(GodotObject.IsInstanceValid(player)){player!.Hide();player.Stop();}
            if(GodotObject.IsInstanceValid(world)){world!.Hide();world.QueueFree();}
            world=ink=hand=motes=info=row=scene=null;
            brass=null;cover=null;player=null;still=null;prior=null;
            interior=veil=dimmer=null;mode=0;written=0;epoch=0;
            ready=inPanel=covered=false;latest=overIndex=-1;jumps=0;time=3;chartAge=4;initialImage=1;
            seats.Clear();ports.Clear();masks.Clear();
        }
        void Tick(){
            if(stopped||!owner.Active)return;
            try{Step();}catch(Exception ex){
                GD.Print("UI56 ERROR lens "+ex.GetType().Name+" "+ex.Message+" "+ex.StackTrace);
                Stop();
            }
        }
        int WorldMode(){
            return abyss?4:custom?5:daily?2:blitz?3:1;
        }
        bool ReadRoster(){
            if(daily){scene=Ctrl("ChallengeContainer");return scene!=null&&Ctrl("Leaderboards")!=null;}
            row=Ctrl(custom?"LeftContainer/CharSelectButtons/ButtonContainer":"CharSelectButtons/ButtonContainer");
            scene=Ctrl(abyss?"SubViewportContainer":custom?"LeftContainer":"AnimatedBg");
            info=Ctrl("InfoPanel");
            if(row is not HBoxContainer||scene==null||!row.IsVisibleInTree()||(!abyss&&!custom&&info==null))return false;
            seats.Clear();
            foreach(var n in row.GetChildren())if(n is NCharacterSelectButton b&&b.IsVisibleInTree())seats.Add(b);
            return seats.Count>=2&&seats.Count<=8;
        }
        bool ActivePage(){
            if(!Live(page)||!page.IsVisibleInTree()||page.Size.X<1300||page.Size.Y<920)return false;
            if(!daily&&!CrewCompatible())return false;
            return daily||LensLobby(page)!=null;
        }
        void Setup(){
            if(!ReadRoster())return;
            mode=WorldMode();visit++;
            extent=page.Size;origin=PickerOrigin();
            world=Layer(page,"AstraTwinScope",new Control());
            page.MoveChild(world,daily||custom?0:Math.Min(page.GetChildCount()-1,scene!.GetIndex()+1));
            world.SetMeta("lens_mode",mode);
            world.SetMeta("lens_count",seats.Count);
            world.SetMeta("lens_visit",visit);
            var path=EntryPath+"orbit"+mode.ToString("D2");
            still=FrontStills.Scene(mode);
            if(!Soft&&ClassDB.ClassExists("VideoStreamTheora")&&Godot.FileAccess.FileExists(path+".ogv")){
                player=Layer(world,"AstraOrbitLoop",new VideoStreamPlayer{Expand=true,Loop=true,Autoplay=false,VolumeDb=-80,
                    SelfModulate=Colors.Transparent,Stream=new VideoStreamTheora{File=path+".ogv"}});
                player.Play();
            }
            veil=LensMaterial(ref phaseGlass,CoverShader);
            cover=Layer(world,"AstraMaterialize",new TextureRect{Texture=still,Material=veil,
                ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,StretchMode=TextureRect.StretchModeEnum.Scale});
            dimmer=LensMaterial(ref shadeGlass,DeskShader);
            Layer(world,"AstraShade",new ColorRect{Material=dimmer});
            interior=LensMaterial(ref skyGlass,SkyShader);
            interior.SetShaderParameter("catalog",Texture("lens-sphere"));
            // Read the original engraved glass directly. The chart atlas also contains
            // a second set of static star flares which would stack with the live pins.
            var refAngle=Aim(2);
            interior.SetShaderParameter("original_glass",Texture("lens-etch"));
            interior.SetShaderParameter("regent_axis",new Vector4(Mathf.Sin(refAngle.X),Mathf.Cos(refAngle.X),Mathf.Sin(refAngle.Y),Mathf.Cos(refAngle.Y)));
            interior.SetShaderParameter("empty_sky",Texture("lens-night"));
            interior.SetShaderParameter("engraving_time",Texture("lens-formation"));
            foreach(var key in new[]{"bezel","dial","yoke"})interior.SetShaderParameter(key,Texture("lens-"+(key=="yoke"?"back":key)));
            brass=Layer(world,"AstraOptics",new ColorRect{Size=new(800,800),PivotOffset=new(400,400),Material=interior},false);
            motes=Layer(world,"AstraStardust",new Control{Material=new CanvasItemMaterial{BlendMode=CanvasItemMaterial.BlendModeEnum.Add}});
            motes.Draw+=()=>{if(ready&&Live(motes))PaintMotes(motes!);};
            if(!daily&&!custom&&!abyss){
                var heading=Layer(world,"AstraHeading",new Control());
                heading.Draw+=()=>{if(ready&&Live(heading))PaintHeading(heading);};
            }
            ink=Layer(world,"AstraSelectorInk",new Control());
            ink.Draw+=()=>{if(ready&&Live(ink))PaintInfo(ink!);};
            for(int j=0;j<seats.Count;j++)AddPort(j);
            hand=Layer(world,"AstraArc",new Control());
            hand.Draw+=()=>{if(ready&&Live(hand))PaintArc(hand!);};
            ready=true;
            if(!daily)ConnectCrew();
            pose=Pose.Rest(6,abyss);
            if(multiplayer)pose=pose with {Center=RoomHome,K=RoomScale};
            epoch=Time.GetTicksUsec();
            if(!daily){
                LetPass(row);
                LetPass(row!.GetParent() as Control);
            }
            if(blitz){var blank=Ctrl("BlitzPlaceholder");Mute(blank);LetPass(blank);}
            Mute(Ctrl("InfoPanel/NinePatchRect"));
            Mute(Ctrl("InfoPanel/VBoxContainer/Name"));
            LetPass(Ctrl("InfoPanel/VBoxContainer/DescriptionLabel"));
            Mute(Ctrl("AscensionPanel/Background"));
            if(info!=null)Mute(Ctrl("InfoPanel/VBoxContainer/DescriptionLabel"));
            world.SetMeta("lens_ready",true);
        }
        void Step(){
            if(!ActivePage()){
                if(world!=null)Leave();
                return;
            }
            if(!ready){
                Setup();if(!ready)return;
            }
            if(daily){AdvanceBoard();return;}
            if(multiplayer!=HasParty()||!Live(row)||!Live(scene)||!Live(world)||!row!.IsVisibleInTree()||mode!=WorldMode()
                ||seats.Any(b=>!Live(b)||!b.IsVisibleInTree()||b.GetParent()!=row)){
                Leave();return;
            }
            if(extent!=page.Size){extent=page.Size;origin=PickerOrigin();}
            NCharacterSelectButton? selected=null;
            foreach(var b in seats){
                if(!b.IsSelected)continue;
                if(selected!=null){Leave();return;}
                selected=b;
            }
            int idx=seats.IndexOf(selected!);
            if(selected!=null){
                var here=LensLobby(page)!.LocalPlayer.character;
                var rotation=abyss&&selected.IsRandom&&selected.Character is RotatingCharacter;
                var id=rotation?here?.Id.Entry??"RANDOM_CHARACTER":selected.IsRandom?"RANDOM_CHARACTER":selected.Character?.Id.Entry??"";
                bool locked=selected.IsLocked;
                if(!locked&&!selected.IsRandom&&id!=here?.Id.Entry){Leave();return;}
                choice=locked?"LOCKED":id;
                var who=selected.GetInstanceId();
                if(written!=who){
                    int sign=Array.IndexOf(Starsigns,choice);
                    if(sign<0)sign=6;
                    Begin(who,sign);
                }
            }else if(written!=0){
                written=0;
            }
            SyncLiveScene(selected!=null&&choice=="REGENT");
            Advance(idx);
            Layout(idx);
            if(multiplayer)UpdateCrew();
        }
    }
}

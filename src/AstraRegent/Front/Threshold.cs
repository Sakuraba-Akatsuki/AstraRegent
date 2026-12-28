using Godot;
using System.IO;
using MegaCrit.Sts2.Core.Nodes.Screens.MainMenu;
namespace AstraRegent;

internal static partial class MoonInterface
{
    sealed partial class Arrival
    {
        // Intent comes exclusively from the game's committed page stack.
        // Highlighting or cancelling a button never changes the camera.
        string walkState="far";
        int walks;
        bool inside,failedIdle,shortReturn,mixSky;
        float depth,lastDepth=-1,shortDepth,shortAlpha;
        ulong travelStart,restTime;
        Control landing=null!;
        TextureRect landingStill=null!;
        ImageTexture closeFrame=null!;
        VideoStreamPlayer? track,lanterns,openingDeck,stairsDeck,frozen;
        bool cue;
        Control? fading;
        Color previousTone;
        float lastMenuAlpha=-1;
        const float Into=42f/48f,OutOf=42f/60f;
        bool RowPressed(){
            if(!Input.IsMouseButtonPressed(MouseButton.Left))return false;
            var over=main.GetViewport().GuiGetHoveredControl();
            return over!=null&&(over==list||list.IsAncestorOf(over));
        }
        void BuildPath(){
            using var img=FrontStills.TakeFrame("close");
            closeFrame=ImageTexture.CreateFromImage(img);
            // Sit above the built-in blur, below every real submenu. The
            // platform controls keep their original hierarchy and focus.
            landing=lease.Layer(main,(_,_)=>{},false,false)!;
            landing.Name="AstraLanding";landing.Hide();
            if(main.GetNodeOrNull<Control>("Submenus") is {} stack)main.MoveChild(landing,stack.GetIndex());
            landingStill=new TextureRect{Name="AstraBelfryStill",Texture=closeFrame,
                MouseFilter=Control.MouseFilterEnum.Ignore,FocusMode=Control.FocusModeEnum.None,
                StretchMode=TextureRect.StretchModeEnum.KeepAspectCovered,ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize};
            landing.AddChild(landingStill);landingStill.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
            WriteView("far",0);
        }
        void WriteView(string pose,float amount){
            if(!Live(stage))return;
            amount=Math.Clamp(amount,0,1);
            if(lastDepth<0||walkState!=pose){
                stage.SetMeta("ui20_view",pose);
                stage.SetMeta("ui20_trip",walks);
            }
            walkState=pose;
            if(lastDepth!=amount){
                depth=lastDepth=amount;stage.SetMeta("ui20_depth",amount);
            }
        }
        void PrimeCameras(){
            // Instantiate codecs behind the loading fade. Playback begins only
            // when the real menu opens, or the real submenu has been pushed.
            if(!ClassDB.ClassExists("VideoStreamTheora"))return;
            try{
                openingDeck=Project("flight.ogv","AstraFlightReady",stage,false,false);
                stairsDeck=Project("approach.ogv","AstraStairsReady",landing,false,false);
            }catch(Exception e){GD.Print("UI56 preload unavailable "+e.Message);}
        }
        VideoStreamPlayer TakeCamera(ref VideoStreamPlayer? deck,string file,string name,Control parent){
            var prepared=deck;deck=null;
            if(!Live(prepared))return Project(file,name,parent,false,false);
            prepared!.Name=name;
            return prepared;
        }
        VideoStreamPlayer Project(string filename,string name,Control parent,bool repeat,bool play=true){
            var file=EntryPath+filename;
            if(!Godot.FileAccess.FileExists(file)||!ClassDB.ClassExists("VideoStreamTheora"))throw new IOException(filename);
            var player=new VideoStreamPlayer{Name=name,Expand=true,Autoplay=false,Loop=repeat,VolumeDb=-80,
                MouseFilter=Control.MouseFilterEnum.Ignore,FocusMode=Control.FocusModeEnum.None,
                TextureFilter=CanvasItem.TextureFilterEnum.Linear,SelfModulate=Colors.Transparent,
                Stream=new VideoStreamTheora{File=file}};
            parent.AddChild(player);
            if(parent==stage)parent.MoveChild(player,1);
            player.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
            if(play)player.Play();
            return player;
        }
        static void Drop(ref VideoStreamPlayer? p){
            var v=p;p=null;
            if(!GodotObject.IsInstanceValid(v))return;
            // Stop() seeks a Theora stream back to zero. On disposal this
            // repeats decoder work just as the next scene starts drawing.
            v!.Hide();v.Paused=true;v.QueueFree();
        }
        void EndPath(bool near,ulong now){
            landingStill.Texture=closeFrame;
            landing.Modulate=Colors.White;
            landing.Visible=near;
            still.Texture=VistaFrame(true);
            mixSky=cue=false;Drop(ref frozen);
            WriteView(near?"near":"far",near?1:0);
            Drop(ref track);shortReturn=false;
            restTime=readySince=now;
        }
        Texture2D? FreezeSky(){
            // Preserve only the background when a mode opens mid-flight.
            // No title, native button, player data or overlay is captured.
            var src=Live(film)?film:Live(track)?track:null;
            if(src==null||src.SelfModulate.A<.15f||src.GetVideoTexture() is not {} tex||tex.GetWidth()<2)return null;
            // Hold the decoder's texture for the short blend instead of a
            // GPU readback and a second full-frame upload on the input frame.
            Drop(ref frozen);
            if(src==film){src.Finished-=Finished;film=null;}else track=null;
            src.Paused=true;src.SelfModulate=Colors.Transparent;
            src.Name="AstraPausedVista";frozen=src;
            return tex;
        }
        void StartPath(bool entering,ulong now,bool jump,Texture2D? sky=null){
            bool turningBack=!entering&&walkState=="approach"&&depth<.88f&&Live(track);
            PauseDrift();Drop(ref lanterns);cue=false;
            landing.Modulate=Colors.White;
            mixSky=entering&&sky!=null;
            if(entering){
                walks++;
                landingStill.Texture=sky??VistaFrame(true);
                landing.Show();
            }
            if(!entering){landing.Hide();landingStill.Texture=closeFrame;Drop(ref frozen);}
            travelStart=now;
            // On an immediate cancel the arch was never reached. Fade just
            // the current frame back to the open valley instead of showing it.
            if(turningBack&&!jump){
                shortReturn=true;shortDepth=depth;
                shortAlpha=track!.SelfModulate.A;
                still.Texture=VistaFrame(true);
                track!.Paused=true;
                track.Reparent(stage,false);stage.MoveChild(track,1);
                track.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
                WriteView("retreat",depth);return;
            }
            Drop(ref track);shortReturn=false;
            if(jump){EndPath(entering,now);return;}
            try{
                WriteView(entering?"approach":"retreat",entering?0:1);
                if(!entering){
                    // Keep the same projection over the tail of the built-in
                    // backdrop blur. It fades out above the returning menu.
                    still.Texture=landingStill.Texture=closeFrame;
                    landing.Show();
                }
                track=entering?TakeCamera(ref stairsDeck,"approach.ogv","AstraStairCamera",landing):
                    Project("retreat.ogv","AstraStairCamera",stage,false,false);
                cue=true;
            }catch(Exception e){
                GD.Print("UI56 camera fallback "+e.Message);
                still.Texture=VistaFrame(true);EndPath(entering,now);
            }
        }
        void Walk(ulong now){
            if(walkState is not ("approach" or "retreat"))return;
            bool forward=walkState=="approach";
            float time=(now-travelStart)*.001f;
            if(shortReturn){
                float f=Mathf.SmoothStep(0,.18f,time);
                if(Live(track))track!.SelfModulate=Alpha(Colors.White,shortAlpha*(1-f));
                WriteView("retreat",shortDepth*(1-f));
                if(f>=.999f)EndPath(false,now);
                return;
            }
            if(cue&&Live(track)){
                // The click frame can also instantiate the native page. Do not
                // spend any of the 42 source frames on that layout work.
                if(now==travelStart)return;
                cue=false;travelStart=now;time=0;
                track!.Play();
            }
            float duration=forward?Into:OutOf;
            bool valid=Live(track);
            float position=valid?(float)track!.StreamPosition:0;
            if(!valid||!float.IsFinite(position)||time>duration+.55f||(!track!.IsPlaying()&&time>.08f)){
                if(!forward)still.Texture=VistaFrame(true);
                EndPath(forward,now);return;
            }
            if(position>.001f&&track.GetVideoTexture()?.GetWidth()>1){
                track.SelfModulate=Alpha(Colors.White,mixSky?Mathf.SmoothStep(0,.164f,position):1);
                // Leave the destination under the running film. No black
                // frames even when the decoder tears down at the seam.
                if(forward){
                    if(track.SelfModulate.A>=.999f&&landingStill.Texture!=closeFrame){landingStill.Texture=closeFrame;mixSky=false;Drop(ref frozen);}
                }else{
                    still.Texture=VistaFrame(true);
                    if(landing.Visible){
                        landingStill.Texture=track.GetVideoTexture();
                        float opacity=1-Mathf.SmoothStep(.085f,.193f,position);
                        landing.Modulate=Alpha(Colors.White,opacity);
                        if(opacity<=.001f){landing.Hide();landingStill.Texture=closeFrame;}
                    }
                }
                float frac=Mathf.Clamp(position/duration,0,1);
                WriteView(walkState,forward?frac:1-frac);
                if(position>=duration-.0025f)EndPath(forward,now);
            }
        }
        void BellLights(bool visible,ulong now){
            if(!visible||walkState!="near"||Soft||failedIdle||now<restTime+108||
                main.GetWindow().Mode==Window.ModeEnum.Minimized){
                Drop(ref lanterns);return;
            }
            try{
                if(!Live(lanterns))lanterns=Project("belfry.ogv","AstraBelfryLight",landing,true);
                else if(lanterns!.SelfModulate.A<1&&lanterns.StreamPosition>.02&&lanterns.GetVideoTexture()?.GetWidth()>1)
                    lanterns.SelfModulate=Colors.White;
            }catch(Exception e){
                Drop(ref lanterns);failedIdle=true;GD.Print("UI56 near fallback "+e.Message);
            }
        }
        void ReturnTint(){
            if(Live(fading))fading!.Modulate=previousTone;
            fading=null;
        }
        void Reveal(Control? page){
            if(!Live(page)||walkState!="approach"||Soft){ReturnTint();return;}
            var items=page!.GetNodeOrNull<Control>("ButtonContainer");
            if(!Live(items)){ReturnTint();return;}
            if(items!=fading){
                ReturnTint();fading=items;previousTone=items!.Modulate;
            }
            // Tinting this page directly would compete with the native fade.
            // Only the contents are eased, keeping the real back button live.
            float opacity=Mathf.SmoothStep(.55f,.985f,depth);
            fading!.Modulate=Alpha(previousTone,previousTone.A*opacity);
        }
        void ChangeView(ulong now){
            var stack=main.SubmenuStack;
            bool sub=stack!=null&&stack.SubmenusOpen;
            Control? top=sub?stack!.Peek() as Control:null;
            bool modes=top is NSingleplayerSubmenu or NMultiplayerSubmenu or NMultiplayerHostSubmenu;
            if(modes&&!inside){
                inside=true;
                bool arrivedFromTitle=begun;
                var previous=FreezeSky();
                if(!landed)Land("action");
                StartPath(true,now,!arrivedFromTitle,previous);
            }else if(!sub&&inside){
                inside=false;
                StartPath(false,now,false);
            }
            if(inside&&sub&&!modes&&top!=null){
                if(walkState=="approach")EndPath(true,now);
                landing.Hide();
            }else if(inside&&!landing.Visible)landing.Show();
            Walk(now);
            BellLights(modes&&landing.Visible,now);
            Reveal(modes?top:null);
            float alpha=walkState=="retreat"&&!Soft?Mathf.SmoothStep(.04f,.71f,1-depth):1;
            if(lastMenuAlpha!=alpha){
                mast.Modulate=Alpha(Colors.White,alpha);
                line.Modulate=Alpha(Colors.White,.23f+.77f*alpha);
                lastMenuAlpha=alpha;
            }
        }
        void ReleasePath(){
            ReturnTint();Drop(ref track);Drop(ref lanterns);Drop(ref openingDeck);Drop(ref stairsDeck);Drop(ref frozen);
            if(GodotObject.IsInstanceValid(landing))landing.Hide();
            if(GodotObject.IsInstanceValid(closeFrame))closeFrame.Dispose();
        }
    }
}

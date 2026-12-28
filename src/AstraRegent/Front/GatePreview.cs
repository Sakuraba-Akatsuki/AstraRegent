using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    // One pointer, one active decoder. A departing gate can hold its last
    // texture for the short dissolve without running another movie.
    sealed class GatePreview(SceneTree clock,Lease skin,Control button,Control panel,
                             int index,ShaderMaterial material,Texture2D poster,Func<bool> locked)
    {
        static GatePreview? current;
        const ulong DwellMs=52;
        const float FadeInMs=155,FadeOutMs=125;
        readonly string file=EntryPath+"gate"+index.ToString("D2")+".ogv";
        VideoStreamPlayer? video;
        Texture2D? frame;
        ulong entered,previous,started;
        float mix;
        bool detached,failed;

        public void Attach(){
            skin.Retain(Detach);
            clock.ProcessFrame+=Tick;
        }
        void Detach(){
            if(detached)return;
            detached=true;
            if(GodotObject.IsInstanceValid(clock))clock.ProcessFrame-=Tick;
            Release();
        }
        bool Pointed(){
            // Native focus can stay on a button after the pointer moves to
            // blank space. That focus still controls the rim, never the movie.
            var front=button.GetViewport()?.GuiGetHoveredControl();
            return front!=null&&(button==front||button.IsAncestorOf(front))&&!locked();
        }
        void Fade(float value){
            if(mix==value)return;
            mix=value;
            material.SetShaderParameter("playback",mix);
        }
        void Release(){
            if(current==this)current=null;
            if(frame!=null&&GodotObject.IsInstanceValid(material)){
                material.SetShaderParameter("moving",poster);
                material.SetShaderParameter("playback",0f);
            }
            frame=null;mix=0;entered=started=previous=0;
            var old=video;video=null;
            if(GodotObject.IsInstanceValid(old)&&!old!.IsQueuedForDeletion()){
                old.Stop();old.QueueFree();
            }
        }
        void Pause(){
            if(current==this)current=null;
            if(Live(video)&&!video!.Paused)video.Paused=true;
        }
        void Start(ulong now){
            if(!Live(video)){
                if(!ClassDB.ClassExists("VideoStreamTheora")||!Godot.FileAccess.FileExists(file)){
                    failed=true;Release();return;
                }
                video=new VideoStreamPlayer{
                    Name="AstraGatePreview",Expand=true,Loop=true,Autoplay=false,VolumeDb=-80f,
                    MouseFilter=Control.MouseFilterEnum.Ignore,FocusMode=Control.FocusModeEnum.None,
                    SelfModulate=Colors.Transparent,Stream=new VideoStreamTheora{File=file}
                };
                panel.AddChild(video);
            }
            current?.Pause();
            current=this;started=now;
            video!.Paused=false;
            if(!video.IsPlaying())video.Play();
        }
        void Tick(){
            if(detached||failed)return;
            try{
                if(!skin.Active||!Live(button)||!Live(panel)||!panel.IsVisibleInTree()){
                    if(video!=null||entered!=0)Release();
                    return;
                }
                bool hover=Pointed();
                if(!hover&&video==null){entered=0;return;}
                var now=Time.GetTicksMsec();
                float dt=previous==0?0:Math.Min(48,now-previous);
                previous=now;
                if(!hover){
                    entered=0;Pause();
                    Fade(Math.Max(0,mix-dt/FadeOutMs));
                    if(mix<=0)Release();
                    return;
                }
                if(entered==0)entered=now;
                if(current!=this){
                    if(video==null&&now-entered<DwellMs)return;
                    Start(now);
                    if(failed)return;
                }
                if(!Live(video)){Release();return;}
                var image=video!.GetVideoTexture();
                if(image!=null&&image.GetWidth()>8&&video.StreamPosition>.012){
                    if(frame!=image){
                        frame=image;material.SetShaderParameter("moving",image);
                    }
                    Fade(Math.Min(1,mix+dt/FadeInMs));
                }else if(frame==null&&now-started>1800){
                    failed=true;Release();
                }
            }catch(Exception e){
                failed=true;Release();
                GD.Print("UI56 gate fallback "+index+" "+e.GetType().Name+" "+e.Message);
            }
        }
    }
}

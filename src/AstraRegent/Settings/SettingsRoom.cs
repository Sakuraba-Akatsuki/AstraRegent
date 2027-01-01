using Godot;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Screens.Settings;
using MegaCrit.Sts2.Core.Localization;
using Button=Godot.Button;

namespace AstraRegent;

internal static partial class MoonInterface
{
    // One full-screen child per visit. The original settings tabs and scroll
    // position stay in the tree; no stock settings rows are removed or moved.
    sealed partial class SettingsRoom(Control owner,Control? entry,Action? release=null)
    {
        internal Control Owner=>owner;
        internal bool FromShortcut=>release!=null;
        internal bool IsShowing=>!finished&&Live(surface)&&surface.IsVisibleInTree();
        readonly Control surface=new ColorRect{Name="AstraSettingsPage",Color=Col("080d21"),ZIndex=256,
            MouseFilter=Control.MouseFilterEnum.Stop,MouseForcePassScrollEvents=false,ClipContents=true};
        readonly Control paper=new(){Name="Layout",Size=new(1920,1080),MouseFilter=Control.MouseFilterEnum.Ignore};
        readonly List<Button> buttons=new();
        readonly List<Action> sync=new();
        readonly Dictionary<ModuleArea,Button> launchers=new();
        readonly Dictionary<ModuleArea,Control> menus=new();
        readonly Control veil=new(){Name="Details",Size=new(1920,1080),Visible=false,TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps,
            MouseFilter=Control.MouseFilterEnum.Stop,MouseForcePassScrollEvents=false};
        ModuleArea detail;
        Button[] order=[];
        NHotkeyManager? blocker;
        Control? sky;
        bool finished,keyboard,added;
        string activeSequence="";
        SceneTree? watch;
        ulong lastDraw,changedAt;
        string lang=LocManager.Instance.Language;
        string L(string cn,string tw,string en)=>lang switch{"zhs"=>cn,"zht"=>tw,_=>en};
        bool English=>lang is not ("zhs" or "zht");
        static readonly Color Straw=Col("ecc785"), Snow=Col("fff2d7"), Dusk=Col("b9c4e0");
        static readonly Vector2 LayoutSize=new(1920,1080);
        internal static Button ActionButton(Control host,string name,Vector2 pos,Vector2 size){
            var b=new Button{Name=name,Position=pos,Size=size,Flat=true,FocusMode=Control.FocusModeEnum.All,
                MouseFilter=Control.MouseFilterEnum.Stop,MouseDefaultCursorShape=Control.CursorShape.PointingHand,
                MouseForcePassScrollEvents=false};
            var blank=new StyleBoxEmpty();
            foreach(var key in new[]{"normal","pressed","hover","focus","hover_pressed","disabled"})b.AddThemeStyleboxOverride(key,blank);
            b.MouseEntered+=b.QueueRedraw;b.MouseExited+=b.QueueRedraw;
            b.FocusEntered+=b.QueueRedraw;b.FocusExited+=b.QueueRedraw;
            host.AddChild(b);
            return b;
        }
        Button Put(Control parent,string name,float x,float y,float w,float h,Action onPress,Action<Button,Vector2,bool> draw){
            var b=ActionButton(parent,name,new(x,y),new(w,h));
            b.Draw+=()=>{
                if(finished||!Live(b))return;
                bool focus=keyboard&&b.HasFocus(),hot=!b.Disabled&&(b.IsHovered()||focus);
                draw(b,b.Size,hot);
                if(focus)b.DrawRect(new Rect2(1,1,b.Size.X-2,b.Size.Y-2),Col("adcfff"),false,1.6f);
            };
            b.Pressed+=()=>{
                if(!IsShowing||!CanUse(b))return;
                try{onPress();}catch(Exception e){GD.Print("UI56 ERROR action "+name+" "+e);}
            };
            buttons.Add(b);
            return b;
        }
        Control Plane(Control parent,string name,Action<Control,Vector2>? draw=null){
            var layer=new Control{Name=name.Length>0?name:"Caption"+parent.GetChildCount(),Size=LayoutSize,MouseFilter=Control.MouseFilterEnum.Ignore,
                TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps};
            parent.AddChild(layer);
            if(draw!=null)layer.Draw+=()=>{if(!finished)draw(layer,layer.Size);};
            return layer;
        }
        void Fit(){
            if(!Live(surface)||!Live(paper))return;
            float scale=Math.Min(surface.Size.X/1920,surface.Size.Y/1080);
            paper.Scale=Vector2.One*scale;
            paper.Position=(surface.Size-LayoutSize*scale)*.5f;
        }
        internal void Enter(){
            // Load before replacing the user's view so an unavailable image
            // cannot leave an opaque page above the original settings.
            var bg=StudioCache.Get("atelier");
            StudioCache.Cards();
            owner.AddChild(surface);
            surface.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
            surface.AddChild(paper);
            surface.Resized+=Fit;Fit();
            surface.TreeExiting+=Leaving;
            blocker=NGame.Instance?.HotkeyManager;
            if(Live(blocker)){
                blocker!.AddBlockingScreen(surface);added=true;
            }
            paper.Draw+=()=>PaintBackdrop(bg);
            sky=Plane(paper,"StarLight",PaintSky);
            Modules(Plane(paper,"AstraMixPanel"));
            Scenes(Plane(paper,"AstraScenes"));
            BuildBack();
            BuildMenus();
            watch=surface.GetTree();
            watch.ProcessFrame+=Step;
            AstraSettings.Applied+=Changed;
            Refresh();
            if(Live(entry)&&entry!.HasFocus())entry.ReleaseFocus();
            if(NControllerManager.Instance?.IsUsingDirectionalNavigation==true){
                keyboard=true;FirstFocus();
            }
            dirty=true;
        }
        bool CanUse(Button b)=>Live(b)&&b.IsVisibleInTree()&&!b.Disabled&&
            (detail==ModuleArea.None||menus[detail].IsAncestorOf(b));
        void FirstFocus(){
            if(order.Length==0)return;
            var first=detail!=ModuleArea.None?order.FirstOrDefault(b=>b.ButtonPressed):null;
            (first??order[0]).GrabFocus();
        }
        void Refresh(){
            if(finished)return;
            foreach(var action in sync)action();
            foreach(var b in buttons)if(Live(b))b.QueueRedraw();
            paper.QueueRedraw();
            // Tab traversal is circular within this page even when a missing
            // optional package has disabled one of the controls.
            order=buttons.Where(CanUse).ToArray();
            string signature=string.Join(",",order.Select(b=>b.GetInstanceId()));
            if(signature==activeSequence)return;
            activeSequence=signature;
            var centers=order.ToDictionary(b=>b,b=>b.GetGlobalRect().GetCenter());
            for(int i=0;i<order.Length;i++){
                var now=order[i];
                now.FocusNext=now.GetPathTo(order[(i+1)%order.Length]);
                now.FocusPrevious=now.GetPathTo(order[(i+order.Length-1)%order.Length]);
                foreach(var side in new[]{Side.Top,Side.Bottom,Side.Left,Side.Right}){
                    var at=centers[now];
                    var axis=side switch{Side.Top=>Vector2.Up,Side.Bottom=>Vector2.Down,Side.Left=>Vector2.Left,_=>Vector2.Right};
                    Button adjacent=now;float distance=float.MaxValue;
                    foreach(var other in order){
                        var diff=centers[other]-at;
                        var along=diff.Dot(axis);
                        if(along<12)continue;
                        float score=along+2.35f*Math.Abs(diff.Dot(axis.Orthogonal()));
                        if(score<distance){distance=score;adjacent=other;}
                    }
                    now.SetFocusNeighbor(side,now.GetPathTo(adjacent));
                }
            }
        }
        void Changed(ModuleArea a){
            if(!IsShowing)return;
            changedAt=Time.GetTicksMsec();
            Refresh();
        }
        void Step(){
            if(finished)return;
            if(!Live(owner)||!owner.IsVisibleInTree()||!Live(surface)){Exit(false);return;}
            ulong now=Time.GetTicksMsec();
            AnimateMetal(now);
            if(now-lastDraw<(Soft?95UL:33UL))return;
            lastDraw=now;
            if(LocManager.Instance.Language!=lang){Exit(true);return;}
            sky?.QueueRedraw();
            AnimateControls();
            if(keyboard&&(surface.GetViewport().GuiGetFocusOwner() is not Button f||!CanUse(f)))FirstFocus();
        }
        internal bool Handle(InputEvent ev){
            if(!IsShowing)return false;
            if(keyboard&&ev is (InputEventMouseMotion or InputEventMouseButton)){
                keyboard=false;surface.GetViewport().GuiGetFocusOwner()?.QueueRedraw();
            }
            // The game can unbind Godot's built-in ui_accept action. Consume
            // both edges here so the release cannot pick a newly focused item.
            bool accept=ev is InputEventKey{Keycode:Key.Enter or Key.KpEnter or Key.Space} or
                InputEventJoypadButton{ButtonIndex:JoyButton.A};
            if(accept){
                surface.GetViewport().SetInputAsHandled();
                if(ev.IsPressed()&&!ev.IsEcho()){
                    keyboard=true;
                    if(surface.GetViewport().GuiGetFocusOwner() is Button b&&CanUse(b)){
                        b.QueueRedraw();
                        b.EmitSignal(Button.SignalName.Pressed);
                    }else FirstFocus();
                }
                return true;
            }
            if(!ev.IsPressed()||ev.IsEcho())return false;
            bool swallow=true;
            if(ev is InputEventKey {Keycode:Key.Escape}||ev.IsActionPressed("ui_cancel")||
               ev is InputEventJoypadButton {ButtonIndex:JoyButton.B}){
                surface.GetViewport().SetInputAsHandled();
                if(detail!=ModuleArea.None)Dismiss();else Exit(true);
                return true;
            }
            if(ev is InputEventKey or InputEventJoypadButton){
                if(!keyboard){keyboard=true;surface.GetViewport().GuiGetFocusOwner()?.QueueRedraw();}
                Side? move=ev switch{
                    InputEventKey{Keycode:Key.Left} or InputEventJoypadButton{ButtonIndex:JoyButton.DpadLeft}=>Side.Left,
                    InputEventKey{Keycode:Key.Right} or InputEventJoypadButton{ButtonIndex:JoyButton.DpadRight}=>Side.Right,
                    InputEventKey{Keycode:Key.Up} or InputEventJoypadButton{ButtonIndex:JoyButton.DpadUp}=>Side.Top,
                    InputEventKey{Keycode:Key.Down} or InputEventJoypadButton{ButtonIndex:JoyButton.DpadDown}=>Side.Bottom,
                    _=>null
                };
                if(move is {} side){
                    if(surface.GetViewport().GuiGetFocusOwner() is Button focused&&CanUse(focused))
                        focused.GetNodeOrNull<Control>(focused.GetFocusNeighbor(side))?.GrabFocus();
                    else FirstFocus();
                }else if(ev is InputEventKey {Keycode:Key.Tab} k){
                    var f=surface.GetViewport().GuiGetFocusOwner();
                    if(f is not Button b||!CanUse(b))FirstFocus();
                    else f.GetNodeOrNull<Control>(k.ShiftPressed?f.FocusPrevious:f.FocusNext)?.GrabFocus();
                }else swallow=ev is InputEventKey{Keycode:Key.Pageup or Key.Pagedown};
            }else swallow=false;
            if(swallow)surface.GetViewport().SetInputAsHandled();
            return swallow;
        }
        void Leaving()=>Exit(false,true);
        internal void Exit(bool focus,bool exiting=false){
            if(finished)return;
            finished=true;
            if(ReferenceEquals(currentScene,this))currentScene=null;
            AstraSettings.Applied-=Changed;
            if(GodotObject.IsInstanceValid(watch))watch!.ProcessFrame-=Step;
            if(added&&Live(blocker))blocker!.RemoveBlockingScreen(surface);
            if(!exiting&&GodotObject.IsInstanceValid(surface)){
                surface.Hide();surface.QueueFree();
            }
            release?.Invoke();
            if(focus&&Live(entry)&&entry!.IsVisibleInTree()&&entry.FocusMode!=Control.FocusModeEnum.None)entry.GrabFocus();
            dirty=true;
        }
    }
}

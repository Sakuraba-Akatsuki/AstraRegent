using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Screens.Dread;
using static System.MathF;

namespace AstraRegent;

// One owner per real character picker. Keep the scene in AnimatedBg, below
// the existing materialisation pass, buttons, lobby and wardrobe.
internal sealed partial class MeridianSlot
{
    Control? page,host,surface,lens;
    SceneTree? tree;
    MeridianRig? rig;
    Texture2D? sky,bezel,dial;
    MeridianLoad? loading;
    ulong selectedAt;
    MeridianMotion motion=new();
    MeridianStarlight? light;
    bool failed,drawn;
    ulong lastFrame;
    float unit,width,scale;
    Vector2 origin;
    static bool Exists(GodotObject? obj)=>GodotObject.IsInstanceValid(obj);
    static bool Live(Node? n)=>Exists(n)&&!n!.IsQueuedForDeletion()&&n.IsInsideTree();
    internal static bool Enabled=>RegentSkin.Active&&AstraSettings.Current.CharacterLayer&&AstraSettings.Current.EnableCharSelect;
    void Film(bool enabled){
        if(page is NCharacterSelectScreen && Exists(page))page.SetMeta("astra_outfit",enabled);
        else if(Exists(host)){
            if(enabled)host!.SetMeta("astra_lens_selected",true);
            else host!.RemoveMeta("astra_lens_selected");
        }
    }
    internal void Sync(Control picker,Control? next){
        if(!Enabled||!Live(next)||!Live(picker)||!picker.IsVisibleInTree())next=null;
        if(next==host && (next==null||failed||Live(surface)))return;
        Close();
        if(next==null)return;
        if(page!=picker){
            Release();
            page=picker;
            page.TreeExiting+=Release;
            page.VisibilityChanged+=Visibility;
        }
        host=next;
        try{
            if(failed){Film(true);return;}
            Film(false);
            selectedAt=Time.GetTicksUsec();
            loading=MeridianLoad.For(picker);
            motion=new();
            drawn=false;
            surface=new Control{
                Name="AstraMeridian",Visible=false,MouseFilter=Control.MouseFilterEnum.Pass,
                FocusMode=Control.FocusModeEnum.None,MouseDefaultCursorShape=Control.CursorShape.Arrow,
                TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps,ClipContents=true
            };
            surface.Draw+=Draw;
            surface.GuiInput+=Pointer;
            host.AddChild(surface);
            if(host.GetNodeOrNull<Node>("stars") is {} stars)host.MoveChild(surface,stars.GetIndex());
            tree=picker.GetTree();
            tree.ProcessFrame+=Tick;
            lastFrame=0;
            if(loading.ImageUploaded)Tick();
        }catch(Exception e){Fallback(e);}
    }
    void Visibility(){
        if(!Live(page)||!page!.IsVisibleInTree())Release();
    }
    void DropSurface(){
        light?.Dispose();light=null;
        if(Exists(tree))tree!.ProcessFrame-=Tick;
        tree=null;
        if(Exists(surface)){
            surface!.GuiInput-=Pointer;
            surface.Draw-=Draw;
            surface.Hide();
            // The dial can hand the same parent over to the native roster in
            // this frame. Release the stable hit target name before QueueFree.
            if(!surface.IsQueuedForDeletion()){
                surface.Name="AstraMeridianRetiring"+surface.GetInstanceId();
                surface.QueueFree();
            }
        }
        surface=null; lens=null; drawn=false;
        loading=null; rig=null; sky=null; bezel=null; dial=null;
    }
    void Close(){
        if(host==null&&surface==null)return;
        Film(false);
        DropSurface();
        host=null;
    }
    void Release(){
        Close();
        if(Exists(page)){
            page!.TreeExiting-=Release;
            page.VisibilityChanged-=Visibility;
        }
        page=null;
        failed=false;
    }
    void Fallback(Exception e){
        if(failed)return;
        failed=true;
        GD.PrintErr("[Meridian] fallback ",e);
        DropSurface();
        Film(Enabled);
    }
    void Tick(){
        try{
            if(!Live(page)||!page!.IsVisibleInTree()){Release();return;}
            if(!Live(surface)||!Live(host)||!Enabled){Close();return;}
            if(!host!.IsVisibleInTree()||host.Modulate.A<=.001f)return;
            if(loading!=null){
                if(!loading.Ready)return;
                ulong start=Time.GetTicksUsec();
                var cached=loading.ImageUploaded;
                (rig,sky)=loading.Upload();
                bezel=MoonInterface.MeridianRim("bezel");
                dial=MoonInterface.MeridianRim("dial");
                light=new MeridianStarlight(surface!,loading.Shaders);
                loading=null;
                surface!.Show();
            VoiceSystem.OnRigReady(page!);
                GD.Print($"[Meridian] {page.Name} cached={cached} sync={(Time.GetTicksUsec()-start)/1000.0:F2}ms wait={(start-selectedAt)/1000.0:F1}ms");
            }
            if(!Live(lens))lens=page.GetNodeOrNull<Control>("AstraTwinScope");
            var viewport=host.GetViewport();
            Rect2 area=viewport.GetVisibleRect();
            var matrix=host.GetGlobalTransformWithCanvas();
            var factor=matrix.Scale.Abs();
            if(factor.X<.001f||factor.Y<.001f||area.Size.X<1||area.Size.Y<1)return;
            var layer=surface!;
            layer.Position=matrix.AffineInverse()*area.Position;
            layer.Scale=Vector2.One/factor;
            layer.Size=area.Size;
            unit=area.Size.Y/1080f;
            width=area.Size.X/unit;
            // Preserve the entire silhouette, even on a 21:9 monitor.
            bool dread=page is NDreadScreen;
            bool rail=page is NCharacterSelectScreen&&(!Live(lens)||!lens!.IsVisibleInTree());
            float gutter=Math.Clamp((1920f-width)*.16f,0f,32f);
            float cx=dread?Min(width*.752f,width-362):rail?Min(width*.762f,width-373):Min(width*.709f+gutter,width-393);
            scale=Min(dread?.603f:rail?.612f:.653f,width/2680f);
            origin=new Vector2(cx-512*scale,(dread?976:rail?953:1006)-1494*scale);
            if(layer.GetMeta("model_origin",Vector2.Inf).AsVector2()!=origin*unit||
               layer.GetMeta("model_scale",0f).AsSingle()!=scale*unit){
                layer.SetMeta("model_origin",origin*unit);
                layer.SetMeta("model_scale",scale*unit);
            }
            var now=Time.GetTicksUsec();
            float delta=lastFrame==0?.016f:Math.Clamp((now-lastFrame)*.000001f,.0001f,.067f);
            lastFrame=now;
            var p=layer.GetLocalMousePosition();
            motion.Update(delta,p/unit,Art(new(513,208)),new Rect2(Vector2.Zero,area.Size).HasPoint(p));
            VoiceSystem.PoseMouth(page!,layer,motion);
            layer.QueueRedraw();
        }catch(Exception e){Fallback(e);}
    }
    Vector2 Art(Vector2 p)=>origin+p*scale;
    static bool Oval(Vector2 p,float x,float y,float w,float h){
        var d=(p-new Vector2(x,y))/new Vector2(w,h);
        return d.LengthSquared()<1;
    }
    int Hit(Vector2 p){
        if(p.X< -40||p.Y< -15||p.X>1060||p.Y>1536)return -1;
        var id=rig!.Pick(p);
        // The gaps inside the spinning armillary are deliberately clickable.
        if(id is "MeshSphere" or "MeshPrism")return 0;
        if(id==null)return Oval(p,rig.StarPoint.X,rig.StarPoint.Y,84,82)||
            (light?.RepeatStarTap(p)??false) ? 0 : -1;
        if(id=="MeshTail")return 13;
        if(id is "MeshWingL" or "MeshWingR")return 2;
        if(p.Y<146 && (Oval(p,436,87,67,99)||Oval(p,606,82,66,99)))return 1;
        if(id=="MeshEar"||Oval(p,617,245,28,52)||Oval(p,431,228,23,29))return 6;
        if(Oval(p,518,202,105,112))return 3;
        if(id is "MeshLiftPalm" or "MeshLiftSleeve")return 8;
        if(id=="MeshRestArm"||Oval(p,681,732,47,112))return 5;
        if(id=="MeshTassel"||Oval(p,628,369,99,103)||Oval(p,520,432,95,168))return 4;
        if(id is "MeshMane" or "MeshHead" or "MeshAhoge" or "MeshCurl")return 3;
        // Remaining non-transparent fabric gets a small nod and a ripple.
        return 9;
    }
    void Pointer(InputEvent e){
        if(!drawn||e is not InputEventMouseButton {ButtonIndex:MouseButton.Left,Pressed:true} m)return;
        try{
            if(!Enabled||!Live(surface)||!surface!.IsVisibleInTree()||!Live(host)||host!.Modulate.A<.8f)return;
            if(Live(lens)&&lens!.IsVisibleInTree()&&lens.GetMeta("lens_time",2f).AsSingle()<1.58f)return;
            var model=(m.Position/unit-origin)/scale;
            int action=Hit(model);
            if(action<0)return;
            motion.React(action);
            if(action==0)light?.ActivateStar(model,motion.t,AstraSettings.Current.FxTier);
            else light?.StopCast(motion.t);
            surface.SetMeta("reaction",motion.act);
            surface.SetMeta("tap_count",surface.GetMeta("tap_count",0).AsInt32()+1);
            VoiceSystem.TouchRig(page!,action,motion.act);
            surface.AcceptEvent();
        }catch(Exception ex){Fallback(ex);}
    }
    void Draw(){
        try{
            if(!Live(surface)||unit<=0||failed)return;
            Paint(surface!);
            VoiceSystem.CheckDraw(surface!,rig);
            drawn=true;
        }catch(Exception e){Fallback(e);}
    }
}

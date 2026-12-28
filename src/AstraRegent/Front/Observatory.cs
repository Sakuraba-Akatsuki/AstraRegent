using Godot;
using MegaCrit.Sts2.Core.Nodes.GodotExtensions;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static void Offset(Lease skin, Control n,Vector2 shift){
        var old=n.Position;n.Position+=shift;
        skin.Retain(()=>{if(GodotObject.IsInstanceValid(n))n.Position=old;});
    }
    // The original NMainMenu and all its handlers stay alive. The presentation
    // owns its own clock and native menu rows only while the theme is active.
    static void Menu(Lease owner){
        if(owner.Host is not MegaCrit.Sts2.Core.Nodes.Screens.MainMenu.NMainMenu menu||
           menu.GetNodeOrNull<Control>("MainMenuBg") is not {} bg||
           menu.GetNodeOrNull<Control>("MainMenuTextButtons") is not {} list)return;
        // RitsuLib retains the game's real buttons in a Control at the same
        // path. Do not take over unrelated menu implementations.
        if(list is not VBoxContainer && list.GetType().FullName!="STS2RitsuLib.Ui.MainMenu.NMainMenuScroller")return;
        var entry=new Arrival(owner,menu,bg,list);
        owner.Retain(entry.Detach);
        entry.Mount();
    }
    static void MenuChoice(Lease skin){
        // Group layout, focus, custom lettering and undo are done by the
        // same lease. A menu may be populated after Ready by another mod.
    }
    // Interpolate the opacity in vertex colours. Overlapping 1 px
    // rectangles produced horizontal lines on the stair and cloud banks.
    static void VignetteStrip(Control c,float w,float from,float to,Color a,Color b){
        c.DrawPolygon([new Vector2(0,from),new Vector2(w,from),new Vector2(w,to),new Vector2(0,to)],[a,a,b,b]);
    }
    static void Passage(Lease skin){
        var n=skin.Host;
        var text=n.GetType().Name switch{
            "NMultiplayerSubmenu"=>Zh?"多人模式":"Multiplayer",
            "NMultiplayerHostSubmenu"=>Zh?"选择模式":"Choose a mode",
            "NCompendiumSubmenu"=>Zh?"百科":"Compendium",
            _=>Zh?"选择模式":"Choose a mode"
        };
        bool inTower=n.GetType().Name is "NSingleplayerSubmenu" or "NMultiplayerSubmenu" or "NMultiplayerHostSubmenu";
        var plate=skin.Layer(n,(c,s)=>{
            if(!inTower){
            var tex=VistaFrame(true);
            float scale=Math.Max(s.X/tex.GetWidth(),s.Y/tex.GetHeight());
            var dim=tex.GetSize()*scale;
            c.DrawTextureRect(tex,new Rect2((s-dim)*.5f,dim),false,Col("b1abe6"));
            c.DrawRect(new Rect2(Vector2.Zero,s),Col("050a20bd"));
            }else{
                // The camera in NMainMenu sits behind the native pages.
                // A light veil keeps the text clear without burying the lanterns.
                Color Veil(float v)=>Alpha(Col("040721"),.16f+.22f*Mathf.SmoothStep(.65f,1,v)
                                             +.09f*(1-Mathf.SmoothStep(0,.22f,v)));
                for(int i=0;i<18;i++)VignetteStrip(c,s.X,s.Y*i/18,s.Y*(i+1)/18,Veil(i/18f),Veil((i+1)/18f));
            }
            float x=s.X*.5f;
            for(int i=-2;i<=2;i++)Light(c,new(x+i*87,128),267,Col("040820"),.92f);
            for(int i=0;i<16;i++){
                float p=i/16f;
                foreach(int side in new[]{-1,1}){
                    float start=x+side*(198+13*i);
                    Line(c,start,128,start+side*13,128,Alpha(Gold,.80f*(1-p)),1.25f);
                }
            }
            HaloMark(c,new(x-199,128),11,Gold,Mathf.Pi/2);
            HaloMark(c,new(x+199,128),11,Gold,Mathf.Pi/2);
            Print(c,new(x,127),text,57,338,Col("03051a"),!Zh);
            Print(c,new(x,124),text,57,338,Ivory,!Zh);
        });
        if(plate!=null)plate.Name="AstraPortalVeil";
        Animated(skin,plate,(c,s,t)=>{
            if(Soft)return;
            float v=.36f+Wave(t)*.28f;
            Fire(c,new(s.X*.5f-199,128),31,Gold,v);
            Fire(c,new(s.X*.5f+199,128),31,Gold,1-v);
        },false,18);
    }
    static void Voyage(Lease skin){
        var n=skin.Host;
        var pane=n.GetNodeOrNull<Control>("BgPanel");
        if(pane==null)return;
        // Use the same world numbers as ScopeSession.WorldMode. Never infer the
        // destination from the visible order, which can change with unlocks.
        var menu=n.GetParent()?.GetParent()?.GetType().Name;
        int index=n.Name.ToString() switch{
            "StandardButton"=>1,"DailyButton"=>2,"BlitzButton"=>3,"DreadButton"=>4,"CustomRunButton"=>5,
            "HostButton" when menu=="NMultiplayerSubmenu"=>0,"JoinButton" when menu=="NMultiplayerSubmenu"=>6,_=>-1
        };
        if(index<0||menu is not ("NSingleplayerSubmenu" or "NMultiplayerSubmenu" or "NMultiplayerHostSubmenu")){
            Frame(skin,pane,true,true,n);skin.ColorText(n.GetNodeOrNull<Control>("Title"),Gold);return;
        }
        bool network=index is 0 or 6;
        var present=n.GetNodeOrNull<Control>("SubmenuPortrait");
        var locked=present?.GetNodeOrNull<Control>("Lock");
        skin.Tint(present,Colors.Transparent);skin.Tint(locked,Colors.Transparent);
        skin.Tint(present?.GetNodeOrNull<Control>("Frame"),Colors.Transparent);
        skin.ColorText(n.GetNodeOrNull<Control>("Title"),Milk);
        var desc=n.GetNodeOrNull<Control>("Description");
        skin.ColorText(desc,Pearl);
        if(desc!=null)Offset(skin,desc,new(0,53));
        var hue=index switch{
            1=>Col("cdc6ff"),2=>Gold,3=>Col("8aeaff"),4=>Col("70dfd3"),5 or 6=>Col("dfb1ff"),_=>Ice
        };
        bool IsSealed()=>n is NClickableControl {IsEnabled:false}||locked!=null&&Live(locked)&&locked.IsVisibleInTree();
        GateWindow(skin,pane,n,index,hue,network,IsSealed);
    }
}

using Godot;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Nodes.Potions;
using MegaCrit.Sts2.Core.Nodes.Screens.Map;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;

namespace AstraRegent;

internal static partial class MoonInterface
{
    // The same NTopBar survives room transitions. Settings shortcuts, the
    // voyage lease and the finisher all agree about which view owns it.
    internal static bool OnVoyage(IRunState? state){
        if(state==null)return false;
        if(state.CurrentRoom is not CombatRoom)return true;
        foreach(var view in travelOverlays)if(Live(view)&&view.IsVisibleInTree())return true;
        return false;
    }

    static void WatchVoyageBar(Lease host){
        if(tree==null)return;
        var source=tree;
        var visit=new Lease(host.Host);
        void Refresh(){
            if(!host.Active||!Live(host.Host))return;
            bool show=OnVoyage(run);
            if(show==visit.Active)return;
            if(!show){
                // Deferred slot callbacks retain the old lease. A new visit
                // must not reactivate any of those callbacks.
                visit.Clear();
                visit=new Lease(host.Host);
                return;
            }
            try{visit.Active=true;VoyageBar(visit);}
            catch(Exception e){
                visit.Clear();source.ProcessFrame-=Refresh;
                GD.Print("UI56 ERROR voyage bar "+e.Message);
            }
        }
        source.ProcessFrame+=Refresh;
        host.Retain(()=>{source.ProcessFrame-=Refresh;visit.Clear();});
        Refresh();
    }
    static void Stow(Lease skin,CanvasItem? old){
        if(old==null||!old.Visible)return;
        old.Hide();
        skin.Retain(()=>{if(GodotObject.IsInstanceValid(old)&&!old.Visible)old.Show();});
    }
    static void StowArrival(Lease skin,Control parent,string name){
        void Arrived(Node child){
            if(skin.Active&&child is CanvasItem art&&child.Name==name)Stow(skin,art);
        }
        Stow(skin,parent.GetNodeOrNull<CanvasItem>(name));
        parent.ChildEnteredTree+=Arrived;
        skin.Retain(()=>{if(GodotObject.IsInstanceValid(parent))parent.ChildEnteredTree-=Arrived;});
    }
    static void Instrument(Lease owner,Control? icon,Enamel id,float width,Control? target=null){
        if(icon==null)return;
        var tex=VoyageEnamel.Get(id);
        Stow(owner,icon.GetNodeOrNull<CanvasItem>("AstraMoonInk"));
        var sign=owner.Layer(icon,(c,s)=>{
            bool over=target!=null&&AtInk(target);
            float edge=width+(over&&!Soft?3f:0f);
            var center=s/2+(id==Enamel.Deck?new Vector2(-4,-3):Vector2.Zero);
            var bounds=new Rect2((center-Vector2.One*(edge*.5f)).Round(),new(edge,edge));
            c.DrawTextureRect(tex,new Rect2(bounds.Position+new Vector2(0,2),bounds.Size),false,Col("03091699"));
            Color tint=id==Enamel.Vial&&!over?Col("d1def1e8"):Colors.White;
            c.DrawTextureRect(tex,bounds,false,tint);
        },true,false,target);
        if(sign!=null){sign.Name="AstraVoyageSign";sign.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;}
    }
    static void VoyageRack(Lease owner,Control rack){
        // Belt slots can be added and recycled in the same room. A filled
        // slot keeps its native potion, reticle, targeting and context menu.
        var slots=new Dictionary<Control,Lease>();
        var overflow=new HashSet<NPotionHolder>();
        var player=LocalHero();
        bool pendingSync=false;
        void Restore(NPotionHolder holder){
            if(overflow.Remove(holder)&&GodotObject.IsInstanceValid(holder)&&!holder.Visible)holder.Show();
        }
        void Sync(){
            pendingSync=false;
            if(!owner.Active||!Live(rack))return;
            // The stock rack can keep empty holders after a capacity decrease.
            // Only collapse native, unused surplus slots for our local player.
            // Do not change either the player's slot list or a mod's custom nodes.
            var native=rack.GetParent()?.GetParent() as NPotionContainer;
            if(native==null)return;
            int max=run?.Players.Count==1&&player!=null?player.MaxPotionCount:int.MaxValue;
            int index=0;
            foreach(var holder in native.Holders){
                int i=index++;
                if(!Live(holder)||holder.GetParent()!=rack)continue;
                if(i>=max&&!holder.HasPotion&&holder.Visible){overflow.Add(holder);holder.Hide();}
                else if(i<max||holder.HasPotion)Restore(holder);
                var icon=holder.GetNodeOrNull<Control>("EmptyIcon/AstraVoyageSign");
                if(icon!=null)icon.Visible=!holder.HasPotion;
            }
        }
        void RequestSync(){
            if(!owner.Active||pendingSync)return;
            pendingSync=true;Callable.From(Sync).CallDeferred();
        }
        void Capacity(int _)=>RequestSync();
        void Contents(PotionModel _)=>RequestSync();
        void Add(Node child){
            if(!owner.Active||child is not Control holder||slots.ContainsKey(holder))return;
            var empty=holder.GetNodeOrNull<Control>("EmptyIcon");
            if(empty==null)return;
            var slot=new Lease(holder){Active=true};
            slots.Add(holder,slot);
            StowArrival(slot,holder,"AstraSlot");
            Instrument(slot,empty,Enamel.Vial,42,holder);
        }
        void Ready(Node child){
            Callable.From(()=>{if(owner.Active&&Live(child)&&child.GetParent()==rack){Add(child);RequestSync();}}).CallDeferred();
        }
        void Remove(Node child){
            if(child is NPotionHolder potion)Restore(potion);
            if(child is Control holder&&slots.Remove(holder,out var slot))slot.Clear();
            RequestSync();
        }
        rack.ChildEnteredTree+=Ready;rack.ChildExitingTree+=Remove;
        if(player!=null){
            player.MaxPotionCountChanged+=Capacity;
            player.PotionProcured+=Contents;
            player.PotionDiscarded+=Contents;
            player.UsedPotionRemoved+=Contents;
        }
        owner.Retain(()=>{
            if(GodotObject.IsInstanceValid(rack)){rack.ChildEnteredTree-=Ready;rack.ChildExitingTree-=Remove;}
            if(player!=null){
                player.MaxPotionCountChanged-=Capacity;
                player.PotionProcured-=Contents;
                player.PotionDiscarded-=Contents;
                player.UsedPotionRemoved-=Contents;
            }
            foreach(var holder in overflow.ToArray())Restore(holder);
            foreach(var slot in slots.Values)slot.Clear();
            slots.Clear();
        });
        foreach(var holder in rack.GetChildren())Add(holder);
        RequestSync();
    }
    static void VoyageBar(Lease skin){
        var top=skin.Host;
        var bg=top.GetNodeOrNull<Control>("BgImage");
        if(bg==null)return;
        StowArrival(skin,top,"AstraInlay");
        Stow(skin,bg.GetNodeOrNull<CanvasItem>("AstraMoonInk"));
        const string left="LeftAlignedStuff/",right="RightAlignedStuff/";
        Control? Find(string path)=>top.GetNodeOrNull<Control>(path);
        const string prefix=left+"PotionMarginifier/PotionContainer/";
        var hp=Find(left+"TopBarHp");
        var gold=Find(left+"TopBarGold");
        var belt=Find(prefix+"MarginContainer/PotionHolders");
        var rooms=Find(left+"RoomIcons");
        var nav=Find(right+"Map");
        var iconSet=AstraSettings.Current.EnableUiIcons;
        var band=skin.Layer(bg,(c,s)=>{
            float y=1;
            c.DrawRect(new(0,0,s.X,83),Col("0a1226"));
            ShadeEnd(c,new(0,y,s.X,79),Col("273557cb"));
            ShadeEnd(c,new(0,57,s.X,24),Col("070d2066"),false);
            Line(c,0,80,s.X,80,Col("374660"),1);
            Line(c,0,82,s.X,82,Col("b49a6d"),1.5f);
            ShadeEnd(c,new(0,83,s.X,14),Col("02071378"));
            float Start(Control n)=>ToLocal(c,n,Vector2.Zero).X;
            void Divide(float x){
                Line(c,x,22,x,58,Col("c3a67672"),1.25f);
                Line(c,x,29,x,51,Col("ffe0a342"),1f);
            }
            if(Live(gold)&&Live(hp))Divide((Start(gold!)+Start(hp!)+hp!.Size.X)*.5f+5f);
            if(Live(rooms))Divide(Start(rooms!)-15f);
            if(Live(nav))Divide(Start(nav!)-17f);
            if(iconSet&&Live(belt)&&belt!.IsVisibleInTree()&&belt.Size.X>5){
                var p=Start(belt);
                var rect=new Rect2(p-8,11,belt.Size.X+16,59);
                Rail(c,rect,Col("060e204d"),Col("b2bded27"),13);
            }
        },false,false)!;
        band.Name="AstraVoyageBar";
        // Follow native responsive layout changes without redrawing idle frames.
        foreach(var mark in new[]{hp,gold,belt,rooms,nav}){
            if(mark==null)continue;
            void Changed(){if(skin.Active&&Live(band))band.QueueRedraw();}
            mark.ItemRectChanged+=Changed;
            mark.VisibilityChanged+=Changed;
            skin.Retain(()=>{if(GodotObject.IsInstanceValid(mark)){
                mark.ItemRectChanged-=Changed;mark.VisibilityChanged-=Changed;
            }});
        }
        VoyageChapter(skin,rooms,nav);
        foreach(string name in new[]{"Map","Deck","PauseButton"})
            Stow(skin,Find(right+name+"/AstraMoonInk"));
        if(!iconSet)return;
        Instrument(skin,Find(left+"TopBarHp/HpIcon"),Enamel.Vital,51,hp);
        Instrument(skin,Find(left+"TopBarGold/GoldIcon"),Enamel.Crown,46,gold);
        const string stairs=left+"RoomIcons/FloorIcon";
        Instrument(skin,Find(stairs+"/FloorIconPositioner/FloorInfoIcon"),Enamel.Ascent,39,Find(stairs));
        if(belt!=null){
            Stow(skin,Find(prefix+"PotionBg"));
            VoyageRack(skin,belt);
        }
        foreach(var (name,key,size) in new[]{("Map",Enamel.Chart,52),("Deck",Enamel.Deck,53),("PauseButton",Enamel.Settings,46)}){
            var button=Find(right+name);
            if(button==null)continue;
            var focus=skin.Layer(button,(c,s)=>{
                if(!AtInk(button))return;
                float y=ToLocal(c,top,new(0,79)).Y;
                ShadeEnd(c,new Rect2(5,y-55,s.X-10,55),Col("bea0e946"),false);
                Line(c,s.X*.5f-26,y,s.X*.5f+26,y,Col("f9d197"),2f);
            },false,true,button);
            if(focus!=null)focus.Name="AstraVoyageFocus";
            Instrument(skin,button.GetNodeOrNull<Control>("Control/Icon"),key,size,button);
        }
    }

    // A short act name occupies only unclaimed space. In timed modes and
    // when extra status icons are present the native indicators take priority.
    static void VoyageChapter(Lease skin,Control? rooms,Control? nav){
        if(rooms==null||nav==null||tree==null)return;
        var host=skin.Host;
        var clock=host.GetNodeOrNull<Control>("RightAlignedStuff/TimerContainer");
        var saving=host.GetNodeOrNull<Control>("RightAlignedStuff/SaveIndicator");
        var mods=host.GetNodeOrNull<Control>("LeftAlignedStuff/Modifiers");
        var blitz=host.GetNodeOrNull<Control>("BlitzMap/BlitzMapContainer");
        var scene=tree;
        string label="";int act=-1;
        bool Visible(Control? item)=>Live(item)&&item!.IsVisibleInTree()&&item.Modulate.A>.01f;
        var chapter=new Control{Name="AstraVoyageChapter",MouseFilter=Control.MouseFilterEnum.Ignore,Visible=false};
        host.AddChild(chapter);
        // Third-party run indicators sometimes occupy the former shortcuts'
        // gap. Defer the optional caption instead of moving another mod's UI.
        var containers=new[]{host,host.GetNodeOrNull<Control>("LeftAlignedStuff"),host.GetNodeOrNull<Control>("RightAlignedStuff")}
            .OfType<Control>().ToArray();
        var neighbors=new List<Control>();
        bool changed=true;
        void Invalidate()=>changed=true;
        foreach(var parent in containers)parent.ChildOrderChanged+=Invalidate;
        bool Crowded(Rect2 box){
            if(changed){
                changed=false;neighbors.Clear();
                foreach(var parent in containers){
                    if(!Live(parent))continue;
                    foreach(var item in parent.GetChildren().OfType<Control>()){
                        if(item==chapter||item==clock||item==saving||item==mods||item==rooms||item==nav||
                           item.Name.ToString() is "BgImage" or "LeftAlignedStuff" or "RightAlignedStuff" or "BlitzMap" or
                           "PortraitContainer" or "TopBarGold" or "TopBarHp" or
                           "PotionMarginifier" or "Deck" or "PauseButton" or "ActiveScreenProxy" or "Padding")continue;
                        neighbors.Add(item);
                    }
                }
            }
            foreach(var item in neighbors){
                if(!Visible(item)||item.Size.X<2||item.Size.Y<2||item.Size.Y>162)continue;
                var area=new Rect2(ToLocal(host,item,Vector2.Zero),item.Size*item.Scale.Abs());
                if(area.Intersects(box))return true;
            }
            return false;
        }
        chapter.Draw+=()=>{
            if(!skin.Active||label.Length==0)return;
            Color ink=Col("e0c592"),fade=Col("d4b98586");
            var mid=new Vector2(chapter.Size.X/2,40);
            float span=Face(!Zh).GetStringSize(label,HorizontalAlignment.Left,-1,25).X;
            float inner=Math.Min(chapter.Size.X*.5f-48,span*.5f+23);
            foreach(int sign in new[]{-1,1}){
                var p=mid+new Vector2(sign*inner,0);
                float stop=mid.X+sign*Math.Min(inner+72,mid.X-4);
                Line(chapter,p.X+sign*9,p.Y,stop,p.Y,fade,1.3f);
                HaloMark(chapter,p,6.5f,ink);
            }
            Print(chapter,mid,label,25,inner*2-25,ink,!Zh);
        };
        void Place(){
            if(!skin.Active||!Live(chapter))return;
            if(run==null||!Visible(rooms)||!Visible(nav)||Visible(blitz)&&blitz!.Size.X>40||
                NMapScreen.Instance is {IsOpen:true}){chapter.Hide();return;}
            if(act!=run.CurrentActIndex&&run.Act is {} model){
                act=run.CurrentActIndex;
                try{label=model.Title.GetFormattedText();}
                catch(Exception){label="";}
                chapter.QueueRedraw();
            }
            float start=ToLocal(host,rooms,new(rooms.Size.X,0)).X+35;
            if(Visible(mods))start=Math.Max(start,ToLocal(host,mods!,new(mods!.Size.X,0)).X+22);
            float limit=ToLocal(host,nav,Vector2.Zero).X-45;
            if(Visible(clock))limit=Math.Min(limit,ToLocal(host,clock!,Vector2.Zero).X-18);
            if(Visible(saving))limit=Math.Min(limit,ToLocal(host,saving!,Vector2.Zero).X-18);
            float width=Math.Min(390,limit-start);
            if(label.Length==0||width<285){chapter.Hide();return;}
            var pos=new Vector2(Mathf.Round((start+limit-width)*.5f),0);
            if(Crowded(new Rect2(pos,new(width,80)))){chapter.Hide();return;}
            if(chapter.Position!=pos)chapter.Position=pos;
            if(chapter.Size.X!=width)chapter.Size=new(width,80);
            if(!chapter.Visible)chapter.Show();
        }
        scene.ProcessFrame+=Place;
        skin.Retain(()=>{
            scene.ProcessFrame-=Place;
            foreach(var parent in containers)if(GodotObject.IsInstanceValid(parent))parent.ChildOrderChanged-=Invalidate;
            neighbors.Clear();
            if(GodotObject.IsInstanceValid(chapter)&&!chapter.IsQueuedForDeletion()){
                chapter.Hide();chapter.Name="AstraRetired"+chapter.GetInstanceId();chapter.QueueFree();
            }
        });
        Place();
    }
}

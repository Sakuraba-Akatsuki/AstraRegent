using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Entities.RestSite;
using MegaCrit.Sts2.Core.Nodes.RestSite;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using System.Runtime.CompilerServices;

namespace AstraRegent;

internal static partial class MoonInterface
{
    // A visit is owned by the native room, not by an option or a refreshable
    // skin. Theme changes, inventory overlays and focus changes reuse the draw.
    static readonly ConditionalWeakTable<NRestSiteRoom,HearthVisit> campVisits=new();
    static readonly ConditionalWeakTable<Player,HearthSequence> campSequences=new();
    // Per local player, in memory only. Neither the run seed nor card,
    // reward or map generators participate in this cosmetic draw.
    sealed class HearthSequence
    {
        readonly System.Random random=new();
        int last;
        bool twice;
        public int Draw(){
            const int firefly=2,moon=3;
            int next=twice?(last==firefly?moon:firefly):(random.Next(2)==0?firefly:moon);
            twice=next==last;
            last=next;
            return next;
        }
    }
    sealed class HearthVisit
    {
        public int Pose{get;private set;}
        public void Choose(Player player){
            if(Pose==0)Pose=campSequences.GetValue(player,_=>new HearthSequence()).Draw();
        }
        public bool Paid;
        public RestSiteOption? LocalOption;
        public float Motion=-1f,After=-1f;
        float wait=3.25f;
        bool last;
        public void Advance(float dt,bool hot,bool other,bool visible){
            if(Paid){
                After=After<0?0:Math.Min(10,After+dt);
                if(Motion>=0)Motion=Math.Min(7,Motion+dt);
                return;
            }
            if(Motion>=0){
                Motion+=dt;
                if(Motion>6.72f){Motion=-1;wait=8.25f;}
            }else if(visible&&!other){
                wait-=dt;
                // Hover invites the gesture sooner. With no pointer movement
                // the same gesture still plays naturally after a short pause.
                if((hot&&!last)||wait<=0)Motion=0;
            }
            last=hot;
        }
    }

    // Observe a completed local choice, including a rest that restored 0 HP.
    // The original option remains responsible for all costs and healing.
    [HarmonyPostfix,HarmonyPatch(typeof(NRestSiteRoom),nameof(NRestSiteRoom.AfterSelectingOption))]
    static void CampChoiceDone(NRestSiteRoom __instance,RestSiteOption __0){
        if(__0 is HealRestSiteOption&&campVisits.TryGetValue(__instance,out var visit)&&ReferenceEquals(__0,visit.LocalOption))
            visit.Paid=true;
    }

    static void WatchHearth(Lease skin,Control background){
        if(tree==null||skin.Host is not NRestSiteRoom room||!LocalRegent()||LocalHero() is not {} player)return;
        var source=tree;
        var visit=campVisits.GetValue(room,_=>new HearthVisit());
        Node2D? rig=null;
        NRestSiteButton? rest=null;
        bool failed=false;
        float scan=0,options=0;
        // The rest site's own scene creates the rig and keeps its script for
        // the entire visit. We only control pose and timing for the local seat.
        bool OwnRig()=>Live(rig)&&rig!.HasMethod("astra_set_camp_pose");
        void Release(){
            if(OwnRig())rig!.Call("astra_set_camp_pose",0);
            rig=null;
        }
        void FindActor(){
            // A remote Regent uses their own rig. Never assume the left-most
            // seat is owned by this client or replace another mod's script.
            for(int i=1;i<=4;i++){
                var seat=background.GetNodeOrNull<NRestSiteCharacter>("Character_"+i+"/RegentRestSite");
                if(!Live(seat)||seat!.Player!=player)continue;
                var target=seat.GetNodeOrNull<Node2D>("AstraRoomMoon");
                if(!Live(target)||!target!.HasMethod("astra_set_camp_pose")||
                   target.Get("idle_scene").AsString()!="rest_site")return;
                visit.Choose(player);
                rig=target;
                rig.Call("astra_set_camp_pose",visit.Pose);
                return;
            }
        }
        void Frame(){
            if(failed||!skin.Active||!Live(room)||!Live(background)||source.Paused)return;
            try{
                var c=AstraSettings.Current;
                if(!c.CharacterLayer||!c.EnableRestSite||!c.EnableCombatModel||c.CombatModelStyle!=1){
                    if(rig!=null)Release();
                    return;
                }
                float dt=Math.Clamp((float)room.GetProcessDeltaTime(),0,.1f);
                scan-=dt;options-=dt;
                if(!OwnRig()){
                    if(scan>0)return;
                    Release();
                    FindActor();
                    scan=.16f;
                    if(!OwnRig())return;
                }
                if(!Live(rest)&&!visit.Paid&&options<=0){
                    rest=room.FindChildren("*","Control",true,false).OfType<NRestSiteButton>()
                         .FirstOrDefault(b=>b.Option is HealRestSiteOption);
                    if(rest!=null)visit.LocalOption=rest.Option;
                    options=.3f;
                }
                bool available=room.IsVisibleInTree()&&(Live(rest)?rest!.IsVisibleInTree():visit.LocalOption==null);
                var viewport=room.GetViewport();
                var hovered=viewport?.GuiGetHoveredControl();
                bool other=hovered is NRestSiteButton option&&option!=rest;
                bool hot=available&&!other&&AtInk(rest);
                visit.Advance(dt,hot,other,available);
                var world=rig!.GetGlobalTransformWithCanvas();
                var fire=room.GetGlobalTransformWithCanvas()*new Vector2(room.Size.X*.5f-3f,753);
                if(Math.Abs(world.Determinant())>.0001f)rig.Set("shore_flame",world.AffineInverse()*fire);
                rig.Set("shore_hover",visit.Motion);
                rig.Set("shore_healed",visit.After);
                rig.Set("shore_quiet",Soft);
            }catch(Exception ex){
                failed=true;
                Release();
                GD.Print("UI56 camp fallback "+ex.Message);
            }
        }
        source.ProcessFrame+=Frame;
        skin.Retain(()=>{
            if(GodotObject.IsInstanceValid(source))source.ProcessFrame-=Frame;
            Release();
        });
        Frame();
    }
}

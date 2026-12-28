using Godot;
using MegaCrit.Sts2.addons.mega_text;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Runs;
using System.Reflection;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;

namespace AstraRegent;

// Optional interface published by Gurio's Skin Changer. No catalogue internals,
// config files, name matching, lobby selection writes or hard assembly reference.
internal static class RegentSkin
{
    private const string Group="regent", Id="AstraRegent";
    private delegate bool SeatSelection(Player? player,string group,out string? provider);
    private delegate bool ControlledSelection(string group,out string? provider);
    private static Func<string,string?>? query;
    private static SeatSelection? seat;
    private static ControlledSelection? replay;
    private static bool resolved,initialized;
    internal static bool Managed=>query!=null;
    internal static bool Active {get;private set;}=true;
    private static bool Own(string? id)=>string.Equals(id,Id,StringComparison.OrdinalIgnoreCase);

    internal static void Bind(){
        if(resolved)return;
        resolved=true;
        var lib=AppDomain.CurrentDomain.GetAssemblies().FirstOrDefault(a=>
            string.Equals(a.GetName().Name,"Gurio.SkinChanger",StringComparison.OrdinalIgnoreCase));
        if(lib==null)return;
        try{
            var one=lib.GetType("STS2SkinChanger.Core.SkinService");
            var seats=lib.GetType("STS2SkinChanger.Core.MultiplayerSkinSync");
            const BindingFlags flags=BindingFlags.Static|BindingFlags.Public|BindingFlags.NonPublic;
            Type str=typeof(string);
            query=one?.GetMethod("GetSelectedRuntimeProvider",flags,null,[str],null)?.CreateDelegate<Func<string,string?>>();
            if(query==null){GD.Print("[AstraSkin] API unavailable, standalone behavior");return;}
            seat=seats?.GetMethod("TryGetPlayerSelectedRuntimeProvider",flags,null,[typeof(Player),str,str.MakeByRefType()],null)?.CreateDelegate<SeatSelection>();
            replay=one?.GetMethod("TryGetControlledReplayRuntimeProvider",flags,null,[str,str.MakeByRefType()],null)?.CreateDelegate<ControlledSelection>();
            Active=Own(query(Group));
            GD.Print($"[AstraSkin] optional bridge active, selected={Active} seat={seat!=null} replay={replay!=null}");
        }catch(Exception e){Fallback(e);}
    }
    private static void Fallback(Exception e){
        query=null;seat=null;replay=null;
        GD.Print("[AstraSkin] using ordinary appearance: "+e.Message);
    }
    internal static bool ForPlayer(Player? player){
        if(player?.Character is not Regent)return false;
        if(!Managed)return true;
        try{
            if(seat!=null&&seat(player,Group,out var id))return Own(id);
            if(replay!=null&&replay(Group,out id))return Own(id);
            // Never substitute the local choice for an unknown remote player.
            return LocalContext.IsMe(player)&&Active;
        }catch{return false;}
    }
    // The game creates the nameplate before a selector has notified us of
    // the new provider. Restrict refresh to the local single-player label
    // and only the two strings this mod is entitled to replace.
    internal static void RefreshLocalLabel(string name,string custom,string original){
        if(!RunManager.Instance.IsInProgress||!RunManager.Instance.IsSingleplayerOrFakeMultiplayer||NCombatRoom.Instance==null)return;
        foreach(var ally in NCombatRoom.Instance.FindChildren("*","Control",true,false).OfType<NCreature>()){
            if(ally.Entity?.Player is not {Character:Regent} p ||!LocalContext.IsMe(p)||ally.IsQueuedForDeletion())continue;
            if(ally.FindChild("NameplateLabel",true,false) is not MegaLabel label||label.Text==name)continue;
            if(label.Text==custom||label.Text==original)label.SetTextAutoSize(name);
        }
    }
    internal static void MountLiveActor(){
        if(!Active||!Managed||!RunManager.Instance.IsInProgress||NCombatRoom.Instance is not {} room)return;
        foreach(var ally in room.FindChildren("*","Control",true,false).OfType<NCreature>()){
            if(ally.IsQueuedForDeletion()||ally.Entity?.Player is not {Character:Regent} p||!ForPlayer(p))continue;
            // Rebinding these read-only callbacks is safe on a newly replaced
            // visual even when NCreature.Create itself was not called again.
            AstraCombatBridge.BindDirector(ally);
            if(LocalContext.IsMe(p)&&p.RunState is {} run&&NRun.Instance?.GlobalUi?.TopBar is {} top)
                RunTextures.Bind(top,run);
        }
    }
    private static int observedModel=-1;
    internal static void SyncModel(Window root){
        if(!Managed||!Active)return;
        // The manager may set CombatModelStyle directly without raising our
        // settings event. Mirror it to the GDScript dictionary for this
        // session only. Do not save a selector override as a user preference.
        int model=AstraSettings.Current.CombatModelStyle;
        if(model==observedModel)return;
        root.SetMeta("astra_regent_settings",AstraSettings.ToGodotDict());
        observedModel=model;
        GD.Print("[AstraSkin] runtime model "+model);
    }
    private static SceneTree? ownerTree;
    private static void Watch(SceneTree tree){
        if(!Managed||ownerTree==tree)return;
        StopWatch();
        ownerTree=tree;
        RenderingServer.FramePostDraw+=ObserveExit;
        tree.Root.TreeExiting+=StopWatch;
    }
    private static void StopWatch(){
        if(ownerTree is {} tree&&GodotObject.IsInstanceValid(tree)){
            RenderingServer.FramePostDraw-=ObserveExit;
            if(GodotObject.IsInstanceValid(tree.Root))tree.Root.TreeExiting-=StopWatch;
        }
        ownerTree=null;
    }
    // Skin Changer suspends the regular ModEntry tick on deselection. Only
    // retire an already-owned presentation here, never activate another.
    private static void ObserveExit(){
        if(ownerTree is not {} tree||!Active||query==null)return;
        try{
            if(!Own(query(Group)))Callable.From(()=>{ if(Active&&ownerTree==tree)Poll(tree,()=>{},true); }).CallDeferred();
        }catch(Exception e){GD.PrintErr("[AstraSkin] release notice "+e.Message);StopWatch();}
    }
    internal static bool Poll(SceneTree tree,Action onClaim,bool retire=false){
        if(initialized&&!retire&&(query==null||Active))return Active;
        bool next=true;
        try{
            if(query!=null)next=Own(query(Group));
        }catch(Exception e){Fallback(e);}
        if(initialized&&next==Active)return Active;
        bool prior=initialized;
        initialized=true;Active=next;observedModel=-1;
        if(!Managed&&!prior)return true;
        var root=tree.Root;
        if(!GodotObject.IsInstanceValid(root))return false;
        GD.Print("[AstraSkin] ownership "+(next?"Astra":"released"));
        if(!next){
            StopWatch();
            if(!prior)return false;
            void Restore(string description,Action action){
                try{action();}catch(Exception e){GD.PrintErr("[AstraSkin] restore "+description+" "+e.Message);}
            }
            Restore("wardrobe",()=>{
                foreach(var n in root.FindChildren("*","Control",true,false).OfType<NCharacterSelectScreen>())AstralWardrobe.Close(n);
            });
#if ASTRA_REVIEW_UI
            Restore("theme",MoonInterface.SkinChanged);
#endif
            Restore("warmup",RunTextures.Release);
            Restore("hands",()=>AstraUiTextures.Refresh(root,false));
            Restore("icons",()=>AstraRelicAndIconPatch.Refresh(root,false));
            Restore("frames",RoyalCardFrame.RefreshVisible);
            Restore("tint",AstraVisualAndTextSync.ReleaseTint);
            Restore("locale",AstraVisualAndTextSync.ApplyLocalization);
            Restore("metadata",()=>{
                if(root.HasMeta("astra_regent_set_cb"))root.RemoveMeta("astra_regent_set_cb");
                var passive=AstraSettings.ToGodotDict();
                foreach(var k in passive.Keys.ToArray())
                    if(k.AsString().StartsWith("enable_",StringComparison.Ordinal))passive[k]=false;
                root.SetMeta("astra_regent_settings",passive);
            });
            return false;
        }
#if ASTRA_REVIEW_UI
        MoonInterface.SkinChanged();
#endif
        Watch(tree);
        Callable.From(MountLiveActor).CallDeferred();
        // A provider may be loaded by the skin picker after SelectCharacter
        // has fired. Reconnect to the selected button without reselecting it.
        if(Managed)Callable.From(()=>{
            if(Active&&NGame.Instance?.MainMenu?.SubmenuStack?.Peek() is NCharacterSelectScreen picker&&
                picker.IsVisibleInTree())AstralWardrobe.Update(picker);
        }).CallDeferred();
        if(prior){
            onClaim();
            RoyalCardFrame.RefreshVisible();
        }
        return true;
    }
}

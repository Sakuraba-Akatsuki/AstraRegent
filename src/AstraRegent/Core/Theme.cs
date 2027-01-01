using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Modding;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Screens.Dread;
using MegaCrit.Sts2.Core.Nodes.Screens.Settings;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Models;
namespace AstraRegent;

// Optional theme. It never creates a lobby, card, reward or map target.
[HarmonyPatch]
internal static partial class MoonInterface
{
    static SceneTree? tree;
    static readonly Dictionary<Control,Lease> hosts=new();
    static readonly HashSet<Control> pending=new();
    static readonly HashSet<Control> travelOverlays=new();
    static readonly HashSet<NCard> cards=new();
    static readonly HashSet<NInputSettingsPanel> inputPanels=new();
    static NCharacterSelectScreen? select;
    static NDreadScreen? dread;
    static NTopBar? bar;
    static IRunState? run;
    static bool enabled=true,all,wasDown,dirty,sharedFrames,lastVoyage;
    static ulong next;
    static int phase=-1;
    static ScenePart previousParts;
    static ModuleArea restyle;
    static string Prefs=>ProjectSettings.GlobalizePath("user://astra_interface.cfg");
    static long lastSeat;
    internal static bool ArkUIActive { get; private set; }
    internal static bool SharedFrame(CardModel card)=>!ArkFrames&&ThemeOn&&all&&card.Pool?.GetType().Name is
        "IroncladCardPool" or "SilentCardPool" or "DefectCardPool" or "NecrobinderCardPool" or "FoolCardPool";
    internal static bool ThemeOn=>RegentSkin.Active&&enabled;
    // Scope for the visitor, independent of who is allowed to reply.
    internal static bool ShopForAllHeroes=>ThemeOn&&all;
    static bool Zh=>LocManager.Instance.Language is "zhs" or "zht";
    static bool TraditionalText=>LocManager.Instance.Language=="zht";
    static bool Live(Node? n)=>n!=null&&GodotObject.IsInstanceValid(n)&&!n.IsQueuedForDeletion()&&n.IsInsideTree();
    [HarmonyPostfix,HarmonyPatch(typeof(NTopBar),nameof(NTopBar.Initialize))]
    static void OnRun(NTopBar __instance,IRunState __0){if(bar!=__instance)SceneStream.Start();bar=__instance;run=__0;dirty=true;}

    internal static void Attach(SceneTree source)
    {
        if(ReferenceEquals(tree,source))return;
        if(tree!=null)Detach();
        tree=source;
        // Resolve after mod initialization, in either load order. A disabled
        // Workshop item must not suppress Astra or change saved preferences.
        ArkUIActive=ModManager.Mods.Any(m=>m.state==ModLoadState.Loaded&&
            string.Equals(m.manifest?.id,"ArkUI",StringComparison.OrdinalIgnoreCase));
        LoadArkModules();
        if(ArkUIActive)GD.Print("[AstraRegent] ArkUI active. Routing individual room visuals by scene preference.");
        enabled=true;all=false;previousParts=ScenePreferences.Mask;
        try{
            if(System.IO.File.Exists(Prefs)){
                var values=System.IO.File.ReadAllText(Prefs).Split((char[]?)null,StringSplitOptions.RemoveEmptyEntries);
                if(values is ["0" or "1","0" or "1"]){enabled=values[0]=="1";all=values[1]=="1";}
            }
        }catch(Exception e){GD.Print("UI56 read preferences: "+e.Message);}
        if(!Ark("menus")&&ThemeOn&&all)FrontStills.PrepareArrival();
        source.NodeAdded+=Track;
        source.NodeRemoved+=Forget;
        source.Root.TreeExited+=Detach;
        foreach(var node in source.Root.FindChildren("*","Control",true,false))Track(node);
        source.ProcessFrame+=Tick;
        AstraSettings.Applied+=InvalidateParts;
        GD.Print($"UI56 ready enabled={ThemeOn} all={all}");
    }
    static void Detach()
    {
        var source=tree;
        if(source==null)return;
        if(QuickSettingsOpen)currentScene?.Exit(false);
        tree=null;
        SceneStream.Reset();
        AstraSettings.Applied-=InvalidateParts;
        restyle=ModuleArea.None;
        if(GodotObject.IsInstanceValid(source)){
            source.NodeAdded-=Track;
            source.NodeRemoved-=Forget;
            source.ProcessFrame-=Tick;
            if(source.Root is {} root&&GodotObject.IsInstanceValid(root))root.TreeExited-=Detach;
        }
        all=false;
        RefreshSharedFrames();
        foreach(var lease in hosts.Values)lease.Clear();
        hosts.Clear();pending.Clear();cards.Clear();inputPanels.Clear();travelOverlays.Clear();
        meridianModes.Clear();MeridianLoad.ResetMode();
        select=null;dread=null;bar=null;run=null;phase=-1;lastSeat=0;next=0;
        edge=0;wasDown=false;dirty=false;
    }
    static readonly HashSet<Control> meridianModes=new();
    static void HintSettings(){
        if(ThemeOn&&all)FrontStills.Schedule(settingsArt);
    }
    static readonly string[] settingsArt=["sanctum"];
    static void Track(Node node)
    {
        if(node is not Control c)return;
        if(c is NCard card){cards.Add(card);return;}
        if(c is NInputSettingsPanel panel){inputPanels.Add(panel);return;}
        var typeName=c.GetType().Name;
        if(typeName is "NSingleplayerSubmenu" or "NMultiplayerHostSubmenu")meridianModes.Add(c);
        if(typeName=="NMainMenuTextButton"&&c.Name=="SettingsButton"){
            c.MouseEntered+=HintSettings;c.FocusEntered+=HintSettings;
        }
        if(c is NCharacterSelectScreen s)select=s;
        if(c is NDreadScreen d)dread=d;
        if(typeName is "NMapScreen" or "NRewardsScreen" or "NCardRewardSelectionScreen" or "NDeckViewScreen" or "NPauseMenu")travelOverlays.Add(c);
        if(c is NinePatchRect&&c.Name=="Bg"&&c.GetParent()?.GetParent()?.Name=="textHoverTipContainer"){
            pending.Add(c);dirty=true;return;
        }
        switch(typeName){
            case "NMultiplayerSubmenu":case "NCompendiumSubmenu":case "NTimelineScreen":
            case "NShortSubmenuButton":case "NCompendiumBottomButton":case "NGameOverScreen":
            case "NSingleplayerSubmenu":case "NMainMenu": case "NMainMenuContinueButton":case "NMainMenuTextButton":case "NSubmenuButton":
            case "NBlitzScreen":case "NCustomRunScreen":case "NDailyRunScreen":case "NCharacterSelectScreen":case "NDreadScreen":case "NMultiplayerHostSubmenu":case "NCharacterSelectButton":
            case "NBackButton":case "NConfirmButton":case "NProceedButton":
            case "NSettingsTab":case "NSettingsScreen":case "NSettingsPanel":
            case "NTopBar":case "NMapScreen":case "NMapBg":
            case "NCardViewSortButton":case "NDeckViewScreen":case "NCommonBanner":
            case "NEndTurnButton":case "NDrawPileButton":case "NDiscardPileButton":
            case "NEnergyCounter":case "NRestSiteButton":case "NRestSiteRoom":
            case "NEventLayout":case "NAncientDialogueLine":case "NMerchantInventory":case "NStandardMerchantRoom":
            case "NCardRewardSelectionScreen":case "NCardRewardAlternativeButton":case "NPauseMenu":case "NRewardsScreen":
            case "NDeckUpgradeSelectScreen":case "NDeckCardSelectScreen":case "NUpgradePreview":
            case "NRewardButton":case "NPauseMenuButton":case "NCardGrid":
            case "NHealthBar":case "NRelicInventoryHolder":case "NPlayerTurnBanner":
            case "NEnemyTurnBanner":case "NCombatStartBanner":case "NTreasureRoom":case "NTreasureRoomRelicHolder":
                pending.Add(c);dirty=true;break;
        }
    }
    static void Forget(Node n)
    {
        if(n is not Control c)return;
        if(c is NCard card){cards.Remove(card);return;}
        if(c is NInputSettingsPanel input){inputPanels.Remove(input);return;}
        if(meridianModes.Count!=0)meridianModes.Remove(c);
        if(c.GetType().Name=="NMainMenuTextButton"&&c.Name=="SettingsButton"){
            c.MouseEntered-=HintSettings;c.FocusEntered-=HintSettings;
        }
        if(c==select)select=null;
        if(c==dread)dread=null;
        if(c==bar){SceneStream.Stop();bar=null;run=null;}
        pending.Remove(c);
        travelOverlays.Remove(c);
        if(hosts.Remove(c,out var old)){old.Clear();dirty=true;}
    }
    static void InvalidateParts(ModuleArea areas){
        var related=areas&(ModuleArea.Icons|ModuleArea.EnergySkin|ModuleArea.Scenes);
        if(related==0)return;
        restyle|=related;dirty=true;
    }
    internal static void SetTheme(bool on){if(enabled!=on)Switch(false);}
    static bool themeSaved=true;
    static void FlipSelector(){
        var c=AstraSettings.Current;
        c.ThemeSelector=!c.ThemeSelector;
        AstraSettings.NotifyChanged();
        dirty=true;next=0;
        GD.Print($"UI56 selector preferred={c.ThemeSelector} theme={ThemeOn} ark={ArkSelector}");
    }
    static void Switch(bool scope)
    {
        if(scope)all=!all;else enabled=!enabled;
        dirty=true;
        try{
            string file=Prefs;
            System.IO.File.WriteAllText(file+".tmp",(enabled?"1":"0")+" "+(all?"1":"0"));
            System.IO.File.Move(file+".tmp",file,true);
            themeSaved=true;
        }catch(Exception e){themeSaved=false;GD.Print("UI56 preferences not saved: "+e.Message);}
        AstraSettings.Dispatch(ModuleArea.Theme);
        GD.Print($"UI56 switched enabled={enabled} all={all}");
    }
    // A switch can come from a button's input callback. Touch card visuals
    // on ProcessFrame, once per effective change of the shared pools. Do not
    // filter by current model here: Refresh must also release stale frames.
    static void RefreshSharedFrames(){
        if(sharedFrames==(!ArkFrames&&ThemeOn&&all))return;
        sharedFrames=!ArkFrames&&ThemeOn&&all;
        foreach(var card in cards.ToArray())
            if(Live(card)&&card.IsNodeReady())RoyalCardFrame.MoonRefresh(card);
    }
    // Phase 1 skins only the visible selection screen. Phase 2 is a local Regent run.
    static bool LocalRegent()=>LocalHero()?.Character is Regent;
    internal static void SkinChanged(){
        if(tree==null)return;
        edge=0;wasDown=false;dirty=true;next=0;
        if(!RegentSkin.Active){
            if(CustomSettingsOpen)currentScene?.Exit(false);
            // No cleanup should depend on how often the manager schedules
            // this skin after a switch. Restore the live leases immediately.
            foreach(var cached in hosts.ToArray()){
                if(!cached.Value.Active)continue;
                cached.Value.Clear();
                if(Live(cached.Key))hosts[cached.Key]=new Lease(cached.Key);
            }
            phase=0;SceneStream.Reset();
        }else{
            if(Live(bar)&&run!=null)SceneStream.Start();
            phase=-1;
        }
    }
    static int Phase(){
        if(!ThemeOn)return 0;
        if(all)return 3;
        if(Live(bar)&&run!=null)return LocalRegent()?2:0;
        if(LensRegentPage() is {})return 5; if(Live(dread)&&dread!.IsVisibleInTree()&&dread.Lobby is {} lobby){
            var here=lobby.LocalPlayer;
            if(here.character is not Regent)return 0;
            foreach(var c in hosts.Keys){
                if(c is not NCharacterSelectButton b||!Live(b)||!b.IsSelected||b.IsLocked||!dread.IsAncestorOf(b))continue;
                if((!b.IsRandom&&b.Character is Regent)||(b.IsRandom&&b.Character is RotatingCharacter&&here.isRotatingDread))return 4;
            }
            return 0;
        }
        if(Live(select)&&select!.IsVisibleInTree()&&select.Lobby?.LocalPlayer.character is Regent){
            foreach(var c in hosts.Keys)
                if(c is NCharacterSelectButton b&&Live(b)&&select.IsAncestorOf(b)&&
                   b.IsSelected&&!b.IsRandom&&!b.IsLocked&&b.Character is Regent)return 1;
        }
        return 0;
    }
    // A short tap can begin and end between two rendered frames. Retain the
    // edge from the engine, then change the visual tree only on ProcessFrame.
    static int ModifierAction(bool ctrl,bool shift,bool alt)=>(ctrl,shift,alt) switch {
        (false,false,false)=>1,(false,true,false)=>2,(true,false,false)=>4,(false,false,true)=>8,_=>0
    };
    static int edge;
    static bool Editable(){
        if(tree==null||tree.Root.GuiGetFocusOwner() is LineEdit or TextEdit||tree.Root.GuiIsDragging()||
           Input.IsMouseButtonPressed(MouseButton.Left))return true;
        foreach(var panel in inputPanels)if(Live(panel)&&panel.IsVisibleInTree())return true;
        return false;
    }
    [HarmonyPrefix,HarmonyPatch(typeof(NGame),nameof(NGame._Input))]
    static void KeyEdge(InputEvent __0){
        if(!RegentSkin.Active||__0 is not InputEventKey k||k.Keycode!=Key.U||k.Echo)return;
        if(!k.Pressed){wasDown=false;return;}
        if(tree==null||wasDown)return;
        // Suppress the polling fallback for the whole press, even if the text
        // field loses focus or a modifier is released before ProcessFrame.
        wasDown=true;
        if(Editable()||k.MetaPressed)return;
        edge^=ModifierAction(k.CtrlPressed,k.ShiftPressed,k.AltPressed);
    }
    static void Tick()
    {
        try{
            if(RegentSkin.Managed&&RegentSkin.Active&&(!Live(bar)||run==null)&&RunManager.Instance.IsInProgress&&NRun.Instance?.GlobalUi?.TopBar is {} present){
                if(AccessTools.Property(typeof(RunManager),"State")?.GetValue(RunManager.Instance) is IRunState currentState)
                    OnRun(present,currentState);
            }
            bool down=RegentSkin.Active&&Input.IsKeyPressed(Key.U);
            if(down&&!wasDown&&edge==0&&!Editable()&&!Input.IsKeyPressed(Key.Meta))
                edge=ModifierAction(Input.IsKeyPressed(Key.Ctrl),Input.IsKeyPressed(Key.Shift),Input.IsKeyPressed(Key.Alt));
            wasDown=down;
            int changes=edge;edge=0;
            if((changes&1)!=0)Switch(false);
            if((changes&2)!=0)Switch(true);
            if((changes&4)!=0)FlipSelector();
            if((changes&8)!=0)ToggleQuickSettings();
            RefreshSharedFrames();
            var current=ScenePreferences.Mask;
            var differences=current^previousParts;
            if(differences!=0){dirty=true;previousParts=current;}
            if(Live(bar)){
                if(differences!=0||changes!=0||dirty&&phase!=Phase())SceneStream.Trim();
                FrontStills.Pump();
            }
            // A room change should not wait for the ordinary layout interval.
            bool travelling=Live(bar)&&OnVoyage(run);
            if(lastVoyage!=travelling){lastVoyage=travelling;next=0;}
            var now=Time.GetTicksMsec();
            if(!dirty&&now<next)return;
            next=now+90;
            if(!Live(bar)){
                bool choosing=false;
                foreach(var screen in meridianModes){
                    if(Live(screen)&&screen.IsVisibleInTree()){choosing=true;break;}
                }
                MeridianLoad.Mode(choosing,now);
            }else if(MeridianLoad.HasPending)MeridianLoad.ResetMode();
            bool changed=dirty;dirty=false;
            var refreshed=restyle;restyle=ModuleArea.None;
            if(pending.Count>0){
                foreach(var c in pending.ToArray()){
                    pending.Remove(c);
                    if(!Live(c)||hosts.ContainsKey(c))continue;
                    hosts[c]=new Lease(c);
                    if(!ArkFrames&&ThemeOn&&c.GetType().Name=="NMainMenu")RoyalCardFrame.WarmMoonMaterials();
                }
            }
            if((ThemeOn||RegentSkin.Managed&&RegentSkin.Active)&&Live(select)&&select!.IsVisibleInTree()){
                NCharacterSelectButton? chosen=null;
                foreach(var c in hosts.Keys)
                    if(c is NCharacterSelectButton b&&Live(c)&&select.IsAncestorOf(c)&&b.IsSelected)chosen=b;
                long seat=chosen==null?0:(long)chosen.GetInstanceId();
                AstralWardrobe.Reconcile(select,chosen);
                if(ThemeOn&&seat!=lastSeat){
                    lastSeat=seat;
                    foreach(var c in hosts.Keys)if(c is NCharacterSelectButton&&Live(c))c.GetNodeOrNull<Control>("AstraMoonInk")?.QueueRedraw();
                }
            }
            int state=Phase();
            if(state==0&&phase==3&&!Live(bar))FrontStills.LeaveTitle();
            if(state!=phase||changed&&state!=0){
                phase=state;
                var runRoot=state==2?bar?.GetParent()?.GetParent():null;
                foreach(var pair in hosts.ToArray()){
                    var c=pair.Key;var lease=pair.Value;
                    if(!Live(c))continue;
                    bool active=state==5&&lensPage!=null&&(c==lensPage||lensPage.IsAncestorOf(c))||state==3||state==2&&((runRoot?.IsAncestorOf(c)??false)||c is NinePatchRect)||
                        state==1&&(c==select||select!.IsAncestorOf(c))||
                        state==4&&(c==dread||dread!.IsAncestorOf(c));
                    var parts=SceneParts(c);
                    // Only the shelf of portrait controls changes. Do not touch
                    // the theme, Regent appearance, voice or other room settings.
                    if(parts==ScenePart.Selector){
                        bool needsPortrait=c.GetType().Name is "NBlitzScreen" or "NDreadScreen";
                        active&=!ArkSelector&&((parts&current)!=0||needsPortrait);
                    }else active&=parts==0?!UsesArkLayout(c):(parts&current)!=0;
                    if(lease.Active&&active&&((parts&differences)!=0||ReloadView(c,refreshed))){
                        // The engine can still deliver an old ProcessFrame delegate
                        // this tick. Never reactivate the object it captured.
                        lease.Clear();
                        hosts[c]=lease=new Lease(c);
                    }
                    if(lease.Active==active)continue;
                    if(!active){lease.Clear();continue;}
                    try{lease.Active=true;Style(lease);}
                    catch(Exception e){lease.Clear();GD.Print("UI56 ERROR "+c.GetType().Name+" "+e.Message);}
                }
            }
        }catch(Exception ex){GD.Print("UI56 ERROR tick "+ex.Message);next=Time.GetTicksMsec()+2000;}
    }
    sealed class Lease(Control node){
        public readonly Control Host=node;
        public bool Active;
        readonly List<Action> undo=new();
        public void Retain(Action restore)=>undo.Add(restore);
        public void Clear(){
            Active=false;
            for(int i=undo.Count-1;i>=0;i--){
                try{undo[i]();}
                catch(ObjectDisposedException){}
                catch(Exception e){GD.Print("UI56 ERROR restore "+Host.GetType().Name+" "+e.Message);}
            }
            undo.Clear();
        }
        public void Tint(CanvasItem? n,Color tone){
            if(n==null)return;
            var old=n.SelfModulate;n.SelfModulate=tone;
            Retain(()=>{if(GodotObject.IsInstanceValid(n)&&n.SelfModulate==tone)n.SelfModulate=old;});
        }
        public void ColorText(Control? ctrl,Color color){
            if(ctrl==null)return;
            var key=ctrl is RichTextLabel?"default_color":"font_color";
            bool had=ctrl.HasThemeColorOverride(key);
            Color old=ctrl.GetThemeColor(key);ctrl.AddThemeColorOverride(key,color);
            Retain(()=>{if(!GodotObject.IsInstanceValid(ctrl)||ctrl.GetThemeColor(key)!=color)return;
                if(had)ctrl.AddThemeColorOverride(key,old);else ctrl.RemoveThemeColorOverride(key);});
        }
        public Control? Layer(Control? target,Action<Control,Vector2> draw,bool replace=false,bool back=true,Control? hover=null)
        {
            if(target==null)return null;
            if(replace)Tint(target,new Color(1,1,1,0));
            var layer=new Control{Name="AstraMoonInk",MouseFilter=Control.MouseFilterEnum.Ignore,ShowBehindParent=back};
            target.AddChild(layer);layer.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
            layer.Draw+=()=>{if(Active&&layer.Size.X>0&&layer.Size.Y>0)draw(layer,layer.Size);};
            void Update(){if(GodotObject.IsInstanceValid(layer))layer.QueueRedraw();}
            if(hover!=null){hover.MouseEntered+=Update;hover.MouseExited+=Update;}
            Retain(()=>{
                if(hover!=null&&GodotObject.IsInstanceValid(hover)){hover.MouseEntered-=Update;hover.MouseExited-=Update;}
                if(GodotObject.IsInstanceValid(layer)&&!layer.IsQueuedForDeletion()){
                    layer.Visible=false;
                    // Keep the original skin slot name free until the deferred
                    // deletion. Parent-owned UI is never renamed here.
                    if(layer.IsInsideTree()&&GodotObject.IsInstanceValid(target)&&!target.IsQueuedForDeletion())
                        layer.Name="AstraRetired"+layer.GetInstanceId();
                    layer.QueueFree();
                }
            });
            return layer;
        }
    }
}
internal static partial class RoyalCardFrame{
    internal static void MoonRefresh(NCard card)=>Refresh(card);
    // Share the ordinary frame renderer's font discovery and two textures.
    // Do this once with the main menu while it is still behind the startup fade.
    // No NCard, models, previews or additional input nodes are created here.
    static bool ready;
    internal static void WarmMoonMaterials(){
        if(ready||!Enabled||!ResourceLoader.Exists(Folder+"starter.png"))return;
        ready=true;
        try{
            Initialize();
            if(!_failed){Texture("star");Texture("sun");}
        }catch(Exception ex){GD.Print("UI56 prewarm skipped: "+ex.Message);}
    }
}

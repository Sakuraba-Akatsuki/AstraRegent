using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Modding;

namespace AstraRegent;

[ModInitializer("Initialize")]
public static class ModEntry
{
    internal static readonly string ContentVersion = typeof(ModEntry).Assembly.GetName().Version!.ToString(3);
    private static bool _initialized;
    private static bool _loopHooked;
    private static Harmony? _harmony;
    private static ulong _nextPollMs;
    private static ulong _nextBridgeMs;
    private static int _bridgeAttempts;
    private static bool _hasScriptSetter;
    private static Callable _scriptSetter;

    public static void Initialize()
    {
        if (_initialized) return;
        _initialized = true;

        GD.Print($"[AstraRegent] Initializing Astra (星穹龙姬) Regent Skin Mod v{ContentVersion}...");
        AstraSettings.Load();

        try
        {
            RegentSkin.Bind();
            _harmony = new Harmony("com.astraregent.skin");
            _harmony.PatchAll(typeof(ModEntry).Assembly);
            VoiceSystem.Bind(_harmony);
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Harmony init notice: {ex.Message}");
        }

        // Optional settings hosts can initialize in either order. Only bind on the main thread.
        AstraSettings.Applied += ApplyModules;
        Callable.From(AttachToSceneTree).CallDeferred();
    }

    private static void AttachToSceneTree()
    {
        try
        {
            if (Engine.GetMainLoop() is not SceneTree tree || tree.Root == null)
            {
                Callable.From(AttachToSceneTree).CallDeferred();
                return;
            }

            if (!_loopHooked)
            {
                _loopHooked = true;
                _scriptSetter = Callable.From<string, Variant>(OnScriptSettingChanged);
                _hasScriptSetter = true;
                tree.ProcessFrame += OnProcessFrame;
                RegentSkin.Poll(tree,SyncSkin);
                MoonInterface.Attach(tree);
            VoiceSystem.Attach(tree);

                AstraBridgeLoader.TryLoadAll();
                ApplyModules(ModuleArea.All);
                _seen=Available();
                GD.Print("[AstraRegent] Standalone Regent replacement enabled.");
            }
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Main-thread attach error: {ex.Message}");
        }
    }

    private static void SyncSkin()=>ApplyModules(ModuleArea.All);

    private static void OnProcessFrame()
    {
        if (RegentSkin.Managed && Engine.GetMainLoop() is SceneTree live)
        {
            if (!RegentSkin.Poll(live,SyncSkin)) return;
            RegentSkin.SyncModel(live.Root);
        }
        ulong now = Time.GetTicksMsec();
        RunTextures.Poll(now);
        if (now >= _nextPollMs)
        {
            _nextPollMs = now + 220;
            if (Engine.GetMainLoop() is SceneTree tree) AstraUiTextures.RefreshHands(tree);
        }

        if (_bridgeAttempts < 10 && now >= _nextBridgeMs)
        {
            _nextBridgeMs = now + 1000;
            _bridgeAttempts++;
            AstraBridgeLoader.TryLoadAll();
            // A resource pack may have mounted after the core. Only bind
            // newly present resources; don't re-apply an unrelated skin.
            var present=Available();
            var added=present&~_seen;
            _seen=present;
            if(added!=0)ApplyModules(added);
        }
    }

    private static void OnScriptSettingChanged(string key, Variant value)
    {
        if(RegentSkin.Active)AstraSettings.SetFromScript(key, value);
    }

    static ModuleArea _seen;
    private static ModuleArea Available()=>
        (ModulePolicy.ArtPresent?ModuleArea.Art:0)|
        (ModulePolicy.ExtraIconsPresent?ModuleArea.Icons:0)|
        (ModulePolicy.TextPresent&&MegaCrit.Sts2.Core.Localization.LocManager.Instance!=null?ModuleArea.Text:0);

    private static void ApplyModules(ModuleArea areas)
    {
        if(!RegentSkin.Active)return;
        if (Engine.GetMainLoop() is not SceneTree tree || tree.Root == null) return;
        var root=tree.Root;
        void Update(ModuleArea target,Action task){
            if((areas&target)==0)return;
            try{task();}
            catch(Exception ex){GD.PrintErr($"[AstraRegent] Failed module {target}: {ex.Message}");}
        }
        Update(ModuleArea.Script,()=>{
            root.SetMeta("astra_regent_settings",AstraSettings.ToGodotDict());
            if(_hasScriptSetter)root.SetMeta("astra_regent_set_cb",_scriptSetter);
        });
        Update(ModuleArea.Icons,()=>AstraUiTextures.Refresh(root,true));
        Update(ModuleArea.Icons,()=>AstraRelicAndIconPatch.Refresh(root,true));
        Update(ModuleArea.Art,()=>AstraCardPortraitPatch.Refresh(root));
        Update(ModuleArea.Frames,AstraVisualAndTextSync.ApplyCardFrame);
        Update(ModuleArea.Text,AstraVisualAndTextSync.ApplyLocalization);
    }
}

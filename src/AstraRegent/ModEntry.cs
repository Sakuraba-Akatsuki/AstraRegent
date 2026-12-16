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

        GD.Print($"[AstraRegent] Initializing GPT-6.2 Astra (星穹龙姬) Regent Skin Mod v{ContentVersion}...");
        AstraSettings.Load();

        try
        {
            _harmony = new Harmony("com.astraregent.skin");
            _harmony.PatchAll(typeof(ModEntry).Assembly);
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Harmony init notice: {ex.Message}");
        }

        // Optional settings hosts can initialize in either order. Only bind on the main thread.
        AstraSettings.Changed += SyncAllNow;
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

                AstraBridgeLoader.TryLoadAll();
                SyncAllNow();
                GD.Print("[AstraRegent] Standalone Regent replacement enabled.");
            }
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Main-thread attach error: {ex.Message}");
        }
    }

    private static void OnProcessFrame()
    {
        ulong now = Time.GetTicksMsec();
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
            SyncAllNow();
        }
    }

    private static void OnScriptSettingChanged(string key, Variant value)
    {
        AstraSettings.SetFromScript(key, value);
    }

    private static void SyncAllNow()
    {
        try
        {
            if (Engine.GetMainLoop() is not SceneTree tree || tree.Root == null) return;
            var root = tree.Root;

            root.SetMeta("astra_regent_settings", AstraSettings.ToGodotDict());
            if (_hasScriptSetter)
                root.SetMeta("astra_regent_set_cb", _scriptSetter);

            AstraUiTextures.Refresh(root, true);
            AstraRelicAndIconPatch.Refresh(root, true);
            AstraCardPortraitPatch.Refresh(root);
            AstraVisualAndTextSync.ApplyCardFrame();
            AstraVisualAndTextSync.ApplyLocalization();
        }
        catch (Exception ex)
        {
            GD.PrintErr($"[AstraRegent] Sync error: {ex}");
        }
    }
}

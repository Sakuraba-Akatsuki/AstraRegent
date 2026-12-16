using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Assets;
using MegaCrit.Sts2.Core.Modding;

namespace AstraRegentIcons;

[ModInitializer(nameof(Initialize))]
public static class IconsEntry
{
    private const string Owner = "com.astraregent.icons";

    // Mod initializers run synchronously. Wait until the main assembly, if enabled,
    // has had its turn to install the same hooks with settings and skin support.
    public static void Initialize() => Callable.From(Attach).CallDeferred();

    private static void Attach()
    {
        var getSprite = AccessTools.Method(typeof(AtlasManager), nameof(AtlasManager.GetSprite));
        var hooks = Harmony.GetPatchInfo(getSprite);
        if (hooks?.Postfixes.Any(p => p.owner is "com.astraregent.skin" or Owner) == true) return;

        new Harmony(Owner).PatchAll(typeof(IconsEntry).Assembly);
        if (Engine.GetMainLoop() is SceneTree tree)
            AstraRelicAndIconPatch.Refresh(tree.Root, true);
        GD.Print("[AstraRegentIcons] Standalone icons active.");
    }
}

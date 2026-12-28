using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Modding;
namespace AstraRegentText;

// A managed skin can be dormant on the first menu, when the ordinary
// standalone translation pack would already have overlaid the base table.
[ModInitializer(nameof(Initialize))]
public static class ScopedNames
{
    private const string Folder="res://AstraRegentText/localization/zhs/";
    private static bool installed;
    public static void Initialize(){
        if(installed)return;
        var module=AppDomain.CurrentDomain.GetAssemblies().FirstOrDefault(a=>
            string.Equals(a.GetName().Name,"Gurio.SkinChanger",StringComparison.OrdinalIgnoreCase));
        var method=module?.GetType("STS2SkinChanger.Core.SkinService")?.GetMethod("GetSelectedRuntimeProvider",
            System.Reflection.BindingFlags.Public|System.Reflection.BindingFlags.NonPublic|System.Reflection.BindingFlags.Static,
            null,[typeof(string)],null);
        if(method==null)return;
        new Harmony("com.astraregent.local.textscope").Patch(
            AccessTools.Method(typeof(ModManager),nameof(ModManager.GetModdedLocTables)),
            postfix:new HarmonyMethod(typeof(ScopedNames),nameof(OnlyOnSelection)));
        installed=true;
        GD.Print("[AstraSkin] text pack selection filter ready");
    }
    private static void OnlyOnSelection(string language,string file,ref IEnumerable<string> __result){
        if(language!="zhs"||file is not ("characters.json" or "epochs.json"))return;
        if(!ModManager.Mods.Any(m=>m.manifest?.id=="AstraRegent"&&m.state==ModLoadState.Loaded))return;
        // The core merges just our keys from swap.json when selected. Keep
        // every other mod and the user's own localization overrides in order.
        __result=__result.Where(path=>!string.Equals(path,Folder+file,StringComparison.Ordinal));
    }
}

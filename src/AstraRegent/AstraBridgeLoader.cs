using Godot;
using System.Runtime.CompilerServices;

namespace AstraRegent;

/// <summary>Both menu hosts are optional. The game owns assembly loading.</summary>
public static class AstraBridgeLoader
{
    private static bool _baseReady, _ritsuReady;
    private static string? _lastBaseFailure, _lastRitsuFailure;

    public static void TryLoadAll()
    {
        if (_baseReady && _ritsuReady) return;
        var names = AppDomain.CurrentDomain.GetAssemblies()
            .Select(a => a.GetName().Name)
            .ToHashSet(StringComparer.OrdinalIgnoreCase);

        if (!_baseReady && names.Contains("BaseLib"))
            _baseReady = TryRegister("BaseLib", RegisterBase, ref _lastBaseFailure);
        if (!_ritsuReady && names.Contains("STS2-RitsuLib.Settings") && names.Contains("STS2-RitsuLib.Shared"))
            _ritsuReady = TryRegister("RitsuLib", RegisterRitsu, ref _lastRitsuFailure);
    }

    // Keep the optional type references out of the startup path when a host is absent.
    [MethodImpl(MethodImplOptions.NoInlining)]
    private static void RegisterBase() => BaseLibBridge.BaseLibSettingsBridge.Register();

    [MethodImpl(MethodImplOptions.NoInlining)]
    private static void RegisterRitsu() => RitsuBridge.RitsuSettingsBridge.Register();

    private static bool TryRegister(string name, Action register, ref string? failure)
    {
        try
        {
            register();
            GD.Print($"[AstraRegent] Settings registered with {name}.");
            return true;
        }
        catch (Exception ex)
        {
            string reason = ex.GetBaseException().Message;
            if (reason != failure)
                GD.PushWarning($"[AstraRegent] Optional settings unavailable ({name}): {reason}");
            failure = reason;
            return false;
        }
    }
}

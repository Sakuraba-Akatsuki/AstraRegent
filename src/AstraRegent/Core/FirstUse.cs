using System.Reflection;
using System.Runtime;
using System.Runtime.CompilerServices;

namespace AstraRegent;

// Once the menu is live, give the runtime a head start on this module’s own
// screen and effect code. Never call game functions or touch Godot on the worker.
internal static class FirstUse {
    static int started;
    static ulong due;
    internal static bool Pending=>started==0;
    internal static void Begin(ulong now) {
        if(due==0){due=now+1000;return;}
        if(now<due||Interlocked.Exchange(ref started,1)!=0)return;
        if(!RuntimeFeature.IsDynamicCodeCompiled||Environment.ProcessorCount<4)return;
        try{
            var thread=new Thread(Prime){IsBackground=true,Name="Astra managed warm-up",Priority=ThreadPriority.BelowNormal};
            thread.Start();
        }catch(Exception e){
            if(Environment.GetEnvironmentVariable("ASTRA_PERF")=="1")Console.WriteLine("PERF optional worker skipped "+e.Message);
        }
    }
    static void Prime(){
        var t=System.Diagnostics.Stopwatch.StartNew();
        int n=0;
        try{
            var begin=JitInfo.GetCompilationTime(true);
            foreach(var root in new[]{typeof(VoiceSystem),typeof(MeridianSlot),typeof(MeridianRig),
                typeof(MeridianStarlight),typeof(MeridianMotion),typeof(OutfitView),typeof(MoonInterface),
                typeof(RoyalCardFrame),typeof(AstraCombatBridge),typeof(AstraCardPortraitPatch),
                typeof(AstraRelicAndIconPatch),typeof(AstraKillShowPatch)}){
                Prepare(root,ref n);
            }
            if(Environment.GetEnvironmentVariable("ASTRA_PERF")=="1")
                Console.WriteLine($"PERF local JIT {n} elapsed={t.ElapsedMilliseconds} compile={(JitInfo.GetCompilationTime(true)-begin).TotalMilliseconds:F2}");
        }catch(Exception ex){
            if(Environment.GetEnvironmentVariable("ASTRA_PERF")=="1")Console.WriteLine("PERF local JIT fallback "+ex.GetType().Name);
        }
    }
    static void Prepare(Type type,ref int n){
        if(type.ContainsGenericParameters||type.IsEnum||type.IsInterface)return;
        const BindingFlags all=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.DeclaredOnly|BindingFlags.Static|BindingFlags.Instance;
        foreach(var m in type.GetMethods(all).Cast<MethodBase>().Concat(type.GetConstructors(BindingFlags.Instance|BindingFlags.NonPublic|BindingFlags.Public))){
            if(m.IsAbstract||m.ContainsGenericParameters||m.IsSpecialName&&!m.IsConstructor||
               (m.GetMethodImplementationFlags()&MethodImplAttributes.CodeTypeMask)!=MethodImplAttributes.IL)continue;
            try{RuntimeHelpers.PrepareMethod(m.MethodHandle);}
            catch(ArgumentException){continue;}
            if(++n%16==0)Thread.Sleep(3);
        }
        foreach(var child in type.GetNestedTypes(BindingFlags.Public|BindingFlags.NonPublic))Prepare(child,ref n);
    }
}

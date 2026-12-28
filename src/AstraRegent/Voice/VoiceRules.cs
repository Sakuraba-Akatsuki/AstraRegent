namespace AstraRegent;

// Deterministic given a clock, a roll and an already-resolved event. No game RNG.
internal enum VoiceKind { Daily, Short, Opening, Victory, Key, Touch, Intro, Reminder, Shake, Depart }
internal readonly record struct VoicePolicy(int Chance,int DailyGap,int Limit,bool Short,bool Idle) {
    internal static VoicePolicy For(int percent, bool shortSounds, bool idle) {
        var n=Math.Clamp(percent,0,100);
        // 30/55/85 are anchors. Between them the quiet budget increases gradually.
        int gap=n<=30?12000:n<=55?12000-240*(n-30):n<=85?6000-(n-55)*3500/30:2500;
        int cap=n<=30?3:n<=55?3+(n-30)*3/25:n<=85?6+(n-55)*4/30:10;
        return new(n,gap,cap,shortSounds,idle);
    }
}
internal sealed class VoiceRules {
    readonly HashSet<string> said=new(StringComparer.Ordinal);
    readonly Queue<long> daily=new();
    long earliest,shortAt;
    internal void Clear(){ daily.Clear();said.Clear();earliest=shortAt=0; }
    internal bool Used(string id)=>said.Contains(id);
    internal static bool Crossed(int before,int after,int max,int pct)=>
        max>0&&after>0&&(long)before*100>(long)max*pct&&(long)after*100<=(long)max*pct;
    internal static bool Heavy(int actual,int max)=>max>0&&(long)actual*5>=max;
    internal static bool Charged(VoiceKind k)=>k is VoiceKind.Daily or VoiceKind.Reminder;
    internal static bool Limited(VoiceKind k)=>Charged(k)||k is VoiceKind.Opening or VoiceKind.Victory;
    internal static bool Repeatable(VoiceKind k)=>k is VoiceKind.Short or VoiceKind.Touch or VoiceKind.Key;
    internal string? Denied(VoiceKind k,string id,long now,in VoicePolicy policy,int roll){
        if(k==VoiceKind.Short){
            if(!policy.Short)return "short-off";
            if(now<shortAt)return "short-8s";
        }
        if(k==VoiceKind.Reminder&&!policy.Idle)return "idle-off";
        if(!Repeatable(k)&&said.Contains(id))return "repeat";
        if(Charged(k)){
            while(daily.TryPeek(out var t)&&now-t>=60000)daily.Dequeue();
            if(now<earliest)return "gap";
            if(daily.Count>=policy.Limit)return "minute";
        }
        if(Limited(k)&&roll>=policy.Chance)return "chance";
        return null;
    }
    internal void Start(VoiceKind k,string id,long now,long end,in VoicePolicy policy){
        if(!Repeatable(k))said.Add(id);
        if(k==VoiceKind.Short)shortAt=now+8000;
        if(Charged(k)){daily.Enqueue(now);earliest=end+policy.DailyGap;}
    }
    internal void EndEarly(VoiceKind k,long now,in VoicePolicy policy){
        if(Charged(k))earliest=now+policy.DailyGap;
    }
}
internal sealed class VoiceSelectionState {
    internal bool FirstGreeting {get;private set;}=true;
    internal bool FirstDeparture {get;private set;}=true;
    internal int Wing {get;private set;}
    internal long LastWingEnd {get;private set;}=-1;
    internal bool Picked,Seen,Chess,IdleUsed;
    internal long LastAction;
    internal void ClearPage(long now){Picked=Seen=Chess=false;ResetWing();Moved(now);}
    internal void ResetWing(){Wing=0;LastWingEnd=-1;}
    internal void Moved(long now){LastAction=now;IdleUsed=false;}
    internal bool Greeting(){bool was=FirstGreeting;FirstGreeting=false;return was;}
    internal bool Depart(){bool was=FirstDeparture;FirstDeparture=false;return was;}
    internal bool Idle(long now)=>Picked&&!IdleUsed&&now-LastAction>=45000;
    internal string? WingCandidate(long now){
        if(LastWingEnd>=0&&now-LastWingEnd>12000)ResetWing();
        return Wing<6?"T0"+(Wing+1):null;
    }
    internal void WingPlayed(long end){if(Wing<6)Wing++;LastWingEnd=end;}
    internal static string Bank(int target,int reaction)=>reaction==7&&target!=2?"LN":target switch {
        0=>"LS",1=>"LH",2=>"T",3=>"LF",13=>"LT",4 or 5 or 6 or 8 or 9=>"LC",_=>""
    };
}

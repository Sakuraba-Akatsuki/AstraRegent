using Godot;
using System.Text;
namespace AstraRegent;

// Packed offline alignment of the selected WAVs. The stream clock, not the tap clock, drives the two mouth controls.
internal static partial class VoiceSystem {
    static Dictionary<string,byte[]>? traces;
    static byte[]? lips;
    static float outputLatency;
    static double sampledAt;
    static ulong lastSampleUs;
    static long releaseAt;
    static float lipOpen,lipRound;
    static string lipId="";
    static void LipBank(){
        if(traces!=null)return;
        traces=new(StringComparer.Ordinal);
        try{
            using var source=typeof(VoiceSystem).Assembly.GetManifestResourceStream("Astra.Mouth")!;
            using var r=new BinaryReader(source,Encoding.ASCII);
            if(new string(r.ReadChars(4))!="SPK1")throw new InvalidDataException("mouth version");
            int n=r.ReadUInt16();
            for(int i=0;i<n;i++){
                var id=new string(r.ReadChars(r.ReadByte()));
                int size=r.ReadInt32();
                var line=VoiceBank.Id(id);
                if(size is <2 or >2000||line==null||!line.Bank.StartsWith("select.",StringComparison.Ordinal)||
                   Math.Abs((size-1)*10-line.Duration)>11)throw new InvalidDataException(id);
                var b=r.ReadBytes(size*2);if(b.Length!=size*2)throw new EndOfStreamException();
                traces.Add(id,b);
            }
            if(source.Position!=source.Length)throw new InvalidDataException("mouth size");
            GD.Print($"[AstraVoice] lip curves={traces.Count}");
        }catch(Exception ex){Fault("mouth-load",ex);}
    }
    static void MouthBegin(VoiceLine line){
        lips=null;lipId="";sampledAt=0;lipOpen=lipRound=0;
        if(!line.Bank.StartsWith("select.",StringComparison.Ordinal))return;
        LipBank();
        lips=traces?.GetValueOrDefault(line.Id);
        if(lips==null){Trace("no viseme "+line.Id);return;}
        lipId=line.Id;lastSampleUs=Time.GetTicksUsec();
        // Device latency changes when the output device changes. Measure once per utterance.
        outputLatency=(float)Math.Clamp(AudioServer.GetOutputLatency(),0,.13);
    }
    static void MouthEnd(){
        if(lips!=null)releaseAt=Now+105;
        lips=null;lipId="";sampledAt=0;lipOpen=lipRound=0;
    }
    internal static void CheckDraw(Control layer,MeridianRig? rig){
        if(Diagnostic&&rig!=null)layer.SetMeta("speech_layers",rig.SpeechWeights);
    }
    internal static void PoseMouth(Control page,Control portrait,MeridianMotion pose){
        try{
            if(lips!=null&&saying!=null&&!currentBattle&&ReferenceEquals(page,picker)&&Live(player)&&player!.Playing){
                // Godot advances playback in mix blocks. Interpolate between mix ticks, keeping the rendered
                // head monotonic across the audio-thread boundary. Traces already anticipate by 22 ms.
                double play=player.GetPlaybackPosition();
                double since=Math.Clamp(AudioServer.GetTimeSinceLastMix(),0,.045);
                double head=Math.Max(0,play+since-outputLatency);
                // Advance continuously inside a mix block, with a bounded correction to the hardware clock.
                ulong us=Time.GetTicksUsec();
                double dt=(us-lastSampleUs)*.000001;
                lastSampleUs=us;
                double predicted=sampledAt+dt;
                double drift=head-predicted;
                double position=Math.Abs(drift)>.125||dt>.125
                    ?head:predicted+Math.Clamp(drift*.16,-dt*.22,dt*.22);
                sampledAt=Math.Max(sampledAt,position);
                double frame=Math.Min(lips.Length/2-1,sampledAt*100.0);
                int a=(int)frame,b=Math.Min(a+1,lips.Length/2-1);
                float f=(float)(frame-a);
                float level=fadeEnd>0?Math.Clamp((fadeEnd-Now)/90f,0,1):1;
                lipOpen=Mathf.Lerp(lips[2*a],lips[2*b],f)*level/255f;
                lipRound=Mathf.Lerp(lips[2*a+1],lips[2*b+1],f)*level/255f;
                pose.pose["ParamMouthOpenY"]=lipOpen;
                pose.pose["ParamMouthRound"]=lipRound;
                // Keep the ordinary smile from crossing the open lips.
                pose.pose["ParamSmile"]*=1-.86f*Mathf.SmoothStep(.05f,.35f,lipOpen);
            }else if(Now<releaseAt){
                pose.pose["ParamMouthOpenY"]=0;
                pose.pose["ParamMouthRound"]=0;
            }
            if(Diagnostic){
                portrait.SetMeta("speech_line",ReferenceEquals(page,picker)?lipId:"");
                portrait.SetMeta("speech_at",sampledAt);
                portrait.SetMeta("speech_open",pose.pose["ParamMouthOpenY"]);
                portrait.SetMeta("speech_round",pose.pose["ParamMouthRound"]);
            }
        }catch(Exception ex){Fault("mouth-pose",ex);}
    }
}

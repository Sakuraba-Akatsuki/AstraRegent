using Godot;
using System.Text;
namespace AstraRegent;

internal readonly record struct QwenDialogue(string? Code,float Time,bool Qwen,float Open,float Round);
internal static partial class VoiceSystem {
    sealed record CounterLine(int Duration,int From,int To,byte[] Lip);
    static readonly Lazy<Dictionary<string,CounterLine>> dialogueCurves=new(()=>{
        var curves=new Dictionary<string,CounterLine>(StringComparer.Ordinal);
        using var r=new BinaryReader(typeof(VoiceSystem).Assembly.GetManifestResourceStream("Qwen.Lips")!);
        if(Encoding.ASCII.GetString(r.ReadBytes(4))!="QL01"||r.ReadInt32()!=28)throw new InvalidDataException("Shop lips");
        for(int i=0;i<28;i++){
            string code=Encoding.ASCII.GetString(r.ReadBytes(2));
            int len=r.ReadInt32(),a=r.ReadInt32(),b=r.ReadInt32(),n=r.ReadInt32();
            if(a<0||b<=a||b>len||n<1||n>2048)throw new InvalidDataException("Shop range");
            curves.Add(code,new(len,a,b,r.ReadBytes(2*n)));
        }
        return curves;
    });
    // Read the running audio clock. Never advance a second dialogue timer or trigger speech from art.
    internal static QwenDialogue AtCounter(){
        if(saying is not {AtShop:true} l||shopVisit==null||!Live(player)||!player!.Playing||player.StreamPaused||Muted||
           !dialogueCurves.Value.TryGetValue(l.Code,out var tr)||l.Code[1]=='4')return default;
        double elapsed=(player.GetPlaybackPosition()+Math.Clamp(AudioServer.GetTimeSinceLastMix(),0,.045)-shopLatency)*1000;
        float ms=(float)Math.Clamp(elapsed,0,tr.Duration);
        bool turn=(l.Reply==null||ms<l.ReplyAt?l.Actor:l.Reply.Actor)=="千问"&&ms>=tr.From&&ms<tr.To;
        float sample=ms*.1f;
        int j=Math.Clamp((int)sample,0,tr.Lip.Length/2-2);
        float Read(int k)=>turn?Mathf.Lerp(tr.Lip[2*j+k],tr.Lip[2*j+k+2],Math.Clamp(sample-j,0,1))/255f:0;
        return new(l.Code,ms*.001f,turn,Read(0),Read(1));
    }
}

using System.Globalization;
using System.Text;
using Godot;

namespace AstraRegent;

internal static partial class VoiceBank
{
    static Stream? extraPack;
    static Dictionary<string,VoiceLine>? extras;
    static bool extraFailed;
    internal static VoiceLine? Extra(string id)
    {
        if(extraFailed)return null;
        if(extras!=null)return extras.GetValueOrDefault(id);
        try
        {
            var asm=typeof(VoiceBank).Assembly;
            extraPack=asm.GetManifestResourceStream("Astra.Extra.pack")!;
            using var stream=asm.GetManifestResourceStream("Astra.Extra.tsv")!;
            using var r=new StreamReader(stream,Encoding.UTF8);
            var entries=new Dictionary<string,VoiceLine>(StringComparer.Ordinal);
            var expected=new HashSet<string>{"FarewellD2","FarewellD5","FarewellD6","MoonDust"};
            foreach(var c in "DEFG")foreach(var stage in "1234")expected.Add($"QS{c}{stage}");
            long pos=0;
            while(r.ReadLine() is {} row)
            {
                var p=row.Split('\t');
                int N(int i)=>int.Parse(p[i],CultureInfo.InvariantCulture);
                if(p.Length!=9||!expected.Remove(p[0])||p.Any(string.IsNullOrWhiteSpace)||
                    p[2].Length!=2||N(7)!=pos||N(8)<40||N(5)<200||N(6)<100||N(6)>N(5))
                    throw new InvalidDataException("invalid voice entry");
                var kind=p[1];
                bool shop=kind=="shop";
                if(p[0]!=(kind switch {"shop"=>"QS"+p[2],"defeat"=>"Farewell"+p[2],"sound"=>"MoonDust",_=>""}))
                    throw new InvalidDataException("voice group");
                var line=new VoiceLine(p[0],shop?"counter."+p[2][1]:kind,p[2],shop?"千问":"Astra","",kind,p[3],N(5),N(6),N(7),N(8),p[4]) { ExtraClip=true };
                entries.Add(p[0],line);
                pos+=N(8);
            }
            if(expected.Count>0||pos!=extraPack.Length)throw new InvalidDataException("extra clip bank length");
            extras=entries;
            return extras.GetValueOrDefault(id);
        }
        catch(Exception e)
        {
            extraFailed=true;extraPack?.Dispose();extraPack=null;
            GD.Print("[AstraVoice] Extra clips unavailable: "+e.Message);
            return null;
        }
    }
}

// Reserve only when a clip can start. Sidelined or expired requests do not consume a turn.
internal sealed class VoiceCycle(int size)
{
    readonly int full=(1<<size)-1;
    internal int Remaining {get;private set;}
    internal int Last {get;private set;}=-1;
    internal void Reset(){Remaining=0;Last=-1;}
    internal int Pick(System.Random random)
    {
        int mask=Remaining==0?full:Remaining;
        if(mask==full&&Last>=0)mask&=~(1<<Last);
        int result=-1,seen=0;
        for(int i=0;i<size;i++)
            if((mask&(1<<i))!=0&&random.Next(++seen)==0)result=i;
        return result;
    }
    internal void Commit(int index)
    {
        Remaining=(Remaining==0?full:Remaining)&~(1<<index);
        Last=index;
    }
    internal void Restore(int mask,int last)
    {
        if((mask&~full)!=0||last<0||last>=size||(mask&(1<<last))!=0)return;
        Remaining=mask;Last=last;
    }
}

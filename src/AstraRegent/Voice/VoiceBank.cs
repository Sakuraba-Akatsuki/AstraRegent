using System.Globalization;
using System.Text;
using Godot;
namespace AstraRegent;

internal sealed record VoiceLine(string Id,string Bank,string Code,string Actor,string Move,string Scene,string Caption,
    int Duration,int Speech,int Offset,int Count,string English){
    internal int ReplyAt {get;init;}
    internal VoiceLine? Reply {get;init;}
    internal bool ExtraClip {get;init;}
    internal bool AtShop=>Scene=="shop";
}
internal static partial class VoiceBank {
    static readonly Dictionary<string,VoiceLine> all=new(StringComparer.Ordinal);
    static readonly Dictionary<string,List<VoiceLine>> groups=new(StringComparer.Ordinal);
    static readonly Dictionary<string,VoiceLine> cards=new(StringComparer.Ordinal);
    static readonly Dictionary<string,List<VoiceLine>> encounters=new(StringComparer.Ordinal);
    static readonly Dictionary<string,AudioStreamOggVorbis> cache=new(StringComparer.Ordinal);
    static readonly Queue<string> order=new();
    static Stream? bank;
    static bool ready,failed;
    internal static bool Load(){
        if(ready||failed)return ready;
        try{
            var asm=typeof(VoiceBank).Assembly;
            bank=asm.GetManifestResourceStream("Astra.VoiceBank")??throw new InvalidDataException("voice resources");
            using var stream=asm.GetManifestResourceStream("Astra.VoiceIndex")!;
            using var reader=new StreamReader(stream,Encoding.UTF8);
            while(reader.ReadLine() is {} row){
                var p=row.Split('\t');
                int Int(int ix)=>int.Parse(p[ix],CultureInfo.InvariantCulture);
                if(p.Length!=12||string.IsNullOrWhiteSpace(p[6])||string.IsNullOrWhiteSpace(p[11]))throw new InvalidDataException("subtitle pair "+p[0]);
                var l=new VoiceLine(p[0],p[1],p[2],p[3],p[4],p[5],p[6],Int(7),Int(8),Int(9),Int(10),p[11]);
                if(l.Count<8||l.Offset<0||l.Offset+l.Count>bank.Length)throw new InvalidDataException(l.Id);
                all.Add(l.Id,l);
                if(!groups.TryGetValue(l.Bank,out var list))groups.Add(l.Bank,list=new());
                list.Add(l);
                if(l.Bank is "card" or "card.void" or "hand")cards.Add(l.Bank+"/"+l.Code,l);
                else if(l.Code.Length>0)foreach(var enc in l.Code.Split('|')){
                    if(!encounters.TryGetValue(enc,out var pool))encounters.Add(enc,pool=new());
                    pool.Add(l);
                }
            }
            ready=all.Count>0;
            GD.Print($"[AstraVoice] ready lines={all.Count} cards={cards.Count} encounters={encounters.Count}");
        }catch(Exception e){
            failed=true;GD.PrintErr("[AstraVoice] unavailable: "+e.Message);
        }
        return ready;
    }
    internal static VoiceLine? Id(string id)=>Load()?all.GetValueOrDefault(id):null;
    internal static List<VoiceLine>? Group(string id)=>Load()?groups.GetValueOrDefault(id):null;
    internal static VoiceLine? Card(string kind,string code)=>Load()?cards.GetValueOrDefault(kind+"/"+code):null;
    internal static List<VoiceLine>? Encounter(string code)=>Load()?encounters.GetValueOrDefault(code):null;

    // Retain a bounded number of decoded stream objects; the bank stays seekable in the assembly.
    internal static AudioStreamOggVorbis Audio(VoiceLine l){
        if(cache.TryGetValue(l.Id,out var a)&&GodotObject.IsInstanceValid(a))return a;
        var source=l.ExtraClip?extraPack!:l.AtShop?shopPack!:bank!;
        var bytes=new byte[l.Count];source.Position=l.Offset;
        source.ReadExactly(bytes);
        var stream=AudioStreamOggVorbis.LoadFromBuffer(bytes);
        if(stream==null)throw new InvalidDataException(l.Id);
        stream.Loop=false;
        if(cache.Count>=24&&order.TryDequeue(out var key))cache.Remove(key);
        cache[l.Id]=stream;order.Enqueue(l.Id);
        return stream;
    }
    internal static void Shutdown(){
        extraPack?.Dispose();extraPack=null;extras=null;extraFailed=false;
        shopPack?.Dispose();shopPack=null;shopLines=null;shopFailed=false;
        bank?.Dispose();bank=null;all.Clear();groups.Clear();cards.Clear();encounters.Clear();
        cache.Clear();order.Clear();ready=false;failed=false;
    }
}

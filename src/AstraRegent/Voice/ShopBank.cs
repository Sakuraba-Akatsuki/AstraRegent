using System.Globalization;
using System.Text;
using Godot;

namespace AstraRegent;

internal static partial class VoiceBank {
    static Stream? shopPack;
    static Dictionary<string,VoiceLine>? shopLines;
    static bool shopFailed;
    internal static bool ShopReady(){
        if(shopLines!=null||shopFailed)return shopLines!=null;
        try{
            var asm=typeof(VoiceBank).Assembly;
            shopPack=asm.GetManifestResourceStream("Astra.MerchantClips")!;
            using var reader=new StreamReader(asm.GetManifestResourceStream("Astra.MerchantIndex")!,Encoding.UTF8);
            var set=new Dictionary<string,VoiceLine>(StringComparer.Ordinal);
            long next=0;
            while(reader.ReadLine() is {} row){
                string[] p=row.Split('\t');
                int N(int k)=>int.Parse(p[k],CultureInfo.InvariantCulture);
                if(p.Length!=11||p[0].Length!=2||p[0][0] is <'A' or >'C'||p[0][1] is <'1' or >'4'||
                    N(1)!=next||N(2)<32||N(4)<100||N(4)>=N(3)||p[5]==p[8]||p.Any(string.IsNullOrWhiteSpace))
                    throw new InvalidDataException("shop record");
                next+=N(2);
                var key="QS"+p[0];var pool="shop."+p[0][1];
                VoiceLine Part(int i)=>new(key,pool,p[0],p[i],"","shop",p[i+1],N(3),N(3),N(1),N(2),p[i+2]);
                set.Add(p[0],Part(5) with {ReplyAt=N(4),Reply=Part(8)});
            }
            if(next!=shopPack.Length||set.Count!=12)throw new InvalidDataException("shop size");
            shopLines=set;
            GD.Print("[AstraVoice] merchant pairs=12");
            return true;
        }catch(Exception e){
            shopPack?.Dispose();shopPack=null;shopFailed=true;
            GD.Print("[AstraVoice] merchant unavailable: "+e.Message);return false;
        }
    }
    internal static VoiceLine? Shop(string code)=>ShopReady()?shopLines!.GetValueOrDefault(code):null;
}

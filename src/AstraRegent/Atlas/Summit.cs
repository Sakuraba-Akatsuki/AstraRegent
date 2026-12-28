using Godot;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Nodes.Screens.Map;
using MegaCrit.Sts2.Core.Runs;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class Chart
    {
        // Read the same encounter that owns the point, including an optional
        // second boss. No assets, registration, boss choices or callbacks move.
        static readonly System.Reflection.FieldInfo? encounterInfo=typeof(NBossMapPoint).GetField("_bossEncounter",
            System.Reflection.BindingFlags.NonPublic|System.Reflection.BindingFlags.Instance);
        readonly Dictionary<TextureRect,(Texture2D source,ShaderMaterial paint)> portraits=new();
        static string SummitName(NodeStar n,IRunState state){
            try{
                var boss=encounterInfo?.GetValue(n.View) as EncounterModel;
                boss??=n.Model==state.Map.SecondBossMapPoint?state.Act.SecondBossEncounter:
                    n.Model==state.Map.BossMapPoint?state.Act.BossEncounter:null;
                return boss?.Title.GetFormattedText().Trim()??"";
            }catch(Exception){return "";}
        }
        void FitBoss(NodeStar n,IRunState state){
            n.Title=SummitName(n,state);
            var face=n.View.GetNodeOrNull<TextureRect>("SpriteContainer/PlaceholderImage");
            var basecoat=face?.GetNodeOrNull<TextureRect>("PlaceholderOutline");
            // Live Spine and custom material owners keep their own animation.
            // Change only the material on each stock instance. In particular,
            // never alter the color fields used for native hover or travel.
            if(face==null||basecoat==null||!face.Visible||face.Material!=null||basecoat.Material!=null||
                face.Texture?.ResourcePath.StartsWith("res://images/map/placeholder/",StringComparison.Ordinal)!=true||
                basecoat.Texture?.ResourcePath.StartsWith("res://images/map/placeholder/",StringComparison.Ordinal)!=true)return;
            try{
                var shader=Program("Summit");
                using var check=shader.GetShaderUniformList(false);
                if(check.Count<3)return;
                foreach(var part in new[]{face,basecoat}){
                    var ink=new ShaderMaterial{Shader=shader};
                    ink.SetShaderParameter("backing",part==basecoat);
                    ink.SetShaderParameter("chapter",Math.Min(2,state.CurrentActIndex));
                    ink.SetShaderParameter("focus",0f);
                    portraits.Add(part,(part.Texture,ink));part.Material=ink;
                }
            }catch(Exception ex){GD.Print("UI56 boss fallback "+ex.Message);}
        }
        void ClearBoss(){
            foreach(var (rect,entry) in portraits){
                if(GodotObject.IsInstanceValid(rect)&&rect.Material==entry.paint)rect.Material=null;
                entry.paint.Dispose();
            }
            portraits.Clear();
        }
        void BossFocus(){
            foreach(var (rect,entry) in portraits){
                if(!Live(rect)||rect.Material!=entry.paint)continue;
                if(rect.Texture!=entry.source){rect.Material=null;continue;}
                bool lit=focus?.View is NBossMapPoint boss&&boss.IsAncestorOf(rect);
                entry.paint.SetShaderParameter("focus",lit?1f:0f);
            }
        }
        void Summit(Control c,NodeStar n,bool hot){
            var at=n.At;
            float r=n.Radius;
            // The eclipse is open at its poles. Broad coloured light falls
            // away into the sky instead of filling the silhouette with paper.
            var rust=Col("fa9784");var white=Col("ffedd8");
            var dawn=index switch{0=>Col("bb5571"),1=>Col("b064bd"),_=>Col("d6625f")};
            Light(c,at,r*2.00f,Col("060718"),.96f);
            Light(c,at,r*1.72f,dawn,hot?.81f:.60f);
            Light(c,at,r*1.27f,Col("130d29"),.92f);
            foreach(int side in new[]{1,-1}){
                float a=side==1?0:Mathf.Pi;
                for(int j=-9;j<9;j++){
                    float u=j*.130f;
                    float fade=1-MathF.Pow(Math.Abs((j+.5f)/9f),2.8f);
                    c.DrawArc(at,r+19,a+u,a+u+.131f,8,Alpha(dawn,.30f*fade),12.8f,true);
                    c.DrawArc(at,r+19,a+u,a+u+.131f,8,Alpha(rust,.91f*fade),3.9f,true);
                    c.DrawArc(at,r+18,a+u,a+u+.131f,8,Alpha(white,.78f*fade),1.4f,true);
                }
                var jewel=at+new Vector2(side*(r+24),0);
                var trail=at+new Vector2(side*(r+87),0);
                c.DrawLine(jewel,trail,Alpha(rust,.7f),1.6f,true);
                c.DrawArc(at,r+26,a-.36f,a+.36f,24,Alpha(rust,.82f),1.6f,true);
                Light(c,jewel,50,dawn,.67f);
                c.DrawColoredPolygon([jewel+new Vector2(-9,0),jewel+new Vector2(0,-18),jewel+new Vector2(9,0),jewel+new Vector2(0,18)],rust);
                c.DrawColoredPolygon([jewel+new Vector2(-5,0),jewel+new Vector2(0,-11),jewel+new Vector2(5,0),jewel+new Vector2(0,11)],Col("5f233f"));
                c.DrawCircle(jewel,3.2f,white,true,-1,true);
            }
            string caption=Zh?(TraditionalText?"首  領":"首  领"):"B O S S";
            var center=at-new Vector2(0,251);
            // The first endpoint of a double-boss map has an outgoing
            // vertical route. Keep its caption to one side of the route.
            if(n.Links.Length!=0)center=at+new Vector2(at.X>960?-463:463,-32);
            float width=n.Links.Length==0?628:344;
            Contact(c,center+MapOrigin,new(width*.62f,95),0,Col("0b0a21dc"));
            c.DrawSetTransform(MapOrigin);
            var spot=center-new Vector2(0,32);
            float gap=Zh?55:69;
            foreach(int side in new[]{-1,1}){
                var u=Vector2.Right*side;
                c.DrawLine(spot+u*gap,spot+u*(gap+82),Alpha(rust,.70f),1.45f,true);
                c.DrawCircle(spot+u*gap,3.7f,rust,true,-1,true);
            }
            Print(c,spot,caption,27,194,Col("ffb299"),!Zh);
            if(n.Title.Length!=0)Print(c,center+new Vector2(0,17),n.Title,43,width,hot?Col("ffead1"):Col("fff7ef"),!Zh);
            if(n==current)BrushLoop(c,at,200,.93f);
        }
    }
}

using Godot;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Nodes.Rewards;
using MegaCrit.Sts2.Core.Nodes.Screens.TreasureRoomRelic;
using MegaCrit.Sts2.Core.Rewards;

namespace AstraRegent;

internal static partial class MoonInterface
{
    // The native row icon can be a direct TextureRect or a nested control
    // such as Icon/Potion/Container/Image. Prefer the model's full-size art.
    static class ChestPreview
    {
        internal static bool Fits(Control owner)=>owner.Size.X>=1520&&owner.Size.Y>=750;
        static Texture2D? TryTexture(Func<Texture2D?> read){
            try{
                var t=read();
                if(t!=null&&GodotObject.IsInstanceValid(t)&&t.GetWidth()>1&&t.GetHeight()>1&&
                    !t.ResourcePath.Contains("missing",StringComparison.OrdinalIgnoreCase))return t;
            }catch(Exception){ /* A content pack may only supply the small image. */ }
            return null;
        }
        static Texture2D? RelicArt(RelicModel m)=>TryTexture(()=>m.BigIcon)??TryTexture(()=>m.Icon);
        static Texture2D? Small(Control? icon){
            if(icon==null)return null;
            var potion=icon.GetNodeOrNull<TextureRect>("Potion/Container/Image");
            if(potion!=null&&TryTexture(()=>potion.Texture) is {} pic)return pic;
            foreach(var child in icon.GetChildren().OfType<TextureRect>())
                if(child.Visible&&TryTexture(()=>child.Texture) is {} t)return t;
            return null;
        }
        internal sealed class Picture{
            internal string Caption="";
            internal int Symbol=-1;
            internal Texture2D? Art;
            internal static Picture ForRow(Control row,string name){
                var pic=new Picture{Caption=name};
                var reward=(row as NRewardButton)?.Reward;
                switch(reward){
                    case GoldReward:pic.Symbol=6;return pic;
                    case CardReward:pic.Symbol=4;return pic;
                    case RelicReward gift when gift.Relic is {} relic:
                        pic.Art=RelicArt(relic);
                        break;
                    case PotionReward bottle when bottle.Potion is {} potion:
                        pic.Art=TryTexture(()=>potion.LargeImage)??TryTexture(()=>potion.Image);
                        break;
                }
                pic.Art??=Small(row.GetNodeOrNull<Control>("Icon"));
                var id=pic.Art?.ResourcePath??"";
                if(id.EndsWith("/reward_icon_money.png")||id.EndsWith("/top_bar_gold.tres"))pic.Symbol=6;
                else if(id.EndsWith("/reward_icon_card.png"))pic.Symbol=4;
                return pic;
            }
            internal void Draw(Control c,Vector2 size,float t,float start,float opacity=1){
                float reveal=Soft?1:Mathf.Clamp((t-start)*6.5f,0,1);
                var p=new Vector2(size.X*.5f-400,522+8*(1-reveal)-(Soft?0:MathF.Sin(t*1.67f)*3));
                float r=88+11*reveal;
                var tone=Alpha(Colors.White,opacity);
                Light(c,p,244,Col("9c80d0"),.22f*opacity);
                Ellipse(c,p+new Vector2(0,129),new(126,18),0,Alpha(Col("a397cd"),.44f*opacity),1.5f);
                if(Symbol>=0)Tool(c,Symbol,p,r,tone);
                else if(Art!=null&&GodotObject.IsInstanceValid(Art)){
                    var extent=Art.GetSize();
                    var wh=extent*(1.76f*r/Math.Max(1,Math.Max(extent.X,extent.Y)));
                    c.DrawTextureRect(Art,new Rect2(p-wh*.5f,wh),false,tone);
                }else Charm(c,4,p,r,tone);
                if(Caption.Length is >0 and <50&&!Caption.Contains('\n'))
                    Print(c,new(p.X,720),Caption,32,300,Alpha(Linen,opacity),!Zh);
            }
        }
        internal static void Rule(Control c,Vector2 s){
            float x=s.X*.5f-28;
            Line(c,x,408,x,764,Col("d8c59458"),1.5f);
            Rivet(c,new(x,404),4,Trim);
            Rivet(c,new(x,768),4,Trim);
        }
        // A solo pick still uses the room's real holder. Multi-seat layouts
        // and empty chests keep their native navigation and voting geometry.
        internal sealed class Solo(Lease owner,NTreasureRoomRelicCollection collection)
        {
            NTreasureRoomRelicHolder? holder;
            Vector2 oldPos,oldScale,placed,scaled;
            Color oldTint;
            Rect2 hit;
            Picture? picture;
            string? id;
            int ownedBefore;
            float start;
            int Owned()=>LocalHero()?.Relics.Count(r=>r.Id.Entry==id)??0;
            internal static Solo? Watch(Lease owner,Control group){
                if(tree is not {} clock||run?.Players.Count!=1||group is not NTreasureRoomRelicCollection collection||
                   !Fits(owner.Host))return null;
                var solo=new Solo(owner,collection);
                clock.ProcessFrame+=solo.Tick;
                owner.Retain(()=>{clock.ProcessFrame-=solo.Tick;solo.Restore();});
                return solo;
            }
            void Restore(){
                if(holder is not {} h||!GodotObject.IsInstanceValid(h))return;
                if(h.Modulate==Colors.Transparent)h.Modulate=oldTint;
                if(h.Scale.IsEqualApprox(scaled))h.Scale=oldScale;
                if(h.Position.IsEqualApprox(placed))h.Position=oldPos;
            }
            void Tick(){
                if(!owner.Active||!Live(owner.Host)||!Live(collection)||!collection.IsVisibleInTree())return;
                if(holder==null){
                    if(collection.HoldersInUse is not {Count:1} options)return;
                    var target=options[0];
                    if(!Live(target)||!target.IsVisibleInTree()||target.Relic?.Model is not {} m)return;
                    picture=new Picture{Caption=m.Title.GetFormattedText(),Art=RelicArt(m)};
                    holder=target;id=m.Id.Entry;ownedBefore=Owned();start=Clock;
                    oldPos=target.Position;oldScale=target.Scale;oldTint=target.Modulate;
                }
                if(!Live(holder)||holder.GetParent() is not Control parent||holder.Size.X<1||holder.Size.Y<1)return;
                hit=new Rect2(owner.Host.Size.X*.5f+120,479,402,86);
                scaled=hit.Size/holder.Size;
                placed=ToLocal(parent,owner.Host,hit.Position)+(scaled-Vector2.One)*holder.PivotOffset;
                if(!holder.Scale.IsEqualApprox(scaled))holder.Scale=scaled;
                if(!holder.Position.IsEqualApprox(placed))holder.Position=placed;
                if(holder.Modulate!=Colors.Transparent)holder.Modulate=Colors.Transparent;
            }
            internal void Paint(Control c,Vector2 size,float t,float opacity){
                if(picture==null||hit.Size.X<1)return;
                var active=Live(holder)&&holder!.IsVisibleInTree()&&collection.IsVisibleInTree();
                var hot=active&&AtInk(holder);
                bool picked=!active&&Owned()>ownedBefore;
                Rule(c,size);
                picture.Draw(c,size,t,start,active?opacity:opacity*.49f);
                Row(c,hit,hot);
                var center=hit.GetCenter();
                var offset=hit.Position.X+49;
                if(picture.Art!=null&&GodotObject.IsInstanceValid(picture.Art)){
                    var wh=picture.Art.GetSize();
                    wh*=54f/Math.Max(1,Math.Max(wh.X,wh.Y));
                    c.DrawTextureRect(picture.Art,new Rect2(new Vector2(offset,center.Y)-wh*.5f,wh),false,
                        Alpha(Colors.White,active?opacity:opacity*.45f));
                }
                string label=active?picture.Caption:picked?
                    (Zh?(TraditionalText?"已領取":"已领取"):"Taken"):(Zh?(TraditionalText?"已跳過":"已跳过"):"Skipped");
                Print(c,new(hit.Position.X+83,center.Y),label,29,270,Alpha(active&&hot?Gold:Linen,opacity),!Zh,HorizontalAlignment.Left);
            }
        }
        internal static void Row(Control c,Rect2 slot,bool selected){
            Rail(c,new Rect2(slot.Position+new Vector2(1,3),slot.Size-new Vector2(2,6)),selected?Col("384560"):Col("172341fa"),selected?Trim:Col("8ca0c264"),12);
            if(!selected)return;
            var y=slot.GetCenter().Y;var x=slot.End.X;
            c.DrawPolyline(new[]{new Vector2(x-35,y-7),new Vector2(x-27,y),new Vector2(x-35,y+7)},Linen,2.5f,true);
        }
    }
}

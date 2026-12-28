using Godot;
using MegaCrit.Sts2.Core.Rooms;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static bool OnShore()=>run?.CurrentRoom!=null&&run.CurrentRoom is not CombatRoom;
    static void ConfirmChange(Lease skin){
        var slot=skin.Host;
        if(slot.GetNodeOrNull<TextureRect>("Image") is not {} face
           ||face.GetNodeOrNull<TextureRect>("Icon") is not {} icon
           ||face.Texture?.ResourcePath.EndsWith("/confirm_button.tres")!=true
           ||icon.Texture?.ResourcePath.EndsWith("/confirm_button_tick.tres")!=true)return;
        ClearPrint(skin,face,icon,slot.GetNodeOrNull<TextureRect>("Shadow"),slot.GetNodeOrNull<TextureRect>("Outline"));
        skin.Layer(face,(c,s)=>{
            var p=s*.5f;
            bool hot=AtInk(slot);
            Rail(c,new Rect2(p-new Vector2(83,35),new(180,70)),hot?Col("345a64"):Col("162c43f8"),hot?Linen:Trim,15);
            var tick=p-new Vector2(48,0);
            c.DrawPolyline(new[]{tick+new Vector2(-9,0),tick+new Vector2(-3,8),tick+new Vector2(10,-8)},Trim,3,true);
            Print(c,p+new Vector2(18,0),TraditionalText?"確認":Zh?"确认":"Confirm",25,101,Linen,!Zh);
        },false,false,slot);
    }
    static void AmendDeck(Lease skin){
        var root=skin.Host;
        if(root.GetNodeOrNull<Control>("CardGrid")==null)return;
        // No changes to how the selected models, card text or upgrade previews
        // are computed. Only repaint the space around the native card objects.
        Library(skin,true);
        bool removal=run?.CurrentRoom?.RoomType==RoomType.Shop;
        var text=removal?(Zh?"移除卡牌":"Card removal"):(TraditionalText?"選擇卡牌":Zh?"选择卡牌":"Choose a card");
        skin.Layer(root,(c,s)=>{
            var p=new Vector2(s.X/2,124);
            Light(c,p,221,Sounding,.78f);
            Print(c,p,text,30,391,Linen,!Zh);
            Line(c,p.X-175,124,p.X-110,124,Trim);
            Line(c,p.X+110,124,p.X+175,124,Trim);
        });
        var preview=root.GetNodeOrNull<Control>("PreviewContainer");
        if(preview?.GetNodeOrNull<Control>("Background") is not {} veil)return;
        skin.Layer(veil,(c,s)=>{
            Plate(c,s,"archive",Col("aab0c8"),77);
            ShadeEnd(c,new(0,0,s.X,266),Col("061028ae"));
            var mid=s*.5f;
            Print(c,new(mid.X,218),text,40,504,Linen,!Zh);
            Keel(c,new(mid.X,263),130,Trim);
        },true);
    }
}

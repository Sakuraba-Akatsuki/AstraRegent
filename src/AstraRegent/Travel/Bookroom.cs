using Godot;
namespace AstraRegent;
internal static partial class MoonInterface
{
    static void Library(Lease skin,bool deck){
        var scene=skin.Layer(skin.Host,(c,s)=>{
            Plate(c,s,"archive",deck?Col("909bb9"):Colors.White,72);
            if(deck)c.DrawRect(new Rect2(Vector2.Zero,s),Col("0b10285b"));
            else ShadeEnd(c,new(0,0,s.X,262),Col("08133252"));
        });
        if(!Soft)Animated(skin,scene,(c,s,t)=>{
            var lantern=new Vector2(s.X*.169f,72+(s.Y-72)*.286f);
            Light(c,lantern,116,Col("ffbe7c"),.11f+.093f*Wave(t*2.5f+.45f*MathF.Sin(3*t)));
        },false,16);
    }
    static void Banner(Lease skin){
        var n=skin.Host;
        var label=n.GetNodeOrNull<Control>("Label");
        skin.ColorText(label,Linen);
        skin.Layer(n,(c,s)=>{
            Vector2 p=label!=null&&Live(label)?ToLocal(c,label,label.Size*.5f):s*.5f;
            var radius=Math.Min(288,s.X*.435f);
            Light(c,p,318,Sounding,.72f);
            Keel(c,p+new Vector2(0,50),Math.Min(180,radius),Trim);
        },true);
    }
    static void CardAlternative(Lease skin){
        var row=skin.Host;
        if(!InsideCabin(row)||row.GetNodeOrNull<TextureRect>("Image") is not {} bg
           ||bg.Texture?.ResourcePath.EndsWith("/reward_skip_button.png")!=true)return;
        ClearPrint(skin,bg);
        skin.Layer(bg,(c,s)=>{
            bool lit=AtInk(row);
            Rail(c,new Rect2(15,5,s.X-30,s.Y-10),lit?Col("325064"):Col("0c1936ed"),lit?Linen:Trim,13);
            foreach(float x in new[]{41f,s.X-41})Rivet(c,new(x,s.Y*.5f),3,lit?Linen:Trim);
        },false,true,row);
        skin.ColorText(row.GetNodeOrNull<Control>("Label"),Linen);
    }
    static void CardsOffered(Lease skin){
        Library(skin,false);
        var root=skin.Host;
        var row=root.GetNodeOrNull<Control>("UI/CardRow");
        if(row==null)return;
        Animated(skin,root,(c,s,t)=>{
            if(!Live(row)||!row.IsVisibleInTree())return;
            foreach(var node in row.GetChildren()){
                if(node is not Control holder||!Live(holder)||!holder.IsVisibleInTree())continue;
                var hit=holder.GetNodeOrNull<Control>("Hitbox");if(!Live(hit))continue;
                var center=ToLocal(c,hit!,hit!.Size*.5f);
                if(center.X<0||center.X>s.X)continue;
                bool selected=AtInk(hit)||AtInk(holder);
                var p=new Vector2(center.X,Math.Min(center.Y+219,s.Y-104));
                var hue=selected?Trim:Pewter;
                float r=Mathf.Clamp(hit.Size.X*.45f,65,121);
                // The bloom is underneath the card. Nothing crosses its art,
                // cost corner or the tooltip drawn by the original holder.
                Light(c,p,selected?144:100,hue,selected?.38f:.11f);
                Ellipse(c,p,new(r,15),0,Alpha(hue,selected?.90f:.45f),selected?2.2f:1.25f);
                if(!selected)continue;
                var pin=p+new Vector2(0,25+(Soft?0:3*Wave(t*4)));
                c.DrawColoredPolygon(new[]{pin+new Vector2(-10,9),pin+new Vector2(0,-3),pin+new Vector2(10,9)},Linen);
                Ellipse(c,p,new(r+11,21),0,Alpha(Trim,.54f),1.5f,.1f,Mathf.Pi-.1f);
            }
        },true,24);
    }
    static void BookIndex(Lease skin,bool tab){
        var root=skin.Host;
        if(!tab){
            skin.Layer(root.GetNodeOrNull<Control>("ScrollContainer/SortingOptions/SortingBg"),(c,s)=>{
                Rail(c,new Rect2(Vector2.Zero,s),Col("101b31e6"),Col("b895688f"),14);
                foreach(var side in new[]{26f,s.X-26f})Rivet(c,new(side,s.Y*.5f),4,Trim);
            },true);
            return;
        }
        skin.Layer(root.GetNodeOrNull<Control>("ButtonImage"),(c,s)=>{
            bool lit=AtInk(root);
            if(lit){
                ShadeEnd(c,new Rect2(0,0,s.X,s.Y),Col("61769e75"),false);
                Line(c,0,s.Y,s.X,s.Y,Trim,2f);
            }
            Line(c,s.X+13,7,s.X+13,s.Y-7,Col("dac09764"));
        },true,true,root);
    }
    static void PauseChoice(Lease skin){
        var row=skin.Host;
        skin.Layer(row.GetNodeOrNull<Control>("ButtonImage"),(c,s)=>{
            bool lit=AtInk(row);
            Rail(c,new Rect2(0,1,s.X,s.Y-2),lit?Col("2e4261"):Col("111e39bb"),lit?Trim:Col("b198744d"),12);
            if(lit)Rivet(c,new(25,s.Y*.5f),4,Trim);
        },true,true,row);
    }
    static void Moored(Lease skin){
        var root=skin.Host;
        skin.Layer(root,(c,s)=>{
            Plate(c,s,"voyage",Col("81879f"));
            var mid=s*.5f;
            Rail(c,new Rect2(mid-new Vector2(250,292),new(500,563)),Col("0b1932ec"),Alpha(Trim,.85f),22,true);
            Keel(c,mid-new Vector2(0,143),126,Trim);
        });
        skin.ColorText(root.GetNodeOrNull<Label>("PanelContainer/PausedText/Label"),Linen);
    }
}

using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static readonly Color Honey=Col("ffd493"),HotIron=Col("ff9852");
    const float DieOffset=482;
    static bool ForgeButton(Lease skin,bool accept){
        var node=skin.Host;
        if(!OnShore())return false;
        var parent=node.GetParent();
        while(parent!=null&&parent.GetType().Name!="NDeckUpgradeSelectScreen")parent=parent.GetParent();
        if(parent==null||node.GetNodeOrNull<TextureRect>("Image") is not {} bg||
           bg.GetNodeOrNull<TextureRect>("Icon") is not {} icon||
           bg.Texture?.ResourcePath.EndsWith(accept?"/confirm_button.tres":"/back_button.tres")!=true)return false;
        ClearPrint(skin,bg,icon,node.GetNodeOrNull<TextureRect>("Shadow"),node.GetNodeOrNull<TextureRect>("Outline"));
        var ink=skin.Layer(bg,(c,s)=>{
            bool over=AtInk(node);
            var p=s*.5f;
            var rect=new Rect2(p-new Vector2(accept?95:116,36),new(211,72));
            var edge=accept?(over?Linen:HotIron):Col("adaaac");
            Rail(c,rect,accept?(over?Col("a24c2a"):Col("6b301d")):Col(over?"31435a":"141d2c"),edge,12);
            Line(c,p.X-88,p.Y-30,p.X+88,p.Y-30,Alpha(edge,.46f));
            Line(c,p.X-88,p.Y+30,p.X+88,p.Y+30,Alpha(edge,.28f));
            var stud=p-new Vector2(accept?66:-66,0);
            Rivet(c,stud,4.5f,edge);
            string action=accept?(TraditionalText?"鍛造":Zh?"锻造":"Smith"):(Zh?"返回":"Back");
            Print(c,p+new Vector2(accept?4:-4,0),action,28,104,Linen,!Zh);
        },false,false,node);
        if(ink!=null)ink.Name="AstraForgeAction";
        return true;
    }
    static void PlaceSmithCards(Lease skin){
        var parent=skin.Host;
        if(parent.GetNodeOrNull<Control>("Arrows") is {} arrows)
            ClearPrint(skin,arrows.FindChildren("*","TextureRect",true,false).OfType<TextureRect>()
                .Where(x=>x.Texture?.ResourcePath.EndsWith("/upgrade_arrow.png")==true).ToArray());
        foreach(int d in new[]{-1,1}){
            var card=parent.GetNodeOrNull<Control>(d<0?"Before":"After");
            if(card==null)continue;
            Anchor(skin,card,new Vector2(d*DieOffset,card.Position.Y));
        }
    }
    static void Engrave(Control c,Vector2 p,string message,int size,float span,Color iron){
        float inner=Math.Max(53,Face(!Zh).GetStringSize(message,HorizontalAlignment.Left,-1,size).X*.5f+17);
        foreach(int side in new[]{-1,1}){
            Vector2 At(float x,float y)=>p+new Vector2(side*x,y);
            c.DrawLine(At(inner,0),At(inner+span,0),Alpha(iron,.68f),1.6f,true);
            c.DrawColoredPolygon(new[]{At(inner+2,0),At(inner+11,-4),At(inner+23,0),At(inner+11,4)},iron);
            c.DrawLine(At(inner+23,5),At(inner+span,0),Alpha(iron,.48f),1.2f,true);
        }
        Print(c,p,message,size,382,iron,!Zh);
    }
    static void StarForge(Lease skin){
        var root=skin.Host;
        if(root.GetNodeOrNull<Control>("CardGrid")==null)return;
        var worktop=Texture("smithy");var furnace=Texture("temper");
        var veil=root.GetNodeOrNull<Control>("UpgradeSinglePreviewContainer/Background");
        var banner=TraditionalText?"鍛 造":Zh?"锻 造":"Smith";
        var grid=skin.Layer(root,(c,s)=>{
            c.DrawTextureRect(worktop,new Rect2(0,78,s.X,s.Y-78),false,Col("f2edef"));
            ShadeEnd(c,new Rect2(0,79,s.X,91),Col("0c0d1977"));
            Engrave(c,new(s.X*.5f,119),banner,36,138,Honey);
            ShadeEnd(c,new Rect2(0,s.Y-100,s.X,100),Col("080b17a2"),false);
        })!;
        grid.Name="AstraSmithBench";
        skin.Tint(root.GetNodeOrNull<Control>("BottomText/ColorRect"),Colors.Transparent);
        // The grid asks for a card. Once a preview opens that choice has
        // already been made, so remove only this hint until the next selection.
        if(veil!=null&&root.GetNodeOrNull<Control>("BottomText/MarginContainer/BottomLabel") is {} hint){
            var original=hint.SelfModulate;
            void SyncHint(){
                if(!skin.Active||!Live(hint)||!Live(veil))return;
                hint.SelfModulate=veil.IsVisibleInTree()?Colors.Transparent:original;
            }
            veil.VisibilityChanged+=SyncHint;
            SyncHint();
            skin.Retain(()=>{
                if(GodotObject.IsInstanceValid(veil))veil.VisibilityChanged-=SyncHint;
                if(GodotObject.IsInstanceValid(hint)&&hint.SelfModulate==Colors.Transparent)hint.SelfModulate=original;
            });
        }
        if(!Soft)Animated(skin,grid,(c,s,t)=>{
            if(veil!=null&&Live(veil)&&veil.IsVisibleInTree())return;
            var p=new Vector2(.047f*s.X,78+.238f*(s.Y-78));
            Contact(c,p,new(168,137),0,Alpha(Col("ff8838"),.10f+.071f*Wave(3.1f*t)+.04f*Wave(6.17f*t)));
            ForgeMotes(c,p,t,7,97);
        },false,24);
        if(veil==null)return;
        var preview=skin.Layer(veil,(c,s)=>{
            // The crucible and its title are on the centerline; the two slots
            // use the same offsets as the actual Before and After holders.
            c.DrawTextureRect(furnace,new Rect2(0,77,s.X,s.Y-77),false);
            var center=s*.5f;
            Engrave(c,new(center.X,192),banner,50,178,Honey);
            for(int i=-1;i<=1;i+=2){
                var shelf=center+new Vector2(i*DieOffset,0);
                var accent=i<0?Col("bdcce2"):Honey;
                Contact(c,shelf,new(253,332),0,i<0?Col("030b1b64"):Col("ce673534"));
                Contact(c,shelf+new Vector2(0,243),new(181,22),0,Col("000512ad"));
                var caption=i<0?(TraditionalText?"鍛造前":Zh?"锻造前":"Before"):(TraditionalText?"鍛造後":Zh?"锻造后":"After");
                Engrave(c,shelf+new Vector2(0,264),caption,29,78,accent);
            }
        },true)!;
        preview.Name="AstraSmithAnvil";
        if(AttachForge(skin,preview,furnace))return;
        if(!Soft)Animated(skin,preview,(c,s,t)=>{
            var p=new Vector2(s.X*.5f,77+(s.Y-77)*.613f);
            Contact(c,p,new(155,70),0,Alpha(Col("ffb348"),.123f+.11f*Wave(3.18f*t)));
            Contact(c,p-new Vector2(0,138),new(51,127),0,Alpha(Col("ffc751"),.08f+.09f*Wave(t*4.21f)));
            ForgeMotes(c,p,t,14,144);
        },false,30);
    }
    static void ForgeMotes(Control c,Vector2 source,float t,int count,float rise){
        for(int i=0;i<count;i++){
            float phase=(t*(.44f+.033f*(i%7))+.382f*i)%1;
            float spread=(i%2==0?1:-1)*(.29f+.17f*(i%5));
            float alpha=MathF.Sin(phase*Mathf.Pi);
            Vector2 P(float u)=>source+new Vector2(spread*(17+u*76)+8*MathF.Sin(i*.73f+u*3.8f),-rise*(.31f*u+.69f*u*u));
            var at=P(phase);
            c.DrawLine(at,P(phase-.023f),Alpha(i%3==0?Linen:HotIron,.78f*alpha),1.1f+i%2*.6f,true);
        }
    }
}

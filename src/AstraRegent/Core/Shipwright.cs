using Godot;
namespace AstraRegent;

// Shared drawing primitives for the ship. All coordinates are local to a
// native control. Decoration never takes focus or participates in hit testing.
internal static partial class MoonInterface
{
    static readonly Color Linen=Col("fff3d9"), Pewter=Col("b4c6df"), Trim=Col("d7b681"),
        Foam=Col("a2e7f2"), Plank=Col("101b35f0"), Sounding=Col("050c1ff5");
    static readonly Rect2[] CharmCrops={
        new(92,7,270,424),new(470,11,381,408),new(916,9,386,424),new(1371,44,364,374),
        new(22,502,396,320),new(480,461,362,404),new(896,488,414,375),new(1342,450,419,409)
    };
    static void Charm(Control c,int i,Vector2 center,float radius,Color tint){
        var region=CharmCrops[i];
        var size=region.Size*(radius*2/Math.Max(region.Size.X,region.Size.Y));
        var tex=Texture("tokens");
        var r=new Rect2(center-size/2,size);
        c.DrawTextureRectRegion(tex,new Rect2(r.Position+new Vector2(1,Math.Max(2,radius*.047f)),size),region,Alpha(Col("080817"),tint.A*.6f));
        c.DrawTextureRectRegion(tex,r,region,tint);
    }
    static readonly Rect2[] ToolCrops={
        new(10,25,425,381),new(478,27,378,383),new(957,6,298,409),new(1338,38,428,357),
        new(7,453,424,399),new(449,446,433,417),new(892,502,422,309),new(1352,445,410,423)
    };
    static void Tool(Control c,int i,Vector2 center,float radius,Color tint){
        var region=ToolCrops[i];
        var size=region.Size*(2*radius/Math.Max(region.Size.X,region.Size.Y));
        c.DrawTextureRectRegion(Texture("insignia"),new Rect2(center-size/2,size),region,tint);
    }
    static void Rivet(Control c,Vector2 p,float radius,Color col){
        c.DrawCircle(p,radius+1,Sounding);
        c.DrawCircle(p,radius,col);
        c.DrawCircle(p-new Vector2(.21f,.24f)*radius,radius*.47f,Linen);
    }
    static void Rail(Control c,Rect2 rect,Color fill,Color edge,float k=13f,bool hinges=false){
        if(rect.Size.X<=8||rect.Size.Y<=8)return;
        float x=rect.Position.X,y=rect.Position.Y,r=rect.End.X,b=rect.End.Y;
        k=Math.Min(k,Math.Min(rect.Size.X,rect.Size.Y)*.33f);
        Vector2[] path={new(x,y+k),new(x+k,y),new(r-k,y),new(r,y+k),new(r,b-k),new(r-k,b),new(x+k,b),new(x,b-k)};
        if(fill.A>.001f)c.DrawColoredPolygon(path,fill);
        for(int i=0;i<8;i++)c.DrawLine(path[i],path[(i+1)%8],edge,(i%2==0?2.5f:1.2f),true);
        if(!hinges)return;
        foreach(int sign in new[]{-1,1}){
            var p=new Vector2(sign<0?x:r,y);
            c.DrawPolyline(new[]{p+new Vector2(0,k*3),p+new Vector2(0,k),p+new Vector2(-sign*k,0),p+new Vector2(-sign*k*3,0)},Trim,2.45f,true);
        }
    }
    static void Keel(Control c,Vector2 p,float half,Color metal){
        foreach(float d in new[]{-1f,1f}){
            Vector2 Q(float u,float v)=>p+new Vector2(u*d,v);
            c.DrawPolyline(new[]{Q(1,7),Q(15,-3),Q(29,-5),Q(47,0),Q(half,0)},Alpha(metal,.76f),1.5f,true);
            c.DrawColoredPolygon(new[]{Q(12,3),Q(31,1),Q(47,3),Q(23,5)},Alpha(metal,.63f));
        }
        c.DrawColoredPolygon(new[]{p+new Vector2(0,-10),p+new Vector2(6,-2),p+new Vector2(0,8),p+new Vector2(-6,-2)},metal);
    }
    static Vector2 ToLocal(Control drawing,Control target,Vector2 point)=>
        drawing.GetGlobalTransformWithCanvas().AffineInverse()*(target.GetGlobalTransformWithCanvas()*point);
    static bool AtInk(Control? target){
        if(!Live(target)||!target!.IsVisibleInTree())return false;
        var hovered=target.GetViewport()?.GuiGetHoveredControl();
        return target.HasFocus()||hovered!=null&&(hovered==target||target.IsAncestorOf(hovered));
    }
    // Use the real layout size when anchoring 16:9 paintings. Wider screens
    // retain the complete interactive area instead of cropping either edge.
    static void Plate(Control c,Vector2 size,string picture,Color tint,float top=0){
        if(size.X<4||size.Y-top<4)return;
        c.DrawRect(new Rect2(Vector2.Zero,size),Sounding);
        var tex=Texture(picture);
        c.DrawTextureRect(tex,new Rect2(0,top,size.X,size.Y-top),false,tint);
    }
    static void ShadeEnd(Control c,Rect2 rect,Color color,bool fromTop=true){
        var p=rect.Position;var size=rect.Size;
        var a=fromTop?color:Alpha(color,0);var b=fromTop?Alpha(color,0):color;
        c.DrawPolygon(new[]{p,p+new Vector2(size.X,0),p+size,p+new Vector2(0,size.Y)},new[]{a,a,b,b});
    }
    static void Anchor(Lease lease,Control control,Vector2 position){
        var old=control.Position;
        control.Position=position;
        var written=control.Position;
        lease.Retain(()=>{
            if(GodotObject.IsInstanceValid(control)&&control.Position.IsEqualApprox(written))control.Position=old;
        });
    }
}

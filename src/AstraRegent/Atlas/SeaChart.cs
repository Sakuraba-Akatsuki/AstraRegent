using Godot;
using MegaCrit.Sts2.Core.Map;
using MegaCrit.Sts2.Core.Nodes.Screens.Map;

namespace AstraRegent;

internal static partial class MoonInterface
{
    static int TokenNumber(MapPointType kind)=>kind switch {
        MapPointType.Unknown=>0,MapPointType.Monster=>1,MapPointType.Elite=>2,
        MapPointType.Shop=>3,MapPointType.Treasure=>4,MapPointType.RestSite=>5,_=>-1
    };
    // Shared pigments for the map texture layer and the six legend slots.
    static Color Nebula(MapPointType kind)=>kind switch {
        MapPointType.Monster=>Col("48b2ff"),MapPointType.Elite=>Col("ff385c"),
        MapPointType.Unknown=>Col("bd63ff"),MapPointType.Shop=>Col("3bf2aa"),
        MapPointType.RestSite=>Col("ff591b"),MapPointType.Treasure=>Col("ffbf2f"),
        _=>Colors.White
    };
    static void Sign(Control c,Vector2 p,MapPointType kind,float radius,Color color){
        var id=TokenNumber(kind);
        if(id<0)return;
        // The treasure room has its own lid, bands and lock. Skip the
        // old jewel slot altogether, in both the map and the legend.
        bool chest=kind==MapPointType.Treasure;
        var atlas=Texture(chest?"mist-chest":"star-mist");
        var origin=chest?Vector2.Zero:new Vector2((id%3)*512,(id/3)*512);
        var size=chest?(Vector2)atlas.GetSize():new Vector2(512,512);
        var anchor=id switch{
            0=>new Vector3(266,251,212),1=>new Vector3(248,247,195),2=>new Vector3(253,228,204),
            3=>new Vector3(257,221,203),4=>new Vector3(618,601,399),_=>new Vector3(251,223,205)
        };
        // Use the same optical centre and width in the chart and its legend.
        // Only the chest is slightly flatter. The input control is untouched.
        float unit=radius/anchor.Z;
        var scale=new Vector2(unit,chest?unit*.90f:unit);
        c.DrawTextureRectRegion(atlas,new Rect2(p-new Vector2(anchor.X,anchor.Y)*scale,size*scale),new Rect2(origin,size),color*Nebula(kind));
    }
    sealed partial class Chart
    {
        void Legend(Control c,Vector2 size){
            var caption=legendPanel?.GetNodeOrNull<Label>("Header")?.Text;
            if(string.IsNullOrWhiteSpace(caption))caption=Zh?(TraditionalText?"圖例":"图例"):"Legend";
            Print(c,new(47,57),caption,25,219,Pearl,!Zh,HorizontalAlignment.Left);
            float x=56+Face(!Zh).GetStringSize(caption,HorizontalAlignment.Left,-1,25).X;
            if(x<size.X-84)Line(c,x+11,57,size.X-42,57,Col("d7be926e"),1.3f);
        }
        void PaintSky(Control c,Vector2 size){
            // The folds of the sky are behind the original clickable legend.
            var corner=Col("071022bc");var fade=Col("07102200");
            var h=size.Y;
            c.DrawPolygon(new[]{new Vector2(0,77),new Vector2(405,77),new Vector2(405,h),new Vector2(0,h)},
                new[]{corner,fade,fade,corner});
            ShadeEnd(c,new(0,76,size.X,82),Col("070d1d65"));
            ShadeEnd(c,new(0,size.Y-123,size.X,123),Col("040a2088"),false);
            var shelf=new Vector2(80,218);
            Print(c,shelf-new Vector2(0,62),act,24,270,Trim,!Zh,HorizontalAlignment.Left);
            Print(c,shelf,name,56,302,Linen,!Zh,HorizontalAlignment.Left);
            Line(c,211,156,300,156,Col("d9b98878"),1.35f);
            c.DrawCircle(new Vector2(301,156),2.4f,Trim,true,-1,true);
        }
        ulong focusAt;
        bool Inspecting=>!drawing&&legend==MapPointType.Unassigned&&focus!=null&&
                         (focus==current||pathStars.Contains(focus));
        bool Branch(Wire e)=>e.A==focus&&branches.Contains(e.B);
        bool Passed(Wire e)=>e.A.Order>=0&&e.B.Order==e.A.Order+1;
        bool Ahead(Wire e)=>e.A==current&&e.B.State==MapPointState.Travelable;
        bool Hot(Wire e)=>focus!=null&&(Branch(e)||
            pathStars.Contains(e.A)&&pathStars.Contains(e.B)&&(e.A!=current||Ahead(e)));
        string PortName(MapPointType kind){
            foreach(var row in key)
                if(row.kind==kind&&Live(row.item)&&row.item.GetNodeOrNull<Label>("MegaLabel") is {} label&&label.Text.Length>0)
                    return label.Text;
            return "";
        }
        void RouteLabel(Control c,NodeStar n,Color color){
            var text=PortName(n.Kind);
            if(text.Length==0||text.Length>23)return;
            bool available=n.State==MapPointState.Travelable&&canTravel;
            var p=n.At+new Vector2(0,available?76:66);
            float width=Math.Clamp(Face(!Zh).GetStringSize(text,HorizontalAlignment.Left,-1,23).X+24,73,164);
            Rect2 r=new(p-new Vector2(width/2,17.5f),new Vector2(width,35));
            // Omit a caption on custom or densely packed graphs if it would
            // cover another room. Never touch map hitboxes, glyphs or votes.
            foreach(var other in stars.Values)
                if(n!=other&&r.Grow(other.Radius+3).HasPoint(other.At))return;
            Rail(c,r,available?Col("092430fa"):Col("081225f5"),Alpha(color,available?.78f:.52f),9);
            Print(c,p,text,23,width-13,available?Col("e7ffff"):color,!Zh);
        }
        void PaintGraph(Control c,Vector2 _){
            if(!built)return;
            c.SetMeta("ui16_painted",changeSerial);
            c.DrawSetTransform(MapOrigin);
            bool preview=Inspecting,legendOn=legend!=MapPointType.Unassigned;
            // Depth is part of the UI separation, behind every point of the
            // route. Retain clear rooms even on the bright edge of the star.
            foreach(var n in stars.Values)
                if(!n.Large&&IsMark(n.Kind))ShadeRoom(c,n.At,n==current||n==focus?41:36);
            // Crossing routes are painted in three passes. A chosen corridor
            // always remains above the decorative and previously visited lines.
            for(int order=0;order<3;order++)foreach(var edge in edges){
                bool done=Passed(edge),next=Ahead(edge)&&canTravel;
                bool hit=preview&&Hot(edge),exit=hit&&Branch(edge)&&focus!=current;
                if((hit?2:done||next?1:0)!=order)continue;
                PaintTrail(c,edge,order,hit,exit,done,next,legendOn,preview);
            }
            tagDrawn=false;
            int labels=0,exits=0;
            foreach(var n in stars.Values){
                bool now=n==current,over=n==focus,lit=legend!=MapPointType.Unassigned&&legend==n.Kind;
                bool next=n.State==MapPointState.Travelable;
                bool trace=pathStars.Contains(n)||branches.Contains(n);
                var at=n.At;
                if(next&&canTravel&&!legendOn&&!now)exits++;
                if(n.View is NBossMapPoint){
                    Summit(c,n,over);
                    if(now)LargePlace(c,n,200);
                    else if(next&&canTravel&&!legendOn)ExitLight(c,at,n.Radius+8,over);
                    continue;
                }
                if(n.Large){
                    float r=n.Radius;
                    var rim=Foam;
                    Light(c,at,r*1.68f,Col("12152a"),.85f);
                    c.DrawCircle(at,r*.965f,Col("d6c6af"));
                    c.DrawArc(at,r,0,Mathf.Tau,98,Alpha(rim,.87f),2.4f,true);
                    foreach(int j in new[]{-1,1}){
                        float a=j*Mathf.Pi*.5f;
                        c.DrawArc(at,r+10,a-.75f,a+.75f,35,rim,2.1f,true);
                        Rivet(c,at+Vector2.FromAngle(a)*(r+10),6,rim);
                    }
                    if(now)Here(c,n,r+13,legendOn);else if(next&&canTravel&&!legendOn)ExitLight(c,at,r+14,over);
                    continue;
                }
                if(!IsMark(n.Kind))continue;
                var (alpha,r0)=GlyphSize(n,over,lit,trace);
                var ring=over||lit?Linen:preview&&trace&&!branches.Contains(n)?Trim:Foam;
                if(now)Here(c,n,55,legendOn);
                else if(next&&canTravel&&!legendOn)ExitLight(c,at,r0+12,over);
                else if(over||lit){
                    float radius=r0*1.17f;
                    for(int side=0;side<2;side++){
                        float a=side*Mathf.Pi;
                        c.DrawArc(at,radius,a-.35f,a+.35f,14,Alpha(ring,(over?.95f:.73f)*alpha),1.85f,true);
                    }
                }else if(n.Order>=0)c.DrawArc(at,r0+3,.62f,Mathf.Pi-.62f,20,Alpha(Trim,alpha*.67f),1.68f,true);
                if(!drawing&&!legendOn&&!now&&(over||next&&canTravel)){
                    RouteLabel(c,n,over?Linen:Col("80ffef"));labels++;
                }
            }
            c.SetMeta("voyage_labels",labels);
            c.SetMeta("voyage_here",tagDrawn);
            c.SetMeta("voyage_choices",exits);
        }
        (float alpha,float radius) GlyphSize(NodeStar n,bool over,bool lit,bool trace){
            bool next=n.State==MapPointState.Travelable;
            float a=lit||over?1:legend!=MapPointType.Unassigned?.29f:trace?1:
                Inspecting?(n.Order>=0?.65f:next&&canTravel?1:.50f):next&&canTravel?1:n.Order>=0?.61f:.79f;
            return n==current?(legend!=MapPointType.Unassigned&&!lit?.62f:1,41):(a,over||lit?43:next&&canTravel?40.5f:35);
        }
        void PaintSymbols(Control c,Vector2 _){
            if(!built)return;
            c.DrawSetTransform(MapOrigin);
            foreach(var n in stars.Values){
                if(n.Large||!IsMark(n.Kind))continue;
                var (a,r)=GlyphSize(n,n==focus,legend==n.Kind,pathStars.Contains(n)||branches.Contains(n));
                Sign(c,n.At,n.Kind,r,Alpha(Colors.White,a));
            }
        }
        void PaintOrbit(Control c,Vector2 _){
            if(!built||drawing||Soft||!canTravel||legend!=MapPointType.Unassigned)return;
            c.DrawSetTransform(MapOrigin);
            if(focus!=null){
                if(!Inspecting)return;
                // A single sweep runs from the current point up to the target.
                // All genuine paths at a fork use the same clock. Neither a
                // sibling choice nor a perpendicular crossing gets that sweep.
                float age=(Time.GetTicksMsec()-focusAt)*.001f;
                int row0=current?.Model.coord.row??Math.Max(0,(int)focus.Model.coord.row-1);
                int rows=Math.Max(1,(int)focus.Model.coord.row-row0);
                float duration=Math.Clamp(.32f+.155f*rows,.48f,1.48f);
                if(age>duration+.08f||pathStars.Count>22)return;
                float lane=age/duration*rows;
                foreach(var e in edges){
                    if(e.Dots.Length<2||!Hot(e))continue;
                    if(Branch(e)&&focus!=current)continue;
                    float u=(lane-((int)e.A.Model.coord.row-row0))/Math.Max(1,(int)e.B.Model.coord.row-e.A.Model.coord.row);
                    if(u<=0||u>=1)continue;
                    // A soft rise in brightness advances from pin to pin.
                    // Nothing travels through the gaps, even at crossings.
                    float k=u*(e.Dots.Length-1);
                    for(int i=Math.Max(0,(int)k-2);i<=Math.Min(e.Dots.Length-1,k+2);i++){
                        float a=MathF.Exp(-.78f*(k-i)*(k-i))*MathF.Sin(Mathf.Pi*u);
                        Pin(c,e.Dots[i],11.4f,Alpha(Col("fff1c4"),a*.84f));
                        Light(c,e.Dots[i],20,Col("ffb57d"),.34f*a);
                    }
                }
            }
        }
    }
}

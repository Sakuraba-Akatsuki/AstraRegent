using Godot;
using MegaCrit.Sts2.Core.Map;
using MegaCrit.Sts2.Core.Nodes.Screens.Map;

namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class Chart
    {
        static void ExitLight(Control c,Vector2 p,float r,bool hover){
            // Open four-part signal around a live destination. No invisible controls.
            Color edge=hover?Col("fff4bc"):Col("abffed");
            Color baseInk=hover?Col("cf9141"):Col("239f9a");
            if(r<82f){
                Light(c,p,r*1.78f,baseInk,hover?.41f:.23f);
                c.DrawCircle(p,r-1,Col("08192ad8"));
            }
            float gap=r>82?.24f:.21f;
            for(int j=0;j<4;j++){
                float theta=j*Mathf.Pi*.5f;
                float a=theta+gap,b=theta+Mathf.Pi*.5f-gap;
                c.DrawArc(p,r,a,b,32,Col("07172ccb"),9f,true);
                c.DrawArc(p,r,a,b,32,Alpha(baseInk,.46f),5.1f,true);
                c.DrawArc(p,r,a,b,32,edge,hover?3.05f:2.25f,true);
                var v=Vector2.FromAngle(theta);
                var d=p+r*v;
                c.DrawCircle(d,3.7f,Col("041a28"));
                c.DrawCircle(d,2.55f,edge);
            }
        }
        bool tagDrawn;
        void LargePlace(Control c,NodeStar star,float radius){
            if(drawing||legend!=MapPointType.Unassigned)return;
            tagDrawn=true;
            var ink=Col("ffda78");
            var p=star.At;
            // The boss already has a title above and red gems at the poles of the
            // horizontal axis. Hang the location tag below the free side instead.
            var v=star.Links.Length!=0&&star.At.X<960?-1:1;
            float screenX=offset.X+(p.X+v*(radius+73))*grid.Scale.X;
            if(screenX<435||screenX>map.Size.X-95)v=-v;
            Vector2 dir=new Vector2(v,.39f).Normalized();
            var target=p+dir*(radius+7);
            var center=target+new Vector2(v*70,0);
            var pts=new[]{target,target+new Vector2(v*34,0)};
            c.DrawPolyline(pts,Col("151428"),5,true);c.DrawPolyline(pts,ink,1.8f,true);
            c.DrawCircle(target,5f,Col("171024"));c.DrawCircle(target,3.6f,ink);
            Rail(c,new Rect2(center-new Vector2(44,20),new Vector2(88,40)),Col("322119fc"),ink,9);
            Print(c,center,Zh?(TraditionalText?"當前":"当前"):"Here",25,80,Col("ffe6ac"),!Zh);
        }
        void Here(Control c,NodeStar star,float r,bool filter){
            Vector2 p=star.At;
            if(filter||drawing){BrushLoop(c,p,r,.79f);return;}
            var gold=Col("ffca5c");
            if(!star.Large){
                Light(c,p,r*2.06f,Col("ffac40"),.45f);
                c.DrawCircle(p,r-1.7f,Col("19182ae6"));
                c.DrawArc(p,r-7.3f,0,Mathf.Tau,86,Col("ffd47d9a"),1.8f,true);
            }
            BrushLoop(c,p,r,1f);
            if(star.Large){LargePlace(c,star,r);return;}
            float w=Zh?80:84;
            var text=Zh?(TraditionalText?"當前":"当前"):"Here";
            // Keep the tag off the exits, path junctions, native hit boxes and votes.
            ReadOnlySpan<Vector2> choices=[new(110,0),new(-110,0),new(87,59),new(-87,59),
                    new(0,85),new(105,39),new(-105,39),new(106,-48),new(-106,-48),new(0,-101),
                    new(72,79),new(-72,79),new(94,-73),new(-94,-73),new(128,55),new(-128,55)];
            Vector2 placement=default;
            int best=int.MaxValue;
            foreach(var delta in choices){
                var pt=p+delta;
                float xx=offset.X+pt.X*grid.Scale.X;
                // This paint pass is cached while the map scrolls. A viewport Y test here
                // would discard the tag for the whole act if first painted off screen.
                if(xx<410||xx>map.Size.X-78)continue;
                var area=new Rect2(pt-new Vector2(w*.5f,19),new Vector2(w,38));
                int penalty=0;
                foreach(var n in stars.Values){
                    if(n==star)continue;
                    var closest=n.At.Clamp(area.Position,area.End);
                    if(closest.DistanceTo(n.At)<n.Radius+11){penalty=200;break;}
                    if(n.State==MapPointState.Travelable&&area.Grow(5).Intersects(new Rect2(n.At+new Vector2(-68,57),new Vector2(136,38)))){penalty=200;break;}
                }
                if(penalty>=200)continue;
                foreach(var wire in edges){
                    bool active=Ahead(wire);
                    foreach(var dot in wire.Dots){
                        if(area.Grow(6).HasPoint(dot))penalty+=active?60:Passed(wire)?6:1;
                    }
                }
                if(penalty<best){best=penalty;placement=pt;}
                if(best==0)break;
            }
            if(best<60){
                var at=placement;
                var rect=new Rect2(at-new Vector2(w*.5f,19),new Vector2(w,38));
                var dir=(at-p).Normalized();
                var side=dir.Orthogonal();
                var pin=p+dir*(r+4);
                var a=pin-dir*5.8f;
                var b=pin+dir*7.0f;
                c.DrawColoredPolygon([a,pin+side*6.3f,b,pin-side*6.3f],gold);
                c.DrawCircle(pin,2.3f,Col("fff8d2"));
                Rail(c,rect,Col("322119fc"),gold,10);
                Print(c,at,text,24,w-9,Col("ffe098"),!Zh);
            }else{
                var foot=p+new Vector2(0,r+5);
                Rail(c,new Rect2(foot-new Vector2(35,15),new Vector2(70,30)),Col("241a12fa"),gold,8);
                Print(c,foot,text,21,64,Col("ffe9a6"),!Zh);
            }
            tagDrawn=true;
        }
    }
}

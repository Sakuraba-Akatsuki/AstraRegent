using Godot;
using MegaCrit.Sts2.Core.Map;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Screens.Map;
using MegaCrit.Sts2.Core.Runs;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static void OpenSky(Lease s)
    {
        if(s.Host is not NMapScreen screen || tree==null)return;
        var ground=screen.GetNodeOrNull<Control>("Backstop");
        var points=screen.GetNodeOrNull<Control>("TheMap/Points");
        var paths=screen.GetNodeOrNull<Control>("TheMap/Paths");
        var mapBg=screen.GetNodeOrNull<Control>("TheMap/MapBg");
        if(ground==null||points==null||paths==null||mapBg==null)return;
        var chart=new Chart(s,screen,ground,points,paths,mapBg);
        s.Retain(chart.Stop);
    }
    // One renderer per live map. Read the run's graph and the game's geometry, never
    // choose a room or reparent a hit target. The engine still draws votes, markers,
    // annotations, quest art, controller reticles, and the real boss and ancient.
    sealed partial class Chart
    {
        sealed class NodeStar(NMapPoint view,MapPoint model)
        {
            public readonly NMapPoint View=view;
            public readonly MapPoint Model=model;
            public readonly MapPointType Kind=model.PointType;
            public readonly MapPoint[] Links=model.Children.ToArray();
            public CanvasItem? Icon,Mark;
            public bool Changed(){
                if(!Live(View)||View.Point!=Model||Kind!=Model.PointType||Links.Length!=Model.Children.Count)return true;
                foreach(var child in Links)if(!Model.Children.Contains(child))return true;
                return false;
            }
            public Vector2 At;
            public string Title="";
            public MapPointState State;
            public int Order=-1;
            public bool Large=>View is NBossMapPoint or NAncientMapPoint;
            public float Radius=>View is NBossMapPoint?175:View is NAncientMapPoint?107:Kind==MapPointType.Elite?48:44;
            public Color Hue=>Kind switch{
                MapPointType.Shop=>Col("93ded7"),MapPointType.Treasure=>Col("ffda94"),MapPointType.Elite=>Col("d77885"),
                MapPointType.RestSite=>Col("f5a65e"),MapPointType.Unknown=>Col("bdacf1"),_=>Ice
            };
        }
        sealed class Wire(NodeStar a,NodeStar b)
        {
            public readonly NodeStar A=a,B=b;
            Vector2 start,end;
            public Vector2[] Dots=[];
            public bool Clear=>Dots.Length>0;
            public void Shape(){
                if(Clear&&start.IsEqualApprox(A.At)&&end.IsEqualApprox(B.At))return;
                start=A.At;end=B.At;
                var dir=end-start;
                var length=Math.Max(1f,dir.Length());
                float bend=MathF.Min(13,length*.038f);
                var normal=dir.Normalized().Orthogonal()*bend*((A.Model.coord.col+B.Model.coord.row)%2==0?1:-1);
                float from=A.Radius+(A.Large?14:10);
                float to=B.Radius+(B.Large?14:10);
                // Compress the margins only for very close points on custom maps.
                float retain=Math.Min(1f,.86f*length/(from+to));
                float usable=length-(from+to)*retain;
                int count=Math.Clamp(1+Mathf.RoundToInt(usable/16.8f),1,128);
                if(Dots.Length!=count)Dots=new Vector2[count];
                for(int i=0;i<count;i++){
                    var u=(from*retain+usable*(count==1?.5f:i/(count-1f)))/length;
                    Dots[i]=start.Lerp(end,u)+normal*(4*u*(1-u));
                }
            }
        }
        readonly Lease lease;
        readonly NMapScreen map;
        readonly Control ground,points,paths,mapBg;
        readonly SceneTree source;
        readonly Control sky,sea,grid,marks,orbit;
        readonly Control? scroll;
        static readonly Vector2 MapOrigin=new(0,2400);
        readonly Dictionary<MapPoint,NodeStar> stars=new();
        readonly List<Wire> edges=new();
        readonly HashSet<NodeStar> pathStars=new();
        readonly HashSet<NodeStar> branches=new();
        readonly HashSet<NodeStar> reachable=new();
        readonly Queue<NodeStar> queue=new();
        readonly List<(Control item,MapPointType kind,Control? ink)> key=new();
        readonly Dictionary<CanvasItem,Color> hidden=new();
        readonly Dictionary<CanvasItem,Color> chapterText=new();
        readonly HashSet<Control> announcements=new();
        MapPointType legend;
        readonly Control? legendPanel;
        Vector2 legendHome,legendTarget;
        bool positioned,placingLegend;
        NodeStar? focus;
        NodeStar? current;
        string name="",act="";
        int lastCount=-1;
        ulong lastRedraw,lastInk;
        bool wasOpen,built,redraw,drawing,canTravel,stopped;
        Vector2 offset; int changeSerial;
        ActMap? graph;
        int index;
        public Chart(Lease owner,NMapScreen screen,Control bg,Control nodes,Control links,Control parchment)
        {
            lease=owner;map=screen;ground=screen;points=nodes;paths=links;mapBg=parchment;source=tree!;
            owner.Tint(bg,Colors.Transparent);
            sky=owner.Layer(ground,PaintSky,false,true)!;
            // The animated material can only touch the landscape. The act
            // title, navigation, native labels and drawing canvas stay separate.
            sea=owner.Layer(sky,PaintSea,false,true)!;
            sea.Name="AstraCloudSea";
            sea.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
            if(!Soft&&run?.CurrentActIndex==0)PrepareBody();
            SceneStream.Map();
            grid=owner.Layer(ground,PaintGraph,false,true)!;
            // Symbols have their own luminous material. Applying it only to
            // these two paint passes leaves the lines, text and controls intact.
            grid.SetAnchorsPreset(Control.LayoutPreset.TopLeft);
            marks=owner.Layer(grid,PaintSymbols,false,false)!;
            marks.Name="AstraStarMarks";marks.Material=symbols;
            marks.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
            orbit=owner.Layer(grid,PaintOrbit,false,false)!;
            orbit.Name="AstraRouteOrbit";
            orbit.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
            foreach(var layer in new[]{sky,grid}){
                layer.Name="AstraChart"+(layer==sky?"Sky":"Graph");
                layer.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
                layer.Hide();
            }
            if(map.GetNodeOrNull<Control>("MapLegend") is {} legendBox){
                // Keep the key on the same side as the chart title, clear of the prow.
                legendPanel=legendBox;
                // The game tweens position after SceneTree.ProcessFrame. Respond to rect writes
                // synchronously, including the first visible frame. Preserve its alpha animation.
                legendBox.ItemRectChanged+=PlaceLegend;
                map.VisibilityChanged+=PlaceLegend;
                PlaceLegend();
                owner.Layer(legendBox,Legend,true);
                owner.Tint(legendBox.GetNodeOrNull<Label>("Header"),Colors.Transparent);
                if(legendBox.GetNodeOrNull<Control>("LegendItems") is {} list)
                foreach(var item in list.GetChildren().OfType<Control>()){
                    var kind=item.Name.ToString().Replace("LegendItem","") switch{
                        "Enemy" or "Monster"=>MapPointType.Monster,"Unknown"=>MapPointType.Unknown,
                        "Merchant" or "Shop"=>MapPointType.Shop,"Treasure"=>MapPointType.Treasure,
                        "RestSite" or "Rest"=>MapPointType.RestSite,"Elite"=>MapPointType.Elite,_=>MapPointType.Unassigned
                    };
                    if(kind==MapPointType.Unassigned)continue;
                    var text=item.GetNodeOrNull<Label>("MegaLabel");
                    if(Ark("map"))owner.Tint(text,Colors.Transparent);
                    else owner.ColorText(text,Pearl);
                    if(item.GetNodeOrNull<TextureRect>("Icon") is {} image){
                        var mark=owner.Layer(image,(c,s)=>Sign(c,s/2-new Vector2(7,0),kind,23.5f,Colors.White),true);
                        if(mark!=null){
                            mark.Material=symbols;
                            mark.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
                        }
                    }
                    var ink=owner.Layer(item,(c,s)=>{
                        if(Ark("map")&&Live(text))Print(c,new(78,s.Y*.5f),text!.Text,25,s.X-81,Pearl,!Zh,HorizontalAlignment.Left);
                        if(legend==kind){
                            Line(c,72,s.Y-1,s.X-25,s.Y-1,Foam,1.5f);
                            Rivet(c,new(s.X-21,s.Y-1),3.5f,Foam);
                        }
                    });
                    key.Add((item,kind,ink));
                }
            }
            if(map.GetNodeOrNull<Control>("DrawingTools") is {} tools){
                owner.Layer(tools,(c,s)=>Rail(c,new Rect2(Vector2.Zero,s),Col("0a1831df"),Col("c4aa805c"),12),true);
                foreach(var keyName in new[]{"DrawButton","EraseButton","ClearButton"}){
                    var slot=tools.GetNodeOrNull<Control>("HBoxContainer/"+keyName);
                    if(slot==null)continue;
                    owner.Layer(slot,(c,s)=>{
                        if(AtInk(slot))Light(c,s*.5f,34,Trim,.38f);
                    },false,true,slot);
                }
            }
            if(map.GetNodeOrNull<Control>("ShareButton") is {} share){
                owner.Layer(share.GetNodeOrNull<Control>("ButtonImage"),(c,s)=>{
                    bool over=AtInk(share);
                    Rail(c,new Rect2(Vector2.Zero,s),over?Col("293e55"):Col("0a1831df"),over?Linen:Col("c4aa805c"),12);
                },true,true,share);
            }
            source.ProcessFrame+=Update;
            source.Root.SizeChanged+=WindowChanged;
            scroll=points.GetParent() as Control;
            if(scroll!=null)scroll.ItemRectChanged+=Align;
            map.ChildEnteredTree+=TrackIntroduction;
            map.ChildExitingTree+=UntrackIntroduction;
            foreach(var child in map.GetChildren())TrackIntroduction(child);
            Update();
        }
        void TrackIntroduction(Node n){
            if(n is Control item&&item.GetType().Name=="NActBanner"){announcements.Add(item);redraw=true;}
        }
        void UntrackIntroduction(Node n){
            if(n is Control item)announcements.Remove(item);
        }
        public void Stop(){
            if(stopped)return;
            stopped=true;
            source.ProcessFrame-=Update;
            if(GodotObject.IsInstanceValid(source)&&GodotObject.IsInstanceValid(source.Root))source.Root.SizeChanged-=WindowChanged;
            if(GodotObject.IsInstanceValid(scroll))scroll!.ItemRectChanged-=Align;
            if(GodotObject.IsInstanceValid(map)){
                map.ChildEnteredTree-=TrackIntroduction;
                map.ChildExitingTree-=UntrackIntroduction;
            }
            if(GodotObject.IsInstanceValid(legendPanel)){
                legendPanel!.ItemRectChanged-=PlaceLegend;
                if(GodotObject.IsInstanceValid(map))map.VisibilityChanged-=PlaceLegend;
            }
            announcements.Clear();
            ReturnLegend();
            Restore();
            loading=null;tianlong=null;lattice=null;
        }
        void ReturnLegend(){
            if(positioned&&GodotObject.IsInstanceValid(legendPanel)&&legendPanel!.Position.IsEqualApprox(legendTarget))
                legendPanel.Position=legendHome;
            positioned=false;
        }
        void PlaceLegend(){
            if(placingLegend||stopped||!Live(map)||!Live(legendPanel))return;
            placingLegend=true;
            try{
                var box=legendPanel!;
                if(map.Size.X<1320||box.Size.X>392||box.Size.Y>482){ReturnLegend();return;}
                if(!positioned||!box.Position.IsEqualApprox(legendTarget))legendHome=box.Position;
                var desired=new Vector2(map.Size.X<1550?12:38,Math.Min(264,719-box.Size.Y));
                if(!box.Position.IsEqualApprox(desired))box.Position=desired;
                legendTarget=box.Position;positioned=true;
            }finally{placingLegend=false;}
        }
        void SetLegend(MapPointType kind){
            if(kind==legend)return;
            foreach(var (_,id,ink) in key)
                if((id==legend||id==kind)&&Live(ink))ink!.QueueRedraw();
            legend=kind;redraw=true;
        }
        void Restore(){
            ClearBoss();ReleaseSky();
            foreach(var (item,old) in hidden){
                if(GodotObject.IsInstanceValid(item)&&item.Modulate.A<=.001f)item.Modulate=old;
            }
            foreach(var (item,old) in chapterText)
                if(GodotObject.IsInstanceValid(item)&&item.SelfModulate.A<=.001f)item.SelfModulate=old;
            chapterText.Clear();
            hidden.Clear();stars.Clear();edges.Clear();pathStars.Clear();branches.Clear();
            reachable.Clear();queue.Clear();
            built=false;focus=current=null;SetLegend(MapPointType.Unassigned);
        }
        void HideChapter(CanvasItem? item){
            if(item==null||!Live(item))return;
            // The native fade animates Modulate after ProcessFrame; don't fight it.
            // Suppress only the duplicate label's own draw, not its tween or nodes.
            if(!chapterText.ContainsKey(item))chapterText.Add(item,item.SelfModulate);
            if(item.SelfModulate.A>.001f)item.SelfModulate=Colors.Transparent;
        }
        void Dim(CanvasItem? item){
            if(item==null||!GodotObject.IsInstanceValid(item))return;
            var color=item.Modulate;
            if(color.A<=.001f)return;
            hidden[item]=color;
            item.Modulate=Alpha(color,0);
        }
        void Reveal(CanvasItem? item){
            if(item!=null&&hidden.Remove(item,out var old)&&GodotObject.IsInstanceValid(item)&&item.Modulate.A<=.001f)
                item.Modulate=old;
        }
        void HideInk(){
            Dim(mapBg);Dim(paths);
            foreach(var star in stars.Values){
                if(star.View is NNormalMapPoint&&IsMark(star.Kind)){
                    if(!Live(star.Icon))star.Icon=star.View.GetNodeOrNull<CanvasItem>("IconContainer/Icon");
                    Dim(star.Icon);
                    if(star.State==MapPointState.Traveled){
                        if(!Live(star.Mark))star.Mark=star.View.GetNodeOrNull<CanvasItem>("MapCircleVfx");
                        Dim(star.Mark);
                    }else if(star.Mark!=null){
                        Reveal(star.Mark);star.Mark=null;
                    }
                }
            }
        }
        static bool IsMark(MapPointType id)=>id is MapPointType.Monster or MapPointType.Elite or MapPointType.Unknown or MapPointType.Shop or MapPointType.RestSite or MapPointType.Treasure;
        bool Rebuild(IRunState state){
            Restore();
            graph=state.Map;
            lastCount=points.GetChildCount();
            index=state.CurrentActIndex;
            foreach(var child in points.GetChildren().OfType<NMapPoint>()){
                if(!Live(child)||child.Point==null)continue;
                if(child is NAncientMapPoint&&graph?.StartingMapPoint!=child.Point)return false;
                stars[child.Point]=new NodeStar(child,child.Point);
            }
            if(stars.Count<2)return false;
            foreach(var a in stars.Values)
                foreach(var child in a.Links)if(stars.TryGetValue(child,out var b))
                    edges.Add(new(a,b));
            if(edges.Count==0)return false;
            foreach(var n in stars.Values)if(n.View is NBossMapPoint)FitBoss(n,state);
            built=true;redraw=true;
            name=state.Act.Title.GetFormattedText();
            act=(Zh?"第 ":"ACT ")+(index+1)+(Zh?" 幕":"");
            sea.QueueRedraw();sky.QueueRedraw();
            return true;
        }
        void Update(){
            if(!lease.Active||!Live(map)||!Live(ground)||!Live(points)||!Live(marks))return;
            bool active=map.IsVisibleInTree()&&run!=null;
            if(!active){
                if(wasOpen){sky.Hide();grid.Hide();Restore();wasOpen=false;}
                if(!prepared)PrepareSky();
                return;
            }
            try{Step(run!);}catch(Exception e){
                sky.Hide();grid.Hide();
                GD.Print("UI56 ERROR chart "+e);
                Stop();
            }
        }
        void Align(){
            if(!built||!lease.Active||!Live(points)||!Live(grid))return;
            var transform=ground.GetGlobalTransformWithCanvas().AffineInverse()*points.GetGlobalTransformWithCanvas();
            offset=transform.Origin;
            var scale=transform.Scale;
            var pos=offset-MapOrigin*scale;
            if(grid.Scale!=scale)grid.Scale=scale;
            if(grid.Position!=pos)grid.Position=pos;
            var size=new Vector2(points.Size.X,MapOrigin.Y*2);
            if(grid.Size!=size)grid.Size=size;
        }
        void Step(IRunState state){
            bool entering=!wasOpen;
            if(entering)redraw=true;
            var now=Time.GetTicksMsec();
            bool due=redraw||now-lastRedraw>=(Soft?55UL:28UL);
            if(!built||entering||graph!=state.Map||index!=state.CurrentActIndex||lastCount!=points.GetChildCount()||due&&stars.Values.Any(s=>s.Changed())){
                if(!Rebuild(state)){sky.Hide();grid.Hide();return;}
            }
            wasOpen=true;
            Align();
            PlaceLegend();
            if(!grid.Visible){sky.Show();grid.Show();}
            if(!redraw&&!due){if(!Soft&&!drawing)AdvanceSea(now,false);return;}
            lastRedraw=now;
            // This temporary native introduction normally sits over the route. Our act
            // title uses the same localized data in the margin for the entire journey.
            foreach(var toast in announcements){
                if(!Live(toast))continue;
                HideChapter(toast.GetNodeOrNull<CanvasItem>("Banner"));HideChapter(toast.GetNodeOrNull<CanvasItem>("ActNumber"));HideChapter(toast.GetNodeOrNull<CanvasItem>("ActName"));
            }
            var viewport=map.GetViewport();
            var old=focus;var oldCur=current;
            current=null;focus=null;
            var wasDrawing=drawing;
            drawing=map.Drawings!=null&&(map.Drawings.IsLocalDrawing()||map.Drawings.GetLocalDrawingMode(false)!=DrawingMode.None);
            if(wasDrawing!=drawing)redraw=true;
            AdvanceSea(now,entering);
            bool travel=map.IsTravelEnabled&&!map.IsTraveling&&!drawing;
            if(canTravel!=travel){canTravel=travel;redraw=true;}
            // A previous keyboard focus must never override a real mouse hover.
            var hover=drawing?null:NControllerManager.Instance?.IsUsingDirectionalNavigation==true
                ?viewport.GuiGetFocusOwner():viewport.GuiGetHoveredControl();
            var hoveredKind=MapPointType.Unassigned;
            if(hover!=null)foreach(var (ui,kind,_) in key){
                if(Live(ui)&&ui.IsVisibleInTree()&&(ui==hover||ui.IsAncestorOf(hover))){hoveredKind=kind;break;}
            }
            SetLegend(hoveredKind);
            var visited=state.VisitedMapCoords;
            var currentCoord=state.CurrentMapCoord;
            bool syncInk=redraw||now-lastInk>=300;
            if(hoveredKind==MapPointType.Unassigned)
                for(Node? node=hover;node!=null&&node!=map;node=node.GetParent())
                    if(node is NMapPoint hit&&hit.Point!=null&&stars.TryGetValue(hit.Point,out var picked)&&picked.View==hit){focus=picked;break;}
            foreach(var star in stars.Values){
                var n=star.View;var at=n.GetTransform()*(n.Size*.5f);
                if(star.At.DistanceSquaredTo(at)>.0025f){star.At=at;redraw=true;}
                if(star.State!=n.State){star.State=n.State;redraw=true;syncInk=true;}
                if(currentCoord.HasValue&&currentCoord.Value.Equals(star.Model.coord))current=star;
                int order=-1;
                for(int j=visited.Count-1;j>=0;j--){
                    if(visited[j].Equals(star.Model.coord)){order=j;break;}
                }
                if(order!=star.Order){redraw=true;star.Order=order;}
            }
            if(old!=focus||oldCur!=current){
                if(canTravel&&focus?.State==MapPointState.Travelable)SceneStream.Hint(focus.Kind);
                focusAt=now;redraw=true;
            }
            // Native travel circles can arrive after the point state changes.
            // Refresh their visibility independently of the route geometry.
            if(syncInk){HideInk();lastInk=now;}
            if(redraw){
                Trace();BossFocus();
                foreach(var edge in edges)edge.Shape();
                grid.QueueRedraw();marks.QueueRedraw();redraw=false;changeSerial++;
                grid.SetMeta("ui16_shape",changeSerial);
                grid.SetMeta("ui16_states",legend+"/"+(focus?.Model.coord.ToString()??"-"));
            }
            if(orbit.Visible==drawing)orbit.Visible=!drawing;
            if(!drawing)orbit.QueueRedraw();
        }
        // Read-only preview of all valid ancestors between the cursor and the
        // current room. Direct successors are lit separately. No route is chosen.
        void Trace(){
            pathStars.Clear();branches.Clear();reachable.Clear();queue.Clear();
            if(focus==null)return;
            // The current room alone does not authorize every outgoing edge.
            // Start at the game's actual choices, including non-adjacent ones.
            foreach(var star in stars.Values)
                if(star.State==MapPointState.Travelable&&reachable.Add(star))queue.Enqueue(star);
            while(queue.TryDequeue(out var p)){
                foreach(var child in p.Links)
                    if(stars.TryGetValue(child,out var connected)&&connected.Order<0&&reachable.Add(connected))queue.Enqueue(connected);
            }
            if(focus!=current&&!reachable.Contains(focus))return;
            foreach(var e in edges)if(e.A==focus&&(focus==current?Ahead(e):reachable.Contains(e.B)))branches.Add(e.B);
            if(focus==current)return;
            pathStars.Add(focus);queue.Enqueue(focus);
            while(queue.TryDequeue(out var p)){
                foreach(var before in p.Model.parents)
                    if(stars.TryGetValue(before,out var prev)&&reachable.Contains(prev)&&pathStars.Add(prev))queue.Enqueue(prev);
            }
            if(current!=null)pathStars.Add(current);
        }
    }
}

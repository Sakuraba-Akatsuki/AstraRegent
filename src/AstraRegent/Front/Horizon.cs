using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.MainMenu;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
namespace AstraRegent;

internal static partial class MoonInterface
{
    sealed partial class Arrival
    {
        // Work in the native controls' existing parents. No buttons are
        // replaced, disconnected, clicked via reflection or copied.
        sealed class Cell {
            public required NMainMenuTextButton Item;
            public Label? Text;
            public Control? Hint;
            public CanvasItem? Slot;
            public bool LabelVisible;
            public Vector2 HintPos,Size,Scale,Pos;
            public Vector2 RailPosition,RailScale;
            public NodePath Left=null!,Right=null!;
            public float Light,Weight=1;
            public Vector2 Center;
            public string Value="";
            public int LastPoint=-1;
            public Vector2 LastCenter;public string LastCaption="";
        }
        readonly List<Cell> all=new();
        readonly List<Cell> shown=new();
        bool ready,needsSort,arranging,bound;
        float xLight=-1;
        Cell? selected;
        Vector2 lastSize;
        float railY;
        // The external scroller manages clipping, wheel input and which
        // rows can receive a click when the list no longer fits.
        bool Scrolling=>list is not VBoxContainer && list.ClipContents;
        Vector2 lastOrigin;
        void Dirty()=>needsSort=true;
        void Sorted(){
            if(!detached&&!arranging&&lease.Active&&Live(list)&&Live(stage))Arrange();
        }
        void BindRows(){
            if(Scrolling)return;
            bound=true;
            list.ChildOrderChanged+=Dirty;
            if(list is VBoxContainer box)box.SortChildren+=Sorted;
            CaptureRows();Arrange();
        }
        void CaptureRows(){
            needsSort=false;
            for(int i=all.Count-1;i>=0;i--){
                if(Live(all[i].Item)&&all[i].Item.GetParent()==list)continue;
                Restore(all[i]);all.RemoveAt(i);
            }
            foreach(var b in list.GetChildren().OfType<NMainMenuTextButton>()){
                if(!Live(b)||all.Any(e=>e.Item==b))continue;
                var label=b.GetNodeOrNull<Label>("Label");
                var hint=b.GetNodeOrNull<Control>("ContinueRunInfo/MarginContainer");
                var a=new Cell{Item=b,Text=label,Hint=hint,LabelVisible=label?.Visible??false,
                    Pos=b.Position,Scale=b.Scale,Size=b.Size,HintPos=hint?.Position??Vector2.Zero,
                    Left=b.FocusNeighborLeft,Right=b.FocusNeighborRight};
                if(label!=null)label.Hide();
                var mount=new Control{Name="AstraCardSlot",MouseFilter=Control.MouseFilterEnum.Ignore,
                    FocusMode=Control.FocusModeEnum.None};
                b.AddChild(mount);mount.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
                a.Slot=mount;
                all.Add(a);b.VisibilityChanged+=Dirty;b.GuiInput+=Press;
            }
            all.Sort((a,b)=>a.Item.GetIndex().CompareTo(b.Item.GetIndex()));
        }
        void Press(InputEvent e){
            if(detached||landed||submerged)return;
            if(e is InputEventMouseButton {ButtonIndex:MouseButton.Left,Pressed:true}||
               e is InputEventJoypadButton {Pressed:true})Land("action");
        }
        void Restore(Cell row){
            if(GodotObject.IsInstanceValid(row.Slot)){row.Slot!.Hide();row.Slot.QueueFree();}
            var b=row.Item;
            if(!GodotObject.IsInstanceValid(b))return;
            b.VisibilityChanged-=Dirty;b.GuiInput-=Press;
            b.FocusNeighborLeft=row.Left;b.FocusNeighborRight=row.Right;
            if(GodotObject.IsInstanceValid(row.Text))row.Text!.Visible=row.LabelVisible;
            if(GodotObject.IsInstanceValid(row.Hint))row.Hint!.Position=row.HintPos;
            if(list is VBoxContainer)b.Size=row.Size;
            // A resize may have already placed the row back in its native
            // column. Never overwrite a newer position owned by the scroller.
            if(list is VBoxContainer||b.Scale.IsEqualApprox(row.RailScale))b.Scale=row.Scale;
            if(list is VBoxContainer||b.Position.IsEqualApprox(row.RailPosition))b.Position=row.Pos;
        }
        void ClearRows(){
            if(!bound)return;bound=false;
            if(GodotObject.IsInstanceValid(list)){
                list.ChildOrderChanged-=Dirty;
                if(list is VBoxContainer box)box.SortChildren-=Sorted;
            }
            foreach(var row in all)Restore(row);
            all.Clear();shown.Clear();selected=null;xLight=-1;
            if(list is VBoxContainer container && Live(container))container.QueueSort();
        }
        void Arrange(){
            if(arranging||detached||!Live(stage)||!Live(list))return;
            arranging=true;
            try{
                shown.Clear();
                foreach(var a in all)
                    if(Live(a.Item)&&a.Item.Visible&&a.Item.GetParent()==list)shown.Add(a);
                int count=shown.Count;
                lastSize=stage.Size;
                if(count==0||lastSize.X<10||lastSize.Y<10)return;
                float h=lastSize.Y/1080f;
                float width=Math.Min(lastSize.X*.90f,(count==5?1570:1710)*h);
                float span=width/count;
                float x=(lastSize.X-width)*.5f;
                railY=Mathf.Round(lastSize.Y-155*h);
                var toLocal=list.GetGlobalTransformWithCanvas().AffineInverse()*stage.GetGlobalTransformWithCanvas();
                lastOrigin=list.GlobalPosition;
                for(int i=0;i<count;i++){
                    var a=shown[i];var b=a.Item;
                    a.Center=new Vector2(Mathf.Round(x+span*(i+.5f)),railY+47*h);
                    var size=new Vector2(Math.Min(span-5,285*h),108*h);
                    // The scroller uses the unscaled item size to decide if
                    // another row fits. Preserve its measured height.
                    var desired=list is VBoxContainer?b.GetCombinedMinimumSize().Max(size):b.Size.Max(Vector2.One);
                    var scale=size/desired;
                    var where=toLocal*(a.Center-size*.5f);
                    var pos=where-b.PivotOffset*(Vector2.One-scale);
                    a.RailPosition=pos;a.RailScale=scale;
                    if(!b.Size.IsEqualApprox(desired))b.Size=desired;
                    if(!b.Scale.IsEqualApprox(scale))b.Scale=scale;
                    if(!b.Position.IsEqualApprox(pos))b.Position=pos;
                    b.FocusNeighborLeft=b.GetPathTo(shown[(i+count-1)%count].Item);
                    b.FocusNeighborRight=b.GetPathTo(shown[(i+1)%count].Item);
                    if(a.Hint!=null){
                        // Leave the native save data and its visibility tween
                        // untouched. Display the bubble above, beside the card.
                        a.Hint.Position=a.HintPos+new Vector2(134,-345);
                    }
                    a.Weight=Math.Min(1f,span/(265*h));
                }
                if(Live(line))line.QueueRedraw();
            }finally{arranging=false;}
        }
        void UpdateRail(float dt,bool force){
            if(Scrolling){
                if(bound){ClearRows();line.QueueRedraw();}
                ready=true;
                return;
            }
            if(!bound)BindRows();
            if(needsSort){CaptureRows();force=true;}
            if(list is not VBoxContainer){
                // This host has no SortChildren signal. Reapply only after
                // a native reflow, not once per frame.
                if(!lastOrigin.IsEqualApprox(list.GlobalPosition))force=true;
                foreach(var a in shown){
                    if(!Live(a.Item))continue;
                    if(!a.Item.Position.IsEqualApprox(a.RailPosition)||!a.Item.Scale.IsEqualApprox(a.RailScale)){
                        force=true;break;
                    }
                }
            }
            if(force||shown.Count==0||lastSize!=stage.Size)Arrange();
            var over=TitleCursor(main);
            Cell? hot=null,first=null;
            bool dirty=false;
            foreach(var a in shown){
                var item=a.Item;
                if(!Live(item)||!item.IsVisibleInTree()){needsSort=true;continue;}
                if(a.Text!=null){
                    if(a.Text.Visible)a.Text.Hide();
                    var s=a.Text.Text;
                    if(a.Value!=s){a.Value=s;dirty=true;}
                }
                if(!item.IsEnabled)continue;
                first??=a;
                if(over!=null&&(item==over||item.IsAncestorOf(over)))hot=a;
            }
            ready=first!=null;
            var focus=hot??first;
            if(ready&&focus!=null){
                float dest=focus.Center.X;
                xLight=xLight<0||Soft?dest:Mathf.Lerp(xLight,dest,1-MathF.Exp(-dt*24));
                if(Math.Abs(dest-xLight)<.16f)xLight=dest;
            }
            if(selected!=focus||dirty){
                selected=focus;
                stage.SetMeta("ui19_focus",focus?.Item.Name.ToString()??"");
                line.QueueRedraw();
            }
            foreach(var a in shown){
                float target=a==focus?1:0;
                var k=Soft?1:1-MathF.Exp(-dt*(a==focus?23:15));
                a.Light=Mathf.Lerp(a.Light,target,k);
                if(Math.Abs(a.Light-target)<.009f)a.Light=target;
            }
        }
        void DrawBase(Control c,Vector2 s){
            if(submerged||detached||!Live(list))return;
            if(Scrolling){
                var local=c.GetGlobalTransformWithCanvas().AffineInverse()*list.GetGlobalTransformWithCanvas();
                var area=(local*new Rect2(Vector2.Zero,list.Size)).Grow(14);
                c.DrawRect(area,Col("080f26ad"));
                c.DrawRect(area,Col("e4c79169"),false,1.5f);
                return;
            }
            if(shown.Count==0)return;
            float k=s.Y/1080;
            float y=railY;
            // A soft foundation of night behind text and a sharp horizon.
            Color Haze(float v)=>Alpha(Col("060a20"),.82f*v*v*(3-2*v));
            for(int i=0;i<16;i++)VignetteStrip(c,s.X,s.Y-k*325*(1-i/16f),s.Y-k*325*(1-(i+1)/16f),Haze(i/16f),Haze((i+1)/16f));
            var axis=new Vector2(s.X*.26f,s.Y*.19f);
            Light(c,axis,402*k,Col("0c103b"),.64f);
            if(landed&&!Soft){
                // Small independent glints on the actual terminal star and
                // bridge. No camera, cloud or planet is warped in screen space.
                var p=new Vector2(s.X*.724f,s.Y*.069f);
                float u=Wave(t*1.95f);
                Light(c,p,104*k,Gold,.19f+u*.29f);
                Fire(c,p,(42+26*u)*k,Milk,.58f+.39f*u);
                for(int j=0;j<26;j++){
                    float a=j*7.417f;
                    float q=Mathf.PosMod(t*(.052f+.018f*Wave(a))+a,1);
                    float r=.25f+.38f*Wave(a*9.7f);
                    var pt=new Vector2(s.X*r-46*k*q,s.Y*(.86f-q*.30f));
                    float l=MathF.Sin(q*Mathf.Pi);
                    Fire(c,pt,(3+9*Wave(a))*k,Gold,l*.74f);
                }
            }
            float start=shown[0].Center.X-142*k;
            float end=shown[^1].Center.X+142*k;
            for(int i=0;i<80;i++){
                float u=(i+.5f)/80;
                float al=.86f*Mathf.SmoothStep(0,.125f,Math.Min(u,1-u));
                c.DrawLine(new Vector2(Mathf.Lerp(start,end,i/80f),y),new Vector2(Mathf.Lerp(start,end,(i+1)/80f),y),Alpha(Gold,al),1.38f*k,true);
            }
            if(xLight>0&&ready){
                var p=new Vector2(xLight,y);
                Light(c,p,132*k,Col("ffa956"),.42f);
                Fire(c,p,54*k,Col("ffc273"),.91f);
                HaloMark(c,p,19*k,Milk);
                c.DrawLine(p-new Vector2(57*k,0),p+new Vector2(57*k,0),Alpha(Ivory,.82f),1.35f,true);
            }
            foreach(var a in shown){
                if(!Live(a.Item)||!a.Item.Visible)continue;
                var state=a.Light;bool can=a.Item.IsEnabled;
                var p=a.Center;var bead=new Vector2(p.X,y);
                Light(c,bead,(23+26*state)*k,Gold,.38f);
                Fire(c,bead,22*k,Bright,.93f);
                HaloMark(c,bead,7.3f*k,Ivory);
                if(string.IsNullOrWhiteSpace(a.Value))continue;
                var color=can?Col("e6e8fc").Lerp(Col("ffe2a3"),state):Col("9696aa");
                float width=(s.X*.895f/shown.Count-10*k);
                float fs=Zh?51+10*state:44+9*state;
                var at=p+new Vector2(0,9-4*state)*k;
                int point=Math.Max(15,(int)Mathf.Round(fs*a.Weight*k));
                var font=Face(!Zh);
                var extent=font.GetStringSize(a.Value,HorizontalAlignment.Left,-1,point);
                while(point>15&&extent.X>width)extent=font.GetStringSize(a.Value,HorizontalAlignment.Left,-1,--point);
                var baseline=at+new Vector2(-width*.5f,point*.36f);
                c.DrawString(font,baseline+new Vector2(0,3),a.Value,HorizontalAlignment.Center,width,point,Alpha(Ink,.95f));
                c.DrawString(font,baseline,a.Value,HorizontalAlignment.Center,width,point,color);
                if(Live(a.Slot)&&(a.LastPoint!=point||a.LastCenter!=at||a.LastCaption!=a.Value)){
                    a.LastPoint=point;a.LastCenter=at;a.LastCaption=a.Value;
                    a.Slot!.SetMeta("ui19_caption",a.Value);
                    a.Slot.SetMeta("ui19_ink_rect",new Rect2(at.X-extent.X*.5f,baseline.Y-font.GetAscent(point),extent.X,extent.Y));
                }
            }
        }
    }
}

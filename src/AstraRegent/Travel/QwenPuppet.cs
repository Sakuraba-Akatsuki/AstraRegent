using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.Shops;

namespace AstraRegent;

internal static partial class MoonInterface
{
    // Customer and shelf share one performance. Stills are kept for a missing
    // asset or a merchant-only skin on the stock shop floor.
    static partial class QwenPuppet
    {
        sealed class Piece {
            readonly Vector2[] p,uv;
            internal Piece(float w,float h,params Vector2[] points){
                p=points;
                uv=points.Select(v=>new Vector2(v.X/w,v.Y/h)).ToArray();
            }
            internal void Paint(Control c,Texture2D tex,Color? tint=null)=>c.DrawColoredPolygon(p,tint??Colors.White,uv,tex);
        }
        static Piece Cel(params Vector2[] v)=>new(1086,1448,v);
        // Hair stays on one continuous cel all the way from the crown to the
        // waist. Only the hat tassel is detached at its suspension ring.
        static readonly Piece seatedLeft=new(1091,1442,new(443,252),new(475,235),new(505,236),new(516,270),new(502,293),new(467,295));
        static readonly Piece seatedRight=new(1091,1442,new(515,222),new(590,200),new(627,228),new(606,269),new(550,281),new(521,268));
        static readonly Piece seatedMouth=new(1091,1442,new(501,304),new(527,293),new(568,286),new(570,312),new(552,336),new(528,333));
        static readonly Piece leftEye=Cel(
            new(392,331),new(443,305),new(484,302),new(515,347),new(508,398),new(488,419),new(442,404),new(412,394));
        static readonly Piece rightEye=Cel(
            new(540,257),new(606,252),new(655,273),new(670,307),new(642,370),new(608,388),new(573,378),new(547,348));
        static readonly Piece lips=Cel(
            new(497,427),new(543,411),new(600,395),new(623,417),new(603,459),new(568,481),new(522,459));
        // The underpainting continues behind this sleeve through its entire
        // travel. Its lower edge stays below the desk at both camera scales.
        static readonly Piece sleeve=Cel(
            new(59,1448),new(63,1310),new(122,1160),new(184,1021),new(217,959),new(247,920),
            new(254,902),new(300,900),new(302,917),new(331,935),new(365,972),new(393,1019),
            new(405,1055),new(408,1086),new(373,1153),new(332,1275),new(302,1448));
        static readonly Piece hand=Cel(
            new(41,606),new(68,579),new(104,554),new(138,536),new(189,521),new(232,520),
            new(289,527),new(333,539),new(383,569),new(421,600),new(457,641),new(484,685),
            new(504,739),new(513,791),new(510,835),new(499,874),new(480,917),new(305,840),
            new(292,847),new(299,876),new(300,919),new(297,947),new(268,996),new(248,1037),
            new(241,960),new(247,918),new(228,896),new(208,875),new(188,851),new(184,833),new(198,770));

        // The fixed objects are in front of the actor. The book edge and both
        // potion bottles follow their exact silhouettes, not a rectangular mask.
        static readonly Piece boothLip=new(1672,941,
            new(0,624),new(39,624),new(27,614),new(26,603),new(30,591),new(43,580),new(47,578),
            new(46,563),new(47,547),new(69,547),new(70,560),new(69,576),new(84,588),new(90,600),
            new(91,617),new(103,599),new(105,595),new(104,576),new(125,576),new(125,595),new(135,605),
            new(138,624),new(167,624),new(186,611),new(209,609),new(229,605),new(247,603),new(261,604),new(271,610),
            new(280,605),new(292,603),new(308,604),new(333,608),new(361,611),new(365,617),new(373,619),new(377,624),new(482,624),
            new(482,941),new(0,941));
        static Transform2D Translate(Vector2 at)=>new(0,at);
        static Transform2D ScaleAt(Vector2 at,Vector2 scale)=>new(new Vector2(scale.X,0),new Vector2(0,scale.Y),at);
        static Transform2D Turn(Vector2 anchor,float degrees,Vector2 offset=default){
            var m=new Transform2D(Mathf.DegToRad(degrees),Vector2.Zero);
            m.Origin=anchor+offset-m*anchor;
            return m;
        }
        internal static void Draw(Control c,Transform2D pose,QwenPerformance.Pose phase){
            var baseInk=Texture("qwen-under");
            var normal=Texture("qwen");
            var waist=pose*Turn(new(550,1188),phase.Sway+phase.Bow*.65f+phase.Lean,new(0,phase.Breath+phase.Bow*6));
            var chest=waist*Turn(new(554,808),phase.Incline*.68f,new(0,phase.Bow*11));
            c.DrawSetTransformMatrix(chest);
            void Region(Rect2 r)=>c.DrawTextureRectRegion(baseInk,r,r);
            Region(new Rect2(0,0,1086,439));
            Region(new Rect2(331,439,755,86));
            Region(new Rect2(0,525,1086,923));
            c.DrawSetTransformMatrix(chest*Turn(new(307,430),phase.Tassel));
            Region(new Rect2(266,439,65,86));
            c.DrawSetTransformMatrix(chest);
            void Eye(Piece shape,QwenPerformance.Eyes cel){
                if(cel==QwenPerformance.Eyes.Blink)return;
                var tex=cel switch{
                    QwenPerformance.Eyes.Half=>Texture("qwen-half"),
                    QwenPerformance.Eyes.Happy=>Texture("qwen-joy"),
                    _=>normal
                };
                shape.Paint(c,tex);
            }
            Eye(leftEye,phase.Left);Eye(rightEye,phase.Right);
            if(phase.Mouth!=QwenPerformance.Lips.Rest)
                lips.Paint(c,Texture(phase.Mouth==QwenPerformance.Lips.Laugh?"qwen-joy":"qwen-half"));
            var arm=chest*Turn(new(287,1164),phase.Arm);
            c.DrawSetTransformMatrix(arm);
            sleeve.Paint(c,normal);
            c.DrawSetTransformMatrix(arm*Turn(new(273,917),phase.Wrist));
            hand.Paint(c,normal);
            c.DrawSetTransformMatrix(Transform2D.Identity);
        }
        static ShaderMaterial? ink;
        static ShaderMaterial Crisp()=>ink??=new ShaderMaterial{Shader=new Shader{Code="""
            shader_type canvas_item;
            render_mode unshaded;
            varying vec4 tint;
            void vertex(){tint=COLOR;}
            void fragment(){
                COLOR=texture(TEXTURE,UV,-0.38)*tint;
            }
            """}};
        internal static void Seated(Control c,Rect2 bounds,Texture2D portrait,QwenPerformance.Pose phase,bool hot){
            var tint=hot?Colors.White:Col("e8daee");
            c.DrawTextureRect(portrait,bounds,false,tint);
            bool thanking=phase.Age>=0&&phase.Age<1.55f;
            bool blink=phase.Left==QwenPerformance.Eyes.Blink;
            if(!thanking&&!blink)return;
            var light=Texture("qwen-seated");
            c.DrawSetTransformMatrix(ScaleAt(bounds.Position,bounds.Size/new Vector2(1161,1354))*
                ScaleAt(new(89,7),new(.913f,.909f)));
            if(blink||phase.Left==QwenPerformance.Eyes.Happy)seatedLeft.Paint(c,light,tint);
            if(blink||phase.Right==QwenPerformance.Eyes.Happy)seatedRight.Paint(c,light,tint);
            if(phase.Mouth!=QwenPerformance.Lips.Rest)seatedMouth.Paint(c,light,tint);
            c.DrawSetTransformMatrix(Transform2D.Identity);
        }
        internal static void WatchGuest(Lease owner,Control portrait,NMerchantInventory shop){
            var source=tree;
            if(source==null)return;
            portrait.Material=Crisp();
            ulong last=0;
            void Frame(){
                if(!owner.Active||!Live(shop)||shop.IsOpen||!Live(portrait)||!portrait.IsVisibleInTree())return;
                ulong now=Time.GetTicksMsec();
                if(now-last<(Soft?60UL:33UL))return;
                last=now;portrait.QueueRedraw();
            }
            source.ProcessFrame+=Frame;
            owner.Retain(()=>source.ProcessFrame-=Frame);
        }
        internal static void Attach(Lease skin,Control parent,NMerchantInventory shop,bool near,Control? button=null){
            var source=tree;
            if(source==null)return;
            var life=PerformanceOf(shop);
            if(near)SceneStream.Shelf(true);
            QwenRig? actor=null;
            bool failed=false;
            void Fallback(Exception ex){
                failed=true;actor=null;
                GD.Print("QWEN FALLBACK "+(near?"Front":"Side")+" "+ex);
            }
            var layer=skin.Layer(parent,(c,s)=>{
                if(s.Y<=80||s.X<100)return;
                var phase=life.At(Soft,near,button!=null&&AtInk(button));
                if(!failed){
                    try{
                        actor??=new QwenRig(near);
                        actor.Pose(c,Texture(near?"qwen-l2d-front":"qwen-l2d-side"),Soft,phase.Age,life.LastWasPotion,phase.Lean,source.Paused);
                    }catch(Exception ex){Fallback(ex);}
                }
                if(near){
                    var board=ScaleAt(new(s.X*.482f-961,-4),new(1922f/1672,1008f/941));
                    var portrait=Translate(new(s.X*.482f-961+80,154))*ScaleAt(Vector2.Zero,Vector2.One*.408f);
                    if(actor==null)Draw(c,portrait,phase);
                    else{c.DrawSetTransformMatrix(portrait);actor.Draw(c,false);}
                    c.DrawSetTransformMatrix(board);
                    var plate=Texture("purser");
                    boothLip.Paint(c,plate);
                    var frame=new Rect2(461,0,174,941);
                    c.DrawTextureRectRegion(plate,frame,frame);
                    var left=new Rect2(0,0,63,622);
                    c.DrawTextureRectRegion(plate,left,left);
                    if(actor==null)HoldPage(c,s.X*.482f-961+80);
                    else{
                        var platePose=ScaleAt(new(s.X*.482f-961+113,195),new(.38f,.354f));
                        c.DrawSetTransformMatrix(Transform2D.Identity);
                        Contact(c,platePose*new Vector2(635,1314),new(47,8),-.25f,Col("65331f8f"));
                        Contact(c,platePose*new Vector2(714,1285),new(33,7),-.23f,Col("58291e80"));
                        Contact(c,platePose*new Vector2(876,1377),new(47,11),.08f,Col("30122aba"));
                        c.DrawSetTransformMatrix(portrait);
                        actor.Draw(c,true);
                    }
                }else{
                    Greet(c,s,phase,actor);
                }
                c.DrawSetTransformMatrix(Transform2D.Identity);
            },false,false,button);
            if(layer==null)return;
            layer.Name=near?"AstraQwenPortrait":"AstraQwenGreeter";
            layer.TextureFilter=CanvasItem.TextureFilterEnum.LinearWithMipmaps;
            layer.Material=Crisp();
            ulong last=0;
            void Frame(){
                if(!skin.Active||!Live(layer)||!Live(shop)||!layer.IsVisibleInTree()||near!=shop.IsOpen)return;
                ulong now=Time.GetTicksMsec();
                if(now-last<(Soft?60UL:30UL))return;
                last=now;layer.QueueRedraw();
            }
            source.ProcessFrame+=Frame;
            skin.Retain(()=>source.ProcessFrame-=Frame);
        }
    }
}

using Godot;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
namespace AstraRegent;
internal static partial class MoonInterface
{
    static Player? LocalHero(){
        if(run==null||!Live(bar))return null;
        if(LocalContext.NetId is ulong id){
            foreach(var player in run.Players)if(player.NetId==id)return player;
            return null;
        }
        // A disconnected multiplayer lobby may contain only the remote seat.
        return run.Players.Count==1&&MegaCrit.Sts2.Core.Runs.RunManager.Instance.IsSingleplayerOrFakeMultiplayer
            ?run.Players[0]:null;
    }

    static void Strip(Lease skin)
    {
        var top=skin.Host;
        var bg=top.GetNodeOrNull<Control>("BgImage");
        if(bg==null)return;
        skin.Layer(bg,(c,s)=>{
            c.DrawRect(new(0,0,s.X,86),Col("070b20"));
            float w=top.Size.X,start=-bg.Position.X;
            var sky=Texture("dragon-sky");
            c.DrawTextureRectRegion(sky,new Rect2(0,0,s.X,85),new Rect2(546,316,970,175),Col("dcd2ffbd"));
            SkyDots(c,new(s.X,78),180,62,Gold,.52f);
            Line(c,start,2,start+w,2,Col("998bd08b"));
            for(int i=0;i<8;i++)Line(c,start,87+2*i,start+w,87+2*i,Alpha(Ink,.40f-.05f*i),2);
            Line(c,0,83,s.X,83,Col("c2a47a"),1.75f);
            Line(c,0,78,s.X,78,Col("b9908355"));
            for(int i=0;i<19;i++)Star(c,start+i*w/18,83,i%3==0?4.5f:2.7f,Gold);
            float x=start+w*.5f;
            c.DrawPolyline(new Vector2[]{new(x-137,82),new(x-45,86),new(x,98),new(x+45,86),new(x+137,82)},Brass,1.4f,true);
            HaloMark(c,new(x,88),12,Gold,Mathf.Pi/2);
            Fire(c,new(x,88),18,Milk);
            if(!LocalRegent()){
                foreach(string path in new[]{"LeftAlignedStuff/TopBarGold","LeftAlignedStuff/PotionMarginifier","LeftAlignedStuff/RoomIcons","RightAlignedStuff/Deck","RightAlignedStuff/PauseButton"}){
                    var icon=top.GetNodeOrNull<Control>(path);
                    if(icon==null||!icon.IsVisibleInTree())continue;
                    var pos=c.GetGlobalTransformWithCanvas().AffineInverse()*icon.GetGlobalTransformWithCanvas().Origin;
                    float u=pos.X-(path.StartsWith("LeftAligned")?13:0);
                    Line(c,u,18,u,61,Col("e3c7816a"));
                    Star(c,u,39,4.7f,Brass);
                }
            }
        },true);
        foreach(string path in new[]{"RightAlignedStuff/Map","RightAlignedStuff/Deck","RightAlignedStuff/PauseButton"}){
            var button=top.GetNodeOrNull<Control>(path);
            if(button==null)continue;
            skin.Layer(button,(c,s)=>{
                if(!Hover(button))return;
                Light(c,s*.5f,57,Gold,.55f);Rosette(c,s*.5f,33,Gold,4);
            },false,true,button);
        }
    }
    static void Energy(Lease skin){
        var widget=skin.Host;
        var layers=widget.GetNodeOrNull<Control>("Layers");
        if(layers==null)return;
        bool themed=LocalRegent()&&AstraSettings.Current.EnableEnergyOrb;
        if(!themed)skin.Layer(layers,(c,s)=>{
            Compass(c,s/2,77,.92f,.04f);
            Light(c,s/2,96,Col("ad8efe"),.27f);
        });
        int previous=-1;float changed=0;
        Animated(skin,layers,(c,s,t)=>{
            var live=LocalHero()?.PlayerCombatState;
            if(live==null||s.X<44||s.Y<44)return;
            int now=live.Energy;
            if(previous!=now){
                previous=now;changed=t;
                c.SetMeta("ui16_energy",now);
            }
            var center=s*.5f;
            int count=Math.Max(now,live.MaxEnergy);
            if(count is <=0 or >12||now<0)return;
            float radius=Math.Max(s.X,s.Y)*.5f+32;
            float spread=Mathf.Clamp(.48f*(count-1)+.18f,.65f,2.36f);
            float start=-Mathf.Pi/2-spread*.5f;
            c.DrawArc(center,radius,start-.18f,start+spread+.18f,50,Alpha(Ink,.9f),4,true);
            c.DrawArc(center,radius,start-.18f,start+spread+.18f,50,Brass,1.3f,true);
            float pulse=1-Mathf.Clamp((t-changed)/.4f,0,1);
            for(int i=0;i<count;i++){
                var at=center+Vector2.FromAngle(start+spread*(count==1?.5f:i/(float)(count-1)))*radius;
                bool lit=i<now;
                float r=count>8?6:8;
                if(lit)Light(c,at,19+5*Wave(t*1.7f+i),Gold,.39f);
                Vector2 top=at-new Vector2(0,r*1.28f),bot=at+new Vector2(0,r*1.28f);
                var left=at-new Vector2(r,0);var right=at+new Vector2(r,0);
                c.DrawColoredPolygon(new[]{left,top,right,bot},lit?Gold:Ink);
                c.DrawPolyline(new[]{left,top,right,bot,left},lit?Ivory:Brass,1.4f,true);
                if(lit){
                    c.DrawColoredPolygon(new[]{top,right,bot,at},Col("bf843f"));
                    Fire(c,at,r*1.35f,Milk);
                }else if(i==now&&pulse>0&&!Soft){
                    var p=at-new Vector2(0,(1-pulse)*35);
                    Fire(c,p,r*1.7f,Milk,pulse);
                }
            }
        },false,24);
    }
    static void EndButton(Lease skin,bool regent)
    {
        var button=skin.Host;
        var image=button.GetNodeOrNull<Control>("Visuals/Image");
        if(image==null)return;
        if(!regent){
            skin.Layer(image,(c,s)=>{
                bool over=Hover(button);var p=s/2;
                Light(c,p,126,Col("725ac3"),over?.75f:.37f);
                var r=new Rect2(2,23,s.X-4,s.Y-46);
                Box(c,r,over?Col("50406c"):Col("171635"),Gold,30);
                Box(c,r.Grow(-6),Colors.Transparent,Col("e1cdff5c"),26);
                foreach(int d in new[]{1,-1}){
                    Vector2 V(float x,float y)=>p+new Vector2(x*d,y);
                    var w1=new Vector2[]{V(5,-38),V(31,-54),V(74,-49),V(113,-58),V(98,-43),V(112,-47),V(92,-32)};
                    c.DrawPolyline(w1,Gold,1.75f,true);
                    c.DrawColoredPolygon(new[]{V(44,-44),V(87,-48),V(106,-53),V(92,-44)},Alpha(Gold,.77f));
                    HaloMark(c,V(109,0),9,Gold,Mathf.Pi/2);
                    Line(c,V(19,40).X,p.Y+40,V(58,46).X,p.Y+46,Brass);
                }
                Star(c,p.X,p.Y+42,8,Gold);
            },true,true,button);
        }
        Animated(skin,image,(c,s,t)=>{
            if(regent&&c.GetParent()?.GetNodeOrNull<CanvasItem>("AstraFace")!=null)return;
            float x=s.X/2,y=21;
            c.DrawCircle(new(x,y),21,Ink);
            Rosette(c,new(x,y),20,Gold,4,t*.35f);
            HaloMark(c,new(x,y),14,Gold,-Mathf.Pi/2);
            Fire(c,new(x,y),23,Milk,.51f+.28f*Wave(2*t));
        },true,22);
        skin.ColorText(button.GetNodeOrNull<Control>("Visuals/Label"),Ivory);
    }
    static void Turn(Lease skin)
    {
        var n=skin.Host;
        var label=n.GetNodeOrNull<Control>("Label");
        if(label==null)return;
        bool enemy=n.GetType().Name=="NEnemyTurnBanner";
        var tone=enemy?Col("f79981"):Bright;
        skin.ColorText(label,tone);skin.ColorText(n.GetNodeOrNull<Control>("TurnNumber"),Lilac);
        skin.Layer(label,(c,s)=>{
            var center=s*.5f;
            float a=label.SelfModulate.A;
            if(a<.05f)return;
            Tracery(c,center,539,281,41,Alpha(tone,a*.9f));
            HaloMark(c,center-new Vector2(0,91),22,Alpha(tone,a),-Mathf.Pi/2);
        });
    }
}

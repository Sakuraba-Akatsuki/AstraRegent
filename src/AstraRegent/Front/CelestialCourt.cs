using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static void PortraitPage(Lease skin)
    {
        var n=skin.Host;
        var info=n.GetNodeOrNull<Control>("InfoPanel");
        if(info!=null&&info.GetNodeOrNull<Control>("NinePatchRect") is {} bg){
            skin.Tint(bg,Colors.Transparent);
            skin.Layer(info,(c,s)=>{
                if(!Live(bg)||!bg.Visible)return;
                var r=bg.GetRect().GrowIndividual(15,16,14,12);
                var mid=r.GetCenter();float x=r.Position.X,y=r.Position.Y,u=r.End.X,b=r.End.Y;
                Light(c,mid,446,Col("080c21"),.80f);
                Box(c,r,Col("090d25e3"),Col("dabc806b"),31);
                Box(c,r.Grow(-8),Colors.Transparent,Col("c3b3e728"),24);
                var spine=new Vector2(x+35,mid.Y);
                Line(c,spine.X,y+64,spine.X,b-64,Brass);
                Star(c,spine.X,y+54,9,Gold);Star(c,spine.X,b-54,9,Gold);
                HaloMark(c,spine,14,Milk,Mathf.Pi/2);
                foreach(float dy in new[]{y,b}){
                    Line(c,x+40,dy,x+143,dy,Gold,1.6f);Line(c,u-143,dy,u-40,dy,Gold,1.6f);
                    Star(c,x+148,dy,4,Gold);Star(c,u-148,dy,4,Gold);
                }
                HaloMark(c,new(mid.X,b),12,Gold,Mathf.Pi/2);
                Light(c,new(mid.X,y+56),212,Col("867dc8"),.18f);
            });
            if(info.GetNodeOrNull<Label>("VBoxContainer/Name") is {} label){
                skin.Tint(label,Colors.Transparent);
                Animated(skin,label,(c,s,t)=>{
                    var display=label.Text;
                    if(string.IsNullOrWhiteSpace(display))return;
                    bool queen=display.Contains("星穹龙姬")||display.StartsWith("Astra");
                    string heading=queen&&Zh?"星穹龙姬":display;
                    float y=s.Y*.40f;
                    Print(c,new(-6,y),heading,queen?72:64,s.X*.95f,Milk,false,HorizontalAlignment.Left);
                    Line(c,-6,y+47,s.X-31,y+47,Brass);
                    Star(c,s.X-28,y+47,6,Gold);

                },true,10);
            }
            Animated(skin,info,(c,s,t)=>{
                if(!Live(bg)||!bg.Visible||n.GetNodeOrNull<Control>("RemotePlayerContainer")?.IsVisibleInTree()==true||
                    n.GetNodeOrNull<Control>("AstraWardrobe/Panel")?.IsVisibleInTree()==true)return;
                var at=bg.GetRect().GetCenter();at.Y=bg.Position.Y-74;
                var spin=t*.18f;
                Light(c,at,103,Col("9a8feb"),.28f);
                Rosette(c,at,55,Brass,6,spin);
                c.DrawArc(at,47,.35f+spin,5.35f+spin,61,Gold,1.25f,true);
                Ellipse(c,at,new(85,26),-.36f,Alpha(Gold,.88f));
                var bead=at+(Vector2.FromAngle(t*.53f)*new Vector2(85,26)).Rotated(-.36f);
                Fire(c,bead,19,Bright);
                HaloMark(c,at,33,Gold,Mathf.Pi/2);
                Fire(c,at,25,Milk);
                foreach(int d in new[]{1,-1}){
                    var end=at+new Vector2(d*274,0);
                    Line(c,at.X+d*77,at.Y,end.X,end.Y,Brass,1.1f);
                    Star(c,end.X,end.Y,5,Gold);
                    var a=at+new Vector2(d*109,-13);
                    var b=at+new Vector2(d*158,-33);
                    var z=at+new Vector2(d*215,-27);
                    c.DrawPolyline(new[]{at+new Vector2(d*57,0),a,b,z,end},Alpha(Brass,.73f),1.2f,true);
                    foreach(var q in new[]{a,b,z})Fire(c,q,q==b?14:7,Milk);
                }
            },true,24);
        }
        if(n.GetNodeOrNull<Control>("CharSelectButtons") is {} rail){
            InstallCameoMotion(skin,rail);
            Animated(skin,rail,(c,s,t)=>{
                var block=rail.GetNodeOrNull<Control>("ButtonContainer");
                if(block==null||block.Size.X<10)return;
                var rect=block.GetRect().GrowIndividual(22,9,22,12);
                Box(c,rect,Col("090d23d6"),Col("d4b579a7"),26);
                foreach(int d in new[]{1,-1}){
                    var mid=rect.GetCenter()+new Vector2(d*rect.Size.X/2,0);
                    var tip=mid+new Vector2(d*83,0);
                    Line(c,mid.X,mid.Y,tip.X,tip.Y,Brass);
                    foreach(float height in new[]{-1,1}){
                        c.DrawPolyline(new[]{mid+new Vector2(0,32*height),mid+new Vector2(d*29,9*height),tip},Brass,1.25f,true);
                    }
                    Fire(c,tip,14,Gold);HaloMark(c,mid,13,Gold,Mathf.Pi/2);
                }
            },true,10);
        }
    }
    static void Cameo(Lease skin){
        var n=(NCharacterSelectButton)skin.Host;
        var cameo=new CourtCameo(skin,n);
        courtFaces[n]=cameo;
        skin.Retain(()=>{
            cameo.Reset();
            courtFaces.Remove(n);
        });
    }
}

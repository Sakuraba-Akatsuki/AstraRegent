using Godot;
using System.Globalization;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class ScopeSession
    {
        static GradientTexture2D? memberBand,memberBandLit;
        static GradientTexture2D RibbonLight(bool own){
            var old=own?memberBandLit:memberBand;
            if(GodotObject.IsInstanceValid(old))return old!;
            var stops=new Gradient{Offsets=new float[]{0,.07f,.22f,.77f,.935f,1},
                Colors=own?new[]{Col("201c3500"),Col("322946ed"),Col("312941ed"),Col("171d36ee"),Col("202442ec"),Col("1e203600")}:
                 new[]{Col("0c102700"),Col("0b132ee8"),Col("101832ee"),Col("0a1029e5"),Col("12182ceb"),Col("0a102900")}};
            var value=new GradientTexture2D{Gradient=stops,Width=384,Height=8,FillFrom=new(0,.5f),FillTo=new(1,.5f)};
            if(own)memberBandLit=value;else memberBand=value;
            return value;
        }
        float HeaderY=>RowCenter(0).Y-(custom?65:69);
        void CrewBack(Control c){
            if(occupied==0)return;
            c.DrawSetTransform(origin);
            var first=RowCenter(0);float titleX=first.X-26;
            float headWidth=custom?691:400;
            float bar=HeaderY;
            c.DrawTextureRect(RibbonLight(false),new Rect2(titleX-33,bar-23,headWidth+67,48),false,Alpha(Colors.White,.93f));
            // The four stars of the small crest indicate how many people are ready.
            for(int i=0;i<occupied;i++){
                var p=RowCenter(i);var u=crew[i];
                var rect=new Rect2(p.X-iconRadius-21,p.Y-cardH/2,rowWidth+47,cardH);
                c.DrawTextureRect(RibbonLight(u.Local),rect,false);
                float x=p.X+iconRadius-10,stop=p.X+rowWidth-iconRadius-8;
                float y=p.Y+cardH*.50f;
                var goldLine=u.Local?Alpha(Gold,.8f):Alpha(Brass,.48f);
                Line(c,x,y,stop-14,y,goldLine,1.1f);
                Line(c,x+6,y+3,x+47,y+3,Alpha(u.Local?Gold:Brass,.51f));
                if(u.Ready){
                    Line(c,stop-20,y-3,stop-13,y-3,Alpha(mint,.91f));
                    Line(c,stop-13,y-3,stop-4,y-12,Alpha(mint,.92f));
                }
                Line(c,stop-14,y,stop,y-13,goldLine,1.1f);
                if(u.Local){
                    float a=p.Y-cardH*.5f;
                    Line(c,x,a,stop-30,a,Alpha(Gold,.77f),1.14f);
                    Line(c,stop-30,a,stop-12,a+6,Alpha(Gold,.6f),1.14f);
                    Star(c,x+49,a,4.5f,Gold);
                }
                if(!custom&&i<occupied-1){
                    var v=RowCenter(i+1);
                    Line(c,p.X,p.Y,v.X,v.Y,Alpha(Gold,.76f),1.7f);
                    Star(c,p.X,(p.Y+v.Y)/2,5,Gold);
                }
                c.DrawCircle(p,iconRadius+4.6f,Col("0b0e20"));
                if(!u.Portrait!.Visible)Star(c,p.X,p.Y,14,Gold);
            }
        }
        static string ShortName(string text,int width,int size){
            var value=text.Replace('\r',' ').Replace('\n',' ').Replace('\t',' ').Trim();
            var f=Face(false);
            if(f.GetStringSize(value,HorizontalAlignment.Left,-1,size).X<=width)return value;
            var offsets=StringInfo.ParseCombiningCharacters(value);
            int a=0,b=offsets.Length;
            while(b-a>1){
                int i=(a+b)/2;
                if(f.GetStringSize(value[..offsets[i]]+"…",HorizontalAlignment.Left,-1,size).X>width)b=i;
                else a=i;
            }
            return value[..offsets[a]].TrimEnd()+"…";
        }
        static void LeaderMark(Control c,Vector2 p){
            var crown=new Vector2[]{p+new Vector2(-15,-6),p+new Vector2(-6,0),p+new Vector2(0,-10),
                p+new Vector2(6,0),p+new Vector2(15,-6),p+new Vector2(11,6),p+new Vector2(-11,6)};
            c.DrawColoredPolygon(crown,Col("332238"));c.DrawPolyline(crown,Gold,2,true);
            Line(c,p.X-11,p.Y+6,p.X+11,p.Y+6,Gold,2);
            Star(c,p.X,p.Y-.2f,4,Milk);
        }
        void SeatGem(Control c,Vector2 mid,int slot,float r){
            var hue=ribbons[slot];
            c.DrawCircle(mid,r,Col("0b1027"));c.DrawArc(mid,r,0,Mathf.Tau,40,hue,1.7f,true);
            Print(c,mid-new Vector2(0,.78f),(slot+1).ToString(),(int)(r*1.36f),r*1.7f,hue,true);
        }
        void CrewFront(Control c){
            if(occupied==0)return;
            c.DrawSetTransform(origin);
            var first=RowCenter(0);float left=first.X-27,y=HeaderY;
            float w=custom?692:402,right=left+w;
            Star(c,left+3,y,8,Gold);
            Print(c,new(left+23,y),Zh?"队  伍":"Party",23,94,Gold,!Zh,HorizontalAlignment.Left);
            Line(c,left+107,y,right-181,y,Alpha(Gold,.51f),1.1f);
            float a=right-171;
            for(int n=0;n<occupied;n++){
                var tone=n<prepared?mint:Col("ab9b88");
                var mid=new Vector2(a+n*13,y);
                if(n<prepared){Star(c,mid.X,y,6,tone);Light(c,mid,9,mint,.42f);}
                else c.DrawArc(mid,4,0,Mathf.Tau,5,tone,1.1f,true);
            }
            string title=Zh?$"已准备  {prepared}/{occupied}":$"{prepared}/{occupied}  Ready";
            Print(c,new(right-57,y),title,21,115,prepared>0?mint:Milk,!Zh);
            for(int j=0;j<occupied;j++){
                var u=crew[j];var p=RowCenter(j);var r=iconRadius;
                var slotColor=ribbons[u.Slot];
                var tone=u.Lost?Col("ffab97"):u.Ready?mint:u.Local?Gold:Col("c9d0e2");
                bool over=Live(u.Native)&&Hover(u.Native!);
                float glint=Soft?0:1-Ramp(.02f,.58f,seconds-u.Pulse);
                c.DrawArc(p,r+.5f,0,Mathf.Tau,72,Alpha(slotColor,.86f),1.86f,true);
                c.DrawArc(p,r+4.6f,-2.78f,2.13f,64,u.Ready?mint:Alpha(slotColor,u.Local?.96f:.68f),u.Ready?2.1f:1.13f,true);
                c.DrawArc(p,r+4.6f,2.28f,3.32f,24,slotColor,1.1f,true);
                if(over||glint>.01f){
                    Light(c,p,r+25,tone,over?.21f:glint*.3f);
                    c.DrawArc(p,r+6+(1-glint)*4,-1.57f,3.94f,72,Alpha(tone,over?.85f:glint),1.7f,true);
                }
                if(u.Leader)LeaderMark(c,p-Vector2.Down*(r+.7f));
                SeatGem(c,p+new Vector2(.78f*r,.75f*r),u.Slot,custom?11.5f:12.5f);
                float label=p.X+r+20,stop=p.X+rowWidth-r-11;
                float status=stop-(custom?51:57);
                float line1=p.Y-15,line2=p.Y+15;
                int fontSize=custom?23:26;
                float start=label;
                if(u.Local){
                    float width=Zh?31:44;
                    Box(c,new Rect2(start,line1-12,width,25),Col("52432f"),Gold,5);
                    Print(c,new Vector2(start+width/2,line1-1),Zh?"我":"You",17,width-3,Milk,!Zh);
                    start+=width+8;
                }
                int remaining=(int)(status-start-(custom?45:55));
                Print(c,new Vector2(start,line1),ShortName(u.Display,remaining-3,fontSize),fontSize,remaining,u.Local?Bright:Milk,false,HorizontalAlignment.Left);
                var role=u.Role+(u.Leader?(Zh?"  ·  房主":"  ·  Host"):"");
                int roleWidth=(int)(status-label-(custom?44:55));
                Print(c,new Vector2(label,line2),ShortName(role,roleWidth-3,20),20,roleWidth,u.Leader?Gold:Col("cbd0ea"),false,HorizontalAlignment.Left);
                var x=status-28;
                if(u.Ready&&!u.Lost){
                   Light(c,new(x,p.Y),21,mint,.37f);
                   c.DrawPolyline(new[]{new Vector2(x-9,p.Y),new Vector2(x-3,p.Y+6),new Vector2(x+9,p.Y-7)},mint,3.1f,true);
                }else if(u.Lost){
                   Line(c,x-7,p.Y,x+7,p.Y,tone,2.54f);
                }else{
                   c.DrawArc(new(x,p.Y),7.4f,0,Mathf.Tau,5,Alpha(tone,.83f),1.6f,true);
                   c.DrawCircle(new(x,p.Y),1.75f,Alpha(tone,.68f));
                }
                var state=u.Lost?(Zh?"已断开":"Offline"):u.Ready?(Zh?"已准备":"Ready"):(Zh?"选择中":"Picking");
                Print(c,new Vector2(status-10,p.Y),state,custom?18:20,custom?65:78,tone,!Zh,HorizontalAlignment.Left);
                if(glint>.025f){
                    var at=p.X+40+(rowWidth-120)*(1-glint);
                    Fire(c,new Vector2(at,p.Y+cardH/2),17,tone,glint*.95f);
                }
            }
            if(occupied==1&&!hasInvite){
                Print(c,first+new Vector2(52,74),Zh?"等待队友加入…":"Waiting for teammates…",20,293,Pearl,!Zh,HorizontalAlignment.Left);
            }
            for(int i=pageStart;i<pageEnd;i++){
                int n=0;
                for(int k=0;k<occupied;k++)if(!crew[k].Local&&crew[k].Hero==i)n++;
                if(n==0)continue;
                var point=Seat(i);int j=0;
                for(int k=0;k<occupied;k++){
                    var u=crew[k];if(u.Local||u.Hero!=i)continue;
                    var tip=point+new Vector2(Radius(i)+7,(j++-(n-1)*.5f)*30);
                    SeatGem(c,tip,u.Slot,13);
                }
            }
            if(waiting){
                var at=WaitAt();
                float width=custom?320:Zh?371:405;
                c.DrawTextureRect(RibbonLight(false),new Rect2(at-new Vector2(width/2,24),new Vector2(width,48)),false);
                if(!custom)Line(c,at.X-width*.34f,at.Y+25,at.X+width*.34f,at.Y+25,Alpha(mint,.56f));
                if(!custom){Star(c,at.X-width*.34f,at.Y+25,6,mint);Star(c,at.X+width*.34f,at.Y+25,6,mint);}
                Print(c,at,Zh?"已准备，等待队友…":"Ready · Waiting for others…",custom?20:24,width*.86f,mint,!Zh);
            }
            var local=waiting?new Vector2(94,879):new Vector2(1829,879);
            var face=Ctrl(waiting?"UnreadyButton":"ConfirmButton");
            if(face?.IsVisibleInTree()==true&&face.GetGlobalRect().Intersects(page.GetGlobalRect())){
                Print(c,local,waiting?(Zh?"取消准备":"Unready"):(Zh?"准  备":"Ready"),26,151,Milk,!Zh);
            }
        }
    }
}

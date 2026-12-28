using Godot;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
namespace AstraRegent;
internal static partial class MoonInterface
{
    sealed partial class ScopeSession{
        // Name length and the wardrobe affordance only. The art follows the same route for every hero.
        bool astraInfo=>target==2&&!abyss&&!blitz&&!custom&&AstraSettings.Current.CharacterLayer&&AstraSettings.Current.EnableCharSelect;
        Vector2 Seat(int i){
            if(!OnPage(i))return new Vector2(-4096,-4096);
            var n=pageEnd-pageStart;
            i-=pageStart;
            var angle=Mathf.DegToRad(180+Math.Min(21,3.5f*(n-1))*(1-2f*i/Math.Max(1,n-1)));
            return new Vector2(945,479)+Vector2.FromAngle(angle)*865;
        }
        void AddPort(int index){
            var seat=seats[index];
            var mask=LensMaterial(ref faceGlass,PortraitMask);
            var port=Layer(world!,"AstraPort"+index,new Control{Material=mask},false);
            ports.Add(port);masks.Add(mask);
            port.Draw+=()=>{
                if(!ready||!Live(seat)||!Live(port))return;
                var item=seat.GetNodeOrNull<TextureRect>("MarginContainer/Mask/Icon");
                if(item?.Texture is not {} tex||seat.IsLocked)return;
                var s=tex.GetSize();
                float side=Math.Min(s.X,s.Y)*.91f;
                var local=new Vector2(s.X*.5f,Math.Clamp(s.Y*(seat.IsRandom?.49f:.41f),side/2,s.Y-side/2));
                var color=seat.IsSelected?Colors.White:Hover(seat)?new Color(1,1,.98f):Col("b4b8cbed");
                port.DrawTextureRectRegion(tex,new Rect2(Vector2.Zero,port.Size),new Rect2(local-Vector2.One*(side/2),Vector2.One*side),color);
            };
        }
        int overIndex=-1;
        float upper;
        void Layout(int idx){
            int hover=-1;
            for(int j=0;j<seats.Count;j++){
                var b=seats[j];var port=ports[j];
                if(!OnPage(j)){
                    if(port.Visible)port.Hide();
                    Place(b,new(-4096,-4096),Vector2.One,true);
                    continue;
                }
                if(!port.Visible){port.Show();port.QueueRedraw();}
                if(Hover(b))hover=j;
                var hit=pageEnd-pageStart>7?83:94;
                var point=Seat(j);
                if(b.Size.X>1&&b.Size.Y>1)Place(b,point,new Vector2(hit/b.Size.X,hit/b.Size.Y),true);
                var native=b.GetNodeOrNull<Control>("MarginContainer");
                if(b.IsLocked||b.GetNodeOrNull<TextureRect>("MarginContainer/Mask/Icon")?.Texture!=null)Mute(native);
                else Unmute(native);
                float r=Radius(j)-8;
                var loc=origin+point-Vector2.One*r;
                bool fresh=port.Size.X!=r*2||port.Position!=loc;
                if(fresh){port.Position=loc;port.Size=Vector2.One*(r*2);masks[j].SetShaderParameter("radius",r);}
                if(fresh||overIndex==j||Hover(b)||time<.075f)port.QueueRedraw();
            }
            overIndex=hover;
            if(!custom&&!abyss){
                if(blitz)Place(Ctrl("UnderConstruction"),new(652,90),Vector2.One);
                var hp=Ctrl("InfoPanel/VBoxContainer/HpGoldSpacer/HpGold");
                var relic=Ctrl("InfoPanel/VBoxContainer/Relic");
                if(time<.145f){Mute(hp);Mute(relic);}
                else {Unmute(hp);Unmute(relic);}
                bool special=astraInfo;
                float x=special?304:262;
                float y=special?654:687;
                if(upper!=y){upper=y;ink!.QueueRedraw();}
                Place(hp,new(x+(Zh?378:426),y+57),new(.96f,.96f));
                Place(relic,new(x,y+(special?193:210)),new(.95f,.95f));
                // The game captures the panel's current Y for its next character-change tween.
                // Leave that animation root alone. Only relocate the native content and arrows.
                Place(Ctrl("AscensionPanel/HBoxContainer"),new(972,993),new(.72f,.72f),true);
                if(multiplayer)TeamWardrobe();
                else{
                var closet=Ctrl("AstraWardrobe");var speed=Ctrl("AstraWardrobe/AstraFinisherRates");
                if(inPanel){
                   Place(closet,new(264,156),Vector2.One);
                   Place(speed,new(264,422),Vector2.One);
                }else{
                   Release(speed);Release(closet);
                }
                var open=Ctrl("AstraWardrobe/Compact");
                if(open!=null&&open.IsVisibleInTree()){
                    if(inPanel)Place(open,new(559,166),Vector2.One);
                    else Place(open,new(305,993),new(.97f,.97f));
                }else Release(open);
                }
            }else if(abyss){
                Place(Ctrl("ScoreContainer"),new(303,984),Vector2.One);
                Place(Ctrl("RotatingTickbox"),new(1053,967),Vector2.One,true);
            }
            // Keep the image, hotkey, retained focus and native button logic together.
            foreach(string name in new[]{"BackButton","ConfirmButton","UnreadyButton"}){
                var nav=Ctrl(name);
                if(nav==null||!nav.IsVisibleInTree())continue;
                var nativePos=nav.Position-origin;
                Place(nav,new Vector2(nativePos.X,917),Vector2.One);
            }
        }
        float Radius(int j)=>pageEnd-pageStart>7?(j==latest?45:39):j==latest?52:44;
        void PaintArc(Control c){
            c.DrawSetTransform(origin);
            float a=Mathf.DegToRad(155.65f),b=Mathf.DegToRad(204.35f);
            var center=new Vector2(945,479);
            foreach(float radius in new[]{812f,919f})
               c.DrawArc(center,radius,a,b,112,Alpha(Gold,radius==865?.88f:.66f),radius==865?1.67f:1.18f,true);
            for(int j=0;j<185;j++){
                var q=Vector2.FromAngle(Mathf.DegToRad(159+42*j/184f));
                c.DrawLine(center+q*919,center+q*(j%10==0?932:j%5==0?926:922),Alpha(Gold,j%10==0?.99f:.57f),1,true);
            }
            // Keep the arc behind the actual portraits by redrawing only the short gaps at centre radius.
            if(pageCount>1)Print(c,new(164,111),$"{pageIndex+1} / {pageCount}",23,125,Gold,true);
            for(int j=pageStart;j<pageEnd;j++){
                var p=Seat(j);float r=Radius(j);
                var lit=j==latest;bool locked=seats[j].IsLocked;
                if(j>pageStart){
                    var pp=Seat(j-1);var dir=(pp-p).Normalized();
                    c.DrawLine(p+dir*r,pp-dir*Radius(j-1),Brass,1.33f,true);
                    Fire(c,p.Lerp(pp,.5f),15,Gold,.85f);
                }
                c.DrawArc(p,r-4,0,Mathf.Tau,76,Col("191b31"),8,true);
                c.DrawArc(p,r-1.2f,0,Mathf.Tau,76,lit||j==overIndex?Bright:Brass,lit?2.9f:1.77f,true);
                c.DrawArc(p,r-5,0,Mathf.Tau,76,lit?Col("efb56a"):Col("987042"),1.5f,true);
                c.DrawArc(p,r-7.7f,0,Mathf.Tau,76,lit?Milk:Brass,1.25f,true);
                if(lit){
                    var top=p-new Vector2(0,r-1);
                    Star(c,top.X,top.Y,14,Gold);Light(c,top,32,Gold,.66f);Fire(c,top,19,Milk,.94f);
                    foreach(int side in new[]{-1,1})Star(c,p.X+side*r,p.Y,6,Gold);
                }
                if(j==overIndex&&!locked){
                    c.DrawArc(p,r+1,Mathf.Pi+.24f,Mathf.Tau-.24f,40,Alpha(Milk,.95f),2.43f,true);
                    Fire(c,p+new Vector2(0,r),17,Gold);
                }
                if(abyss&&seats[j].IsRandom&&!locked){
                    var cap=p+new Vector2(r*.63f,r*.63f);
                    c.DrawCircle(cap,17,Col("121631"));
                    c.DrawArc(cap,10,.12f,5.85f,40,Gold,2.1f,true);
                    c.DrawColoredPolygon(new[]{cap+new Vector2(5,-12),cap+new Vector2(15,-9),cap+new Vector2(9,-1)},Gold);
                }
                if(locked){
                    c.DrawCircle(p,r-8,Col("131729"));
                    c.DrawArc(p-new Vector2(0,6),10,Mathf.Pi,Mathf.Tau,30,Brass,3,true);
                    Box(c,new Rect2(p-new Vector2(14,6),new Vector2(28,20)),Ink,Brass,4);
                    Star(c,p.X,p.Y+4,4,Gold);
                }
            }
        }
        void Description(Control c,string text,Vector2 p,float width){
            text=text.Replace("\n"," ").Trim();
            if(astraInfo&&text.IndexOf('。') is int split&&split>0)text=text[..(split+1)];
            if(string.IsNullOrEmpty(text))return;
            int size=Zh?23:22;
            var font=Face(!Zh);
            var len=font.GetStringSize(text,HorizontalAlignment.Left,-1,size).X;
            int lines=2;
            while(len>width*lines&&size>17){size--;len=font.GetStringSize(text,HorizontalAlignment.Left,-1,size).X;}
            if(len<=width){Print(c,p,text,size,width,Pearl,!Zh,HorizontalAlignment.Left);return;}
            int cut=Math.Clamp((int)(width/len*text.Length),1,text.Length-1);
            if(!Zh&&text.LastIndexOf(' ',cut) is int space&&space>cut*.6f)cut=space;
            Print(c,p,text.Substring(0,cut),size,width,Pearl,!Zh,HorizontalAlignment.Left);
            Print(c,p+Vector2.Down*34,text.Substring(cut).TrimStart(),size,width,Pearl,!Zh,HorizontalAlignment.Left);
        }
        void PaintHeading(Control c){
            c.DrawSetTransform(origin);
                var focus=new Vector2(80,67);
                c.DrawArc(focus,22,0,Mathf.Tau,64,Gold,1.54f,true);
                c.DrawArc(focus,19,0,Mathf.Tau,64,Brass,1,true);
                Ellipse(c,focus,new Vector2(32,10),-.52f,Gold,1.3f);
                Star(c,80,67,17,Gold);Fire(c,new Vector2(56,73),10,Milk);
                Print(c,new Vector2(130,66),Zh?"选择角色":"Choose character",34,Zh?167:300,Milk,!Zh,HorizontalAlignment.Left);
                float v=Zh?306:453;
                Line(c,v,68,v+50,68,Brass,1.38f);Star(c,v+51,68,5,Gold);
                Print(c,new Vector2(v+68,66),Zh?WorldTitles[mode]:WorldEn[mode],24,235,Gold,!Zh,HorizontalAlignment.Left);
        }
        void PaintInfo(Control c){
            // Let the portrait and the native name carry the identity. The telescope
            // keeps its star chart, including on pages with no native info panel.
            if(custom||abyss||(multiplayer&&inPanel))return;
            c.DrawSetTransform(origin);
            var label=Find<Label>("InfoPanel/VBoxContainer/Name");
            if(label==null||!label.IsVisibleInTree()||string.IsNullOrWhiteSpace(label.Text))return;
            float x=astraInfo?304:262,y=astraInfo?654:687;
            var name=astraInfo&&Zh&&label.Text.Contains("星穹龙姬")?"星穹龙姬":label.Text;
            Print(c,new Vector2(x-2,y+74),name,70,Zh?351:403,Milk,!Zh,HorizontalAlignment.Left);
            Line(c,x,y+124,x+628,y+124,Brass,1.11f);
            Star(c,x+5,y+124,5,Gold);
            c.DrawArc(new(x+521,y+124),6,0,Mathf.Tau,4,Gold,1.1f,true);
            var intro=Find<RichTextLabel>("InfoPanel/VBoxContainer/DescriptionLabel");
            if(intro!=null)Description(c,intro.GetParsedText(),new Vector2(x+2,y+151),675);
            var asc=Ctrl("AscensionPanel");
            if(asc!=null&&asc.IsVisibleInTree()){
                Box(c,new Rect2(737,950,478,86),Col("090e2099"),Col("c8a77686"),24);
            }
        }
    }
}

using Godot;
namespace AstraRegent;
internal static partial class MoonInterface
{
    static void Camp(Lease skin){
        var root=skin.Host;
        var header=root.GetNodeOrNull<Control>("ChoicesScreen/Header");
        if(root.GetNodeOrNull<Control>("BgContainer") is not {} place)return;
        WatchHearth(skin,place);
        // Preserve the native campfire, its light, player rigs and actual choices.
        // The environment, logs and their old projected shadows form one visual set.
        foreach(var scene in place.GetChildren().OfType<Control>()){
            if(scene.GetNodeOrNull<Control>("RestSiteLighting") is not {} lights)continue;
            foreach(var obj in scene.GetChildren().OfType<CanvasItem>()){
                var key=obj.Name.ToString();
                if(obj==lights||key.StartsWith("RestSiteFireLogs"))continue;
                if(obj is TextureRect or Sprite2D or GpuParticles2D or CpuParticles2D||key=="overlay_vfx")Stow(skin,obj);
            }
            foreach(var obj in lights.GetChildren().OfType<CanvasItem>()){
                var key=obj.Name.ToString();
                if(key.StartsWith("WallLight")||key.Contains("LLog")||key.Contains("RLog")||
                   obj is TextureRect&&!key.StartsWith("RestSiteFireLogs"))Stow(skin,obj);
            }
        }
        var woodland=Texture("glade");var timber=Texture("windfall");var opposite=Texture("otherbank");
        var backdrop=skin.Layer(root,(c,s)=>{
            c.DrawTextureRect(woodland,new Rect2(Vector2.Zero,s),false);
            ShadeEnd(c,new(0,71,s.X,300),Col("07112e86"));
            ShadeEnd(c,new(0,s.Y-130,s.X,130),Col("07102865"),false);
            var o=s.X*.5f;
            var fire=new Vector2(o-9,813);
            Contact(c,fire+new Vector2(0,21),new(174,60),-.01f,Col("070d24dc"));
            foreach(int side in new[]{-1,1}){
                var center=new Vector2(o+side*297,698);
                float tilt=side*.336f;
                // The far cut sits 133 px higher than the front end on this ground plane.
                Contact(c,center+new Vector2(13*side,60),new(282,51),tilt,Col("090c25ba"));
                Contact(c,center+new Vector2(9*side,55),new(256,24),tilt,Col("04081ce5"));
                Contact(c,center+new Vector2(182*side,108),new(63,19),tilt*.52f,Col("030817bd"));
                Contact(c,center+new Vector2(-170*side,-7),new(64,18),tilt,Col("050a1b9e"));
                var bed=new Rect2(center-new Vector2(237,122),new(474,244));
                c.DrawTextureRect(side<0?timber:opposite,bed,false,side<0?Col("b2b4dc"):Col("9c9fc8"));
            }
            for(int i=1;i<=4;i++){
                var seat=place.GetNodeOrNull<Control>("Character_"+i);
                if(seat==null||!seat.GetChildren().Any(child=>child.GetType().Name=="NRestSiteCharacter"))continue;
                var anchor=ToLocal(c,seat,Vector2.Zero);
                float direction=i==1||i==3?1f:-1f;
                // The seat is under the hips, well above the tip of the skirt.
                var hip=anchor+new Vector2(-15*direction,-48);
                Contact(c,hip+new Vector2(4*direction,4),new(113,28),-.245f*direction,Col("11091fec"));
                Contact(c,hip+new Vector2(0,34),new(91,55),-.245f*direction,Col("17152b78"));
                Contact(c,hip+new Vector2(76*direction,125),new(74,19),-.15f*direction,Col("0b102446"));
            }
        });
        if(!Soft)Animated(skin,backdrop,(c,s,t)=>{
            var x=s.X*.5f;
            for(int i=0;i<8;i++){
                float dx=(i%2==0?1f:-1f)*(527+49*i)+17*MathF.Sin(.4f*t+2.2f*i);
                var p=new Vector2(x+dx,590+(i*73)%309+14*MathF.Cos(.57f*t+i));
                float a=Wave(t*.92f+2.1f*i);
                Light(c,p,17,Col("b4e8f5"),.26f*a);
                c.DrawCircle(p,.9f+.9f*a,Alpha(Col("dcf5ef"),.61f*a));
            }
        },false,20);
        skin.Layer(header,(c,s)=>Keel(c,s*.5f+new Vector2(0,45),148,Trim));
        skin.ColorText(header,Linen);
    }
    static void CampsiteChoice(Lease skin){
        var button=skin.Host;var body=button.GetNodeOrNull<Control>("Visuals");
        var icon=body?.GetNodeOrNull<TextureRect>("Icon");
        if(icon==null||body==null)return;
        var id=icon.Texture?.ResourcePath??"";
        int key=id.EndsWith("/option_heal.png")?6:id.EndsWith("/option_smith.png")?7:-1;
        if(key<0)return;
        skin.Tint(icon,Colors.Transparent);
        skin.Tint(body.GetNodeOrNull<Control>("Outline"),Colors.Transparent);
        skin.ColorText(button.GetNodeOrNull<Control>("Label"),Linen);
        float weight=0;
        ulong last=Time.GetTicksMsec();
        Animated(skin,body,(c,s,t)=>{
            bool hot=AtInk(button);
            var now=Time.GetTicksMsec();
            weight=Soft?(hot?1f:0f):Mathf.Lerp(weight,hot?1f:0f,1-MathF.Exp(-.014f*Math.Min(70,now-last)));
            last=now;
            var p=s*.5f;
            var point=p-new Vector2(0,6+6*weight);
            var color=key==6?Foam:Col("ffbb71");
            Light(c,p,142,color,.09f+.20f*weight);
            float r=Math.Min(s.Y*.51f,s.X*.45f);
            Charm(c,key,point,r+3*weight,Colors.White);
            var shelf=p+new Vector2(0,r-3);
            c.DrawArc(shelf+new Vector2(0,-250),258,1.268f,1.873f,30,Alpha(hot?Trim:Pewter,.50f+.43f*weight),2,true);
            if(weight>.06f)Light(c,shelf,57,color,.42f*weight);
        },false,24);
    }
}

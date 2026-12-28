using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static Shader? portalFrame;
    // Only the Host/Join buttons use the old atlas. Mode cards have a separate
    // 6:5 render each, so the tiny details and edges cannot bleed across tiles.
    const string PortalShader="""
        shader_type canvas_item;
        render_mode unshaded;
        uniform sampler2D painting : source_color,filter_linear_mipmap,repeat_disable;
        uniform sampler2D moving : source_color,filter_linear,repeat_disable;
        uniform float playback = 0.0;
        uniform vec2 extent;
        uniform bool scenic;
        uniform bool natural_ice;
        uniform vec4 crop;
        uniform vec4 metal;
        uniform vec3 accent;
        uniform float open;
        uniform float shut;
        varying vec2 pixel;
        varying vec4 tint;
        void vertex(){
            pixel=VERTEX;tint=COLOR;
        }
        float line(float x,float centre,float width){
            return 1.-smoothstep(width,width+1.1,abs(x-centre));
        }
        void fragment(){
            vec2 p=pixel/extent;
            float x=abs(pixel.x-extent.x*.5);
            float side=extent.x*.5-8.-x;
            float cap=89.*min(1.,extent.x/268.);
            float top=(pixel.y-7.)-x*.145;
            vec2 delta=vec2(max(0.,cap-side),max(0.,cap-top));
            float border=min(min(side,top),cap-length(delta));
            float bottom=extent.y-16.-pixel.y;
            border=min(border,min(bottom,(side+bottom-20.)*.7071));
            float inside=smoothstep(-.7,.65,border);
            float ambient=.09+.52*open;
            vec2 uv;
            float weight;
            if(scenic){
                vec2 centred=vec2(p.x-.5,(pixel.y-.365*extent.y)*1.2/extent.x);
                uv=centred/(1.012+.045*open)+vec2(.5);
                weight=smoothstep(.148,.232,p.y)*(1.-smoothstep(.473,.583,p.y));
            }else{
                float zoom=1.05+.035*open;
                uv=vec2((p.x-.5)/zoom+.5,(p.y-.33)/(.535*zoom)+.455);
                uv=crop.xy+crop.zw*clamp(uv,vec2(.015),vec2(.985));
                weight=smoothstep(.08,.267,p.y)*(1.-smoothstep(.44,.63,p.y));
            }
            vec3 scene=texture(painting,uv).rgb;
            if(scenic && playback>0.){
                scene=mix(scene,texture(moving,uv).rgb,smoothstep(0.,1.,playback));
            }
            vec3 ink=vec3(.038,.051,.127);
            vec3 shade=mix(ink*.70,ink*1.69,1.-p.y);
            float edge=clamp(1.-x/(.525*extent.x),0.,1.);
            scene*=scenic ? .85+.145*sqrt(edge)+.095*open : .72+.25*sqrt(edge)+.15*open;
            vec3 c=mix(shade,scene,weight);
            c+=accent*.027*edge;
            // Recessed glass, inner shadow and sloping metal mouldings.
            c*=.58+.42*smoothstep(5.,19.,border);
            float facing=.5+.5*cos(p.y*14.+p.x*6.+open*.9);
            vec3 silver=mix(vec3(.31,.33,.47),vec3(.96,.93,.88),facing);
            vec3 bronze=mix(vec3(.41,.31,.23),metal.rgb,facing);
            bronze=mix(bronze,vec3(1.,.92,.75),open*.55);
            c=mix(c,ink,.93*line(border,3.8,3.85));
            c=mix(c,silver,line(border,1.1,.88)*.92);
            c=mix(c,bronze,line(border,4.5,1.0));
            c=mix(c,metal.rgb,line(border,5.74,.17)*.73);
            c=mix(c,bronze,line(border,10.55,.30)*.74);
            c+=accent*.12*open*exp(-max(border,0.)*.048);
            float paneShine=exp(-pow(abs(p.x+p.y*.48-(-.22+1.94*open))*7.,2.));
            if(!natural_ice)c+=paneShine*weight*.062;
            c+=line(pixel.y,112.,.04)*edge*metal.rgb*.70;
            c+=line(bottom,14.,.38)*edge*accent*.33;
            c=mix(c,vec3(dot(c,vec3(.29,.54,.17)))*vec3(.78,.82,1.),shut*.76);
            float shadow=.59*smoothstep(-7.8,.35,border);
            vec4 result=vec4(mix(ink*.19,c,inside),max(inside,shadow));
            COLOR=result*tint;
        }
        """;
    static void GateWindow(Lease skin,Control pane,Control n,int index,Color hue,bool network,Func<bool> locked){
        if(tree==null)return;
        if(!GodotObject.IsInstanceValid(portalFrame))portalFrame=new Shader{Code=PortalShader};
        bool dark=index==4;
        var brass=dark?Col("faa896"):Col("e2c28d");
        var material=new ShaderMaterial{Shader=portalFrame};
        var art=Texture(network?"gates":"gate-"+index.ToString("D2"));
        material.SetShaderParameter("painting",art);
        material.SetShaderParameter("moving",art);
        material.SetShaderParameter("scenic",!network);
        // Keep the light on the ice in the render itself. The shared hover
        // sheen and flecks of light could otherwise cross the leading edge.
        material.SetShaderParameter("natural_ice",index==3);
        if(network)material.SetShaderParameter("crop",new Vector4(index==0?.004f:.754f,.007f,.242f,.805f));
        material.SetShaderParameter("metal",brass);
        material.SetShaderParameter("accent",new Vector3(hue.R,hue.G,hue.B));
        var panel=skin.Layer(pane,(c,s)=>{
            material.SetShaderParameter("extent",s);
            c.DrawRect(new Rect2(Vector2.Zero,s),Colors.White);
        },true,true,n)!;
        panel.Material=material;
        if(!network)new GatePreview(tree,skin,n,panel,index,material,art,locked).Attach();
        float amount=0;ulong last=Time.GetTicksMsec();
        Animated(skin,panel,(c,s,t)=>{
            bool off=locked();
            float target=Hover(n)&&!off?1:0;
            ulong now=Time.GetTicksMsec();
            float dt=Math.Min(.08f,(now-last)/1000f);last=now;
            amount=Mathf.Lerp(amount,target,Soft?1:1-MathF.Exp(-11*dt));
            material.SetShaderParameter("open",amount);material.SetShaderParameter("shut",off?1f:0f);
            int order=0;
            foreach(var neighbor in n.GetParent().GetChildren()){
                if(neighbor is Control item&&item.IsVisibleInTree()&&item.GetType().Name=="NSubmenuButton")order++;
                if(neighbor==n)break;
            }
            float x=s.X*.5f;
            float y=s.Y*.572f;
            float power=off?.20f:.65f+.35f*amount;
            Fire(c,new(x,9),30+20*amount,Gold,power);
            HaloMark(c,new(x,10),8+3*amount,Milk);
            for(int sign=-1;sign<=1;sign+=2){
                var start=new Vector2(x+sign*32,y);
                var end=new Vector2(x+sign*(x-19),y);
                c.DrawLine(start,end,Alpha(brass,.80f),1.12f,true);
                HaloMark(c,end,5.6f,brass);
            }
            Light(c,new(x,y),63,hue,.19f);
            var tone=off?Alpha(brass,.67f):brass.Lerp(Milk,amount);
            if(off){
                c.DrawArc(new(x,y-5),9,Mathf.Pi,Mathf.Tau,24,tone,3.8f,true);
                Box(c,new(x-13,y-6,26,20),Shade,tone,3);
                Star(c,x,y+4,5.4f,tone);
            }else{
                var numeral=network?(index==0?"I":"II"):new[]{"I","II","III","IV","V"}[Math.Clamp(order-1,0,4)];
                Print(c,new(x,y-1),numeral,26,50,tone,true);
            }
            if(!Soft&&!off&&index!=3){
                FineGrain(c,new(x,s.Y*.40f),10,6.3f,268,hue,t);
            }
            var tip=new Vector2(x,s.Y-29);
            HaloMark(c,tip,6+5*amount,brass,Mathf.Pi/2);
            Fire(c,tip,18+13*amount,Gold,.40f+.6f*amount);
        },false,30);
    }
}

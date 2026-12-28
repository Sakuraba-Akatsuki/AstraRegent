using Godot;
namespace AstraRegent;

internal static partial class MoonInterface
{
    static Shader? skyGlass,phaseGlass,faceGlass,shadeGlass;
    static ShaderMaterial LensMaterial(ref Shader? slot,string text){
        if(!GodotObject.IsInstanceValid(slot)){
            var shader=new Shader{Code=text};
            using var uniforms=shader.GetShaderUniformList(false);
            if(uniforms.Count==0)throw new InvalidOperationException("Lens shader compilation");
            slot=shader;
        }
        return new ShaderMaterial{Shader=slot};
    }
    const string SkyShader="""
        shader_type canvas_item;
        render_mode unshaded;
        uniform sampler2D catalog : source_color,filter_linear_mipmap,repeat_enable;
        uniform sampler2D bezel : source_color,filter_linear_mipmap,repeat_disable;
        uniform sampler2D dial : source_color,filter_linear_mipmap,repeat_disable;
        uniform sampler2D yoke : source_color,filter_linear_mipmap,repeat_disable;
        uniform sampler2D empty_sky : source_color,filter_linear_mipmap,repeat_enable;
        uniform sampler2D engraving_time : filter_linear,repeat_disable;
        uniform vec4 story;
        uniform sampler2D original_glass : source_color,filter_linear_mipmap,repeat_disable;
        uniform vec4 regent_axis;
        uniform vec4 direction;
        uniform vec4 optics;
        uniform vec4 pulse;
        vec2 rotate_point(vec2 p,float a){
          float u=sin(a),v=cos(a);return vec2(v*p.x+u*p.y,v*p.y-u*p.x);
        }
        vec4 over(vec4 a,vec4 b){
          float alpha=a.a+b.a*(1.-a.a);
          return vec4((a.rgb*a.a+b.rgb*b.a*(1.-a.a))/max(alpha,.00001),alpha);
        }
        float ring(float d,float k,float w){return 1.-smoothstep(w*.22,w+.47,abs(d-k));}
        vec4 part(sampler2D art,vec2 p){
          return texture(art,p/640.+.5)*float(max(abs(p.x),abs(p.y))<319.);
        }
        // Project against the celestial direction, not a UI selection flag. In a
        // reversal the old and new drawings keep the same exposure as they pan.
        vec3 engraved_sky(vec3 src,vec3 ray,float ra,float zoom,out float regent){
           float sr=sin(ra)*regent_axis.y-cos(ra)*regent_axis.x;
           float cr=cos(ra)*regent_axis.y+sin(ra)*regent_axis.x;
           float z=cr*ray.z-sr*ray.x;
           float d=z*regent_axis.w+ray.y*regent_axis.z;
           regent=0.;
           if(d>.934){
             vec2 xy=vec2(sr*ray.z+cr*ray.x,z*regent_axis.z-ray.y*regent_axis.w)*(510./d);
             regent=1.-smoothstep(163.,183.,length(xy));
             vec3 ink=textureLod(original_glass,xy/459.+.5,max(0.,log2(1254./459./zoom)-.26)).rgb;
             // Retain a little of the atlas thread between stars, especially
             // at the small parked size. Avoid adding another diffuse bloom.
             float thread=mix(.273,.212,smoothstep(.48,1.,zoom));
             src=mix(src,ink,regent*(1.-thread));
           }
           return src;
        }
        vec3 soft_glass(vec3 src,float regent){
           float peak=max(src.r,max(src.g,src.b));
           float knee=.685;
           float limit=.295-.017*regent;
           float above=max(0.,peak-knee);
           float soft=min(peak,knee)+limit*(1.-exp(-above/limit));
           vec3 rgb=src*(soft/max(.00001,peak));
           float luminance=dot(rgb,vec3(.2126,.7152,.0722));
           // Leave warmer brass strokes a little more colour than violet haze.
           float gold=smoothstep(.03,.22,rgb.r-rgb.b);
           float colour=.932-.028*regent+.043*gold;
           return mix(vec3(luminance),rgb,colour);
        }
        // A pair of very small moons move *under* the crystal. Their projected
        // ellipses have different inclinations, periods and phases. The shadow
        // terminator and limb respond to an off-centre light fixed to the glass.
        vec3 transit(vec3 sky,vec2 p,float phase,vec2 axes,float radius,float zoom,vec3 tint){
           vec2 dir=vec2(cos(phase),sin(phase));
           vec2 point=axes*dir;
           float near_side=.5+.5*dir.y;
           float size=radius*mix(.74,1.,near_side);
           vec2 dp=(p-point)/size;
           vec2 arc=p/axes;
           float aa=1./max(.45,zoom);
           float distance_px=abs(length(arc)-1.)*min(axes.x,axes.y);
           float thread=(1.-smoothstep(.13,aa+.6,distance_px))*smoothstep(-.2,1.,dot(arc,dir));
           sky+=tint*thread*.23;
           float d=length(dp);
           sky+=tint*.18*exp(-d*.78);
           if(d<1.6){
             vec3 n=vec3(dp,sqrt(max(.0,1.-dot(dp,dp))));
             vec3 sun=normalize(vec3(-.76,-.55,.21+.26*cos(phase)));
             float day=smoothstep(-.07,.53,dot(n,sun));
             float rim=smoothstep(.65,1.,d);
             vec3 tile=mix(vec3(.11,.097,.21),tint,.08+.91*day);
             tile+=rim*mix(vec3(.22,.23,.39),tint*.20,day);
             float width=aa*.61/size;
             sky=mix(sky,tile,1.-smoothstep(1.-width,1.+width,d));
           }
           return sky;
        }
        vec4 render_optics(vec2 q){
           float ra=direction.x,dec=direction.y,t=direction.z,spin=direction.w;
           float turn=optics.x,yaw=optics.y,tilt=optics.z,now=optics.w;
           float lock=pulse.x,ret=pulse.y,zoom=pulse.z;
           vec2 p=rotate_point(q,.0837*yaw);
           float ry=yaw*.49,rx=tilt*.01745;
           p=vec2(p.x/max(.6,cos(ry)),p.y/max(.6,cos(rx)));
           p*=1.+(sin(ry)*p.x-sin(rx)*p.y)*zoom/1150.;
           float radius=length(p);
           float a=atan(p.y,p.x+.00001);
           vec4 c=vec4(.015,.012,.064,.76*(1.-smoothstep(205.,322.,radius)));
           if(radius<188.){
             vec2 d=p/(510.+turn*43.);
             float sp=sin(dec),cp=cos(dec);
             vec3 v=normalize(vec3(d.x,sp-d.y*cp,cp+d.y*sp));
             vec2 uv=vec2((ra+atan(v.x,v.z))/6.2831853,.5-asin(clamp(v.y,-1.,1.))*.4244132);
             vec3 sky=textureLod(catalog,uv,clamp(log2(1./zoom),0.,1.38)).rgb;
             float regent;
             sky=engraved_sky(sky,v,ra,zoom,regent);
             vec3 stars=vec3(0.);
             if(turn>.02){
                vec2 streak=vec2(yaw*.0041,tilt*.00026);
                for(int j=1;j<=5;j++)stars+=max(vec3(0.),textureLod(catalog,uv-streak*(float(j)*.2),0.).rgb-.32);
             }
             sky+=stars*.066*turn;
             sky+=max(vec3(0.),sky-.27)*mix(.335,.322,regent);
             if(story.y>.5 && story.w<.5 && t<1.67){
               // Keep the same spherical projection beneath the stars during slewing.
               // A precomputed local travel-time field expands the sketch out from its branches.
               float outgoing=story.z*(1.-smoothstep(.037,.259,t));
               vec3 sky_base=textureLod(empty_sky,uv,0.).rgb;
               vec3 dark=sky_base*.41+vec3(.008,.012,.051);
               if(turn>.01){
                 vec2 sm=vec2(yaw*.004,tilt*.00026);
                 for(int j=1;j<=3;j++){
                   dark+=max(vec3(0.),textureLod(empty_sky,uv-sm*float(j)*.24,0.).rgb-.34)*turn*.18;
                 }
               }
               vec2 cell=vec2(mod(story.x,3.),floor(story.x/3.));
               vec2 address=(cell+vec2(.5)+p/384.)/vec2(3.,2.);
               float travel=textureLod(engraving_time,address,0.).r;
               float phase=(t-1.322)/.312;
               float edge=phase-(travel*.852);
               float coverage=smoothstep(-.025,.143,edge);
               vec3 base=mix(dark,sky,max(outgoing,coverage));
               float signal=smoothstep(.121,.67,max(sky.r-.38*sky.b,sky.g-.15*sky.b));
               float surge=exp(-abs(edge-.063)*13.)*smoothstep(0.,.069,phase);
               float wash=exp(-abs(edge-.053)*8.)*smoothstep(0.,.16,phase);
               base+=signal*surge*vec3(.208,.165,.085)+wash*vec3(.030,.023,.060);
               sky=mix(base,sky,smoothstep(1.594,1.665,t));
             }
             if(story.w<.5){
                float fade=(1.-turn)*mix(.38,1.,smoothstep(1.19,1.79,t));
                vec2 slow=rotate_point(p,.078*now+.22*ra);
                vec3 stream=textureLod(empty_sky,vec2(.687+.00039*slow.x,.62+.00114*slow.y),1.2).rgb;
                float flow=sin(2.*a+.035*radius+.44*now);
                // A broad rolling gleam follows the metal engraving itself.
                // Protect cool glass and the bright star cores from clipping.
                float glint=pow(.5+.50*cos(p.y*.018+p.x*.009-.97*now),4.);
                float leaf=smoothstep(.04,.32,sky.r-.67*sky.b)*(1.-smoothstep(.53,.89,sky.r));
                sky+=vec3(.19,.13,.068)*leaf*glint*fade;
                sky+=stream*vec3(.22,.25,.41)*smoothstep(70.,169.,radius)*(.62+.38*flow)*fade;
                if(radius>102.){
                  vec3 lit=transit(sky,rotate_point(p,-.52),.82+now*.442+ra,vec2(167.,139.),8.8,zoom,vec3(1.,.866,.611));
                  lit=transit(lit,rotate_point(p,.722),3.2-now*.304+ra,vec2(158.,125.),4.85,zoom,vec3(.71,.88,1.));
                  sky=mix(sky,lit,fade*smoothstep(102.,120.,radius));
                }
             }
             sky*=1.-.22*smoothstep(150.,187.,radius);
             float ring_front=122.-(t-.62)*641.;
             sky+=vec3(.30,.22,.11)*ring(radius,ring_front,14.)*ret;
             c=vec4(soft_glass(sky,regent),1.);
           }
           vec2 shaft=p+vec2(17.*yaw,11.*turn);
           c=over(part(dial,rotate_point(shaft,-.62*ra+now*.052)),c);
           if(radius>190.)c=over(part(yoke,shaft),c);
           if(radius>182.)c=over(part(bezel,rotate_point(p,spin)),c);
           float g=ring(radius,183.,1.42);
           float u=mod(a+3.14159,1.5707963);
           float teeth=1.-smoothstep(.28,.89,abs(mod(a+.12,.022)-.011)*radius);
           float f=step(-1.02,a)*step(a,.885);
           g+=(ring(radius,333.,.88)+ring(radius,352.,.81))*.55*f;
           g+=f*teeth*step(334.,radius)*step(radius,340.+step(.92,cos(a*27.))*8.)*.56;
           float b=.54*sin(ra);
           g+=(1.-smoothstep(3.,9.,abs(a-b)*340.+abs(radius-343.)*.58))*f;
           g+=ring(radius,291.,1.)*.65*step(.24,sin(a*7.-5.39*ra+.60*now));
           g+=ring(radius,181.+smoothstep(.64,.89,t)*133.,1.55)*lock;
           float r=mix(147.,49.,smoothstep(.32,.674,t))+78.*smoothstep(.7,1.,t);
           g+=ret*step(.46,u)*step(u,1.11)*(ring(radius,r,1.4)+.61*ring(radius,r+5.,1.));
           g+=ret*(1.-smoothstep(.37,1.17,min(abs(p.x),abs(p.y))))*step(r*.41,radius)*step(radius,r+11.);
           g+=.51*ret*ring(radius,r*.31,.84);
           c=over(vec4(1.,.851,.54,clamp(g,0.,1.)),c);
           float k=ra*1.31+now*.31+2.54;
           float distance_to_star=min(length(p-vec2(cos(k),sin(k))*228.),length(p+vec2(cos(k),sin(k))*228.));
           float lamp=exp(-distance_to_star*.102)+lock*exp(-radius*.022)+.17*exp(-length(p+vec2(126.,108.))*.132);
           lamp+=exp(-abs(p.y)*.54-abs(p.x)*.009)*lock;
           c.rgb+=vec3(1.,.789,.55)*lamp;
           c.a=max(c.a,clamp(lamp,0.,1.));
           return c;
        }
        void fragment(){
           COLOR=render_optics((UV-.5)*800.);
        }
        """;
    const string CoverShader="""
       shader_type canvas_item;
       render_mode unshaded;
       uniform sampler2D prior : source_color,filter_linear,repeat_disable;
       uniform bool use_prior=false;
       uniform vec4 phase;
       uniform vec4 frame_rect;
       float hash_at(vec2 p){
        vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
        a+=dot(a,a.yzx+33.33);
        return fract((a.x+a.y)*a.z);
       }
       float cloud_noise(vec2 p){
        vec2 u=fract(p),i=floor(p);u=u*u*(3.-2.*u);
        return mix(mix(hash_at(i),hash_at(i+vec2(1.,0.)),u.x),mix(hash_at(i+vec2(0.,1.)),hash_at(i+1.),u.x),u.y);
       }
       float fbm(vec2 p){
        return .54*cloud_noise(p)+.26*cloud_noise(p*2.14+31.)+.13*cloud_noise(p*4.13-13.)+.07*cloud_noise(p*8.41+9.);
       }
       vec4 surface(vec2 p,vec3 hall){
        float t=phase.x;
        if(phase.w>1.){
          bool clock=phase.w<3.;
          vec2 centre=clock?vec2(921.,450.):vec2(511.,302.);
          vec2 radii=clock?vec2(382.,592.):vec2(450.,365.);
          float frame=1.-smoothstep(.13,1.,length((p-centre)/radii));
          float panel=1.-smoothstep(0.,72.,max(abs(p.x-1364.)-370.,abs(p.y-515.)-383.));
          float shade=clock?.36:.39;
          return vec4(hall*(shade+.61*frame-.21*panel)+vec3(.012,.014,.069),1.);
        }
        if(t>=1.72)return vec4(0.);
        // Pull the detail out of the columns before the face is exposed.
        // Keep blue depth on the far side while the new inks take focus.
        float far_side=smoothstep(415.,1240.,p.x);
        float breath=1.-.39*smoothstep(0.,.44,t)-(.14+.38*far_side)*smoothstep(.34,.95,t);
        vec3 base=hall*breath+vec3(.017,.016,.057)+vec3(.038,.040,.107)*far_side*smoothstep(.32,.97,t);
        if(use_prior&&t<.475){
           vec2 u=(p-vec2(480.,0.))/vec2(1440.,1080.);
           float feather=44.*(fbm(p*.009)-.5);
           float left=518.+420.*smoothstep(462.,665.,p.y)+320.*smoothstep(803.,911.,p.y);
           if(frame_rect.w>.5)left=max(left,974.);
           float bounds=smoothstep(left,left+322.,p.x+feather);
           float corner=(1.-smoothstep(107.,213.,p.y))*smoothstep(1375.,1570.,p.x);
           float buttons=smoothstep(766.,893.,p.y)*smoothstep(1480.,1650.,p.x);
           bounds*=(1.-max(corner,buttons));
           float dissolve=smoothstep(.019,.454,frame_rect.z+.108*(fbm(p*.008)-.5));
           base=mix(base,texture(prior,u).rgb,bounds*(1.-dissolve));
        }
        // Two exposures overlap in place. A little depth in the mist softens
        // the change of scene without a flash, mask boundary or moving origin.
        if(t<=.55)return vec4(base,1.);
        float a=smoothstep(.63,1.665,t);
        float veil=4.*a*(1.-a);
        float fog=cloud_noise(p*vec2(.0024,.0043)+vec2(.08,-.16)*t);
        float lift=.044*veil*(.52+.48*fog);
        base=base*(1.-lift)+vec3(.54,.62,1.)*lift;
        return vec4(base,clamp(1.-a+veil*.078*(fog-.5),0.,1.));
       }
       void fragment(){
          vec2 p=(UV-.5)*frame_rect.xy+vec2(960.,540.);
          vec2 fit=vec2(max(1.,frame_rect.x/1920.),max(1.,frame_rect.y/1080.));
          vec3 hall=texture(TEXTURE,(UV-.5)*frame_rect.xy/(vec2(1920.,1080.)*max(fit.x,fit.y))+.5).rgb;
          COLOR=surface(p,hall);
       }
       """;
    const string PortraitMask="""
       shader_type canvas_item;
       render_mode unshaded;
       uniform float radius=40.;
       varying vec2 pt;
       void vertex(){pt=VERTEX;}
       void fragment(){
          COLOR.a*=1.-smoothstep(radius-.96,radius+.2,length(pt-vec2(radius)));
       }
       """;
    const string DeskShader="""
       shader_type canvas_item;
       render_mode unshaded;
       uniform vec4 dims;
       void fragment(){
        vec2 p=(UV-.5)*dims.xy+vec2(960.,540.);
        float left=.52*(1.-smoothstep(-20.,560.+dims.z*410.,p.x));
        float lower=.87*(1.-smoothstep(.23,1.,length((p-vec2(390.,911.))/vec2(942.,408.))));
        float edge=.28*(1.-smoothstep(0.,.15,min(UV.y,1.-UV.y)));
        COLOR=vec4(.016,.025,.083,max(left,max(lower,edge)));
       }
       """;
}

shader_type canvas_item;
render_mode unshaded;

// Same upright shell for details, held and hovered cards. The native portrait is sampled through the aperture;
// only the narrow perimeter receives travelling metallic reflections.
uniform sampler2D portrait : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 region=vec4(0.,0.,1.,1.);
uniform vec4 window=vec4(.061,.149,.878,.374);
uniform int variant=20;
uniform bool colorless=false;
uniform float lustre=0.;
uniform float crop_y=.058;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
    vec2 p=UV;
    // Widen only the existing type plate. The image and silhouette always
    // sample their original coordinates, including at the edges of the fan.
    float panel=smoothstep(.47,.504,p.y)*(1.-smoothstep(.572,.606,p.y));
    float center=abs(p.x-.5);
    float label_x=min(center*.594,.126)+max(0.,center-.212)*1.299;
    vec2 frame_uv=vec2(mix(p.x,.5+sign(p.x-.5)*label_x,panel),p.y);
    vec4 frame=texture(TEXTURE,frame_uv);
    frame.a=smoothstep(.055,.953,frame.a);
    vec2 corner=min(p,1.-p);
    float edge=min(corner.x,corner.y);
    frame.a*=smoothstep(.001,.012,edge);
    vec2 cell=(p-window.xy)/window.zw;
    vec2 delta=min(cell,1.-cell);
    float hole=step(0.,min(delta.x,delta.y));
    vec2 art=vec2(cell.x,(variant==22?.418:(variant<3?.818:.787))*cell.y+crop_y);
    // The top left corner and title are the parts still visible when ten
    // cards overlap. Distinguish their metal and gem even without the crest.
    float v=max(frame.r,max(frame.g,frame.b));
    vec3 gem=vec3(.48,.58,.76);
    vec3 banner=vec3(1.);
    if(variant==1)gem=vec3(.63,.22,.89);
    if(variant==2){gem=vec3(.12,.84,.71);banner=vec3(.64,1.,.90);}
    if(variant==20){gem=vec3(.10,.62,1.);banner=vec3(.46,.81,1.);}
    if(variant==21){gem=vec3(1.,.56,.08);banner=vec3(1.,.73,.22);}
    if(variant==22){gem=vec3(.97,.18,.89);banner=vec3(.84,.61,1.);}
    float orb=1.-smoothstep(.083,.105,length((p-vec2(.147,.088))*vec2(1.,1.47)));
    float purple=smoothstep(.018,.17,frame.b-frame.g);
    vec3 jewel=mix(gem*(.22+v*.83),vec3(1.),smoothstep(.78,1.,v));
    frame.rgb=mix(frame.rgb,jewel,orb*purple);
    if(variant==2){
        float blue=smoothstep(.013,.113,frame.b-frame.r);
        frame.rgb=mix(frame.rgb,vec3(.15,.78,.72)*max(.25,frame.b),blue*(1.-orb)*.87);
    }
    if(variant>=20||variant==2){
        float right=variant==21?.611:(variant==22?.68:.77);
        float header=smoothstep(.19,.27,p.x)*(1.-smoothstep(right,right+.071,p.x))
            *smoothstep(.023,.054,p.y)*(1.-smoothstep(.132,.157,p.y));
        float paper=smoothstep(.59,.90,min(frame.r,min(frame.g,frame.b)));
        float silk=clamp((.137-p.y)*6.,0.,1.);
        vec3 paint=mix(banner*.88,mix(banner,vec3(1.),.26),silk);
        frame.rgb=mix(frame.rgb,paint*(frame.r*1.05),header*paper);
        // Enamel on the vertical rails, leaving the dragon and lunar details intact.
        float rails=(1.-smoothstep(.027,.072,corner.x))*smoothstep(.105,.198,p.y);
        frame.rgb=mix(frame.rgb,banner*(v*.94),rails*(variant==21?.57:.54));
    }
// Silver foil on the chassis and paper only. Keep the energy jewel,
    // rarity banner, crown and native illustration in their original colours.
    if (colorless) {
        float below_title = smoothstep(.124,.192,p.y);
        float outer = 1.-smoothstep(.035,.103,corner.x);
        float metal = max(below_title,outer*smoothstep(.095,.18,p.y))*(1.-orb);
        float luma = dot(frame.rgb,vec3(.27,.58,.15));
        vec3 silver = mix(vec3(.057,.075,.119),vec3(.777,.858,.93),smoothstep(.0,.88,luma));
        silver = mix(silver,vec3(1.,.996,.974),smoothstep(.82,1.,luma));
        vec3 enamel = mix(silver,vec3(.72,.878,.995),outer*.14);
        frame.rgb = mix(frame.rgb,enamel,metal*.92);
    }
    vec4 image=texture(portrait,region.xy+clamp(art,vec2(.001),vec2(.999))*region.zw);
    float alpha=hole*image.a*(1.-frame.a);
    vec4 layer=vec4(frame.rgb*frame.a+image.rgb*alpha,frame.a+alpha);
    layer.rgb/=max(.0001,layer.a);
    if(lustre>.001){
        float phase=abs(p.x+p.y*.43+.1-fract(TIME*.127)*1.84);
        float shine=(1.-smoothstep(.0,.075,phase))*(1.-smoothstep(.027,.081,edge));
        if(variant==22){
            vec2 orbit=(p-vec2(.817,.084))*vec2(.69,1.);
            vec2 dotpos=.061*vec2(cos(TIME),sin(TIME));
            shine+=2.*(1.-smoothstep(.001,.012,distance(orbit,dotpos)));
        }
        layer.rgb+=frame.a*shine*lustre*vec3(1.,.96,.9)*(1.-layer.rgb*.9);
    }
    COLOR=layer*tint;
}

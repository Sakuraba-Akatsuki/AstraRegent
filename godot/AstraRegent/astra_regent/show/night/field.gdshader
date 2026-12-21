shader_type canvas_item;
render_mode unshaded;
// All positions use the same 1920 x 1080 plane as the shader clock.
uniform sampler2D film : filter_linear, repeat_disable;
uniform float tier=1.;
uniform vec2 focal=vec2(1370.,625.);
uniform float zoom=1.;
uniform vec2 screen_space=vec2(1920.,1080.);
uniform float tilt=0.;
varying flat float seq;
const vec2 CENTER=vec2(960.,540.);
float movie_frame(){
 float a=0.;
 for(int i=0;i<10;i++){
   float bit=textureLod(film,vec2(288.+float(i)*80.,1140.)/vec2(1920.,1200.),0.).r;
   a+=step(.5,bit)*float(1<<i);
 }
 // The mobile portrait edit adds 216 frames between entry and board.
 return a>=330.?a-216.:min(114.,a);
}
mat2 turn(float a){
 return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
float pulse(float f,float s){
 return exp(-f*f/(s*s));
}
float rand2(vec2 uv){
 vec3 p=fract(uv.xyx*vec3(.1031,.103,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}

// All subsequent motion is on the film's clock, never an accumulated game delta.
const float START=114.;
const float IMPACT=435.;
const float BREAK_AT=478.;
const vec2 CROSSING=vec2(1134.96,693.36);
const vec2 DISTANT=vec2(1388.76,368.28);
float roomZoom(float f){return 1.+.075*smoothstep(0.,74.,f);}
vec2 roomPan(float f){return vec2(-27.,32.)*smoothstep(17.,78.,f);}

uniform sampler2D battle : filter_linear,repeat_disable;
uniform sampler2D empty_room : filter_linear,repeat_disable;
uniform float armed=0.;
uniform float actor_shift=0.;
uniform vec2 caster=vec2(465.,454.);
float falloff(vec2 p,vec2 scale){
 vec2 s=p/scale;
 return exp(-dot(s,s));
}
// The world capture is sampled in the current viewport. Track the actual crown
// in that capture before crossing the leading wing into the moving portrait.
vec2 ornament(float f){
 vec2 a=vec2(326.,278.);
 a=mix(a,vec2(364.,226.),smoothstep(61.,72.,f));
 a=mix(a,vec2(438.,197.),smoothstep(72.,86.,f));
 a=mix(a,vec2(666.,193.),smoothstep(86.,96.,f));
 return a;
}
float wide_beam(vec2 delta,float size0){
 vec2 b=delta/size0;
 return falloff(b,vec2(10.,10.))+.39*falloff(b,vec2(50.,1.83))+.34*falloff(b,vec2(1.65,51.))+.13*falloff(b,vec2(55.));
}
vec3 starwind(vec2 delta,float f,float tier_scale){
 // Dust travels out from the vanishing point rather than sliding with the room.
 float r=length(delta);
 float angle=atan(delta.y,delta.x+.0001);
 float acceleration=smoothstep(18.,64.,f);
 vec3 dust=vec3(0.);
 for(int j=0;j<3;j++){
    float z=1.+float(j);
    vec2 p=vec2(angle*(37.+z*9.),log(38.+r)*1.86-f*.021*z-acceleration*z*1.33);
    vec2 cell=floor(p);
    vec2 seed=vec2(rand2(cell+z*38.),rand2(cell.yx+.24*z));
    vec2 d=fract(p)-(.25+seed*.5);
    float flare=mix(.028,.29,acceleration)*(.51+.7*seed.y);
    float glint=falloff(d,vec2(.027+.02*seed.x,.017+.26*flare));
    glint+=.25*falloff(d,vec2(.015,flare));
    dust+=mix(vec3(.31,.61,1.),vec3(1.,.80,.42),seed.x)*glint*smoothstep(.41,.92,seed.y);
 }
 return dust*tier_scale*smoothstep(52.,330.,r)*smoothstep(8.,43.,f)*(1.-smoothstep(64.,84.,f));
}
void vertex(){seq=movie_frame();}
void fragment(){
 float f=seq;
 vec2 p=(UV-.5)*screen_space;
 vec2 pos=p+CENTER;
 vec2 cover=p/vec2(1920.,1080.)+.5;
 vec2 v=clamp(cover,vec2(.0006),vec2(.9994));
 float gate=1.-smoothstep(.498,.506,max(abs(cover.x-.5),abs(cover.y-.5)));
 vec3 scene=texture(film,v*vec2(1.,.9)).rgb*gate;
 vec3 color=scene;
 if(f<92.){
   vec2 start=caster+vec2(-29.,6.);
   float lift=smoothstep(0.,19.,f);
   float surge=pow(clamp((f-13.)/52.,0.,1.),2.63);
   float fly=smoothstep(12.,56.,f);
   float acceleration=smoothstep(32.,61.,f);
   float scale=1.+.11*fly+1.77*surge;
   vec2 anchor=mix(start,ornament(f),fly)+vec2(28.,-28.)*sin(3.14159265*fly);
   vec2 offset=pos-anchor;
   float r=length(offset);
   vec2 local=start+offset/scale;
   vec2 at=clamp(.5+(local-CENTER)/screen_space,vec2(.0001),vec2(.9999));
   vec3 arena=texture(battle,at).rgb;
   vec3 room=texture(empty_room,at).rgb;
   float actor=smoothstep(.021,.19,length(arena-room));
   float speed=acceleration*smoothstep(110.,720.,r);
   vec2 stride=offset/screen_space/scale*.0191*speed;
   vec3 motion=vec3(0.);
   for(int i=1;i<=4;i++)motion+=texture(battle,clamp(at+stride*float(i),vec2(.001),vec2(.999))).rgb;
   arena=mix(arena,motion*.25,speed*.64);
   float light=pulse(f-9.,5.0)+.52*pulse(f-53.,8.);
   float near_caster=falloff(offset,vec2(433.,586.));
   float shade=smoothstep(4.,58.,f);
   vec3 cool=mix(vec3(1.),vec3(.43,.54,.81),lift*.71+shade*.26);
   vec3 field=arena*cool;
   field+=arena*vec3(.15,.08,.07)*near_caster*lift;
   field+=max(arena-room,vec3(0.))*vec3(.72,.68,.87)*lift*.61;
   field+=vec3(.031,.061,.183)*near_caster*shade;
   field*=1.-.55*shade*smoothstep(280.,1120.,r)*(1.-.52*actor);
   float light_grade=tier<.5?.46:1.;
   float gather=1.-smoothstep(41.,55.,f);
   vec3 gold=vec3(1.,.764,.378);
   vec3 silver=vec3(.58,.78,1.);
   field+=gold*(.10+.16*light)*falloff(offset,vec2(96.,95.))*lift;
   // A pair of arcs follows the lower horn of the crown, then opens into the edge.
   vec2 c=offset/scale;
   float radius=16.+.74*f+max(0.,f-31.)*1.96;
   float a=atan(c.y,c.x+.0001);
   float curl=.34+.66*smoothstep(-.15,.85,sin(1.91*a-f*.133));
   float wave=pulse(length(c)-radius,1.13)*curl+.21*pulse(length(c)-radius,5.4)*curl;
   field+=gold*wave*lift*.64*gather*light_grade;
   // A curved edge crosses the lens. The portion right of the face remains
   // occluded until the first wing turn, including the small prop on frame 0.
   float u=clamp((f-53.)/27.,0.,1.);
   float passage=1132.*pow(u,1.26)+1005.*smoothstep(78.,88.,f);
   float bow=offset.y*.59;
   float dist=length(vec2(offset.x*mix(.54,1.,smoothstep(-128.,12.,offset.x)),bow));
   float flow=offset.x+.11*offset.y+.00051*(offset.y-224.)*(offset.y-224.);
   dist=mix(dist-.094*offset.y,flow,smoothstep(54.,62.,f));
   float ripples=sin(.023*offset.y-.47*f)*17.+sin(.008*offset.y+f*.38)*26.;
   ripples+=13.*cos(offset.y*.13+f*1.22)+8.*sin(offset.y*.217+.13*f);
   float edge=passage-dist+mix(0.,ripples,acceleration);
   float open=smoothstep(-125.,122.,edge)*smoothstep(54.,59.,f);
   float crown=smoothstep(47.,56.,f)*(1.-smoothstep(68.,89.,f));
   float ridge=exp(-abs(edge)/13.)+.62*exp(-abs(edge)/85.);
   float narrow=pulse(edge-3.,7.)+.46*pulse(edge-71.,3.4);
   float sparkle=smoothstep(.61,.995,sin(.021*offset.y+f*.253));
   vec3 edge_light=silver*(.049*ridge+.081*pulse(edge,184.))+gold*.13*narrow*sparkle;
   float wake=sin(offset.y*.031+f*.36)*43.+109.;
   float stream=pulse(edge-wake,.042*r+28.)*pow(.5+.5*sin(.038*offset.y-.5*f),2.);
   edge_light+=vec3(.34,.46,.79)*stream*.19;
   float feather=pulse(edge-105.-.14*offset.y,39.);
   vec3 sleeve=mix(vec3(.12,.22,.47),vec3(.49,.52,.83),.52+.38*cos(offset.y*.006));
   field=mix(field,sleeve*.32,crown*pulse(edge+203.,221.)*.75);
   color=mix(field,scene,open);
   color+=edge_light*crown*light_grade+feather*silver*.081*crown;
   color+=starwind(offset,f,light_grade)*.84;
   float bloom=1.13+.92*light+3.56*pulse(f-57.,4.12);
   float shine=(.49+.36*light+.94*pulse(f-56.,4.2))*lift*(1.-smoothstep(56.,74.,f));
   color+=mix(gold,silver,acceleration)*wide_beam(offset,bloom)*shine*light_grade;
   color+=vec3(.174,.225,.42)*pulse(f-57.,4.)*falloff(offset,vec2(267.,232.));
   color=mix(color,scene,smoothstep(85.,90.,f));
 }
 if(tier<.5&&f>=486.&&f<495.)color*=.61;
 if(armed<.5)color=texture(battle,UV).rgb;
 COLOR=vec4(color,1.);
}

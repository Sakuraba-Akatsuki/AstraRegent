shader_type canvas_item;
render_mode unshaded;
// The lower 120 lines of the Theora carrier never reach the screen. Sample the
// centres of the 10 luma tiles at LOD 0; dropped frames cannot accumulate drift.
uniform sampler2D film : filter_linear, repeat_disable;
uniform float tier = 1.0;
uniform vec2 focal = vec2(1420.0, 540.0);
uniform float zoom = 1.0;
uniform float tilt = 0.0;
uniform vec2 screen_space = vec2(1920.0,1080.0);
varying flat float seq;
const vec2 CENTER=vec2(960.0,540.0);
const vec2 CARRIER = vec2(1920.,1200.);
const vec2 MATTE = vec2(16.5,1088.5);
const float ROLL=-0.323;
float movie_frame(){
 float a=0.;
 for(int i=0;i<10;i++){
  float bit = textureLod(film, vec2(288.+float(i)*80.,1140.)/CARRIER,0.).r;
  a+=step(.5,bit)*float(1<<i);
 }
 return a;
}
mat2 turn(float r){
 return mat2(vec2(cos(r),sin(r)),vec2(-sin(r),cos(r)));
}
float gather(float f){
 return smoothstep(358.,377.,f);
}
float squeeze(float f){
 return 1.+.055*exp(-pow(abs((f-385.)/2.12),2.))-.013*smoothstep(388.,399.,f);
}
vec2 pan(float f){
 return mix(CENTER,focal,gather(f));
}
vec2 frame_offset(float f){
 return clamp(smoothstep(381.,385.,f)*(1.-smoothstep(385.,391.,f)),0.,1.)*vec2(-22.,8.);
}
float relative_frame(float f){
 return f<=388.? f-384.:f<408.?mix(4.,13.,(f-388.)/19.):f-412.;
}

// Vertices are in cut-plane units. COLOR encodes each fragment's centre,
// stable seed and bank, so translation and foreshortening are rigid per piece.
uniform sampler2D actor : filter_linear, repeat_disable;
uniform vec2 texel_size;
uniform vec2 pivot;
uniform float orientation = 0.0;
uniform float span = 0.0;
uniform float unit_scale = 1.0;
uniform float clock_seed = 0.0;
varying vec2 from_cut;
varying float breakup;
varying float flare;
varying float coverage;
varying float piece;
varying vec2 xy_local;
float pulse(float x,float w){return exp(-x*x/(w*w));}
void vertex(){
 float f=movie_frame();
 seq=f;
 vec2 local=VERTEX;
 float seed=COLOR.b;
 float sign_y=COLOR.a<.5?-1.:1.;
 vec2 mid=(COLOR.rg-vec2(.5))*vec2(2200.,1800.);
 vec2 wh=local*zoom;
 from_cut=wh;
 xy_local=local;
 piece=seed;
 float w=gather(f);
 float amp=mix(1.,zoom,w)*squeeze(f);
 vec2 center=mix(turn(tilt*w)*(pivot-pan(f)),turn(ROLL)*vec2(span,0.),w);
 vec2 at=CENTER+(center+turn(orientation+tilt*w)*local)*amp+frame_offset(f);
 float strength=1.;
 breakup=0.;
 flare=0.;
 if(f>=443.){
   float n=f-443.;
   float rise=1.-pow(max(0.,1.-n/13.),3.);
   float pull=smoothstep(9.,29.,n);
   float wipe=smoothstep(30.,43.,n);
   float roll=ROLL-.046*smoothstep(0.,16.,n)-.094*smoothstep(16.,42.,n);
   float travel=sign_y*(17.+150.*rise+90.*pull+640.*wipe);
   vec2 slide=vec2(travel*(sign_y<0.?1.:.69),sign_y*(10.+142.*rise+91.*pull+760.*wipe));
   float clock=n-(5.+seed*5.+abs(mid.y)*.019);
   float age=max(0.,clock/21.);
   float rot=(seed-.5)*(1.73+2.81*seed)*age;
   float depth=clamp((fract(79.231*seed+clock_seed)-.38)*age*age,-.86,.78);
   float scale=1./(1.-depth);
   vec2 axis=mid*zoom;
   vec2 q=turn(rot)*((wh-axis)*vec2(cos(age*(.42+seed)*2.4),cos(1.17*age*(1.-seed))));
   vec2 dir=vec2(fract(seed*771.3)-.5,sign_y*(.08+.83*fract(seed*912.8)));
   vec2 impulse=(dir*vec2(516.,286.)+axis*.79+vec2(sign_y*67.,0.))*age*age;
   vec2 p=turn(.034*sign_y*rise)*(vec2(span*zoom,0.)+axis+q+impulse);
   float pop=1.+.115*pulse(n-2.,1.6)-.066*smoothstep(2.,13.,n);
   at=CENTER+turn(roll)*(p*scale+slide)*pop+vec2(-24.,11.)*pulse(n-2.,1.4);
   breakup=smoothstep(0.,4.,clock);
   flare=pulse(n-2.,2.1);
   strength=1.-smoothstep(25.+7.*seed,38.+5.*seed,n);
 }
 if(f<359. || (f>=408. && f<443.) || f>=487. || strength<.001){
   at=vec2(-400.,-400.);
   strength=0.;
 }
 coverage=strength;
 VERTEX=at;
 COLOR=vec4(1.);
}
float bodyAlpha(vec2 uv){return texture(actor,uv).a;}
void fragment(){
 float f=seq;
 vec4 original=texture(actor,UV);
 float a=original.a;
 float w=gather(f);
 vec2 d=texel_size*clamp(1.65/(mix(1.,zoom,w)*unit_scale),1.,3.9);
 float a1=bodyAlpha(UV+vec2(d.x,0.));
 float a2=bodyAlpha(UV-vec2(d.x,0.));
 float a3=bodyAlpha(UV+vec2(0.,d.y));
 float a4=bodyAlpha(UV-vec2(0.,d.y));
 float outline=max(max(a1,a2),max(a3,a4))-min(min(a1,a2),min(a3,a4));
 float outside=max(max(a1,a2),max(a3,a4));
 float core=smoothstep(.15,.61,a);
 float edge=smoothstep(.03,.61,outline);
 vec3 col=original.rgb;
 float op=max(a,outside*edge);
 float dark=smoothstep(365.,377.,f);
 float scan=abs(from_cut.y);
 float detail=length(texture(actor,UV+d*.69).rgb-texture(actor,UV-d*.69).rgb);
 vec3 sepia=vec3(.014,.009,.023)+col*.038+min(detail*.24,.33)*vec3(.81,.56,.35);
 vec3 gold=vec3(1.,.86,.57);
 float t=relative_frame(f);
 float fire=pulse(t+span*zoom/405.,1.7);
 float shine=exp(-scan*.41)*(f>381.?.9:0.);
 if(f>=443.){
   sepia+=col*.17+vec3(.105,.071,.20)*breakup*(.1+piece*1.5);
   edge*=.88;
   fire=flare;
   shine+=exp(-scan*.045)*flare;
 }
 col=mix(col,sepia,dark);
 col+=edge*gold*(1.25+fire*.45)*dark;
 col+=shine*gold*(1.+fire*.5);
 if(f>=384.&&f<386.){col=mix(vec3(.065,.036,.115),vec3(.98,.77,.38),exp(-scan*.09));op=core;}
 if(f>=386.&&f<388.){col=mix(vec3(1.,.95,.83),vec3(.52,.36,.89),.18);op=core;}
 if(tier>.5){
    vec2 r=d*2.75;
    float rim=bodyAlpha(UV+r)+bodyAlpha(UV-r)+bodyAlpha(UV+vec2(r.x,-r.y))+bodyAlpha(UV+vec2(-r.x,r.y));
    float glow=clamp(rim*.075,.0,.26)*dark*(1.-core);
    op=max(op,glow);
    col+=vec3(.87,.52,.21)*glow*3.3;
 }
 float through=1.;
 if(f<365.){
   vec2 uv=(SCREEN_UV-.5)*screen_space/(CENTER*2.)+.5;
   through=texture(film,(MATTE+clamp(uv,vec2(0.),vec2(1.))*vec2(191.,107.))/CARRIER).r;
   through=max(through,smoothstep(363.,365.,f));
 }
 COLOR=vec4(col,op*coverage*through);
}

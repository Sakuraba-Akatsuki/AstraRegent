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

// a is the film frame. The contact is mostly held in world space. The
// force propagating through it and the optical layers have their own clocks.
float impact_clock(float a){
 if(a<272.0)return a;
 if(a<298.0)return 272.0+(a-272.0)*1.10;
 if(a<312.0)return 300.6+(a-298.0)*(3.4/14.0);
 if(a<321.0)return 304.0+(a-312.0)*(17.0/9.0);
 if(a<325.0)return 321.0+(a-321.0)*2.89;
 if(a<335.0)return 332.56+(a-325.0)*0.28;
 if(a<339.0)return 335.36+(a-335.0)*1.84;
 if(a<348.0)return 342.72+(a-339.0)*0.275;
 if(a<354.0)return 345.195+(a-348.0)*1.42;
 if(a<366.0)return 353.715+(a-354.0)*0.40;
 if(a<372.0)return 358.515+(a-366.0)*0.87;
 if(a<377.0)return 363.735+(a-372.0)*1.375;
 if(a<383.0)return 370.61+(a-377.0)*2.61;
 if(a<392.0)return 386.27+(a-383.0)*1.18;
 if(a<420.0)return 396.89+(a-392.0)*(23.11/28.0);
 return a;
}
float load_tap(float a,float start_at){
 float delta=a-start_at;
 return step(0.0,delta)*exp(-0.43*max(delta,0.0));
}
float hammer(float a){
 return load_tap(a,321.0)+0.59*load_tap(a,331.0)+0.71*load_tap(a,340.0)+0.79*load_tap(a,348.0)+0.90*load_tap(a,355.0)+0.95*load_tap(a,361.0)+0.73*load_tap(a,366.0);
}
// Frame numbers are local to the 60 Hz stone pass. Angles are in radians.
// Keep this function bit-for-bit equal in the offline shot and the canvas actors.
void fall_camera(float k,float a, out vec3 eye, out vec3 back, out vec3 lateral, out vec3 top, out vec2 principal, out float lens, out float stone_y){
 float tau=(k-321.0)/60.0;
 float haul=smoothstep(253.0,301.0,k);
 float high=smoothstep(265.0,302.0,k);
 float fly=smoothstep(250.0,318.0,k);
 float rush=pow(clamp((k-304.0)/17.0,0.0,1.0),2.07);
 float plunge=pow(clamp((k-303.0)/18.0,0.0,1.0),1.83);
 float catch_up=1.0-pow(1.0-clamp((k-321.0)/4.0,0.0,1.0),3.0);
 float bounce=smoothstep(325.0,332.0,k);
 float fracture=smoothstep(332.0,359.0,k);
 float rip=1.0-pow(1.0-smoothstep(362.0,413.0,k),1.76);
 float leave=smoothstep(404.0,485.0,k);
 float yaw=-0.405*fly+0.20*smoothstep(320.0,363.0,k)+0.385*smoothstep(360.0,407.0,k)-0.18*leave;
 float rail=mix(8.24*cos(0.355),2.56,haul)+0.16*plunge+0.30*bounce+1.70*fracture+3.37*rip;
 float altitude=mix(8.24*sin(0.355),4.58,high)-3.47*plunge-0.275*catch_up+0.20*bounce+0.545*fracture+4.18*rip;
 float pitch_angle=0.355+0.180*high-0.317*plunge-0.049*catch_up+0.023*bounce+0.104*fracture+0.325*rip;
 lens=1.264-0.155*haul-0.045*plunge+0.055*fracture+0.105*rip;
 principal=vec2(0.162,-0.142)+vec2(-0.140,0.175)*haul+vec2(-0.006,-0.098)*plunge+vec2(0.003,0.022)*bounce+vec2(0.031,-0.033)*fracture+vec2(0.038,0.034)*rip;
 rail=mix(rail,9.16*cos(0.355),leave);
 altitude=mix(altitude,9.16*sin(0.355),leave);
 pitch_angle=mix(pitch_angle,0.355,leave);
 lens=mix(lens,1.202,leave);
 principal=mix(principal,vec2(0.162,-0.142),leave);
 // Stop chasing when the two surfaces meet. Creep in against the resistance.
 float hold=smoothstep(318.0,322.0,a)*(1.0-smoothstep(371.0,388.0,a));
 float tighten=smoothstep(322.0,370.0,a);
 float power=hammer(a);
 float burst=step(377.0,a)*exp(-0.19*max(0.0,a-377.0));
 float lead=clamp((a-372.0)/12.0,0.0,1.0);
 float jump=1.0-pow(1.0-lead,3.4);
 float lock_rail=3.04-0.28*tighten+2.72*jump;
 float lock_height=1.26+0.095*tighten+1.67*jump;
 rail=mix(rail,lock_rail,hold);
 altitude=mix(altitude,lock_height,hold);
 pitch_angle=mix(pitch_angle,0.314+0.08*tighten+0.115*jump,hold);
 principal=mix(principal,vec2(.056,-.011)+vec2(.018,.023)*tighten,hold);
 yaw=mix(yaw,-.36+.093*tighten+.35*jump,hold);
 lens=mix(lens,1.068+0.036*tighten-0.107*jump,hold);
 float impact=load_tap(a,321.0);
 float pressure_jitter=.0055*hold+power*.009;
 principal+=vec2(0.68*sin(a*1.438),0.86*cos(a*1.748))*pressure_jitter;
 principal+=vec2(-.014,-.047)*impact+vec2(.003,.026)*load_tap(a,323.0);
 principal+=vec2(.047*cos((a-377.0)*1.91),.074*sin(1.433*(a-377.0)-.99))*burst;
 principal+=vec2(.015,-.032)*load_tap(a,382.0);
 vec3 spine=vec3(sin(yaw),0.0,-cos(yaw));
 vec3 vertical=vec3(0.0,1.0,0.0);
 lateral=vec3(cos(yaw),0.0,sin(yaw));
 top=vertical*cos(pitch_angle)-spine*sin(pitch_angle);
 back=vertical*sin(pitch_angle)+spine*cos(pitch_angle);
 eye=rail*spine+altitude*vertical;
 float hover=2.105+0.028*sin(k*0.09)+0.793*high+0.066*smoothstep(294.0,305.0,k);
 float crush=0.236*smoothstep(0.012,0.15,tau)+0.059*smoothstep(0.23,0.35,tau)+0.047*smoothstep(0.514,0.576,tau);
 float sink=clamp((a-374.0)/18.0,0.0,1.0);
 stone_y=0.163+hover*(1.0-rush)-crush-4.8*sink*sink;
}

uniform sampler2D actor : filter_linear,repeat_disable;
uniform vec2 placed;
uniform vec2 extent;
uniform vec2 source_center;
uniform vec2 texel_size;
uniform float clock_seed;
uniform float unit_scale=1.;
float phase_delay(){
 return clamp(abs(placed.x-CROSSING.x)*.0200,0.,16.);
}
float fall_frame(vec2 uv,float id){
 float breakwave=(1.-uv.y)*18.+pulse(uv.x-.5,.3)*1.33;
 float edge=2.4*sin(uv.x*16.+3.*clock_seed)+1.9*cos(uv.y*21.+clock_seed);
 return BREAK_AT+phase_delay()+breakwave+id*5.1+edge;
}
float grow_in(float f){
 return smoothstep(338.,372.,f-phase_delay()*.54);
}
float body_zoom(float f){
 return zoom*(1.+.022*smoothstep(359.,430.,f)+.048*pulse(f-IMPACT,4.)+.014*pulse(f-457.,8.));
}
vec2 stage_pos(float f,float uframe){
 float hard=smoothstep(IMPACT-1.,IMPACT+4.,f);
 float press=smoothstep(IMPACT+8.,IMPACT+39.,f);
 float lag=phase_delay();
 float sag=smoothstep(466.+lag,489.+lag,f);
 float hold=pulse(f-444.-lag*.42,5.1);
 vec2 q=placed;
 q.y+=17.*(1.-grow_in(f))+9.*hard+12.*press+24.*sag-8.*hold;
 q.x+=sin(clock_seed*32.+f*1.41)*hold*3.;
 q.x=mix(q.x,CROSSING.x,.046*press+.07*sag);
 // First a jolt, then the loss of purchase. Weight passes through each foot.
 float when=uframe-.38*lag;
 float sign_x=clamp((placed.x-CROSSING.x)/129.,-1.,1.);
 float impulse=hammer(when);
 float wrench=smoothstep(321.,326.,when)*(1.-smoothstep(331.,348.,when));
 float suspend=smoothstep(323.,340.,when)*(1.-smoothstep(369.,385.,when));
 float escape=smoothstep(374.,381.,when)*(1.-smoothstep(383.,396.,when));
 q.x+=sign_x*(9.*wrench+5.*impulse+84.*escape);
 q.y-=27.*wrench+12.*suspend+5.*impulse+59.*escape;
 q.x+=suspend*sin(uframe*1.41+clock_seed*19.)*3.24;
 q.y+=suspend*cos(uframe*1.83+clock_seed*28.)*2.66;
 return q;
}
vec2 broken(vec2 start,float f,float a,float idx,float spin){
 float u=clamp(a,0.,1.);
 float shock=sin(3.14159265*u);
 float drop=u*u;
 float dx=start.x-CROSSING.x;
 float inward=1.-.77*pow(u,1.35);
 vec2 at=vec2(CROSSING.x+dx*inward,start.y);
 at.y+=drop*(330.+.34*abs(dx))-shock*(9.+23.*idx);
 at.x+=spin*shock*(27.+17.*idx);
 return at;
}

// Resolve the original game mask's foot point on the horizontal grid.
// The body, mirror, detached pieces and dust stay in that actor's billboard.
void track_actor(float tick,float real_time,inout vec2 pos,out vec3 optics,out vec3 bead,out vec3 pole){
 vec3 eye; vec3 back; vec3 lateral; vec3 top;
 vec2 principal; float lens; float stoney;
 float k=tick-START;
 fall_camera(k,real_time,eye,back,lateral,top,principal,lens,stoney);
 optics=vec3(principal,lens);
 vec3 view=eye-vec3(0.,stoney,0.);
 bead=vec3(dot(lateral,view),dot(top,view),-dot(back,view));
 vec3 wing=normalize(top*.91+back*.40+lateral*(.118*sin(1.87*k/60.)));
 vec3 normal_stone=normalize(mix(wing,vec3(.0,1.,.0),smoothstep(297.6,320.22,k)));
 pole=vec3(dot(lateral,normal_stone),dot(top,normal_stone),-dot(back,normal_stone));
 float deck=placed.y+extent.y*zoom*.5;
 float y_up=CROSSING.y-deck;
 float zslot=8.24*y_up/(1080.*1.264*sin(.355)-y_up*cos(.355));
 float reference=8.24+zslot*cos(.355);
 float xslot=(placed.x-CROSSING.x)*reference/(1080.*1.264);
 vec3 foot=vec3(xslot,0.,zslot)-eye;
 float depth=max(.42,-dot(foot,back));
 vec2 foot_xy=CENTER+vec2(1080.,-1080.)*(principal+lens*vec2(dot(foot,lateral),dot(foot,top))/depth);
 float magnification=(lens/1.264)*(reference/depth);
 // Keep close sprites readable at the nadir with a continuous roll-off.
 float near_gain=max(0.,magnification-1.30);
 magnification=min(magnification,1.30)+0.57*(1.-exp(-near_gain/0.57));
 pos=foot_xy+magnification*(pos-vec2(placed.x,deck));
}
// Use the ray/ellipsoid discriminant to cut the real stone silhouette out
// of the live sprite. No screen-fixed hole when the lens moves past the rim.
float behind_stone(vec2 coord,vec3 optics,vec3 bead,vec3 pole){
 vec3 ray=vec3(((coord-CENTER)/vec2(1080.,-1080.)-optics.xy)/optics.z,1.);
 float shape=1./(.308*.308)-1.;
 float da=dot(ray,pole),va=dot(bead,pole);
 float a=dot(ray,ray)+shape*da*da;
 float b=dot(ray,bead)+shape*da*va;
 float c=dot(bead,bead)+shape*va*va-.536*.536;
 return smoothstep(-.011,.001,c-b*b/a);
}

uniform float echo=0.;
varying flat float life;
varying flat float heat;
varying flat float seed;
varying flat float gain;
varying vec2 stage;
varying flat vec3 optics;
varying flat vec3 bead;
varying flat vec3 pole;
varying flat float exposure_frame;
varying flat float stress_pulse;
void vertex(){
 float shot=movie_frame()-START;
 float f=START+impact_clock(shot);
 seq=f;
 exposure_frame=shot;
 stress_pulse=hammer(shot-.38*phase_delay());
 float id=COLOR.b;
 vec2 cell=COLOR.rg;
 float spin=rand2(cell*152.+vec2(clock_seed,-clock_seed))*2.-1.;
 float start=fall_frame(cell,id);
 float age=clamp((f-start)/(29.+id*16.),0.,1.);
 float scale=body_zoom(f);
 vec2 mid=(cell-.5)*extent;
 vec2 home=stage_pos(f,shot);
 vec2 diff=(VERTEX-mid);
 float transfer=f-phase_delay()*.44;
 float pressure=.048*smoothstep(435.,441.,transfer)*(1.-smoothstep(456.,473.,transfer));
 pressure+=.078*pulse(transfer-439.,3.)+.047*hammer(shot-.38*phase_delay());
 home.y+=pressure*extent.y*scale*.5;
 float away=clamp((placed.x-CROSSING.x)/130.,-1.,1.);
 float lean=.041*sin(7.*clock_seed)*smoothstep(436.,455.,f);
 lean+=away*(.119*pulse(shot-328.-.37*phase_delay(),6.8)+.18*pulse(shot-381.,9.));
 lean+=.041*sin(clock_seed*11.52+shot*.47)*smoothstep(320.,327.,shot)*(1.-smoothstep(370.,383.,shot));
 vec2 rot=vec2(cos(5.2*age*spin),cos(6.27*age*id));
 vec2 piece=turn(age*spin*5.1)*(diff*rot)*(1.-age*age);
 vec2 normal=turn(lean)*vec2(mid.x,mid.y*(1.-pressure))*scale;
 vec2 pt=broken(home+normal,f,age,id,spin)+turn(lean)*(piece*vec2(1.,1.-pressure))*scale;
 float opacity=grow_in(f)*(1.-smoothstep(.57,.96,age));

 if(f<110.){
   float floorY=source_center.y+extent.y*.5;
   vec2 surf=source_center+VERTEX;
   surf.y=floorY+3.+(floorY-surf.y)*.52;
   pt=CENTER+(surf-CENTER)*roomZoom(f)+roomPan(f);
   opacity=echo*smoothstep(33.,47.,f)*(1.-smoothstep(63.,86.,f))*.47;
 }else if(echo>.5){
   // Follow the compressed foot, excluding the capture's transparent bleed.
   float hem=(extent.y*.5-6.*unit_scale)*scale*(1.-pressure);
   float deck=home.y+sin(lean)*VERTEX.x*scale+cos(lean)*hem;
   pt.y=deck+.8+.59*(deck-pt.y)+smoothstep(440.,474.,f)*84.*(1.-UV.y);
   pt.x=mix(pt.x,CROSSING.x,smoothstep(437.,475.,f)*.65*(1.-UV.y));
   opacity*=.60*(1.-smoothstep(440.,476.,f));
   opacity+=.32*smoothstep(330.,351.,f)*(1.-smoothstep(349.,379.,f));
 }
 vec3 camera_info; vec3 stone_view; vec3 stone_axis;
 track_actor(f,shot,pt,camera_info,stone_view,stone_axis);
 optics=camera_info;
 bead=stone_view;
 pole=stone_axis;
 VERTEX=pt;
 stage=pt;
 life=age;heat=pulse(f-start,3.)+.34*pulse(f-start+7.,6.);
 seed=id;
 gain=opacity;
}
float alpha_at(vec2 uv){return texture(actor,uv).a;}
void fragment(){
 float f=seq;
 vec2 u=UV;
 if(echo>.5)u.x+=.008*sin(f*.12+u.y*49.)*(1.-u.y);
 vec4 src=texture(actor,u);
 vec2 s=texel_size*clamp(1.7/max(.22,zoom*unit_scale),1.,4.);
 float a=alpha_at(u+vec2(s.x,0.)),b=alpha_at(u-vec2(s.x,0.));
 float d=alpha_at(u+vec2(0.,s.y)),e=alpha_at(u-vec2(0.,s.y));
 float big=max(max(a,b),max(d,e));
 float rim=smoothstep(.04,.74,big-min(min(a,b),min(d,e)));
 float phase=smoothstep(379.,430.,f);
 float shove=stress_pulse;
 float hot=pulse(f-448.-phase_delay()*.39,3.1)+pulse(f-457.-phase_delay()*.42,3.);
 float g=rand2(floor(u*extent*.19));
 float vein=pulse(f-fall_frame(u,g),3.1);
 vec3 gold=vec3(1.,.69,.27);
 vec3 c=src.rgb*vec3(.94,.86,1.)+vec3(.045,.012,.081);
 float ink=smoothstep(422.,436.,f);
 vec3 deep=c*.47+vec3(.025,.012,.037);
 c=mix(c,deep,ink*.95);
 c+=rim*mix(vec3(.44,.48,1.),gold,phase)*(.61+.21*phase+.26*hot);
 c+=vec3(.27,.146,.036)*pulse(u.y-.92,.33)*hot;
 c+=vec3(.49,.27,.08)*pulse(u.y-.82,.19)*phase*step(441.,f);
 c+=mix(gold,vec3(.89,.82,1.),seed)*(.54*vein+.98*heat+.81*life);
 float alpha=max(src.a,.91*rim*big)*gain;
 if(echo>.5){
   c=mix(c*vec3(.64,.55,.9),vec3(.53,.42,.97),.27)+rim*gold*.32;
   alpha*=smoothstep(.14,1.,u.y);
 }else{
   float n=exposure_frame;
   float charge=smoothstep(321.,362.,n)*(1.-smoothstep(365.,371.,n));
   float inside=1.-smoothstep(60.,792.,abs(stage.x-1020.));
   float floorLight=smoothstep(.24,1.,u.y);
   c+=shove*(.052+.21*floorLight+rim*.53)*mix(gold,vec3(.4,.82,1.),charge);
   c+=vec3(.15,.36,.87)*inside*charge*(rim*.70+floorLight*.29);
   c*=1.-.66*smoothstep(365.,371.,n)*(1.-smoothstep(371.,372.,n));
   if(n>=372.&&n<377.){
     c=mix(vec3(.004,.004,.018),vec3(.99,.68,.25),rim*.39);
     alpha=max(alpha,src.a*.94);
   }
   if(n>=377.){
     float release_flash=exp(-.189*(n-377.));
     c+=vec3(1.19,1.41,1.98)*release_flash*(.39+.53*inside+.8*rim);
     alpha*=1.-.56*release_flash*inside;
   }
   float release=smoothstep(473.,504.,f);
   alpha*=(1.-smoothstep(695.+28.*release,993.+42.*release,stage.y)*release);
 }
 if(f>348.&&exposure_frame<376.){
    alpha*=behind_stone(stage,optics,bead,pole);
 }
 COLOR=vec4(c,alpha);
}
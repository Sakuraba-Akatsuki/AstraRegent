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

uniform sampler2D battle : filter_linear,repeat_disable;
uniform sampler2D empty_room : filter_linear,repeat_disable;
uniform float actor_shift=0.;
uniform float armed=0.;
uniform float carries=0.;
void vertex(){
 seq=movie_frame();
}
void fragment(){
 vec2 p=(UV-.5)*screen_space;
 vec2 v=p/(CENTER*2.)+.5;
 float f=seq;
 float reveal=1.-smoothstep(34.,46.,f);
 v.x-=reveal*actor_shift;
 vec2 within=clamp(v,vec2(.0004,.0006),vec2(.9996,.9994));
 vec3 shot=texture(film,within*vec2(1.,1080./1200.)).rgb;
 float cover=1.-smoothstep(.50,.505,max(abs(v.x-.5),abs(v.y-.5)));
 float trans=texture(film,(MATTE+within*vec2(191.,107.))/CARRIER).r;
 // Expand the uncompromised source battle when there is no overlay outside the opening crop.
 if(f<8.0){trans=1.;}
 if(f<50.0&&cover<.5){trans=mix(1.,.04,smoothstep(0.,45.,f));}
 vec2 at=UV;
 if(f<50.){
   float a=smoothstep(3.,20.,f);
   float z=1.+.015*a+.034*smoothstep(34.,43.,f);
   vec2 origin=vec2(.3875+actor_shift,.457);
   at=origin+(UV-origin)/z;
 }else if(f>=359.&&f<384.){
   float w=gather(f);
   at=(pan(f)+turn(-tilt*w)*(p-frame_offset(f))/mix(1.,zoom,w)-CENTER)/screen_space+.5;
 }else{trans=0.;}
 vec3 room=texture(battle,clamp(at,vec2(.002),vec2(.998))).rgb;
 if(f>=359.&&f<384.)room=texture(empty_room,clamp(at,vec2(.002),vec2(.998))).rgb;
 float safe=step(.0,at.x)*step(.0,at.y)*step(at.x,1.)*step(at.y,1.);
 vec3 col=shot*cover+room*trans*safe;
 if(tier<.5&&((f>=384.&&f<388.)||(f>=444.&&f<451.)||(f>=476.&&f<484.))){
   col*=.72;
 }
 if(carries>.5&&f<14.){
   // The sprite picked up from the board has already assumed this pose in the
   // foreground. The early, small projection of the filmed blade must stay hidden.
   float arrive=smoothstep(10.5,13.5,f);
   vec3 arena=room*mix(1.,.76,smoothstep(3.,14.,f));
   col=mix(arena,col,arrive);
 }
 if(armed<.5){col=texture(battle,UV).rgb;}
 COLOR=vec4(col,1.);
}

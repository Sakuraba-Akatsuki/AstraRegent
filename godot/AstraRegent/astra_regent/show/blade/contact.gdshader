shader_type canvas_item;
render_mode unshaded, blend_add;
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

uniform float span;
uniform float size_mul;
uniform float seed;
varying float event_time;
void vertex(){
 float f=movie_frame();seq=f;
 float t=relative_frame(f);
 bool second=f>=443.;
 float sweep=t+span*zoom/405.;
 event_time=second?f-444.3:sweep;
 vec2 at=vec2(-2200.);
 if((f>=381.&&f<408.)||(f>=443.&&f<466.)){
  vec2 local=(UV-.5)*vec2(680.,402.)*size_mul;
  float scale=second?1.+.048*exp(-pow(abs((f-445.)/1.6),2.)):squeeze(f);
  at=CENTER+turn(ROLL)*(local+vec2(span*zoom*scale,0.))+frame_offset(f);
 }
 VERTEX=at;
}
void fragment(){
 vec2 p=(UV-.5)*vec2(680.,402.);
 float t=event_time;
 float slow=step(443.,seq);
 float time=clamp(t,0.,22.);
 float intensity=smoothstep(-1.5,0.,t)*(1.-smoothstep(4.,19.,t));
 float impulse=exp(-t*t/6.0);
 vec2 a=abs(p);
 float blade=exp(-a.y*.25-a.x*.009);
 float glow=exp(-length(p*vec2(.62,1.45))*.021);
 vec2 b=abs(turn(-.91)*p);
 float spike=max(0.,1.-b.x*.415-b.y*.0078)+max(0.,1.-b.x*.011-b.y*.37);
 vec3 c=vec3(1.,.44,.09)*glow*(.73*intensity+.82*impulse);
 c+=vec3(1.,.92,.72)*(blade*(.63+.57*impulse)+spike*impulse);
 float angle=atan(p.y,p.x);
 float rays=pow(abs(sin(angle*12.+seed*.82+cos(angle*6.)*3.2)),39.);
 float dist=length(p*vec2(.63,1.));
 float travel=exp(-abs(dist-17.-time*10.)*.045)*smoothstep(6.,41.,dist);
 c+=vec3(.94,.6,.3)*rays*travel*intensity*(.6+.25*tier);
 float edge=1.-smoothstep(.34,.498,max(abs(UV.x-.5),abs(UV.y-.5)));
 float strength=(1.-smoothstep(7.,17.,t))*smoothstep(-1.35,0.,t);
 COLOR=vec4(c*edge*strength*(.62+.16*tier)*(1.-.24*slow),1.);
}

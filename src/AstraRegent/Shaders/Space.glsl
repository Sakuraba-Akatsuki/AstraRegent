// Local celestial coordinates. One unit is 1/540 of the height of the camera gate.
// The only lookup data in this volume is a seeded lattice of random scalars.
const float CIRCLE=6.28318530718;
const float PI_H=1.57079632679;
const vec2 GATE=vec2(960.,540.);
float sat(float a){return clamp(a,0.,1.);}
float sqr(float v){return v*v;}
float lobe(vec2 at,vec2 radii){vec2 x=at/radii;return exp(-dot(x,x));}
float bump(float x){return exp(-x*x);}
mat2 turn(float a){
 float c=cos(a),s=sin(a);
 return mat2(vec2(c,s),vec2(-s,c));
}
vec3 spin(vec3 p,vec3 axis,float a){
 return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));
}
vec4 lattice(vec2 p){
 return textureLod(turbulence,(mod(p,256.)+.5)/256.,0.);
}
float noise3(vec3 x){
 vec3 i=floor(x),f=fract(x);
 f=f*f*(3.-2.*f);
 vec2 a=lattice(i.xy+f.xy+vec2(37.,17.)*i.z).rg;
 return mix(a.r,a.g,f.z);
}
vec2 noisePair(vec3 x){
 vec3 i=floor(x),f=fract(x);
 f=f*f*(3.-2.*f);
 vec4 a=lattice(i.xy+f.xy+vec2(37.,17.)*i.z);
 return mix(a.rb,a.ga,f.z);
}
vec3 octave(vec3 p){
 return vec3(.00*p.x+.80*p.y+.60*p.z,-.80*p.x+.36*p.y-.48*p.z,-.60*p.x-.48*p.y+.64*p.z);
}
float mist(vec3 pos){
 vec3 p=pos;
 float v=.514*noise3(p);p=2.046*octave(p)+19.;
 v+=.254*noise3(p);p=2.018*octave(p)+2.;
 v+=.135*noise3(p);p=2.129*octave(p)+14.;
 v+=.065*noise3(p);
 if(detail_level>1.5)v+=.032*noise3(2.17*octave(p)+35.);
 else v+=.016;
 return v;
}
float fibers(vec3 p){
 float a=1.-abs(2.*noise3(p)-1.);
 p=octave(p)*2.21;
 float b=1.-abs(2.*noise3(p)-1.);
 float c=1.-abs(2.*noise3(octave(p)*2.18)-1.);
 return sqr(.57*a+.28*b+.15*c);
}
vec3 stars(vec2 p,float side,float seed,float radius){
 vec2 xy=p/side;
 vec2 tile=floor(xy);
 vec4 k=lattice(tile+vec2(seed,seed*3.));
 vec2 f=(fract(xy)-(.14+.72*k.xy))*side;
 float r2=dot(f,f);
 float size=radius*(.58+.89*k.z);
 float strong=smoothstep(.843,1.,k.w);
 float energy=(.08+.20*k.w+.62*strong)*k.z;
 float core=exp2(-r2/(size*size));
 float airy=exp2(-r2/(size*size*14.))*.088*strong;
 vec3 color=mix(vec3(.62,.76,1.),vec3(1.,.78,.57),smoothstep(.22,.77,k.x));
 return color*(core+airy)*energy;
}
vec3 firmament(vec2 pixel,float t,int kind){
 vec2 p=(pixel-.5*GATE)/540.;
 // Stars are placed at several distances from the gentle tracking camera.
 // Their luminance is constant. There are no sprite flares or twinkle clock.
 vec2 drift=vec2(.57*t+2.*sin(t*.141),1.8*sin(.16*t));
 vec3 light=stars(pixel+drift*.33,4.9,13.,.294)*.35;
 light+=stars(pixel+drift*.61,11.7,47.,.407)*.66;
 light+=stars(pixel+drift,29.,83.,.66)*.94;
 light+=stars(pixel+drift*2.2,59.,28.,.834)*.87;
 vec2 tilted=turn(kind==0?-.44:kind==1?.42:-.23)*p;
 float band=kind==0?tilted.y+.057:kind==1?tilted.y+.193:tilted.y+.13;
 float nebula=kind==2?smoothstep(.13,.75,length(p*vec2(.84,1.5))):1.;
 float curve=band+.083*sin(tilted.x*4.5+float(kind));
 float h=1.-smoothstep(.052,.61,abs(curve));
 vec3 shade=kind==2?vec3(.044,.012,.031):kind==1?vec3(.013,.019,.065):vec3(.019,.056,.109);
 vec3 cold=kind==2?vec3(.194,.023,.094):kind==1?vec3(.095,.079,.235):vec3(.05,.132,.189);
 vec3 warm=kind==2?vec3(.42,.116,.153):kind==1?vec3(.119,.165,.328):vec3(.237,.176,.294);
 vec3 ray=normalize(vec3(tilted,1.04));
 vec3 eye=vec3(t*.007,.045*sin(.091*t),4.+float(kind)*11.);
 float opacity=0.;vec3 glow=vec3(0.);
 // A shallow optically thin volume, sampled along a ray. Lateral advection
 // and parallax are different at each depth. Dust extinguishes distant stars.
 for(int j=0;j<4;j++){
   float z=float(j), dist=2.9+z*.48;
   vec3 q=eye+ray*dist+vec3(0.,t*.003*z,.022*t);
   q.y*=1.6;
   vec2 shear=noisePair(q*1.38)-.5;
   q.xy+=.61*shear;
   q.x-=.013*t;
   float gas=mist(q*3.19);
   float lane=curve+.129*shear.y+.077*(gas-.5);
   float thick=kind==2?(.066+.934*nebula):(.08+.42*h+.67*bump(lane*8.));
   float knots=smoothstep(.36,.86,gas);
   float dark=smoothstep(.43,.82,noise3(q*6.+.3)+.12*knots);
   float w=thick*knots*knots;
   float wisps=fibers(q*vec3(9.,17.,11.));
   vec3 col=mix(cold,warm,sat(.16+shear.x+.88*gas));
   glow+=col*(.51+wisps)*w*(1.-opacity);
   opacity+=sat(.078*thick+.33*w*dark)*(1.-opacity);
 }
 vec3 small=vec3(tilted*45.,10.3+.014*t+float(kind)*13.);
 float lightlane=bump(curve*10.);
 float milk=mist(small);
 float halo=kind==2?nebula*nebula:lightlane;
 float splinter=noise3(small*14.);
 vec3 laneDust=mix(cold,warm,milk)*(.21+.91*milk)*(.16+.91*splinter*splinter)*halo;
 vec3 base=shade*(.84+.25*milk)+glow*(kind==0?.699:kind==2?.355:.42);
 base+=laneDust*(kind==0?.52:kind==1?.32:.18);
 base+=stars(pixel+drift*.21,2.72,94.,.227)*(.13+.93*halo*milk);
 base+=light*(1.-.42*opacity)*(.45+.42*nebula+.24*halo);
 base*=1.-.22*smoothstep(.55,1.14,length(p));
 return base;
}
// Orthographic camera ray (x,y,-infinity)+(0,0,t). Positive depth runs
// away from the viewer. This intersection is also used for occlusion tests.
float sphereFront(vec2 p,vec3 center,float r){
 vec2 q=p-center.xy;
 return center.z-sqrt(max(.0,r*r-dot(q,q)));
}
float shadowOf(vec3 p,vec3 light,vec3 center,float r,float soft){
 vec3 rel=center-p;
 float u=dot(light,rel);
 float width=length(rel-light*max(.0,u));
 return 1.-smoothstep(r-soft,r+soft,width);
}
vec3 finishColor(vec3 c){
 float m=max(c.r,max(c.g,c.b));
 float peak=min(.84,m)+.16*(1.-exp(-max(.0,m-.84)/.16));
 return c*peak/max(.0001,m);
}

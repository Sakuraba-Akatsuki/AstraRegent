shader_type canvas_item;
render_mode unshaded;
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform float t;
uniform float heat;
uniform float flame;
uniform float shock;
uniform float ring;
uniform vec2 contact;
uniform float weight;
uniform vec2 extent;

float h21(vec2 p) {
 vec3 p3=fract(vec3(p.xyx)*vec3(.1021,.11369,.13787));
 p3+=dot(p3,p3.yzx+19.19);
 return fract((p3.x+p3.y)*p3.z);
}
float grain(vec2 p) {
 vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(h21(i),h21(i+vec2(1.,0.)),f.x),mix(h21(i+vec2(0.,1.)),h21(i+1.),f.x),f.y);
}
float braid(vec2 p) {
 mat2 rot=mat2(vec2(.81,.586),vec2(-.586,.81));
 float g=.55*grain(p);
 p=rot*p*2.19+13.;
 g+=.26*grain(p);p=rot*p*2.28+7.;
 g+=.13*grain(p);
 return g+.06*grain(p*2.71);
}
float fall(vec2 delta,vec2 rad){vec2 k=delta/rad;return exp(-dot(k,k));}
float lane(float y,float a,float b,float feather){return smoothstep(a-feather,a+feather,y)*(1.-smoothstep(b-feather,b+feather,y));}
vec3 metal(float v){
 vec3 v1=mix(vec3(.57,.062,.009),vec3(1.,.332,.024),smoothstep(.0,.36,v));
 v1=mix(v1,vec3(1.,.795,.142),smoothstep(.29,.71,v));
 return mix(v1,vec3(1.,.988,.787),smoothstep(.62,1.04,v));
}
vec2 artUV(vec2 p){return vec2(.5+(p.x-960.)/extent.x,(p.y-77.)/(extent.y-77.));}
void fragment(){
 // Coordinates match the original artwork and the native preview's center line.
 vec2 p=vec2(640.,246.)+vec2(640.,834.)*UV;
 vec2 uv=artUV(p);
 vec3 original=texture(plate,uv).rgb;
 vec3 c=original;
 float w=original.r-original.b;
 float gold=smoothstep(.023,.27,w);
 float blink=.48+.26*sin(5.7*t+.1)+.16*sin(8.33*t)+.1*sin(13.6*t+3.);
 float fire=.22+heat*.65+.16*blink;
 vec2 from=p-vec2(962.,518.);
 // Reflected fire in both iris slits and in the filigree around the cheek.
 vec2 eye=vec2(abs(p.x-963.)-38.7,p.y-446.5);
 float core=fall(eye,vec2(5.1,4.4));
 float gaze=fall(eye,vec2(20.,12.));
 vec3 amber=vec3(1.,.423,.079);
 vec3 hot=vec3(1.,.68,.206);
 c+=amber*(gaze*.36+core*1.45)*fire;
 c+=gold*vec3(.17,.055,.015)*fall(from+vec2(0.,51.),vec2(145.,92.))*fire;
 float hearth=fall(p-vec2(962.,655.),vec2(109.,79.));
 c+=hearth*vec3(.132,.036,.006)*fire;
 c+=gold*hearth*vec3(.59,.192,.015)*(grain(vec2(p.x*.044,p.y*.066+2.8*t))-.45+fire*.53);
 // Turbulent jet. A narrow pour becomes a broad flame with slower eddies
 // at its margins. Its lower edge turns outwards over the billet.
 if(p.x>776.&&p.x<1168.&&p.y>484.&&p.y<719.){
   float z=clamp(from.y/164.,0.,1.);
   float throttle=flame;
   float wind=(sin(t*5.-z*6.)*2.6+sin(t*9.-z*11.)*1.5)*sin(z*2.71);
   float noise=braid(vec2(from.x*.033,from.y*.018-4.83*t));
   float flutter=braid(vec2(from.x*.073+(noise-.5)*1.8,from.y*.030-t*7.3));
   float dx=from.x-wind-(noise-.49)*(7.+17.*z)*throttle;
   float width=11.8+6.*exp(-9.*z)+throttle*(5.+24.*pow(z,1.7));
   float edge=abs(dx)/width;
   float belly=1.08-edge*.88+(noise-.5)*.86+(flutter-.5)*1.02;
   float fuel=lane(p.y,514.,688.,10.);
   float plume=smoothstep(-.33,.2,belly)*fuel;
   float tube=smoothstep(-.17,.16,1.-abs(from.x)/12.5)*lane(p.y,523.,679.,7.);
   float v=clamp(.64*belly+.33*flutter+.061*throttle,.01,1.04);
   float painted=clamp((original.r+original.g*.8)*.56,.0,1.);
   v=mix(v,.65*v+.35*painted,.84);
   c=mix(c,metal(v),max(.70*tube,plume*(.67+.28*throttle)));
   c+=amber*(.244*throttle+.065)*fall(vec2(dx,from.y-87.),vec2(44.+12.*z,105.))*(1.-.91*plume);
   // A surface flame curls upward along the lateral air flow.
   float radial=abs(p.x-962.);
   float r=radial/(62.+67.*throttle);
   float h=680.-p.y;
   if(h>=-6.&&h<116.&&r<1.26){
     float fil=braid(vec2(radial*.036-t*4.95,h*.031-t*2.+sin(p.x*.043)));
     float sp=grain(vec2(radial*.105-t*4.3,h*.072-t*5.8));
     float path=h-2.-throttle*(sin(r*6.3)*9.+13.+9.*sin(4.*r+5.*t))*r;
     float tip=(1.-pow(r,.71))*.76+.93*(fil-.42)+.67*(sp-.42)-abs(path)/(9.+49.*throttle);
     float alpha=smoothstep(-.16,.27,tip)*(1.-smoothstep(.75,1.14,r))*smoothstep(-7.,3.,h);
     c=mix(c,metal(clamp(tip+.08*sp,.03,.945)),alpha*(.085+.73*throttle));
   }
   // Maintain the hot interior of the pour even where the ejecta overlaps.
   float flowWidth=9.2+throttle*(5.+6.*z+2.2*sin(4.*z-11.*t));
   float ribbon=abs(from.x-wind*.67)/flowWidth;
   float flow=(1.-smoothstep(.17,1.04,ribbon))*lane(p.y,521.,685.,8.);
   float gliss=smoothstep(.22,.86,.55*noise+.45*flutter);
   vec3 interior=metal(.52+.24*gliss+.157*(1.-min(1.,ribbon)));
   c=mix(c,max(max(original*.94,interior),c*.90),flow*.97);
   // The triangular inlay and the bevel use their painted value as a mask.
   float span=lane(p.x,904.,1144.,4.);
   float heatline=lane(p.y,680.7,703.-smoothstep(983.,1143.,p.x)*15.5,2.1)*span;
   float crest=fall(vec2(p.x-962.-82.*sin(t*1.84),p.y-687.),vec2(56.,13.));
   c+=heatline*gold*vec3(.38,.49,.22)*(.25*crest+.22*fire+.49*shock);
 }
 // Secondary reflection on the front trim and the wet stone in front.
 float crest=fall(p-vec2(965.,720.),vec2(228.,34.));
 float cut=exp(-abs(p.y-706.)/3.6);
 c+=gold*crest*hot*(.17*fire+.62*shock+.24*cut*flame);
 vec2 shadow=p-vec2(contact.x,694.);
 c*=1.-weight*.5*fall(shadow,vec2(66.,7.8))*smoothstep(659.,679.,p.y);
 vec2 strike=p-vec2(1009.,682.);
 c+=shock*(fall(strike,vec2(112.,54.))*vec3(1.,.35,.09)+fall(strike,vec2(45.,31.))*vec3(.87,1.,.76));
 float radius=length(strike*vec2(1.,2.85));
 float rolling=exp(-abs(radius-ring*249.)/12.)*(1.-ring);
 c+=amber*rolling*gold*.87*step(.001,ring);
 if(p.y>873.){
   float gl=grain(vec2(p.x*.026,p.y*.32+t*.41));
   float slab=fall(p-vec2(960.,1000.),vec2(110.,90.))*smoothstep(879.,923.,p.y);
   float factor=slab*(.56+.78*gl)*smoothstep(.065,.46,original.r);
   c+=factor*(vec3(.22,.083,.013)*(heat*.75+shock*2.1+blink*.28));
 }
 float cover=lane(p.x,653.,1267.,12.)*smoothstep(246.,265.,p.y);
 COLOR=vec4(c,cover);
}

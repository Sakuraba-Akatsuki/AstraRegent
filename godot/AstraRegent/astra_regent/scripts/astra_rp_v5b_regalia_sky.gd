extends RefCounted

# A slit pupil under a moving lid. The iris, corneal reflection and skin
# each move on separate surfaces. Gaze is expressed in eye-local space.
const WATCH := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D nebula : source_color,filter_linear,repeat_disable;
uniform sampler2D cells : filter_linear,repeat_enable;
uniform vec4 gaze;
uniform vec2 shift;
varying vec4 strength;
void vertex(){strength=COLOR;}
float g(float x){return exp(-x*x);}
float h(float x){return clamp(x,0.,1.);}
void fragment(){
 vec2 p=(UV-.5)*vec2(2.48,1.33);
 float t=gaze.x;
 float open_k=gaze.y;
 float burn=gaze.z;
 float focus=gaze.w;
 vec3 cell=texture(cells,.62*UV+vec2(.147,.218)+p*.23).rgb;
 vec2 drift=vec2(.044*t,-.013*t);
 vec3 mist=texture(nebula,clamp(UV*.78+.067+drift,vec2(.001),vec2(.999))).rgb;
 float u=abs(p.x);
 float form=max(0.,1.-u*u);
 float slope=.097*p.x-.076*p.x*p.x+.009*sin(t*3.1);
 float y=p.y-slope;
 float upper=.347*open_k*form*(1.-.211*p.x)+.012*cell.b;
 float lower=.306*open_k*form*(1.+.041*p.x);
 float du=y+upper, dl=lower-y;
 float edge=min(du,dl);
 float shape=smoothstep(-.008,.006,edge)*smoothstep(.0,.061,form);
 vec2 q=p-shift;
 float r=length(q);
 float a=atan(q.y,q.x+.000001);
 float z=sqrt(max(.0,1.-r*r*1.36));
 vec2 iris=q*(1.+.38*r*r);
 float rad=length(iris);
 float slit=abs(iris.x)-(.048+.058*(1.-focus))*max(.0,1.-pow(abs(iris.y)*3.54,1.48));
 float pupil=1.-smoothstep(-.004,.003,slit);
 pupil*=1.-smoothstep(.242,.297,abs(iris.y));
 vec2 radial=vec2(a*.3183099+.006*sin(14.*rad-3.*t),rad);
 vec3 fibres=texture(cells,radial*vec2(3.,.23)+vec2(.0,t*.019)).rgb;
 vec3 rings=texture(cells,radial*vec2(1.,.74)+vec2(.0,-t*.028)).rgb;
 float striae=.53+.25*sin(156.*a+fibres.r*11.+.619*sin(92.*rad))+.17*cos(279.*a+4.*rings.g);
 float eruption=pow(h(.57*fibres.g+.78*rings.b+.51*striae),2.);
 float gold=h(.74-rad*1.27+.51*eruption+.211*sin(a)-.079*cell.r);
 vec3 ember=vec3(1.,.255,.024);
 vec3 iris_col=mix(vec3(.253,.031,.045),vec3(1.,.46,.069),gold)*(.459+.55*eruption+.31*striae);
 iris_col+=vec3(1.,.734,.201)*(.37*eruption+.46*striae)*g((rad-.159)*9.9);
 iris_col+=vec3(1.,.53,.12)*g((rad-.326+.012*rings.g)*139.)*(.44+.42*striae);
 iris_col=mix(iris_col,vec3(.017,.028,.085)+vec3(.18,.31,.8)*fibres.r*(.31+striae),smoothstep(.291,.387,rad+.023*fibres.g));
 iris_col=mix(iris_col,vec3(.006,.002,.024),pupil);
 iris_col+=vec3(1.,.792,.292)*g(slit*128.)*(1.-smoothstep(.164,.281,abs(q.y)))*(.711+.44*burn);
 vec3 sclera=vec3(.011,.014,.035)+mist*vec3(.671,.371,.52)+ember*(.086*cell.g+.22*g((r-.477)*9.)*cell.b);
 vec3 eye=mix(sclera,iris_col,1.-smoothstep(.365,.407,rad));
 eye*=.41+.61*smoothstep(.0,.13,du);
 eye+=mist*vec3(.184,.231,.53)*h(-q.y*6.+.15)*z;
 vec2 sheen=p+vec2(.121+.017*focus,.122);
 eye+=vec3(.773,.891,1.)*(g(length(sheen*vec2(17.,39.)))+g(length((sheen+vec2(.071,-.021))*vec2(66.,63.))));
 eye+=vec3(.418,.608,.931)*g((p.y+.164-.241*p.x*p.x)*193.)*g((p.x+.113)*4.4);
 eye+=vec3(1.,.737,.336)*g((dl-.013)*134.)*.74;
 // Offset and overlap rows of tapered scales along the brow.
 float d=abs(edge);
 vec2 grid=vec2(p.x*9.3+d*4.17,d*15.);
 grid.x+=mod(floor(grid.y),2.)*.5;
 vec2 f=fract(grid)-.5;
 float ridge=f.y+.87*abs(f.x)+.078*cell.r-.25;
 float ridges=g(ridge*10.)*.42+g((ridge-.14)*5.)*.16;
 vec3 skin=vec3(.023,.017,.057)+vec3(.154,.161,.336)*cell.g;
 skin+=ridges*vec3(.55,.29,.176)*(.22+.72*cell.r)*g(d*6.);
 skin+=ember*(.71*cell.g+.39)*g((edge+.018)*47.);
 skin+=vec3(1.,.755,.293)*g((edge+.007)*174.);
 skin+=vec3(.297,.131,.343)*cell.r*g((edge+.084)*26.);
 vec3 col=mix(skin,eye,shape);
 col+=vec3(1.,.594,.136)*g(y*69.)*g(u*1.2)*burn*.428;
 float cover=(1.-smoothstep(.063,.278,-edge))*(1.-smoothstep(.834,1.164,u))*(1.-smoothstep(.484,.656,abs(p.y)));
 COLOR=vec4(col,cover*strength.a);
}
"""
const DUSK := """
 vec2 q=clamp(UV*.86+.067-.037*t*vec2(1.,-.5)+.026*gust,vec2(.001),vec2(.999));
 vec3 dust=texture(TEXTURE,q).rgb;
 float bend=abs(pos.y+.11*pos.x+.18*pos.x*pos.x);
 float horizon=gs((bend-.117*phase_id+.043*gust.x)*19.);
 col=vec3(.012,.011,.039)+dust*vec3(.42,.26,.52)*(1.-.52*phase_id);
 col+=glitter(q,t)*(.81-.54*phase_id);
 col+=vec3(.428,.139,.082)*(1.3*gas.b+.19)*horizon;
 col+=vec3(.963,.301,.092)*gs(r*3.47)*(.242+.396*strike);
 alpha=.964-.349*cool;
"""
const SPINDLE := """
 float twist=.81*exp(-3.69*r)*sin(3.4*t)*(.44+phase_id);
 vec2 q=turn(.263+twist)*pos;
 vec2 adv=q*(.84+.18*phase_id/(r+.067));
 vec2 k=.51+adv*vec2(.439,.861)+gust*.019;
 vec3 dust=texture(TEXTURE,clamp(k,vec2(.011),vec2(.989))).rgb;
 float d=q.y+.098*sin(4.91*q.x+.816*t)+.044*gust.x;
 float lane=gs(d*9.3)*(.37+1.91*gas.r);
 float spark=gs((r-.721*phase_id)*16.);
 col=vec3(.013,.017,.072)+dust*vec3(.45,.36,.571)+glitter(k,t)*.97;
 col+=vec3(.51,.231,.091)*lane*gs(r*1.89);
 col+=vec3(1.,.742,.33)*(gs(r*3.3)*.873+.197*spark)*strike;
 alpha=.839-.29*cool;
"""
const RIVER := """
 vec2 q=UV*.81+.086+vec2(-.039,.021)*t+.022*gust;
 vec3 silk=texture(TEXTURE,q).rgb;
 float stream=pos.y+.108*sin(4.5*pos.x-1.41*t)+.05*gust.x;
 float beam=gs(stream*10.)*(.17+gas.g+.7*silk.r);
 float edge=gs((stream-.073+.031*gas.b)*35.);
 col=vec3(.017,.016,.058)+silk*vec3(.577,.419,.869)+glitter(q,t);
 col+=vec3(.543,.386,.946)*beam+vec3(.38,.704,.96)*edge*.272;
 col+=vec3(1.,.68,.455)*gs(r*5.)*(.32+.431*strike);
 alpha=.839-.386*cool;
"""

const WELL := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D gas : filter_linear,repeat_enable;
uniform vec4 tide;
varying vec4 weight;
void vertex(){weight=COLOR;}
float bell(float x){return exp(-x*x);}
void fragment(){
 vec2 p=(UV-.5)*2.52;
 float t=tide.x;
 float f=tide.y;
 float star=tide.z;
 float r=length(p);
 float a=atan(p.y,p.x+.0001);
 float turn=a*.31831+t*.58/(r+.17)+r*.56;
 vec3 m=texture(gas,vec2(turn*.58,r*.61+.013*t)).rgb;
 float d=r+.04*(m.r-.5);
 vec3 warm=mix(vec3(1.,.245,.057),vec3(1.,.586,.171),star);
 vec3 cold=mix(vec3(.524,.193,.844),vec3(.234,.394,.964),star);
 float disc=bell((d-.519)*3.4)*(.48+.62*m.g);
 float arc=pow(.51+.46*cos(turn*6.283+.17+4.*m.b),3.);
 float seam=bell((d-.331)*64.);
 float wind=bell((d-.573+.094*sin(2.*a+t*7.+.917*m.b))*34.);
 vec3 c=(cold*.861+warm*arc)*disc*(.45+.54*m.r)+seam*warm+.49*wind*cold;
 c+=vec3(1.,.815,.461)*.68*bell((d-.361)*18.)*(.361+m.b);
 c*=smoothstep(.254,.322,d);
 c+=vec3(.011,.006,.034)+vec3(1.,.705,.253)*f*bell((r-.29-.74*f)*51.);
 float mask=(1.-smoothstep(.266,1.207,d))*(.93+.41*m.b);
 COLOR=vec4(c,weight.a*clamp(mask,.0,1.));
}
"""

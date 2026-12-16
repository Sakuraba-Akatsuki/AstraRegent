extends RefCounted
# Each sky uses the common RP field's canvas transform, fade and gust samples.
const TIDAL := """
 vec2 q=turn(-.093)*pos;
 float pinch=1./(.032+dot(q,q));
 float boost=.45+.55*phase_id;
 vec2 lensed=q*(1.-pinch*.041*boost);
 vec2 d=vec2(.5,.48)+lensed*vec2(.394,.741)+gust*.017;
 vec3 silk=texture(TEXTURE,clamp(d+vec2(.0,.026)*t,vec2(.001),vec2(.999))).rgb;
 float belt=gs((q.y+.018*gust.y)*26.);
 float shoulder=abs(q.x)-.123-.84*abs(q.y);
 float shock=gs((shoulder+.096*phase_id+.021*gust.x)*31.);
 float amber=gs(r*3.8);
 col=vec3(.012,.006,.052)+silk*vec3(.51,.37,.612)+glitter(d,t)*.91;
 col+=vec3(.461,.13,.741)*shock*silk.b*boost*1.45;
 col+=vec3(1.,.276,.057)*amber*(.26+.672*belt+.612*strike);
 col+=vec3(1.,.68,.276)*belt*amber*.721*phase_id;
 alpha=.931*smoothstep(.0,.135,t)*(1.-cool*.42);
"""
const LIMB := """
 vec2 radius=vec2((uv.x-.431)*aspect,uv.y+.493);
 float h=length(radius)-.763;
 vec2 lon=vec2(.5+.541*radius.x+.061*t,.49+1.48*h+.061*gust.g);
 vec3 convection=texture(TEXTURE,clamp(lon+gust*.026,vec2(.002),vec2(.998))).rgb;
 vec3 eddy=texture(TEXTURE,clamp(.483+turn(-.343)*radius*.427+gust*.051,vec2(.002),vec2(.998))).rgb;
 float field=(.66*convection.r+.42*eddy.g+.166*gust.y);
 float plume=h+(.524-field)*.028;
 float bright=smoothstep(.281,.916,field);
 vec3 red=mix(vec3(.226,.006,.039),vec3(1.,.344,.013),bright);
 red+=vec3(.93,.85,.419)*smoothstep(.607,1.13,field);
 float flare=gs(plume*9.);
 float rim=gs(plume*71.)+.819*gs((h+.002*gust.r)*302.);
 float wake=gs((plume-.035-.027*bright)*22.)*field*field;
 col=vec3(.019,.006,.063)+vec3(.222,.058,.181)*gas.g+glitter(UV,t)*.816;
 col+=vec3(.913,.116,.034)*(.383*flare+1.134*wake+.298*gs(r*4.)*strike);
 col=mix(col,red,1.-smoothstep(-.002,.002,plume));
 col+=vec3(1.,.491,.149)*(.348+.748*field)*rim;
 col+=vec3(.64,.218,.059)*strike*gs(r*3.81);
 alpha=.965*smoothstep(.0,.113,t)*(1.-.41*cool);
"""
const AURORA := """
 vec2 q=turn(.246)*pos;
 vec3 fil=texture(TEXTURE,clamp(.49+q*vec2(.434,.94)+gust*.038+vec2(-.042,.0)*t,vec2(.002),vec2(.998))).rgb;
 float warp=q.y-.112*sin(4.62*q.x+.88*t)+.048*gust.x;
 float dust=gs(warp*6.652);
 float arm=gs((abs(warp)-.211+.293*abs(q.x))*26.);
 float ice=smoothstep(-.311,.417,q.x+.174*gust.r);
 vec3 ink=mix(vec3(.782,.241,.051),vec3(.17,.424,1.),ice);
 col=vec3(.012,.008,.064)+.292*fil*vec3(1.,.71,1.);
 col+=ink*fil.b*(.174+.686*dust+.539*arm);
 col+=glitter(UV*.917+.046,t)*1.032+ink*(.41+.47*strike)*gs(r*3.6);
 alpha=.918*smoothstep(.0,.181,t)*(1.-cool*.41);
"""
const HEADER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain:filter_linear,repeat_disable;
uniform sampler2D curl:filter_linear,repeat_enable;
uniform vec4 state;
varying vec4 weight;
void vertex(){weight=COLOR;}
mat2 turn(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float g(float d){return exp(-d*d);}
float sat(float d){return clamp(d,0.,1.);}
vec3 cells(vec2 p){return texture(grain,clamp(p,vec2(.001),vec2(.999))).rgb;}
vec3 hot(float h){
 vec3 b=mix(vec3(.086,.007,.027),vec3(1.,.186,.006),smoothstep(.183,.643,h));
 b=mix(b,vec3(1.,.742,.138),smoothstep(.543,.914,h));
 return mix(b,vec3(1.,.984,.831),smoothstep(.819,1.103,h));
}
"""
# A sliced plasma shell with an independently rotating core. Ray depth is
# evaluated for the exterior, the evolving section plane and the core itself.
const STAR := HEADER+"""
void fragment(){
 float t=state.x;
 float opening=state.y;
 float blue=state.z;
 float burst=state.w;
 vec2 p=(UV-.5)*3.42;
 vec2 swirl=texture(curl,UV*2.28+vec2(-.124,.055)*t).rg-.5;
 p+=.013*swirl;
 float d=length(p);
 float z=sqrt(max(.0,1.-d*d));
 float cc=cos(.26*sin(2.*t));
 float ss=sin(.26*sin(2.*t));
 vec2 axis=turn(-.39)*vec2(cc,ss);
 float plane=(1.24-1.154*opening+.729*dot(p,axis))/.684;
 float edge=z-plane;
 float sliced=smoothstep(-.012,.012,edge);
 vec3 normal=vec3(p,z);
 normal.xz=turn(.487*t)*normal.xz;
 normal.yz=turn(.374+.21*t)*normal.yz;
 vec3 conv=cells(.485+normal.xy*.394+.051*normal.z+.028*swirl);
 vec3 flow=cells(.487+normal.zx*.37-.034*swirl);
 float plasma=.212+.714*conv.r+.396*flow.r+.171*conv.g-.308*conv.b*conv.b;
 float surface=plasma*(.789+.23*z)+.112*burst;
 vec3 shell=hot(surface)+vec3(1.,.461,.04)*.46*g((d-.986)*31.);
 vec2 spun=turn(-t*.653)*p;
 vec3 fuel=cells(.498+.419*spun+.025*swirl);
 float layer=length(vec3(p,plane))+.032*swirl.x+.074*(fuel.g-.49);
 float bands=g((layer-.844)*38.)+.712*g((layer-.537)*75.)+.618*g((layer-.698)*113.);
 float turbulent=.211*fuel.r+.138*flow.r+.196*fuel.b;
 float zone=.299+.302*(1.-layer)+.132*bands-.163*g((layer-.763)*18.);
 vec3 inside=hot(zone+turbulent);
 float angle=atan(p.y,p.x+.0001);
 inside+=vec3(1.,.219,.044)*g((layer-.61)*3.)*pow(.49+.49*cos(73.*angle+9.*fuel.r-5.*t),4.)*.489;
 float ball=.351+.027*burst;
 float front=sqrt(max(.0,ball*ball-dot(p,p)));
 float seen=smoothstep(-.011,.011,front-plane)*(1.-smoothstep(ball-.01,ball+.01,d));
 vec3 reactor=hot(.487+.265*front/ball+.462*fuel.r+.074*burst);
 inside=mix(inside,reactor,seen);
 inside+=vec3(1.,.649,.187)*g((d-ball)*11.)*(.264+.246*burst);
 inside+=vec3(1.,.452,.155)*bands*.358;
 vec3 star=mix(shell,inside,sliced)+vec3(1.,.773,.43)*.612*g(67.*edge);
 float delta=d-1.+.038*(fuel.g-.5);
 float pillars=g((delta-.098*fuel.r-.045*swirl.y)*14.)*fuel.r;
 float field=g((delta-.15-.105*sin(angle*7.+.681*t)+.038*swirl.x)*57.);
 float loop=g((delta-.21+.217*sin(angle*4.-.537*t)+.049*swirl.y)*62.);
 float glint=(loop*.743+field)*smoothstep(.39,.719,flow.b+.276*fuel.r);
 float halo=.48*g(delta*3.56)+1.43*pillars+.917*g(delta*51.)+glint;
 halo*=.71+.486*fuel.g+.422*burst;
 vec3 corona=hot(.406+halo*.381);
 float whole=1.-smoothstep(-.009,.009,delta);
 vec3 result=mix(corona,star,whole);
 result=mix(result,vec3(.027,.109,.59)*result.r+vec3(.041,.719,1.)*result.g+vec3(.966,.481,.38)*result.b,blue);
 float alpha=max(whole,sat(halo))*(1.-smoothstep(1.419,1.679,d));
 COLOR=vec4(result,alpha*weight.a);
}
"""
# The cooling equator fractures as the opposing tidal fronts close.
const ORE := HEADER+"""
void fragment(){
 float t=state.x;
 float squeeze=state.y;
 float strike=state.z;
 float release=state.w;
 vec2 p=2.*UV-1.;
 vec2 jitter=texture(curl,UV*1.461+vec2(-.093,.07)*t).rg-.5;
 vec2 q=p*1.41;
 float d=mix(length(q),pow(pow(abs(q.x),5.)+pow(abs(q.y),5.),.2),squeeze);
 float z=sqrt(max(.0,1.-min(1.,d)*min(1.,d)));
 vec3 normal=vec3(q,z);
 normal.xz=turn(.87*t)*normal.xz;
 normal.xy=turn(-.26*t)*normal.xy;
 vec3 f=cells(.5+.351*normal.xy+.037*normal.z+.044*jitter);
 vec3 h=cells(.482+.429*normal.zx-.021*jitter);
 float rock=.319*f.r+.466*f.g+.338*h.r;
 float edge=d-1.+(rock-.51)*(.171-.079*squeeze);
 float vein=.017/(.017+abs(f.b-.503-.117*h.r));
 float dust=.04*rock+.26*pow(rock,3.);
 float heat=.379+.353*rock+.194*strike+.331*vein+.081*squeeze;
 float crack=smoothstep(.593,.862,heat)+.191*vein;
 vec3 mineral=vec3(.048,.042,.081)+dust*vec3(.443,.361,.421);
 vec3 color=mix(mineral,hot(heat+.36*vein),sat(crack+.277*squeeze));
 color+=vec3(1.,.48,.13)*(g(edge*29.)+.831*strike*g(q.y*7.82));
 color+=vec3(.34,.36,1.)*.416*g((edge+.027)*21.)*smoothstep(.21,.84,-q.y);
 float shine=g(edge*5.41)*(.174+.81*rock);
 float cover=1.-smoothstep(-.007,.007,edge);
 float flake=1.-smoothstep(.211,.967,release*1.42-.591*rock);
 COLOR=vec4(mix(vec3(.931,.246,.028),color,cover),weight.a*max(cover,shine)*flake*(1.-smoothstep(.87,.999,length(p*.86))));
}
"""
# Spline in local coordinates. State.y is the signed arch height, z the
# front of the stream, w the trailing edge. Velocity changes across the arc.
const ARC := HEADER+"""
uniform vec4 spice;
void fragment(){
 float t=state.x;
 float u=UV.x;
 float envelope=sin(3.141593*u);
 float wave=sin(6.283185*u+spice.y);
 float path=envelope*(state.y+spice.x*wave);
 float cy=UV.y-.5-path;
 vec2 bend=texture(curl,vec2(1.18*u-.561*t,.73*cy+.114*t)).rg-.5;
 vec3 bot=cells(vec2(.496+.423*sin(4.119*u-3.44*t),.5+.424*sin(3.124*cy+t))+.062*bend);
 vec3 fil=cells(vec2(.491+.396*sin(6.97*u-5.36*t),.523+cy*.94)+.108*bend);
 float spread=spice.z*(.497+.621*envelope+.173*wave);
 float v=cy/max(.001,spread)+.621*bend.y+.373*(bot.g-.5);
 float f=.708*fil.r+.471*bot.g;
 float w=sin(11.1*u-4.21*t+.631*bend.y)*envelope;
 float braid=g((v-.818*w)*4.26)+.812*g((v+.613*w)*7.94);
 float lit=g(v*1.23)*f*f*1.551+braid*(.116+f)+.294*g((v+.271*w)*17.8);
 lit+=g(v*.71)*(.124+.192*bot.r);
 float spark=g((v-1.32+.884*bot.r)*9.)*fil.r;
 vec3 c=hot(lit*.72+f*.412+.19*spark);
 c=mix(c,vec3(.062,.242,1.)*c.r+vec3(.414,.853,1.)*c.g+vec3(.701,.463,.334)*c.b,spice.w*smoothstep(.239,.913,u));
 float mask=smoothstep(.0,.066,u)*(1.-smoothstep(.926,1.,u));
 mask*=smoothstep(state.w-.083,state.w+.053,u)*(1.-smoothstep(state.z-.073,state.z+.091,u));
 COLOR=vec4(c,weight.a*mask*(1.-exp(-2.1*lit))*(1.-smoothstep(.413,.5,abs(UV.y-.5))));
}
"""
# Apply only over the exact, observed in-game sword transform. Never touch
# the source sprite's alpha, parent, depth or shader.
const MARK := HEADER+"""
void fragment(){
 vec4 sword=texture(TEXTURE,UV);
 vec3 grainy=cells(UV*.784+.076);
 float k=UV.y+abs(.5-UV.x)*.249;
 float tip=g((k-state.x)*22.);
 float seam=g((abs(UV.x-.5)-.048-.037*grainy.g)*92.);
 float trace=g((k-.215-.022*grainy.r)*34.);
 float sigil=g(sin(18.85*k+2.738*abs(UV.x-.5)) * 5.1);
 float lit=.289+.527*seam+.531*trace+.37*sigil+tip;
 vec3 c=hot(.437+.448*lit+.264*grainy.r)+.199*sword.rgb;
 COLOR=vec4(c,sword.a*weight.a*sat(lit)*smoothstep(.097,.36,UV.y));
}
"""

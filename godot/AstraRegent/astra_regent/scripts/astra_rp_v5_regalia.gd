extends RefCounted
# A distant, split galactic stream silhouettes the actor. Drapery is modelled
# in projection; the foreground coronet and individual stars are independent.
const DRAPE := """
 vec2 q=pos;
 float k=smoothstep(.0,.196,t);
 float fall=smoothstep(.063,.69,t);
 float y=max(.0,q.y+.025);
 float hem=abs(q.x)-.115-.58*y-.392*y*y;
 float gate=smoothstep(-.063,.086,q.y)*(1.-smoothstep(.477,.593,q.y));
 float width=.052+.303*y;
 float mantle=gs(hem/(width+.014))*gate;
 float riffle=sin(q.y*27.+3.16*t+gust.y*2.857)*.013*y;
 float u=(hem+riffle+.026*gust.x)/width;
 float v=atan(q.y+.014,abs(q.x)+.061);
 float rib=pow(.533+.45*cos(17.13*v+3.181*gust.x-.813*t),3.);
 vec2 stream=vec2(.527+.308*abs(q.x)+.102*u,.553+.759*q.y-.173*fall-.056*t);
 vec3 galaxy=texture(TEXTURE,clamp(stream+gust*.037,vec2(.0),vec2(1.))).rgb;
 vec2 high=clamp(UV*vec2(.846,.753)+vec2(.074,.213)-.104*pos+.033*gust,vec2(.0),vec2(1.));
 vec3 deep=texture(TEXTURE,high).rgb;
 vec3 blue=vec3(.132,.247,.897);
 vec3 gold=vec3(1.,.644,.196);
 float border=gs((u-.49+gust.x*.064)*21.)+.612*gs((u+.693+.076*gust.y)*36.);
 float nimbus=gs(r*4.93);
 float opening=smoothstep(-.082,.032,.593*fall-q.y);
 float fan=pow(.561+.418*cos(41.*a+1.35*gas.b),7.)*gs(r*3.81);
 col=vec3(.009,.007,.064)+deep*vec3(.752,.494,.75)*.777+vec3(.067,.031,.166)*gas.b;
 col+=glitter(UV*.864+.069,t)*1.279;
 col+=blue*mantle*opening*(.347+rib*.485+.123*gas.b);
 col+=mantle*opening*(galaxy*vec3(.616,.537,.966)+glitter(stream,t)*1.471);
 col+=gold*(.159*fan+.219*nimbus*(.561+.577*strike)+(.531*border+.264*galaxy.r)*mantle*opening);
 col+=vec3(.627,.377,.204)*gs((q.y+.041)*12.43)*gas.r*gs(q.x*2.099);
 col+=gold*gs((r-.179-.231*phase_id)*43.)*strike*.264;
 alpha=(.942-.384*cool)*k;
"""
const FILIGREE := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D nebula:filter_linear,repeat_disable;
uniform sampler2D cells:filter_linear,repeat_disable;
uniform vec4 fall;
varying vec4 weight;
void vertex(){weight=COLOR;}
float gs(float x){return exp(-x*x);}
float rand(vec2 xy){vec3 p=fract(xy.xyx*vec3(.1031,.1389,.13787));p+=dot(p,p.yzx+19.41);return fract((p.x+p.y)*p.z);}
void fragment(){
 vec4 frame=texture(TEXTURE,UV);
 float t=fall.x;
 float gather=fall.y;
 float solid=fall.z;
 float kiss=fall.w;
 vec3 gas=texture(nebula,UV*.726+.068+vec2(.041*t,.0)).rgb;
 vec3 mote=texture(cells,UV*.721+.122).rgb;
 vec2 grid=UV*vec2(193.,107.);
 float id=rand(floor(grid));
 vec2 uv=fract(grid)-.5+vec2(.244-id*.481,.24-.481*rand(floor(grid)+3.));
 float bright=.567+.433*cos(14.844*t+7.813*id+5.*UV.x);
 float point=gs(length(uv)*(7.53-3.39*bright));
 float halo=gs(length(uv)*2.619);
 float scatter=clamp((.147+.957*point+.451*halo)*(.319+bright+id),.0,1.);
 float gate=smoothstep(.0,.264,gather-.481*id-.238*UV.y);
 float sapphire=smoothstep(.013,.184,frame.b-max(frame.g,frame.r*.815));
 vec3 ivory=vec3(1.,.853,.577);
 vec3 shape=frame.rgb*(1.-.231*sapphire)+gas*vec3(.891,.666,1.461)*(.116+.757*sapphire);
 float ray=gs((UV.x+.16*UV.y-.85*t+.073)*19.);
 float edge=length(vec2(dFdx(frame.a),dFdy(frame.a)));
 vec3 c=mix(mix(ivory,vec3(.436,.593,1.),.56*mote.b),shape*.868,.951*solid);
 c+=ivory*(.073*edge+.146*ray+.347*scatter*bright+.033*kiss)*(1.-.763*sapphire);
 c+=vec3(.084,.306,.947)*sapphire*(scatter*.154+.099+.161*ray);
 float mask=frame.a*gate*(.213+.647*solid+scatter*.947);
 COLOR=vec4(c,weight.a*clamp(mask,0.,1.));
}
"""

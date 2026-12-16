extends RefCounted
const WORLD := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vapour:filter_linear,repeat_enable;
uniform sampler2D heights:filter_linear,repeat_enable;
uniform vec4 climate;
varying vec4 weight;
void vertex(){weight=COLOR;}
mat2 turn(float x){return mat2(vec2(cos(x),sin(x)),vec2(-sin(x),cos(x)));}
float bell(float d){return exp(-d*d);}
float sat(float a){return clamp(a,0.,1.);}
vec2 globe(vec3 n){
 return vec2(.5+atan(n.x,n.z+.00001)/6.283185,.5+asin(clamp(n.y,-.99999,.99999))/3.141593);
}
vec3 map(vec2 uv){return texture(heights,uv).rgb;}
void fragment(){
 vec2 p=(UV-.5)*2.813;
 float t=climate.x;
 float flood=climate.y;
 float bloom=climate.z;
 float day=climate.w;
 float r=length(p);
 float z=sqrt(max(.00001,1.-r*r));
 vec3 n=normalize(vec3(p,z));
 vec3 sphere=n;
 sphere.xy=turn(.263)*sphere.xy;
 sphere.yz=turn(-.213)*sphere.yz;
 sphere.xz=turn(-.764+t*.526)*sphere.xz;
 vec2 uv=globe(sphere);
 vec3 layer=map(uv);
 vec2 step1=vec2(.00108,.00169);
 float h=layer.r;
 float cliff=layer.g;
 float humid=layer.b;
 float dx=h-map(uv+vec2(step1.x,.0)).r;
 float dy=h-map(uv+vec2(.0,step1.y)).r;
 vec3 rockN=normalize(n+vec3(turn(-.263)*vec2(dx,dy)*1.219,.0));
 vec3 sun=normalize(vec3(-.661,-.713,.286+.506*day));
 float light=dot(n,sun);
 float relief=dot(rockN,sun);
 float sunlit=smoothstep(-.252,.813,light);
 float daylight=.117+.783*sunlit+.211*sat(relief);
 vec2 drift=uv+vec2(.134-.049*t,.026);
 vec3 dust=texture(vapour,drift).rgb;
 vec3 cirrus=texture(vapour,drift*vec2(1.23,1.09)+vec2(.23,.044+.021*t)).rgb;
 float spurs=dot(dust,vec3(.914,.163,.178))+.201*cirrus.r;
 float velocity=sat(.46+.483*n.x-.043*n.y-.063*layer.g+.103*cirrus.g);
 float cool=smoothstep(velocity-.267,velocity+.174,flood);
 float ocean_front=smoothstep(velocity-.221,velocity+.341,flood);
 float alive=smoothstep(velocity-.147,velocity+.196,bloom);
 float thermosphere=smoothstep(-.14,.83,day);
 float waterline=.13+.393*ocean_front;
 float ocean=(1.-smoothstep(waterline-.013,waterline+.008,h))*ocean_front;
 float depth=max(.0,waterline-h);
 float facets=clamp(.36+relief*.893,.17,1.22);
 float glow=1.-smoothstep(.062,.48,h);
 float crack=smoothstep(.174,.748,cliff+.11*(humid-.5));
 float magma=clamp(glow*.902+1.084*crack+.291*cirrus.r,.0,1.);
 vec3 scoria=mix(vec3(.077,.032,.061),vec3(.317,.104,.057),h)*(facets+.11);
 vec3 ember=mix(vec3(.737,.051,.006),vec3(1.,.803,.196),pow(magma,1.99));
 vec3 hot=scoria+ember*pow(magma,1.264)*1.279;
 hot+=vec3(.881,.113,.022)*glow*.511;
 vec3 land=mix(vec3(.382,.185,.097),vec3(.761,.564,.303),sat(h+.137*humid));
 float wet=smoothstep(.021,.713,humid-.246*abs(n.y)+.11*cirrus.b);
 float high=smoothstep(.774,.989,h+.044*layer.b);
 float ice=smoothstep(.666,.95,abs(sphere.y)+.148*layer.g)+high*.812;
 vec3 jungle=mix(vec3(.607,.577,.202),vec3(.036,.336,.088),wet);
 jungle+=vec3(.023,.164,.058)*layer.g;
 vec3 soil=mix(land,jungle,alive*(1.-high));
 soil=mix(soil,vec3(.93,.967,1.),sat(ice*alive));
 soil=mix(soil,vec3(.946,.882,.604),bell((h-waterline-.013)*69.)*ocean_front*.813);
 soil*=.738+.338*facets;
 vec3 blue=mix(vec3(.037,.667,.781),vec3(.009,.131,.448),smoothstep(.001,.114,depth));
 blue=mix(blue,vec3(.006,.039,.203),smoothstep(.113,.433,depth));
 blue+=vec3(.004,.172,.193)*bell(depth*19.2)*cirrus.g;
 vec3 gloss=normalize(vec3(.0,.0,1.)+sun);
 float speck=pow(sat(dot(n,gloss)+.003*(humid-.5)),49.);
 blue+=vec3(.791,.952,.976)*speck*(.337+.491*cliff);
 vec3 daycol=mix(soil,blue,ocean)*daylight;
 vec3 planet=mix(hot,daycol,cool);
 float clouds=clamp(spurs*.986+.221*cirrus.b,.0,.981);
 float canopy=clouds*smoothstep(.021,.811,day);
 float shade=texture(vapour,drift-vec2(.0031,.0043)).r;
 planet*=1.-.39*shade*thermosphere;
 planet=mix(planet,vec3(.95,.988,1.)*(.148+.97*sunlit),canopy);
 float air=pow(1.-z,2.33);
 vec3 sky=mix(vec3(1.,.186,.016),vec3(.047,.487,1.),thermosphere);
 float angle=max(.056,sat(light+.228));
 float rim=bell((r-.998)*111.);
 float shell=bell((r-1.013)*39.)*.723+bell((r-1.076)*9.)*.227;
 float ignition=bell((velocity-flood)*15.)*smoothstep(.0,.217,flood)*(1.-smoothstep(.939,1.21,flood));
 planet+=vec3(.834,.448,.216)*ignition*.452;
 planet+=vec3(.318,.981,.792)*bell((velocity-bloom)*26.)*smoothstep(.0,.22,bloom)*(1.-smoothstep(.863,1.19,bloom))*.184;
 planet=mix(planet,sky,air*(.317+.504*angle));
 planet+=vec3(.061,.144,.396)*(.19+.42*thermosphere)*smoothstep(.0,.792,1.-z)*angle;
 float disk=1.-smoothstep(.994,1.006,r);
 vec3 c=mix(sky*(.561+.479*angle),planet,disk);
 float behind=bell((r-1.005)*16.)*pow(sat(dot(n.xy,normalize(sun.xy))),14.);
 c+=vec3(.99,.81,.64)*behind*.91+rim*mix(sky,vec3(1.),.712)*(.412+.821*angle);
 float alpha=sat(disk+(shell+rim)*(angle+.216)+behind);
 COLOR=vec4(c,alpha*weight.a);
}
"""
const EPOCH := """
 vec2 skyUV=clamp(UV*.918+.011*gust+vec2(.017*t,.032),vec2(.0),vec2(1.));
 vec3 skyRGB=texture(TEXTURE,skyUV).rgb;
 vec3 scatter=mix(vec3(.864,.142,.046),vec3(.027,.338,.911),smoothstep(.032,.821,phase_id));
 vec3 glow=mix(scatter,vec3(.111,.724,.459),smoothstep(.778,1.254,phase_id));
 float r1=length(pos-vec2(-.392,.057));
 float v=gs((r-.212)*9.31);
 float dust=pow((skyRGB.b*.61+gas.r*.259+skyRGB.g*.437),1.752);
 float line=gs((pos.y+.119*pos.x-.122+.093*gust.x)*7.47);
 col=vec3(.014,.011,.054)+skyRGB*vec3(.462,.481,.599)+glitter(skyUV,t)*.914;
 col+=glow*(.32*line+.834*dust+.119*gs(r*1.37))*gas.b;
 col+=scatter*(v*(.189+.372*dust)+.168*gs(r1*4.4));
 col+=vec3(1.,.863,.711)*gs((pos.y+.173)*29.)*gs((pos.x+.111)*4.347)*strike*.574;
 alpha=.896-.344*cool;
"""
const DEEP := """
 vec2 p=pos;
 float density=gs(r*2.9);
 float bend=1.-.037*phase_id/(r*r+.019);
 vec2 q=.5+turn(.131*sin(t*.913))*p*vec2(.614,1.122)*bend+vec2(.016*t,-.036);
 vec3 dust=texture(TEXTURE,clamp(q+.007*gust,vec2(.0),vec2(1.))).rgb;
 vec3 v=texture(TEXTURE,clamp(UV*.894+.056+.014*gust-vec2(.016*t,.0),vec2(.0),vec2(1.))).rgb;
 col=vec3(.006,.014,.047)+vec3(.033,.091,.216)*gas.b;
 col+=vec3(.856,.691,1.114)*dust*(.732-.231*density)+vec3(.131,.169,.27)*v.b;
 col+=glitter(UV*.791+.073,t)*.737;
 col+=vec3(.319,.431,.97)*gs((r-.244)*7.92)*(.241*dust.b+.091);
 alpha=(.952-.497*cool)*smoothstep(.0,.174,t);
"""
const LENS := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D dust:filter_linear,repeat_disable;
uniform sampler2D galaxy:source_color,filter_linear,repeat_disable;
uniform sampler2D glints:filter_linear,repeat_disable;
uniform vec4 phase;
varying vec4 weight;
void vertex(){weight=COLOR;}
mat2 turn(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float bell(float v){return exp(-v*v);}
vec3 field(vec2 uv){
 vec2 q=clamp(uv,vec2(.001),vec2(.999));
 vec3 a=texture(galaxy,q).rgb;
 vec3 c=texture(dust,q).rgb;
 vec4 l=texture(glints,q).rgba;
 return vec3(.002,.011,.047)+a*vec3(1.061,.811,1.126)+.131*c.b*vec3(.216,.531,.993)+l.rgb*l.a;
}
void fragment(){
 vec2 p=(UV-.5)*3.34;
 float t=phase.x;
 float ramp=phase.y;
 float kick=phase.z;
 float blast=phase.w;
 float r=length(p);
 float a=atan(p.y,p.x+.0001);
 vec2 normal=p/max(.003,r);
 // A thin gravitational lens: opposite sides of the critical curve have
 // opposite parity. A moving source near the caustic makes two bright arcs.
 float crit=.676+.129*ramp+.037*kick;
 float dist=(r-crit*crit/max(.16,r));
 float bend=1.-smoothstep(1.027,1.6,r);
 float ring=bell((r-crit)*24.);
 vec2 drift=vec2(.099*sin(2.64*t+.266)+.012,.148*cos(1.87*t+.37));
 vec2 q=turn(.744*t-.427)*normal*dist*vec2(.329,.417);
 vec2 hub=vec2(.568,.424)+drift;
 vec2 offset=normal*.0049*(1.+ring);
 vec3 v=field(hub+q);
 v.r=field(hub+q-offset).r;
 v.b=field(hub+q+offset).b;
 vec3 ghost=field(vec2(.494,.376)-p*.237);
 vec3 core=field(vec2(.429,.483)+turn(2.697-.63*t)*p*vec2(.362,.687));
 vec2 echo=turn(.137-.416*t)*p;
 float mask=smoothstep(.226,.583,r);
 vec3 c=mix(core,v,mask);
 c+=vec3(.023,.39,.981)*bell((r-crit)*5.13)*(.041+v.r*.473);
 float source=bell((dist+.071*sin(a*2.+t))*19.6);
 float tangent=.026+.923*pow(abs(cos(1.021*t-a+.439)),7.);
 float bright=source*tangent;
 float ref=bell((r-crit-.073*dot(normal,drift))*138.);
 float phase2=sin(a*3.712+3.69*t)+.813;
 float ridge=bell((r-crit-.037)*117.)*smoothstep(.217,.691,phase2*.57);
 float outer=bell((r-1.078)*91.)*(.57+.43*cos(2.*a+3.453*t));
 float flash=bell((r-.141-1.373*blast)*24.)*(1.-smoothstep(.551,1.,blast))*step(.001,blast);
 float ray=bell(echo.y*61.)*bell(echo.x*.825);
 float beam=bell((p.y+.131*p.x)*29.)*bell(p.x*.836);
 vec3 wave=vec3(.271,.896,1.);
 c+=wave*bright*.528+vec3(.811,.787,1.)*ref*(.137+.481*tangent)+vec3(.427,.323,.897)*ridge*.547;
 vec2 wind=texture(dust,UV*.796+vec2(.057+.048*t,.117)).bg;
 float fold=bell((r-crit-.19+.094*sin(2.*a+1.334*t)+.024*wind.x)*27.);
 float streak=bell((dist-.487+.14*cos(a*2.+t)+.128*wind.y)*26.);
 float spec=.442+.432*pow(abs(cos(a-.653*t)),7.);
 c+=vec3(.13,.493,1.)*fold*spec*(.172+wind.x)*.839;
 c+=vec3(1.,.517,.231)*streak*pow(abs(sin(a+.777*t)),6.)*(.078+wind.y);
 c+=vec3(.619,.891,1.)*(outer*.3+flash*.846+beam*.312*kick+ray*.13);
 float arc=bell((r-.941)*42.)*pow(.502+.482*cos(a*2.-.775*t),6.);
 c+=vec3(1.,.556,.174)*arc*(.652+.821*kick);
 float chord=bell((echo.x-.948)*21.)*bell(echo.y*1.601);
 c+=ghost*(.133+.136*bell(r*2.6))+.052*vec3(.129,.476,.926);
 c+=vec3(1.,.683,.293)*chord*(.716+.821*kick);
 float alpha=(1.-smoothstep(1.,1.563,r))*(.846+.141*ring);
 COLOR=vec4(c,weight.a*alpha);
}
"""

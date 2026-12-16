extends RefCounted
# These are sky layers, never screen-reading shaders. They only sample our own
# star and density textures. Numbers, cards, creature silhouettes stay unwarped.
const COMMON := """
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D grains : source_color, filter_linear, repeat_disable;
uniform sampler2D flow : filter_linear, repeat_enable;
uniform sampler2D principal : source_color, filter_linear, repeat_disable;
uniform sampler2D detail_tex : source_color, filter_linear, repeat_disable;
uniform vec4 phase;
uniform vec4 layout_uv;
uniform float opacity;
mat2 spin(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float falloff(float d,float k){return exp(-abs(d)*k);}
float gauss(float d){return exp(-d*d);}
float edge(float r,float a,float b){return 1.-smoothstep(a,b,r);}
vec3 specks(vec2 uv,float t){
 vec4 s=texture(grains,clamp(uv,vec2(.001),vec2(.999)));
 return s.rgb*s.a*(.77+.21*sin(uv.x*909.+t*4.3+uv.y*8.));
}
void fragment(){
 float t=phase.x;
 float dt=phase.y;
 float k=phase.z;
 float tier=phase.w;
 float aspect=layout_uv.z;
 vec2 p=(UV-layout_uv.xy)*vec2(aspect,1.);
 float r=length(p);
 float a=atan(p.y,p.x+.000001);
 vec2 uv=(UV-.5)*vec2(.86,.88)+.5;
 vec2 wind=texture(flow,uv*1.37+vec2(-.035,.06)*t).rg-.5;
 vec3 col=vec3(0.);
 float strength=1.;
"""
const END := """
 float mask=smoothstep(.018,.094,UV.y)*edge(UV.y,.452,.87);
 COLOR=vec4(col,opacity*mask*strength);
}
"""
const GIANT := """
 // Different infall velocities for the photosphere, detached corona and core.
 float sink=smoothstep(.16,.745,dt);
 float dead=smoothstep(.71,1.63,dt);
 float ignition=gauss((dt-.695)*6.);
 float pressure=gauss((dt-.09)*9.);
 float swell=1.+.05*pressure+.07*sin(3.*t);
 float outer=layout_uv.w;
 float radius=outer*swell*(1.-sink*.742-dead*.06)*(.978+.06*k);
 float div=1./max(.01,radius);
 float lens=(.037+.059*sink+.037*ignition)*exp(-r*3.25);
 vec2 warp=p*(lens/(.063+r)+.24*pressure*gauss((r-.41)*7.));
 vec2 gas=uv+warp+wind*.032+vec2(.008*t,-.015*t);
 vec3 d=texture(TEXTURE,clamp(gas,vec2(.002),vec2(.998))).rgb;
 float plume=pow(max(.02,.61*d.r+.49*d.b+.38*d.g-.25),2.);
 float diffuse=exp(-2.73*r);
 vec3 sky=vec3(.041,.016,.047)+vec3(.137,.027,.018)*d.b;
 sky+=vec3(.6,.093,.036)*plume*(.33+diffuse);
 sky+=vec3(.6,.135,.069)*diffuse*(.82+.29*sin(a*21.+d.r*9.));
 sky+=specks(uv+warp*.68,t)*vec3(1.,.8,.54)*.9;
 float ribbon=gauss(7.*(p.y+.21*p.x-.11*d.r-.1*wind.y));
 sky+=vec3(.42,.097,.042)*ribbon*plume;
 sky=mix(sky,sky*vec3(.54,.79,1.21),dead);
 col=sky+vec3(.92,.28,.032)*falloff(r-radius,15.)*(1.-.76*sink);
 float mantle=max(.01,outer*(1.+.08*sin(4.22*t)-.45*smoothstep(.24,1.04,dt)));
 // Displaced shell curls inward before the last filaments are lost.
 vec2 jet=spin(-.063*t-.13*sink)*p/mantle;
 vec2 f=texture(flow,jet*.73+vec2(.15*t,-.25*t)).rg-.5;
 vec2 disk=spin(-.112*t-.39*sink)*p*div;
 vec2 churn=texture(flow,disk*.42+vec2(.161,-.106)*t).rg-.5;
 disk+=churn*(.057+.058*sink)+wind*.03;
 vec4 s=texture(principal,clamp(.5+disk/2.13,vec2(.001),vec2(.999)));
 float scatter=length(disk);
 vec3 plasma=s.rgb;
 plasma+=vec3(.135,.126,.041)*f.r+vec3(.16,.056,.012)*gauss((scatter-.93)*16.);
 vec3 neutron=vec3(.86,.971,1.)*(1.32-.61*scatter)+vec3(.1,.31,.57)*s.g;
 plasma=mix(plasma,neutron,smoothstep(.31,.75,dt));
 plasma*=1.-.6*dead;
 col=mix(col,plasma,s.a);
 jet+=f*(.042+.16*sink)+.036*wind;
 vec4 arc=texture(detail_tex,clamp(.5+.304*jet,vec2(.002),vec2(.998)));
 float heat=arc.a*edge(length(jet),1.54,1.63)*(1.-dead);
 float peel=smoothstep(.3,.7,dt);
 float turn=sin(a*12.+d.g*10.+dt*2.);
 float skirt=length(jet)+.21*peel*wind.r;
 float fragments=clamp(.22+1.57*d.g+.34*turn-.32,0.,1.);
 heat*=mix(1.,fragments,peel);
 col=mix(col,arc.rgb,heat)+heat*vec3(.18,.047,.002);
 // Torn faces of the original envelope, with a separate colour temperature
 // from the contracting photosphere.
 float bridge=smoothstep(.87,1.16,scatter)*edge(skirt,.81,1.17);
 float ash=texture(TEXTURE,clamp(uv+.32*jet+vec2(.06*t,-.048*t),vec2(.005),vec2(.995))).r;
 vec3 cinder=mix(vec3(1.,.34,.064),vec3(.18,.376,.69),smoothstep(.27,.9,1.-skirt));
 col+=cinder*(.35+ash)*bridge*(.36+.72*fragments)*(1.-dead)*sink;
 float ray=pow(.51+.48*sin(a*19.+7.*d.g),12.)+.73*pow(.5+.49*sin(62.*a+23.*d.b),6.);
 col+=vec3(1.,.452,.096)*ray*exp(-max(.0,r-radius)*7.)*smoothstep(.91,1.6,r*div)*(.26+.14*pressure);
 float embers=arc.a*gauss((length(jet)-1.12)*3.1);
 col+=vec3(.91,.24,.031)*embers*dead*.6;
 float blast=ignition*gauss(p.y*95.)*gauss(p.x*1.9);
 float halo=.72*ignition*gauss(r*6.)+sink*gauss(r*11.)*(1.-dead*.76);
 col+=vec3(.18,.54,1.)*(halo+blast*.8);
 col+=vec3(.39,.18,.084)*pressure*gauss((r-.42)*12.);
 col+=vec3(.22,.38,.62)*sink*ray*gauss(r*6.)*(1.-dead);
 strength=.975;
"""
const MOONLIGHT := """
 float hit=gauss((dt-.05)*8.);
 float wake=smoothstep(.08,.81,dt);
 vec3 c=texture(TEXTURE,uv+wind*.028+vec2(.029*t,.002)).rgb;
 float far_cloud=smoothstep(.22,.82,c.r*.65+c.g*.56-.13*c.b);
 float moon=layout_uv.w;
 float under=gauss((p.y-.64*moon)*9.);
 vec2 sampling=(spin(-.086+.083*t)*p)/moon;
 vec4 disc=texture(principal,clamp(vec2(.5)+sampling*.4615,vec2(.001),vec2(.999)));
 float mist=exp(-2.93*r);
 vec3 sky=vec3(.025,.028,.097)+vec3(.139,.183,.29)*far_cloud;
 sky+=vec3(.12,.284,.61)*mist*(1.+far_cloud*.39);
 sky+=specks(uv-vec2(.012*t,0.),t)*vec3(.72,.8,1.);
 sky+=vec3(.31,.493,.725)*falloff(r-moon,22.);
 sky=mix(sky,disc.rgb,disc.a);
 sky+=vec3(.51,.65,.92)*falloff(r-moon,200.);
 float transect=abs(length(sampling-vec2(-.115,.06))-1.07);
 sky+=vec3(.63,.78,1.)*falloff(transect,48.)*smoothstep(.0,.54,sampling.x)*(.54+.46*sin(8.*t));
 float rays=pow(.5+.5*sin(126.*(p.x+.63*p.y)+13.*c.r),7.);
 float column=gauss((p.x+.64*p.y)*5.);
 sky+=vec3(.45,.534,.92)*(.46+.27*rays)*column*max(.0,p.y)*3.4;
 vec3 wisp=texture(TEXTURE,uv*vec2(.72,.83)+vec2(.23-.114*t,.126)+wind*.031).gbr;
 float fog=smoothstep(.23,.83,wisp.g*.69+wisp.b*.72)*(.74*under+.49*smoothstep(.1,.38,p.y));
 vec3 silver=vec3(.33,.46,.76)*wisp.r+vec3(.18,.23,.36)*mist;
 col=mix(sky,silver,clamp(fog,0.,.79));
 col+=hit*vec3(.26,.34,.58)*gauss((p.y+.19*p.x-moon*.44)*39.);
 strength=.91-.34*wake;
"""
const PRISM := """
 // Off-axis caustics in three planes. Keep the centre behind the actor cool.
 vec2 far_uv=uv+vec2(.011*t,.0)+wind*.039;
 vec3 c=texture(TEXTURE,far_uv).brg;
 vec2 offset=p+vec2(.209,.53);
 float rays=offset.x/max(.23,offset.y+.12);
 float feather=gauss(.81*rays);
 float wave=gauss((t-.36)*5.);
 vec3 base=vec3(.008,.044,.104)+vec3(.025,.087,.15)*c.r;
 base+=specks(uv,t)*vec3(.36,.83,1.)*.65;
 float beacon=gauss((p.x+.09-.03*t)*3.);
 float m=texture(flow,vec2(rays*.2-.04*t,.39+.042*t)).g;
 float shafts=pow(smoothstep(.26,.86,m),2.);
 vec2 fractured=vec2(.5)+vec2(p.x*.63-.036*t,p.y*1.72)+.08*wind;
 vec4 caustic=texture(principal,clamp(fractured,vec2(.002),vec2(.999)));
 float shimmer=pow(max(.0,c.b-.08),2.)*feather;
 col=base+vec3(.04,.41,.56)*(shimmer+shafts*1.14+beacon*.88)*feather;
 col+=vec3(.095,.52,.83)*caustic.a*1.1;
 col+=vec3(.29,.78,1.)*wave*gauss(r*2.)*(shimmer+shafts+.21);
 strength=.74*edge(t,.54,1.16);
"""
const POLAR := """
 vec2 drape=vec2(uv.x+.03*sin(uv.x*15.+t*4.)+.044*t,uv.y*1.49+.047*sin(11.*uv.x+t*4.)+.09*sin(3.5*t));
 vec2 interlace=vec2(.977-drape.x*.96,drape.y*.94-.31+.033*t);
 vec4 curtain=texture(principal,clamp(drape,vec2(.001),vec2(.999)));
 vec4 echo=texture(principal,clamp(interlace,vec2(.001),vec2(.999)));
 vec3 air=texture(TEXTURE,uv+wind*.017+vec2(-.018*t,.0)).rgb;
 vec3 night=vec3(.006,.023,.081)+air.g*vec3(.014,.056,.132);
 night+=vec3(.06,.24,.26)*gauss((UV.y-.376)*5.);
 night+=specks(uv+vec2(.016*t,0.),t)*vec3(.78,.92,1.);
 float flash=gauss((t-.31)*6.);
 col=night+curtain.rgb*curtain.a*(.69+.16*flash)+echo.rgb*echo.a*vec3(.48,.24,.45);
 col+=vec3(.056,.35,.37)*flash*gauss(r*3.3)*air.b;
 strength=.855*edge(t,.55,.9);
"""
const NURSERY := """
 // Three physically distinct dust columns. The fronts have independent
 // parallax, growth, emission, turbulent edges and ionisation times.
 vec3 haze=texture(TEXTURE,uv+wind*.025+vec2(.031*t,.002)).rgb;
 float glow=gauss((p.x-.077)*1.55)*gauss((p.y+.14)*3.);
 vec3 sky=vec3(.021,.048,.132)+vec3(.019,.285,.31)*haze.b;
 sky+=vec3(.054,.281,.371)*haze.g+glow*vec3(.12,.38,.39);
 sky+=vec3(.22,.142,.083)*pow(haze.r,2.1);
 sky+=specks(uv,t);
 float grit=texture(flow,uv*4.+t*.04).b;
 vec3 wisps=texture(TEXTURE,uv*.87+.043+wind*.046-vec2(.031,.014)*t).gbr;
 sky+=vec3(.83,.517,.218)*smoothstep(.19,.95,p.y*2.+wisps.b*.58-.124)*wisps.r;
 col=sky;
 for(int j=2;j>=0;j--){
    float z=float(j);
    float birth=smoothstep(.0,.53,t-.106*z);
    float fall=smoothstep(1.09,1.87,t+.09*z);
    float h=.773-.104*z;
    vec2 origin=vec2(-.167+.266*z-.012*t*(2.-z),-.208+.071*z+.38*(1.-birth)+.067*fall);
    vec2 local=(p-origin)/vec2(h*.596,h);
    local.x+=.5+.098*local.y+.021*sin(4.*local.y+t+z);
    vec2 swirl=texture(flow,local*.96+vec2(.01,.094)*t).rg-.5;
    vec2 read_at=local+swirl*(.052-.03*birth)+.019*wind;
    vec4 tower=texture(principal,vec2((clamp(read_at.x,.001,.999)+z)/3.,clamp(read_at.y,.001,.999)));
    float mist=smoothstep(.48,.93,read_at.y)*(.5+wisps.r*.48);
    vec3 light=mix(tower.rgb,vec3(.26,.294,.311)+.21*wisps.g,mist);
    light=mix(light,sky,.109*z);
    float density=tower.a*(1.-.63*fall);
    col=mix(col,light,density);
    vec2 center=vec2(.632-.037*z,.108+.013*z);
    vec2 knot=(local-center)*vec2(.596,1.);
    float energy=smoothstep(.18,.48,t-.176*z)*(1.-smoothstep(.84,1.69,t-.085*z));
    float flash=gauss((t-.43-.185*z)*10.);
    float star=exp(-length(knot)*21.)*(.77+.41*grit);
    float diffraction=gauss(knot.y*309.)*gauss(knot.x*9.)+gauss(knot.x*362.)*gauss(knot.y*14.);
    col+=(vec3(.71,.48,.122)*star+vec3(.71,.82,.83)*diffraction)*energy;
    col+=vec3(.69,.92,1.)*exp(-length(knot)*56.)*(.83*energy+flash);
    col+=vec3(.59,.42,.33)*gauss(length(knot)*10.)*flash;
 }
 col+=vec3(.125,.205,.252)*wisps.g*gauss((p.y-.246)*9.)*(.3+.41*wisps.r);
 col+=specks(uv*.833+vec2(.05*t,.066),t)*.64;
 strength=.979*edge(t,1.23,1.89);
"""
static var _programs: Dictionary={}
static func program(id: String) -> Shader:
	if not _programs.has(id):
		var body := GIANT
		if id=="crescent_spear":
			body=MOONLIGHT
		elif id=="particle_wall":
			body=PRISM
		elif id=="cloak_of_stars":
			body=POLAR
		elif id=="pillar_of_creation":
			body=NURSERY
		var material_shader := Shader.new()
		material_shader.code=COMMON+body+END
		_programs[id]=material_shader
	return _programs[id]

extends "res://astra_regent/scripts/astra_rp_v3_field.gd"
# Binary field / storm anvil / the buried turbine
const TWIN := """
 vec2 c0=vec2(.257+.019*sin(2.5*t),.249-.044*cos(2.8*t));
 vec2 c1=vec2(.745-.017*sin(2.5*t),.203+.044*cos(2.8*t));
 vec2 d0=(uv-c0)*vec2(aspect,1.);
 vec2 d1=(uv-c1)*vec2(aspect,1.);
 float d=length(d0);
 float m=length(d1);
 float side=mod(phase_id,2.);
 float wave=phase_id>0.?1.-strike:.0;
 float q=(uv.x-.5)*3.88;
 float y=(uv.y-.229)+q*(c0.y-c1.y)*.5;
 float bridge=gs(q*1.1);
 float twist=.095*sin(5.2*q+2.03*t)+.054*cos(3.*q-1.36*t);
 vec2 lens=d0*.118*gs(d*3.5)+d1*.162*gs(m*3.6);
 vec3 mist=texture(clouds,UV*.82+.074+gust*.021+lens).bgr;
 vec3 cold=vec3(.043,.69,1.);
 vec3 warm=vec3(1.,.149,.703);
 vec3 dye=mix(cold,warm,smoothstep(.29,.71,uv.x+gust.x*.061));
 col=vec3(.015,.017,.064)+dye*pow(.66*gas.b+.57*mist.r,3.)*.57;
 col+=glitter(UV*.879+.05+lens,t);
 float glow=.31+.16*strike;
 col+=cold*glow*gs(d*4.)+warm*glow*gs(m*4.);
 // The mass-transfer stream curls across the saddle point in both directions.
 for(int j=0;j<2;j++){
    float s=float(j)*2.-1.;
    vec2 k=vec2(q*.46+.65-.26*s*t,abs(y)+t*.031);
    float lanes=texture(flow,vec2(k.x,k.y*3.3-.31*t)).r;
    float fold=(twist*s+.037*(lanes-.5)+.017*gust.x)*bridge;
    float e=(y-fold)/(bridge+.24);
    float white=gs(e*96.)*.46+gs((e+.026*gust.g)*52.)*.35;
    col+=(j==0?cold:warm)*gs(e*14.)*(.34+.53*lanes)*bridge;
    col+=vec3(.73,.81,1.)*white*bridge*(.52+.34*sin(k.x*22.));
    float flash=strike*(j==0?side:1.-side);
    vec2 z=j==0?d0:d1;
    vec2 st=turn(s*(.47+.45*t))*z/(1.+.126*flash);
    vec4 neb=texture(TEXTURE,clamp(.5+st/vec2(.726,.594)+.017*gust,vec2(.0),vec2(1.)));
    vec3 mat=j==0?cold:warm;
    mat=mix(mat,vec3(.92,.98,1.),gs(length(z)*15.));
    col+=mat*neb.a*(1.26+.36*flash);
    col+=vec3(.78,.914,1.)*gs(length(st)*33.);
    float jet=gs(st.x*122.)*gs(st.y*3.)+.34*gs((st.x+.024*gust.y)*51.)*gs(st.y*4.);
    col+=mat*jet*(.64+.59*flash);
    col+=mat*gs((length(z)-.189-.465*wave)*42.)*flash;
 }
 alpha=.973-.41*cool;
"""
const TEMPEST := """
 float depth=length(pos*vec2(.71,1.53));
 float f=atan(pos.y*2.05,pos.x+.00001);
 vec2 spin=turn(.19*sin(t*1.66)-.48*exp(-depth*3.3))*vec2(pos.x*.59,pos.y*1.43);
 vec2 k=vec2(.541,.45)+spin*.67+gust*.027;
 vec3 storm=texture(TEXTURE,clamp(k*.68+UV*.32-vec2(.011*t,.014*t),vec2(.0),vec2(1.))).rgb;
 vec3 mid=texture(TEXTURE,UV*.9+.04+gust*.049+vec2(.01*t,-.02*t)).rgb;
 float rim=gs((depth-.194+.041*storm.g)*10.);
 float seam=gs((depth-.215+.058*storm.r)*29.);
 float vein=pow(max(.0,.54+.45*cos(27.*f+gas.r*6.-1.9*t)),6.);
 col=vec3(.021,.012,.072)+mix(mid,storm,.69)*vec3(.83,.67,1.21);
 col*=.71+.44*strike;
 col+=vec3(.31,.226,.69)*(rim+.36*seam)*(.73+strike)*(.53+storm.g);
 col+=vec3(.987,.576,.179)*gs(depth*5.35)*(.73+strike);
 col+=glitter(UV,t)*.24;
 float beam=gs((pos.x+pos.y*.48)*8.)+.31*gs((pos.x+pos.y*.8)*32.);
 col+=vec3(.98,.639,.268)*beam*smoothstep(.01,.43,pos.y)*(.331+.52*strike);
 col+=vec3(.67,.44,.975)*vein*exp(-depth*4.7)*(.29+.55*strike);
 alpha=.976-.33*cool;
"""
const VAULT := """
 vec2 dist=vec2(uv.x-.51,uv.y-.25);
 vec2 q=UV*.81+.094+.017*gust+vec2(.014*t,-.009*t);
 vec3 lit=texture(clouds,q).rgb;
 float ray=atan(dist.y-.676,dist.x+.002);
 float ember=pow(.5+.49*sin(118.*ray+lit.g*5.+t),3.);
 float shaft=gs((uv.x-uv.y*.32-.21)*4.);
 col=vec3(.122,.047,.043)+vec3(.51,.212,.056)*pow(.91*lit.r+.33*gas.g,2.);
 col+=vec3(.43,.31,.16)*shaft+vec3(.25,.114,.087)*ember*lit.b;
 col+=vec3(.19,.057,.027)*(strike+.2)*gas.r;
 vec4 city=texture(TEXTURE,clamp(UV*.92+.049+vec2(.004*sin(t*.84),-.045+.039*cool),vec2(.0),vec2(1.)));
 col=mix(col,city.rgb*vec3(1.1,1.,.98),city.a*.92);
 col+=vec3(.54,.164,.014)*gs((uv.y-.475)*8.)*gas.g;
 col+=glitter(UV+vec2(.0,.016*t),t)*vec3(1.,.69,.27)*.65;
 alpha=.96-.53*cool;
"""
# Analytic projected screw with a rotating continuous normal field. No baked
# rotation frames; highlight direction is fixed in camera space.
const BORER := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform vec4 crank;
float gg(float a){return exp(-a*a);}
void fragment(){
 float time=crank.x;
 float strength=crank.y;
 float x=(UV.x-.036)/.937;
 float side=crank.z;
 float v=(UV.y-.5)*2.;
 float taper=pow(max(.002,1.-x),.826);
 float size=.021+.876*taper;
 float surface=v/size;
 float y=clamp(surface,-1.,1.);
 float theta=asin(y);
 float z=sqrt(max(.0,1.-y*y));
 float helix=fract(4.21*pow(max(x,.0),1.19)+.15915*theta-time*2.651);
 float seam=gg((helix-.166)*13.);
 float lip=gg((helix-.309)*25.);
 float ridge=smoothstep(.30,.85,helix);
 float shape=size*(.89+.052*ridge+.078*lip-.067*seam);
 float a=smoothstep(.0,.004,x)*(1.-smoothstep(.998,1.,x))*(1.-smoothstep(.0,.014,abs(v)-shape));
 float facet=floor((theta*side+time*8.)*4.6);
 float rough=texture(TEXTURE,fract(vec2(.02+x*3.97,.52+.73*y+.14*time))).r;
 float normal=.35+.391*z-.19*y+.16*ridge-.29*seam+.06*sin(facet*1.8)+.134*(rough-.31);
 float spec=gg((y+.43+.061*cos(22.*x+time*4.)+.117*helix)*9.);
 float spec2=gg((y-.65-.046*helix)*24.)+.44*gg((y+.83)*35.);
 vec3 brass=mix(vec3(.115,.039,.077),vec3(.93,.469,.076),smoothstep(.32,.78,normal));
 brass=mix(brass,vec3(1.,.893,.518),smoothstep(.71,1.,normal));
 brass+=vec3(.53,.66,.78)*(spec+.81*spec2);
 vec3 c=brass*(.593+.54*ridge);
 c=mix(c,vec3(.044,.13,.19),1.-smoothstep(.058,.127,abs(helix-.156)));
 c+=vec3(.23,1.06,.99)*gg((helix-.158)*23.)*(.79+.28*strength);
 c+=vec3(1.,.861,.55)*(lip+.5*gg((helix-.03)*43.));
 c+=vec3(1.,.52,.14)*gg((helix-.929)*61.);
 c+=vec3(1.,.96,.81)*gg((abs(v)-shape+.018)*63.);
 if(x<.09){
    float notch=abs(sin(theta*17.-time*43.));
    c=mix(brass*.12,brass*.87,smoothstep(.34,.77,notch));
    c+=vec3(.1,.75,.73)*gg((x-.055)*122.);
    c+=vec3(.91,.79,.46)*(gg((x-.009)*118.)+gg((x-.082)*136.));
 }
 c+=vec3(.81,.48,.18)*smoothstep(.89,1.,x);
 COLOR=vec4(c,a*crank.w);
}
"""
var drill: Sprite2D
var spindle: ShaderMaterial
var tool_base := Vector2.ZERO
var tool_tip := Vector2.ZERO
var bearing := .0
var face := 1.
var pullback := .0
var eye := Vector2.ZERO

func _build() -> void:
	match kind:
		"astral_pulse": _night(TWIN,bank.magnetar)
		"celestial_might": _night(TEMPEST,bank.squall)
		"heavenly_drill":
			_night(VAULT,bank.ruins)
			drill=Sprite2D.new()
			drill.texture=FLOW
			spindle=ShaderMaterial.new()
			spindle.shader=program("borer",BORER)
			drill.material=spindle
			add_child(drill)

func _tick() -> void:
	face=1. if (get_global_transform_with_canvas()*ht).x>=viewport_size.x*.736 else -1.
	pole=Vector2(clampf(pole.x+.028*face,.655,.765),.229)
	eye=wall(pole.x,pole.y)
	if kind=="heavenly_drill":
		var arrive := 1.-smoothstep(.0,.174,t)
		pullback=smoothstep(.143,.891,last) if done and last>=0. else (finish if done else 0.)
		if steps==0 and not done:
			pullback=.0
		var tilt := .874+.173*arrive-.052*surge-.119*pullback
		var axis := Vector2(cos(tilt)*face,sin(tilt))
		bearing=axis.angle()
		var distance_back := 174.*arrive+159.*pullback+(.0 if steps>0 else 96.)
		tool_tip=ht-axis*(distance_back+23.-35.*surge)
		var length := (449.+11.*surge-99.*pullback)*size_k
		tool_base=tool_tip-axis*length
		drill.position=(tool_tip+tool_base)*.5
		drill.rotation=bearing
		drill.scale=Vector2(length*1.07,(285.-32.*pullback)*size_k*face)/FLOW.get_size()
		spindle.set_shader_parameter("crank",Vector4(t,surge,face,life*(1.-.69*pullback)))

func _distant() -> void:
	if kind=="astral_pulse":
		for i in range(9+7*tier):
			var f := fposmod(i*.6164+t*.041,1.)
			var p := wall(f,.342+.095*sin(i*3.71+2.*t))
			var q := 3.+(i%8)*2.
			rear.draw_set_transform(p,i*23.+.8*t)
			rear.draw_texture_rect_region(ROCK,Rect2(-q,-q,2.*q,2.*q),Rect2(256.*(i%4),256.*(i%2),256.,256.),Color(.47,.64,.98,.87))
			rear.draw_set_transform(Vector2.ZERO)
	elif kind=="celestial_might":
		# A shallow projected iris: radiating vanes seen from below.
		var span := (213.+22.*surge)*(.68+.32*smoothstep(.0,.17,t))*(1.-.58*finish)*size_k
		var m := Transform2D(-.137,eye).scaled_local(Vector2(1.,.529))
		rear.draw_set_transform_matrix(m.rotated_local(-.41*t+.21*steps-.21*surge))
		rear.draw_texture_rect(bank.iris,Rect2(-span,-span,2.*span,2.*span),false,Color(WHITE,1.-finish))
		rear.draw_set_transform(Vector2.ZERO)
		picture(rear,gradient,eye,Vector2(231.,161.),.0,.6+surge*.34,GOLD)
		for i in range(1+tier):
			var high := .031+.031*i
			var p := wall(.121+.317*i,high)
			var alpha := pow(maxf(.0,cos(t*8.9+2.66*i)),6.)*.49
			picture(rear,bank.bolt,p+Vector2(-19.,123.),Vector2(126.,138.),.37-.49*i,alpha,Color("b99fff"))
	elif kind=="heavenly_drill":
		picture(rear,gradient,tool_base,Vector2.ONE*366.,.0,.83,Color("082040"))
		picture(rear,bank.rotor,tool_base,Vector2.ONE*231.*size_k,-t*.502,.73*(1.-pullback),Color("edac72"))

func _draw() -> void:
	match kind:
		"astral_pulse": _pulsar()
		"celestial_might": _thunderfall()
		"heavenly_drill": _turbine()

func _pulsar() -> void:
	var blue := Color("4edfff")
	var rose := Color("ff7bea")
	for s in range(2):
		var c := blue if s==0 else rose
		var f := 1. if s==0 else -1.
		var loc := wall(.257+.019*sin(2.5*t),.249-.044*cos(2.8*t)) if s==0 else wall(.745-.019*sin(2.5*t),.203+.044*cos(2.8*t))
		if not is_instance_valid(rear):
			icon("magnetar",loc,158.,f*(.44+.62*t),.88,c)
		var k := surge if int(steps)%2==1-s else 0.
		glint(loc,48.+78.*k,c,1.-finish*.71,.25*f)
		var bead := HAND+Vector2(f*98.*cos(7.*t),-34.+f*69.*sin(7.*t))
		light(bead,Vector2.ONE*81.,c,.76)
		glint(bead,27.+18.*k,c,.98,.31*t)
		if tier>0:
			trail(HAND,HAND+Vector2(-129.,-87.),loc+Vector2(-135.,57.),loc,t*2.17-.17*s,c,12.,.72,.28)
	for hit in hits:
		var dt := age_of(hit)
		if dt>.702:
			continue
		var p: Vector2=hit.p
		var foot: Vector2=hit.foot
		var odd := int(hit.step)%2==1
		var color := blue if odd else rose
		var strength := 1.-smoothstep(.03,.56,dt)
		var push := 1.-exp(-dt*8.)
		if hit.main:
			var source := wall(.257,.238) if odd else wall(.745,.221)
			var radius := (182.+1092.*push)*size_k
			picture(self,bank.wave,source,Vector2(radius,radius*.57),.064 if odd else -.064,strength*.51,color)
		picture(self,bank.wave,foot-Vector2(0.,28.),Vector2(51.+196.*push,17.+26.*push)*size_k,.0,strength,color)
		picture(self,bank.wave,p-Vector2(0.,35.),Vector2(114.+97.*push,56.+27.*push)*size_k,.88 if odd else -.91,strength*.81,color)
		light(p,Vector2(173.,133.)*size_k,color,.76*strength)
		glint(p,size_k*(24.+95.*strength),color,strength,.65 if odd else -.58)
		sparks(p,dt,color,162.*size_k,-1.57,.74,int(hit.step),4.4)

func _thunderfall() -> void:
	if not is_instance_valid(rear):
		picture(self,bank.iris,eye,Vector2(159.,67.)*size_k,-.082,1.-finish)
	glint(eye,78.+surge*61.,GOLD,1.-finish,.01)
	light(HAND,Vector2(111.,92.),GOLD,.62+surge*.28)
	glint(HAND,41.,GOLD,.92,-.12)
	for hit in hits:
		var d := age_of(hit)
		if d>.77:
			continue
		var v: Vector2=hit.p
		var foot: Vector2=hit.foot
		var j := int(hit.step)-1
		var from := eye+Vector2(149.*sin(j*2.43+.84),-31.*cos(j*2.4))*size_k
		var axis := v-from
		var flicker := (.84+.16*cos(129.*d))
		var a := (1.-smoothstep(.084,.369,d))*flicker
		var flare := 1.-smoothstep(.0,.164,d)
		var old := 1.-smoothstep(.11,.66,d)
		var h := axis.length()
		var angle := axis.angle()-PI*.5
		light((from+v)*.5,Vector2(146.,h*.73)*size_k,GOLD,.82*a,angle)
		picture(self,bank.bolt,(from+v)*.5,Vector2(h*.515*(-1. if j%2 else 1.)*size_k,h*.529),angle,a)
		if tier>0:
			picture(self,bank.bolt,(from+v)*.5,Vector2(-h*.253,h*.52),angle+.062*sin(67.*d),.66*flare,Color("f6ddff"))
		light(from,Vector2(119.,67.),IVORY,a)
		picture(self,FAULT,foot+Vector2.UP*25.,Vector2(199.,43.)*size_k,.0,old)
		glint(v,(84.+52.*flare)*size_k,GOLD,a,-.12)
		sparks(v,d,GOLD,151.*size_k,-1.58,1.,j*17)

func _turbine() -> void:
	var axis := Vector2.from_angle(bearing)
	var ortho := axis.orthogonal()
	var zoom := (1.-.37*pullback)*size_k
	var c := Color("62ffe5")
	var tr := Transform2D(bearing,tool_base).scaled_local(Vector2(.49,1.)*zoom)
	draw_set_transform_matrix(tr.rotated_local(t*4.89))
	draw_texture_rect(bank.rotor,Rect2(-146.,-146.,292.,292.),false,Color(WHITE,1.-.76*pullback))
	draw_set_transform(Vector2.ZERO)
	light(tool_base,Vector2(108.,197.)*zoom,c,.54,bearing)
	for i in range(9+7*tier):
		var f := fposmod(i*.697+t*1.83,1.)
		var theta := i*G+9.21*t
		var p := tool_base.lerp(tool_tip,f)+ortho*(172.-105.*f)*sin(theta)*zoom
		light(p,Vector2(46.,4.)*zoom,IVORY,sin(PI*f)*.86,bearing)
		if i%3==0:
			shard(i,p,11.*zoom,theta,sin(PI*f))
	glint(HAND,48.*size_k,c,.88)
	if steps<=0:
		return
	var hot := 1.-smoothstep(.09,.86,last)
	var surface := ft+Vector2.UP*32.
	picture(self,FAULT,surface,Vector2(228.,47.)*size_k,.0,hot)
	light(surface,Vector2(287.,68.)*size_k,GOLD,.84*hot)
	for hit in hits:
		var dt := age_of(hit)
		if dt>.72:
			continue
		var signum := -1. if int(hit.step)%2 else 1.
		var anchor: Vector2=hit.p
		var f := smoothstep(.0,.68,dt)
		var opacity := 1.-smoothstep(.08,.66,dt)
		picture(self,bank.dust,anchor+Vector2(signum*(28.+71.*f),-23.-52.*f),Vector2(174.,88.)*size_k*(.51+.71*f),.116*signum,.85*opacity)
		for i in range(5+4*tier):
			var j := i+int(hit.step)*12
			var u := clampf(dt/(.33+.05*(j%8)),.0,1.)
			var p := anchor.lerp(surface,u)+Vector2(224.*sin(4.78*j)*u,-(251.+float(j%6)*89.)*u*(1.-u))*size_k
			shard(j,p,(9.+j%11)*size_k,u*6.7+j,opacity*(1.-u*u))
		sparks(anchor,dt,IVORY,183.*zoom,-1.44,.83,int(hit.step))
	glint(tool_tip,72.*surge,c,hot,bearing)

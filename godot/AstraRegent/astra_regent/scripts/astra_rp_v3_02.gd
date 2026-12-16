extends "res://astra_regent/scripts/astra_rp_v3_field.gd"

const SOURCE := preload("res://astra_regent/vfx/rp_v2_sun.png")
const EJECTA := preload("res://astra_regent/vfx/rp_v2_corona.png")
const ECLIPSE := """
 float x=length(pos*vec2(1.,1.025));
 float sweep=mod(phase_id,2.)*2.-1.;
 float rise=smoothstep(.0,.167,t);
 float ray=.44+.41*sin(a*26.+t*.71+gas.r*2.7);
 float corona=gs((x-.143+.019*gust.x)*13.);
 float alpha1=.19+.19*gas.g+.18*gas.r+.084*ray;
 vec3 dawn=vec3(.136,.031,.052)+vec3(.97,.51,.19)*exp(-x*3.33);
 vec3 smoke=vec3(.48,.217,.194)*gas.b*gas.g;
 col=dawn*.72+smoke+vec3(.48,.239,.12)*alpha1;
 col+=glitter(UV*.91+.045,t)*vec3(1.,.81,.38);
 vec2 spun=turn(.05*t)*pos/(.165+.011*strike);
 float haze1=gs((spun.y+spun.x*.36)*1.23);
 vec4 halo=texture(TEXTURE,clamp(.5+spun*.304+gust*.009,vec2(.0),vec2(1.)));
 float shreds=smoothstep(.53,.79,gas.g)*.36;
 col+=vec3(.54,.31,.13)*(corona+shreds);
 col=mix(col,vec3(.064,.012,.028)+vec3(.264,.084,.014)*haze1,fade(.155,.162,x)*(1.-.13*strike));
 col+=halo.rgb*halo.a*(.92+.12*strike);
 col+=vec3(.59,.402,.193)*gs((x-.167-.008*strike)*202.);
 vec2 uv2=turn(.044*t+strike*.02)*pos;
 vec4 stream=texture(extra,clamp(.5+uv2*1.25,vec2(.0),vec2(1.)));
 col+=stream.rgb*stream.a*(.73+.32*strike);
 float beams=pow(.5+.48*cos(14.*a+t+gas.g*.54),12.);
 col+=vec3(.79,.53,.15)*beams*exp(-3.6*x)*(.72+.245*strike);
 col+=vec3(.61,.33,.105)*exp(-abs(pos.y-.059*sin(a+t))*17.)*strike*gs(x*2.17);
 alpha=.94-.32*cool;
"""
const BANG := """
 float inflation=smoothstep(.097,.762,t);
 float det=gs((t-.221)*9.33);
 float ring=smoothstep(.12,1.72,t);
 float bend=.13*gs((r-1.15*ring)*9.);
 float roll=a+.12*t;
 vec2 displace=pos*(.07+.32*det)*gs(r*1.21);
 vec3 base=texture(clouds,clamp(UV*.93+gust*.06+displace+.04,vec2(.0),vec2(1.))).rgb;
 col=vec3(.01,.007,.061)+vec3(.112,.062,.29)*base.r;
 col+=glitter(UV*.925+.029+pos*bend,t)*(.48+.51*inflation);
 float volume=.142+.77*inflation+.12*t;
 vec2 z=turn(-.175*t)*vec2(1.,1.42)*pos/volume;
 vec2 whirl=z*vec2(.36,.55)+gust*.021;
 vec4 c=texture(TEXTURE,clamp(.5+whirl,vec2(.0),vec2(1.)));
 vec3 dust=c.rgb*c.a;
 float pastel=dot(dust,vec3(.246,.68,.074));
 col+=mix(dust,vec3(.77,.68,.96)*pastel,.30)*(.894-.23*cool)*inflation;
 col+=vec3(.11,.105,.29)*inflation*exp(-r*2.73)*gas.b;
 vec3 hue=mix(vec3(1.,.257,.096),vec3(.187,.439,1.),.5+.5*cos(4.*a+base.g*3.14));
 float fil=pow(.49+.49*sin(115.*roll+.46*sin(t*.71)+gas.b),6.);
 col+=hue*fil*exp(-r*3.54)*(.19+.57*det);
 float front=gs(54.*(r-1.17*ring+.035*base.r));
 col+=hue*front*(det+.5*inflation);
 col+=vec3(.934,.51,.19)*exp(-r*7.)*(det+.94*inflation);
 col+=vec3(.871,.553,.315)*inflation*(gs(pos.y*139.)+.19*gs(pos.x*68.))*gs(r*4.);
 col+=vec3(.861,.91,1.)*det*(gs(87.*pos.y)+gs(87.*pos.x))*exp(-1.63*r);
 col+=vec3(1.,.961,.69)*gs((21.-12.*det)*r)*2.;
 alpha=.984-.21*cool;
"""
const ATMOSPHERE := """
 float splash=gs((phase_id-.073)*5.1);
 vec2 orb=(uv-vec2(.238,-.079))*vec2(aspect,1.);
 float rad=length(orb);
 float remnant=gs((rad-.451)*18.);
 vec3 sky=vec3(.094,.025,.036)+vec3(.391,.086,.021)*(gas.b+.75*gas.r);
 vec3 grit=texture(clouds,vec2(UV.x*.69+.18,UV.y*.73+.12)+.059*gust+vec2(-.04*t,.02*t)).brg;
 sky+=vec3(.34,.167,.061)*gs((uv.y-.45)*5.)*grit.r;
 sky+=glitter(UV,t)*vec3(1.,.688,.427);
 vec2 phaseq=turn(.057*t)*orb;
 vec4 sphere=texture(TEXTURE,clamp(.5+phaseq,vec2(.002),vec2(.998)));
 vec3 iron=vec3(.043,.033,.081)+.14*grit.g*grit.r+vec3(.63,.28,.079)*pow(sphere.g,.68);
 float sunlit=smoothstep(-.08,.37,orb.x+.09*orb.y);
 iron*=.55+.84*sunlit;
 col=mix(sky,iron,fade(.443,.454,rad));
 col+=vec3(.9,.377,.056)*(remnant*.42+.77*haze(rad-.448,129.))*(.37+.94*sunlit);
 col+=vec3(1.,.547,.199)*gs((uv.y-.268)*123.)*gs((uv.x-.413)*8.);
 vec2 ray=vec2(pos.x+1.045*pos.y-.284,pos.y);
 float dash=gs((ray.x+.04*gust.x)*13.)*gs(ray.y*3.11);
 col+=vec3(1.,.53,.214)*dash*(.15+.76*splash);
 col+=vec3(1.,.479,.08)*splash*gs((pos.y-.301)*7.)*gas.r;
 alpha=.954-.31*cool;
"""
var origin := Vector2.ZERO
var radiance := 0.
var ascend := 0.
func _build() -> void:
	match kind:
		"radiate":
			_night(ECLIPSE,EJECTA)
			if is_instance_valid(sm):
				sm.set_shader_parameter("extra",bank.flare)
		"big_bang": _night(BANG,bank.web)
		"crash_landing": _night(ATMOSPHERE,bank.basalt)

func _tick() -> void:
	match kind:
		"radiate":
			pole=Vector2(.259,.239+.009*sin(t*3.2))
		"big_bang":
			pole=Vector2(.343,.219)
			ascend=smoothstep(.103,.718,t)
		"crash_landing":
			pole=Vector2(.74,.273)
			pulse=since
	origin=wall(pole.x,pole.y)
	radiance=1.-finish

func _distant() -> void:
	if kind=="big_bang":
		for i in range(5):
			var f := 1.-exp(-maxf(.0,t-.14-.027*i)*3.1)
			var plane := i%3
			var x: float=[-.237,.349,.49,-.136,.197][i]
			var y: float=[-.024,.012,.115,.228,-.073][i]
			var loc := origin.lerp(wall(pole.x+x,pole.y+y),f)
			var radius := (186.-22.*i)*size_k*f
			var tr := Transform2D(-.49+.482*plane,loc).scaled_local(Vector2(radius,radius*(.46+.16*(i%2))))
			if radius>1.:
				rear.draw_set_transform_matrix(tr.rotated_local((.56+.18*i)*t*(-1. if i%2 else 1.)))
				var hue := IVORY if plane==0 else (WHITE if plane==1 else ICE)
				rear.draw_texture_rect(bank.spiral,Rect2(-1.,-1.,2.,2.),false,Color(hue,.93*f))
				picture(rear,gradient,loc,Vector2(radius,radius*.56),-.49+.482*plane,.47*f,hue)
				rear.draw_set_transform(Vector2.ZERO)
		for j in range(42+16*tier):
			var f := fposmod(j*.671+.422*t,1.)
			var dir := Vector2.from_angle(j*G)*Vector2(1.,.61)
			var p := origin+dir*(51.+1371.*f*f)*ascend
			var r := 4.+(j%7)*3.
			picture(rear,gradient,p,Vector2(r*1.7,2.9),dir.angle(),sin(PI*f)*ascend,IVORY if j%2 else ICE)
	elif kind=="radiate":
		# Sunward bands illuminate the horizon without a fullscreen hit flash.
		var angle := .188+.095*sin(t*2.41)
		var extent := Vector2(892.,69.)*size_k
		for j in range(3):
			var dir := angle+.119*j
			var p := origin+Vector2.from_angle(dir)*(534.+71.*sin(t+1.5*j))
			picture(rear,gradient,p,extent,dir,.44*surge,IVORY)
	else:
		for j in range(5+3*tier):
			var dt := maxf(0.,t-.071*j)
			var f := fposmod(dt*.617+.124*j,1.)
			var p := wall(.35+.14*(j%6)-.42*f,.01+.456*f)
			var r := (43.+39.*(j%3))*size_k
			picture(rear,bank.debris,p,Vector2(r,r*.21),2.57,.63*sin(PI*f),IVORY)

func _draw() -> void:
	match kind:
		"radiate": _sunfire()
		"big_bang": _inflation()
		"crash_landing": _fall()

func _sunfire() -> void:
	var s := size_k*smoothstep(.0,.121,t)*(.8+.2*radiance)
	if tier==0:
		icon("flare",origin,221.*s,-t*.121,.74)
	var rot := -.072*t-.068*steps+.071*surge
	icon("sunstone",origin,(126.+13.*surge)*s,rot,.95)
	glint(origin,(81.+64.*surge)*s,IVORY,.91,rot)
	for j in range(5+tier*3):
		var v := .556*j+t*.92
		var loc := origin+Vector2.from_angle(v)*Vector2(167.,86.)*s
		glint(loc,s*(9.+5.*sin(v*1.91)),GOLD,.83,.26)
	light(HAND,Vector2.ONE*86.,GOLD,.47+.44*surge)
	for hit in hits:
		var d := age_of(hit)
		if d>.45:
			continue
		var dt := smoothstep(.0,.44,d)
		var p: Vector2=hit.p
		var q: Vector2=hit.foot
		var a := 1.-dt
		var k := int(hit.step)
		var dir := (p-origin).normalized()
		var side := 1. if k%2==0 else -1.
		var focus := p-dir*(24.-56.*dt)
		var bend := dir.orthogonal()*(83.*side)
		var sweep := 1.-smoothstep(.04,.33,d)
		trail(origin,origin+dir*251.+bend,p-dir*185.+bend,p,1.+d*.7,IVORY,27.*s,sweep*1.18,1.)
		var arc := (p-origin).angle()
		light((origin+p)*.5,Vector2((p-origin).length()*.63,29.*s),GOLD,sweep*.85,arc)
		light((origin+p)*.5,Vector2((p-origin).length()*.62,8.*s),IVORY,sweep*.99,arc)
		light(focus,Vector2(247.,54.)*s,GOLD,.85*a,dir.angle())
		icon("flare",p,(93.+133.*dt)*s,d*1.1+k,.89*a)
		glint(p,76.*s,GOLD,a,dir.angle())
		if d<.24:
			icon("sunstone",p,(28.+29.*dt)*s,.72*k,.67*(1.-smoothstep(.0,.213,d)))
		light(q+Vector2.UP*20.,Vector2(181.,48.)*s,GOLD,.71*a)
		sparks(p,d,IVORY,142.*s,dir.angle(),a,k,3.73)
func _inflation() -> void:
	var det := exp(-pow((t-.252)*8.,2.))
	var fade := 1.-smoothstep(1.01,1.86,t)
	if tier==0:
		picture(self,bank.web,origin,Vector2(410.,235.)*ascend,.0,.92)
		icon("spiral",origin,116.*ascend,-t*.46,.91)
	glint(origin,(46.+137.*det)*size_k,HOT,fade,.0)
	light(origin,Vector2(451.,76.)*size_k,IVORY,det,.0)
	for j in range(9+tier*9):
		var f := clampf((t-.122-.011*(j%5))*.95,.0,1.)
		var axis := Vector2.from_angle(j*G)*Vector2(1.,.55)
		var pos := origin+axis*(27.+(431.+81.*(j%9))*(1.-pow(1.-f,2.)))
		glint(pos,6.+4.*(j%6),GOLD if j%2==0 else ICE,sin(PI*f)*.89,.32)
	# The three resource streams have distinct hues and paths. No advance credit.
	var keys := ["draw","energy","stars","forge"]
	for j in range(4):
		var event: String=keys[j]
		if not sig.has(event):
			continue
		var elapsed := ready_at(event)
		var col: Color=[ROSE,ICE,GOLD,Color("ff9343")][j]
		var q := HAND+Vector2(57.*(j-1),-98.+j*46.)
		var ctrl := origin+Vector2(204.-172.*j,-84.+36.*j)
		trail(origin,ctrl,q+Vector2(208.-34.*j,-96.),q,elapsed*1.31,col,23.*size_k,fade,.51)
		if elapsed>.47:
			glint(q,39.*size_k,col,fade*exp(-pow((elapsed-.728)*4.,2.)),t)
func _fall() -> void:
	var s := size_k
	var v := Vector2(-.737,.676)
	var fraction := smoothstep(.0,.172,t)
	var start := target-v*(707.-581.*fraction)
	var d := maxf(.0,since)
	var wake := 1.-smoothstep(.0,.41,d)
	var lift := smoothstep(.0,.48,d)
	if since>=0.:
		start=target-v*(96.-83.*lift)
	if wake>.01:
		picture(self,bank.debris,start-v*271.,Vector2(460.,164.)*s,v.angle(),wake)
		icon("basalt",start,132.*s*wake,-t*2.4,wake)
		light(start,Vector2.ONE*226.*s,HOT,.6*wake)
		glint(start+v*72.*s,73.*wake,GOLD,wake,v.angle())
	if tier==0:
		icon("basalt",wall(.225,.17),70.,-.13*t,.65)
	for hit in hits:
		var p: Vector2=hit.p
		var floor_pos: Vector2=hit.foot+Vector2.UP*35.
		var f := age_of(hit)
		var contact := 1.-smoothstep(.46,1.32,f)
		var pulse_a := 1.-smoothstep(.0,.38,f)
		var radius := (101.+110.*smoothstep(.0,.267,f))*s
		picture(self,bank.rift,floor_pos,Vector2(radius,radius*.194),.0,contact)
		picture(self,FAULT,floor_pos,Vector2(296.,42.)*s,.0,contact)
		light(floor_pos,Vector2(291.,71.)*s,HOT,.66*contact)
		light(p,Vector2.ONE*214.*s,GOLD,pulse_a)
		var smoke := 1.-smoothstep(.19,1.17,f)
		picture(self,bank.dust,p+Vector2(68.*lift,-76.*lift),Vector2(218.,121.)*s*(.41+.64*lift),.06,.68*smoke)
		sparks(p,f,HOT,286.*s,-1.89,.89,3,3.74)
		for i in range(9+8*tier):
			var u := f/(.37+.058*(i%12))
			if u>=1.:
				continue
			var x := u*231.*sin(i*7.76)
			var y := -4.*u*(1.-u)*(76.+(i%6)*37.)*s
			var loc := p.lerp(floor_pos,u)+Vector2(x,y)
			shard(i,loc,(8.+float(i%13))*s,6.3*u+i,1.-smoothstep(.78,1.,u))
	for i in range(mini(7,int(sig.get("generate",0)))):
		var f := (ready_at("generate")-.037*i)*1.29
		if f<=0. or f>=1.:
			continue
		var q := target+Vector2((i-2)*88.,14.)
		var end := HEART+Vector2(121.+i*26.,99.)
		trail(q,q+Vector2(-83.,-248.),end+Vector2(137.,-104.),end,f,Color("fc9256"),14.*s,.82)

extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const FOUND := """
 vec2 v=uv;
 vec3 m=texture(TEXTURE,v*.76+.081+gust*.052).rgb;
 float b=gs(r*2.);
 float up=texture(flow,UV*.86+vec2(.01,.139)*t).r;
 vec4 flame=texture(extra,clamp(.5+vec2(pos.x*.671,pos.y*1.27)+gust*.063+vec2(.0,.073)*t,vec2(.0),vec2(1.)));
 col=vec3(.054,.018,.052)+gas*vec3(.343,.08,.036)*m.r;
 col+=vec3(1.,.446,.133)*glitter(UV*.683+vec2(.013,.128)*t,t);
 col+=flame.rgb*flame.a*(.98+.37*strike);
 col+=vec3(.63,.192,.069)*up*b*(.32+.57*strike);
 alpha=.814-.37*cool;
"""
const WAR := """
 vec2 k=UV*.917+vec2(.024,.071)+gust*.029;
 vec4 c=texture(TEXTURE,UV*.86+vec2(.061,.128+.019*sin(t*1.58)));
 vec3 smoke=texture(clouds,k+vec2(.016,.033)*t).rbg;
 float v=gs((uv.y-.331)*7.);
 col=mix(vec3(.192,.044,.084),vec3(1.,.477,.087),v*.85);
 col+=vec3(.621,.184,.042)*smoke.r*gas.g;
 col=mix(col,c.rgb*vec3(.566,.321,.38),c.a);
 col+=vec3(.827,.216,.045)*glitter(UV*.853+vec2(.0,.113)*t,t);
 col+=vec3(.56,.137,.043)*v*strike;
 alpha=.841-.41*cool;
"""
const FROST := """
 vec2 k=UV*.897+.057-.024*gust;
 vec3 c=texture(TEXTURE,k).rgb;
 vec4 mountains=texture(extra,UV*.954+vec2(.017,.092));
 col=c*vec3(.451,.679,.94)+vec3(.023,.037,.15);
 col=mix(col,mountains.rgb*vec3(.68,.81,.95),mountains.a);
 col+=vec3(.27,.42,.56)*gs(r*4.)*(.38+strike);
 col+=glitter(vec2(UV.x*.92+.052,fract(UV.y-.16*t)),t)*1.71;
 alpha=.812-.34*cool;
"""
const POLAR := """
 vec3 spray=texture(clouds,UV*.81+.077+gust*.054+vec2(.0,.089)*t).rgb;
 float haze1=gs(r*2.4);
 vec3 sky_color=vec3(.0,.041,.109)+vec3(.012,.288,.516)*pow((gas.g+.4*spray.b),1.7);
 vec4 frost=texture(TEXTURE,clamp(.5+pos*1.23+gust*.142,vec2(.0),vec2(1.)));
 col=sky_color+frost.rgb*frost.a*haze1*(.79+strike*.34);
 col+=vec3(.13,.39,.63)*haze1*pow(.48+.46*sin(73.*uv.x+gas.r*4.),5.);
 col+=glitter(UV*.83+.077,t)*.91;
 alpha=.864-.38*cool;
"""
const ORCHID := """
 vec4 ruins=texture(TEXTURE,UV*.87+.059+vec2(.0,.073*t));
 float band=gs((uv.y+.21*uv.x-.36)*7.);
 col=vec3(.11,.029,.209)+vec3(.44,.136,.589)*gas.g*gas.b+glitter(UV,t)*.881;
 col+=vec3(.784,.286,.186)*band*(.78+gust.x);
 col=mix(col,ruins.rgb*vec3(.53,.32,.79),ruins.a*.65);
 col+=vec3(.964,.56,.29)*gs(r*2.3)*strike*gas.r;
 alpha=.873-.26*cool;
"""
var anvil := Vector2.ZERO
var hot := 0.
var forge := -1.
var fade := 0.
var rise := 0.
func _build() -> void:
	match kind:
		"beat_into_shape": environment(GOLD,FOUND,CLOUDS,bank.furnace)
		"wrought_in_war": environment(HOT,WAR,bank.citadel)
		"bulwark": environment(ICE,FROST,bank.daylight,bank.peaks)
		"refine_blade": environment(ICE,POLAR,bank.frost)
		"seeking_edge": environment(GOLD,ORCHID,bank.ruins)

func _tick() -> void:
	forge=ready_at("forge")
	hot=beats("forge",.71)
	rise=smoothstep(.0,.183,t)
	fade=1.-finish
	power=maxf(surge,hot)
	anvil=hero()+Vector2(12.,146.)
	if kind=="beat_into_shape": emitter(ht+Vector2.UP*208.)
	elif kind=="refine_blade" or kind=="bulwark": emitter(hero()+Vector2.UP*78.)
	else: emitter(CROWN+Vector2.UP*121.)
func _distant() -> void:
	if kind=="beat_into_shape":
		picture(rear,bank.furnace,ht+Vector2.UP*124.,Vector2(345.,229.),.0,.851*fade)
	elif kind=="seeking_edge":
		for j in range(-2,3):
			var a := j*.414
			var pos := CROWN+Vector2(sin(a)*304.,-cos(a)*116.)
			picture(rear,gradient,pos,Vector2(67.,191.),a,.69*fade,IVORY)
func _draw() -> void:
	if is_deferred:
		var a := smoothstep(.0,.613,t)
		icon("crucible",hero(),68.*size_k,.0,1.-a)
		afterimage("deferred",HAND,ICE,hero(),.57)
		return
	if is_trigger:
		_fan(true)
		return
	match kind:
		"beat_into_shape": _strike()
		"wrought_in_war": _warpath()
		"bulwark": _rampart()
		"refine_blade": _quench()
		"seeking_edge": _fan(false)
func _strike() -> void:
	var d := maxf(.0,since)
	var lift := 1.-smoothstep(.0,.156,t)
	var recoil := sin(PI*smoothstep(.0,.337,d))
	var yaw := .426+lift*.93+.36*recoil
	var p := ht+Vector2.UP*(78.+lift*149.+41.*recoil)
	var q := p-Vector2.DOWN.rotated(yaw)*148.*size_k
	var impact := 1.-smoothstep(.28,.755,d)
	icon("anvil",ht+Vector2.UP*27.,158.*size_k,.0,.93*impact)
	light(p,Vector2(159.,176.)*size_k,HOT,impact*.68)
	icon("hammer",q,108.*size_k,yaw,impact)
	if since<0.:return
	picture(self,FAULT,ft+Vector2.UP*28.,Vector2(212.,43.)*size_k,.0,impact)
	glint(p,125.*size_k,IVORY,surge,-.36)
	sparks(p,d,GOLD,207.*size_k,-1.57,1.,3,3.91)
	afterimage("forge",HAND,HOT,p)
func _warpath() -> void:
	var dt := maxf(.0,since)
	var a := 1.-smoothstep(.18,.702,dt)
	var back := ft+Vector2.UP*26.
	var start_at := Vector2(92.,-37.)
	if since<0.:
		crest(HAND,rise)
		return
	var flow := clampf(.84+dt*1.4,0.,1.)
	var end := start_at.lerp(back,flow)
	flash_ray(start_at,end,WHITE,91.*size_k,a,bank.torrent)
	streak(start_at,end,18.*size_k,GOLD,a*.74)
	for j in range(7):
		var u := .23+.119*j
		var f := maxf(.0,dt-.022*j)
		var p := start_at.lerp(back,u)+Vector2.UP*(53.+59.*sin(PI*u))
		icon("swordfire",p,31.*size_k*(.73+.31*sin(PI*u)),-.491,a*smoothstep(.0,.097,f))
	picture(self,FAULT,back,Vector2(211.,43.)*size_k,.0,a)
	sparks(ht,dt,HOT,166.*size_k,-1.59,1.,2,4.)
	if forge>=0.:
		for i in range(3):
			var k := (forge-.029*i)*1.08
			trail(ht,ht+Vector2(-349.,-282.+63.*i),HAND+Vector2(342.,-77.),HAND,k,GOLD if i else HOT,size_k*21.,fade)
func _rampart() -> void:
	var center := HAND+Vector2(171.,-31.)
	var progress := smoothstep(.0,.356,ready_at("block"))
	var p := center+Vector2(0.,(1.-progress)*152.)
	var width := (49.+16.*hot)*size_k
	var height := width*1.146
	picture(self,CAUSTIC,anvil,Vector2(246.,56.),.0,fade)
	if sig.has("block"):
		var g := Vector2(201.,182.*progress)*size_k
		if g.y>1.:
			for side in [-1.,1.]:
				var i: float=side
				var shift := (1.-smoothstep(.092,.444,ready_at("block")))*36.
				var pt := p+Vector2(-g.x*(1.-i)*.5+shift*i,-g.y)
				draw_texture_rect_region(bank.gate,Rect2(pt,Vector2(g.x,2.*g.y)),Rect2(451.*(i+1.)*.5,.0,451.,833.),Color(WHITE,progress))
		picture(self,bank.bastion,p,Vector2(width,height*progress),-.087*(1.-progress),progress)
		motes(center,Vector2(186.,163.)*size_k,ICE,fade,.26,27)
	if forge>=0.:
		var q := p+Vector2.UP*11.
		glint(q,(54.+54.*hot)*size_k,IVORY,progress*fade,.2)
		light(q,Vector2(146.,169.),ICE,hot*.44)
		afterimage("forge",HAND,GOLD,q)
func _quench() -> void:
	var dt := maxf(0.,forge)
	var v := smoothstep(.0,.246,dt)
	var p := anvil+Vector2(-11.,-61.)
	var pos := p+Vector2(44.,-252.+107.*v+36.*sin(v*PI))
	light(p,Vector2(222.,83.)*size_k,ICE,rise*.79)
	if forge>=0.:
		var a := 1.-smoothstep(.26,.82,dt)
		for i in range(3):
			var f := fposmod(dt*1.07+i*.24,1.)
			var q := p+Vector2((104.+36.*sin(f*4.68+i))*(1.-2.*float(i%2)),-186.*f)
			icon("frost",q,(54.+119.*f)*size_k,i*.57+.71*f,sin(PI*f)*a*.84)
		picture(self,bank.spray,p+Vector2(0.,-94.*v),Vector2(223.,128.*v)*size_k,.0,a)
	var r := Vector2(56.,172.)*size_k
	picture(self,BLADE,pos,r,PI+.296,rise,Color("ff9847").lerp(WHITE,v))
	glint(p+Vector2(7.,-76.-103.*smoothstep(.13,.77,dt)),58.*size_k,ICE,sin(PI*smoothstep(.14,.73,dt)),.33)
	icon("crucible",p,146.*size_k,.0,rise)
	if forge>=0.:
		glint(p+Vector2.UP*18.,86.*size_k,ICE,hot,.13)
		sparks(p,dt-.105,ICE,146.*size_k)
func _fan(miniature: bool) -> void:
	var live := smoothstep(.0,.37,t)
	var p := HEART+Vector2(11.,19.)
	var radius := (209.+96.*live)*size_k*(.68 if miniature else 1.)
	for j in range(-2,3):
		var a := j*.435*live-.031+.07*finish
		var dir := Vector2(sin(a),-cos(a))
		var tip := p+dir*(radius+23.*sin(t*3.14+j*.37))
		var r := (28.+11.*live)*size_k
		if is_instance_valid(rear):
			light(tip,Vector2(76.,207.)*size_k,Color("d587ff"),.48*fade,a)
		icon("swordfire",tip,r,a,live)
		var q := tip+dir*(r*2.92)
		glint(q,37.*size_k,GOLD,live*fade,a)
		if sig.has("power") and t>.24:
			var end := wall(.682+j*.058,.244+absf(j)*.064)
			trail(q,q+Vector2(72.,-86.),end+Vector2(-207.,136.),end,(t-.224-.058*absf(j))*1.48,GOLD if j%2 else Color("facaee"),13.*size_k,fade,.36)

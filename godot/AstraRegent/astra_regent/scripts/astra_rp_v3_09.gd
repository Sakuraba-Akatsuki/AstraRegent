extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const BASIN := """
 vec2 k=UV*.87+.027+.051*gust+vec2(.028*t,.0);
 float birth=smoothstep(.0,.68,t);
 float slope=uv.x+.16*uv.y+.077*gas.r;
 float spring=smoothstep(.33,.59,slope+.12*birth);
 vec3 burnt=vec3(.09,.018,.043)+vec3(.83,.196,.048)*pow(gas.g+.24*gas.r,2.);
 vec3 newland=vec3(.013,.112,.149)+vec3(.048,.534,.51)*gas.r+.17*gas.g;
 col=mix(burnt,newland,spring);
 vec4 tree=texture(TEXTURE,k);
 col=mix(col,tree.rgb,tree.a*spring*.87);
 vec4 cascade=texture(extra,vec2(fract(uv.x*3.4),fract(UV.y-.32*t)));
 col+=cascade.rgb*cascade.a*spring*smoothstep(.664,.82,uv.x)*.4;
 col+=mix(vec3(1.,.387,.077),vec3(.63,1.,.788),spring)*glitter(k,t);
 col+=vec3(.956,.609,.111)*gs((slope-.435+.113*birth)*13.)*gas.b;
 alpha=.888-.37*cool;
"""
const CASCADE := """
 vec4 wall=texture(TEXTURE,UV*.931+.04+vec2(.0,.026*t));
 vec3 base=mix(vec3(.024,.017,.09),pigment,gas.b*.47);
 float beam=pow(.51+.49*cos(63.*(pos.x-.3*pos.y)+gas.g*2.21),7.);
 col=mix(base,wall.rgb*mix(vec3(.654),pigment,.42),wall.a*.84);
 col+=pigment*(.21+beam*.37)*gs(r*2.37);
 col+=glitter(UV*.84+.092,t)*.71;
 col+=vec3(.323,.17,.031)*strike*gs(pos.y*7.);
 alpha=.879-.26*cool;
"""
const DUAL := """
 float u=uv.x+.057*gust.x;
 float k=gs((u-.41)*4.);
 vec3 c=mix(vec3(.372,.112,.29),vec3(.058,.108,.32),smoothstep(.14,.84,u));
 float glow=gs(pos.y*6.);
 float ripple=pow(.49+.49*cos(79.*pos.x+.9*gas.b-11.*t),7.);
 col=c*(.45+gas.r)+vec3(.43,.364,.858)*glow*(.24+.33*ripple+.21*k);
 col+=vec3(.68,.36,.84)*haze(pos.y+.014*gust.y,66.);
 col+=glitter(UV*.817+.073,t)*.81;
 alpha=.93-.37*cool;
"""
var vis := .0
var progress := .0
var site := Vector2.ZERO
func _build() -> void:
	match kind:
		"crush_under": environment(GOLD,CASCADE,bank.ruins)
		"know_thy_place": environment(HOT,CASCADE,bank.chapel)
		"terraforming": environment(MINT,BASIN,bank.bower,bank.falls)
		"resonance": environment(ICE,DUAL)
		"spoils_of_battle": environment(GOLD)
func _tick() -> void:
	vis=1.-finish
	progress=smoothstep(.0,.218,t)
	site=hero()
	power=maxf(surge,maxf(beats("power",.53),beats("forge",.51)))
	if kind=="resonance":emitter(HEART+Vector2.UP*86.)
	elif kind in ["crush_under","know_thy_place"]:emitter(ht+Vector2.UP*211.)
	else:emitter(site)
func _distant() -> void:
	if kind=="terraforming":
		var p := Vector2(0.,-86.)
		picture(rear,bank.terrace,p,Vector2(481.,277.)*size_k,.0,progress)
		for i in range(3):
			var q := Vector2(163.+73.*i,-167.+24.*sin(3.*t+i))
			picture(rear,bank.falls,q,Vector2(48.,136.)*size_k,.16,progress*.66,MINT)
		var f := smoothstep(.036,.47,ready_at("power"))
		var h := 152.*f*size_k
		var trunk := Vector2(205.,-116.-h)
		picture(rear,bank.sapling,trunk,Vector2(197.*size_k,h),-.091+.046*sin(4.7*t),f)
	elif kind=="resonance":
		for j in range(7):
			var p := HEART+Vector2((j-2)*167.,-127.+27.*cos(j))
			picture(rear,bank.crystal,p,Vector2(31.,94.)*size_k,.129*sin(3.61*t+j),.46*vis,ICE)
func _draw() -> void:
	match kind:
		"crush_under": _column_fall()
		"know_thy_place": _bind_target()
		"terraforming": _spring()
		"resonance": _chime()
		"spoils_of_battle": _spoils()
func _column_fall() -> void:
	if since<0.:
		glint(HAND,72.*size_k,GOLD,progress)
	for e in hits:
		var dt := age_of(e)
		var foot: Vector2=e.foot+Vector2.UP*32.
		var center: Vector2=e.p
		var k := smoothstep(.0,.083,dt)
		var recoil := sin(PI*smoothstep(.079,.294,dt))
		var clear_k := smoothstep(.27,.83,dt)
		var scale_amt := (1.-.32*clear_k)*size_k
		var p := foot+Vector2(16.,-187.-278.*(1.-k)-51.*recoil+93.*clear_k)*scale_amt
		picture(self,FAULT,foot,Vector2(226.,47.)*size_k,.0,vis)
		icon("pillar",p,81.*scale_amt,.07+.029*recoil,1.-clear_k)
		picture(self,bank.dust,center+Vector2(.0,-15.-58.*k),Vector2(242.,124.)*size_k,.0,fade_at(dt,.81))
		glint(center,118.*size_k,IVORY,fade_at(dt,.251),-.188)
		sparks(center,dt,GOLD,166.*size_k)
		for j in range(5+5*tier):
			var f := clampf(dt/(.35+.053*(j%8)),.0,1.)
			var loc := foot+Vector2(194.*sin(j*G)*f,-(.68+.44*sin(j*3.51))*131.*sin(PI*f))
			shard(j,loc,(7.+j%14)*scale_amt,j+4.61*f,1.-f*f)
		if sig.has("power"):
			light(foot,Vector2(133.,34.),HOT,vis*.69)
func _bind_target() -> void:
	var lock := smoothstep(.0,.29,ready_at("power"))
	var tag := ht+Vector2.UP*23.
	for j in [-1.,1.]:
		var side: float=j
		var a := tag+Vector2(side*(256.-112.*lock),-248.+82.*lock)
		var b := tag+Vector2(-side*137.,57.)
		var d := a.direction_to(b)
		var nodes := 11
		for i in range(nodes):
			var f := float(i)/(nodes-1)
			var at := a.lerp(b,f)+Vector2(0.,57.*(1.-lock)*sin(PI*f))
			var span := Vector2(28.,16.1 if i%2==0 else 8.)*size_k
			picture(self,bank.chain,at,span,d.angle(),progress*vis)
		if sig.has("power"):sparks(tag,ready_at("power"),GOLD,134.*size_k,-1.31,.77,4)
	icon("sunstone",tag,81.*lock*size_k,.29*t,vis)
	glint(tag,92.*size_k,HOT,beats("power",.56))
func _spring() -> void:
	var p := Vector2(0.,-32.)
	var v := smoothstep(.0,.448,ready_at("power"))
	if tier==0:picture(self,bank.terrace,p,Vector2(338.,101.)*size_k,.0,vis)
	picture(self,CAUSTIC,p,Vector2(377.,77.)*size_k,.0,v)
	light(p,Vector2(283.,62.)*size_k,MINT,.737*v)
	for j in range(14+7*tier):
		var f := fposmod(j*.618+t*.74,1.)
		var x := sin(j*G)*351.
		var at := p+Vector2(x,-f*(126.+absf(x)*.69))
		var hue := MINT if x>0. else HOT
		if absf(x)<98. and at.y< -103.:continue
		if x<0.:
			shard(j,at,(11.+j%9)*size_k,j+f*5.,sin(PI*f))
		else:
			# seed leaves
			light(at,Vector2(21.,8.)*size_k,Color("bfff52"),sin(PI*f),j+f*5.)
		glint(at,17.*size_k,hue,sin(PI*f)*v)
	if sig.has("power"):
		motes(Vector2(202.,-286.),Vector2(174.,128.)*size_k,IVORY,vis,1.25,29)
		afterimage("power",HAND,MINT,p+Vector2(211.,0.))
func _chime() -> void:
	var k := smoothstep(.0,.211,ready_at("power"))
	for side in [-1.,1.]:
		var x: float=side
		var p := HEART+Vector2(x*(227.+8.*sin(48.*t)),17.-41.*progress)
		var tone := ICE if x>0. else ROSE
		var r := 84.*progress*size_k
		light(p,Vector2(226.,275.)*size_k,tone,.46*vis)
		icon("tuning",p,r,.04*sin(34.*t),vis)
		for i in range(3):
			var u := fposmod(t*1.44+i*.3333,1.)
			var wave := (1.-u if x<0. else u)*228.*size_k
			disc(self,bank.wave,p+Vector2(x*112.*u,-77.),Vector2(wave*.39,wave),.0,.0,sin(PI*u)*vis*.79,tone)
		glint(p-Vector2(0.,114.),75.*size_k,tone,k*vis,.14)
	if k>.0:
		streak(HEART+Vector2(97.,-113.),wall(.852,.392),18.*size_k,ICE,vis*.87)
		motes(HEART,Vector2(158.,107.),GOLD,k*vis)
func _spoils() -> void:
	var q := site+Vector2(14.,79.)
	var r := 141.*size_k*progress
	var lift := smoothstep(.0,.334,ready_at("forge"))
	icon("cache",q,r,.034,vis)
	for j in range(6):
		var u := smoothstep(.0,.487,t-.047*j)
		var pos := q+Vector2(144.*sin(j*2.41)*u,-132.*sin(u*PI)+81.*u)
		icon("goldbar",pos,(21.+j*2.)*size_k,-.17*j*u,vis*lift)
	light(q+Vector2.UP*56.,Vector2(182.,153.)*size_k,GOLD,vis*lift)
	if lift>.0:
		icon("swordfire",q+Vector2(0.,-154.*lift),47.*lift*size_k,.14,vis)
		sparks(q+Vector2.UP*61.,ready_at("forge"),GOLD,139.*size_k)
	var count := mini(4,int(sig.get("draw",0)))
	for j in range(count):
		var k := smoothstep(.0,.284,ready_at("draw")-.038*j)
		var side := (j-(count-1)*.5)
		var high := q+Vector2(side*178.*k,-154.*k)
		icon("prismcard",high,39.*size_k*k,.51*side,vis)

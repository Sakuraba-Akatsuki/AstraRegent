extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const COURT := """
 vec2 q=UV*.87+.056+gust*.024;
 float sun=gs(r*3.4);
 vec4 t0=texture(TEXTURE,q+vec2(.012*t,.0));
 vec3 wash=mix(vec3(.014,.033,.109),pigment,.231+.31*gas.g);
 col=wash+pigment*(gas.g*.11+.3*sun)+glitter(q,t)*.722;
 vec3 skyline=t0.rgb*mix(vec3(.66,.81,1.),pigment, .46);
 col=mix(col,skyline,t0.a*.793);
 float beams=pow(.5+.5*sin(a*17.+3.98*gas.g+.51*t),8.);
 col+=pigment*sun*(.19+.32*beams+.306*strike);
 alpha=.848-.393*cool;
"""
const MEADOW := """
 vec2 q=clamp(UV*.853+.092+gust*.027+vec2(-.064,.0)*t,vec2(.002),vec2(.998));
 vec3 sky=texture(TEXTURE,q).rgb;
 float horizon=uv.y+.047*sin(uv.x*9.5+.31*t)+.034*gas.r;
 float cloud=gs(r*4.);
 col=mix(sky,vec3(.137,.423,.274)+.176*gas.g,smoothstep(.42,.46,horizon));
 col+=vec3(.86,.64,.33)*(cloud+.31*gs((horizon-.429)*15.));
 col+=glitter(UV*.81+vec2(.12*t,.01),t);
 alpha=.82-.22*cool;
"""
var site := Vector2.ZERO
var unfold := .0
var ready_count := 0
var fade := 1.
func _build() -> void:
	match kind:
		"summon_forth": environment(MINT,COURT,bank.ruins)
		"charge": environment(IVORY,MEADOW,bank.daylight)
		"guards": environment(Color("699ddb"),COURT,bank.citadel)
		"hegemony": environment(Color("f73c4f"),COURT,bank.citadel)
func _tick() -> void:
	site=HAND+Vector2(136.,-154.)
	unfold=smoothstep(.0,.18,t)
	fade=1.-finish
	ready_count=clampi(int(sig.get("transform",0)),0,7)
	power=maxf(surge,beats("transform",.419))
	if kind=="hegemony": emitter(ht+Vector2.UP*210.)
	elif kind=="charge": emitter(wall(.137,.2))
	else: emitter(site)
func _distant() -> void:
	if kind=="charge":
		for j in range(4+tier*6):
			var f := fposmod(j*.619-t*.41,1.)
			var p := wall(f,.33+.087*sin(j*1.32))
			picture(rear,gradient,p,Vector2(119.,5.),.012,.85,IVORY)
	elif kind=="guards":
		var s := HEART+Vector2.UP*218.
		for j in range(-3,4):
			var p := s+Vector2(89.*j,17.*absf(j))
			picture(rear,gradient,p,Vector2(41.,307.),-.18,.71,ICE)
func _draw() -> void:
	if is_deferred or is_trigger:
		icon("wax",hero(),81.*size_k,.67*t,fade)
		afterimage("deferred",HAND,GOLD,hero(),.56)
		return
	match kind:
		"summon_forth": _call()
		"hegemony": _seal()
		"charge": _cavalry()
		"guards": _retinue()
func _call() -> void:
	var r := 189.*size_k*unfold
	var out := minf(ready_at("move"),ready_at("forge"))
	var given := sig.has("move") or sig.has("generate")
	var emerge := smoothstep(.0,.283,ready_at("forge")) if given else .0
	var back := smoothstep(.37,.98,out)
	disc(self,bank.portal,site,Vector2(r,r*.66),-1.58*t,-.346,fade)
	disc(self,bank.portal,site,Vector2(r*.77,r*.48),t*2.055,-.346,fade,ICE)
	motes(site,Vector2(212.,107.)*size_k,MINT,fade)
	var q := site.lerp(HAND+Vector2(103.,48.),back)
	if given:
		var h := 181.*size_k*emerge
		var extent := Vector2(.308*h,h)
		var tip := q+Vector2(41.*emerge,-76.*emerge)*(1.-back)
		picture(self,BLADE,tip,extent,.73-1.24*back,1.-back)
		glint(site,91.*size_k,GOLD,fade*emerge,.07)
	afterimage("move",HAND,MINT,site)
func _seal() -> void:
	var dt := maxf(.0,since)
	var lift := smoothstep(.121,.59,dt)
	var upper := 172.*(1.-smoothstep(.0,.164,t))+218.*lift
	var p := ht+Vector2.UP*(97.+upper)+Vector2(109.*lift,0.)
	var a := 1.-smoothstep(.34,.798,dt)
	icon("seal",p,127.*size_k,.169*(1.-unfold)+lift*.24,a)
	light(p,Vector2(117.,143.)*size_k,GOLD,.43*a)
	if since<0.:return
	disc(self,bank.wax,ft+Vector2.UP*23.,Vector2(216.,56.)*size_k,.0,.0,fade)
	glint(ht,114.*size_k,HOT,surge,.1)
	sparks(ht,dt,HOT,176.*size_k,-1.499,1.,31)
	if sig.has("power"):
		afterimage("power",HAND,GOLD,ht)
func _cavalry() -> void:
	var base := Vector2(-313.,-29.)
	light(base,Vector2(177.,54.)*size_k,GOLD,.71*fade)
	var n := maxi(1,ready_count)
	for j in range(ready_count-1,-1,-1):
		var u := clampf((ready_at("transform")-.038*j)/1.037,0.,1.)
		var size := (1.08-.092*minf(3.,j))*size_k*minf(1.,3.2/n)*smoothstep(.0,.115,u)
		if size<.035: continue
		var hop := u*21.2+j*1.38
		var floor_p := base+Vector2(565.*u-163.*size*j,-13.*j-21.*sin(u*PI))
		var p := floor_p+Vector2.UP*(57.+8.*cos(hop))*size
		var vis := smoothstep(.0,.097,u)*(1.-smoothstep(.76,1.,u))
		var saddle := p-Vector2(8.+3.*sin(hop),54.+4.*cos(hop-.63))*size
		light(floor_p,Vector2(116.,17.)*size,Color("2e123b"),.71*vis)
		light(p,Vector2(126.,59.)*size,IVORY,.52*vis)
		for k in range(4):
			_stride(p,floor_p,hop,k,size,vis)
		icon("captain",saddle,74.*size,.079*sin(hop),vis)
		icon("runner",p,97.*size,.072*cos(hop),vis)
		_gallop_dust(floor_p,vis,size,hop)
	crest(HAND,fade*.61,.74)
func _stride(p: Vector2,ground: Vector2,hop: float,k: int,s: float,vis: float) -> void:
	# Stagger the two hind legs and the two front legs separately. Keep the
	# foot on the ground through stance, then flex the joint on recovery.
	var fore := k%2==1
	var near := k>=2
	var phase := hop+(.0 if fore else 3.29)+(.0 if near else .94)
	var side := 1. if fore else -1.
	var x := (31. if fore else -34.)+(-5. if near else 6.)
	var lift := maxf(.0,-cos(phase)+.41)
	var socket := p+Vector2(x,2.)*s
	var hoof := ground+Vector2(x-32.*sin(phase)+7.*side,-3.-16.*lift)*s
	var knee := socket.lerp(hoof,.486)+Vector2(side*(6.+12.*lift),-3.)*s
	var limb := PackedVector2Array([socket,knee,hoof])
	draw_polyline(limb,Color(Color("4e2b32"),vis),maxf(1.,12.6*s),true)
	draw_polyline(limb,Color(Color("efac53") if near else Color("ab5a26"),vis),maxf(1.,8.2*s),true)
	draw_line(knee,hoof,Color(IVORY,vis*.75),maxf(1.,2.37*s),true)
	draw_line(hoof-Vector2(4.,0.)*s,hoof+Vector2(7.,2.)*s,Color(Color("352038"),vis),maxf(1.,7.3*s),true)
	if lift<.03:
		light(hoof,Vector2(33.,9.)*s,GOLD,.92*vis)
func _gallop_dust(p: Vector2,vis: float,s: float,phase: float) -> void:
	for i in range(5+tier*3):
		var d := fposmod(phase*.16+i*.611,1.)
		var pos := p+Vector2(-56.-103.*d,9.*cos(i*G)-29.*d)*s
		light(pos,Vector2(31.,8.)*s,IVORY,(1.-d)*vis)
func _retinue() -> void:
	var n := ready_count
	var glow := HAND+Vector2(82.,-117.)
	motes(glow,Vector2(151.,102.)*size_k,ICE,fade)
	for j in range(n):
		var u := clampf((ready_at("transform")-.03*j)/.979,.0,1.)
		var r := minf(1.,3.45/n)*size_k*smoothstep(.0,.144,u)
		var p := HAND+Vector2(119.+(j-.5*(n-1))*142.*r,-56.+9.*sin(u*8.+j))
		p.y+=smoothstep(.57,1.,u)*101.
		var alpha := fade*(1.-smoothstep(.716,1.,u))
		light(p,Vector2.ONE*207.*r,ICE,.7*alpha)
		icon("guard",p,111.*r,.0,alpha)
		icon("helmet",p+Vector2(0.,-66.*r),114.*r,.062*sin(u*9.),alpha)
		var at := p+Vector2(56.*r,(77.-52.*smoothstep(.124,.38,u))*r)
		icon("ward",at,72.*r,.643*sin(u*3.1),alpha)
		glint(at+Vector2(-16.,-17.)*r,29.*r,GOLD,alpha)

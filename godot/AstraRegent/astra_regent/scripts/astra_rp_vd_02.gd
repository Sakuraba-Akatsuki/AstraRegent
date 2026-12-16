extends "res://astra_regent/scripts/astra_rp_v4_01.gd"
const STAR := preload("res://astra_regent/scripts/astra_rp_v4_spirit.gd")
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const PLANE := """
 vec3 mist=texture(TEXTURE,clamp(UV*.71+.082+.033*gust+vec2(.009,.013)*t,vec2(.0),vec2(1.))).rgb;
 float outer=pow(.494+.471*cos(37.*a+3.397*mist.g+t*1.331),7.);
 float depth=gs(r*3.247);
 float dust=pow(.693*mist.g+.319*mist.b,1.74);
 float stream=gs((pos.y+.24*pos.x-.079*gas.r)*8.1);
 col=vec3(.026,.017,.074)+pigment*(.431*dust+.24*depth+.176*stream*mist.g);
 col+=glitter(UV*.864+.043,t)*.741;
 col+=vec3(1.,.646,.226)*depth*(outer*.243+.421*strike);
 alpha=.881-.31*cool;
"""
const TWIN := """
 vec3 v=texture(TEXTURE,UV*.815+.077+.027*gust+vec2(.012*t,.0)).rgb;
 vec3 c=mix(vec3(.036,.639,.882),vec3(.943,.251,.067),smoothstep(-.051,.05,pos.x+.018*gust.y));
 float bend=gs((abs(pos.x)-.175-.291*pos.y-.039*v.r)*23.);
 float d=gs((pos.y-.266*abs(pos.x)) * 7.12);
 col=vec3(.013,.018,.061)+glitter(UV*.87+.053,t);
 vec2 ell=vec2((abs(pos.x)-.181)*1.16,pos.y);
 float arc=length(ell);
 float face=gs((arc-.147-.012*gust.y)*91.);
 float flash=gs((arc-.137)*17.);
 float split=atan(ell.y,ell.x+.0001);
 float vein=pow(.504+.488*cos(split*11.+v.r*3.141+t*2.32),4.);
 col+=c*(.481*v.g*v.b+.217*gas.r+.226*d+.213*bend);
 col+=c*(1.284*face+.44*flash*(.471+vein));
 col+=vec3(.4,.3,.29)*face+.12*gs(arc*9.);
 col+=vec3(.343,.193,.45)*gs(r*4.72)*strike;
 alpha=.884-.31*cool;
"""
var familiar: Node2D
var treasure: Sprite2D
var choice: Array[Sprite2D]=[]
var elapsed := -1.
var closure := .0
var drawn: Array[float]=[]
var code := 0
func _build() -> void:
	match kind:
		"begone":environment(Color("975ce5"),PLANE,bank.iv_cirrus)
		"spoils_of_battle":
			environment(Color("f18f44"),PLANE,bank.iv_cirrus)
			treasure=POLISH.new()
			treasure.install(self)
		"decisions_decisions":
			environment(LAVENDER,TWIN,bank.iv_cirrus)
			for j in range(1 if is_deferred else 2):
				var leaf := POLISH.new()
				leaf.install(self)
				choice.append(leaf)
const LAVENDER := Color("caa3ff")
func _tick() -> void:
	small=is_deferred or is_trigger
	s=size_k
	open=smoothstep(.0,.206,t)
	fade=1.-finish
	power=maxf(beats("draw",.391),maxf(beats("forge",.473),beats("transform",.544)))
	match kind:
		"begone":
			hub=HAND+Vector2(145.,80.)
			emitter(hub+Vector2.UP*83.)
			elapsed=ready_at("transform")
			if elapsed>=.0:
				if not is_instance_valid(familiar):
					familiar=STAR.new()
					familiar.name="AstraD_Min_I"
					add_child(familiar)
					familiar.bind("pounce",tier)
					if OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":print("ASTRA_D actual MINION_STRIKE -> hand")
				var grow := smoothstep(.0,.223,elapsed)
				var recall := smoothstep(.394,.911,elapsed)
				var p := hub+Vector2(-41.*sin(4.718*elapsed),-173.*grow-17.*sin(6.*elapsed))*s
				var end := wall(.42,.809)
				var leaf := p.bezier_interpolate(p+Vector2(.0,-143.),end+Vector2(122.,-121.),end,recall)
				var angle := -.23*cos(6.51*elapsed)+.461*recall
				familiar.pose(leaf,angle,1.074*s*grow*(1.-.923*recall),elapsed,1.-recall,.0)
		"spoils_of_battle":
			hub=Vector2(281.,-178.)
			elapsed=ready_at("forge")
			closure=smoothstep(.0,.407,elapsed)
			emitter(hub+Vector2.UP*119.)
			var which := clampi(roundi(closure*9.),0,9)
			var at := hub+Vector2.UP*13.*sin(t*3.17)
			treasure.pose(bank["vd_warbooty%02d"%which],at,Vector2(212.,153.87)*s*open,.0,fade,1.373*t-.258,.938,power,GOLD)
			while drawn.size()<mini(int(sig.get("draw",0)),6):drawn.append(t)
		"decisions_decisions":
			hub=Vector2(0.,-389.) if not small else Vector2(-207.,-234.)
			emitter(hub)
			if small:
				code=int(sig.get("deferred",1))
				var which := (code-1)%2
				var k := smoothstep(.0,.134,t)*(1.-smoothstep(.419,.687,t))
				var p := hub+Vector2(-11.-27.*sin(PI*t),66.-138.*t)
				choice[0].pose(bank["vd_fate"+str(which)],p,Vector2(54.,79.221)*s*k,-.228+.293*t,k,t*2.14-.16,.88,1.,IVORY)
			else:
				for j in range(2):
					var turn := 2.*j-1.
					var a := hub+Vector2(turn*(81.+112.*open),9.+21.*cos(t*4.73+j*2.06))*s
					var w := (.856+.144*sin(t*3.28+.84))*open
					choice[j].pose(bank["vd_fate"+str(j)],a,Vector2(69.*w,101.*open)*s,turn*(.177+.037*sin(t*6.21)),fade,fposmod(1.91*t+j*.433,1.963)-.4,.92,power)
func _distant() -> void:
	if kind=="spoils_of_battle":
		for j in range(6+7*tier):
			var u := fposmod(.632*j+t*.69,1.)
			var p := hub+Vector2(211.*sin(G*j),-344.*u)
			picture(rear,gradient,p,Vector2(5.,19.),.08,sin(PI*u)*.733,GOLD)
func _draw() -> void:
	match kind:
		"begone":_summon()
		"spoils_of_battle":_gift()
		"decisions_decisions":_split()
func _summon() -> void:
	var r := 149.*s*open*(1.-smoothstep(.447,.819,elapsed))
	light(hub,Vector2(r*1.21,r*.57),OPAL,.79*fade)
	picture(self,bank.vd_threshold,hub,Vector2(r,r*.534),.0,fade)
	light(hub+Vector2.UP*.031*r,Vector2(r*.643,r*.231),LAVENDER,power)
	if elapsed<.0:return
	sparks(hub,elapsed,LAVENDER,124.*s,-1.591,.85,3,2.821)
	if elapsed>.372:
		var q := hub+Vector2(-36.,-175.)*s
		var end := wall(.42,.809)
		trail(q,q+Vector2(.0,-143.),end+Vector2(122.,-121.),end,(elapsed-.392)*1.956,GOLD,17.*s,fade_at(elapsed-.39,.618))
func _gift() -> void:
	if elapsed<.0:return
	var h := 312.*s*closure
	var q := hub+Vector2(0.,-53.-.349*h)
	var a := .121-.143*closure
	light(hub+Vector2.UP*30.*s,Vector2(162.,66.)*s,GOLD,power*.66)
	_blade(self,q,h,a,fade,.96,WHITE)
	glint(q+Vector2.UP*.474*h,41.*s,GOLD,fade*closure,.341)
	for j in range(drawn.size()):
		var u := smoothstep(.0,.329,t-drawn[j])
		var side := -1. if j%2==0 else 1.
		var pos := hub+Vector2(side*(102.+floorf(j/2.)*37.),-139.-floorf(j/2.)*71.)*u*s
		icon("prismcard",pos,32.*s*u,.33*side,fade*u)
		glint(pos+Vector2.UP*35.*u,23.*s,IVORY,fade*u)
	sparks(hub,elapsed-.116,GOLD,176.*s,-1.63,.86,7)
func _split() -> void:
	if small:
		var v := t/.67
		var fragment := hub+Vector2(-11.-27.*sin(PI*t),66.-138.*t)
		var burst := smoothstep(.0,.14,t)*(1.-smoothstep(.391,.66,t))
		motes(fragment,Vector2(85.,116.)*s,GOLD if code%2==0 else ICE,burst,.823,14)
		trail(hub,hub+Vector2(-61.,-148.),CROWN+Vector2(-76.,95.),HAND,v*1.266,ICE if code%2 else GOLD,14.*s,1.-smoothstep(.59,1.,v))
		glint(hub+Vector2(-27.,-64.),33.*s,IVORY,sin(PI*clampf(v,.0,1.)),.467)
		return
	for j in range(2):
		var side := 2.*j-1.
		var p := hub+Vector2(side*193.,.0)*s
		motes(p,Vector2(108.,132.)*s,ICE if j==0 else GOLD,fade*.861,side,18)
		var q := CROWN+Vector2(0.,-67.)
		trail(p,p+Vector2(0.,-134.),q+Vector2(26.*side,-122.),q,t*1.492,ICE if j==0 else GOLD,16.*s,fade)

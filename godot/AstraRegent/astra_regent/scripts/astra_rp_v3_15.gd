extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const HAZE := """
 vec2 q=UV*.87+.033+.028*gust+vec2(-.021,.026)*t;
 vec4 c=texture(TEXTURE,q);
 float h=gs(r*3.42);
 float shafts=pow(.52+.46*sin(59.*(pos.x+.357*pos.y)+4.*gas.r+.94*t),5.);
 col=vec3(.033,.029,.106)+gas.g*pigment*.173;
 col=mix(col,c.rgb,c.a*.73);
 col+=pigment*(.31*shafts+.44)*h;
 col+=glitter(q,t)*vec3(.85,1.,.62)*.91;
 alpha=(.411+.46*h)*(.91-.42*cool);
"""
const BATH := """
 vec2 q=vec2(fract(.27+UV.x*4.+gust.x*.072),fract(UV.y-.19*t));
 vec4 water=texture(TEXTURE,q);
 float glimmer=pow(.5+.48*sin(47.*(uv.y+.046*gas.g)+4.*t),8.);
 col=vec3(.034,.092,.196)+gas.g*vec3(.071,.284,.339);
 col+=vec3(.033,.431,.783)*gs(r*2.772)*water.a;
 col+=glitter(UV*.84+.071,t)+.11*glimmer;
 alpha=.677-.38*cool;
"""
var p := Vector2.ZERO
var grow := 0.
var fade := 0.
var w := .0
func _build() -> void:
	match kind:
		"alignment":environment(MINT)
		"glimmer":environment(Color("bdff83"),HAZE,bank.shelves)
		"gather_light":environment(GOLD,HAZE,bank.bower)
		"patter":environment(ICE,BATH,bank.falls)
func _tick() -> void:
	p=hero()
	if kind=="alignment":p=wall(.324,.22)
	if kind=="patter":p=HAND+Vector2(104.,58.)
	grow=smoothstep(.0,.161,t)
	fade=1.-finish
	w=grow*size_k
	emitter(p)
	power=maxf(beats("energy",.381),beats("stars",.48))
func _draw() -> void:
	match kind:
		"alignment":_order()
		"glimmer":_lights()
		"gather_light":_garden()
		"patter":_foam()
func _order() -> void:
	var dt := ready_at("energy")
	var join := smoothstep(.0,.361,dt)
	icon("astrolabe",p,141.*w,.7*t,fade)
	var prev := p
	for j in range(-1,2):
		var x := j*172.*w
		var q := p+Vector2(x,-74.*cos(3.*j)*(1.-join))
		light(q,Vector2.ONE*89.*w,MINT,fade)
		if j!=0:icon("ocean",q,(32.+j*5.)*w,j*.62+t,fade)
		else:icon("sunstone",q,62.*w,t*1.74,fade)
		glint(q-Vector2(13.,16.),34.*w,IVORY,.84*fade)
		if j>-1:streak(prev,q,16.*w,IVORY,join*fade)
		prev=q
	afterimage("energy",HAND,MINT,p,.61)
func _lights() -> void:
	var pages := p+Vector2(0.,107.)
	var n := mini(6,int(sig.get("draw",0)))
	var release := smoothstep(.0,.423,ready_at("move"))
	icon("ledger",pages,121.*w,-.311,fade)
	light(pages,Vector2(141.,61.)*w,MINT,.69*fade)
	for j in range(n):
		var k := smoothstep(.0,.219,ready_at("draw")-.034*j)
		var q := pages+Vector2((j-.5*(n-1))*77.,-131.-38.*sin(9.*t+j))*k
		if j==0:q=q.lerp(pages,release)
		var span := (44.+9.*sin(t*9.3+j))*size_k*k
		var flap := .654+.346*cos(37.*t+j*G)
		picture(self,bank.firefly,q,Vector2(span*flap,span*.91),.217*sin(t*5.+j),fade)
		light(q+Vector2(0.,span*.25),Vector2.ONE*span*1.72,tint,fade*.73)
		glint(q+Vector2(.0,span*.77),21.*k,IVORY,fade,.16)
	motes(p,Vector2(129.,99.)*w,MINT,fade,1.396,17)
func _garden() -> void:
	var k := smoothstep(.0,.213,ready_at("block"))
	var q := p+Vector2(13.,-54.+18.*cos(6.417*t))
	var rot := -.157*sin(7.162*t)
	icon("lamp",q,83.*w,rot,fade)
	light(q,Vector2.ONE*214.*w,GOLD,.91*k)
	glint(q,51.*w,IVORY,fade,.21)
	for j in range(7):
		var f := j/6.
		var a := -1.27+f*2.61+.26*t
		var at := HAND+Vector2.from_angle(a)*Vector2(195.,154.)*w
		var r := (21.+14.*sin(f*PI))*k*w
		icon("rose",at,r,j+t*1.56,fade)
		if j%2:glint(at-Vector2(6.,19.),18.*w,GOLD,fade)
	afterimage("stars",HAND,GOLD,q,.548)
func _foam() -> void:
	var block := smoothstep(.0,.217,ready_at("block"))
	var n := mini(12,3+int(sig.get("block",0)))
	picture(self,CAUSTIC,Vector2(p.x,-31.),Vector2(178.,43.)*w,.0,fade)
	icon("bloom",p,113.*w,.0,fade)
	for j in range(n):
		var f := fposmod(.793*t+.61*j,1.)
		var radius := (17.+24.*absf(cos(7.26*j)))*w*block
		var q := p+Vector2((72.+f*96.)*sin(7.41*j+t),-231.*f)
		icon("orb",q,radius,.0,sin(PI*f))
		glint(q-Vector2(.43,.54)*radius,11.*w,WHITE,sin(f*PI))
	if sig.has("power"):glint(p+Vector2.UP*24.,54.*w,GOLD,fade)

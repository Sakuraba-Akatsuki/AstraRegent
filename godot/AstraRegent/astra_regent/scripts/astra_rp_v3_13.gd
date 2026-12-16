extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const ATOM := """
 vec2 q=turn(t*.67)*pos;
 float orbit=gs((length(vec2(q.x,2.67*q.y))-.286)*36.);
 vec3 tint=vec3(.016,.043,.186)+vec3(.116,.271,.42)*gas.r*gas.b;
 col=tint+glitter(UV*.923+.042,t)+vec3(.061,.366,.61)*gs(r*3.9);
 col+=vec3(.62,.81,1.)*(.21*orbit+.38*strike*gs(r*6.));
 float plasma=pow(.5+.49*sin(a*17.+2.7*gas.r+t*3.),8.);
 col+=vec3(.13,.421,.817)*plasma*gs((r-.174)*9.);
 alpha=.862-.33*cool;
"""
const DOT := """
 float shrink=smoothstep(.14,1.031,t);
 vec2 field=(UV-.5)*(.69+.23*shrink)+.5;
 float band=gs((pos.y+.58*pos.x)*16.);
 col=vec3(.008,.012,.038)+vec3(.054,.062,.113)*gas.r*gas.g;
 col+=vec3(.332,.386,.514)*glitter(field,t);
 col+=vec3(.236,.39,.61)*band*(.17+.31*gas.r);
 col+=vec3(.021,.389,.84)*gs(r*6.34)*(.18+1.-shrink);
 col+=vec3(.981,.663,.318)*gs((pos.y+.62*pos.x-.093)*31.)*.192*shrink*gas.g;
 alpha=.998-.067*cool;
"""
const BOOKS := """
 vec4 scene=texture(TEXTURE,UV*.84+.079);
 col=scene.rgb*1.37+vec3(.136,.027,.017)*gas.g;
 float beam=pow(.5+.49*sin(116.*(pos.x-pos.y*.41)+gas.b*3.),6.);
 col+=vec3(.34,.187,.027)*gs(r*2.76)*(.93+.411*strike+beam);
 col+=glitter(UV*.83+vec2(.0,.051*t),t)*vec3(.967,.556,.168);
 alpha=.891-.441*cool;
"""
var center := Vector2.ZERO
var quick := false
var scale_amt := .0
var open := .0
var fade := 1.
var tick := .0
func _build() -> void:
	match kind:
		"neutron_aegis":environment(ICE,ATOM)
		"pale_blue_dot":environment(BLUE,DOT)
		"royalties":environment(GOLD,BOOKS,bank.shelves)
func _tick() -> void:
	quick=is_trigger or is_deferred
	scale_amt=size_k*(.49 if quick else 1.)
	tick=t*(1.76 if quick else 1.)
	open=smoothstep(.0,.194,tick)
	fade=1.-finish
	power=maxf(beats("power",.483),beats("trigger",.423))
	center=wall(.348,.256)
	if kind=="royalties":center=hero()
	if quick:center=Vector2(-143.,-181.) if kind=="neutron_aegis" else HAND+Vector2(97.,-59.)
	emitter(center)
func _draw() -> void:
	match kind:
		"neutron_aegis": _atom()
		"pale_blue_dot": _earth()
		"royalties": _decree()
func _atom() -> void:
	var w := (1.-.28*power)*scale_amt
	var radius := 157.*w*open
	var surge1 := 1.-smoothstep(.81,1.26,tick)
	icon("magnetar",center,radius*1.541,tick*.79,surge1,ICE)
	light(center,Vector2.ONE*radius,ICE,.93)
	for j in range(3):
		var f := smoothstep(.0,.43,tick-.049*j)
		var r := (257.-94.*f+14.*j)*scale_amt
		var rot := .971*j+.393*tick
		var height := .28+.139*sin(2.71*tick+1.04*j)
		disc(self,bank.plates,center,Vector2(r,r*height),tick*(1.84+.23*j)*(-1. if j%2 else 1.),rot,f*fade)
	glint(center,87.*scale_amt,WHITE,fade,tick*.21)
	for j in range(2+tier*2):
		var a := 2.49*j+floorf(tick*11.)*.158
		var pt := center+Vector2.from_angle(a)*94.*scale_amt
		var light_k := pow(maxf(0.,cos(17.*t+2.841*j)),4.)
		picture(self,bank.bolt,pt,Vector2(69.,91.)*scale_amt,a-1.57,light_k*fade,Color("749cff"))
func _earth() -> void:
	var u := smoothstep(.104,1.14,tick)
	var p := center+Vector2(0.,-51.+58.*u)*scale_amt
	var r := (99.-93.*u)*scale_amt
	if not quick:
		var k := 169.*scale_amt*(.77+.23*open)
		picture(self,bank.window,center+Vector2.DOWN*27.,Vector2(k,k*1.164),.0,fade)
	light(p,Vector2.ONE*(r*2.14+47.),ICE,.77)
	icon("ocean",p,r,-tick*.23,open)
	glint(p,(14.+13.*u)*scale_amt,ICE,u,.371)
	if quick:
		afterimage("trigger",HAND,ICE,p,.517)
	else:
		for j in range(21):
			var f := fposmod(j*.713-.48*tick,1.)
			var v := Vector2.from_angle(j*G)
			var q := p+v*Vector2(92.,123.)*f*scale_amt
			light(q,Vector2(21.-19.*u,2.33),IVORY,sin(PI*f)*.61,v.angle())
func _decree() -> void:
	# Never presume an amount of gold was actually received after combat.
	var k := open*scale_amt
	var q := center+Vector2(7.,37.)
	var stamp := smoothstep(.0,.48,ready_at("power"))
	if not quick:
		icon("ledger",q,178.*k,-.11,fade)
		for i in range(7):
			var p := q+Vector2((i%4-1.5)*58.,104.+26.*(i/4))
			icon("goldbar",p,47.*k,.084*sin(jitter(i)),fade)
	var coin := q+Vector2(63.,-223.+178.*stamp)
	var turn := sin(tick*6.58)
	picture(self,bank.coin,coin,Vector2(73.*k*(.85+.15*turn),72.*k),.11+tick*.41,fade)
	glint(coin+Vector2(-34.,-33.)*k,47.*scale_amt,IVORY,fade,.04)
	motes(coin,Vector2(168.,102.)*k,GOLD,fade,.47,19)
	if not quick:
		sparks(coin,ready_at("power")-.304,GOLD,131.*scale_amt,-1.441,1.,6)
func jitter(i: int) -> float:
	return .526*t+float(i)*G

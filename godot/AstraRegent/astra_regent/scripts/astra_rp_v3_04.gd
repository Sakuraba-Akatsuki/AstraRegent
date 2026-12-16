extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const SUN := preload("res://astra_regent/vfx/rp_v2_sun.png")
const ICEWORLD := preload("res://astra_regent/vfx/stellar_world.png")
const SKYLIGHT := """
 vec2 field=UV*.873+.056+.038*gust+vec2(.032*t,-.011*t);
 vec3 c=texture(TEXTURE,field).rgb;
 float sun=gs(r*4.36);
 float shafts=pow(.51+.47*cos(38.*a+.69*gas.r+.31*t),5.);
 vec3 dye=mix(vec3(.04,.066,.213),pigment,gas.r*.35+.13);
 col=dye+pigment*sun*(.76+.39*shafts);
 col+=c.g*vec3(.21,.096,.134)*c.b;
 col+=glitter(field,t)*.51;
 col+=vec3(.619,.367,.089)*gs((pos.y-.062*gas.g)*18.)*strike;
 float prism=sin(10.*(uv.x+uv.y*.56)-2.4*t);
 col+=.161*vec3(1.,.77,.321)*pow(max(.001,prism),9.)*gas.b;
 alpha=.675-.22*cool;
"""
const ENTRY := """
 float ray=gs(pos.x*11.);
 vec3 c=texture(TEXTURE,UV*.89+.06+gust*.036+vec2(.0,-.021*t)).gbr;
 float banks=pow(c.g*.516+c.r*.618,1.8);
 vec3 smoke=vec3(.08,.037,.06)+vec3(.37,.121,.064)*banks;
 col=smoke+vec3(.71,.263,.117)*ray*(.43+.79*strike)+glitter(UV*.928+.02,t)*.48;
 float h=gs(length(pos*vec2(1.,2.33))*4.);
 col+=vec3(.97,.496,.13)*h*(.63+strike);
 alpha=.86-.34*cool;
"""
const SPECTRAL := """
 vec2 k=UV*.89+.043+vec2(.019*t,-.014*t)+.036*gust;
 vec3 c=texture(TEXTURE,k).rgb;
 vec2 v=(uv-vec2(.51,1.32))*vec2(aspect,1.);
 float d=length(v);
 float m=1.16+.064*sin(2.4*t);
 float q=gs((d-m)*13.);
 vec3 prism=.5+.5*cos(37.*(d-m)+vec3(.0,1.89,3.93));
 col=vec3(.029,.071,.187)+vec3(.212,.246,.46)*c.b*c.g;
 col+=prism*q*(.53+.21*strike)+glitter(UV*.9+.05,t);
 float rays=gs((pos.x+.71*pos.y)*5.);
 float band=pow(.53+.44*cos(79.*(pos.x+.73*pos.y)+gust.g*4.3),6.);
 col+=vec3(.239,.541,.82)*rays*(.27+.68*band);
 col+=vec3(.55,.61,.925)*gs(r*7.);
 alpha=.769-.329*cool;
"""
const ROAD := """
 vec2 k=UV*.84+.069+vec2(-.082*t,.0);
 float band=uv.y-.362+.049*sin(uv.x*8.46-t);
 vec3 silk=texture(TEXTURE,k+gust*.041).rgb;
 vec3 z=mix(vec3(.977,.18,.081),vec3(.093,.673,1.),smoothstep(.34,.89,uv.x));
 float skyline=pow(.5+.49*sin((band+.011*gust.r)*237.+t*6.),17.);
 col=vec3(.019,.018,.079)+silk.g*silk.r*z*.73;
 col+=z*(.186+.34*skyline)*gs(band*6.)+.51*glitter(k,t);
 col+=vec3(.54,.32,.35)*strike*gs(r*3.4);
 alpha=.78-.29*cool;
"""
var source := Vector2.ZERO
var point := Vector2.ZERO
var age := .0
var strength := 0.
func _build() -> void:
	match kind:
		"solar_strike": environment(tint,SKYLIGHT)
		"shining_strike": environment(tint,SPECTRAL)
		"bombardment": environment(HOT,ENTRY)
		"collision_course": environment(ICE,ROAD)
func _tick() -> void:
	source=wall(.273,.228)
	point=wall(clampf(pole.x,.67,.811),.227)
	age=maxf(0.,since)
	strength=1.-finish
	if kind in ["solar_strike","shining_strike"]: emitter(source)
	elif kind=="collision_course": emitter(ht+Vector2.UP*84.)
	else: emitter(point)
func _distant() -> void:
	match kind:
		"solar_strike":
			var r := 81.*size_k*(1.+.11*surge)
			picture(rear,bank.flare,source,Vector2.ONE*r*2.8,t*.26,.83)
			picture(rear,SUN,source,Vector2.ONE*r,-t*.33,.95)
		"shining_strike":
			for j in range(3):
				var q := source+Vector2((j-1)*132.,39.*absf(j-1.))
				picture(rear,gradient,q,Vector2(101.,344.),.451, .54+.33*surge,ICE)
		"bombardment":
			disc(rear,bank.array,point,Vector2(248.,116.)*size_k,t*.633+.44*surge,-.081,strength)
			picture(rear,gradient,point,Vector2(196.,133.),.0,.81,HOT)
		"collision_course":
			for j in range(12):
				var h := fposmod(j*.618+t*.31,1.)
				var q := wall(h,.191+.21*sin(j*G))
				picture(rear,gradient,q,Vector2(121.,3.+j%4),-.023,.91*sin(h*PI),ICE if j%2 else HOT)
func _draw() -> void:
	match kind:
		"solar_strike": _solar()
		"shining_strike": _light()
		"bombardment": _column()
		"collision_course": _drive()
func _solar() -> void:
	var p := HAND+Vector2(104.,-83.)
	var a := 1.-smoothstep(.071,.47,age)
	icon("sunblade",p,102.*size_k,.24-.41*smoothstep(.0,.31,t),a)
	if tier==0: icon("flare",p,133.*size_k,t*.8,a)
	if since<.0:return
	var f := smoothstep(.0,.45,age)
	var v := (ht-HAND).normalized()
	var q := ht+Vector2(-53.+91.*f,-67.+53.*f)
	picture(self,bank.solararc,q,Vector2(243.,118.)*size_k,-.75+.52*f,a)
	picture(self,bank.solararc,q+Vector2(-11.,-12.),Vector2(193.,75.)*size_k,-.84+.51*f,.79*a)
	light(ht,Vector2.ONE*157.*size_k,HOT,a*.83)
	light(ft+Vector2.UP*23.,Vector2(192.,36.)*size_k,GOLD,a*.68)
	streak(HAND,ht,33.,GOLD,surge)
	glint(ht,92.*size_k,IVORY,surge,-.83)
	sparks(ht,age,GOLD,195.*size_k,-1.03)
	afterimage("stars",HAND,GOLD,ht)
func _light() -> void:
	var a := 1.-smoothstep(.123,.61,age)
	var dir := HAND.direction_to(ht)
	var u := smoothstep(.0,.15,t)
	var q := HAND.lerp(ht,.81*u)+Vector2.UP*(96.*sin(PI*u))
	if since>=0.:
		q=ht-dir*107.+Vector2(-92.*smoothstep(.09,.47,age),-98.*sin(age*4.71))
	var flip := cos(t*9.)
	var w := 64.*size_k
	light(q,Vector2.ONE*154.*size_k,ICE,.76*a)
	picture(self,bank.prismcard,q,Vector2(w*flip,w*1.54),-.48+.88*t,a)
	glint(q,46.*size_k,IVORY,a,.54)
	if since<0.:return
	var center := ht+dir*8.
	for j in [-1.,.0,1.]:
		var angle := float(j)*.26-.22+age*.617
		flash_ray(center-Vector2(53.,0.),center+Vector2.from_angle(angle)*262.,WHITE,164.*size_k,a,bank.prismbeam)
		streak(q,center,16.,ICE,a)
	crest(center,surge)
	sparks(center,age,ICE,169.*size_k,-.34,.97,1,2.33)
	afterimage("stars",HAND,ICE,center)
func _column() -> void:
	var a := 1.-smoothstep(.26,.659,age)
	if tier==0: icon("array",point,91.*size_k,-t,a)
	glint(point,84.*size_k,GOLD,.96*strength,.12)
	glint(HAND,43.*size_k,HOT,a,-.16)
	if since<0.:return
	var q := ft+Vector2.UP*32.
	var dir := q-point
	picture(self,bank.column,(q+point)*.5,Vector2((77.+59.*a)*size_k,dir.length()*.54),dir.angle()-PI*.5,a)
	streak(point,q,61.*size_k,GOLD,a)
	var reach := (104.+122.*smoothstep(.0,.25,age))*size_k
	picture(self,bank.rift,q,Vector2(reach,reach*.211),.0,strength)
	glint(ht,106.*size_k,IVORY,a,.19)
	for j in range(9+7*tier):
		var u := clampf(age/(.35+.044*(j%10)),0.,1.)
		var p := q+Vector2((j%2*2-1)*u*(57.+18.*(j%8)),-(113.+34.*(j%9))*sin(PI*u))*size_k
		shard(j,p,13.*size_k,j+age*8.,1.-u*u)
	sparks(ht,age,GOLD,268.*size_k)
func _drive() -> void:
	var d := smoothstep(.0,.152,t)
	var a := 1.-smoothstep(.26,.578,age)
	var go := smoothstep(.0,.31,age)
	var car := HAND.lerp(ht-Vector2(173.,80.),d)+Vector2(.0,-93.*sin(PI*d))
	if since>=0.:
		car=ht+Vector2(-171.-43.*go,-75.-117.*sin(PI*.68*go))
	var blue := ht+Vector2(284.-204.*d+61.*go,-137.+58.*d-78.*sin(PI*go))
	var tilt := -.132+.213*d-.58*go
	var r := 171.*size_k
	picture(self,bank.dust,car-Vector2(117.,-26.),Vector2(229.,91.)*size_k,tilt,.61*a)
	streak(car-Vector2(217.,-24.),car,41.,HOT,.93*a)
	streak(car+Vector2(126.,29.),ht,41.,IVORY,surge*.88)
	icon("roadster",car,r,tilt,a)
	for x in [-.606,.418]:
		var wh := car+(Vector2(float(x),.246)*r).rotated(tilt)
		icon("wheel",wh,40.*size_k,t*17.,a)
	glint(car+Vector2(141.,14.).rotated(tilt)*size_k,51.*size_k,IVORY,a)
	streak(blue,blue+Vector2(156.,-32.),71.,ICE,a)
	picture(self,ICEWORLD,blue,Vector2.ONE*94.*size_k,-1.62*t,a)
	if since<0.:return
	glint(ht,148.*size_k,ICE,surge,.011)
	light(ft+Vector2.UP*24.,Vector2(248.,36.)*size_k,ICE,.74*a)
	sparks(ht,age,HOT,229.*size_k,-1.62,1.,2,3.61)
	sparks(ht,age,ICE,164.*size_k,-1.34,1.,4,3.22)
	afterimage("generate",HAND,ICE,ht)

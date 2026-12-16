extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const REFRACT := """
 vec2 ray=turn(-.144+.056*sin(t*1.347))*pos;
 vec3 cumulus=texture(TEXTURE,UV*.847+.056+gust*.023+vec2(t*-.009,.016*t)).rgb;
 float d=dot(cumulus,vec3(.446,.367,.287));
 float veil=pow(.61*d+.47*gas.r,1.914);
 float bend=atan(ray.x,ray.y+.0002);
 float sector=12.*bend+.191*t;
 float prism=.467+.448*cos(2.*sector+.54*gas.g);
 float ridge=pow(.532+.463*cos(sector),12.);
 vec3 colorBands=.51+.46*cos(vec3(.214,2.19,4.087)+sector*.495+1.159*r);
 float shell=gs((r-.186-.002*d)*153.);
 float nimbus=gs((r-.201)*12.);
 float edge=gs((r-.293-.021*gust.x)*67.);
 float l=gs(r*2.427);
 float shaft=pow(prism,2.081)*(.51+veil);
 col=mix(vec3(.027,.093,.231),vec3(.029,.261,.381),.47+gust.x*.63);
 col+=vec3(.124,.398,.533)*(veil+.451*gas.r);
 col+=mix(vec3(1.,.632,.19),vec3(.993,.736,.481),.74*shaft)*l*(.264+.743*ridge+.627*shaft+.58*strike);
 col+=vec3(1.,.937,.592)*shell*.58+colorBands*(nimbus*.237+.457*edge)+vec3(.97,.72,.334)*nimbus*.248;
 col+=glitter(UV,t)*.934;
 alpha=(.777+.166*l)*(1.-.468*cool);
"""
const TRANSIT := """
 vec2 e=turn(.117)*pos;
 vec2 warp=turn(.021*t-.26*gs(r*2.703))*pos;
 vec2 q=clamp(vec2(.491)+warp*.538+.021*gust,vec2(.0),vec2(1.));
 vec3 dust=texture(TEXTURE,q).rgb;
 float thick=dust.r*.49+dust.g*.46+dust.b*.251;
 float shelf=gs((e.y+.074*gust.x+.144*thick-.096)*5.01);
 float lane=gs((e.y+.078*gust.x-.041)*23.);
 float rim=gs((length(vec2(e.x,e.y*3.41))-.319)*84.);
 float cone=gs((e.x-.061*e.y)*20.);
 col=vec3(.019,.009,.073)+vec3(.044,.162,.238)*gas.b;
 col+=mix(vec3(.084,.432,.71),vec3(.487,.092,.813),smoothstep(-.16,.27,e.y+.193*gust.y))*pow(thick,1.382)*(.21+1.48*shelf);
 col+=vec3(.107,.68,.765)*lane*(.12+thick*.927)+vec3(.72,.843,1.)*glitter(q,t)*1.36;
 col+=vec3(.027,.61,.776)*(rim*.456+cone*.482*strike);
 col+=vec3(.286,.975,.812)*gs(r*4.81)*(.5+strike*.68);
 alpha=.893-.473*cool;
"""
const HUES := [Color("ffb55f"),Color("6afddd"),Color("b6bbff")]
var frame: Sprite2D
var hub := Vector2.ZERO
var scale_prop := .0
var fade := 1.
var compact := false
var align_age := -1.
var focus := .0
var turning := .0
var objects: Array[Vector2]=[]
var radii: Array[float]=[]
func _build() -> void:
	compact=is_trigger or is_deferred
	environment(GOLD if kind=="glow" else MINT,REFRACT if kind=="glow" else TRANSIT,bank.iv_cirrus)
	frame=POLISH.new()
	frame.install(self)
func _tick() -> void:
	fade=1.-finish
	scale_prop=smoothstep(.0,.238 if not compact else .141,t)*size_k
	if compact:
		scale_prop*=.482
		hub=Vector2(-202.,-225.)
	elif kind=="glow":hub=wall(.348,.245)
	else:
		hub=wall(.361,.204)
		scale_prop*=.916
	hub+=Vector2(.0,7.6*sin(3.72*t))*scale_prop
	emitter(hub)
	if kind=="glow":
		power=maxf(beats("stars",.469),maxf(beats("draw",.623),beats("deferred",.51)))
		turning=-.518*(1.-smoothstep(.0,.427,t))+.189*t
		var w := 181.*scale_prop*(1.+.121*power)
		frame.pose(bank.vd_iris,hub,Vector2(w*(1.-.249*(1.-smoothstep(.0,.411,t))),w),turning,fade,t*1.573-.246,.863,power,IVORY)
	else:
		align_age=ready_at("energy")
		focus=smoothstep(.032,.516,align_age)
		power=beats("energy",.661)
		frame.pose(bank.vd_orbit,hub+Vector2.DOWN*101.*scale_prop,Vector2(245.,136.715)*scale_prop,-.15*(1.-focus),fade,t*1.486-.14,.841,power,MINT)
		objects.clear()
		radii.clear()
		for j in range(3):
			var spin := j*2.073+t*(1.87+j*.781)-1.21
			var x := (149.+21.*j)*cos(spin)
			var y := -12.+(83.-7.*j)*sin(spin)
			var start := Vector2(x,y).rotated(.237-.387*j)
			var end := Vector2((j-1)*139.,-38.-(1-j)*13.)
			var loc := hub+start.lerp(end,focus)*scale_prop
			var rad: float=[46.,67.,52.][j]*scale_prop*lerpf(.872+.197*sin(spin),1.,focus)
			objects.append(loc)
			radii.append(rad)
func _distant() -> void:
	if kind!="glow":return
	for j in range(6):
		var a := .342+j*1.047+turning
		var n := Vector2.from_angle(a)
		var u := fposmod(t*.973+.743*j,1.)
		var p := hub+n*(142.+153.*u)*scale_prop
		picture(rear,gradient,p,Vector2(74.+36.*u,5.+u*5.),a,.74*fade*sin(PI*u),IVORY)
func _draw() -> void:
	if kind=="glow":_daybreak()
	else:_transit()
func _daybreak() -> void:
	var r := 181.*scale_prop
	var w := (.192+.149*power)*r
	var intensity := (.78+.176*cos(t*8.576))*fade
	light(hub,Vector2.ONE*r*.676,Color("ffe49d"),.623*intensity)
	glint(hub,w,IVORY,intensity,turning-.318)
	light(hub,Vector2(r*1.39,11.*scale_prop),Color("f9ffbe"),.571*fade,-.128)
	for j in range(6):
		var a := TAU*j/6.+turning-PI*.5
		var p := hub+Vector2.from_angle(a)*r*.818
		var f := .526+.467*sin(j*2.573+t*8.84)
		glint(p,13.6*scale_prop,ICE if j%2 else GOLD,fade*f,a+.184)
	motes(hub,Vector2.ONE*r*1.08,IVORY,fade*.812,-.459,17)
	if compact:
		afterimage("deferred",HAND,GOLD,hub,.546)
		return
	afterimage("stars",CROWN,GOLD,hub,.681)
	afterimage("draw",wall(.483,.813),ICE,hub,.794)
	if ready_at("stars")>=.0:sparks(hub,ready_at("stars")-.163,IVORY,r*1.173,-1.35,.76,1,6.221)
func _transit() -> void:
	if objects.size()!=3:return
	light(hub+Vector2.DOWN*101.*scale_prop,Vector2(168.,47.)*scale_prop,MINT,fade*.561)
	for j in range(3):
		var p := objects[j]
		var c: Color=HUES[j]
		var r := radii[j]
		light(p,Vector2.ONE*1.719*r,c,.641*fade)
		var socket := hub+Vector2((j-1)*139.,103.)*scale_prop
		streak(socket,p,8.*scale_prop,c,.72*fade*focus)
		glint(socket,21.*scale_prop,c,fade*focus,.413)
	if focus>.022:
		streak(objects[0]-Vector2(91.,-7.),objects[2]+Vector2(91.,-7.),17.*scale_prop,IVORY,fade*focus)
	var order := [0,1,2]
	order.sort_custom(func(i:int,j:int)->bool:return objects[i].y<objects[j].y)
	for j in order:
		var p: Vector2=objects[j]
		var r: float=radii[j]
		var c: Color=HUES[j]
		icon(["vd_jasper","vd_agate","vd_onyx"][j],p,r,.317*t*(1.-.537*j),fade)
		light(p+Vector2(.47,.099)*r,Vector2(.418,.51)*r,c,fade*.613)
		glint(p+Vector2(-.396,-.562)*r,.327*r,IVORY,fade*focus,.279)
	if align_age>.321:
		var v := align_age-.321
		var amount := clampi(int(sig.get("energy",0)),0,5)
		for j in range(amount):
			var side := 1. if j%2==0 else -1.
			var q := objects[1]+Vector2(side*23.,-9.)
			var u := (v-.038*j)*1.656
			if u<.0 or u>=1.14:continue
			trail(q,q+Vector2(197.*side,-96.),HAND+Vector2(182.*side,111.),HAND,u,MINT if j%2 else GOLD,17.*scale_prop,fade*(1.-smoothstep(.78,1.14,u)))
		motes(objects[1],Vector2(167.,103.)*scale_prop,MINT,fade,1.26,21)

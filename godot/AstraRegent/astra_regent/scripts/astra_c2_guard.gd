extends "res://astra_regent/scripts/astra_cp_base.gd"
const PREVIOUS := preload("res://astra_regent/scripts/astra_cp_armament.gd")
const FIRE := preload("res://astra_regent/scripts/astra_rp_v5b_forge_fire.gd")
const CHARGE := """
 vec2 q=uv*.912+vec2(.024,.057)+.023*gust;
 vec2 p=turn(-.36)*pos;
 vec3 galaxy=texture(TEXTURE,clamp(q,vec2(.0),vec2(1.))).rgb;
 float fork=abs(p.y)-.441*abs(p.x);
 col=vec3(.011,.031,.089)+galaxy*.57+glitter(uv,t);
 col+=vec3(.052,.38,.8)*gs(fork*17.)*gs(r*2.7)*strike;
 col+=vec3(.178,.48,.94)*haze(r,7.)*(1.+strike);
 alpha=.851*smoothstep(.0,.165,t)*(1.-.66*cool);
"""
var sword_play := false
var grip := Vector2.ZERO
var contact := Vector2.ZERO
var point := Vector2.ZERO
var ore := Vector2.ZERO
var k := .0
var swing := .0
var counter := .0
var alive := .0
var moved := .0
var link := false
var shine: Sprite2D
var curtain := Vector2.ZERO
var lit := .0
var _moon_shell := false

func _build() -> void:
	sword_play=kind=="parry"
	if sword_play:
		environment(ICE,CHARGE,bank.v5_galaxy)
		shine=field("Anneal",FIRE.MARK,false,BLADE)
		shine.material.set_shader_parameter("grain",bank.v5_turbine)
		shine.material.set_shader_parameter("curl",FLOW)
	else:
		environment(MINT,PREVIOUS.AURORA,bank.v5_brine,bank.v5_geoid)

func _tick() -> void:
	k=ready_at("power" if sword_play else "block")
	alive=smoothstep(.0,.143,t)*(1.-finish)
	counter=1.-smoothstep(.047,.38,k) if k>=.0 else .0
	if sword_play:
		power=counter
		link=blade_anchor()
		shine.hide()
		grip=HAND+Vector2(29.,61.)
		var length := 403.*lerpf(.78,1.,size_k)
		swing=smoothstep(.133,.527,t)
		moved=smoothstep(.0,.447,k)
		var axis := lerpf(.136,-1.018,swing)-.314*moved+.428*smoothstep(.37,.889,k)
		point=grip+length*Vector2.from_angle(axis)
		contact=grip+Vector2.from_angle(-1.018)*length*.72
		var fall := minf(1.,pow(t/.523,1.65))
		ore=contact+Vector2(488.,-266.)*(1.-fall)
		if k>=.0:
			ore=contact+Vector2(441.,-317.)*moved+Vector2(0.,83.*moved*moved)
			if link:
				shine.show()
				shine.transform=_blade_xf
				shine.modulate.a=sin(PI*smoothstep(.171,.828,k))
				shine.material.set_shader_parameter("state",Vector4(.97-smoothstep(.123,.746,k),t,.0,.0))
		emitter(contact)
	else:
		# Rear panels stay on the battle back pass. The near half alone
		# gets a lower glancing reflection on the taller, seated HD rig.
		var rig := _caster_layer().get_node_or_null("AstraMoonlight") as Node2D
		_moon_shell=is_instance_valid(rig) and rig.visible
		curtain=Vector2(15.,-41.)
		lit=smoothstep(.0,.36,k)
		power=sin(PI*smoothstep(.0,.881,k))
		emitter(CROWN)
func _distant() -> void:
	if sword_play:
		picture(rear,gradient,contact,Vector2(438.,48.)*size_k,-.27,.685*counter,IVORY)
	else:
		_tiers(rear,false)
		picture(rear,CAUSTIC,curtain,Vector2(339.,69.)*size_k,.0,alive,ICE)
func _draw() -> void:
	if sword_play:_parry()
	else:_tiers(self,true)
func _parry() -> void:
	var before := k<.0
	var dir := Vector2(1.,-.55) if before else Vector2(-1.,.72)
	var a := alive*(1.-smoothstep(.17,.438,k))
	streak(ore,ore+dir*189.*size_k,31.*size_k,COPPER,a)
	shard(6,ore,(38.-17.*moved)*size_k,4.7*t,a,Color("ffc797"))
	light(ore,Vector2.ONE*73.*size_k,COPPER,a*.87)
	var length := grip.distance_to(point)
	var head := (point-grip).angle()
	var sweep := sin(PI*swing)
	var prev := point
	for j in range(1,19):
		var ratio := float(j)/18.
		var p := grip+Vector2.from_angle(head+ratio*(.092+sweep*.832+.49*counter))*length
		streak(prev,p,21.*size_k,ICE,alive*(1.-ratio)*(.24+.64*sweep+.31*counter))
		prev=p
	var span := length*.654
	var hit := grip.lerp(point,.41)
	var alpha := alive*(1.-smoothstep(.289,.879,k))
	# Orient the actual blade art with its point on the sweep.
	picture(self,BLADE,hit,Vector2(span*BLADE.get_width()/BLADE.get_height(),span),head+PI*.5,alpha,WHITE)
	streak(grip.lerp(point,.28),point,18.*size_k,ICE,alpha*.44)
	glint(point,(17.+28.*sweep)*size_k,ICE,alpha,head)
	if before:return
	quench(contact,k,SUN,132.*size_k)
	sparks(contact,k,IVORY,202.*size_k,-.56,alive,7,2.63)
	for j in range(2+tier):
		var f := smoothstep(.0,.639,k-.037*j)
		var end := contact+Vector2(202.+31.*j,-357.+45.*j)
		trail(contact,contact+Vector2(86.+j*48.,-126.),end+Vector2(-68.,29.),end,1.31*f,ICE if j%2 else SUN,18.*size_k,alive)
	if link:afterimage("power",_blade_tip,ICE,contact,.774)

# All panels live on one open vaulted surface. Its back half is rendered in
# the rear canvas. The camera sees the foot of the near half and open centre.
func _shell(theta: float,elev: float) -> Vector2:
	var r := (302.-141.*elev*elev)*size_k
	var z := sin(theta)
	var f := 1./(1.-.186*z)
	return curtain+Vector2((cos(theta)*r+44.*elev)*f,72.*z*size_k-(393.+37.*cos(theta))*size_k*elev*(.939+.061*f))
func _tiers(layer: Node2D,near: bool) -> void:
	if k<.0 or alive<.01:return
	var segments := 14 if tier>0 else 10
	var span := TAU/segments
	for j in range(segments):
		var a := (float(j)+.5)*span
		if (sin(a)>.0)!=near:continue
		var front := cos(a)
		var left := a-span*.484
		var right := a+span*.484
		var raised := smoothstep(.0,.407,k-.088*(1.-front))
		var arrival := sin(PI*raised)
		var cascade := clampf(1.17*finish+.21*sin(a*2.),.0,.981)*finish
		var rad := raised*(1.-cascade*.421)
		if rad<.017:continue
		var cover := (.12+.88*smoothstep(.23,.99,absf(front))) if near else .83
		if near and _moon_shell:
			cover=.56+.44*smoothstep(.24,.95,absf(front))
		var strength := alive*cover*raised
		var foot := _shell(a,.0)
		var top := _shell(a,rad)
		picture(layer,gradient,foot,Vector2(74.,22.)*size_k,.0,strength*.57,MINT)
		picture(layer,gradient,foot.lerp(top,.55),Vector2(25.,foot.distance_to(top)*.69),.14,strength*(.144+.34*arrival),ICE)
		if near and _moon_shell:
			# The rim is continuous. Its near arc crosses the lower robe;
			# the upper seams fade in the clear window over the face.
			var sheen := exp(-pow((k-.29-.15*front)/.17,2.0))
			var band := strength*(.48+.50*sheen)
			for m in range(3):
				var p0 := _shell(a-span*.5+span*float(m)/3.,.135*rad)
				var p1 := _shell(a-span*.5+span*float(m+1)/3.,.135*rad)
				layer.draw_line(p0,p1,Color(MINT,band*.39),8.1*size_k,true)
				layer.draw_line(p0,p1,Color(IVORY,band),2.1*size_k,true)
		for b in range(4):
			var f := b*.25
			var v := rad*(f+.005)
			var w := rad*(f+.247)
			var flash := exp(-pow((k-.173-.133*b+.082*front)/.148,2.))
			var tint := MINT.lerp(ICE,.31+.27*sin(2.*a+t*2.84))
			var c := _shell(left,v)
			var d := _shell(right,v)
			var e := _shell(right,w)
			var g := _shell(left,w)
			var face := PackedVector2Array([c,d,e,g])
			var uv := PackedVector2Array([Vector2(.321,.764),Vector2(.753,.714),Vector2(.744,.19),Vector2(.223,.217)])
			if near and _moon_shell:
				var clear_face := (1.-smoothstep(.04,.44,absf(front)))*smoothstep(.20,.51,rad*(f+.13))
				strength=alive*cover*raised*(1.-.64*clear_face)
			var opacity := strength*(.247+.43*flash+.146*absf(front))
			# Split into triangles even at grazing incidence, where the rim
			# changes winding as it expands past the camera.
			for tri in [[0,1,2],[2,3,0]]:
				var p0 := face[tri[0]]
				var p1 := face[tri[1]]
				var p2 := face[tri[2]]
				if absf((p1-p0).cross(p2-p0))<.13:continue
				layer.draw_polygon(PackedVector2Array([p0,p1,p2]),PackedColorArray([Color(tint,opacity)]),PackedVector2Array([uv[tri[0]],uv[tri[1]],uv[tri[2]]]),PRISM)
			layer.draw_line(c,g,Color(tint,strength*(.25+.585*flash)),1.6,true)
			var sweep := exp(-pow((k-.56-.076*b-.202*front)/.166,2.))
			if sweep>.013:
				var start := c.lerp(d,.25)
				picture(layer,gradient,start.lerp(g.lerp(e,.7),.52),Vector2(8.,86.)*size_k,(g-c).angle()+PI*.5,sweep*strength,IVORY)
				layer.draw_line(start,g.lerp(e,.7),Color(IVORY,strength*sweep*.72),1.58,true)
			if flash>.03:layer.draw_line(g,e,Color(IVORY,.88*strength*flash),2.06,true)
			if b==3:
				var peak := top+Vector2(23.,-54.)*size_k*(.43+.57*arrival)
				layer.draw_colored_polygon(PackedVector2Array([g,e,peak]),Color(ICE,strength*.39))
				layer.draw_line(g,peak,Color(IVORY,.74*strength),1.93,true)
				picture(layer,gradient,peak,Vector2.ONE*(36.+43.*flash)*size_k,.0,strength*(.22+.54*flash),IVORY)
		if front>.14:
			var u := smoothstep(.213,.842,k-.047*(j%5))
			var p := _shell(a,.21+.67*u)
			picture(layer,gradient,p,Vector2(38.,114.)*size_k,-.126,1.32*strength*sin(PI*u),MINT)
			if near and tier>0:sparks(p,k-.319-.041*(j%5),ICE,96.,-.621,strength,7,2.45)

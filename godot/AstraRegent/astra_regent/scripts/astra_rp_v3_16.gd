extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const ICY := """
 vec4 rock=texture(TEXTURE,UV*.87+.039);
 vec3 abyss=vec3(.021,.026,.119)+gas.g*gas.r*vec3(.153,.351,.443);
 col=mix(abyss,rock.rgb*vec3(.31,.51,.734),rock.a*.73);
 col+=glitter(UV*.891+.014,t)+vec3(.097,.372,.497)*gs(r*3.)*strike;
 float ray=gs((pos.y+.484*pos.x+.21)*44.);
 col+=vec3(.962,.471,.11)*ray*gs((uv.x-.83+t)*4.);
 alpha=.732-.38*cool;
"""
const SALON := """
 vec4 windows=texture(TEXTURE,UV*.84+.031);
 vec3 cloth=vec3(.031,.073,.039)+vec3(.083,.387,.247)*gas.b;
 col=mix(cloth,windows.rgb*.69,windows.a*smoothstep(.26,.571,abs(uv.x-.31)));
 col+=glitter(UV*.866+.047,t)*vec3(1.,.76,.23);
 col+=vec3(.83,.416,.062)*gs(r*3.27);
 alpha=.762-.38*cool;
"""
var p := Vector2.ZERO
var size := 0.
var fade := 0.
func _build() -> void:
	match kind:
		"cosmic_indifference": environment(ICE,ICY,bank.ruins)
		"prophesize": environment(Color("a684ed"))
		"royal_gamble": environment(GOLD,SALON,bank.shelves)
func _tick() -> void:
	p=hero()
	if kind=="cosmic_indifference":p=HEART
	if kind=="royal_gamble":p=HAND+Vector2(158.,69.)
	size=size_k*smoothstep(.0,.143,t)
	fade=1.-finish
	power=maxf(beats("block",.41),beats("stars",.497))
	emitter(p)
func _distant() -> void:
	if kind=="cosmic_indifference":
		for i in range(4+2*tier):
			var u := fposmod(i*.615+t*.971,1.)
			var q := wall(fposmod(.117*i+.142,.91)+.21*(1.-u),.019+.521*u)
			picture(rear,bank.debris,q,Vector2(131.,28.)*size_k,2.51,sin(PI*u)*.83)
func _draw() -> void:
	match kind:
		"cosmic_indifference": _globe()
		"prophesize": _oracle()
		"royal_gamble": _fortune()
func _globe() -> void:
	var k := smoothstep(.0,.163,ready_at("block"))
	var r := (205.+28.*power)*size
	picture(self,bank.orb,p,Vector2(r,r*.839),-.27*t,k*.89)
	for i in range(5):
		var loc := p+Vector2.from_angle(i*1.141+3.41)*Vector2(r*.93,r*.791)
		glint(loc,57.*size,ICE,k*fade,.52)
	light(Vector2(0.,-23.),Vector2(216.,47.)*size,ICE,fade*.72)
	if sig.has("move"):afterimage("move",HAND,tint,p+Vector2(117.,0.),.612)
func _oracle() -> void:
	var q := p+Vector2(0.,32.)
	var r := 122.*size
	var tilt := -.241+.13*sin(3.71*t)
	icon("fan",q,218.*size,tilt,fade)
	light(q,Vector2.ONE*r*1.78,tint,.79)
	icon("ocean",q,r*.823,.68*t,.74*fade,Color("cba3fd"))
	icon("orb",q,r,tilt,.93)
	icon("stand",q+Vector2.DOWN*103.*size,118.*size,.0,fade)
	for j in range(mini(8,int(sig.get("draw",0)))):
		var phi := j*.74+t*2.11
		var at := q+(Vector2.from_angle(phi)*Vector2(138.,39.)).rotated(-.32)*size
		var angle := cos(phi)*.32
		icon("prismcard",at,21.*size,angle,.95*fade)
		glint(at+Vector2.UP*21.*size,16.*size,IVORY,fade)
	glint(q+Vector2(-39.,-58.)*size,59.*size,IVORY,fade,-.138)
func _fortune() -> void:
	var settle := smoothstep(.053,.556,ready_at("stars"))
	var k := 1.-settle
	var height := 137.+143.*sin(PI*clampf(t/.566,0.,1.))
	var at := p+Vector2(19.*sin(6.*t),-height+81.*settle)
	var spin := Basis.from_euler(Vector3(-.26+5.27*k,-.37+7.181*k,-.16+2.762*k))
	var radius := 79.*size
	light(at,Vector2.ONE*radius*2.54,GOLD,.69)
	if radius<3.:return
	var normals := [Vector3.BACK,Vector3.RIGHT,Vector3.UP,Vector3.FORWARD,Vector3.LEFT,Vector3.DOWN]
	for j in range(6):
		var normal: Vector3=normals[j]
		var world := spin*normal
		# Cull faces against the virtual eye before projecting. A visible face
		# has a finite area even when the die is briefly close to edge-on.
		if world.z<.219:continue
		var axis := Vector3.RIGHT if absf(normal.z)>.5 else Vector3.BACK
		var bottom := normal.cross(axis)
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for side in [Vector2(0.,0.),Vector2(1.,0.),Vector2(1.,1.),Vector2(0.,1.)]:
			var unit: Vector2=side
			var v := spin*(normal+axis*(unit.x*2.-1.)+bottom*(unit.y*2.-1.))
			points.append(at+Vector2(v.x,v.y)*radius*5./(5.-v.z))
			uv.append((Vector2(j%3,floorf(j/3.))+unit*.99+Vector2.ONE*.005)/Vector2(3.,2.))
		var shade := .793+.26*world.dot(Vector3(-.441,-.587,.68))
		draw_polygon(points,PackedColorArray([Color(shade,shade,shade,.98)]),uv,bank.dice)
	if sig.has("stars"):
		var total := mini(int(sig.stars),10)
		for i in range(total):
			var u := clampf((ready_at("stars")-i*.021)*1.71,.0,1.)
			var to := Vector2(117.*sin(i*G),-121.*absf(cos(i*G)))*sin(PI*u)
			glint(at.lerp(HAND,u)+to,(21.+i%8)*size_k,IVORY,sin(u*PI),t)
		light(p+Vector2.DOWN*62.,Vector2(147.,24.)*size,GOLD,settle)
		glint(at+Vector2(53.,-61.)*size,58.*size,GOLD,settle,.221)

extends RefCounted
# Stateless drawing only. Emblems share the ordering of catalog/rounds.json[1:].
# A badge is a real power, while a trigger is a single observed power event.
const ATLAS := preload("res://astra_regent/vfx/rp_emblems.png")
const DUST := preload("res://astra_regent/vfx/rp_v2_pillars.png")
const CELL := preload("res://astra_regent/vfx/rp_v2_glass.png")
const INDEX := {
	"neutron_aegis":8, "parry":17, "sword_sage":20, "furnace":21, "hammer_time":23,
	"monarchs_gaze":44, "genesis":45, "pillar_of_creation":46, "arsenal":47,
	"the_sealed_throne":48, "tyranny":49, "monologue":50, "child_of_the_stars":52,
	"reflect":54, "spectrum_shift":58, "pale_blue_dot":63, "royalties":68, "plot":72
}
const PALM := Vector2(66.,-189.)
const CENTER := Vector2(0.,-176.)
const GOLD := Color("ffcc78")
const WHITE := Color("fff9e8")
const ICE := Color("99efff")
const NAVY := Color("0b112b")

static func _star(n: Node2D, p: Vector2, radius: float, c: Color, alpha: float) -> void:
	if radius<.42 or alpha<.01:
		return
	var x := Vector2.RIGHT*radius
	var y := Vector2.UP*radius*1.22
	var a := (x+y)*.14
	var b := (x-y)*.14
	n.draw_circle(p,radius*.75,Color(c,.21*alpha))
	n.draw_colored_polygon(PackedVector2Array([p+x,p+a,p+y,p-b,p-x,p-a,p-y,p+b]),Color(c,alpha))
	n.draw_circle(p,radius*.19,Color(WHITE,alpha))

static func _ring(n: Node2D, p: Vector2, r: Vector2, spin: float, col: Color, alpha: float, w: float=1.85) -> void:
	if minf(r.x,r.y)<.35 or alpha<.01:
		return
	var line := PackedVector2Array()
	for i in range(41):
		line.append(p+(Vector2.from_angle(float(i)*TAU/40.)*r).rotated(spin))
	n.draw_polyline(line,Color(col,alpha),w,true)

static func _seal(n: Node2D, id: String, p: Vector2, r: float, alpha: float) -> void:
	var index: int=INDEX[id]
	var cell := Vector2((index%9)*160.,floorf(index/9.)*160.)
	n.draw_texture_rect_region(ATLAS,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),Rect2(cell,Vector2.ONE*160.),Color(1.,1.,1.,alpha))

static func badge(node: Node2D, id: String, clock: float, ink: Color) -> void:
	if not INDEX.has(id):
		return
	var idx: int=INDEX[id]
	var angle := float(idx)*2.39996+clock*.68
	var pulse := .5+.5*sin(angle*2.6)
	node.draw_circle(Vector2.ZERO,16.8,Color(NAVY,.86))
	node.draw_arc(Vector2.ZERO,15.9,angle,angle+TAU,36,Color(ink,.38),1.25,true)
	node.draw_arc(Vector2.ZERO,15.9,angle-.87,angle,14,Color(GOLD,.74),1.7,true)
	_seal(node,id,Vector2.ZERO,15.2+.6*pulse,.95)
	_star(node,Vector2.from_angle(angle)*15.,1.6+.6*pulse,WHITE,.84)

static func trigger(node: Node2D, id: String, t: float, amount: int, ink: Color) -> void:
	if t<0. or t>=.78 or amount<=0 or not INDEX.has(id):
		return
	var u := clampf(t/.78,0.,1.)
	var a := smoothstep(0.,.055,t)*(1.-smoothstep(.36,.78,t))
	var s := 1.-pow(1.-u,3.)
	var beat := sin(PI*u)
	var mass := 1.+.05*minf(6.,float(amount-1))
	var p := PALM+Vector2(61.,-24.)
	var light := ink.lerp(WHITE,.48)
	match id:
		"neutron_aegis":
			var radius := 69.-34.*s
			for j in range(3):
				_ring(node,p,Vector2(radius+7.*j,radius*.39),u*1.7+j*PI/3.,ICE,a,2.3)
			node.draw_circle(p,17.*mass,Color(ink,.48*a))
			_star(node,p,19.*mass,WHITE,a)
		"parry":
			for k in range(2):
				var side := 2.*k-1.
				var axis := Vector2.from_angle(-PI*.5+side*(.23+.68*s))
				node.draw_line(p-axis*49.,p+axis*79.,Color(ink,.24*a),9.,true)
				node.draw_line(p-axis*49.,p+axis*79.,Color(WHITE,a),2.6,true)
			_seal(node,id,p,28.*s,a)
		"sword_sage":
			for j in range(3):
				var q := p+Vector2((j-1)*56.*(1.-s),32.*(1.-s))
				var axis := Vector2.from_angle(-1.37+.43*(j-1)*(1.-s))
				var w := axis.orthogonal()*5.
				node.draw_colored_polygon(PackedVector2Array([q+axis*98.,q+w,q-axis*42.,q-w]),Color(light,a*.78))
				_star(node,q+axis*93.,9.,WHITE,a)
		"furnace":
			p=Vector2(2.,-42.)
			_ring(node,p,Vector2(106.,17.)*mass,.0,GOLD,a,3.3)
			for j in range(19):
				var k := fposmod(.61*j+u,1.)
				var q := p+Vector2(88.*cos(j*2.41)+8.*sin(k*7.),-72.*k)
				node.draw_line(q,q+Vector2(3.,9.),Color(GOLD.lerp(ink,k),a*sin(PI*k)),2.3,true)
		"hammer_time":
			for j in range(3):
				var age := clampf(u-j*.12,0.,1.)
				_ring(node,p,Vector2(137.,41.)*age,-.16,GOLD,a*sin(PI*age))
			_seal(node,id,p+Vector2.UP*33.*(1.-s),34.,a)
			_star(node,p,23.*beat,light,a)
		"monarchs_gaze":
			p=Vector2(0.,-367.)
			var open := 28.*beat
			_ring(node,p,Vector2(77.,open),0.,GOLD,a,2.7)
			node.draw_circle(p,open*.74,Color(ink,a*.72))
			_ring(node,p,Vector2(4.+beat*3.,open*.71),0.,WHITE,a,2.5)
			_star(node,p+Vector2(10.,-8.),8.,GOLD,a)
		"genesis":
			p=PALM+Vector2(72.,-53.)
			for k in range(2):
				var side := 2.*k-1.
				for j in range(19):
					var r := (j+1)*3.4*(1.-.4*s)
					var pos := p+Vector2.from_angle(u*4.3+j*.183)*Vector2(1.,.61)*r*side
					node.draw_circle(pos,3.-j*.09,Color(ink.lerp(GOLD,j/20.),a))
			_star(node,p,26.*s,WHITE,a)
		"pillar_of_creation":
			# Miniature after-image of the nursery. No sky on a passive.
			# The stock block badge and the card-generation effect appear to
			# the right. Enter from above the opposite wing and stay off her face.
			p=Vector2(-168.,-214.)
			var flank := Vector2(-84.,-157.)
			var blend := smoothstep(.09,.71,u)
			for j in range(3):
				var h := (157.-27.*j)*(.6+.4*s)*(1.-.75*blend)
				var tip := p+Vector2((j-1.)*63.*(1.-blend),-h+17.*j)
				node.draw_texture_rect_region(DUST,Rect2(tip-Vector2(.32*h,0.),Vector2(.61*h,h)),Rect2(j*480.,0.,480.,864.),Color(WHITE,a*(1.-blend)))
				var x := (tip+Vector2(.08*h,.12*h)).lerp(flank,blend)
				var radius := 25.*mass*beat
				node.draw_texture_rect(CELL,Rect2(x-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,Color(WHITE,a*blend))
				_star(node,x,(13.+12.*beat)*mass,Color("ffedaa"),a)
			_star(node,flank,39.*beat,WHITE,a*blend)
		"arsenal":
			for k in range(2):
				var side := 2.*k-1.
				var q := CENTER+Vector2(side*(110.+57.*beat),0.)
				node.draw_line(q+Vector2.UP*69.,q+Vector2.DOWN*69.,Color(ink,.83*a),3.,true)
				for j in range(3):
					var slot := q+Vector2(0.,(j-1)*39.)
					node.draw_line(slot,slot+Vector2(side*36.,-10.),Color(GOLD,a),2.,true)
					_star(node,slot,11.,WHITE,a*smoothstep(.04*j,.18+.04*j,u))
		"the_sealed_throne":
			p=Vector2(6.,-342.)
			for k in range(2):
				var side := 2.*k-1.
				for j in range(6):
					var pos := p+Vector2((17.*j+51.*s)*side,j*7.+u*u*85.)
					_ring(node,pos,Vector2(11.,4.5),side*(.31+u+.8*(j%2)),ink,a)
			_star(node,p-Vector2.DOWN*46.*s,22.*beat,GOLD,a)
		"tyranny":
			for j in range(3):
				var frac := fposmod(u+j/3.,1.)
				var q := p+Vector2.from_angle(frac*4.+j*2.)*(1.-frac)*68.
				var sz := Vector2(22.,33.)*(1.-frac)
				node.draw_rect(Rect2(q-sz*.5,sz),Color(ink,a*sin(PI*frac)))
			node.draw_circle(p,18.*beat,Color(NAVY,.94*a))
			_ring(node,p,Vector2(44.,14.)*beat,-.58,light,a)
		"monologue":
			p=PALM+Vector2(57.,-62.)
			for j in range(17):
				var q := p+Vector2(j*7.,0.)
				var edge := Vector2.UP*(3.+24.*absf(sin(18.*u+j*.74))*beat)*mass
				node.draw_line(q-edge,q+edge,Color(GOLD.lerp(ink,j/17.),a),2.65,true)
			_ring(node,p+Vector2(56.,0.),Vector2(83.,40.)*s,0.,GOLD,a*.45)
		"child_of_the_stars":
			var last := p
			for j in range(7):
				var q := p+Vector2.from_angle(j*TAU/6.+s*2.)*61.*beat
				node.draw_line(last,q,Color(ink,.7*a),1.6,true)
				node.draw_line(p,q,Color(ICE,.45*a),1.2,true)
				_star(node,q,7.,WHITE,a)
				last=q
			_star(node,p,26.*mass,GOLD,a)
		"reflect":
			_ring(node,p,Vector2(24.,90.)*beat,.15,ICE,a,2.6)
			for j in range(3):
				var r := clampf(u-.11*j,0.,1.)
				_ring(node,p+Vector2(92.,-8.)*r,Vector2(16.,77.)*r,.15,ink,a*sin(PI*r))
		"spectrum_shift":
			node.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*38.,p+Vector2(32.,23.),p+Vector2(-32.,23.)]),Color(ICE,.53*a))
			node.draw_line(PALM,p,Color(WHITE,a),4.,true)
			for j in range(7):
				var q := p+Vector2(118.*s,(j-3)*17.*beat)
				node.draw_line(p,q,Color.from_hsv(j*.122,.6,1.,a),3.,true)
			_star(node,p+Vector2(118.*s,0.),24.*s,WHITE,a*s)
		"pale_blue_dot":
			p=Vector2(-93.,-346.)
			var r := (1.-s)*57.+14.
			_ring(node,p,Vector2.ONE*r,0.,ICE,.63*a)
			node.draw_circle(p,9.*beat,Color(ICE,a))
			_star(node,p,17.*beat,WHITE,a)
		"royalties":
			# A power flash alone is not evidence of a particular gold payout.
			_seal(node,id,p,31.*s,a)
			_ring(node,p,Vector2(63.,28.)*s,-.13,GOLD,.88*a)
			_star(node,p+Vector2(-16.,-19.),16.*beat,WHITE,a)
		"plot":
			# No inferred seat count or claims about another player's cards.
			_ring(node,p,Vector2(78.,31.)*beat,0.,ink,a,2.45)
			_seal(node,id,p,26.,a)
			_star(node,p+Vector2(60.*beat,12.*beat),12.,GOLD,a)

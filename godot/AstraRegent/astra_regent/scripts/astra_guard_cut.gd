extends Node2D
# Short starter-card effects in the actor's local space. The shield has its
# own envelope so playing an attack immediately after block preserves both.
const PALM := Vector2(71, -181)
const SILVER := Color("dfeaff")
const PEARL := Color("fffbe6")
const GOLD := Color("ffcb65")
const LILAC := Color("bbadff")
const FROST := Color("95f6ff")
const LAPIS := Color("2f62db")
const NIGHT := Color("23346b")
const TRACE_COLOR := Color("4ecbe0")
const CUT_TIME := 0.395
const GUARD_TIME := 0.67

class Contact:
	var p: Vector2
	var age := 0.0
	var side := 1.0
	var power := 1.0
	var level := 1

var _glow_tex: GradientTexture2D
var _contacts: Array[Contact] = []
var _guard := GUARD_TIME
var _guard_level := 1
var _guard_compact := false
var _cut := CUT_TIME
var _cut_level := 1
var _cut_compact := false
var _cut_done := false
var _aim := Vector2.ZERO
var _handed := -1.0
var _trace := OS.get_environment("ASTRA_PREVIEW_TRACE") == "1"

func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, .12, .31, .66, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.73), Color(1,1,1,.31), Color(1,1,1,.06), Color(1,1,1,0)])
	_glow_tex = GradientTexture2D.new()
	_glow_tex.width = 80
	_glow_tex.height = 80
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(.5,.5)
	_glow_tex.fill_to = Vector2(1,.5)
	_glow_tex.gradient = ramp
	clear_fx()

func clear_fx() -> void:
	_contacts.clear()
	_guard = GUARD_TIME
	_cut = CUT_TIME
	_cut_done = true
	set_process(false)
	hide()

func begin_cast(card_id: String, aim: Vector2, tier: int, compat: bool) -> void:
	match card_id:
		"strike_regent":
			_cut_level = clampi(tier,0,2)
			_cut = 0.0
			_cut_done = false
			_cut_compact = compat
			_aim = aim
			_handed *= -1.0
			if compat:
				_contacts.clear()
		"defend_regent":
			_guard_level = clampi(tier,0,2)
			_guard_compact = compat
			# A quick second block renews the same shell, not another luminous layer.
			_guard = .085 if _guard > .08 and _guard < .43 else 0.0
		_:
			return
	if _trace:
		print("ASTRA_R5 starter ", card_id, " tier=",tier," compat=",compat)
	show()
	set_process(true)
	queue_redraw()

func hit(at: Vector2, step: int, primary: bool, tier: int) -> void:
	if _cut_compact:
		return
	_cut_done = true
	# Resolve duplicate notifications without suppressing distinct enemy targets.
	for i in range(_contacts.size()-1,-1,-1):
		if _contacts[i].p.distance_squared_to(at) < 16.0:
			_contacts.remove_at(i)
			break
	var impact := Contact.new()
	impact.p = at
	impact.side = _handed if step % 2 == 1 else -_handed
	impact.power = 1.0 if primary else .66
	impact.level = clampi(tier,0,2)
	if _contacts.size() >= 6:
		_contacts.pop_front()
	_contacts.append(impact)
	if _trace:
		print("ASTRA_R5 star cut step=",step," primary=",primary," at=",at)
	show()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_guard = minf(GUARD_TIME,_guard+delta)
	_cut = minf(CUT_TIME,_cut+delta)
	for i in range(_contacts.size()-1,-1,-1):
		_contacts[i].age += delta
		if _contacts[i].age >= CUT_TIME:
			_contacts.remove_at(i)
	if _contacts.is_empty() and _guard >= GUARD_TIME and _cut >= CUT_TIME:
		clear_fx()
		return
	queue_redraw()

func _draw() -> void:
	if _guard < GUARD_TIME:
		_draw_guard()
	if _cut < CUT_TIME:
		_draw_flight()
	for impact in _contacts:
		_draw_contact(impact)

func _bloom(p: Vector2, r: Vector2, c: Color, a: float) -> void:
	if a > .005:
		draw_texture_rect(_glow_tex,Rect2(p-r,r*2.0),false,Color(c,minf(a,1.0)))

func _star(p: Vector2, r: float, a: float, angle: float, c: Color) -> void:
	if r < 1.8 or a < .009:
		return
	var x := Vector2.from_angle(angle)*r
	var y := x.orthogonal()*.72
	var s := (x+y)*.186
	var f := (x-y)*.186
	draw_colored_polygon(PackedVector2Array([p+x,p+s,p+y,p-f,p-x,p-s,p-y,p+f]),Color(c,a))
	draw_circle(p,r*.12,Color(PEARL,a))

# An edge-on crescent with an indigo spine, a broad mirror-polished bevel and
# a white leading edge. Each segment has two parallel, nonzero-width ends.
func _crescent(center: Vector2, rotation_angle: float, reach: float, thickness: float, tint: Color, a: float) -> void:
	if reach < 12.0 or thickness < 1.75 or a < .012:
		return
	var outline := PackedVector2Array()
	var facets := PackedVector2Array()
	var back := PackedVector2Array()
	for j in range(17):
		var u := j/8.0-1.0
		var lead := Vector2((.30-.68*u*u)*reach,reach*u)
		var w := thickness*(.06+.94*(1.0-u*u))
		outline.append(center+lead.rotated(rotation_angle))
		facets.append(center+(lead-Vector2(.32*w,0)).rotated(rotation_angle))
		back.append(center+(lead-Vector2(w,0)).rotated(rotation_angle))
	for j in range(16):
		var k := j+1
		var luma := .26+.38*(1.0-absf(j/8.0-1.0))
		var rim := Color(tint,luma*a)
		var shade := Color(NIGHT,.28*a)
		draw_polygon(PackedVector2Array([facets[j],facets[k],back[k],back[j]]),PackedColorArray([rim,rim,shade,shade]))
		var frost := Color(tint,.76*a)
		var edge := Color(PEARL,.99*a)
		draw_polygon(PackedVector2Array([outline[j],outline[k],facets[k],facets[j]]),PackedColorArray([edge,edge,frost,frost]))
	draw_polyline(outline,Color(tint,.22*a),8.0,true)
	draw_polyline(outline,Color(Color.WHITE,a),2.8,true)
	draw_polyline(back,Color(tint,.56*a),1.6,true)

func _draw_flight() -> void:
	var t := _cut
	var strength := .67+.15*_cut_level
	var local := strength*(1.0-smoothstep(.035,.24,t))
	_bloom(PALM,Vector2(54,37),LILAC,.52*local)
	_star(PALM,18.0,local,2.4*t,PEARL)
	if _cut_compact:
		_crescent(PALM+Vector2(51+80*t,-6),-.33*_handed,63,21,SILVER,local)
		return
	if _cut_done:
		return
	# Sweep below the central card, keeping the last stretch for hit().
	var phase := clampf(t/.168,0,1)
	var frac := 1.0-pow(1.0-phase,1.33)
	var knee := Vector2((_aim.x+PALM.x)*.49,-40.0)
	var end := _aim.lerp(PALM,.11)
	var p := PALM.lerp(knee,frac).lerp(knee.lerp(end,frac),frac)
	var tangent := (knee-PALM).lerp(end-knee,frac).normalized()
	var angle := tangent.angle()+_handed*(.54-.82*phase)
	var a := (1.0-smoothstep(.15,.28,t))*strength
	var blade_size := 53.0+40.0*phase
	_bloom(p,Vector2(69,67),FROST,a*.32)
	_crescent(p,angle,blade_size,30.0+9.0*phase,FROST,a)
	for j in range(2+_cut_level):
		var above := _handed*(-.88+.56*j)
		var h := p + Vector2(-blade_size*.38,blade_size*above).rotated(angle)
		var length_px := minf(235.0,frac*(254.0-30.0*j))
		if length_px > 3:
			var tail := h-tangent*length_px
			draw_polyline_colors(PackedVector2Array([tail,h]),PackedColorArray([Color(LAPIS,0),Color(LILAC if j%2 else SILVER,a*.83)]),2.8,true)
			_star(h,5.0+2.0*j,a,angle,PEARL)

func _draw_contact(impact: Contact) -> void:
	var t := impact.age
	var p := impact.p
	var quality := impact.level
	var side := impact.side
	var energy := impact.power*(.73+.13*quality)
	var decay := (1.0-smoothstep(.04,.28,t))*energy
	var arrival := smoothstep(0.0,.09,t)
	var bloom := (1.0-smoothstep(.0,.148,t))*energy
	_bloom(p,Vector2(115,86),FROST,.80*bloom)
	_bloom(p,Vector2(138,16),PEARL,.71*bloom)
	# The crescent clears quickly. Both polished star scars share one contact point.
	_crescent(p+Vector2(-14.0+71.0*arrival,-10.0),side*.78,92.0-16.0*arrival,34.0,FROST,decay*.76)
	for j in range(2):
		var s := side if j==0 else -side
		var angle := s*(.56 if j==0 else .65)
		var dir := Vector2.from_angle(angle)
		var perp := dir.orthogonal()
		var ext := (149.0 if j==0 else 121.0)*(.62+.38*smoothstep(.0,.075,t))
		var tail := minf(ext,112.0)
		var start := p-dir*(ext if dir.y>0 else tail)
		var end := p+dir*(tail if dir.y>0 else ext)
		var color := FROST if j==0 else LILAC
		var glow := (1.0-smoothstep(.03 if j==0 else .07,.32,t))*energy
		var w := 2.6+11.6*bloom
		var inner := Color(color,.77*glow)
		var outer := Color(color,.0)
		draw_polygon(PackedVector2Array([start,p+perp*w,end,p-perp*w]),PackedColorArray([outer,inner,outer,inner]))
		draw_polyline_colors(PackedVector2Array([start,p,end]),PackedColorArray([Color(color,.16*glow),Color(PEARL,glow),Color(color,.13*glow)]),3.0,true)
		_star(p.lerp(end,.84),6.5,glow,angle,PEARL)
	_star(p,15.0+30.0*bloom,decay,-.45+side*t*1.4,PEARL)
	for i in range(4+quality*3):
		var theta := 2.4*i+side*.28
		var velocity := Vector2(cos(theta),sin(theta)*.71-.49)*(140.0+290.0*absf(sin(theta*7.34)))
		var stone := p+velocity*t+Vector2.DOWN*(485.0*t*t)
		if stone.y > p.y+42.0:
			continue
		var tail := (velocity+Vector2.DOWN*970.0*t)*.046
		var fade := energy*(1.0-t/CUT_TIME)
		draw_line(stone-tail,stone,Color(GOLD if i%3==1 else LILAC,fade),2.0,true)
		if i%3==0:
			_star(stone,5.2,fade,theta+t*3.0,PEARL)

# Horizontal foreshortening and a bowed edge project a cluster of 19 crystal
# panes onto the front of the throne, with a clear strip over the face.
func _project(q: Vector2) -> Vector2:
	return Vector2(q.x*.565-.0016*q.y*q.y-.00069*q.x*q.x,q.y*.94-.085*q.x)

func _pane(center: Vector2, radius: float, strength: float, sweep: float) -> void:
	if strength < .01 or radius < 5.0:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var phase := clampf((center.y+.45*center.x+145.0)/290.0,0,1)
	var shine := exp(-pow((phase-sweep)*7.4,2.0))
	for j in range(6):
		var corner := Vector2.from_angle(PI/6+j*PI/3.0)
		var pt := center+corner*radius
		points.append(_project(pt))
		var edge := .5-.29*corner.y+.18*corner.x
		var glint := exp(-pow(((pt.y+.45*pt.x+145.0)/290.0-sweep)*7.4,2.0))
		var tone := NIGHT.lerp(LAPIS,edge).lerp(FROST,glint*.83+edge*.15)
		colors.append(Color(tone,strength*(.18+edge*.26+glint*.33)))
	draw_polygon(points,colors)
	var edge_color := FROST.lerp(PEARL,shine)
	var bright := strength*(.53+.44*shine)
	draw_colored_polygon(PackedVector2Array([points[2],points[3],points[4]]),Color(FROST,.13*bright))
	draw_colored_polygon(PackedVector2Array([points[5],points[0],points[1]]),Color(LILAC,.24*bright))
	points.append(points[0])
	draw_polyline(points,Color(edge_color,bright),1.45+shine,true)
	draw_line(points[3],points[4],Color(PEARL,bright),2.35,true)
	if _guard_level>0 and shine>.16:
		_star(points[4],3.0+4.6*shine,bright,-.24,PEARL)

func _draw_guard() -> void:
	var t := _guard
	var front := smoothstep(.0,.16,t)
	var back := smoothstep(.43,GUARD_TIME,t)
	var pulse := sin(clampf((t-.14)/.34,0,1)*PI)
	var scale_factor := (1.0+.037*pulse)*(.58+.42*front-.43*back)
	var origin := Vector2(89+72*front-44*back,-165-10*front+9*back)
	var power := (.74+.13*_guard_level)*smoothstep(0,.058,t)*(1.0-back)
	if _guard_compact:
		scale_factor *= .72
		power *= .72
	if power < .009:
		return
	var sweep := -.21+1.52*clampf(t/.54,0,1)
	draw_set_transform(origin,0,Vector2.ONE*scale_factor)
	_bloom(Vector2.ZERO,Vector2(132,194),LAPIS,.29*power)
	for row in range(-2,3):
		for col in range(-2,3):
			var shell := maxi(absi(row),maxi(absi(col),absi(row+col)))
			if shell>2:
				continue
			var q := Vector2(63.4*(col+row*.5),54.9*row)
			var opened := smoothstep(.03*shell,.11+.03*shell,t)
			var closed := smoothstep(.412+.038*(2-shell),.59+.038*(2-shell),t)
			var size := opened*(1.0-closed)
			_pane(q*(.68+.32*size),35.3*(.41+.59*size),power*size,sweep)
	# Segment the lens rim into six beveled panels and a rotating pair of gold braces.
	var ring := smoothstep(.045,.185,t)*(1.0-smoothstep(.374,.61,t))
	var edge_power := power*ring
	if edge_power>.015:
		var outer := PackedVector2Array()
		for i in range(61):
			var v := Vector2.from_angle(TAU*i/60.0)
			outer.append(_project(v*169.0))
		draw_polyline(outer,Color(LAPIS,edge_power*.30),7.0,true)
		draw_polyline(outer,Color(FROST,edge_power*.84),1.9,true)
		for i in range(6):
			var arc := PackedVector2Array()
			for j in range(12):
				var a := i*PI/3.0 + .19 + j*.06 + t*.68
				arc.append(_project(Vector2.from_angle(a)*174.0))
			draw_polyline(arc,Color(GOLD if i%3==1 else SILVER,edge_power*.90),2.65,true)
			_star(arc[0],7.3,edge_power,-.28,PEARL)
		if _guard_level>0:
			for i in range(36):
				var v := Vector2.from_angle(i*PI/18.0+t*.41)
				draw_line(_project(v*159),_project(v*(150.0 if i%3==0 else 155.0)),Color(PEARL,.72*edge_power),1.67,true)
	# The central crest is a carved, four-sided jewel, never a flat opaque disc.
	var crest := smoothstep(.025,.13,t)*power
	_bloom(Vector2.ZERO,Vector2(54,78),FROST,.38*crest)
	var top := Vector2(0,-51)
	var right := Vector2(23,0)
	var bottom := Vector2(0,51)
	var left := Vector2(-23,0)
	var middle := Vector2(6,-4)
	draw_colored_polygon(PackedVector2Array([top,right,middle]),Color(PEARL,.91*crest))
	draw_colored_polygon(PackedVector2Array([right,bottom,middle]),Color(LAPIS,.98*crest))
	draw_colored_polygon(PackedVector2Array([bottom,left,middle]),Color(TRACE_COLOR,.88*crest))
	draw_colored_polygon(PackedVector2Array([left,top,middle]),Color(NIGHT,.95*crest))
	draw_polyline(PackedVector2Array([top,right,bottom,left,top]),Color(GOLD,crest),2.7,true)
	_star(middle,21.0+3.0*pulse,crest,PI*.5,PEARL)
	draw_set_transform(Vector2.ZERO)

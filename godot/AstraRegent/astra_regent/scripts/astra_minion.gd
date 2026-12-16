extends Node2D
# A single token play. The director owns audio and confirms real hits.
# No timer, world-space particles or dependency on the optional card art pack.
const CREAM := Color("fff7ce")
const GOLD := Color("ffcc5b")
const HOT := Color("ff8830")
const INK := Color("302451")
const INDIGO := Color("453779")
const IRIS := Color("9280da")
const COCOA := Color("87351b")
const ICE := Color("97efff")
const SKY := Color("417bff")
const PEARL := Color("fffef4")
const TOP := -554.0

static var _glow: GradientTexture2D
var _kind: String
var _origin: Vector2
var _aim: Vector2
var _tier: int
var _compact: bool
var _age := 0.0
var _strike_at := -1.0
var _expires := 0.0
var _side := 1.0
var _strength := 1.0

func setup(kind: String, origin: Vector2, target: Vector2, tier: int, compact: bool = false) -> void:
	_kind = kind
	_origin = origin
	_aim = target
	_tier = clampi(tier, 0, 2)
	_strength = .74 + .13 * _tier
	_compact = compact
	_age = 0.0
	_strike_at = -1.0
	_expires = .37 if compact else (1.60 if kind == "dive" else .65)
	_side = -1.0 if target.x < origin.x else 1.0
	if _glow == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0, .12, .34, .70, 1])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.8), Color(1,1,1,.29), Color(1,1,1,.05), Color(1,1,1,0)])
		_glow = GradientTexture2D.new()
		_glow.width = 96
		_glow.height = 96
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(.5, .5)
		_glow.fill_to = Vector2(1, .5)
		_glow.gradient = ramp
	show()
	set_process(true)
	queue_redraw()

func impact(at: Vector2) -> void:
	if _compact or _strike_at >= 0 or is_queued_for_deletion():
		return
	_aim = at
	# Back-to-back play and damage callbacks can arrive before the first
	# draw. Reserve a few frames to read the silhouette, never queue gameplay.
	match _kind:
		"pounce":
			_strike_at = maxf(_age, .104)
			_expires = _strike_at + .405
		"dive":
			# Fast callbacks still need a legible turn and a short plunge.
			# On the normal timeline the tail has already covered most of the arc.
			_strike_at = maxf(_age + .066*(1.0-smoothstep(.74,.95,_age)), .213)
			_expires = _strike_at + .52
		"aegis":
			_strike_at = maxf(_age, .18)
			_expires = _strike_at + .61
	queue_redraw()

func abort() -> void:
	hide()
	set_process(false)
	queue_free()

func _process(delta: float) -> void:
	_age += delta
	if _age >= _expires:
		abort()
	else:
		queue_redraw()

func _light(p: Vector2, span: Vector2, tint: Color, power: float) -> void:
	if power > .005:
		draw_texture_rect(_glow, Rect2(p-span, span*2.0), false, Color(tint, minf(power, 1.0)))

func _gleam(p: Vector2, radius: float, roll: float, tint: Color, a: float) -> void:
	if radius < 1.4 or a < .01:
		return
	var u := Vector2.from_angle(roll)*radius
	var v := u.orthogonal()*.72
	var q := (u+v)*.18
	var w := (u-v)*.18
	draw_colored_polygon(PackedVector2Array([p+u,p+q,p+v,p-w,p-u,p-q,p-v,p+w]), Color(tint,a))
	draw_circle(p, radius*.13, Color(PEARL,a))

func _ellipse(p: Vector2, radius: Vector2, roll: float, tint: Color, width: float) -> void:
	var edge := PackedVector2Array()
	for i in range(37):
		edge.append(p+(Vector2.from_angle(i*TAU/36.0)*radius).rotated(roll))
	draw_polyline(edge,tint,width,true)

# Two independently fluttering scarf tails. A single quad per fold keeps
# their hems attached even during the dive's roll and the recoil.
func _tail(lower: bool, a: float) -> void:
	var hem := PackedVector2Array()
	var shade := PackedVector2Array()
	for j in range(13):
		var u := j/12.0
		var q := _age*23.0-8.1*u+(.85 if lower else 0.0)
		var length_px := 81.0 if lower else 102.0
		var h := 22.0+(18.0 if lower else -31.0)*u+sin(q)*(3.0+10.0*u)
		var half := (5.8 if lower else 9.2)*(1.0+.29*cos(7.1*u))
		var pos := Vector2(-27.0-u*length_px,h)
		var ridge := pos-Vector2(0,half)
		var base := pos+Vector2(0,half)
		if j > 0:
			var cloth := INDIGO.lerp(IRIS,.31+.26*sin(q))
			var light := Color(cloth,a)
			var dark := Color(INK,a)
			draw_polygon(PackedVector2Array([hem[-1],ridge,base,shade[-1]]),PackedColorArray([light,light,dark,dark]))
		hem.append(ridge)
		shade.append(base)
	draw_polyline(hem,Color(GOLD,a*.92),1.65,true)
	draw_polyline(shade,Color(IRIS,.67*a),1.2,true)
	if not lower:
		_gleam(hem[10].lerp(shade[10],.54),7.1,.76,GOLD,a)

# Build soft points from quadratic corners. The deep valleys and beveled
# light on the five tips are intentionally distinct from the four-ray sparks.
func _body(a: float) -> void:
	var tips := PackedVector2Array()
	for i in range(10):
		tips.append(Vector2.from_angle(-PI*.5+i*PI/5.0)*(73.0 if i%2 == 0 else 39.6))
	var rim := PackedVector2Array()
	var palette := PackedColorArray()
	for i in range(10):
		var point := tips[i]
		var rounded := .26 if i%2 == 0 else .124
		var first := point.lerp(tips[(i+9)%10],rounded)
		var last := point.lerp(tips[(i+1)%10],rounded)
		for j in range(5):
			var f := j*.25
			var p := first.lerp(point,f).lerp(point.lerp(last,f),f)
			rim.append(p)
			palette.append(Color(CREAM.lerp(GOLD,clampf((p.y+28.0)/100.0,0,1)),a))
	draw_polygon(rim,palette)
	for i in range(5):
		var j := i*10
		var inner := tips[i*2]*.42
		draw_colored_polygon(PackedVector2Array([rim[j+2],rim[j+4],rim[j+5],inner]),Color(HOT,.34*a))
		draw_colored_polygon(PackedVector2Array([rim[j+2],inner,rim[(j+49)%50],rim[j]]),Color(PEARL,.52*a))
	rim.append(rim[0])
	draw_polyline(rim,Color(HOT,a),3.9,true)
	draw_polyline(rim,Color(CREAM,a),1.52,true)

func _face(a: float, blink: float) -> void:
	var center := Vector2(2,-1) if _kind == "aegis" else Vector2(9,-1)
	for i in range(2):
		var side := float(2*i-1)
		var eye := center+Vector2(15.2*side,-3.8)
		var cheek := center+Vector2(24*side,5)
		draw_line(cheek-Vector2(3,0),cheek+Vector2(3,0),Color(Color("ff9481"),a*.82),4.8,true)
		draw_line(cheek+Vector2(-1,2),cheek+Vector2(1,-2),Color(CREAM,a),1.0,true)
		if blink > .55:
			draw_polyline(PackedVector2Array([eye+Vector2(-5,-1),eye+Vector2(0,1),eye+Vector2(5,-1)]),Color(COCOA,a),2.5,true)
			continue
		var top := eye+Vector2(0,-4)
		draw_line(top,eye+Vector2(0,4),Color(COCOA,a),7.7,true)
		draw_circle(eye+Vector2(0,3.3),3.7,Color(Color("cb6723"),a))
		draw_circle(eye+Vector2(-.5,-1.2),1.84,Color(PEARL,a))
		draw_line(top+Vector2(-6*side,2.4),top+Vector2(6*side,-5.4),Color(COCOA,a),2.5,true)
	var mouth := center+Vector2(0,7)
	if _kind == "aegis":
		draw_polyline(PackedVector2Array([mouth+Vector2(-6,0),mouth+Vector2(-3,2.8),mouth+Vector2(1,3.5),mouth+Vector2(6,0)]),Color(COCOA,a),2.05,true)
	elif _kind == "dive":
		draw_line(mouth-Vector2(5,0),mouth+Vector2(5,0),Color(COCOA,a),7.7,true)
		draw_line(mouth-Vector2(4,0),mouth+Vector2(4,0),Color(PEARL,a),4.7,true)
	else:
		draw_circle(mouth,6.0,Color(COCOA,a))
		draw_circle(mouth+Vector2(0,2.2),3.55,Color(Color("ff847b"),a))

func _collar(a: float) -> void:
	var hem := PackedVector2Array([Vector2(-41,14),Vector2(-32,18),Vector2(-12,22),Vector2(6,23),Vector2(23,24),Vector2(36,20)])
	var cloth := hem.duplicate()
	cloth.append_array(PackedVector2Array([Vector2(33,30),Vector2(23,36),Vector2(8,33),Vector2(-9,37),Vector2(-30,32),Vector2(-39,27)]))
	draw_colored_polygon(cloth,Color(INDIGO,a))
	draw_polyline(hem,Color(IRIS,a),2.6,true)
	draw_polyline(PackedVector2Array([Vector2(-39,22),Vector2(-23,29),Vector2(5,29),Vector2(22,34),Vector2(32,30)]),Color(INK,a),4.3,true)
	var gem := PackedVector2Array([Vector2(6,18),Vector2(15,26),Vector2(6,39),Vector2(-3,26)])
	draw_polygon(gem,PackedColorArray([Color(PEARL,a),Color(HOT,a),Color(GOLD,a),Color(CREAM,a)]))
	gem.append(gem[0])
	draw_polyline(gem,Color(COCOA,a*.88),1.6,true)
	_gleam(Vector2(6,27),7.0,PI*.5,PEARL,a)

func _hat(a: float) -> void:
	var edge := PackedVector2Array([Vector2(-49,-24),Vector2(-51,-38),Vector2(-36,-39),Vector2(-25,-55),Vector2(-12,-65),Vector2(-2,-67),Vector2(11,-61),Vector2(25,-45),Vector2(40,-41),Vector2(48,-45),Vector2(46,-33),Vector2(37,-21)])
	var shape := edge.duplicate()
	shape.append_array(PackedVector2Array([Vector2(17,-29),Vector2(5,-31),Vector2(-11,-30),Vector2(-30,-21)]))
	draw_colored_polygon(shape,Color(INK,a))
	draw_colored_polygon(PackedVector2Array([edge[1],edge[2],edge[4],edge[5],edge[6],Vector2(-18,-35),Vector2(-41,-27)]),Color(INDIGO,a))
	draw_polyline(edge,Color(GOLD,a),4.0,true)
	draw_polyline(edge,Color(CREAM,a),1.3,true)
	_gleam(Vector2(7,-46),12,-.17,GOLD,a)
	_gleam(Vector2(7,-46),8,.65,CREAM,a)

func _spirit(p: Vector2, roll: float, size: Vector2, alpha: float, blink: float = 0.0) -> void:
	var a := clampf(alpha,0,1)
	if a < .018 or size.y < .06:
		return
	draw_set_transform(p,roll,Vector2(_side*size.x,size.y))
	_light(Vector2.ZERO,Vector2(135,118),GOLD,.54*a*_strength)
	_tail(true,a)
	_tail(false,a)
	_body(a)
	_collar(a)
	_face(a,blink)
	if _kind == "dive":
		_hat(a)
	var ring := Vector2(-6,-79+sin(_age*17.0)*3)
	var tilt := -.14-.09*sin(_age*14.0)
	_ellipse(ring,Vector2(35,7.9),tilt,Color(HOT,.31*a),8.0)
	_ellipse(ring,Vector2(35,7.9),tilt,Color(GOLD,a),4.8)
	_ellipse(ring,Vector2(35,7.9),tilt,Color(PEARL,a),2.85)
	if _tier > 0:
		_gleam(ring+Vector2.from_angle(_age*10.0)*Vector2(34,7.9),7.2,.0,PEARL,a)
	draw_set_transform(Vector2.ZERO)

# A curved, tapered wake with a bright core. Its vertices are sampled
# analytically so frame drops never disconnect the scarf and its trail.
func _wake(p: Vector2, axis: Vector2, reach: float, bend: float, a: float) -> void:
	if reach < 3 or a < .01:
		return
	var v := axis.orthogonal()
	for k in range(3+_tier):
		var tail := PackedVector2Array()
		var colors := PackedColorArray()
		var offset := 0.0 if k == 0 else (1.0 if k%2 == 0 else -1.0)*(28.0+4*k)
		for j in range(13):
			var u := float(j)/12.0
			var q := p-axis*(u*reach*(1.0-.068*k))
			q += v*(bend*u*u+offset*(1.0+.24*sin(u*5.0+_age*15+k)))
			tail.append(q)
			var tint := CREAM if k%2 == 0 else GOLD
			colors.append(Color(tint.lerp(HOT,u),a*(1.0-u)))
		if k == 0:
			var halo := colors.duplicate()
			for j in range(halo.size()):
				halo[j] = Color(HOT,colors[j].a*.28)
			draw_polyline_colors(tail,halo,57.0,true)
		draw_polyline_colors(tail,colors,11.0 if k == 0 else 2.8,true)
		if k > 0 and _tier > 0:
			_gleam(tail[k+1],6.6,k+3.4*_age,CREAM,a)

func _burst(t: float, dive: bool) -> void:
	var a := (1.0-smoothstep(.047,.274,t))*_strength
	var pulse := 1.0-exp(-19.0*t)
	var p := _aim
	_light(p,Vector2(134,109),HOT,.86*a)
	_light(p,Vector2(169,21),GOLD,.77*a)
	if dive:
		# The same shock front seen edge-on, spreading under the actual hit.
		var floor_y := minf(-24.0,p.y+53.0)
		var center := Vector2(p.x,floor_y)
		var width := 47.0+pulse*139.0
		var ring := (1.0-smoothstep(.086,.46,t))*_strength
		_light(center,Vector2(width,27),HOT,ring)
		_ellipse(center,Vector2(width,22*pulse+4),0,Color(GOLD,.72*ring),4.8)
		_ellipse(center,Vector2(width*.82,17*pulse+3),0,Color(CREAM,ring),2.6)
		for i in range(5):
			var axis := Vector2.from_angle(-2.74+i*.58)
			var fold := axis.orthogonal()*12.0
			var point := center+axis*(62.0+116.0*pulse)*(1.0-.30*sin(i*2.45))
			draw_polygon(PackedVector2Array([center+fold,point,center-fold]),PackedColorArray([Color(GOLD,a),Color(HOT,.0),Color(PEARL,a*.64)]))
	else:
		for i in range(3):
			var side := -1.0 if i == 1 else 1.0
			var axis := Vector2(cos(.72),side*sin(.72))
			var line := p+Vector2((i-1)*19,0)
			var fold := axis.orthogonal()*(6.5-3.9*pulse)
			var end := line+axis*(71.0+48.0*pulse)
			# Keep the two bright lines on the foe's side of the leading point.
			var start := line-axis*(25.0+24.0*pulse)
			draw_polygon(PackedVector2Array([start,line+fold,end,line-fold]),PackedColorArray([Color(HOT,0),Color(GOLD,a),Color(GOLD,0),Color(CREAM,a)]))
			draw_polyline_colors(PackedVector2Array([start,line,end]),PackedColorArray([Color(CREAM,.09*a),Color(PEARL,a),Color(PEARL,.84*a)]),2.0,true)
	_gleam(p,51.0-27.0*pulse,PI*.43+t,PEARL,a)
	for i in range(5+4*_tier):
		var theta := 2.39996*i+.48
		var speed := Vector2(cos(theta)*356.0,-127.0-273.0*absf(sin(theta))) if dive else Vector2(cos(theta)*382.0,sin(theta)*209.0-81.0)
		var pos := p+speed*(.067+t)+Vector2.DOWN*487.0*t*t
		if pos.y > minf(-13.0,p.y+47.0):
			continue
		var fade := (1.0-smoothstep(.066,.47 if dive else .38,t))*_strength
		var tint := GOLD if i%3 else ICE
		draw_line(pos,pos-(speed+Vector2.DOWN*974.0*t)*.046,Color(tint,fade*.72),2.3,true)
		_gleam(pos,4.0+3.5*absf(sin(i)),theta+t*3.7,tint,fade)

func _pounce(t: float, fade: float) -> void:
	var u := clampf(_age/.123,0,1)
	var flight := u*u*(2.0-u)
	if _strike_at >= 0:
		flight = maxf(flight,smoothstep(-.099,0,t))
	var pre := _aim-Vector2(_side*(68.0 if _strike_at >= 0 else 102.0),20)
	var p := _origin.lerp(pre,flight)
	p.y += sin(flight*PI)*94.0
	var roll := .16-.33*sin(PI*flight)
	var recoil := smoothstep(.026,.272,t)
	var dim := (1.0-smoothstep(.132,.30,t))*fade
	var scale_factor := (.5+.51*smoothstep(.0,.063,_age))*(1.0-.42*recoil)
	var squeeze := .19*sin(PI*smoothstep(.0,.10,t))
	p += Vector2(-_side*92.0,-94.0)*recoil
	var axis := Vector2(_side,-.24).normalized()
	_wake(p,axis,minf(355.0,flight*417.0),-65.0,fade*(1.0-smoothstep(.0,.167,t)))
	_spirit(p,_side*(roll-.58*recoil),Vector2(1.0-squeeze,1.0+squeeze)*scale_factor,dim)
	if t >= 0:
		_burst(t,false)

func _dive(t: float, fade: float) -> void:
	# The stock attack winds up for about a second. Anticipate the flight,
	# reserving the last stretch, shock ring and recoil for the actual hit.
	var from_left := _aim.x > 995.0
	var lean := 1.0 if from_left else -1.0
	var gate := _aim-Vector2(lean*166.0,clampf(_aim.y-TOP,133.0,362.0))
	var open := smoothstep(0,.132,_age)
	var turn := smoothstep(0,.195,_age)
	var pullback := smoothstep(.51,.708,_age)
	var approach := .86*smoothstep(.713,.958,_age)
	var plunge := lerpf(approach,1.0,smoothstep(-.066,0,t))
	var a := fade*(1.0-smoothstep(-.06,.145,t))*_strength*(1.0-.47*approach)
	var orbit := _age*7.4
	var phase := minf(_age,.708)*7.4
	var q := gate+Vector2(42*cos(phase),19*sin(phase)-24.0*(1.0-open))
	q += Vector2(-lean*27.0,-25.0)*pullback
	_light(gate,Vector2(205,125),SKY,a*.61)
	_light(q,Vector2(105,88),GOLD,pullback*a*.68)
	draw_set_transform(gate,.18*lean,Vector2(1,.46)*(.42+.58*open))
	for i in range(4):
		var angle := orbit*.46+i*PI*.5
		draw_arc(Vector2.ZERO,133,angle,angle+1.35,17,Color(GOLD,a),3.3,true)
		draw_arc(Vector2.ZERO,124,angle,angle+1.52,17,Color(ICE,a*.65),2.0,true)
		_gleam(Vector2.from_angle(angle)*133,12,angle,PEARL,a)
	draw_set_transform(Vector2.ZERO)
	# Leave a clear strip for the number rising directly over the enemy.
	var center := _aim-Vector2(lean*62.0,35.0)
	var axis := q.direction_to(center)
	var recoil := smoothstep(.023,.332,t)
	var p := q.lerp(center,plunge)
	p += Vector2(-lean*86,-127)*recoil
	var roll := (turn-1.0)*TAU*lean + lean*(.12-.16*pullback+.54*plunge-.78*recoil)
	var size := (.38+.64*open)*(1.0+.12*plunge-.58*recoil-.09*pullback*(1.0-plunge))
	var stretch := sin(plunge*PI)*.22
	var dim := fade*(1.0-smoothstep(.152,.374,t))
	if plunge > .01:
		var burn := fade*(1.0-smoothstep(.0,.189,t))
		_light(p-axis*38.0,Vector2(92,121),HOT,burn*plunge*.68)
		_wake(p,axis,plunge*q.distance_to(center),33.0*lean,burn)
	_side = lean
	_spirit(p,roll,Vector2(1.0-stretch,1.0+stretch)*size,dim)
	if t >= 0:
		_burst(t,true)

# The star's clasp becomes the keystone of a bowed, winged crystal dome.
# The shell grows along meridians, unlike the planar cells of Defend.
func _shell(t: float, fade: float) -> void:
	var grow := smoothstep(.0,.142,t)
	var dim := (1.0-smoothstep(.32,.61,t))*fade
	var a := dim*_strength
	var crest := _aim+Vector2(89*grow,0)
	var spread := .09+.91*grow
	_light(crest,Vector2(124,199)*spread,SKY,a*.83)
	for i in range(2):
		var side := float(i*2-1)
		var rim := PackedVector2Array()
		var inner := PackedVector2Array()
		var edge := PackedVector2Array()
		for j in range(13):
			var u := float(j)/12.0
			var y := side*151.0*spread*u
			var x := -154.0*spread*(1.0-sqrt(maxf(0.0,1.0-u*u)))
			var q := crest+Vector2(x,y)
			var inside := q-Vector2((114.0-81.0*u)*spread,0)
			var ridge := q.lerp(inside,.28+.125*(j%2))
			if j > 0:
				var shine := exp(-pow((u-t*2.55)*4.0,2.0))
				var lit := Color(SKY.lerp(ICE,shine),a*(.46+.44*shine))
				var ice := Color(ICE,.73*a)
				var veil := Color(INDIGO,0)
				draw_polygon(PackedVector2Array([edge[-1],q,inside,inner[-1]]),PackedColorArray([ice,lit,veil,veil]))
				draw_colored_polygon(PackedVector2Array([rim[-1],ridge,q]),Color(PEARL,.26*a))
				if j%2 == 0:
					draw_line(q,rim[-1],Color(CREAM,.72*a),1.47,true)
			edge.append(q)
			rim.append(ridge)
			inner.append(inside)
		draw_polyline(rim,Color(ICE,.87*a),1.8,true)
		draw_polyline(edge,Color(GOLD,a),5.7,true)
		draw_polyline(edge,Color(PEARL,a),2.1,true)
		for j in range(3):
			var tip := crest+Vector2(-70-24*j,side*(116.0-18.0*j))*spread
			var base := crest+Vector2(-16*j,side*8)*spread
			var fold := base.lerp(tip,.31)+Vector2(-21,0)*spread
			draw_polygon(PackedVector2Array([base,fold,tip]),PackedColorArray([Color(GOLD,a),Color(ICE,.58*a),Color(PEARL,a)]))
			draw_line(base,tip,Color(CREAM,a),2.0,true)
		for j in range(3,13,3):
			_gleam(edge[j],7.7,side*.15,PEARL,a)
	for j in range(7+5*_tier):
		var theta := 2.39996*j
		var turn := Vector2.from_angle(theta+3*t)
		var dist := clampf((t-.045)/.32,.0,1.0)
		var offset := Vector2(cos(theta)*67+43,sin(theta)*148)*(1.0-pow(1.0-dist,2.0))
		var p := crest+offset
		var shard := turn*(4.0+8.2*absf(cos(j)))*spread
		var cross_tip := shard.orthogonal()*.39
		var tint := ICE if j%3 else GOLD
		draw_polygon(PackedVector2Array([p+shard,p+cross_tip,p-shard,p-cross_tip]),PackedColorArray([Color(PEARL,a),Color(tint,a),Color(tint,.25*a),Color(PEARL,.4*a)]))
	_light(crest,Vector2(67,82),GOLD,a)
	_gleam(crest,49.0*spread,PI*.5,GOLD,a)
	_gleam(crest,34.0*spread,PI*.5,PEARL,a)

func _aegis(t: float, fade: float) -> void:
	var arc := smoothstep(0,.14,_age)
	var fold := smoothstep(.04,.24,t)
	var p := _origin.lerp(_aim,arc)
	p.y -= 48.0*sin(PI*arc)
	p.x += 89.0*fold
	var size := (.47+.65*arc)*(1.0-.89*fold)
	if t >= 0:
		_shell(t,fade)
	_spirit(p,.30*(1.0-arc)-.15*fold,Vector2.ONE*size,fade*(1.0-fold),fold)

func _draw() -> void:
	var fade := smoothstep(.0,.038,_age)*(1.0-smoothstep(_expires-.162,_expires,_age))
	var t := _age-_strike_at if _strike_at >= 0 else -1.0
	if fade < .002:
		return
	if _compact:
		var u := smoothstep(.0,.23,_age)
		_spirit(_origin+Vector2(49+41*u,-27-46*u),.17-.31*u,Vector2.ONE*(.36+.35*u),fade)
		return
	var shimmer := (1.0-smoothstep(.031,.202,_age))*fade
	_light(_origin,Vector2(70,53),GOLD,shimmer)
	_gleam(_origin,21.0,.21+4.0*_age,PEARL,shimmer)
	match _kind:
		"pounce":
			_pounce(t,fade)
		"dive":
			_dive(t,fade)
		"aegis":
			_aegis(t,fade)

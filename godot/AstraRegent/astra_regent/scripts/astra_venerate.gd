extends Node2D
# Only the local Regent can send light to this player's counter. The combat
# coordinates, the HUD and the draggable icon need not share the same transform.
signal arrived(epoch: int)
const COUNTERS := &"astra_regent_star_counters"
const PALM := Vector2(64,-189)
const WHITE := Color("fffcea")
const GOLD := Color("ffce70")
const ICE := Color("83edff")
const IRIS := Color("af96ff")
const GATHER := .205
const FLY := .37
const FADE := .27
const MAX_ACTIVE := 3

class Offering:
	var age := 0.0
	var launch := -1.0
	var amount := 0
	var tier := 1
	var epoch := 0
	var local := false
	var landed := false
	var anchor: Control
	var dest := PALM
	var radius := 51.0

var _entries: Array[Offering] = []
var _bloom: GradientTexture2D
var _trace := OS.get_environment("ASTRA_PREVIEW_TRACE") == "1"

func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,.1,.27,.55,1.0])
	ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.85),Color(1,1,1,.43),Color(1,1,1,.11),Color(1,1,1,0)])
	_bloom = GradientTexture2D.new()
	_bloom.width = 112
	_bloom.height = 112
	_bloom.fill = GradientTexture2D.FILL_RADIAL
	_bloom.fill_from = Vector2(.5,.5)
	_bloom.fill_to = Vector2(1.0,.5)
	_bloom.gradient = ramp
	clear_fx()

func clear_fx() -> void:
	_entries.clear()
	set_process(false)
	hide()

func begin_cast(tier: int, epoch: int) -> void:
	if _entries.size() >= MAX_ACTIVE:
		_entries.pop_front()
	var e := Offering.new()
	e.tier = clampi(tier,0,2)
	e.epoch = epoch
	_entries.append(e)
	show()
	set_process(true)
	queue_redraw()

func confirm_gain(amount: int, local: bool) -> void:
	# A blocked or cancelled gain never lights the HUD. Never create fake
	# arrivals if another star-generating effect triggers during this play.
	for e in _entries:
		if e.launch < 0.0 and amount > 0:
			e.amount = amount
			e.local = local
			e.launch = maxf(GATHER, e.age)
			if local:
				_locate(e)
			return

func _locate(e: Offering) -> void:
	if not is_instance_valid(e.anchor) or not e.anchor.is_visible_in_tree():
		e.anchor = null
		for item in get_tree().get_nodes_in_group(COUNTERS):
			if item is Control and item.get_viewport() == get_viewport() and item.is_visible_in_tree():
				e.anchor = item
				break
	if not is_instance_valid(e.anchor):
		return
	var transform_to_local := get_global_transform_with_canvas().affine_inverse() * e.anchor.get_global_transform_with_canvas()
	var center := transform_to_local * (e.anchor.size*.5)
	var size := (transform_to_local.basis_xform(e.anchor.size*.5)).length()*.70710678
	if not center.is_finite() or size < 4.0 or not get_viewport_rect().has_point(get_global_transform_with_canvas()*center):
		e.anchor = null
		return
	e.dest = center
	e.radius = clampf(size,18.0,128.0)

func _process(delta: float) -> void:
	for i in range(_entries.size()-1,-1,-1):
		var e := _entries[i]
		e.age += delta
		if e.launch < 0:
			if e.age > .88:
				_entries.remove_at(i)
			continue
		if e.local:
			_locate(e)
		var t := e.age-e.launch
		if t >= FLY and not e.landed:
			e.landed = true
			if e.local:
				arrived.emit(e.epoch)
			if _trace:
				print("ASTRA_R5 arrival local=", e.local, " amount=", e.amount, " age=", e.age, " icon=", is_instance_valid(e.anchor), " center=", get_global_transform_with_canvas()*e.dest, " radius=", e.radius)
		if t >= FLY+FADE:
			_entries.remove_at(i)
	queue_redraw()
	if _entries.is_empty():
		set_process(false)
		hide()

func _light(p:Vector2, r:float, c:Color, weight:float) -> void:
	if r > .25 and weight > .005:
		draw_texture_rect(_bloom,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(c,clampf(weight,0,1)))

func _star(p:Vector2, r:float, tint:Color, power:float, angle:float) -> void:
	if r < .9 or power < .01:
		return
	var x := Vector2.from_angle(angle)*r
	var y := x.orthogonal()*1.27
	var corners := PackedVector2Array([p+x,p+(x+y)*.21,p+y,p+(y-x)*.21,p-x,p-(x+y)*.21,p-y,p+(x-y)*.21])
	draw_colored_polygon(corners, Color(tint,power))
	draw_circle(p,maxf(1,r*.26),Color(WHITE,power))

func _gather(e:Offering,power:float) -> void:
	var t := clampf(e.age/GATHER,0,1)
	var fade := 1.0-smoothstep(.0,.16,e.age-(e.launch if e.launch>=0 else .68))
	if fade <= .002:
		return
	var n := 5+2*e.tier
	var alpha := fade*power
	for i in range(n):
		var phase := i*TAU/n
		var d := Vector2.from_angle(phase+1.48*t)
		d.y *= .73
		var p := PALM + d*(23+(1-t*t)*(93+25*sin(i*4.41)))
		var c := ICE if i%3 else GOLD
		var behind := PALM+(d-d.orthogonal()*.18)*((p-PALM).length()+17)
		draw_line(behind,p,Color(c,.73*alpha),1.7,true)
		_light(p,18.0,c,.66*alpha)
		_star(p,6.0+2.5*sin(i+3.2*t),WHITE,alpha,phase+1.64*t)
	_light(PALM,65+21*t,ICE,alpha*.64)
	draw_arc(PALM,16+(1-t)*39,1.16*t,1.16*t+TAU,44,Color(GOLD,alpha*.94),1.7,true)
	_star(PALM,10+13*t,WHITE,alpha,.48*t)

func _curve(e:Offering, u:float, lane:float) -> Vector2:
	var xdiff := e.dest.x-PALM.x
	var d := PALM.distance_to(e.dest)
	var bend := clampf(d*.67,122.0,317.0)
	var side := -1.0 if xdiff<0 else 1.0
	# A wide arc around the hair and wings, outside the energy orb at bottom left.
	var a := PALM+Vector2(-side*54,-bend*.99)
	var b := e.dest+Vector2(side*minf(182.0,d*.48),-bend*1.13)
	var arc := PALM.bezier_interpolate(a,b,e.dest,u)
	return arc+Vector2.from_angle(2.4*u+.3)*sin(u*PI)*lane

func _fly(e:Offering, u:float, power:float) -> void:
	var n := clampi(e.amount,1,3 if e.tier==0 else 5)
	for i in range(n):
		var lane := (float(i)-.5*(n-1))*44.0
		var tint := GOLD if i%2 else ICE
		var head := clampf(u-.065*i*sin(PI*u),0.0,1.0)
		var start := maxf(0.0,head-.60)
		var prev := _curve(e,start,lane)
		for j in range(1,16):
			var f := j/15.0
			var p := _curve(e,lerpf(start,head,f),lane)
			if p.distance_squared_to(prev) > .05:
				draw_line(prev,p,Color(tint,.20*f*power),3+14*f,true)
				draw_line(prev,p,Color(tint,.62*f*power),1.5+6*f,true)
				draw_line(prev,p,Color(WHITE,.95*f*power),.75+2.75*f,true)
			prev = p
		_light(prev,50.0,tint,.90*power)
		_star(prev,20.0,tint,power,1.7*u)
		_star(prev,11.5,WHITE,power,.84-u)
		if e.tier>0:
			for j in range(5):
				var f := clampf(head-.045*(j+1),0.0,1.0)
				var q := _curve(e,f,lane+sin(j*2.43)*17)
				_star(q,4.2-j*.53,WHITE,power*.82,j+u*5.2)

func _land(e:Offering, t:float, power:float) -> void:
	var u := clampf(t/FADE,0,1)
	var a := power*(1-u)
	var radius := e.radius*(1.08+.59*(1-pow(1-u,3)))
	_light(e.dest,radius*1.7,ICE,a*.75)
	for i in range(3):
		var angle := TAU*i/3.0+u*1.2
		draw_arc(e.dest,radius,angle,angle+1.78,20,Color(ICE if i%2 else GOLD,a),2.9,true)
		_star(e.dest+Vector2.from_angle(angle)*radius,11-6*u,WHITE,a,angle)

func _draw() -> void:
	for e in _entries:
		var power := .65 if e.tier == 0 else 1.0
		_gather(e,power)
		if e.launch<0 or e.age<=e.launch:
			continue
		var t := e.age-e.launch
		if not e.local or not is_instance_valid(e.anchor):
			_light(PALM,46.0+46.0*t,IRIS,power*maxf(.0,1.0-t/.39))
		elif t < FLY:
			_fly(e,t/FLY,power)
		else:
			_land(e,t-FLY,power)

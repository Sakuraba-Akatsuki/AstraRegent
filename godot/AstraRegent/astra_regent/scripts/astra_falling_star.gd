extends Node2D
# A single warm bolide. Aim drives the wind-up, actual hit and foot positions
# drive the flash and floor wake. No timer, screen overlay or game RNG.
const CORE := preload("res://astra_regent/vfx/sig_fall_core.png")
const IVORY := Color("fff6cf")
const SUN := Color("ffca54")
const HONEY := Color("ff8b30")
const CINDER := Color("dc491a")
const ASH := Color("3b2341")
const TOP := -635.0

class Impact:
	var at: Vector2
	var floor_at: Vector2
	var axis: Vector2
	var heat: float
	var quality: int
	var phase: float
	var age := 0.0

var _halo: GradientTexture2D
var _age := 0.0
var _aim := Vector2.ZERO
var _source := Vector2.ZERO
var _axis := Vector2.DOWN
var _tier := 1
var _compact := false
var _struck := false
var _hits: Array[Impact] = []

func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0,.12,.36,.64,1])
	ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.8),Color(1,1,1,.29),Color(1,1,1,.065),Color(1,1,1,0)])
	_halo = GradientTexture2D.new()
	_halo.gradient = ramp
	_halo.width = 128
	_halo.height = 128
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5,.5)
	_halo.fill_to = Vector2(1.0,.5)
	_halo.gradient = ramp
	clear_fx()

func begin_cast(aim:Vector2, tier:int, compat:bool) -> void:
	_compact = compat
	_tier = clampi(tier,0,2)
	_struck = false
	_age = 0.0
	_aim = aim
	# Bring the star in over the enemy side, clear of the central played card.
	var side := 1.0 if aim.x < 990.0 else -1.0
	var height := clampf(aim.y-TOP-96.0,110.0,464.0)
	_source = Vector2(aim.x+side*height*.405,maxf(TOP+71.0,aim.y-height))
	_axis = _direction(_source,aim)
	if compat:
		_hits.clear()
	show()
	set_process(true)
	queue_redraw()

func _direction(origin:Vector2, dest:Vector2) -> Vector2:
	if dest.y-origin.y < 20.0:
		return Vector2.DOWN
	return origin.direction_to(dest)

func hit(at:Vector2, foot:Vector2, step:int, primary:bool, tier:int) -> void:
	if _compact:
		return
	var mark := Impact.new()
	mark.at = at
	mark.floor_at = Vector2(foot.x,minf(foot.y-13.0,-11.0)) if foot != Vector2.ZERO else Vector2(at.x,minf(-11.0,at.y+59.0))
	mark.axis = _direction(_source,at)
	mark.quality = clampi(tier,0,2) if primary else 0
	mark.heat = (.72+.14*float(mark.quality))*(1.0 if primary else .62)
	mark.phase = float(step)*1.67+at.x*.023
	if _hits.size() >= 5:
		_hits.pop_front()
	_hits.append(mark)
	_struck = true
	show()
	set_process(true)
	queue_redraw()

func clear_fx() -> void:
	_hits.clear()
	_age = 1.0
	_struck = false
	_compact = false
	hide()
	set_process(false)

func _process(delta:float) -> void:
	_age += delta
	for i in range(_hits.size()-1,-1,-1):
		_hits[i].age += delta
		if _hits[i].age >= .90:
			_hits.remove_at(i)
	if _age >= .54 and _hits.is_empty():
		clear_fx()
		return
	queue_redraw()

func _light(p:Vector2, size:Vector2, tone:Color, alpha:float) -> void:
	if alpha > .003:
		draw_texture_rect(_halo,Rect2(p-size,2.0*size),false,Color(tone,clampf(alpha,.0,1.0)))

func _core(p:Vector2, axis:Vector2, r:float, tail:float, alpha:float) -> void:
	if r < 1.0 or alpha < .01:
		return
	var tint := Color(1,1,1,alpha)
	var span := r*224.0/98.0
	var burn := clampf(tail,1.0,maxf(1.0,p.y-TOP-r))
	_light(p,Vector2.ONE*r*2.36,HONEY,.60*alpha)
	draw_set_transform(p,axis.angle()-PI*.5)
	# Stretch only the plume so a growing core remains spherical.
	draw_texture_rect_region(CORE,Rect2(-span,-r-burn,span*2.0,burn+.5),Rect2(0,0,448,1012),tint)
	draw_texture_rect_region(CORE,Rect2(-span,-r,span*2.0,r*300.0/98.0),Rect2(0,1012,448,300),tint)
	draw_arc(Vector2.ZERO,1.09*r,.44,2.70,38,Color(IVORY,.9*alpha),2.7,true)
	draw_arc(Vector2.ZERO,1.27*r,.94,2.36,24,Color(SUN,.67*alpha),1.7,true)
	for i in range(2+_tier*2):
		var side := -1.0 if i%2==0 else 1.0
		var n := fmod(float(i)*.291+_age*3.8,.83)
		var a := Vector2(side*r*(.91+n*.59),-burn*n)
		var b := a+Vector2(side*r*.17,-burn*.16)
		draw_line(a,b,Color(IVORY,alpha*(1.0-n)*.86),1.55,true)
	draw_set_transform(Vector2.ZERO)

func _breach(t:float) -> void:
	var a := smoothstep(0,.055,t)*(1.0-smoothstep(.13,.48,t))*(.54+.19*_tier)
	if a < .003:
		return
	var r := 42.0+93.0*(1.0-exp(-14.0*t))
	var p := _source+_axis*33.0
	draw_set_transform(p,-.18*_axis.x,Vector2(1,.26))
	for i in range(10+_tier*3):
		var theta := (float(i)*TAU)/(10+_tier*3)+t*.55
		var normal := Vector2.from_angle(theta)
		var q := normal*(r+11.0*sin(i*2.73))
		_light(q,Vector2(76.0,91.0),ASH,.88*a)
		_light(q*.86,Vector2(57,60),HONEY,.85*a)
	draw_arc(Vector2.ZERO,r*.76,t*1.6,t*1.6+TAU,52,Color(SUN,a),3.0,true)
	draw_arc(Vector2.ZERO,r*.71,-1.2,1.9,37,Color(IVORY,a),4.1,true)
	draw_set_transform(Vector2.ZERO)

func _impact(m:Impact) -> void:
	var t := m.age
	var p := m.at
	var ground := m.floor_at
	var a := m.heat
	var hot := a*(1.0-smoothstep(.065,.25,t))
	if hot > .005:
		_core(p,m.axis,66.0*a*(1.0-smoothstep(.044,.196,t)),444.0,hot)
		_light(p,Vector2(126,102),SUN,hot*.62)
		_light(p,Vector2(170,13),IVORY,hot*.80)
		_light(p,Vector2(21,148),IVORY,hot*.54)
	var cool := a*(1.0-smoothstep(.17,.85,t))
	var pulse := 1.0-exp(-9.7*t)
	var rad := 29.0+178.0*pulse*a
	var fade := a*(1.0-smoothstep(.08,.56,t))
	_light(ground,Vector2(rad*1.22,42.0),CINDER,cool*.91)
	_light(ground,Vector2(rad*.92,18),SUN,cool)
	# Low, tilted pressure front, followed by the smouldering impact rim.
	draw_set_transform(ground,0.0,Vector2(1,.172))
	draw_arc(Vector2.ZERO,rad,0,TAU,56,Color(HONEY,fade*.65),18.0,true)
	draw_arc(Vector2.ZERO,rad*.97,-.28,PI+.21,32,Color(IVORY,fade),6.6,true)
	draw_arc(Vector2.ZERO,rad*.71,PI,TAU,36,Color(SUN,cool*.67),4.2,true)
	if m.quality > 0:
		draw_arc(Vector2.ZERO,rad*1.23,-1.31,4.73,60,Color(SUN,fade*.78),3.5,true)
		for i in range(11):
			var dir := Vector2.from_angle(i*2.39996+m.phase)
			draw_line(dir*(rad*.46),dir*(rad*(.61+.25*sin(i*1.51))),Color(HONEY,cool*.73),5,true)
	draw_set_transform(Vector2.ZERO)
	# Faceted debris follows deterministic parabolas. Discard fragments as
	# they touch the ground, then leave embers below the original impact.
	for i in range(10+m.quality*6):
		var theta := i*2.39996+m.phase
		var speed := Vector2(357.0*cos(theta)+m.axis.x*121.0,-209.0-298.0*absf(sin(theta*4.3)))
		var pos := ground+Vector2(cos(theta)*41.0,-12.0)+speed*t+Vector2.DOWN*794.0*t*t
		var shard := Vector2.from_angle(theta+t*(4.0+float(i%3)))*(4.2+7.0*absf(cos(i*4.7)))
		var side := shard.orthogonal()*.58
		if pos.y < ground.y:
			var glow := cool*minf(1.0,(ground.y-pos.y)*.084)
			draw_line(pos,pos-(speed+Vector2.DOWN*1588.0*t)*.045,Color(HONEY,glow*.66),2.7,true)
			draw_colored_polygon(PackedVector2Array([pos+shard,pos+side,pos-shard,pos-side]),Color(ASH,glow))
			draw_colored_polygon(PackedVector2Array([pos+shard,pos+side,pos-shard]),Color(HONEY,glow))
			draw_line(pos+shard,pos+side,Color(IVORY,glow),1.82,true)
		if t > .13:
			var q := ground + Vector2(sin(theta)*rad*.81,cos(theta)*6.5-8.0*t)
			_light(q,Vector2(25,14),HONEY,cool*.7)
			draw_line(q,q+Vector2(6.0,0),Color(IVORY,cool),1.7,true)

func _draw() -> void:
	var pulse := 1.0-smoothstep(.07,.39,_age)
	if pulse > 0:
		_light(Vector2(67,-187),Vector2.ONE*52,SUN,pulse*.71)
		draw_arc(Vector2(67,-187),19+51*_age,.39+6*_age,5.7+6*_age,25,Color(IVORY,pulse*.84),1.95,true)
	if _compact:
		return
	_breach(_age)
	if not _struck and _age < .45:
		var u := clampf(_age/.18,.0,1.0)
		var k := u*(.42+.58*u)
		var p := _source.lerp(_aim-_axis*38.0,k)
		var r := lerpf(23.0,63.0,k)*(.78+.11*_tier)
		_core(p,_axis,r,58+319*k,smoothstep(0,.04,_age)*(1.0-smoothstep(.3,.45,_age)))
	for m in _hits:
		_impact(m)


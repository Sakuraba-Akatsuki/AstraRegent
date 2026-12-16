extends Node2D
# Sovereign Blade • the dial opens over the throne. Weapons in the crown
# are the game's actual Astra blade texture, with the point at its top.
const GATE := preload("res://astra_regent/vfx/sig_court_gate.png")
const CROWN := preload("res://astra_regent/vfx/sig_court_crown.png")
const SWORD := preload("res://astra_regent/ui/sovereign_blade.png")
const DAY := Color("fff8cb")
const SUN := Color("ffca5b")
const HOT := Color("ffa035")
const NIGHT := Color("9b80ff")
const INK := Color("291d4e")
const VEIL := Color("d7cbff")
const PIVOT := Vector2(-18.0, -158.0)
const MAX_TARGETS := 12

class Seal:
	var p: Vector2
	var age := 0.0
	var main: bool
	var index: int

var _quality := 1
var _rank := 0
var _count := 3
var _elapsed := 0.0
var _post := -1.0
var _compact := false
var _aim := Vector2(880.0, -100.0)
var _targets: Array[Seal] = []
var _shine: GradientTexture2D
var _active := false
var _trace := OS.get_environment("ASTRA_PREVIEW_TRACE") == "1"

func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.14, 0.32, 0.68, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.68), Color(1,1,1,.32), Color(1,1,1,.07), Color(1,1,1,0)])
	_shine = GradientTexture2D.new()
	_shine.width = 96
	_shine.height = 96
	_shine.fill = GradientTexture2D.FILL_RADIAL
	_shine.fill_from = Vector2(.5,.5)
	_shine.fill_to = Vector2(1,.5)
	_shine.gradient = ramp
	set_process(_active)

func _level(strength: int, tier: int) -> void:
	_quality = clampi(tier,0,2)
	_rank = 3 if strength >= 80 else (2 if strength >= 50 else (1 if strength >= 20 else 0))
	_count = (11 if _rank == 3 else 3 + _rank * 2)
	# Keep the four thresholds legible in all modes; scale parts per array.
	if _quality == 0:
		_count = 2 + _rank
	elif _quality == 1 and _rank == 3:
		_count = 9

func begin_cast(aim: Vector2, tier: int, compat: bool, strength: int) -> void:
	_level(strength,tier)
	_elapsed = 0.0
	_post = -1.0
	_aim = aim
	_compact = compat
	_targets.clear()
	_active = true
	show()
	set_process(true)
	queue_redraw()
	if _trace:
		print("ASTRA_R4 blade court rank=",_rank+1," count=",_count," strength=",strength," tier=",tier," compact=",compat)

func hit(at: Vector2, step: int, primary: bool, tier: int, strength: int) -> void:
	if not _active:
		begin_cast(at,tier,false,strength)
	if _compact:
		return
	if primary or _post < 0.0:
		_post = 0.0
		_targets.clear()
		if strength > 0:
			_level(strength,tier)
	if _targets.size() >= MAX_TARGETS:
		return
	var s := Seal.new()
	s.p = at
	s.main = primary
	s.index = _targets.size()
	_targets.append(s)
	queue_redraw()
	if _trace:
		print("ASTRA_R4 blade contact ",step," target=",s.index+1," point=",at)

func clear_fx() -> void:
	_targets.clear()
	_active = false
	_post = -1.0
	set_process(false)
	hide()

func _process(delta: float) -> void:
	_elapsed += delta
	if _post >= 0.0:
		_post += delta
	for s in _targets:
		s.age += delta
	if (_post >= .87) or (_post < 0.0 and _elapsed >= (.61 if _compact else 1.18)):
		clear_fx()
		return
	queue_redraw()

func _glow(p: Vector2, radii: Vector2, col: Color, power: float) -> void:
	if power <= .003:
		return
	draw_texture_rect(_shine, Rect2(p-radii,radii*2.0),false,Color(col,clampf(power,0.0,1.0)))

func _flare(p: Vector2, radius: float, angle: float, power: float) -> void:
	if radius < .4 or power < .01:
		return
	var star := PackedVector2Array()
	for k in range(8):
		var r := (.16 if k%2 else (1.0 if k%4 == 0 else .68)) * radius
		star.append(p + Vector2.from_angle(angle + k*PI*.25)*r)
	draw_colored_polygon(star,Color(DAY,power))
	_glow(p,Vector2.ONE*radius*1.9,SUN,power*.61)

func _sword(tip: Vector2, axis: Vector2, size: float, power: float, shine: float) -> void:
	if size < 1.0 or power <= .006:
		return
	var w := size * .304
	draw_set_transform(tip,axis.angle()+PI*.5)
	draw_texture_rect(SWORD,Rect2(-w*.5,-size*.018,w,size),false,Color(1.0,1.0,1.0,power))
	var bright := clampf(shine*power,0.0,1.0)
	if bright > .01:
		draw_line(Vector2(0,2),Vector2(-w*.09,size*.58),Color(DAY,bright),2.0,true)
		_flare(Vector2(0,size*.683),w*.37,.5,bright)
	draw_set_transform(Vector2.ZERO)

func _hinge(phase: float, power: float) -> void:
	var magnify := (.69+.083*_rank)*(.86+.07*_quality)
	var open := smoothstep(.0,.24,phase)
	var closing := smoothstep(.27,.73,_post)
	var gap := (1.0-closing)*open
	var h := 476.0*magnify
	var top := Vector2(PIVOT.x,-356.0-h*.57)
	# A tall aperture and a rotating astrolabe remain clear of the figure.
	var center := Vector2(PIVOT.x, -418.0)
	_glow(center,Vector2(192,227)*magnify,SUN,power*gap*.82)
	_glow(center,Vector2(35,200)*magnify,DAY,power*gap*.91)
	var span := .45*magnify
	var lean := (1.0-.32*gap)
	for side in [-1.0,1.0]:
		var sign_x := float(side)
		var shift := sign_x*(76.0+_rank*8.0)*gap*magnify
		var origin := top + Vector2(shift, closing*24.0)
		draw_set_transform(origin,sign_x*(gap*.018-.02),Vector2(span*lean*sign_x,span))
		draw_texture_rect(GATE,Rect2(0,0,672,1080),false,Color(1,1,1,power*.88))
		draw_set_transform(Vector2.ZERO)
		_flare(origin + Vector2(0,119*span),15.0+12.0*gap,PI*.5,power)
		if _quality > 0:
			var ref := origin+Vector2(431.0*span*lean*sign_x,455.0*span)
			_glow(ref,Vector2(92,85),HOT,power*.57)
	if _rank >= 1:
		var radius := 180.0*magnify
		draw_set_transform(center,phase*.76,Vector2.ONE)
		draw_texture_rect(CROWN,Rect2(-radius,-radius,2*radius,2*radius),false,Color(1,1,1,power*.64))
		draw_set_transform(Vector2.ZERO)
	if _rank >= 2 and _quality != 0:
		draw_set_transform_matrix(Transform2D(-.09,Vector2(1,.34),0,Vector2(PIVOT.x,-323))*Transform2D(-phase,Vector2.ZERO))
		var r := (337.0+_rank*23.0)*magnify
		draw_texture_rect(CROWN,Rect2(-r,-r,2*r,2*r),false,Color(1,1,1,power*.68))
		draw_set_transform(Vector2.ZERO)
	if _rank == 3:
		_flare(center,57.0+20.0*gap,PI*.5,power*.98)
		for j in range(2+_quality*3):
			var turn := float(j)*TAU/float(2+_quality*3)-phase
			var q := center + Vector2(125.0,92.0)*Vector2.from_angle(turn)
			_flare(q,7.0+4.0*sin(turn+phase*3.7),turn,power*.83)

# Seated crown: low side blades turn toward the upper arc, then all point
# into their own arc of travel. Each opening uses the same integer count.
func _fan(i: int) -> float:
	var spread := .71+.246*_rank
	return lerpf(-spread,spread,float(i)/float(_count-1))

func _perch(i: int) -> Vector2:
	var angle := _fan(i)
	var depth := .83+.17*cos(angle*2.35)
	return PIVOT+Vector2(sin(angle)*(275.0+_rank*16.0),-91.0-cos(angle)*(229.0+_rank*18.0)*depth)

func _regalia(power: float, open: float) -> void:
	if power <= .01:
		return
	for i in range(_count):
		var theta := _fan(i)
		var ray := Vector2(sin(theta),-cos(theta))
		var tip := _perch(i)
		var anchor := PIVOT+Vector2(0,-162)
		var size := (117.0+_rank*11+39.0*cos(theta))*(.96+.04*sin(i*5.4))
		var point := anchor.lerp(tip,open)+Vector2(0,4.0*sin(_elapsed*6.23+i*.79))
		var aim_turn := clampf((_aim.x - PIVOT.x)/1200.0,-1.0,1.0)*.085
		var axis := ray.rotated(aim_turn*open+.035*sin(_elapsed*5+i))
		var alpha := power*(.72+.28*open)
		var gleam := .72+.28*sin(i+_elapsed*13.0)
		_glow(point-axis*size*.46,Vector2(53,85),NIGHT,alpha*.62)
		_sword(point,axis,size*(.4+.60*open),alpha,gleam)
		_flare(point,gleam*12.0,-.5,alpha*.98)

func _arc_point(start: Vector2, end: Vector2, crest: Vector2, u: float) -> Vector2:
	var a := start.lerp(crest,u)
	var b := crest.lerp(end,u)
	return a.lerp(b,u)

func _trail(start: Vector2, p: Vector2, crest: Vector2, begin: float, finish: float, power: float, width: float, color: Color) -> void:
	if finish <= begin+.001 or power < .006:
		return
	var line := PackedVector2Array()
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var samples := 10+_quality*4
	for k in range(samples+1):
		var u := float(k)/float(samples)
		var t := lerpf(begin,finish,u)
		var center := _arc_point(start,p,crest,t)
		var normal := (crest-start).lerp(p-crest,t).normalized().orthogonal()
		var breadth := width*(.12+.88*u)
		line.append(center)
		outer.append(center+normal*breadth)
		inner.append(center-normal*breadth)
	inner.reverse()
	outer.append_array(inner)
	draw_colored_polygon(outer,Color(color,power*.35))
	draw_polyline(line,Color(color,power*.91),width*.51,true)
	if _quality > 0:
		draw_polyline(line,Color(DAY,power),1.8,true)

func _volley() -> void:
	var n := _targets.size()
	if n == 0:
		return
	# Route exactly one sword set across the actual target list; no full
	# duplicate arrays when Seeking Edge spreads a strike to the whole room.
	for i in range(_count):
		var mark := _targets[i%n]
		var t := mark.age
		var p := mark.p
		var fraction := float(i)/float(_count-1)
		var seed := fmod((i+1)*.618,1.0)
		var origin := _perch(i)
		var apex := Vector2(lerpf(origin.x,p.x,.53+seed*.26),-584.0+75.0*fraction+131.0*seed)
		var lag := .075*seed
		var strength := (1.0-smoothstep(.12,.47+lag,t))*(.86+.14*seed)
		var time := clampf((t-lag)/(.255+.086*seed),0.0,1.0)
		var end := lerpf(.025,1.0,1.0-pow(1.0-time,1.48))
		var begin := maxf(0.0,end-.62+.59*smoothstep(.24,.51,t))
		var dir := (apex-origin).lerp(p-apex,end).normalized()
		var span := _arc_point(origin,p,apex,end)
		var size := (96.0+seed*54.0+_rank*7.0)*(1.0+sin(time*PI)*.30)
		var ribbon := 4.4+seed*4.7+_rank*.84
		if t < .16:
			_trail(origin,p,apex,0.0,1.0,(1.0-t/.16)*.51,ribbon*.6,VEIL)
		_trail(origin,p,apex,begin,end,strength,ribbon,SUN if i%3 else HOT)
		_glow(span,Vector2.ONE*(23.0+seed*15.0),SUN,strength*.68)
		_sword(span,dir,size,strength,.98)
		_flare(span,10.0+seed*9.0,dir.angle(),strength*.86)

func _contact(s: Seal) -> void:
	var t := s.age
	var p := s.p
	var fade := 1.0-smoothstep(.10,.60,t)
	var impulse := 1.0-smoothstep(0.0,.21,t)
	var force := (.58+.14*_rank) * (1.0 if s.main else .76) * (.65+.175*_quality)
	var extent := (73.0+11.0*_rank)*force
	_glow(p,Vector2(255,134)*force, HOT, .76*impulse)
	_glow(p,Vector2(149,63)*force, DAY, .85*impulse)
	_flare(p,extent*impulse, -.46+t*2.3, impulse)
	if _rank > 0 and fade > .001:
		draw_set_transform(p, -.46+t*.77, Vector2(1,.74))
		var r := extent * (.63+1.27*(1.0-exp(-7.6*t)))
		draw_texture_rect(CROWN,Rect2(-r,-r,2*r,2*r), false, Color(1,1,1,.75*fade))
		draw_set_transform(Vector2.ZERO)
	# A fan of trailing motes is constrained to the area above the feet.
	for i in range(5+_quality*3+_rank):
		var theta := i*2.39996+s.index
		var dir := Vector2(cos(theta),-absf(sin(theta)))
		var vel := 86.0+335.0*absf(cos(2.71*i))
		var q := p+dir*vel*t+Vector2(0,258*t*t)
		if q.y > p.y+38.0:
			continue
		var spark := 1.0-smoothstep(.06,.37+.08*cos(theta),t)
		if spark > .01:
			draw_line(q-dir*17* spark,q,Color(SUN,spark),3.0,true)
			_flare(q,3.0+5.0*absf(cos(theta)),theta+t*5.7,spark)

func _draw() -> void:
	if not _active:
		return
	var start := smoothstep(0.0,.16,_elapsed)
	var exit := smoothstep(.34,.81,_post) if _post >= 0 else smoothstep(.54,1.18,_elapsed)
	if _compact:
		var a := smoothstep(0.0,.08,_elapsed)*(1.0-smoothstep(.24,.61,_elapsed))
		draw_set_transform_matrix(Transform2D(-.13,Vector2(1,.38),0,Vector2(0,-181))*Transform2D(_elapsed*2.0,Vector2.ZERO))
		draw_texture_rect(CROWN,Rect2(-166,-166,332,332),false,Color(1,1,1,a*.82))
		draw_set_transform(Vector2.ZERO)
		return
	var awaken := maxf(start,1.0 if _post >= 0.0 else .08)
	var power := (1.0-exit)*awaken
	_hinge(_elapsed,power)
	if _targets.is_empty():
		_regalia(power,maxf(.15,start))
	else:
		_volley()
		for s in _targets:
			_contact(s)
		if _post < .10:
			_regalia((1.0-smoothstep(.0,.10,_post))*.49,1.0)

extends Node2D
# Coordinates are in AstraFxLayer space. All moving effects share one canvas
# and one clock. A hit lights its actual contact point on the first frame.
# There are no timer callbacks, delayed hits, or writes to the game clock.

const PALM := Vector2(66, -186)
const DIAL := Vector2(0, -211)
const ECLIPSE := preload("res://astra_regent/scripts/astra_rp_vd_void.gd")
const COURT := preload("res://astra_regent/scripts/astra_blade_court.gd")
const RAIN := preload("res://astra_regent/scripts/astra_rp_v5b_entry.gd")
var _eclipse: Node2D
var _court: Node2D
var _rain: Node2D
var _rear: Node2D
const MAP_ANCHOR := Vector2(-226, -566)
const GOLD := Color("ffd37c")
const PEARL := Color("fff4d4")
const LILAC := Color("c8afff")
const IRIS := Color("8a62ec")
const ICE := Color("98edff")
const AZURE := Color("4586f8")
const AMBER := Color("ff8e3a")
const INK := Color("17163a")

const DIPPER := [
	Vector2(0, 21), Vector2(91, -28), Vector2(182, -13),
	Vector2(256, 29), Vector2(289, 111), Vector2(403, 114), Vector2(444, 18)
]
const MAX_CONTACTS := 24
const MAUL_PATH := "res://astra_regent/vfx/rp_v3_v5b_maul.png"
const SPALL := preload("res://astra_regent/vfx/rp_v3_vd_spall.png")

# Seven small pooled quads share one shaded sphere material. Projecting a
# 3D noise field onto rotating normals eliminates the longitude seam. The
# lights stay in world space while the cloud bands move over the surface.
const PLANET_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform float phase = 0.0;
varying vec4 seed;
void vertex() {
	seed = COLOR;
}
float grain(vec3 p) {
	p = fract(p * vec3(0.1031, 0.11369, 0.13787));
	p += vec3(dot(p, p.yzx + vec3(19.19)));
	return fract((p.x + p.y) * p.z);
}
float cloud(vec3 p) {
	vec3 c = floor(p);
	vec3 u = fract(p);
	u = u*u*(3.0-2.0*u);
	return mix(mix(mix(grain(c),grain(c+vec3(1.0,0.0,0.0)),u.x),
	               mix(grain(c+vec3(0.0,1.0,0.0)),grain(c+vec3(1.0,1.0,0.0)),u.x),u.y),
	           mix(mix(grain(c+vec3(0.0,0.0,1.0)),grain(c+vec3(1.0,0.0,1.0)),u.x),
	               mix(grain(c+vec3(0.0,1.0,1.0)),grain(c+vec3(1.0,1.0,1.0)),u.x),u.y),u.z);
}
void fragment() {
	vec2 pos = UV * 2.0 - 1.0;
	float d = dot(pos, pos);
	vec3 n = vec3(pos, sqrt(max(0.0, 1.0 - d)));
	float sid = seed.r * 7.0;
	float spin = phase * (0.77 + 0.05*sid) + sid * 2.3;
	vec3 q = n;
	q.xy = mat2(vec2(cos(sid),sin(sid)),vec2(-sin(sid),cos(sid))) * q.xy;
	q.xz = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin))) * q.xz;
	float swirl = cloud(q * 3.5 + vec3(sid));
	float streaks = sin(21.0 * q.y + 5.0*swirl + 0.65*sin(3.0*q.x));
	float mist = 0.55 * swirl + 0.24 * streaks + 0.35 * cloud(q * 10.0 + vec3(swirl));
	vec3 cold = mix(vec3(0.17,0.10,0.44),vec3(0.31,0.61,0.94),seed.b);
	vec3 warm = vec3(1.0,0.52,0.13);
	vec3 body = mix(cold, warm, seed.g);
	vec3 haze = mix(vec3(0.90,0.86,1.0), vec3(1.0,0.94,0.67),seed.g);
	vec3 sun = normalize(vec3(-0.78 + 0.23*sin(spin), -0.68, 0.42+0.25*cos(spin)));
	float diffuse = smoothstep(-0.25, 0.87, dot(n, sun));
	float highlight = pow(max(0.0,dot(n,normalize(sun+vec3(0.0,0.0,1.0)))), 22.0);
	float rim = pow(1.0-n.z, 2.45);
	vec3 col = mix(body, haze, smoothstep(0.3, 0.95, mist));
	col *= 0.24 + diffuse*0.85;
	col += haze * (rim*0.89 + highlight*0.68) + body * 0.19;
	COLOR = vec4(col,seed.a*(1.0-smoothstep(0.89,1.0,d)));
}
"""

class Stroke:
	var id: String
	var target: Vector2
	var origin: Vector2
	var tier: int
	var strength: int
	var step: int = 0
	var primary: bool = true
	var compat: bool = false
	var elapsed: float = 0.0
	var life: float = 0.0
	var first_hit: bool = false

var _casts: Array[Stroke] = []
var _contacts: Array[Stroke] = []
var _bloom: GradientTexture2D

var _maul: Texture2D
var _world_material: ShaderMaterial
var _planets: Array[Sprite2D] = []
func _ready() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.4, 0.7, 1.0])
	gradient.colors = PackedColorArray([
		Color.WHITE, Color(1, 1, 1, 0.78), Color(1, 1, 1, 0.36),
		Color(1, 1, 1, 0.09), Color(1, 1, 1, 0)
	])
	_bloom = GradientTexture2D.new()
	_bloom.width = 96
	_bloom.height = 96
	_bloom.fill = GradientTexture2D.FILL_RADIAL
	_bloom.fill_from = Vector2(0.5, 0.5)
	_bloom.fill_to = Vector2(1.0, 0.5)
	_bloom.gradient = gradient
	if ResourceLoader.exists(MAUL_PATH):
		_maul = load(MAUL_PATH) as Texture2D
	_init_planets()
	_eclipse = ECLIPSE.new()
	_eclipse.name = "AstraEclipse"
	add_child(_eclipse)
	_court = COURT.new()
	_court.name = "AstraCourt"
	add_child(_court)
	_rain = RAIN.new()
	_rain.name = "AstraMeteor"
	add_child(_rain)
	call_deferred("_mount_rear")
	set_process(false)

func _mount_rear() -> void:
	if not is_inside_tree() or is_instance_valid(_rear):
		return
	var actor := get_parent().get_parent()
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	_rear = Node2D.new()
	_rear.name = "AstraNightWings"
	actor.add_child(_rear)
	actor.move_child(_rear,0)
	_eclipse.call("set_back_pass",_rear)

func _exit_tree() -> void:
	if is_instance_valid(_rear):
		_rear.hide()
		_rear.queue_free()
	_rear = null

func begin_cast(card_id: String, aim: Vector2, tier: int, compat: bool, strength: int) -> void:
	if card_id != "void_form":
		_eclipse.call("set_quiet",2.5 if card_id == "seven_stars" else 1.0)
	match card_id:
		"meteor_shower":
			_rain.call("begin_cast",aim,tier,compat)
			return
		"lunar_blast", "void_form":
			_eclipse.call("begin_cast",card_id,aim,tier,compat)
			return
		"sovereign_blade":
			_court.call("begin_cast",aim,tier,compat,strength)
			return
	var e := Stroke.new()
	e.id = card_id
	e.target = aim
	e.origin = PALM
	e.tier = clampi(tier, 0, 2)
	e.strength = strength
	e.compat = compat
	match card_id:
		"seven_stars":
			e.origin = MAP_ANCHOR
			e.life = 0.98
		"heirloom_hammer":
			e.life = 0.78
		_:
			return
	# Do not let duplicate casts leave duplicate persistent gates.
	for old in _casts:
		if old.id == card_id:
			old.life = minf(old.life, old.elapsed + 0.09)
	if _casts.size() >= 6:
		_casts.pop_front()
	_casts.append(e)
	if card_id == "seven_stars" and _world_material != null:
		_sync_planets()
	set_process(true)
	queue_redraw()

func hit(card_id: String, at: Vector2, step: int, primary: bool, tier: int, strength: int) -> void:
	match card_id:
		"meteor_shower":
			_rain.call("hit",at,primary)
			return
		"lunar_blast":
			_eclipse.call("hit",at,step,primary,tier)
			return
		"sovereign_blade":
			_court.call("hit",at,step,primary,tier,strength)
			return
	var e := Stroke.new()
	e.id = card_id
	e.target = at
	e.step = maxi(1, step)
	e.primary = primary
	e.tier = clampi(tier, 0, 2)
	e.strength = strength
	e.origin = PALM
	var gate: Stroke = null
	for i in range(_casts.size() - 1, -1, -1):
		if _casts[i].id == card_id:
			gate = _casts[i]
			break
	if gate != null:
		if gate.compat:
			return
		gate.first_hit = true
		gate.step = e.step
		gate.life = gate.elapsed + (0.72 if card_id == "seven_stars" else 0.54)
	match card_id:
		"seven_stars":
			var base: Vector2 = gate.origin if gate != null else MAP_ANCHOR
			e.origin = base + DIPPER[(e.step - 1) % 7]
			e.life = 0.55
		"heirloom_hammer":
			e.life = 0.89
		_:
			return
	if _contacts.size() >= MAX_CONTACTS:
		_contacts.pop_front()
	_contacts.append(e)
	set_process(true)
	queue_redraw()

func set_void(active: bool, remaining: int, total: int, tier: int) -> void:
	_eclipse.call("set_void",active,remaining,total,tier)

func clear_fx() -> void:
	_casts.clear()
	_contacts.clear()
	for orb in _planets:
		orb.visible = false
	for effect in [_court,_rain,_eclipse]:
		if is_instance_valid(effect):
			effect.call("clear_fx")
	set_process(false)
	queue_redraw()

func _advance(events: Array[Stroke], delta: float) -> void:
	for i in range(events.size() - 1, -1, -1):
		events[i].elapsed += delta
		if events[i].elapsed >= events[i].life:
			events.remove_at(i)

func _process(delta: float) -> void:
	_advance(_casts, delta)
	_advance(_contacts, delta)
	_sync_planets()
	queue_redraw()
	if _casts.is_empty() and _contacts.is_empty():
		set_process(false)

func _draw() -> void:
	for e in _casts:
		_cast(e)
	for e in _contacts:
		_impact(e)

func _alpha(c: Color, a: float) -> Color:
	return Color(c, clampf(a, 0.0, 1.0))

func _glow(p: Vector2, r: float, c: Color, a: float) -> void:
	if a > 0.002 and r > 0.1:
		draw_texture_rect(_bloom, Rect2(p - Vector2.ONE * r, Vector2.ONE * (2.0 * r)), false, _alpha(c, a))

func _spark(p: Vector2, size: float, c: Color, a: float, angle: float = 0.0) -> void:
	var dx := Vector2.from_angle(angle) * size
	var dy := dx.orthogonal() * 1.35
	var s := (dx + dy) * 0.16
	var d := (dx - dy) * 0.16
	draw_colored_polygon(PackedVector2Array([p + dx, p + s, p + dy, p - d, p - dx, p - s, p - dy, p + d]), _alpha(c, a))
	draw_circle(p, maxf(0.8, size * 0.15), _alpha(Color.WHITE, a))

# Project a circular orbit onto a tilted plane. Use partial arcs to keep
# the portrait, damage labels and intent markers legible beneath the effect.
func _orbit(p: Vector2, r: float, squash: float, tilt: float, start_angle: float, sweep: float, c: Color, w: float = 1.5) -> void:
	var arc := PackedVector2Array()
	var segments := clampi(ceili(absf(sweep) * sqrt(r) * 0.86), 5, 72)
	var basis := Vector2.from_angle(tilt) * r
	var minor := basis.orthogonal() * squash
	for i in range(segments + 1):
		var angle := start_angle + sweep * float(i) / float(segments)
		arc.append(p + basis * cos(angle) + minor * sin(angle))
	draw_polyline(arc, c, w, true)

func _ray(start: Vector2, end: Vector2, radius: float, c: Color, a: float) -> void:
	var delta := end - start
	if delta.length_squared() < 1.0 or radius < 0.1 or a < 0.004:
		return
	var n := delta.normalized().orthogonal() * radius
	var middle := start + delta * 0.7
	draw_colored_polygon(PackedVector2Array([start, middle + n, end, middle - n]), _alpha(c, a * 0.27))
	draw_colored_polygon(PackedVector2Array([start, middle + n * 0.41, end, middle - n * 0.41]), _alpha(c, a * 0.84))
	draw_line(start.lerp(end, 0.14), end, _alpha(Color.WHITE, a), maxf(1.0, radius * 0.14), true)

func _burst(p: Vector2, age: float, c: Color, count: int, strength: float, a: float) -> void:
	# Analytic parabolic fragments use fixed samples, never the game's RNG.
	for i in range(count):
		var phi := 2.3999632 * float(i)
		var speed := (185.0 + 198.0 * (0.5 + 0.5 * sin(i * 21.71))) * strength
		var velocity := Vector2(cos(phi), sin(phi) * 0.66 - 0.7) * speed
		var q := p + velocity * age + Vector2.DOWN * (545.0 * age * age)
		if q.y > p.y + 44.0:
			continue
		var v := velocity + Vector2.DOWN * 1090.0 * age
		draw_line(q - v * 0.035, q, _alpha(c, a), 1.15 + float(i % 3), true)
		if i % 4 == 0:
			_spark(q, 4.4, PEARL, a, phi + age * 6.0)

func _cast(e: Stroke) -> void:
	var t := e.elapsed
	var a := clampf((e.life - t) / 0.24, 0.0, 1.0) * (0.66 if e.tier == 0 else 1.0)
	var tint := AMBER if e.id == "heirloom_hammer" else GOLD
	var charge := a * maxf(0.0, 1.0 - t * 1.68)
	if charge > 0.0:
		_glow(PALM, 76.0, tint, charge * 0.62)
		_spark(PALM, 23.0 * charge + 5.0, PEARL, charge, t * 2.2)
		_orbit(PALM, 30.0 + t * 40.0, 0.39, -0.7, t * 6.0, 4.9, _alpha(tint, charge))
	if e.compat and e.id != "void_form":
		return
	match e.id:
		"seven_stars":
			_draw_map(e, a)
		"heirloom_hammer":
			if not e.first_hit:
				_draw_hammer_cast(e, t, a)

func _init_planets() -> void:
	var surface := Shader.new()
	surface.code = PLANET_SHADER
	_world_material = ShaderMaterial.new()
	_world_material.shader = surface
	for i in range(7):
		var orb := Sprite2D.new()
		orb.name = "AstraOrb%d" % i
		orb.material = _world_material
		orb.texture = _bloom
		orb.visible = false
		add_child(orb)
		_planets.append(orb)

func _map_age(e: Stroke) -> float:
	return clampf(e.elapsed - e.life + 0.72, 0.0, 0.72) if e.step >= 7 else 0.0

func _map_point(e: Stroke, i: int, age: float) -> Vector2:
	var p: Vector2 = e.origin + DIPPER[i]
	if age <= 0.055:
		return p
	var center := e.origin + Vector2(222, 43)
	var sink := smoothstep(0.055, 0.285, age)
	return center + (p - center).rotated(sink * 0.75) * (1.0 - sink)

func _radius(e: Stroke, i: int, age: float) -> float:
	var r := 18.5 + float((i * 5) % 7) * 0.95
	if e.step == i + 1:
		r += 6.2
	return r * (1.0 - 0.91 * smoothstep(0.055, 0.285, age))

func _sync_planets() -> void:
	var gate: Stroke = null
	for j in range(_casts.size() - 1, -1, -1):
		if _casts[j].id == "seven_stars":
			gate = _casts[j]
			break
	if gate == null or gate.compat or _map_age(gate) >= 0.285:
		for orb in _planets:
			if orb.visible:
				orb.visible = false
		return
	var age := _map_age(gate)
	var fade := clampf((gate.life - gate.elapsed) / 0.24, 0.0, 1.0)
	_world_material.set_shader_parameter("phase", gate.elapsed)
	for i in range(7):
		var orb := _planets[i]
		var warm := 1.0 if gate.step == i + 1 else (0.72 if gate.step > i else 0.0)
		orb.self_modulate = Color(float(i) / 7.0, warm, float((i * 3) % 7) / 6.0, fade)
		orb.position = _map_point(gate, i, age)
		orb.scale = Vector2.ONE * (_radius(gate, i, age) / 48.0)
		orb.visible = true

func _draw_map(e: Stroke, a: float) -> void:
	var center := e.origin + Vector2(222, 43)
	var rot := e.elapsed * 0.36
	var age := _map_age(e)
	var sink := smoothstep(0.055, 0.285, age)
	var dial := 272.0 - sink * 249.0
	if sink < 1.0:
		_orbit(center, dial, 0.32 + 0.61 * sink, 0.15, rot, 2.46, _alpha(GOLD, a * 0.71), 2.3)
		_orbit(center, dial, 0.32 + 0.61 * sink, 0.15, rot + PI, 2.6, _alpha(GOLD, a * 0.71), 2.3)
		if e.tier > 0:
			_orbit(center, dial - 5.0, 0.32, 0.15, -rot, 5.2 - sink, _alpha(LILAC, a * 0.62))
		var last := e.origin
		for i in range(7):
			var p := _map_point(e, i, age)
			var lit := i < e.step
			var current := i + 1 == e.step
			var shade := GOLD if lit else LILAC
			var radius := _radius(e, i, age)
			if i > 0 and last.distance_squared_to(p) > 1.0:
				draw_line(last, p, _alpha(shade, a * 0.22), 7.0, true)
				draw_line(last, p, _alpha(shade, a * (0.97 if lit else 0.78)), 2.6 if lit else 1.7, true)
			last = p
			_glow(p, radius * 2.9, shade, a * (0.82 if lit else 0.64))
			draw_arc(p, radius, -PI, PI, 32, _alpha(PEARL if lit else LILAC, a * 0.84), 1.6, true)
			var tilt := -0.48 + 0.15 * sin(i + rot)
			var spin := rot * 5.5 + i * 1.41
			var satellite := p + Vector2(cos(spin), -sin(spin) * 0.41).rotated(tilt) * (radius * 1.64)
			_orbit(p, radius * 1.64, 0.41, tilt, spin, 5.36, _alpha(shade, a * 0.93), 1.9)
			if satellite.distance_squared_to(p) > radius * radius:
				_spark(satellite, 4.7 if not current else 9.6, PEARL, a, spin)
			if current:
				_spark(p, radius * 1.41, PEARL, a, rot)
				_glow(p + Vector2(-radius, -3), radius * 0.81, PEARL, a)
	if age > 0.13:
		var flight := maxf(0.0, age - 0.268)
		var explode := 1.0 - exp(-flight * 7.0)
		var intensity := a * smoothstep(0.13, 0.27, age)
		_glow(center, 76.0 + 119.0 * explode, IRIS, intensity)
		_glow(center, 85.0, GOLD, intensity)
		_spark(center, 42.0 + 26.0 * sin(explode * PI), PEARL, intensity, rot)
		if flight > 0.0:
			_orbit(center, 48.0 + 229.0 * explode, 0.38, -0.09, flight, TAU, _alpha(GOLD, intensity), 3.3)
			_orbit(center, 30.0 + 216.0 * explode, 0.52, 0.12, -flight, TAU, _alpha(LILAC, intensity), 2.2)
			var count := 14 + 7 * e.tier
			for i in range(count):
				var d := Vector2.from_angle(i * TAU / count + rot)
				d.y *= 0.41
				var offset := d * (105.0 + 146.0 * absf(sin(i * 3.86))) * explode
				var c := GOLD if i % 2 == 0 else LILAC
				_ray(center + offset * 0.58, center + offset, 5.1, c, intensity)
				_spark(center + offset, 5.7 if i % 4 else 11.0, c, intensity, i + flight)

func _starlance(e: Stroke, p: Vector2, t: float, a: float, quality: int) -> void:
	# Each registered hit arrives in full on its first frame. Only the luminous
	# afterimage recedes up the trail; there are no predicted follow-up strikes.
	var final_blow := e.step == 7
	var energy := (1.0 - smoothstep(0.11, 0.39 if final_blow else 0.31, t)) * a
	if energy <= 0.001:
		return
	var dir := e.origin.direction_to(p)
	var normal := dir.orthogonal()
	var width := (37.0 if final_blow else 26.0) * (1.0 if e.primary else 0.67)
	var head := e.origin.lerp(p, 0.87 * smoothstep(0.01, 0.36, t))
	_ray(head, p, width * 2.1, IRIS if final_blow else AMBER, energy * 0.42)
	_ray(head, p, width * 1.36, GOLD, energy)
	_ray(head, p, width * 0.61, PEARL, energy)
	_glow(p, width * 3.2, PEARL, energy * 0.82)
	for i in range(2 + 2 * quality):
		var side := 1.0 if i % 2 == 0 else -1.0
		var spread := (0.89 + 0.19 * i) * width * side
		var drift := fmod(t * 2.6 + float(i) * 0.29, 0.87)
		var q := head.lerp(p, drift) + normal * spread * sin(drift * PI)
		var back := head.lerp(p, maxf(0.0, drift - 0.18)) + normal * spread * 0.66
		_ray(back, q, 4.0 + float(i % 3), LILAC if i % 3 == 0 else GOLD, energy)
		_spark(q, 5.2, PEARL, energy, dir.angle())
	if e.primary and quality > 0:
		var point := head.lerp(p, minf(0.94, 0.42 + t * 2.4))
		_orbit(point, width * 1.7, 0.29, normal.angle(), t * 4.0, 5.85, _alpha(PEARL, energy), 2.4)

func _star_maul(p:Vector2,angle:float,frame:int,size:float,opacity:float,heat:float) -> void:
	if _maul==null or opacity<.006:return
	var tile := clampi(frame,0,8)
	draw_set_transform(p,angle,Vector2.ONE*size)
	var origin := Vector2(-360.,-674.)
	var core := Vector2(-35.+tile*6.8,-102.)
	_glow(core,379.,Color("ff5b25"),opacity*.7)
	draw_texture_rect_region(_maul,Rect2(origin,Vector2(720.,720.)),Rect2(720.*(tile%3),720.*floorf(tile/3.),720.,720.),Color(1.,1.,1.,opacity))
	_glow(core,160.,Color("ff8e29"),opacity*(.346+.45*heat))
	_glow(core,62.,Color("ffdd91"),opacity*heat*.63)
	_spark(core,21.+63.*heat,PEARL,heat*opacity,.1)
	draw_set_transform(Vector2.ZERO)

func _draw_hammer_cast(e:Stroke,t:float,a:float) -> void:
	var u := smoothstep(.0,.169,t)
	var size := (.52 if e.tier==0 else .84)
	var p := e.target+Vector2(114.*(1.-u),-252.+237.*u)
	var ang := -.89+.602*u
	var core := p+Vector2(0.,-102.*size).rotated(ang)
	for i in range(6+4*e.tier):
		var d := Vector2.from_angle(i*2.399+u*.614)
		var s := core+d*size*(153.+106.*(1.-u)+cos(i*3.59)*43.)
		_ray(s+d*75.,s,4.61,GOLD,a*(1.-u))
		_spark(s,9.,PEARL,a*(1.-u),i)
	_star_maul(p,ang,roundi(u*5.),size*(.73+.27*u),a*smoothstep(.0,.063,t),u)

func _hammer_impact(e:Stroke,p:Vector2,t:float,a:float,quality:int) -> void:
	var size := .52 if quality==0 else .84
	var recoil := 1.-exp(-t*7.9)
	var depart := smoothstep(.393,.86,t)
	var shock := 1.-smoothstep(.028,.293,t)
	var angle := -.288-.28*recoil+.36*depart
	var loc := p+Vector2(-41.*recoil+95.*depart,-38.*recoil-212.*depart*depart)
	var fade := 1.-smoothstep(.27,.807,t)
	var strength := (.74 if quality==0 else 1.)*fade
	if e.primary:
		# Two light paths split off at impact without creating another hit.
		for j in [-1.,1.]:
			var sign_x:float=j
			var last := p
			var v := clampf(t/.57,0.,1.)
			for n in range(1,30):
				var u := n/29.*v
				var q := p+Vector2(sign_x*size*(480.*u+73.*sin(u*PI*1.3)),-size*(820.*u-268.*u*u+116.*sin(PI*u)))
				_ray(last,q,8.*(1.-.6*u),GOLD,strength*.78*u)
				draw_line(last,q,Color(PEARL,strength*u),1.16,true)
				last=q
			_spark(last,18.+8.*sign_x,PEARL,strength,v*3.)
		_star_maul(loc,angle,5+roundi(3.*recoil),size*(1.-.28*depart),strength,shock+.213*fade)
	_glow(p,249.*size,AMBER,shock*.87)
	_ray(p-Vector2(302.*size,0),p+Vector2(302.*size,0),19.,PEARL,shock)
	for i in range(11+9*quality):
		var phi := i*2.399
		var vel := Vector2(sin(phi)*(522.+147.*cos(i*3.61)),-214.-416.*absf(cos(phi*1.94)))*size
		var q := p+t*(vel+Vector2.DOWN*t*722.)
		if q.y>p.y+56.:continue
		var r := size*(5.+4.*(i%5))*fade
		if r<.28:continue
		_ray(q-(vel+Vector2.DOWN*t*1444.)*.079,q,3.3,AMBER,fade)
		draw_set_transform(q,i+t*8.)
		draw_texture_rect_region(SPALL,Rect2(-r,-r,2.*r,2.*r),Rect2(240.*(i%4),240.*floorf((i%12)/4.),240.,240.),Color(1.,.93,.79,fade))
		draw_set_transform(Vector2.ZERO)


func _impact(e: Stroke) -> void:
	var p := e.target
	var t := e.elapsed
	var progress := t / e.life
	var fade := 1.0 - progress
	var shock := maxf(0.0, 1.0 - 3.5 * t)
	var alpha := fade * (0.62 if e.tier == 0 else 1.0)
	var quality := e.tier if e.primary else 0
	var tint := GOLD
	var scale_fx := 1.0
	match e.id:
		"seven_stars":
			tint = PEARL if e.step < 7 else GOLD
			scale_fx = 1.45 if e.step >= 7 else 0.83
			_starlance(e, p, t, alpha, quality)
			if e.step == 7:
				_orbit(p, 25.0 + 105.0 * (1.0 - fade * fade), 0.93, 0.0, t, 5.8, _alpha(PEARL, alpha), 2.0)
		"heirloom_hammer":
			tint = AMBER
			scale_fx = 1.3
			var base := p + Vector2.DOWN * 60.0
			_hammer_impact(e, p, t, alpha, quality)
			_burst(base, t, AMBER, 8 + 5 * quality, 1.2, alpha)
	_glow(p, (79.0 + 52.0 * shock) * scale_fx, tint, alpha * 0.81)
	_spark(p, (27.0 + 45.0 * shock) * scale_fx, PEARL, alpha, -0.23 + t)
	_burst(p, t, tint, 5 + 4 * quality, scale_fx, alpha)

func veil_quiet(seconds: float) -> void:
	if is_instance_valid(_eclipse):_eclipse.call("set_quiet",seconds)

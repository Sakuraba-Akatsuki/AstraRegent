extends Node2D
# R4 · Moon eclipse and the event horizon. Positions are relative to Astra's
# throne. Persistent art is attached only to the supplied rear canvas.
const MOON_TEX := preload("res://astra_regent/vfx/sig_eclipse_moon.png")
const WING_TEX := preload("res://astra_regent/vfx/sig_eclipse_wing.png")
const CLOUD_TEX := preload("res://astra_regent/vfx/sig_firmament.png")
const PEARL := Color("fffae4")
const GOLD := Color("ffd891")
const ICE := Color("94ecff")
const AETHER := Color("a37aff")
const VOID := Color("130e3a")
const PALM := Vector2(66,-186)
const MOON := Vector2(89,-472)
const HALO := Vector2(0,-211)
const EYE := Vector2(0,-414)
const LIMIT := 12

# A physical crater atlas under an animated occluder. The eclipse is driven
# by the cast clock and its rim flares only when a real hit arrives.
const PHASE_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform float veil;
uniform float seconds;
uniform float pulse;
uniform float coverage;
void fragment(){
	vec2 p=(UV-0.5)*3.0;
	float d=length(p);
	float a=atan(p.y,p.x+0.00001);
	vec2 center=vec2(-1.995,0.34)*(1.0-veil)+vec2(-0.095,-0.045);
	float occult=length(p-center);
	float core=smoothstep(0.93,0.965,occult);
	float edge=exp(-abs(d-1.0)*84.0);
	float ring=exp(-abs(occult-0.953)*42.0);
	float rays=0.53+0.20*sin(a*19.0+seconds*1.9)+0.10*sin(a*37.0-seconds*2.7)+0.15*cos(a*8.0+seconds);
	vec3 moon=texture(TEXTURE,clamp(p*0.5+0.5,vec2(0.002),vec2(0.998))).rgb;
	float luster=0.72+0.27*cos(a+0.68);
	vec3 shadow=vec3(0.045,0.032,0.14)+moon*vec3(0.04,0.037,0.076);
	vec3 inside=mix(shadow,moon*(0.88+0.13*pulse),core);
	vec3 gold=vec3(1.0,0.765,0.415);
	vec3 ivory=vec3(1.0,0.965,0.81);
	vec3 band=mix(vec3(0.55,0.62,1.0),gold,veil);
	inside+=ivory*(0.15+0.6*veil)*ring;
	inside+=band*pow(clamp(d,0.0,1.0),8.0)*(0.04+0.64*veil*luster);
	float scatter=exp(-abs(d-1.0)*(12.0-5.2*rays))*(0.8+0.7*pulse);
	float body=1.0-smoothstep(0.986,1.012,d);
	float glow=clamp(scatter*(0.42+rays*0.9)+edge,0.0,1.0)*(1.0-smoothstep(1.30,1.49,d));
	vec3 corona=mix(band,ivory,clamp(edge+0.57*scatter,0.0,1.0));
	vec3 col=mix(corona,inside,body)+ivory*edge;
	COLOR=vec4(col,coverage*max(body,glow));
}
"""

# This bends a small nebula sample through a radial lens. No full-screen grab:
# actors, targeting and the rest of the UI never pass through this shader.
const HORIZON_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float coverage;
uniform float flare;
void fragment(){
	vec2 p=(UV-0.5)*2.0;
	p.y*=0.715;
	float d=length(p);
	float a=atan(p.y,p.x+0.00001);
	float angle=a-0.16*sin(seconds*0.4)-0.125;
	vec2 q=vec2(cos(angle),sin(angle))*d;
	float r=0.304+0.009*sin(seconds*1.1)+0.048*flare;
	float inv=1.0/(d+0.084);
	float warped=angle+inv*0.59-seconds*0.16;
	vec2 uv=vec2(0.56,0.41)+vec2(cos(warped),sin(warped))*vec2(0.38,0.49)*(d-0.041*inv);
	vec3 dust=texture(TEXTURE,clamp(uv,vec2(0.0),vec2(1.0))).rgb;
	float vignette=1.0-smoothstep(0.35,0.68,d);
	float arc=exp(-abs(d-r)*47.0);
	float rim=exp(-abs(d-r)*146.0);
	float heat=exp(-abs(d-r)*10.0);
	float halo=0.68+0.21*cos(3.0*angle+0.91*seconds)+0.11*sin(9.0*angle-0.63*seconds);
	float bend=sqrt(max(0.0,1.0-q.x*q.x*4.81));
	float crest=abs(q.y+0.397*bend);
	float base=abs(q.y-0.336*bend);
	float distant=min(crest,base*1.5);
	float lane=exp(-distant*24.0)*(1.0-smoothstep(0.31,0.48,abs(q.x)));
	float radius=length(vec2(q.x,q.y*6.2));
	float stream=1.0-smoothstep(0.42,1.04,radius);
	float rings=0.67+0.19*cos(radius*83.0+seconds*3.7)+0.14*sin(angle*9.0-seconds*5.0);
	float matter=stream*rings*smoothstep(r-0.032,r+0.012,radius);
	float through=exp(-abs(q.y)*92.0)*(1.0-smoothstep(0.45,1.0,d));
	float mask=smoothstep(r-0.016,r+0.012,d);
	float belt=(matter+lane)*(0.66+0.26*q.x+flare*0.32);
	vec3 violet=vec3(0.49,0.18,1.0);
	vec3 pale=vec3(1.0,0.81,0.95);
	vec3 col=vec3(0.023,0.012,0.071)+mask*(dust*vec3(0.81,0.48,1.28)+violet*heat*halo);
	col+=violet*min(1.35,arc+belt+through*0.57);
	col+=pale*(0.57*rim+0.58*through+0.51*lane+0.27*belt);
	float fade=max(vignette,max(belt*1.36,through));
	COLOR=vec4(col,clamp(coverage*fade,0.0,1.0));
}
"""

class Shot:
	var at: Vector2
	var origin: Vector2
	var age := 0.0
	var step: int
	var tier: int
	var primary: bool

var _moon: Sprite2D
var _hole: Sprite2D
var _wings: Array[Sprite2D] = []
var _bloom: GradientTexture2D
var _phase: ShaderMaterial
var _warp: ShaderMaterial
var _back: Node2D
var _clock := 0.0
var _shots: Array[Shot] = []
var _moontime := 0.0
var _moonlife := 0.0
var _moonpulse := 0.0
var _moonlevel := 1
var _small := false
var _focus := MOON
var _direction := Vector2.RIGHT
var _radius := 0.0
var _strength := 0.0
var _void_active := false
var _opening := 0.0
var _charge := 0.0
var _voidlevel := 1
var _remaining := 0
var _total := 0
var _spent := -1
var _status_age := 0.0
var _quiet := 0.0
var _weight := 0.0

func _material(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

func _ready() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.15,0.38,0.68,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.77),Color(1,1,1,0.36),Color(1,1,1,0.07),Color(1,1,1,0)])
	_bloom = GradientTexture2D.new()
	_bloom.fill = GradientTexture2D.FILL_RADIAL
	_bloom.fill_from = Vector2(0.5,0.5)
	_bloom.fill_to = Vector2(1,0.5)
	_bloom.gradient = gradient
	_bloom.width = 112
	_bloom.height = 112
	_phase = _material(PHASE_SHADER)
	_moon = Sprite2D.new()
	_moon.name = "LunarSyzygy"
	_moon.texture = MOON_TEX
	_moon.material = _phase
	_moon.show_behind_parent = true
	_moon.hide()
	add_child(_moon)
	_warp = _material(HORIZON_SHADER)
	_make_rear()
	_refresh_active()

func _make_rear() -> void:
	var slot: Node2D = _back if is_instance_valid(_back) else self
	for i in range(2):
		var w := Sprite2D.new()
		w.name = "AstralVeil%d" % i
		w.texture = WING_TEX
		w.centered = false
		w.offset = Vector2(-16,-306)
		w.hide()
		slot.add_child(w)
		_wings.append(w)
	_hole = Sprite2D.new()
	_hole.name = "AstraHorizon"
	_hole.texture = CLOUD_TEX
	_hole.material = _warp
	_hole.hide()
	slot.add_child(_hole)

func set_back_pass(layer: Node2D) -> void:
	if _back == layer and is_instance_valid(_hole):
		return
	_back = layer
	if not is_node_ready():
		return
	if not is_instance_valid(_hole):
		_wings.clear()
		_make_rear()
		return
	var slot: Node2D = layer if is_instance_valid(layer) else self
	for w in _wings:
		if w.get_parent() != slot:
			w.reparent(slot,false)
	if _hole.get_parent() != slot:
		_hole.reparent(slot,false)

func _exit_tree() -> void:
	if is_instance_valid(_back):
		for w in _wings:
			if is_instance_valid(w):
				w.queue_free()
		if is_instance_valid(_hole):
			_hole.queue_free()

func set_quiet(seconds: float) -> void:
	if _void_active or _opening > 0.0:
		_quiet = maxf(_quiet,seconds)

func begin_cast(card_id: String, aim: Vector2, tier: int, compat: bool) -> void:
	match card_id:
		"lunar_blast":
			_moontime = 0.0
			_moonlife = 0.99
			_moonpulse = 0.0
			_moonlevel = clampi(tier,0,2)
			_small = compat
			_direction = MOON.direction_to(aim)
			set_quiet(1.13)
			_sync_moon()
		"void_form":
			_voidlevel = clampi(tier,0,2)
			_opening = 1.18
			_quiet = 0.0
			_sync_rear(0.0)
		_:
			return
	_refresh_active()

func hit(at: Vector2, step: int, primary: bool, tier: int) -> void:
	if _small:
		return
	if _moonlife <= 0.0:
		_moontime = 0.25
		_moonlevel = clampi(tier,0,2)
	_moonlife = 0.63
	_moonpulse = 1.0
	if primary:
		_direction = MOON.direction_to(at)
	set_quiet(0.78)
	_sync_moon()
	var e := Shot.new()
	e.tier = clampi(tier,0,2)
	e.step = maxi(1,step)
	e.primary = primary
	e.origin = _focus
	e.at = at
	if _shots.size() >= LIMIT:
		_shots.pop_front()
	_shots.append(e)
	_refresh_active()

func set_void(active: bool,remaining: int,total: int,tier: int) -> void:
	var n := maxi(0,total) if active else 0
	var left := clampi(remaining,0,n)
	var level := clampi(tier,0,2)
	if _void_active == active and _remaining == left and _total == n and _voidlevel == level:
		return
	if _remaining != left or n != _total or active != _void_active:
		_spent = left if active and left < _remaining and _remaining <= n else -1
		_status_age = 0.0
	if active and not _void_active and _opening <= 0.0:
		_charge = 1.0
	_void_active = active
	_remaining = left
	_total = n
	_voidlevel = level
	if is_node_ready():
		_sync_rear(0.0)
	_refresh_active()

func clear_fx() -> void:
	_moonlife = 0.0
	_moontime = 0.0
	_moonpulse = 0.0
	_opening = 0.0
	_charge = 0.0
	_quiet = 0.0
	_weight = 0.0
	_void_active = false
	_remaining = 0
	_total = 0
	_spent = -1
	_small = false
	_shots.clear()
	if is_instance_valid(_moon):
		_moon.hide()
	if is_instance_valid(_hole):
		_hole.hide()
	for w in _wings:
		if is_instance_valid(w):
			w.hide()
	_refresh_active()

func _refresh_active() -> void:
	set_process(_moonlife > 0.0 or _void_active or _opening > 0.0 or not _shots.is_empty())
	queue_redraw()

func _process(delta: float) -> void:
	_clock = fmod(_clock+delta,TAU*800.0)
	_opening = maxf(0.0,_opening-delta)
	_moontime += delta
	_moonlife = maxf(0.0,_moonlife-delta)
	_moonpulse = maxf(0.0,_moonpulse-3.7*delta)
	_status_age += delta
	_quiet = maxf(0.0,_quiet-delta)
	for i in range(_shots.size()-1,-1,-1):
		_shots[i].age += delta
		if _shots[i].age >= 0.45:
			_shots.remove_at(i)
	_sync_moon()
	_sync_rear(delta)
	_refresh_active()

func _sync_moon() -> void:
	_moon.visible = _moonlife > 0.0
	if not _moon.visible:
		return
	var appear := smoothstep(0.0,0.182,_moontime)
	var veil := smoothstep(0.065,0.46,_moontime)*(1.0-0.45*smoothstep(0.0,0.25,0.25-_moonlife))
	_strength = smoothstep(0.0,0.28,_moonlife)*maxf(appear,_moonpulse)*(0.72+0.14*_moonlevel)
	_radius = (55.0 if _small else (97.0+10.5*_moonlevel))*(0.69+0.31*appear+0.043*_moonpulse)
	_focus = (PALM+Vector2(50,-165) if _small else MOON)+Vector2(0,(1.0-appear)*(26.0 if _small else 53.0))
	_moon.position = _focus
	_moon.scale = Vector2.ONE*(_radius*3.0/MOON_TEX.get_width())
	_phase.set_shader_parameter("seconds",_moontime)
	_phase.set_shader_parameter("veil",veil)
	_phase.set_shader_parameter("pulse",_moonpulse)
	_phase.set_shader_parameter("coverage",_strength)

func _sync_rear(_delta: float) -> void:
	if not is_instance_valid(_hole):
		return
	var active := _void_active or _opening > 0.0
	_hole.visible = active
	for w in _wings:
		w.visible = active and is_instance_valid(_back)
	if not active:
		return
	var enter := 1.18-_opening
	_charge = smoothstep(0.0,0.42,enter)
	var surge := sin(PI*smoothstep(0.15,1.14,enter))
	var lift := 0.5+0.5*sin(_clock*1.68)
	var quiet := smoothstep(0.0,0.27,_quiet)
	var share := float(_remaining)/float(maxi(1,_total))
	_weight = _charge*(1.0-quiet*0.82)*(0.68+0.14*_voidlevel)
	if not _void_active:
		_weight *= smoothstep(0.0,0.31,_opening)
	var orbit := (0.79+0.21*share+0.22*surge)*(1.0-quiet*0.34)
	if not is_instance_valid(_back):
		orbit *= 0.70
	var wave := 0.08*sin(_clock*1.65)
	for i in range(2):
		var side := -1.0 if i==0 else 1.0
		var wing := _wings[i]
		wing.position = Vector2(side*13.0,-201.0-7.0*lift)
		wing.rotation = side*(0.035+0.42*(1.0-_charge)-0.11*surge+wave)
		var reach := 0.415+0.065*share+0.025*lift+0.074*surge
		wing.scale = Vector2(side*reach*(0.26+0.74*_charge),reach*(0.61+0.33*_charge))
		wing.modulate = Color(0.93,0.86,1.0,_weight*(0.67+0.24*share+0.13*surge))
	_hole.position = EYE+Vector2(0,6.0*lift+(0.60-0.6*_charge)*151.0)
	_hole.scale = Vector2(400.0/CLOUD_TEX.get_width(),286.0/CLOUD_TEX.get_height())*orbit*(0.32+0.68*_charge)
	_warp.set_shader_parameter("coverage",_weight)
	_warp.set_shader_parameter("seconds",_clock)
	_warp.set_shader_parameter("flare",surge*0.84)

func _light(p: Vector2, r: Vector2, c: Color, a: float) -> void:
	if a > 0.006:
		draw_texture_rect(_bloom,Rect2(p-r,r*2.0),false,Color(c,clampf(a,0.0,1.0)))

func _jewel(p: Vector2, r: float, c: Color, a: float, angle: float) -> void:
	# The final sub-pixel fragments can collapse to identical vertices at 1440p.
	if r < 0.8 or a < 0.008:
		return
	var x := Vector2.from_angle(angle)*r
	var y := x.orthogonal()*1.36
	var s := (x+y)*0.19
	var t := (x-y)*0.19
	draw_colored_polygon(PackedVector2Array([p+x,p+s,p+y,p-t,p-x,p-s,p-y,p+t]),Color(c,clampf(a,0.0,1.0)))

func _draw() -> void:
	if _void_active or _opening>0.0:
		_draw_veil()
	if _moonlife>0.0 and _strength>0.001:
		_draw_crown()
	for e in _shots:
		_draw_beam(e)

func _draw_crown() -> void:
	var a := _strength
	var r := _radius
	var rot := _moontime*0.47
	var launch := _direction.angle()
	var p := _focus+_direction*r*0.991
	var power := maxf(0.0,_moonpulse)
	draw_arc(_focus,r*1.008,0,TAU,90,Color(PEARL,0.82*a),1.8,true)
	draw_arc(_focus,r*1.145,rot,rot+TAU,96,Color(GOLD,0.52*a),1.35,true)
	for i in range(4):
		var angle := PI*0.5*i+rot
		draw_arc(_focus,r*1.206,angle,angle+1.19,32,Color(ICE,a*0.83),2.1,true)
		var bead := _focus+Vector2.from_angle(angle)*r*1.206
		_jewel(bead,7.45,GOLD,a,angle*0.5)
	if _moonlevel>0 and not _small:
		for i in range(48):
			var d := Vector2.from_angle(TAU*i/48.0-rot*0.38)
			var l := 1.168 if i%4!=0 else 1.215
			draw_line(_focus+d*r*1.105,_focus+d*r*l,Color(PEARL,a*0.74),1.2,true)
		# Corona filaments are concentrated at the eclipsed limb.
		for i in range(18):
			var angle := TAU*float(i)/18.0+rot*0.47
			var d := Vector2.from_angle(angle)
			var v := d.orthogonal()
			var length_factor := 1.04+(0.09+0.16*power)*(0.55+0.45*sin(i*2.5+rot*7.0))
			var base := _focus+d*r
			draw_colored_polygon(PackedVector2Array([base+v*3.9,_focus+d*r*length_factor,base-v*3.9]),Color(GOLD,0.65*a))
	_light(p,Vector2.ONE*r*(0.44+0.40*power),GOLD,a)
	_jewel(p,8.0+24.0*power,PEARL,a,launch)
	if power > 0.0:
		var perp := _direction.orthogonal()
		draw_line(p-perp*86.0*power,p+perp*86.0*power,Color(PEARL,power*a),2.4,true)

func _draw_beam(e: Shot) -> void:
	var p := e.at
	var t := e.age
	var a := 1.0-smoothstep(0.04,0.45,t)
	var shut := 1.0-smoothstep(0.095,0.305,t)
	var k := 0.59+0.205*e.tier
	var d := e.origin.direction_to(p)
	var normal := d.orthogonal()
	var reach := e.origin.distance_to(p)
	var start := e.origin+d*minf(85.0,reach*0.27)
	var finish := p+d*minf(120.0,maxf(0.0,-p.y+26.0))
	var width := (13.5+minf(4.0,float(e.step))*1.8)*k*shut
	if width>0.02 and reach>1.0:
		# A core with a chromatic sheath and two traveling helical streams.
		var filigree := normal*width
		for layer in range(4):
			var span := filigree*(3.4 if layer==0 else (1.7 if layer==1 else (0.86 if layer==2 else 0.38)))
			var color := Color(AETHER,0.25) if layer==0 else (Color(ICE,0.58) if layer==1 else (Color(GOLD,0.97) if layer==2 else Color.WHITE))
			color.a*=shut
			var r := start.lerp(p,0.36)
			draw_colored_polygon(PackedVector2Array([start+span*0.26,r+span*0.81,p+span,finish,p-span,r-span*0.81,start-span*0.26]),color)
		draw_line(start,p,Color(PEARL,shut),maxf(1.0,width*0.43),true)
		if e.primary and e.tier>0:
			for side in [-1.0,1.0]:
				var coil := PackedVector2Array()
				for i in range(26):
					var f := float(i)/25.0
					var drift := sin(f*15.3-20.0*t+float(e.step)) * sin(f*PI)
					coil.append(start.lerp(p,f)+normal*drift*width*2.05*float(side))
				draw_polyline(coil,Color(PEARL,0.91*shut),2.65,true)
			for i in range(3):
				var f := fmod(1.7*t+float(i)*0.32,0.89)+0.05
				var mid := start.lerp(p,f)
				draw_set_transform(mid,d.angle(),Vector2(0.27,1))
				draw_arc(Vector2.ZERO,36.0+f*31.0,0,TAU,36,Color(ICE,0.94*shut),3.0,true)
				draw_set_transform(Vector2.ZERO)
	var fade := 1.0-t/0.45
	_light(p,Vector2(147,100)*k,ICE,0.92*a)
	_light(p,Vector2(209,12),PEARL,a*0.8)
	_jewel(p,(47.0+23.0*k)*fade,Color.WHITE,a,d.angle()-0.52)
	draw_arc(p,29.0+80.0*(1.0-fade*fade),-0.61,4.44,47,Color(PEARL,a*0.92),3.1,true)
	for i in range(6+4*e.tier):
		var sign_x := -1.0 if i%2==0 else 1.0
		var speed := Vector2(sign_x*(133.0+296.0*absf(cos(i*2.1))),-120.0-365.0*absf(sin(i*1.23+e.step)))
		var stone := p+speed*t+Vector2.DOWN*(827.0*t*t)
		if stone.y < p.y+45.0:
			_jewel(stone,(4.0+2.0*cos(i*1.33))*fade,ICE if i%3 else GOLD,a,float(i)+t*6.0)

func _draw_veil() -> void:
	var enter := 1.18-_opening
	if _opening>0.0 and _weight>0.005:
		var gather := (1.0-smoothstep(0.3,1.16,enter))*_weight
		for i in range(12+5*_voidlevel):
			var u := clampf(enter*1.6-float(i%7)*0.083,0.0,1.0)
			var angle := float(i)*2.3999+u*u*1.71
			var q := EYE+Vector2.from_angle(angle)*Vector2(1,0.62)*(201.0-140.0*u)
			_jewel(q,6.0+3.0*sin(float(i)*1.73),AETHER if i%3 else PEARL,gather,angle)
	if not _void_active or _total <= 0:
		return
	# Counts always take precedence over the other effects, even during quiet casts.
	var intensity := 0.84+0.16*_charge
	var sweep := 1.0-smoothstep(0.01,0.42,_status_age)
	var r := 147.0
	draw_arc(HALO,r,-2.63,-0.51,63,Color(AETHER,0.68*intensity),2.2,true)
	if _total>24:
		var badge := HALO+Vector2.UP*r
		draw_circle(badge,23.0,Color(VOID,0.97))
		draw_arc(badge,23.0,0.0,TAU,36,Color(GOLD,intensity),1.9,true)
		draw_string(ThemeDB.fallback_font,badge+Vector2(-30,8),str(_remaining),HORIZONTAL_ALIGNMENT_CENTER,60,21,PEARL)
		return
	for i in range(_total):
		var row := floori(float(i)/8.0)
		var cols := mini(8,_total-row*8)
		var a := (float(i%8)-float(cols-1)*0.5)*minf(0.34,1.91/float(cols))
		var p := HALO+Vector2(sin(a),-cos(a))*(r+row*30.0)
		var lit := i<_remaining
		draw_circle(p,14.4,Color(VOID,0.98))
		draw_arc(p,14.4,0.0,TAU,32,Color(GOLD if lit else AETHER,intensity),2.25,true)
		if lit:
			_light(p,Vector2.ONE*(24.0+sweep*15.0),AETHER,0.85*intensity)
			_jewel(p,(10.6+sweep*2.3),PEARL,intensity,a)
		elif i==_spent and sweep>0.0:
			draw_arc(p,13.0+21.0*(1.0-sweep),0.0,TAU,32,Color(AETHER,sweep),2.0,true)
			for j in range(6):
				var dir := Vector2.from_angle(j*PI/3.0+a)
				_jewel(p+dir*(27.0-23.0*sweep),3.5,AETHER,sweep,a)

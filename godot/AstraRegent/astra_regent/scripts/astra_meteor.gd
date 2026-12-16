extends Node2D
# A single high-altitude stream for the cast; the actual damage callbacks locate each impact.
const ROCK := preload("res://astra_regent/vfx/sig_meteor.png")
const DIRECTION := Vector2(-0.505, 0.863)
const ICE := Color("acf7ff")
const SKY := Color("37beff")
const BLUE := Color("4560e5")
const PEARL := Color("fffbdf")
const TRACE := Color("a293ff")
const LOW_LIMIT := -12.0

class Fall:
	var age := 0.0
	var point: Vector2
	var main := true
	var seed := 0.0

var _age := 0.0
var _ttl := 0.0
var _aim := Vector2.ZERO
var _tier := 1
var _hits: Array[Fall] = []
var _flare: GradientTexture2D
var _struck := false
var _compat := false

func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,.11,.30,.59,1.0])
	ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.8),Color(1,1,1,.36),Color(1,1,1,.094),Color(1,1,1,0)])
	_flare = GradientTexture2D.new()
	_flare.gradient = ramp
	_flare.width = 128
	_flare.height = 128
	_flare.fill = GradientTexture2D.FILL_RADIAL
	_flare.fill_from = Vector2(.5,.5)
	_flare.fill_to = Vector2(1,.5)
	clear_fx()

func begin_cast(aim:Vector2,tier:int,compat:bool) -> void:
	_age = 0.0
	_tier = clampi(tier,0,2)
	_aim = aim
	_compat = compat
	_struck = false
	_ttl = .52 if compat else 1.27
	if compat:
		_hits.clear()
	show()
	set_process(true)
	queue_redraw()

func hit(at:Vector2,primary:bool) -> void:
	if _compat:
		return
	_struck = true
	_ttl = _age + 1.04
	var f := Fall.new()
	f.main = primary
	f.point = at
	f.seed = absf(sin(at.x*0.21)) * 9.0
	if _hits.size() >= 10:
		_hits.pop_front()
	_hits.append(f)
	show()
	set_process(true)
	queue_redraw()

func clear_fx() -> void:
	_hits.clear()
	_ttl = 0.0
	_struck = false
	hide()
	set_process(false)

func _process(delta:float) -> void:
	_age += delta
	for i in range(_hits.size()-1,-1,-1):
		_hits[i].age += delta
		if _hits[i].age > 1.03:
			_hits.remove_at(i)
	if _age >= _ttl and _hits.is_empty():
		clear_fx()
		return
	queue_redraw()

func _halo(p:Vector2,r:Vector2,color:Color,alpha:float) -> void:
	if alpha > .001:
		draw_texture_rect(_flare,Rect2(p-r,r*2.0),false,Color(color,clampf(alpha,0,1)))

func _meteor(p:Vector2, r:float, length_px:float, alpha:float, tilt:float) -> void:
	if alpha < .008 or r < .15:
		return
	var dir := DIRECTION.rotated(tilt)
	var phase := p.x*.03 + _age*25.0
	var n := dir.orthogonal()
	var long_side := length_px*(1.05+.07*cos(phase))
	var a := clampf(alpha,0,1)
	_halo(p,Vector2.ONE*r*3.4,SKY,a*.62)
	draw_set_transform(p,dir.angle()-PI*.5,Vector2(r/60.0,long_side/970.0))
	draw_texture_rect(ROCK,Rect2(-160,-970,320,1152),false,Color(1,1,1,a))
	draw_set_transform(Vector2.ZERO)
	if r > 9:
		draw_arc(p,r*1.13,dir.angle()-1.25,dir.angle()+1.25,20,Color(ICE,a),maxf(1.1,r*.081),true)
		for side in [-1.0,1.0]:
			var s:float = float(side)
			var q := p+n*r*s*.82
			var e := q-dir*long_side*(.51+.19*cos(phase+s))
			draw_line(e+n*r*s*.43,q,Color(ICE,a*.57),1.4,true)
		if _tier > 0:
			for j in range(5):
				var m := fmod(j*.21+_age*2.93,.91)
				var v := p-dir*long_side*m+n*r*sin(phase*.41+j*4.4)*(1.0+m)
				draw_line(v,v-dir*(8.0+13*m),Color(PEARL,a*(.92-m)*.76),1.65,true)

func _shower() -> void:
	var opacity := smoothstep(0.0,.13,_age)*smoothstep(0.0,.43,_ttl-_age)
	var far_count := 8+_tier*7
	for i in range(far_count):
		var start := Vector2(-335+fmod(257.34*i,1910.0),-642.0+36.0*sin(i*9.35))
		var drift := fmod(_age*(.96+.052*float(i%6))+.073*i,1.0)
		var p := start+DIRECTION*(drift*(416.0+113.0*sin(i*4.2)))
		var falloff := (1-smoothstep(.62,1.0,drift))*smoothstep(.0,.12,drift)
		if p.x < 128.0 and p.y > -382.0:
			continue
		draw_line(p-DIRECTION*(56.0+float(i%5)*15.0),p,Color(ICE,opacity*falloff*.55),1.1+float(i%3)*.58,true)
		_halo(p,Vector2(11,11),ICE,opacity*falloff*.79)
	# Faster fragments cross the atmospheric stream at different apparent depths.
	var count := 4+_tier*3
	for i in range(count):
		var u := (_age - (.045*float(i%4)+.094*float(i%3)))/(.39+.042*(i%5))
		if u < 0 or u >= 1:
			continue
		var src := Vector2(330.0+fmod(461.0*i,1360.0),-584+53.0*cos(i*4.62))
		var p := src + DIRECTION*(u*(410.0+82.0*sin(i*.9)))
		_meteor(p,6.0+float(i%4)*3.0,126.0+i%5*43,opacity*sin(u*PI)*.95,sin(i*1.7)*.052)
	if not _struck:
		var start := _aim-DIRECTION*533.0
		var u := clampf(_age/.22,0.0,1.0)
		var lead := start.lerp(_aim-DIRECTION*89,u*u)
		_meteor(lead,17.0+u*24,183.0+u*210,opacity*(1.0-smoothstep(.26,.38,_age)),0.0)

func _contact(f:Fall) -> void:
	var p := f.point
	var t := f.age
	var strength := (.67 if _tier==0 else 1.0)* (1.0 if f.main else .86)
	var a := (1.0-smoothstep(.06,.38,t))*strength
	var reach := .96 if f.main else .8
	# The leading edge arrives on the damage frame. Its afterglow burns back up the trail.
	if a > 0:
		var width := (49.0 if f.main else 38.0)*(1.0-smoothstep(.0,.38,t))
		_meteor(p,width,595.0*reach,a,0.0)
		var n := DIRECTION.orthogonal()
		for k in range(4+_tier):
			var s := n*(float(k)-2.4)*23.0*reach
			var q := p-DIRECTION*(267.0+188.0*sin(k*5.46+f.seed))
			draw_line(p+s*.48,q+s,Color(ICE if k%2==1 else TRACE,.62*a),maxf(1.0,4*a),true)
		_halo(p,Vector2(138,132),AZURE_LIGHT,a)
		_halo(p,Vector2(191,19),PEARL,a)
	# Debris has a ballistic path. All secondary fragments belong to this one hit.
	var fan := (8+4*_tier) if f.main else (6+2*_tier)
	for j in range(fan):
		var azimuth := 1.77*j+f.seed
		var v := Vector2(372*sin(azimuth)-131.0,-132.0-294.0*absf(cos(azimuth*1.4)))
		var q := p+v*t+Vector2(0,613*t*t)
		if q.y > LOW_LIMIT or q.y > p.y+55.0:
			continue
		var edge := Vector2.from_angle(azimuth+t*8.1)*(5.0+5.6*absf(sin(j*2.2)))
		var shale := edge.orthogonal()*.53
		var fade := (1.0-t)*strength
		draw_line(q-(v+Vector2.DOWN*1226*t)*.048,q,Color(SKY,fade*.77),3.3,true)
		draw_colored_polygon(PackedVector2Array([q-edge,q+shale,q+edge,q-shale]),Color(BLUE,fade))
		draw_colored_polygon(PackedVector2Array([q-edge,q+shale,q+edge]),Color(ICE,fade))
	var foot := Vector2(p.x,minf(LOW_LIMIT,p.y+55))
	for j in range(2):
		var burn := t-.037*j
		if burn<=0.0 or burn>.55:
			continue
		var size := (1.0-exp(-burn*10.0))*(204.0-j*41.0)*reach
		draw_set_transform(foot,0,Vector2(1,.20))
		draw_arc(Vector2.ZERO,size,.0,TAU,58,Color(ICE if j==0 else TRACE,strength*(1-burn/.55)),6.0,true)
		draw_set_transform(Vector2.ZERO)
	# A low bank of dissipating ionised vapour over the impact, always behind the numbers.
	for j in range(7):
		var y := sin(f.seed+j*5.3)
		var q := foot + Vector2((j-3.0)*(t*48+16),-t*(21+53*absf(y)))
		var radius := Vector2(55+t*87,27+t*59)
		_halo(q,radius,ICE if j%3 else BLUE,clampf(t*4.0,0,1)*maxf(0,1.02-t)*.35*strength)

const AZURE_LIGHT := Color("65cdff")
func _draw() -> void:
	var pulse := (1.0-smoothstep(.12,.52,_age))
	if pulse>0:
		_halo(Vector2(67,-193),Vector2.ONE*49,ICE,pulse*.78)
		draw_arc(Vector2(67,-193),20+_age*90,_age*5.0,_age*5.0+4.92,23,Color(SKY,pulse),2.6,true)
	if _compat:
		return
	_shower()
	for f in _hits:
		_contact(f)

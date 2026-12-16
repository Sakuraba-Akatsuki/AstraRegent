extends Node2D
# Individual event lifetimes. No global timers or engine time-scale changes.
const LION := preload("res://astra_regent/scripts/astra_leo.gd")
const HORSE := preload("res://astra_regent/scripts/astra_pegasus.gd")
const HUNTER := preload("res://astra_regent/scripts/astra_orion.gd")
const MIST := preload("res://astra_regent/vfx/sig_firmament.png")
const STARS := preload("res://astra_regent/vfx/sig_stardust.png")
const SUN := Color("ffb333")
const ICE := Color("78eeff")
const LILAC := Color("b58aff")
const WHITE := Color("fffbe8")
const GOLD := Color("ffcd72")
const PALM := Vector2(64,-189)
const SKY_MAT := """
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D sparks : source_color, filter_linear, repeat_disable;
uniform vec4 light;
uniform vec2 pole;
uniform float clock;
void fragment(){
	vec2 p=UV;
	vec2 d=(p-pole)*vec2(2.74,1.);
	float r=length(d);
	vec2 uv=(p-.5)*.84+.5+vec2(.017*clock,-.017*clock)+d*.022;
	vec3 clouds=texture(TEXTURE,uv).rgb;
	vec4 seed=texture(sparks,(p-.5)*.91+.5-vec2(.019*clock,0.)).rgba;
	float f=dot(clouds,vec3(.23,.42,.35));
	vec3 color=vec3(.017,.019,.083)+clouds*vec3(.34,.36,.62)+light.rgb*pow(f,1.47)*.93;
	color+=seed.rgb*seed.a*(.75+.21*sin(p.x*125.+clock*4.2));
	color+=light.rgb*exp(-4.*r)*.18;
	float mask=smoothstep(.022,.145,p.y)*(1.-smoothstep(.53,1.,p.y));
	COLOR=vec4(color,light.a*mask);
}
"""
# Sample a single moving sky in the apparition's coordinates. The two sides of
# an elbow or a wing then share a flow, even when the individual pieces turn.
const SPIRIT_MAT := """
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D vapor : source_color, filter_linear, repeat_disable;
uniform vec3 hue;
uniform vec3 axis_x;
uniform vec3 axis_y;
uniform vec4 phase;
uniform vec2 source_point;
varying vec2 loc;
void vertex(){
	vec3 world = vec3((MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy,1.);
	loc = vec2(dot(world,axis_x),dot(world,axis_y));
}
void fragment(){
	vec4 ink = COLOR;
	vec2 st = (loc-source_point)*vec2(.00090,.00110);
	float t=phase.x;
	float dist = length(st);
	float reveal = phase.y;
	float drift = phase.z;
	// A moving, torn density boundary. Leading particles and dark folds
	// use one field shared across the shoulder, forearm and hand.
	vec2 uv = vec2(.41,.52)+st*(.81+.24*reveal)+vec2(.09*t,-.031*t);
	vec3 gas = texture(vapor,uv).rgb;
	float density = dot(gas,vec3(.52,.73,.64));
	vec3 filaments = texture(vapor,vec2(.52,.43)+st.yx*1.22+vec2(.02*t-.063*density,.11*t+.083*density)).rgb;
	float billow = dot(filaments,vec3(.61,.55,.57));
	float lane = clamp(.55*density+.45*billow,0.,1.);
	float core = smoothstep(.63,.98,dot(ink.rgb,vec3(.32,.49,.19)));
	float radius = clamp(dist*1.16,0.,.59);
	float boundary = .16+radius+.22*(.58-lane)-.16*core;
	// The impact spark condenses the striking limb even in a short windup.
	float leading = smoothstep(.085,.26,st.x)+.6*smoothstep(.15,.32,st.y);
	boundary -= clamp(leading,0.,1.)*(.14*reveal+.13*step(.001,phase.w));
	float forming = smoothstep(boundary-.26,boundary+.16,reveal);
	float fading = 1.-smoothstep(.17,.62,drift*1.34+radius*.43+.15*st.x-.68*lane-.36*core);
	float sweep = exp(-abs(reveal-boundary)*16.)*(1.-reveal);
	float f = phase.w;
	vec3 color = ink.rgb*(.9+.22*lane+.065*f);
	color += hue*(.18*lane+.055*billow+.33*sweep+.14*drift*lane)*(1.-core);
	color += vec3(.93,.88,.79)*(.12*core*f+.18*sweep);
	float emerge=mix(.03,1.,forming);
	COLOR=vec4(color,ink.a*emerge*fading);
}
"""
# The surrounding gas uses the same sky texture at two scales. It contracts
# onto the moving body, thins at contact, then escapes as the body disperses.
const VOLUME_MAT := """
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform vec3 tint;
uniform vec4 phase;
uniform vec2 origin;
void fragment(){
	vec2 q=(UV-origin)*vec2(1.08,1.);
	float t=phase.x;
	float gather=phase.y;
	float scatter=phase.z;
	float press=phase.w;
	float r=length(q);
	float rot=.13*sin(4.8*t+7.2*r)+.13*(1.-gather);
	float c=cos(rot),s=sin(rot);
	vec2 w=mat2(vec2(c,s),vec2(-s,c))*q;
	float zoom=.54+.59*gather-.45*scatter;
	vec2 v=vec2(.48,.50)+w*zoom+vec2(.08*t,.028*sin(2.5*t));
	vec3 seed=texture(TEXTURE,v).rgb;
	float d=dot(seed,vec3(.54,.87,.65));
	vec2 curl=vec2(.056*sin(w.y*15.+4.*t),.073*(d-.4));
	vec3 cloud=texture(TEXTURE,vec2(.45,.53)+w.yx*1.27+curl+vec2(-.093*t,.09*t)).rgb;
	float d2=dot(cloud,vec3(.65,.68,.58));
	float edge=length((UV-.5)*vec2(1.,.98));
	float mask=(1.-smoothstep(.34,.49,edge));
	float smoke=smoothstep(.08,.89,.81*d+.6*d2);
	float knot=exp(-abs(r-(.40-.32*gather+.25*scatter+.066*d2))*19.);
	float plume=mask*(.52*smoke+.37*smoke*knot+.15*d2);
	float weight=.93-.48*gather+.54*scatter+.12*press;
	vec3 color=mix(vec3(.10,.075,.21),tint,clamp(.33+.83*smoke,0.,1.))+.27*seed+.52*smoke*knot*tint;
	COLOR=vec4(color,COLOR.a*clamp(plume*weight,0.,.85));
}
"""
# Keep immutable shader programs with this script. Only per-cast materials
# own a phase, transforms or texture parameters. No combat nodes are cached.
static func _program(source: String) -> Shader:
	var program := Shader.new()
	program.code=source
	return program

static var _gas_shader := _program(VOLUME_MAT)
static var _sky_shader := _program(SKY_MAT)
static var _body_shader := _program(SPIRIT_MAT)

var _mist: Sprite2D
var _volume: ShaderMaterial
var _points := PackedVector2Array()
var _well := Vector2.ZERO
var _form := 0.0
var _scatter := 0.0
var _spirit: ShaderMaterial
var _rig: Node2D
var _sky: TextureRect
var _glow: GradientTexture2D
var _mode := ""
var _tier := 1
var _compact := false
var _tone := SUN
var _accent := GOLD
var _clock := 0.0
var _land := -1.0
var _live := 0.0
var _side := 1.0
var _size := 1.0
var _target := Vector2.ZERO
var _foot := Vector2.ZERO
var _rest := 0.0
var _chart := PackedVector2Array()
var _links := PackedInt32Array()
var _gain := -1.0
var _amount := 0
var _counter: Control
var _reward_end := PALM
var _expired := false
var _replaced := -1.0
var _front: Node2D
var _trace := OS.get_environment("ASTRA_PREVIEW_TRACE")=="1"

func setup(kind: String, aim: Vector2, tier: int, compact: bool, back: Control) -> void:
	_mode=kind
	_target=aim
	# Choose the open side once per cast. Camera motion cannot flip a live rig.
	var width := maxf(1.0, get_viewport_rect().size.x)
	var opening_x := (get_global_transform_with_canvas() * aim).x
	_side = -1.0 if opening_x < 0.758 * width else 1.0
	_tier=clampi(tier,0,2)
	_compact=compact
	_size=[.76,.88,.97][_tier]
	var ramp := Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.11,.36,.70,1.])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.87),Color(1,1,1,.37),Color(1,1,1,.06),Color(1,1,1,0)])
	_glow=GradientTexture2D.new()
	_glow.gradient=ramp
	_glow.width=96
	_glow.height=96
	_glow.fill=GradientTexture2D.FILL_RADIAL
	_glow.fill_from=Vector2(.5,.5)
	_glow.fill_to=Vector2(1.,.5)
	match kind:
		"leo":
			_tone=SUN
			_accent=Color("ff6426")
			_rest=.89
			_chart=PackedVector2Array([Vector2(-174,36),Vector2(-76,-32),Vector2(40,-5),Vector2(73,64),Vector2(-76,56),Vector2(34,-61),Vector2(80,-112),Vector2(146,-101),Vector2(174,-48)])
			_links=PackedInt32Array([0,1,1,2,2,3,3,4,4,0,4,1,2,5,5,6,6,7,7,8])
			if not compact:
				_rig=LION.new()
		"pegasus":
			_tone=ICE
			_accent=Color("8d85ff")
			_rest=1.04
			_chart=PackedVector2Array([Vector2(-165,-67),Vector2(-65,-99),Vector2(-55,2),Vector2(-160,30),Vector2(13,51),Vector2(89,50),Vector2(167,87),Vector2(159,35),Vector2(16,-91),Vector2(69,-60),Vector2(138,-76),Vector2(52,-20),Vector2(91,2)])
			_links=PackedInt32Array([0,1,1,2,2,3,3,0,2,4,4,5,5,6,6,7,1,8,8,9,9,10,1,11,11,12])
			if not compact:
				_rig=HORSE.new()
		"orion":
			_tone=LILAC
			_accent=Color("ff8e4a")
			_rest=1.26
			_chart=PackedVector2Array([Vector2(-73,-64),Vector2(0,-100),Vector2(66,-83),Vector2(-20,9),Vector2(1,2),Vector2(22,-5),Vector2(-57,94),Vector2(86,80),Vector2(-122,-97),Vector2(-105,-151),Vector2(136,-27),Vector2(164,-88),Vector2(153,35)])
			_links=PackedInt32Array([0,1,1,2,2,5,5,4,4,3,3,0,3,6,6,7,7,5,0,8,8,9,2,10,10,11,10,12])
			if not compact:
				_rig=HUNTER.new()
	if is_instance_valid(_rig):
		_well=Vector2(-38.,-28.) if kind=="leo" else (Vector2(-104.,-31.) if kind=="pegasus" else Vector2(20.,15.))
		if _tier>0:
			_mist=Sprite2D.new()
			_mist.texture=MIST
			_volume=ShaderMaterial.new()
			_volume.shader=_gas_shader
			_volume.set_shader_parameter("tint",Vector3(_tone.r,_tone.g,_tone.b))
			_volume.set_shader_parameter("origin",Vector2(.5,.5))
			_mist.material=_volume
			add_child(_mist)
		add_child(_rig)
		_rig.modulate.a=0.
		if _tier>0:
			_spirit=ShaderMaterial.new()
			_spirit.shader=_body_shader
			_spirit.set_shader_parameter("vapor",MIST)
			_spirit.set_shader_parameter("hue",Vector3(_tone.r,_tone.g,_tone.b))
			_spirit.set_shader_parameter("source_point",_well)
			_rig.material=_spirit
			for layer in _rig.get_children():
				if layer is Sprite2D:
					layer.use_parent_material=true
		if is_instance_valid(back) and _tier>0:
			_sky=TextureRect.new()
			_sky.name="AstraZodiacSky_"+str(get_instance_id())
			_sky.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			_sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
			_sky.texture=MIST
			var mat := ShaderMaterial.new()
			mat.shader=_sky_shader
			mat.set_shader_parameter("sparks",STARS)
			_sky.material=mat
			_sky.hide()
			back.add_child(_sky)
	_front=Node2D.new()
	add_child(_front)
	_front.draw.connect(_draw_front)
	_step()

func impact(where: Vector2, ground: Vector2) -> void:
	if _expired or _land>=0.:
		return
	_target=where
	_foot=ground
	_land=maxf(.105,_clock)
	_step()

func reward(amount: int, local: bool) -> void:
	if _expired or _gain>=0. or not local or amount<1 or _compact:
		return
	_gain=_clock
	_amount=mini(8,amount)
	_counter=null
	_resolve_counter()

func _resolve_counter() -> void:
	if not is_instance_valid(_counter) or not _counter.is_visible_in_tree():
		_counter=null
		for item in get_tree().get_nodes_in_group(&"astra_regent_star_counters"):
			if item is Control and item.get_viewport()==get_viewport() and item.is_visible_in_tree():
				_counter=item
				break
	if is_instance_valid(_counter):
		var xform := get_global_transform_with_canvas().affine_inverse()*_counter.get_global_transform_with_canvas()
		var p := xform*(_counter.size*.5)
		_reward_end=p if p.is_finite() else PALM
	else:
		_reward_end=PALM

func _exit_tree() -> void:
	if is_instance_valid(_sky):
		_sky.hide()
		_sky.queue_free()
	_sky=null
	_counter=null

func retire() -> void:
	if _replaced<0.:
		_replaced=_clock

func abort() -> void:
	if _expired:
		return
	_expired=true
	hide()
	set_process(false)
	if is_instance_valid(_sky):
		_sky.hide()
	queue_free()

func _process(delta: float) -> void:
	_clock+=delta
	var stop := _land+_rest if _land>=0. else .75
	if _compact:
		stop=.37
	if _replaced>=0.:
		stop=minf(stop,_replaced+.18)
	if _gain>=0.:
		stop=maxf(stop,_gain+.98)
		_resolve_counter()
	if _clock>stop:
		abort()
	else:
		_step()

func _step() -> void:
	var dt := _clock-_land if _land>=0. else -1.
	var progress := clampf(dt/_rest,0.,1.)
	var rise := smoothstep(0.,.070,_clock)
	_form=smoothstep(.017,.313,_clock)
	_scatter=smoothstep(.36,.96,progress)
	_live=rise*(1.-smoothstep(.49,.99,progress))
	if _land<0.:
		_live*=1.-smoothstep(.40,.74,_clock)
	if _replaced>=0.:
		_live*=1.-smoothstep(_replaced,_replaced+.17,_clock)
	if is_instance_valid(_rig):
		var z := .36*minf(.96,_clock/.16) if dt<0. else .36+.64*progress
		var approach := 1.-smoothstep(0.,.36,z)
		var back := smoothstep(.41,1.,z)
		var press := sin(clampf(dt*9.,0.,PI))
		var local_to_screen := get_global_transform_with_canvas()
		var facing := Vector2(_side,1.)
		var x := 249.
		var y := 225.
		var tilt := .36
		var size := _size
		match _mode:
			"leo":
				tilt=.355-.34*approach-.23*back
				x=259.+136.*approach+55.*back-18.*press
				y=202.+118.*approach+82.*back-12.*press
			"pegasus":
				tilt=.47-.58*approach-.57*back
				# Leave the vertical strip directly over the hoof clear for
				# the game's damage label. A bright edge carries the kick.
				# Keep the wing clear of the played card in the middle.
				# The forward hoof still drives the last stretch of the arc.
				size*=.9
				x=339.+maxf(0.,.97-_size)*136.+42.*approach+17.*back-6.*press
				y=167.+44.*approach+56.*back-9.*press
			"orion":
				tilt=.084-.26*approach+.044*press-.052*back
				x=227.+53.*approach+14.*back-11.*press
				y=272.+23.*approach+60.*back-22.*press
				size*=1.04
		size*=1.-.24*approach-.16*back
		var root := _target-Vector2(x*_side,y)*_size
		var axis := Vector2.from_angle(tilt)
		# Godot screen coordinates point downwards. Keep the vertical basis
		# upright and mirror only the horizontal component on a left strike.
		_rig.transform=Transform2D(axis*facing*size,Vector2(-axis.y,axis.x)*facing*size,root)
		_rig.call("pose",z,.5+.25*_tier)
		_points=_rig.call("anchors")
		_rig.modulate=Color(1.,1.,1.,_live if _tier>0 else _live*(.13+.87*smoothstep(.03,.19,_clock))*(1.-.86*_scatter))
		if _spirit!=null:
			var basis := _rig.global_transform.affine_inverse()
			_spirit.set_shader_parameter("axis_x",Vector3(basis.x.x,basis.y.x,basis.origin.x))
			_spirit.set_shader_parameter("axis_y",Vector3(basis.x.y,basis.y.y,basis.origin.y))
			var stages := Vector4(_clock,_form,_scatter,maxf(.02,press) if dt>=0. else 0.)
			_spirit.set_shader_parameter("phase",stages)
			_volume.set_shader_parameter("phase",stages)
			var span := Vector2(957.,733.) if _mode!="orion" else Vector2(884.,807.)
			var cloud_scale := span/MIST.get_size()
			_mist.transform=_rig.transform*Transform2D(Vector2(cloud_scale.x,0.),Vector2(0.,cloud_scale.y),_well)
			_mist.modulate.a=_live*(.76 if _tier==1 else 1.)
		if is_instance_valid(_sky):
			var layer := _sky.get_parent() as Control
			if is_instance_valid(layer) and layer.is_inside_tree() and layer.size.x>0. and layer.size.y>0.:
				_sky.size=layer.size*Vector2(1.,.69)
				var focus := _sky.get_global_transform_with_canvas().affine_inverse()*(local_to_screen*root)
				var mat := _sky.material as ShaderMaterial
				mat.set_shader_parameter("light",Vector4(_tone.r,_tone.g,_tone.b,_live*(.44 if _tier==1 else .66)))
				mat.set_shader_parameter("pole",focus/_sky.size)
				mat.set_shader_parameter("clock",_clock)
				_sky.visible=_live>.01
	queue_redraw()
	_front.queue_redraw()

func _light(layer: Node2D, p: Vector2, radius: Vector2, color: Color, energy: float) -> void:
	if energy>.004:
		layer.draw_texture_rect(_glow,Rect2(p-radius,radius*2.),false,Color(color,minf(1.,energy)))

func _star(layer: Node2D, p: Vector2, r: float, angle: float, color: Color, energy: float) -> void:
	if energy<.015 or r<1.:
		return
	var x := Vector2.from_angle(angle)*r
	var y := x.orthogonal()
	var a := (x+y)*.16
	var b := (x-y)*.16
	layer.draw_colored_polygon(PackedVector2Array([p+x,p+a,p+y,p-b,p-x,p-a,p-y,p+b]),Color(color,energy))
	layer.draw_circle(p,r*.16,Color(WHITE,energy))

func _ring(layer: Node2D,p: Vector2,r: Vector2,theta:float,c:Color,w:float) -> void:
	var pts := PackedVector2Array()
	for i in range(49):
		pts.append(p+(Vector2.from_angle(i*TAU/48.)*r).rotated(theta))
	layer.draw_polyline(pts,c,w,true)

func _gather_points(layer: Node2D, strength: float) -> void:
	if _points.is_empty():
		return
	var late := smoothstep(.42,.92,_scatter)
	var ignite := 1.-smoothstep(.29,.91,_form)
	var focus := .34+.64*ignite+.33*late
	var fingertip: Vector2 = _rig.call("tip")
	var tip := _rig.transform*fingertip
	for j in range(_points.size()):
		var p := _rig.transform*_points[j]
		var col := _tone.lerp(WHITE,.24)
		var scale_star := 7.0
		var local_light := focus
		var next := j+1
		match _mode:
			"leo":
				if j==0:
					scale_star=17.
					local_light+=.35
			"pegasus":
				next=next%4
				scale_star=12.
				local_light*=1.-.32*_form
			"orion":
				scale_star=12. if j<3 else 17.
				if j==3:
					col=Color("ff683d")
				if j==2:
					next=-1
		var glow := strength*local_light
		var r := scale_star*(.91+.14*cos(_clock*13.-float(j)*.69))
		if next>=0 and next<_points.size():
			var end := _rig.transform*_points[next]
			layer.draw_line(p,end,Color(col,.43*glow),1.35,true)
		_light(layer,p,Vector2.ONE*(r*3.4),col,.7*glow)
		_star(layer,p,r,.06*_clock,WHITE,glow)
	# Light runs through the moving shoulder and arm. It never triggers damage.
	if _mode=="orion" or _mode=="leo":
		var depart := _rig.transform*_points[3 if _mode=="orion" else 0]
		var t := smoothstep(.06,.23,_clock)
		if t<1.:
			var mid := depart.lerp(tip,.53)+Vector2(-_side*13.,-18.)
			var glint := depart.bezier_interpolate(mid,mid,tip,t)
			_light(layer,glint,Vector2.ONE*62.,_accent,strength*.63)
			_star(layer,glint,15.,.4,WHITE,strength*.95)

func _dust(layer: Node2D, amount: int, strength: float) -> void:
	# Small wakes gather onto the local star anchors. Later, the same grains
	# lose cohesion and drift into the wake. Nothing persists beyond the cast.
	var incoming := 1.-smoothstep(.02,.34,_clock)
	var outgoing := _scatter
	var energy := strength*(incoming+.87*outgoing)
	if energy<.015 or _points.is_empty():
		return
	for k in range(amount):
		var index := k%_points.size()
		var seed := fposmod(k*.618033,1.)
		var a := k*2.39996
		var v := clampf(incoming*(.58+.69*seed)+outgoing*(.72+.62*seed),0.,1.)
		var theta := a+v*(.4+seed*.96)
		var dir := Vector2.from_angle(theta)
		var axis := dir*Vector2(1.,.78)
		var local := _points[index]
		var p := local+axis*(10.+v*(65.+149.*seed))
		p+=Vector2(-173.,-74.)*outgoing
		var head := _rig.transform*p
		var tail := _rig.transform*(p+(axis+dir.orthogonal()*.56)*(4.+seed*23.)*(incoming-outgoing))
		var w := .75+seed*1.85
		var col := _tone.lerp(WHITE,seed)
		layer.draw_line(tail,head,Color(col,.46*energy),w,true)
		layer.draw_circle(head,w,Color(col,.92*energy))
		if k%6==0:
			_light(layer,head,Vector2.ONE*15.,_tone,.54*energy)
			_star(layer,head,4.+seed*4.,a,WHITE,energy)

func _draw() -> void:
	if _compact or not is_instance_valid(_rig) or _live<.008:
		return
	var pos := _rig.position
	var t := _clock
	var intensity := _live*(.66+.17*_tier)
	var center := Vector2(9.,-432.)
	var z := .82+.13*_tier
	var warm := _tone.lerp(WHITE,.26)
	_light(self,pos,Vector2(438.,305.)*_size,_tone,.12*intensity)
	# The distant sign yields to the closer apparition as it materializes.
	var sign_power := intensity*(1.-.55*smoothstep(.06,.27,t))
	var grow := smoothstep(0.,.115,t)
	for j in range(0,_links.size(),2):
		var p := center+_chart[_links[j]]*z
		var q := center+_chart[_links[j+1]]*z
		draw_line(p,p.lerp(q,grow),Color(warm,.75*sign_power),1.54,true)
	for i in range(_chart.size()):
		var p := center+_chart[i]*z
		var major := (_mode=="orion" and i in [3,4,5]) or (_mode=="leo" and i==2) or (_mode=="pegasus" and i<4)
		var r := (14. if major else 7.9)+2.*sin(3.89*i+2.7*t)
		_light(self,p,Vector2.ONE*r*3.4,_tone,sign_power)
		_star(self,p,r,t*.24,WHITE,sign_power*(1.36 if major else 1.))
	if _mode=="pegasus":
		_gather_points(self,intensity)
	if _tier>0:
		# Break the old parallel ribbons into one stream of swarming dust.
		var end := _rig.transform*_well
		var bend := Vector2(72.,-572.)
		var crown := Vector2(534.,-682.)
		for k in range(18+22*_tier):
			var ratio := float(k)/float(18+22*_tier)
			var u := clampf(t*2.17-.74*ratio,0.,1.)
			if u<=.0 or u>=1.:
				continue
			var p := PALM.bezier_interpolate(bend,crown,end,u)
			var shift := Vector2(sin(4.13*k+t*5.),cos(2.41*k+t*6.))*sin(PI*u)*(7.+ratio*25.)
			var a := sin(u*PI)*(1.-ratio*.72)*intensity
			draw_circle(p+shift,1.2+float(k%3)*.8,Color(warm,a))
			if k%5==0:
				_light(self,p+shift,Vector2.ONE*19.,_tone,a*.52)
				_star(self,p+shift,9.-ratio*6.,t,WHITE,a)
	_dust(self,[14,32,56][_tier],intensity)

func _draw_front() -> void:
	var layer := _front
	if _compact:
		var a := sin(clampf(_clock/.37,0.,1.)*PI)
		_light(layer,PALM,Vector2.ONE*72.,_tone,.62*a)
		_star(layer,PALM,42.*a,_clock,_tone,.88*a)
		return
	if not is_instance_valid(_rig):
		return
	var dt := _clock-_land if _land>=0. else -1.
	var joint: Vector2 = _rig.call("tip")
	var hand := _rig.transform*joint
	if _mode!="pegasus" and _live>.008:
		_gather_points(layer,_live)
	if _tier==2 and _scatter>.02:
		_dust(layer,18,_live*.68)
	if dt>=0. and dt<.70:
		var t := dt/.70
		var impact := _live*(1.-smoothstep(.11,.90,t))
		var swing := 1.-pow(1.-t,3.)
		var contact := hand.lerp(_target,.22)
		if dt<.29:
			var a := (1.-smoothstep(.066,.29,dt))*_live
			layer.draw_line(contact,_target,Color(_tone,.26*a),40.,true)
			layer.draw_line(contact,_target,Color(WHITE,a*.92),7.,true)
		_light(layer,_target,Vector2(183.,114.),_tone,.71*impact)
		_light(layer,_target,Vector2(241.,27.),WHITE,.83*impact)
		var tilt := -.30 if _mode=="leo" else (.42 if _mode=="pegasus" else -.11)
		var extent := .76+.12*_tier
		for i in range(2 if _mode=="orion" else 1):
			var size := (47.+168.*swing-i*24.)*extent
			_ring(layer,_target,Vector2(size,size*(.49 if i==0 else .33)),tilt*(1.-2.*i),Color(_tone if i==0 else GOLD,impact*.55),2.1-i*.8)
		var hue := WHITE if _mode!="orion" else GOLD
		_star(layer,_target,61.*impact,tilt,_tone,impact)
		_star(layer,_target,44.*impact,tilt+.63,hue,impact)
		for i in range(8+4*_tier):
			var az := i*2.39996
			var dir := Vector2.from_angle(az)*Vector2(1.,.64)
			var p := _target+dir*(32.+swing*(69.+fposmod(i*89.3,202.)))*extent
			var c := GOLD if i%3==0 else (_accent if i%3==1 else WHITE)
			layer.draw_line(p,p-dir*(12.+(i%6)*7.)*(1.-t),Color(c,impact),1.9+float(i%3),true)
			if i%4==0:
				_star(layer,p,9.*impact,az,c,impact)
		if _mode=="leo" and _tier>0 and dt<.44:
			# One sweep. The three curved trails belong to the same paw.
			var trail := (1.-smoothstep(.08,.43,dt))*_live
			var head := smoothstep(-.10,.13,dt)
			var tail := smoothstep(.03,.44,dt)
			for claw in range(-1,2):
				var gap := float(claw)*22.
				var start := _target+Vector2((-123.+gap)*_side,-118.+gap*.18)
				var mid := _target+Vector2((8.+gap)*_side,-2.)
				var end := _target+Vector2((93.+gap)*_side,49.-gap*.63)
				var prev := start.bezier_interpolate(mid,mid,end,tail)
				for k in range(1,14):
					var u := lerpf(tail,head,float(k)/13.)
					var q := start.bezier_interpolate(mid,mid,end,u)
					var r := .75+4.6*sin(u*PI)
					layer.draw_line(prev,q,Color(_accent,.28*trail),r*2.9,true)
					layer.draw_line(prev,q,Color(GOLD,trail),r,true)
					layer.draw_line(prev,q,Color(WHITE,trail),r*.43,true)
					prev=q
		elif _mode=="pegasus":
			if dt<.36:
				var flare := (1.-smoothstep(.10,.36,dt))*_live
				var normal := hand.direction_to(_target).orthogonal()
				for j in range(-1,2):
					var u := hand+normal*float(j)*9.
					var v := _target+normal*float(j)*32.
					layer.draw_line(u,v,Color(ICE,.67*flare),7.,true)
				_star(layer,hand,40.*flare,.52,WHITE,flare)
			for i in range(3):
				var radius := 186.+i*22.+swing*80.
				var center := _target+Vector2(-_side*.83,-.38)*radius
				var angle := .41 if _side>0 else PI-.41
				layer.draw_arc(center,radius,angle-1.24+t*.38,angle+.52,40,Color(WHITE if i==0 else _tone,impact*.73),3.8-i*1.44,true)
		elif _mode=="orion":
			_ring(layer,_foot,Vector2(44.+224.*swing,7.+44.*swing),.0,Color(GOLD,.64*impact),2.)
			for i in range(8):
				var p := _foot+Vector2((i-3.5)*61.,0.)
				p.y-=absf(sin(azimuth_seed(i)))*175.*sin(t*PI)
				layer.draw_line(p,p+Vector2(2.,27.),Color(GOLD,.83*impact),4.,true)
	if _gain>=0.:
		for i in range(_amount):
			var u := clampf((_clock-_gain-.045*i)/.70,0.,1.)
			if u<=0. or u>=1.:
				continue
			var fade := smoothstep(.0,.08,u)*(1.-smoothstep(.87,1.,u))
			var apex := Vector2(115.-58.*i,-320.-51.*i)
			var start := _target+Vector2((i-2.)*12.,-23.)
			var ctrl := start+Vector2(-81.,-201.-35.*i)
			var prev := start.bezier_interpolate(ctrl,apex,_reward_end,maxf(0.,u-.19))
			for j in range(1,11):
				var p := start.bezier_interpolate(ctrl,apex,_reward_end,maxf(0.,u-.19+.019*j))
				layer.draw_line(prev,p,Color(LILAC,fade*j*.037),2.1+.98*j,true)
				layer.draw_line(prev,p,Color(GOLD,fade*j*.088),.71+.35*j,true)
				prev=p
			_light(layer,prev,Vector2.ONE*45.,GOLD,fade)
			_star(layer,prev,23.,u*TAU,WHITE,fade)

func azimuth_seed(i:int) -> float:
	return i*8.411+1.15

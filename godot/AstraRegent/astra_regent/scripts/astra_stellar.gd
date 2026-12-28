extends Node2D
# Each cast is attached to the Regent VFX layer. Target coordinates are
# supplied by real hit callbacks in the same local canvas, including mirrors.
var COMET: Texture2D:
	get:
		if COMET == null:
			COMET = load("res://astra_regent/vfx/stellar_comet.png") as Texture2D
		return COMET
var JET: Texture2D:
	get:
		if JET == null:
			JET = load("res://astra_regent/vfx/stellar_gamma.png") as Texture2D
		return JET
var SUN: Texture2D:
	get:
		if SUN == null:
			SUN = load("res://astra_regent/vfx/stellar_nova.png") as Texture2D
		return SUN
var CORONA: Texture2D:
	get:
		if CORONA == null:
			CORONA = load("res://astra_regent/vfx/stellar_halo.png") as Texture2D
		return CORONA
var AURORA: Texture2D:
	get:
		if AURORA == null:
			AURORA = load("res://astra_regent/vfx/stellar_aurora.png") as Texture2D
		return AURORA
var ION: Texture2D:
	get:
		if ION == null:
			ION = load("res://astra_regent/vfx/stellar_ion.png") as Texture2D
		return ION
var REMAINS: Texture2D:
	get:
		if REMAINS == null:
			REMAINS = load("res://astra_regent/vfx/stellar_remains.png") as Texture2D
		return REMAINS
var GLACIER: Texture2D:
	get:
		if GLACIER == null:
			GLACIER = load("res://astra_regent/vfx/stellar_world.png") as Texture2D
		return GLACIER
var SHELL: Texture2D:
	get:
		if SHELL == null:
			SHELL = load("res://astra_regent/vfx/stellar_ejecta.png") as Texture2D
		return SHELL
const DUST := preload("res://astra_regent/vfx/sig_stardust.png")
const SKY_CODE := """
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D dust : source_color, filter_linear, repeat_disable;
uniform sampler2D planet : source_color, filter_linear, repeat_disable;
uniform sampler2D shell : source_color, filter_linear, repeat_disable;
uniform vec4 phase;
uniform vec4 layout_data;
uniform float strength;
const float tau=6.28318531;
mat2 roll(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float band(float d,float falloff){return exp(-abs(d)*falloff);}
float spike(float a,float count,float t){return pow(max(0.,cos(a*count+t)),14.);}
void fragment(){
 vec2 uv=UV;
 float t=phase.x;
 
 float recoil=phase.z;
 float after=phase.w;
 float aspect=layout_data.z;
 float kind=layout_data.w;
 vec2 p=(uv-layout_data.xy)*vec2(aspect,1.);
 float r=length(p);
 float theta=atan(p.y,p.x+.00001);
 vec2 flow=vec2(.0);
 if(kind<.5){
  flow=vec2(.032*sin(.91*t+uv.y*3.61),.035*sin(uv.x*17.+t*2.3)+.12*recoil*band(r-.46,11.));
 } else if(kind<1.5){
  flow=p*.11*sin(14.*r+6.*t)*band(r,1.85);
 } else {
  flow=p*((.35+.28*sin(7.*t))*(1.-after)*band(r,2.6)-.26*recoil*band(r-after*.91,8.));
 }
 vec2 sample_uv=(uv-.5)*vec2(.87,.83)+.5+flow;
 vec3 sky=texture(TEXTURE,sample_uv).rgb;
 vec4 stars=texture(dust,(uv-.5)*.89+.5+flow*.88+vec2(t*.015,0.));
 sky+=stars.rgb*stars.a*(.71+.23*sin(t*4.+uv.x*173.));
 if(kind<.5){
  vec2 m=vec2((uv.x-.197)*aspect,uv.y-.426+.013*sin(2.*t));
  float size=.193+.022*recoil;
  vec2 z=roll(.37)*m;
  float d=length(z*vec2(1.,4.1));
  float rings=band(d-size*1.45,280.)+.53*band(d-size*1.68,480.)+.25*band(d-size*1.51,87.);
  vec2 moon_uv=m/(size*2.24)+.5;
  vec4 globe=texture(planet,clamp(moon_uv,vec2(.0),vec2(1.)));
  sky+=vec3(.135,.46,.73)*exp(-14.*abs(length(m)-size));
  sky=mix(sky,globe.rgb,globe.a);
  sky+=vec3(.51,.84,1.)*rings*(z.y>0.?1.:1.-globe.a);
  sky+=vec3(.24,.58,.77)*recoil*band(r-.41-after*.38,28.);
 }else if(kind<1.5){
  float R=.285+.037*sin(t*4.)+.12*recoil;
  float turn=theta+1.41*t;
  float span=band(r-R,28.);
  float lens=band(r-R,375.)+.6*band(r-R*.87,256.)+.49*band(r-R*1.27,265.);
  float tick=step(.44,cos(theta*45.-7.*t));
  float teeth=tick*band(r-R*1.16,133.);
  float waves=band(r-.37-.34*fract(t*1.7),69.)*.34;
  float spokes=spike(turn,9.,0.)*band(r-R*.89,10.)+.19*spike(turn,135.,0.)*span;
  sky=sky*(.7+.39*span)+vec3(.71,1.,.33)*(.7*lens+.86*teeth+.51*spokes+.18*span+waves*recoil);
  sky+=vec3(.32,.88,.7)*band(p.y+sin(p.x*5.-t*7.)*.09,18.)*recoil;
 }else{
  sky*=.58+.45*after-.31*band(t-.28,9.);
  sky+=vec3(.89,.09,.034)*exp(-2.7*r)*(.55+.65*recoil);
  float s=.32+.71*after;
  vec2 q=roll(.16*t)*p*vec2(.84,1.08)/s;
  vec4 smoke=texture(shell,clamp(q*.5+.5,vec2(.0),vec2(1.)));
  sky+=smoke.rgb*smoke.a*(.23+1.21*after);
  sky+=vec3(1.,.42,.24)*band(r-(.22+after*.74),28.)*recoil;
  sky+=vec3(.49,.63,1.)*band(p.y,.0+54.)*recoil;
 }
 float mask=smoothstep(.02,.139,uv.y)*(1.-smoothstep(.56,.99,uv.y));
 COLOR=vec4(sky,mask*strength);
}
"""
static func _create_sky() -> Shader:
	var canvas := Shader.new()
	canvas.code=SKY_CODE
	return canvas
static var _sky_shader := _create_sky()
var _sky: TextureRect
var _sky_material: ShaderMaterial

func _prepare_sky(back: Control) -> void:
	if _tier==0 or _compact or not is_instance_valid(back):
		return
	_sky=TextureRect.new()
	_sky.name="AstraStellarSky_"+str(get_instance_id())
	_sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_sky.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_sky.texture=AURORA if _mode=="comet" else (ION if _mode=="gamma" else REMAINS)
	_sky_material=ShaderMaterial.new()
	_sky_material.shader=_sky_shader
	_sky_material.set_shader_parameter("dust",DUST)
	_sky_material.set_shader_parameter("planet",GLACIER)
	_sky_material.set_shader_parameter("shell",SHELL)
	_sky.material=_sky_material
	_sky.hide()
	back.add_child(_sky)

func _remove_sky() -> void:
	if is_instance_valid(_sky):
		_sky.hide()
		_sky.queue_free()
	_sky=null
	_sky_material=null

func _exit_tree() -> void:
	_remove_sky()

func _sky_step() -> void:
	if not is_instance_valid(_sky):
		return
	var host := _sky.get_parent() as Control
	if not is_instance_valid(host) or not host.is_inside_tree() or host.size.x<=0. or host.size.y<=0.:
		return
	_sky.size=host.size*Vector2(1.,.716)
	var tr := _sky.get_global_transform_with_canvas().affine_inverse()*get_global_transform_with_canvas()
	var origin := _aim if _mode=="comet" else (Vector2(-43.,-221.) if _mode=="gamma" else _focus)
	var pole := (tr*origin)/_sky.size
	var kind := 0. if _mode=="comet" else (1. if _mode=="gamma" else 2.)
	var t := maxf(0.,_clock-_land) if _land>=0. else 0.
	var decay := smoothstep(_end*.57,_end-.03,t)
	var surge := sin(PI*clampf(t/.68,0.,1.))
	_sky_material.set_shader_parameter("phase",Vector4(_clock,t,surge,smoothstep(.035,.82,t)))
	_sky_material.set_shader_parameter("layout_data",Vector4(pole.x,pole.y,_sky.size.x/_sky.size.y,kind))
	_sky_material.set_shader_parameter("strength",_live*(.75 if _tier==1 else .98)*(1.-.92*decay))
	_sky.visible=_live>.01

const WHITE := Color("fffdf6")
const GOLD := Color("ffc679")
const ICE := Color("89edff")
const BLUE := Color("4684f6")
const LIME := Color("cdff75")
const PLASMA := Color("5afeb0")
const HOT := Color("ff6946")
const RED := Color("d62543")
const PALM := Vector2(64.,-189.)
var _mode := ""
var _tier := 1
var _compact := false
var _clock := 0.
var _land := -1.
var _live := 0.
var _hits := 0
var _fall_deadline := .473
var _end := 0.
var _expired := false
var _retire := -1.
var _focus := Vector2.ZERO
var _aim := Vector2.ZERO
var _marks := PackedVector2Array()
var _feet := PackedVector2Array()
var _times := PackedFloat32Array()
var _size := 1.
var _light_map: GradientTexture2D
var _side := 1.
var _spark_color := WHITE
# The cells describe the painted cracks in render.cjs. All vertices and UVs
# use the same projected stellar disc as the texture. No images cut at runtime.
static var _pieces: Array = []
static var _glow: GradientTexture2D

func setup(kind: String, aim: Vector2, tier: int, compact: bool, back: Control = null) -> void:
	_mode=kind
	_compact=compact
	_aim=aim
	_tier=clampi(tier,0,2)
	_size=[.74,.89,1.][_tier]
	_end=1.6 if _mode=="comet" else (1.4 if _mode=="gamma" else 2.4)
	if _tier==0:
		_end*=.68
	_spark_color=ICE if _mode=="comet" else (LIME if _mode=="gamma" else HOT)
	if _glow==null:
		var ramp := Gradient.new()
		ramp.offsets=PackedFloat32Array([0.,.065,.19,.44,.76,1.])
		ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.87),Color(1,1,1,.5),Color(1,1,1,.17),Color(1,1,1,.03),Color(1,1,1,0)])
		_glow=GradientTexture2D.new()
		_glow.gradient=ramp
		_glow.width=144
		_glow.height=144
		_glow.fill=GradientTexture2D.FILL_RADIAL
		_glow.fill_from=Vector2(.5,.5)
		_glow.fill_to=Vector2(1.,.5)
	_light_map=_glow
	var xform := get_global_transform_with_canvas()
	var view := get_viewport_rect().size
	var mark := xform*aim
	_side=-1. if mark.x<view.x*.73 else 1.
	if _mode=="nova" and not _compact:
		if _pieces.is_empty():
			_fragment_disc()
		# Preserve the card lane and sky boundary at the actual canvas scale.
		var aim_x := clampf(mark.x,view.x*.655,view.x*.83)
		_focus=xform.affine_inverse()*Vector2(aim_x,clampf(mark.y-view.y*.33,view.y*.265,view.y*.315))
	_prepare_sky(back)
	queue_redraw()

func launch(budget: float) -> bool:
	if _compact or _expired or _land>=0. or _mode!="comet":
		return false
	_fall_deadline=clampf(_clock+budget,.26,.72)
	return true

func impact(where: Vector2, floor_pt: Vector2) -> void:
	if _expired:
		return
	if _land<0.:
		_land=_clock
		if _mode!="nova":
			_aim=where
	_hits+=1
	_marks.append(where)
	_feet.append(floor_pt)
	_times.append(_clock)
	queue_redraw()

func retire() -> void:
	if _retire<0.:
		_retire=_clock

func abort() -> void:
	if _expired:
		return
	_expired=true
	_remove_sky()
	hide()
	set_process(false)
	queue_free()

func _process(delta: float) -> void:
	_clock+=delta
	var limit := _land+_end if _land>=0. else 1.35
	if _compact:
		limit=.43
	if _retire>=0.:
		limit=minf(_retire+.20,limit)
	if _clock>=limit:
		abort()
		return
	_live=smoothstep(0.,.067,_clock)*(1.-smoothstep(maxf(.074,limit-.22),limit,_clock))
	_sky_step()
	queue_redraw()

func _lamp(pt: Vector2, half_size: Vector2, color: Color, alpha: float) -> void:
	if alpha>.006:
		draw_texture_rect(_light_map,Rect2(pt-half_size,2.*half_size),false,Color(color,minf(1.,alpha)))

func _flare(pt: Vector2, r: float, roll: float, col: Color, a: float) -> void:
	if r<.45 or a<=.005:
		return
	var x := Vector2.from_angle(roll)*r
	var y := x.orthogonal()*.72
	var h := (x+y)*.088
	var k := (x-y)*.088
	draw_colored_polygon(PackedVector2Array([pt+x,pt+h,pt+y,pt-k,pt-x,pt-h,pt-y,pt+k]),Color(col,a))
	draw_circle(pt,r*.119,Color(WHITE,a))

func _loop(p: Vector2, extent: Vector2, rot: float, c: Color, w: float, start: float=0., angle: float=TAU) -> void:
	if c.a<.006 or minf(extent.x,extent.y)<.6:
		return
	var pts := PackedVector2Array()
	var count := maxi(8,ceili(11.*angle))
	for i in range(count+1):
		pts.append(p+(Vector2.from_angle(start+angle*float(i)/count)*extent).rotated(rot))
	draw_polyline(pts,c,w,true)

func _prism(at: Vector2, d: Vector2, size: float, spin: float, alpha: float) -> void:
	if size<.55 or alpha<.006:
		return
	var side := d.orthogonal()*size*(.15+.12*absf(cos(spin)))
	var a := at-d*size
	var b := at+side
	var c := at+d*size*.75
	var e := at-side
	var mid := at+d*size*.18+side*.22*sin(spin)
	draw_colored_polygon(PackedVector2Array([a,b,mid]),Color(ICE,alpha))
	draw_colored_polygon(PackedVector2Array([mid,b,c]),Color(WHITE,alpha))
	draw_colored_polygon(PackedVector2Array([c,e,mid]),Color(BLUE,alpha))
	draw_colored_polygon(PackedVector2Array([mid,e,a]),Color(Color("cbe2ff"),alpha))
	draw_line(e,c,Color(WHITE,alpha),1.25,true)

func _draw() -> void:
	if _expired or _live<.004:
		return
	if _compact:
		var a := _live*(1.-smoothstep(.06,.43,_clock))
		_lamp(PALM,Vector2.ONE*73.,_spark_color,.66*a)
		_flare(PALM,26.,-.2,WHITE,a)
		return
	var dt := _clock-_land if _land>=0. else -1.
	if _tier>0:
		match _mode:
			"comet": _winter(maxf(0.,dt))
			"gamma": _ion_storm(maxf(0.,dt))
			"nova": _implosion(maxf(0.,dt))
	match _mode:
		"comet": _ice_comet(dt)
		"gamma": _gamma_ray(dt)
		"nova": _star_death(dt)

func _ice_comet(dt: float) -> void:
	var arrived := dt>=0.
	var t := maxf(0.,dt)
	# The nucleus continues accelerating until the authoritative impact.
	# Keep clear of the enemy when a slow or interrupted action has not hit.
	var phase := clampf(_clock/_fall_deadline,0.,1.)
	var rush := (.058+.942*(1.-pow(phase,1.62))) if not arrived else 0.
	var tail := _live*(1.-smoothstep(.012,.333,t))
	var a := Vector2(-.578*_side,-.816).normalized()
	var dir := a.rotated(.21*rush*_side)
	var here := _aim+dir*(7.+rush*481.+t*62.)
	var width := _size*1.11*(1.-.47*smoothstep(.018,.36,t))
	var length := (785.-92.*rush)*(1.-.33*smoothstep(.14,.36,t))
	# A cold flick at the throne. The long, turbulent wake resides above the
	# target and follows the changing tangent of the descent.
	var cast := _live*(1.-smoothstep(.08,.36,_clock))
	_lamp(PALM,Vector2.ONE*121.,ICE,.62*cast)
	_flare(PALM,53.,.42,WHITE,cast)
	if tail>.006:
		var offset := dir*length*.29
		_lamp(here+offset,Vector2(361.,271.),BLUE,.35*tail)
		draw_set_transform(here,dir.angle())
		draw_texture_rect(COMET,Rect2(-.092*length,-.18*length*width,length,.36*length*width),false,Color(1.,1.,1.,tail))
		draw_set_transform(Vector2.ZERO)
		_lamp(here,Vector2.ONE*123.*width,ICE,.82*tail)
		_flare(here,55.*width,.13,WHITE,tail)
		for i in range(6+_tier*8):
			var s := fposmod(.7235*i+_clock*.96,1.)
			var p := here+dir*(28.+s*length*.91)+dir.orthogonal()*sin(i*17.43)*(69.+s*142.)*width
			_prism(p,dir.rotated(.48*sin(i*3.94+6.*_clock)),(4.+float(i%8)*2.5)*width,i+_clock*6.,sin(PI*s)*tail)
	if not arrived:
		return
	var p0 := _aim
	var floor_pt := _feet[0]+Vector2.UP*15.
	var splay := 1.-pow(1.-minf(1.,t/.61),3.)
	var hit := _live*(1.-smoothstep(.05,.36,t))
	var fade := _live*(1.-smoothstep(.28,.81,t))
	_lamp(p0,Vector2(233.,127.)*_size,ICE,hit*.93)
	_lamp(p0,Vector2(253.,19.)*_size,WHITE,hit*.89)
	_flare(p0,68.*_size,.26,WHITE,hit)
	_loop(floor_pt,Vector2(23.+184.*splay,5.+27.*splay)*_size,0.,Color(ICE,fade*.91),2.)
	# The crown of frozen shards unfolds from the ground and melts back.
	for i in range(7+_tier*3):
		var frac := float(i)/(6.+3.*_tier)
		var from := floor_pt+Vector2((frac-.5)*236.*_size,8.+sin(i*2.74)*9.)
		var dir2 := Vector2.from_angle(-PI*.5+(frac-.5)*2.27)
		var height := (28.+36.*absf(cos(i*5.33)))*_size*smoothstep(.01,.14,t)*(1.-smoothstep(.27,.76,t))
		_prism(from+dir2*height*.77,dir2,height,i+3.*t,fade*.87)
	for i in range(12+_tier*12):
		var angle := 3.29+fposmod(i*2.4,2.93)
		var speed := 160.+fposmod(i*489.4,481.)
		var flight := 1.-exp(-t*4.)
		var v := Vector2.from_angle(angle)
		var pos := p0+v*(12.+speed*flight*.57)*_size+Vector2.DOWN*490.*t*t
		var energy := fade*(1.-smoothstep(floor_pt.y-9.,floor_pt.y+31.,pos.y))
		_prism(pos,v.rotated(t*(2.1+float(i%6))),_size*(5.+float(i%8)*1.95),angle+t*11.,energy)
		if i%3==0:
			_flare(pos,13.,t*3.,WHITE,energy)

func _lens(at: Vector2, radius: float, axis: float, spin: float, amount: float, detail: bool) -> void:
	if amount<.012 or radius<1.:
		return
	var lens := Vector2(.345*radius,radius)
	_loop(at,lens,axis,Color(PLASMA,.21*amount),14.)
	_loop(at,lens,axis,Color(LIME,.95*amount),3.45)
	_loop(at,lens*.84,axis,Color(WHITE,.74*amount),1.8,spin,PI*1.64)
	for k in range(3):
		var th := spin+TAU*k/3.
		_loop(at,lens*1.11,axis,Color(GOLD if k==1 else ICE,.8*amount),2.4,th,1.38)
		var pos := at+(Vector2.from_angle(th)*lens*1.11).rotated(axis)
		_lamp(pos,Vector2.ONE*26.,LIME,amount*.69)
		_flare(pos,13.,axis,WHITE,amount)
	if detail:
		for j in range(28):
			var p := (Vector2.from_angle(j*TAU/28.-spin*.45)*lens).rotated(axis)
			draw_line(at+p*.86,at+p*(.93 if j%4!=0 else 1.04),Color(WHITE,amount*.56),1.5,true)

func _gamma_ray(dt: float) -> void:
	var t := maxf(dt,0.)
	var wind := smoothstep(0.,.113,_clock)
	var light := _live*(1.-smoothstep(.37,.99,t))
	var source := PALM+Vector2(83.,-104.)
	var axis := source.direction_to(_aim)
	var nor := axis.orthogonal()
	var span := source.distance_to(_aim)
	var roll := axis.angle()
	var lift := _size*(.71+.29*wind)
	var energy := 1.-smoothstep(.17,.48,t)
	_lamp(PALM,Vector2.ONE*80.,LIME,.64*light)
	# The nucleus is suspended above the hand. Two tilted orbital paths
	# close around it before the beam is allowed to cross the room.
	_lamp(source,Vector2.ONE*194.*lift,PLASMA,.69*light)
	_lamp(source,Vector2.ONE*106.*lift,LIME,light)
	_loop(source,Vector2(89.,30.)*lift,roll+.76+.48*_clock,Color(LIME,light*.74),2.5)
	_loop(source,Vector2(96.,25.)*lift,roll-.73-.81*_clock,Color(PLASMA,light*.88),2.2)
	if energy>.001:
		draw_circle(source,29.*lift*energy,Color(WHITE,light*.92))
	_flare(source,75.*lift,.33,WHITE,light)
	for i in range(6+_tier*6):
		var u := fposmod(i*.715-_clock*1.92,1.)
		var dir := Vector2.from_angle(i*2.40+u*.87)
		var pt := source+dir*(26.+u*142.)*lift
		var a := sin(PI*u)*energy*light
		draw_line(pt,pt+dir*(9.+18.*u),Color(PLASMA,.77*a),2.,true)
		if i%3==0:
			_flare(pt,10.,roll,WHITE,a)
	_lens(source+axis*(84.+31.*wind+58.*t),103.*lift,roll,_clock*3.7,light,_tier>0)
	if _tier>0:
		_lens(source+axis*(185.+20.*wind+102.*t),64.*lift,roll+.035,-_clock*5.2,.76*light,false)
	if dt<0.:
		draw_line(source,source+axis*minf(span*.35,231.*wind),Color(WHITE,.72*wind*light),4.,true)
		return
	var blast := (1.-smoothstep(.21,.68,t))*_live
	var beam_w := (117.+9.*sin(67.*t)+24.*exp(-t*13.))*_size*(.24+.76*blast)
	if blast>.005:
		draw_set_transform(source,roll)
		draw_texture_rect(JET,Rect2(0.,-beam_w*.5,span,beam_w),false,Color(1.,1.,1.,blast))
		draw_line(Vector2.ZERO,Vector2(span,0.),Color(WHITE,blast*.93),beam_w*.115,true)
		draw_set_transform(Vector2.ZERO)
		for j in range(2+_tier):
			var prev := source
			for i in range(1,49):
				var s := float(i)/48.
				var y := sin(j*TAU/(2.+_tier)+s*18.2-25.*t)*sin(s*PI)*beam_w*.39
				var p := source+axis*span*s+nor*y
				draw_line(prev,p,Color(GOLD if j==0 else LIME,blast*(.35+.24*sin(s*39.-t*34.))),1.7,true)
				prev=p
		# Streaks ride along the coherent core, with no repeated hit cues.
		for k in range(15+11*_tier):
			var u := fposmod(.673*k+3.26*t,1.)
			var at := source+axis*(u*span)+nor*beam_w*.74*sin(k*7.35)
			draw_line(at-axis*minf(span*u,19.+float(k%7)*11.),at,Color(WHITE if k%4==0 else LIME,sin(u*PI)*blast*.8),1.8,true)
	var wave := 1.-exp(-6.5*t)
	var flash := _live*(1.-smoothstep(.065,.53,t))
	_lamp(_aim,Vector2(202.,168.)*_size,LIME,blast*.86)
	_lamp(_aim,Vector2(17.,219.)*_size,WHITE,.78*flash)
	_flare(_aim,88.*_size,roll,WHITE,flash)
	_loop(_aim,Vector2(18.+63.*wave,22.+168.*wave)*_size,roll,Color(PLASMA,flash*.87),3.5)
	for i in range(15+10*_tier):
		var az := i*2.39996
		var dir := Vector2.from_angle(az)*Vector2(1.,.81)
		var pos := _aim+dir*(16.+wave*(58.+fposmod(127.*i,164.)))*_size+axis*47.*wave
		draw_line(pos-dir*(32.-20.*wave),pos,Color(LIME if i%3 else WHITE,flash),1.5+float(i%3),true)
		if i%4==0:
			_flare(pos,10.,az,GOLD,flash)

static func _fragment_disc() -> void:
	# Construct 38 convex Voronoi cells once in the unit disc's texture space.
	# Bisectors match the procedural crack seeds, including the off-axis rings.
	var sites := PackedVector2Array([Vector2.ZERO])
	for band in range(3):
		var count: int = [7,12,18][band]
		var dist: float = [.285,.597,.903][band]
		for k in range(count):
			var a := TAU*(k+.29*band+.17*sin(8.2*k+9.*band))/count
			sites.append(Vector2.from_angle(a)*(dist+.069*sin(k*3.93+band*5.49)))
	for i in range(sites.size()):
		var seed_pt := sites[i]
		var face := PackedVector2Array([Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)])
		for j in range(sites.size()):
			if i==j or face.is_empty():
				continue
			var other := sites[j]
			var delta := other-seed_pt
			var mid := (seed_pt+other)*.5
			var next := PackedVector2Array()
			var prev := face[face.size()-1]
			var dp := (prev-mid).dot(delta)
			for p in face:
				var dq := (p-mid).dot(delta)
				if (dp<0.)!=(dq<0.):
					next.append(prev.lerp(p,dp/(dp-dq)))
				if dq<0.:
					next.append(p)
				prev=p
				dp=dq
			face=next
		var uvs := PackedVector2Array()
		for corner in face:
			uvs.append((corner+Vector2.ONE)*.5)
		_pieces.append({"center":seed_pt,"vertices":face,"uvs":uvs})

func _fragment(center: Vector2, radius: float, t: float, alpha: float) -> void:
	var progress := smoothstep(.0,.90,t)
	for i in range(_pieces.size()):
		var part: Dictionary=_pieces[i]
		var pt: Vector2=part.center
		var along := pt.normalized() if i>0 else Vector2.from_angle(-1.16)
		var rate := .54+fposmod(3.71*i,.69)
		var p := clampf(t*rate,0.,1.)
		var drift := 1.-pow(1.-p,2.6)
		var shrink := maxf(0.,(1.-.77*drift)*(1.-smoothstep(.4,.93,t)))
		var a := alpha*(1.-smoothstep(.32,.93,t+float(i%4)*.012))
		if shrink<.03 or a<.01:
			continue
		var tilt := .29*drift*sin(i*26.21)
		var offset := along.rotated(tilt)*drift*radius*(1.27+.37*rate)
		offset.y=offset.y*.68+progress*126.*_size
		var base := center+pt*radius+offset
		var res := PackedVector2Array()
		var angle := p*(.36+sin(i*32.)*2.53)
		var x := Vector2.from_angle(angle)
		var y := x.orthogonal()*(.52+.48*cos(p*4.37))
		var vertices: PackedVector2Array=part.vertices
		for vertex in vertices:
			var rel := (vertex-pt)*radius*shrink
			res.append(base+x*rel.x+y*rel.y)
		var uv: PackedVector2Array=part.uvs
		draw_colored_polygon(res,Color(1.,1.-.17*drift,1.-.09*drift,a),uv,SUN)
		if i%4==0 and drift>.04:
			_lamp(base,Vector2.ONE*41.,HOT,a*.55)

func _star_death(dt: float) -> void:
	var hit := dt>=0.
	var t := maxf(dt,0.)
	var grow := smoothstep(0.,.156,_clock)
	var base_radius := 174.*_size
	var squeeze := smoothstep(.0,.104,t)
	var radius := base_radius*(.57+.43*grow-.154*squeeze+.016*sin(17.*_clock))
	var broken := maxf(0.,t-.104)
	var center := _focus+Vector2(0.,-24.*(1.-grow)+11.*squeeze)
	var burst := 1.-exp(-6.*broken)
	var a := _live*(1.-smoothstep(.43,1.12,t))
	var shock := smoothstep(.071,.193,t)*(1.-smoothstep(.193,.67,t))
	var lens := _live*(1.-smoothstep(.21,.78,t))
	# A warm, localized sky wash. The battle floor is never replaced.
	_lamp(center,Vector2(721.,402.)*_size,RED,.54*a)
	_lamp(center,Vector2.ONE*radius*2.1,HOT,.68*lens)
	var corona_size := radius*(1.82+.56*burst+.038*sin(_clock*9.6))
	draw_set_transform(center,-_clock*.26)
	draw_texture_rect(CORONA,Rect2(-Vector2.ONE*corona_size,Vector2.ONE*corona_size*2.),false,Color(1.,.77,.81,lens))
	draw_set_transform(Vector2.ZERO)
	# A few cold jets escape the crust before it fails.
	if hit:
		for i in range(5+_tier*3):
			var th := .27+i*2.39996+sin(3.*i)*.32
			var dir := Vector2.from_angle(th)
			var perp := dir.orthogonal()
			var tip := center+dir*radius*(1.18+.81*burst+.52*sin(i*7.47))
			var wid := 10.+16.*sin(PI*burst)
			var taper := smoothstep(.02,.166,t)*(1.-smoothstep(.21,.58,t))*_live
			draw_colored_polygon(PackedVector2Array([center+perp*wid,tip,center-perp*wid]),Color(ICE,.61*taper))
			draw_line(center,tip,Color(WHITE,.69*taper),2.2,true)
		_lamp(center,Vector2.ONE*200.*_size,BLUE,shock*.95)
	if broken<=0.:
		draw_texture_rect(SUN,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,Color(1.,1.,1.,_live))
	else:
		_fragment(center,radius,broken,a)
	var glare := (.32+.09*sin(_clock*21.))*a+.66*shock
	_lamp(center,Vector2(312.,26.)*_size,ICE,glare)
	_lamp(center,Vector2.ONE*(49.+139.*shock)*_size,ICE,glare)
	_flare(center,(38.+137.*shock)*_size,.17,WHITE,glare)
	if broken>0.:
		var blast_radius := radius*(.75+1.84*burst)
		_loop(center,Vector2(blast_radius,blast_radius*.27),-.17,Color(HOT,.67*shock),5.)
		_loop(center,Vector2(blast_radius*.94,blast_radius*.26),-.17,Color(WHITE,.74*shock),1.8)
	for i in range(16+_tier*21):
		var dir := Vector2.from_angle(i*2.39996+.07*_clock)
		var speed := .63+fposmod(17.28*i,.79)
		var distance := radius*(1.04+speed*((1.-grow)*.98+burst*1.98))
		var pos := center+dir*distance*Vector2(1.,1.-.34*burst)
		var col := HOT if i%5 else GOLD
		var glitter := a*(.61+.35*sin(i*8.21+_clock*13.))
		draw_line(pos,pos-dir*(6.+speed*27.*shock),Color(col,glitter),1.2+float(i%3),true)
		if i%4==0:
			_flare(pos,9.+shock*6.,i,WHITE,glitter)
	# Light travels only to enemies in the real damage batch.
	for i in range(_hits):
		_nova_mark(_marks[i],_feet[i]+Vector2.UP*19.,_clock-_times[i],center,radius)

func _nova_mark(mark: Vector2, ground: Vector2, dt: float, origin: Vector2, radius: float) -> void:
	var power := _live*(1.-smoothstep(.09,.55,dt))
	var f := _live*(1.-smoothstep(.35,.9,dt))
	if f<.003:
		return
	var d := origin.direction_to(mark)
	var x := d.orthogonal()
	var from := origin+d*radius*.91
	var spread := 1.-exp(-6.9*dt)
	var half_width := (28.-21.*spread)*_size
	var shine := power*(1.-smoothstep(.015,.39,dt))
	draw_colored_polygon(PackedVector2Array([from-x*half_width,mark+x*half_width*.12,from+x*half_width]),Color(HOT,.32*shine))
	draw_line(from,mark,Color(GOLD,.79*shine),3.1,true)
	_lamp(mark,Vector2(175.,129.)*_size,HOT,.71*power)
	_lamp(mark,Vector2(130.,18.)*_size,WHITE,power)
	_flare(mark,56.*_size,.16,WHITE,power)
	_loop(ground,Vector2(28.+144.*spread,5.+26.*spread)*_size,0.,Color(HOT,.89*f),2.7)
	_loop(ground,Vector2(12.+125.*spread,3.+20.*spread)*_size,0.,Color(GOLD,.87*power),1.9)
	for i in range(9+5*_tier):
		var axis := Vector2.from_angle(3.32+fposmod(2.39*i,2.84))
		var speed := 78.+fposmod(34.31*i,182.)
		var pt := ground+axis*speed*spread*_size+Vector2.DOWN*dt*dt*203.
		var fade := f*(1.-smoothstep(ground.y-8.,ground.y+21.,pt.y))
		draw_line(pt,pt-axis*(4.+(1.-spread)*58.),Color(GOLD if i%3 else HOT,fade),1.5+float(i%4),true)


# A split in the aurora throws light over the floor. Its angle mirrors the
# incoming comet, and vanishes independently of the local fragments.
func _winter(t: float) -> void:
	var done := _land>=0.
	var a := _live*(1.-smoothstep(.12,1.47,t))
	var cast := smoothstep(.015,.21,_clock)
	var split := _aim+Vector2(-.58*_side,-.815)*462.
	var tilt := -.41*_side
	var intensity := _live*cast*(1.-smoothstep(.03,.59,t))
	var span := 264.*_size*cast
	_lamp(split,Vector2(span*1.46,126.),BLUE,.56*intensity)
	_loop(split,Vector2(span,span*.25),tilt,Color(ICE,.68*intensity),2.7)
	_loop(split,Vector2(span*.82,span*.167),tilt,Color(WHITE,.66*intensity),1.8)
	for j in range(2):
		var prev := split+Vector2(-span,0.).rotated(tilt)
		for i in range(1,33):
			var v := float(i)/32.
			var f := (1. if j==0 else -1.)*sin(v*PI)
			var pos := split+Vector2(span*(2.*v-1.),f*(23.+19.*sin(38.*v+j*17.+_clock*2.))).rotated(tilt)
			draw_line(prev,pos,Color(ICE,.17*intensity),11.,true)
			draw_line(prev,pos,Color(WHITE,.9*intensity),2.6,true)
			prev=pos
	for i in range(16+15*_tier):
		var u := fposmod(i*.3916+.74*_clock,1.)
		var side := -1. if i%2 else 1.
		var pos := split+Vector2((.18+u)*span*side,-sin(PI*u)*(82.+float(i%5)*28.)+98.*u).rotated(tilt)
		_prism(pos,Vector2.from_angle(_clock+i*2.4),_size*(4.+float(i%5)*5.),i+_clock,sin(u*PI)*intensity)
	if not done:
		return
	var ground := _feet[0]-Vector2(0.,17.)
	var fan := 1.-exp(-t*7.)
	for k in range(8+4*_tier):
		var v := Vector2.from_angle(TAU*k/(8.+4.*_tier))*Vector2(1.,.152)
		var prev := ground+v*23.
		for j in range(1,6):
			var pos := ground+v*(28.+(36.+float(k%5)*9.)*j)*fan+Vector2(18.*sin(j*21.+k*9.4),4.*cos(k*2.+j))*fan
			draw_line(prev,pos,Color(ICE,.22*a),5.4,true)
			draw_line(prev,pos,Color(WHITE,.72*a),1.36,true)
			prev=pos
	for i in range(26+29*_tier):
		var s := fposmod(.7921*i,1.)
		var u := clampf(t/(.8+.9*s),0.,1.)
		var p := _aim+Vector2((s-.5)*817.+sin(u*5.+i)*34.,-267.*absf(sin(i*8.13))*sin(u*2.97)+118.*u-28.)
		var energy := a*sin(u*PI)*.96
		if i%4==0:
			_flare(p,(4.+s*9.)*_size,u*4.,WHITE,energy)
		else:
			draw_circle(p,(1.2+1.82*s)*_size,Color(ICE,energy))

func _ion_storm(t: float) -> void:
	var source := PALM+Vector2(83.,-104.)
	var axis := source.direction_to(_aim)
	var wind := smoothstep(0.,.092,_clock)
	var fade := _live*(1.-smoothstep(.18,1.14,t))
	# A broad counter-rotating aperture surrounds the throne.
	var hub := Vector2(-34.,-209.)
	var radius := _size*(162.+105.*wind+32.*t)
	for k in range(3):
		var roll := _clock*(.39+.21*k)*(-1. if k==1 else 1.)
		for j in range(6):
			var th := roll+TAU*j/6.
			var r := radius*(1.+.10*k)
			var p := hub+Vector2.from_angle(th)*r
			draw_arc(hub,r,th,th+.78,25,Color(GOLD if k==1 else PLASMA,fade*(.52-.09*k)),2.5 if k==0 else 1.5,true)
			if k==1:
				_lamp(p,Vector2.ONE*50.,LIME,.64*fade)
				_flare(p,17.,th,WHITE,fade)
	for i in range(14+11*_tier):
		var r := fposmod(.721*i+_clock*1.38,1.)
		var q := hub+Vector2.from_angle(2.41*i+_clock)*radius
		var pos := q.bezier_interpolate(hub+Vector2(70.,-274.),source-axis*64.,source,r)
		_flare(pos,5.+i%7,_clock,LIME,sin(PI*r)*fade)
	if _tier==2:
		_lens(source+axis*(265.+wind*24.+112.*t),53.*_size,axis.angle(),_clock*8.7,.84*fade,false)
	if _land<0.:
		return
	var elapsed := smoothstep(.0,.415,t)
	var ion := smoothstep(0.,.05,t)*(1.-smoothstep(.16,.76,t))*_live
	var shell := _size*(43.+93.*elapsed)
	_lamp(_aim,Vector2.ONE*shell*1.54,PLASMA,.61*ion)
	for i in range(3+_tier*2):
		var th := i*2.4+.93*t
		_loop(_aim,Vector2(shell,.35*shell),th,Color(LIME if i%2 else PLASMA,ion*.72),2.1,i+6.*t,3.62)
		var dir := Vector2.from_angle(th)
		var prev := _aim+dir*17.
		for j in range(1,9):
			var v := j/8.
			var pos := _aim+dir*v*(shell+55.)+dir.orthogonal()*sin(80.*t+51.*j+i)*24.*sin(PI*v)
			draw_line(prev,pos,Color(PLASMA,ion*.36),5.,true)
			draw_line(prev,pos,Color(WHITE,ion*.78),1.62,true)
			prev=pos
	for i in range(3):
		var u := clampf((t-.07*i)/.72,0.,1.)
		var p := _aim-Vector2(0.,u*223.)
		_loop(p,Vector2(234.,61.)*u*_size,.14*sin(_clock*5.),Color(PLASMA,fade*.41*sin(u*PI)),2.5)

func _implosion(t: float) -> void:
	var grow := smoothstep(0.,.19,_clock)
	var collapse := _live*(1.-smoothstep(.01,.31,t))
	var radius := 181.*_size
	var wake := _live*smoothstep(.13,.60,t)*(1.-smoothstep(1.38,2.35,t))
	if wake>.003:
		var span := radius*(1.14+1.6*smoothstep(.08,1.85,t))
		draw_set_transform(_focus,t*.21,Vector2(1.,.61))
		draw_texture_rect(SHELL,Rect2(-span,-span,2.*span,2.*span),false,Color(1.,1.,1.,wake*.81))
		draw_set_transform(Vector2.ZERO)
		_lamp(_focus,Vector2(246.,34.),ICE,wake*.68)
		_flare(_focus,35.*wake,.07,WHITE,wake)
	for i in range(27+25*_tier):
		var u := fposmod(.75832*i+_clock*1.21,1.)
		var q := i*2.39996+1.63*u
		var at := _focus+Vector2(cos(q),.68*sin(q))*radius*(.73+(1.-u)*2.35)
		var dr := Vector2.from_angle(q-.8)
		var a := sin(u*PI)*collapse
		var w := (1.3+float(i%5)*.95)*_size
		draw_line(at,at+dr*(19.+32.*grow),Color(HOT,.67*a),w,true)
		if i%3==0:
			var edge := dr*w*2.45
			var side := edge.orthogonal()*.49
			draw_colored_polygon(PackedVector2Array([at+edge,at-side,at-edge,at+side]),Color(Color("3b1323"),a))
			draw_line(at-edge,at+side,Color(GOLD,a),1.7,true)
	if _land<0.:
		return
	var front := 1.-exp(-4.7*t)
	var surge := _live*(1.-smoothstep(.21,1.04,t))
	for j in range(3):
		var r := radius*(.83+front*(2.28+.34*j))
		_loop(_focus,Vector2(r,r*.48),-.18,Color(GOLD if j==0 else RED,surge*(.56-.09*j)),3.-j*.85)
	for i in range(_hits):
		var mark := _marks[i]
		var dir := _focus.direction_to(mark)
		var side := dir.orthogonal()
		var fire := _live*(1.-smoothstep(.08,.4,maxf(0.,_clock-_times[i])))
		var start := _focus+dir*radius*.66
		for k in range(3):
			var span := (65.-k*27.)*fire
			if span<=.6:
				continue
			var color: Color = [RED,GOLD,WHITE][k]
			draw_colored_polygon(PackedVector2Array([start+side*span,mark+side*span*.24,mark-side*span*.24,start-side*span]),Color(color,fire*(.32+.16*k)))
		_lamp(mark,Vector2(198.,77.),HOT,fire*.87)
		var foot := _feet[i]-Vector2(0.,22.)
		for j in range(6+5*_tier):
			var u := clampf((t-.015*j)/1.13,0.,1.)
			var xy := Vector2((j%2*2.-1.)*(38.+j*13.)*u,-u*(128.+47.*(j%4)))
			var point := foot+xy+Vector2(12.*sin(j+3.*u),0.)
			draw_line(point,point+Vector2(-xy.x*.12,18.),Color(HOT,sin(PI*u)*wake),2.3,true)


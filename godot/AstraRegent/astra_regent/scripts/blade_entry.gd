extends TextureRect
# Preserve the frame immediately before the game draws damage popups. Transform the
# already equipped sword rigidly from its actual hilt into the first 3D camera pose.
const HORIZON:=Vector2(960.,540.)
const HOLD:=.205
var _fx:ShaderMaterial
var _start:=Vector2.ZERO
var _angle:=0.
var _len:=310.
var _to:=Vector2.ZERO
var _age:=0.
var _picked:=false
var _airborne:=false

func take(screen:Viewport,viewport:Vector2,actor:Vector2,shift:float,soft:bool)->bool:
	var snap:=screen.get_texture().get_image()
	if snap==null or snap.is_empty():
		return false
	name="BladeMatch"
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode=TextureRect.STRETCH_SCALE
	texture=ImageTexture.create_from_image(snap)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=20
	size=viewport
	var z:=minf(viewport.x/1920.,viewport.y/1080.)
	var offset:=(viewport-2.*HORIZON*z)*.5
	# Without an equipped sword, seed the glint above the outside of the throne, clear of her eyes.
	_start=(actor-offset)/z+Vector2(118.,-366.)
	_to=Vector2(744.+shift*1920.,422.)
	var sh:=Shader.new()
	sh.code=FileAccess.get_file_as_string("res://astra_regent/show/blade/entry.gdshader")
	_fx=ShaderMaterial.new()
	_fx.shader=sh
	material=_fx
	for sprite in get_tree().get_nodes_in_group(&"astra_party_blades"):
		if not sprite is Sprite2D or sprite.texture==null or sprite.get_viewport()!=screen or not sprite.is_visible_in_tree():
			continue
		var tr:Transform2D=sprite.get_global_transform_with_canvas()
		var h:float=sprite.texture.get_height()
		var p:Vector2=(tr*Vector2(0.,.184*h)-offset)/z
		var span:=h*tr.y.length()/z
		if span<60. or span>830. or not Rect2(-160.,-200.,2240.,1420.).has_point(p):
			continue
		_start=p
		_angle=(-tr.y).angle()
		_len=span
		_picked=true
		_fx.set_shader_parameter("steel",sprite.texture)
		break
	_fx.set_shader_parameter("soft",.67 if soft else 1.)
	_fx.set_shader_parameter("has_blade",1. if _picked else 0.)
	_fx.set_shader_parameter("from_guard",_start)
	_fx.set_shader_parameter("from_length",_len)
	_fx.set_shader_parameter("from_axis",Vector2.from_angle(_angle))
	_fx.set_shader_parameter("extent",viewport/z)
	if OS.get_environment("BLADE_TRACE")=="1":
		print("[BladeShow] handoff source=",_picked," guard=",_start," angle=",_angle," length=",_len," goal=",_to)
	_pose(0.)
	return true

func carries()->bool:
	return _picked

func windup(dt:float)->void:
	# Stay in the actual arena. If the game prevents the kill, this never enters the movie.
	_age=lerpf(_age,HOLD*.67,1.-exp(-minf(dt,.04)*4.8))
	_pose(0.)

func step(dt:float,movie:VideoStreamPlayer)->bool:
	if not _airborne:
		_age=minf(HOLD,_age+minf(dt,.029))
		if _age>=HOLD:
			_airborne=true
			movie.play()
	var f:=movie.stream_position*60. if _airborne else 0.
	_pose(f)
	return f>=14.

func _pose(f:float)->void:
	# Carry the intact blade through the first ten camera keys. On the eleventh
	# exposure the filmed guard and the live weapon share one projected axis.
	var f0:=clampf((_age+f/60.)/(HOLD+11./60.),0.,1.)
	var t:=smoothstep(0.,1.,f0)
	var p:=_start.lerp(_to,t)
	p+=Vector2(148.,-258.)*t*(1.-t)
	var angle:=lerp_angle(_angle,1.638,smoothstep(.06,.96,f0))
	var span:=lerpf(_len,341.,t)+20.*sin(t*PI)
	if f>11.:
		var k:=clampf((f-11.)/3.,0.,1.)
		p+=Vector2(-1.,-69.)*k
		angle=lerpf(1.638,1.55,k)
		span=lerpf(341.,448.,k)
	_fx.set_shader_parameter("guard",p)
	_fx.set_shader_parameter("axis",Vector2.from_angle(angle))
	_fx.set_shader_parameter("blade_length",maxf(88.,span))
	_fx.set_shader_parameter("phase",f0)
	_fx.set_shader_parameter("reveal",smoothstep(10.5,13.5,f))

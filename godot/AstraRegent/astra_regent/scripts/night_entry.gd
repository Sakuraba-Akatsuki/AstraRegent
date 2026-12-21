extends "res://astra_regent/scripts/blade_entry.gd"
# Retain the accepted card's last frame. Stars have their own windup and never
# pick up a forged blade, even if a Sovereign Blade happens to be in the hand.
const PORTAL := "res://astra_regent/show/night/veil.gdshader"

func take(screen:Viewport,viewport:Vector2,actor:Vector2,shift:float,has_soft_fx:bool)->bool:
	var image:=screen.get_texture().get_image()
	if image==null or image.is_empty():
		return false
	name="AstralCrossing"
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode=TextureRect.STRETCH_SCALE
	texture=ImageTexture.create_from_image(image)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=20
	size=viewport
	var sh:=Shader.new()
	sh.code=FileAccess.get_file_as_string(PORTAL)
	_fx=ShaderMaterial.new()
	_fx.shader=sh
	material=_fx
	_fx.set_shader_parameter("aspect",viewport.x/viewport.y)
	_fx.set_shader_parameter("slope",.58 if has_soft_fx else 1.)
	_fx.set_shader_parameter("caster_uv",(actor+Vector2(-19.,-310.)*minf(viewport.x/1920.,viewport.y/1080.))/viewport)
	_fx.set_shader_parameter("elapsed",.035)
	return true

func windup(dt:float)->void:
	_age+=minf(dt,.044)
	_fx.set_shader_parameter("elapsed",_age+.035)

func step(dt:float,movie:VideoStreamPlayer)->bool:
	if not _airborne:
		movie.play()
		_airborne=true
	_age+=minf(.04,dt)
	_fx.set_shader_parameter("elapsed",_age+.035)
	_fx.set_shader_parameter("handoff",smoothstep(.001,.235,movie.stream_position))
	return movie.stream_position>=.251

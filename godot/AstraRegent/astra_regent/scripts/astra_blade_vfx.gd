extends Node
# Sovereign Blade ("星轨圣剑") visual controller for AstraRegent.
# Mounted directly on the game's SovereignBlade scene.

const BLADE_TEX := "res://astra_regent/ui/sovereign_blade.png"
const HALO_TEX := "res://astra_regent/ui/sovereign_halo.png"
const GLOW_TEX := "res://astra_regent/ui/star_flash_glow.png"

const VANILLA_HIDE_NAMES := [
	"Blade", "SteppedFireMix", "Blade2", "BladeOutline2", "BladeOutline",
	"Detail", "BladeGlow", "Hilt", "Hilt2",
	"YellowDots", "middle spike", "SpikeCircle", "SpikeCircle2",
	"Spikes", "Spikes2", "light_small2",
	"SpawnFlamesBack", "SpawnFlames"
]

const ACTION_PARTICLES := [
	"SpineSword/SwordBone/ScaleContainer/ForgeSparks",
	"SpineSword/SwordBone/ScaleContainer/ChargeParticles",
	"SpineSword/SlashParticles",
]

var _applied: bool = false
var _poll: float = 0.0
var _orig_trail_col: Color = Color.WHITE
var _saved_layers: Dictionary = {}
var _original_spine_color: Color
var _saved_particles: Dictionary = {}

var _astra_root: Node2D = null
var _host: Node2D
var _sword: Sprite2D

func _ready() -> void:
	call_deferred("_sync")

func _get_setting(key: String, def_val: Variant) -> Variant:
	var root := get_tree().root
	if root and root.has_meta("astra_regent_settings"):
		var d = root.get_meta("astra_regent_settings")
		if typeof(d) == TYPE_DICTIONARY and d.has(key):
			return d[key]
	return def_val

func _process(delta: float) -> void:
	_poll += delta
	if _poll >= 0.15:
		_poll = 0.0
		_sync()
		if is_instance_valid(_sword) and not is_instance_valid(_host):
			for node in get_tree().get_nodes_in_group(&"astra_cp_hosts"):
				if node is Node2D and node.get_viewport()==get_viewport() and node.get_meta("astra_seat","")==_sword.get_meta("astra_seat",""):
					_host=node
					break
	if not is_instance_valid(_sword) or not is_instance_valid(_astra_root) or not _astra_root.visible:return
	var opacity := 1.
	if is_instance_valid(_host) and _host.is_inside_tree() and _host.get_meta("astra_cp_crowned",false) and not _host.get_meta("astra_cp_acting",false):
		var local := _host.get_global_transform_with_canvas().affine_inverse()*_sword.get_global_transform_with_canvas()
		var margin := absf(local.y.x)*_sword.texture.get_height()*.38
		var dx := absf(local.origin.x)-margin
		var y := local.origin.y
		var crossing := (1.-smoothstep(61.,136.,dx))*smoothstep(-566.,-497.,y)*(1.-smoothstep(-86.,-31.,y))
		opacity=1.-.76*crossing
	_astra_root.modulate.a=move_toward(_astra_root.modulate.a,opacity,delta*7.1)

func _get_scale_container() -> Node2D:
	var root_node := get_parent()
	if root_node == null:
		return null
	var sc := root_node.get_node_or_null("SpineSword/SwordBone/ScaleContainer")
	if sc == null:
		sc = root_node.find_child("ScaleContainer", true, false)
	return sc as Node2D

func _set_native_art(spine: Node, sc: Node2D, hide: bool) -> void:
	if spine is CanvasItem:
		if hide:
			_original_spine_color = spine.self_modulate
			spine.self_modulate = Color(_original_spine_color, 0.0)
		else:
			spine.self_modulate = _original_spine_color
	if sc == null:
		return
	# Forge and attack continue changing visible/emitting on the original nodes.
	# Mask only rendering so toggling back reveals the current, live forge stage.
	for child_name in VANILLA_HIDE_NAMES:
		var child := sc.get_node_or_null(child_name) as CanvasItem
		if child == null:
			continue
		if hide:
			_saved_layers[child_name] = child.visibility_layer
			child.visibility_layer = 0
		elif _saved_layers.has(child_name):
			child.visibility_layer = _saved_layers[child_name]
	if not hide:
		_saved_layers.clear()

func _ensure_astra_visuals(sc: Node2D) -> void:
	if _astra_root != null and is_instance_valid(_astra_root):
		_astra_root.visible = true
		return
	if sc.has_node("AstraBladeRoot"):
		_astra_root = sc.get_node("AstraBladeRoot") as Node2D
		_astra_root.visible = true
		return

	_astra_root = Node2D.new()
	_astra_root.name = "AstraBladeRoot"
	# Inherit the native blade's draw order. The game moves it around its owner
	# during the orbit; the combat UI and its card pickers draw afterwards.
	sc.add_child(_astra_root)

	if ResourceLoader.exists(GLOW_TEX):
		var glow := Sprite2D.new()
		glow.name = "AstraSwordGlow"
		glow.texture = load(GLOW_TEX)
		glow.position = Vector2(0, -340)
		glow.scale = Vector2(0.6, 2.0)
		glow.modulate = Color(0.74, 0.62, 1.0, 0.12)
		_astra_root.add_child(glow)

	if ResourceLoader.exists(HALO_TEX):
		var crest := Sprite2D.new()
		crest.name = "AstraCelestialHalo"
		crest.texture = load(HALO_TEX)
		crest.position = Vector2(0, -55)
		crest.scale = Vector2(0.64, 0.64)
		crest.modulate = Color(1.0, 0.97, 0.90, 0.65)
		_astra_root.add_child(crest)

	if ResourceLoader.exists(BLADE_TEX):
		var sword := Sprite2D.new()
		sword.name = "AstraSwordSprite"
		sword.texture = load(BLADE_TEX)
		sword.position = Vector2(0, -330)
		sword.scale = Vector2(1.58, 1.58)
		sword.set_meta("astra_seat", get_parent().get_meta("astra_seat", ""))
		sword.add_to_group(&"astra_party_blades")
		_sword=sword
		_astra_root.add_child(sword)

func _style_action_particles(root_node: Node, enabled: bool) -> void:
	for path in ACTION_PARTICLES:
		var particles := root_node.get_node_or_null(path) as GPUParticles2D
		if particles == null:
			continue
		if enabled:
			_saved_particles[path] = [particles.amount_ratio, particles.modulate]
			# Forge changes the underlying amount with sword strength.
			particles.amount_ratio *= 0.2
			particles.modulate *= Color(0.84, 0.76, 1.0, 0.55)
		elif _saved_particles.has(path):
			particles.amount_ratio = _saved_particles[path][0]
			particles.modulate = _saved_particles[path][1]
	if not enabled:
		_saved_particles.clear()

func _sync() -> void:
	var want := bool(_get_setting("enable_sovereign_blade", true))
	if want == _applied:
		return

	_applied = want
	var root_node := get_parent()
	if root_node == null:
		return
	var spine := root_node.get_node_or_null("SpineSword")
	var sc := _get_scale_container()
	var trail := root_node.get_node_or_null("Trail")
	_style_action_particles(root_node, want)
	_set_native_art(spine, sc, want)

	if want:
		if sc != null:
			_ensure_astra_visuals(sc)
		if trail is Line2D:
			_orig_trail_col = trail.default_color
			trail.default_color = Color(0.80, 0.72, 1.0, 0.55)
	else:
		if _astra_root != null and is_instance_valid(_astra_root):
			_astra_root.visible = false
		if trail is Line2D:
			trail.default_color = _orig_trail_col

extends Node
# Interactive Energy Orb ("星盘能量核") & Star Counter ("土星环星辰仪") Controller.
# Features:
#   - Swaps orb/star textures to Astra's cosmic astrolabe theme (instantly restores vanilla when disabled)
#   - Left-click drag to reposition, Mouse wheel to zoom (0.6x ~ 1.6x)
#   - Right-click while hovering to cycle 3 VFX quality/brightness tiers (柔和 / 标准 / 华丽)
#   - Persists custom position, scale, and tier to astra_regent_settings.json via C# root callback

@export var widget_mode: String = "energy" # "energy" or "star"

const TIER_NAMES := ["柔和（低）", "标准（中）", "华丽（高）"]

var _target: Control = null
var _vanilla_textures: Dictionary = {}
var _styled_label: Control
var _original_colors: Dictionary = {}
var _saved_constants: Dictionary = {}
var _layer_colors: Dictionary = {}
var _face: TextureRect = null
var _face_filter := CanvasItem.TEXTURE_FILTER_PARENT_NODE
var _face_margins := Vector4.ZERO
var _art_pad := 0.0
var _applied: bool = false
var _dragging: bool = false
var _drag_mouse_start: Vector2 = Vector2.ZERO
var _drag_pos_start: Vector2 = Vector2.ZERO
var _base_offsets: Vector2 = Vector2.ZERO
var _base_scale: Vector2 = Vector2.ONE
var _captured_base: bool = false
var _pending_fit: bool = false
var _saved_offset := Vector2.ZERO
var _last_native_bounds := Rect2()
var _last_fit_pos := Vector2.INF
var _toast_label: Label = null
var _toast_tween: Tween = null
var _poll: float = 0.0
var _sfx: Node = null

func _ready() -> void:
	_target = get_parent() as Control
	if _target == null:
		return
	if widget_mode == "energy":
		var face := _target.get_node_or_null("Layers/Layer4") as Control
		if face!=null:face.add_to_group(&"astra_cp_energy")
	if widget_mode == "star":
		var icon := _target.get_node_or_null("Icon") as Control
		if icon != null:
			icon.add_to_group(&"astra_regent_star_counters")
	_target.visibility_changed.connect(_cancel_drag)
	get_window().focus_exited.connect(_cancel_drag)
	get_viewport().size_changed.connect(_on_viewport_resized, CONNECT_DEFERRED)
	var sfx_script = load("res://astra_regent/scripts/astra_sfx.gd")
	if sfx_script != null:
		_sfx = sfx_script.new()
		add_child(_sfx)
	call_deferred("_init_capture")

func _init_capture() -> void:
	if _target == null:
		return
	# The native energy entry tween starts outside the viewport. The Regent
	# scene's resting offsets are zero, not the first animated sample.
	_base_offsets = Vector2.ZERO if widget_mode == "energy" else Vector2(_target.offset_left, _target.offset_top)
	_base_scale = _target.scale
	_captured_base = true
	_cache_vanilla_textures(_target)
	_sync_state()

func _cache_vanilla_textures(node: Node) -> void:
	# The planet is a nested widget with its own opt-out, not a layer of the dial.
	if node != _target and node.name == &"StarCounter":
		return
	if node is TextureRect:
		_vanilla_textures[node.get_path()] = node.texture
	for c in node.get_children():
		_cache_vanilla_textures(c)

func _get_setting(key: String, def_val: Variant) -> Variant:
	var root := get_tree().root
	if root and root.has_meta("astra_regent_settings"):
		var d = root.get_meta("astra_regent_settings")
		if typeof(d) == TYPE_DICTIONARY and d.has(key):
			return d[key]
	return def_val

func _set_setting(key: String, val: Variant) -> void:
	var root := get_tree().root
	if root and root.has_meta("astra_regent_set_cb"):
		var cb = root.get_meta("astra_regent_set_cb")
		if cb is Callable and cb.is_valid():
			cb.call(key, val)
			return
	if root and root.has_meta("astra_regent_settings"):
		var d = root.get_meta("astra_regent_settings")
		if typeof(d) == TYPE_DICTIONARY:
			d[key] = val

func _load_tex(p: String) -> Texture2D:
	return load(p) if ResourceLoader.exists(p) else null

func _process(delta: float) -> void:
	_poll += delta
	if _poll >= 0.2:
		_poll = 0.0
		_sync_state()
		if _applied and _pending_fit:
			_fit_saved_position()
	# Gentle continuous spin on outer astrolabe ring if applied
	if _applied and _target != null and widget_mode == "star":
		var rings := _target.get_node_or_null("Icon/RotationLayers")
		if rings != null:
			for idx in range(rings.get_child_count()):
				var layer := rings.get_child(idx) as Control
				if layer != null:
					layer.rotation += delta * (0.48 if idx % 2 == 0 else -0.48 * 0.72)
	elif _applied and _target != null and widget_mode == "energy":
		var rot_parent := _target.get_node_or_null("Layers/RotationLayers")
		if rot_parent != null:
			var ch := rot_parent.get_node_or_null("Layer2") as Control
			if ch != null:
				ch.rotation += delta * 0.32

func _sync_state() -> void:
	if _target == null or not _captured_base:
		return
	var opt_key := "enable_energy_orb" if widget_mode == "energy" else "enable_star_counter"
	var want := bool(_get_setting(opt_key, true))
	if _dragging and (not want or not bool(_get_setting("enable_ui_drag_zoom", true))):
		_cancel_drag()
	if want == _applied:
		return
	_applied = want
	if want:
		_apply_astra_textures()
		_apply_saved_transform()
	else:
		_restore_vanilla_textures()
		_target.position = _base_position()
		_target.scale = _base_scale

# Royal energy face and original twin-orbit star counter. Keep the original counters, material response,
# value labels and star anchor. Only the artwork extends past the native 128px box.
func _apply_astra_textures() -> void:
	if widget_mode == "energy":
		_royal_face("Layers/Layer4", "energy_orb_full", 9.0)
		_tint_layer("Layers/Layer1", 0.0)
		_set_tex("Layers/RotationLayers/Layer2", "res://astra_regent/ui/orb_ring_outer.png")
		_tint_layer("Layers/RotationLayers/Layer2", 0.46)
		_tint_layer("Layers/RotationLayers/Layer3", 0.0)
		_tint_layer("Layers/Layer5", 0.0)
		var label := _target.get_node_or_null("Label") as Label
		if label != null:
			_style_label(label, &"font_color", Color("ffefcf"), Color("18112e"))
	else:
		_set_tex("Icon", "res://astra_regent/ui/star_counter_full.png")
		_set_tex("Icon/RotationLayers/Layer1", "res://astra_regent/ui/orb_ring_outer.png")
		_set_tex("Icon/RotationLayers/Layer2", "res://astra_regent/ui/orb_swirl_inner.png")
		var clbl := _target.find_child("CountLabel", true, false)
		if clbl is RichTextLabel:
			_style_label(clbl, &"default_color", Color(1.0, 0.97, 0.90), Color(0.18, 0.14, 0.46))

func _tint_layer(rel_path: String, alpha: float) -> void:
	var rect := _target.get_node_or_null(rel_path) as TextureRect
	if rect == null:
		return
	_layer_colors[rect] = rect.self_modulate
	rect.self_modulate.a = alpha

func _royal_face(rel_path: String, name_part: String, padding: float) -> void:
	var rect := _target.get_node_or_null(rel_path) as TextureRect
	if rect == null:
		return
	_face = rect
	_art_pad = padding
	_face_filter = rect.texture_filter
	_face_margins = Vector4(rect.offset_left, rect.offset_top, rect.offset_right, rect.offset_bottom)
	_set_tex(rel_path, "res://astra_regent/ui/" + name_part + ".png")
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.offset_left -= padding
	rect.offset_top -= padding
	rect.offset_right += padding
	rect.offset_bottom += padding

func _style_label(label: Control, fill_key: StringName, fill: Color, outline: Color) -> void:
	_styled_label = label
	for key: StringName in [fill_key, &"font_outline_color"]:
		_original_colors[key] = label.get_theme_color(key) if label.has_theme_color_override(key) else null
	label.add_theme_color_override(fill_key, fill)
	label.add_theme_color_override(&"font_outline_color", outline)
	# The original star dial keeps the game's native text weight and shadow.
	if widget_mode == "star":
		return
	for key: StringName in [&"outline_size", &"shadow_outline_size", &"shadow_offset_x", &"shadow_offset_y"]:
		_saved_constants[key] = label.get_theme_constant(key) if label.has_theme_constant_override(key) else null
	label.add_theme_constant_override(&"outline_size", 5)
	label.add_theme_constant_override(&"shadow_outline_size", 2)
	label.add_theme_constant_override(&"shadow_offset_x", 1)
	label.add_theme_constant_override(&"shadow_offset_y", 2)

func _set_tex(rel_path: String, tex_res: String) -> void:
	var n := _target.get_node_or_null(rel_path)
	if n is TextureRect:
		var t := _load_tex(tex_res)
		if t != null:
			n.texture = t

func _restore_vanilla_textures() -> void:
	if is_instance_valid(_face):
		_face.offset_left = _face_margins.x
		_face.offset_top = _face_margins.y
		_face.offset_right = _face_margins.z
		_face.offset_bottom = _face_margins.w
		_face.texture_filter = _face_filter
	_face = null
	for rect in _layer_colors:
		if is_instance_valid(rect):
			rect.self_modulate = _layer_colors[rect]
	_layer_colors.clear()
	if is_instance_valid(_styled_label):
		for key: StringName in _saved_constants:
			if _saved_constants[key] == null:
				_styled_label.remove_theme_constant_override(key)
			else:
				_styled_label.add_theme_constant_override(key, _saved_constants[key])
	_saved_constants.clear()
	_art_pad = 0.0
	if is_instance_valid(_styled_label):
		for key: StringName in _original_colors:
			if _original_colors[key] == null:
				_styled_label.remove_theme_color_override(key)
			else:
				_styled_label.add_theme_color_override(key, _original_colors[key])
	_styled_label = null
	_original_colors.clear()
	for p in _vanilla_textures.keys():
		var n := get_node_or_null(p)
		if n is TextureRect:
			n.texture = _vanilla_textures[p]

func _base_position() -> Vector2:
	# Use the live anchor origin, especially for the bottom-anchored star counter.
	return _target.position - Vector2(_target.offset_left, _target.offset_top) + _base_offsets

func _cancel_drag() -> void:
	if _dragging:
		_dragging = false
		_target.position = _drag_pos_start

func _on_viewport_resized() -> void:
	if _applied and is_inside_tree():
		_cancel_drag()
		_apply_saved_transform()

func _fit_saved_position() -> void:
	# The game's HUD slides in from outside the viewport. Measuring it mid-slide
	# would turn that temporary displacement into an unwanted permanent offset.
	var local := _target.get_transform()
	if not _target.is_visible_in_tree() or is_zero_approx(local.determinant()):
		return
	var parent_to_view := _target.get_global_transform_with_canvas() * local.affine_inverse()
	var origin := _base_position() + _target.pivot_offset * (Vector2.ONE - _base_scale)
	var native_bounds := parent_to_view * Rect2(origin, _target.size * _base_scale)
	if not get_viewport().get_visible_rect().intersects(native_bounds):
		return
	# A partially visible HUD may still be moving. Always rebase on the saved
	# offset until two layout samples agree, so clamping never accumulates.
	if native_bounds.is_equal_approx(_last_native_bounds) and _target.position.is_equal_approx(_last_fit_pos):
		_pending_fit = false
		return
	_last_native_bounds = native_bounds
	_target.position = _base_position() + _saved_offset
	_keep_visible()
	_last_fit_pos = _target.position

func _parent_delta(view_delta: Vector2) -> Vector2:
	var transform := _target.get_global_transform_with_canvas()
	if is_zero_approx(transform.determinant()):
		return Vector2.ZERO
	return _target.get_transform().basis_xform(transform.affine_inverse().basis_xform(view_delta))

func _keep_visible() -> void:
	var view := get_viewport().get_visible_rect()
	if not view.has_area():
		return
	var bounds := _target.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _target.size).grow(_art_pad)
	# The native star control follows the parent when it is dragged or zoomed.
	# Clamp their union so the satellite is not lost off the lower left edge.
	if widget_mode == "energy":
		var star := _target.get_node_or_null("StarCounter") as Control
		if star != null and star.is_visible_in_tree():
			var star_bounds := star.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, star.size)
			var combined := bounds.merge(star_bounds)
			if combined.size.x <= view.size.x and combined.size.y <= view.size.y:
				bounds = combined
	var corner := bounds.position.clamp(view.position, (view.end - bounds.size).max(view.position))
	if not corner.is_equal_approx(bounds.position):
		_target.position += _parent_delta(corner - bounds.position)

func _apply_saved_transform() -> void:
	var pfx := "orb_" if widget_mode == "energy" else "star_"
	var ox := float(_get_setting(pfx + "offset_x", 0))
	var oy := float(_get_setting(pfx + "offset_y", 0))
	var sc_pct := clampf(float(_get_setting(pfx + "scale_pct", 100)) / 100.0, 0.6, 1.6)
	_saved_offset = Vector2(ox, oy)
	# Keep nonzero offsets in the original coordinate space. On a clean profile
	# place the planet below-left of the energy dial instead of across its digits.
	if widget_mode == "star" and _saved_offset == Vector2.ZERO:
		_saved_offset = Vector2(-16.0, 15.0)
	_target.position = _base_position() + _saved_offset
	_target.scale = _base_scale * sc_pct
	_last_native_bounds = Rect2()
	_last_fit_pos = Vector2.INF
	_pending_fit = ox != 0 or oy != 0 or sc_pct != 1.0
	if _pending_fit:
		_fit_saved_position()

func _is_mouse_over(point: Vector2 = get_viewport().get_mouse_position()) -> bool:
	if _target == null or not _target.is_visible_in_tree():
		return false
	var transform := _target.get_global_transform_with_canvas()
	if is_zero_approx(transform.determinant()):
		return false
	# Do not catch clicks from a neighbouring dial's empty bounding-box corner.
	var radii := _target.size * 0.5 + Vector2.ONE * _art_pad
	var delta := transform.affine_inverse() * point - _target.size * 0.5
	return (delta / radii).length_squared() <= 1.0

func _input(event: InputEvent) -> void:
	if not _applied or _target == null or not _target.is_visible_in_tree():
		_cancel_drag()
		return
	if not bool(_get_setting("enable_ui_drag_zoom", true)):
		_cancel_drag()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and _is_mouse_over(mb.position):
			var cur_tier := int(_get_setting("fx_tier", 1))
			var next_tier := (cur_tier + 1) % 3
			_set_setting("fx_tier", next_tier)
			_show_toast("Astra 特效档位：" + TIER_NAMES[next_tier])
			if _sfx != null:
				_sfx.play("ui_tier", -4.0)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _is_mouse_over(mb.position):
				_pending_fit = false
				_dragging = true
				_drag_mouse_start = mb.position
				_drag_pos_start = _target.position
				get_viewport().set_input_as_handled()
			elif not mb.pressed and _dragging:
				_dragging = false
				_keep_visible()
				var delta_pos := _target.position - _base_position()
				_saved_offset = delta_pos.round()
				var pfx := "orb_" if widget_mode == "energy" else "star_"
				_set_setting(pfx + "offset_x", int(round(delta_pos.x)))
				_set_setting(pfx + "offset_y", int(round(delta_pos.y)))
		elif (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN) and mb.pressed and _is_mouse_over(mb.position):
			var pfx := "orb_" if widget_mode == "energy" else "star_"
			var cur_pct := int(_get_setting(pfx + "scale_pct", 100))
			var step := 8 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -8
			var next_pct := clampi(cur_pct + step, 60, 160)
			_set_setting(pfx + "scale_pct", next_pct)
			_target.scale = _base_scale * (float(next_pct) / 100.0)
			_keep_visible()
			_show_toast("缩放：" + str(next_pct) + "%")
			if _sfx != null:
				_sfx.play("ui_click", -8.0)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_cancel_drag()
			return
		_target.position = _drag_pos_start + _parent_delta(event.position - _drag_mouse_start)
		_keep_visible()

func _show_toast(msg: String) -> void:
	if _toast_label == null:
		_toast_label = Label.new()
		_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78, 1.0))
		_toast_label.add_theme_color_override("font_outline_color", Color(0.10, 0.12, 0.30, 1.0))
		_toast_label.add_theme_constant_override("outline_size", 6)
		_toast_label.add_theme_font_size_override("font_size", 18)
		_target.add_child(_toast_label)
	_toast_label.text = msg
	_toast_label.position = Vector2(-24, -44)
	_toast_label.modulate = Color(1, 1, 1, 1)
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.1)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.45)

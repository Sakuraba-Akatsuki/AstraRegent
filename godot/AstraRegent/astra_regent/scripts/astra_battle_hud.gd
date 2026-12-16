extends Node

# Mounted inside the local Regent counter. The combat UI still owns every
# button, text value, shader, tween, hotkey, focus transition and hit box.
const END_ART := preload("res://astra_regent/ui/royal_end.png")
const EDGE_LIGHT := preload("res://astra_regent/ui/royal_glow.gdshader")
const DRAW_ART := preload("res://astra_regent/ui/royal_draw.png")
const DISCARD_ART := preload("res://astra_regent/ui/royal_discard.png")
const PILES := "CombatPileContainer/"

var _hud: Node
var _undo: Array[Callable] = []
var _tick := 0.0
var _badges: Dictionary = {}

func _ready() -> void:
	_hud = get_node_or_null("../../..")
	if not is_instance_valid(_hud) or _hud.name != &"CombatUi":
		set_process(false)
		return
	call_deferred("_sync")

func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 0.20:
		_tick = 0.0
		_sync()

func _exit_tree() -> void:
	_restore()

func _sync() -> void:
	if not is_inside_tree() or not is_instance_valid(_hud):
		return
	var settings: Dictionary = get_tree().root.get_meta("astra_regent_settings", {})
	if not bool(settings.get("enable_ui_icons", true)):
		_restore()
		return
	if not _undo.is_empty():
		return
	var button := _hud.get_node_or_null("EndTurnButton/Visuals")
	if button != null:
		var face := button.get_node_or_null("Image") as TextureRect
		var caption := button.get_node_or_null("Label") as Label
		if face != null and caption != null:
			# The gem rises above the label. Align the enamel panel with
			# the caption while leaving its native slide and press intact.
			_end_panel(face)
			_fit_caption(caption)
			_ink(caption, Color("160e2d"))
			for part: String in ["Glow", "GlowVfx"]:
				var glow := button.get_node_or_null(part) as TextureRect
				if glow != null:
					_follow_edge(glow)
	for key: String in ["DrawPile", "DiscardPile"]:
		var pile := _hud.get_node_or_null(PILES + key)
		if pile == null:
			continue
		var icon := pile.get_node_or_null("Icon") as TextureRect
		var back := pile.get_node_or_null("CountContainer/Background") as TextureRect
		var count := pile.get_node_or_null("CountContainer/Count") as Label
		if icon == null or back == null or count == null:
			continue
		var draw := key == "DrawPile"
		_skin(icon, DRAW_ART if draw else DISCARD_ART, -5.0, 3.0)
		if not _badges.has(key):
			_badges[key] = _medallion(draw)
		_skin(back, _badges[key], 0.0, 0.0)
		_ink(count, Color("450e20") if draw else Color("0c1038"))

func _follow_edge(layer: TextureRect) -> void:
	# Preserve both native cues, including their opacity, speed and scale.
	var previous := layer.material
	var light := ShaderMaterial.new()
	light.shader = EDGE_LIGHT
	layer.material = light
	_undo.append(func() -> void:
		if is_instance_valid(layer) and layer.material == light:
			layer.material = previous
	)

func _fit_caption(label: Label) -> void:
	# Leave space for the two gold stars at the ends of the enamel strip,
	# even when the original label fills its entire 162-unit text box.
	var zoom := label.scale
	var pivot := label.pivot_offset
	label.pivot_offset = label.size * 0.5
	label.scale = zoom * 0.92
	_undo.append(func() -> void:
		if is_instance_valid(label):
			label.scale = zoom
			label.pivot_offset = pivot
	)

func _end_panel(face: TextureRect) -> void:
	# The game swaps Image.texture as soon as its set of playable cards
	# changes. Let it continue doing so, including while our skin is on.
	var tint := face.self_modulate
	var plate := TextureRect.new()
	plate.name = &"AstraFace"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.focus_mode = Control.FOCUS_NONE
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate.use_parent_material = true
	plate.texture = END_ART
	face.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.offset_top -= 36.0
	plate.offset_bottom -= 36.0
	face.self_modulate.a = 0.0
	# The native exit stops with the button just below the viewport. The
	# taller crown would still peek out from the bottom between turns.
	var button := face.get_parent().get_parent() as Control
	var slide := _follow_slide.bind(button, plate)
	button.item_rect_changed.connect(slide)
	slide.call()
	_undo.append(func() -> void:
		if is_instance_valid(button) and button.item_rect_changed.is_connected(slide):
			button.item_rect_changed.disconnect(slide)
		if is_instance_valid(plate):
			plate.hide()
			plate.queue_free()
		if is_instance_valid(face):
			face.self_modulate = tint
	)

func _follow_slide(button: Control, plate: TextureRect) -> void:
	if not is_instance_valid(plate) or not button.is_inside_tree():
		return
	var box := button.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, button.size)
	var room := button.get_viewport().get_visible_rect().end.y - box.position.y
	plate.self_modulate.a = clampf(room / maxf(1.0, box.size.y * 0.5), 0.0, 1.0)

func _skin(rect: TextureRect, art: Texture2D, top: float, bottom: float) -> void:
	var texture := rect.texture
	var expand := rect.expand_mode
	var stretch := rect.stretch_mode
	var sampling := rect.texture_filter
	var y0 := rect.offset_top
	var y1 := rect.offset_bottom
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.texture = art
	rect.offset_top = y0 + top
	rect.offset_bottom = y1 + bottom
	_undo.append(func() -> void:
		if is_instance_valid(rect) and rect.texture == art:
			rect.texture = texture
			rect.stretch_mode = stretch
			rect.expand_mode = expand
			rect.texture_filter = sampling
			rect.offset_top = y0
			rect.offset_bottom = y1
	)

func _ink(label: Label, color: Color) -> void:
	# Leave the game's modulate and font sizing alone, including the red
	# "cards still playable" warning and automatic locale fitting.
	var edge := &"font_outline_color"
	var existing := label.has_theme_color_override(edge)
	var old := label.get_theme_color(edge)
	label.add_theme_color_override(edge, color)
	_undo.append(func() -> void:
		if is_instance_valid(label):
			if existing:
				label.add_theme_color_override(edge, old)
			else:
				label.remove_theme_color_override(edge)
	)
	for key: StringName in [&"outline_size", &"shadow_outline_size", &"shadow_offset_x", &"shadow_offset_y"]:
		var overridden := label.has_theme_constant_override(key)
		var previous := label.get_theme_constant(key)
		label.add_theme_constant_override(key, 5 if key == &"outline_size" else 2)
		_undo.append(func() -> void:
			if is_instance_valid(label):
				if overridden:
					label.add_theme_constant_override(key, previous)
				else:
					label.remove_theme_constant_override(key)
		)

func _restore() -> void:
	for reset in _undo:
		reset.call()
	_undo.clear()

func _medallion(draw: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.57, 0.75, 0.77, 0.815, 0.85, 0.87, 0.92, 1.0])
	g.colors = PackedColorArray([
		Color("c73449") if draw else Color("4d62b7"),
		Color("8b1b34") if draw else Color("253678"),
		Color("4c0f22") if draw else Color("151a45"),
		Color("ad693c"), Color("fff0bd"), Color("edbf80"),
		Color("21142c"), Color("100923ee"), Color("10092300")])
	var tex := GradientTexture2D.new()
	tex.width = 192
	tex.height = 192
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = g
	return tex

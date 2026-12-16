extends Node

# One observer per local Regent combat. No shared game scene, creature or
# power model is replaced. The original meters and labels still own state.
const FRAME := preload("res://astra_regent/ui/vital_frame.gdshader")
const FILL := preload("res://astra_regent/ui/vital_fill.gdshader")
const PREFIX := "res://astra_regent/ui/royal_vitals_"
const NATIVES := "res://images/atlases/power_atlas.sprites/"
const BUFFS := ["strength_power","dexterity_power","thorns_power","plating_power","regen_power","artifact_power","barricade_power","ritual_power","intangible_power"]
const DEBUFFS := ["weak_power","vulnerable_power","frail_power","poison_power","doom_power"]

var _arena: Node
var _tips: Node
var _numerals: SystemFont
var _textures := {}
var _live := {}
var _elapsed := 0.0
var _enabled := false

func _ready() -> void:
	var hud := get_node_or_null("../../..")
	if hud == null or hud.name != &"CombatUi":
		set_process(false)
		return
	_arena = hud.get_node_or_null("../CombatSceneContainer")
	if _arena == null:
		set_process(false)
		return
	if OS.get_system_fonts().has("Georgia"):
		_numerals = SystemFont.new()
		_numerals.font_names = PackedStringArray(["Georgia"])
		_numerals.font_weight = 700
		_numerals.multichannel_signed_distance_field = true
		_numerals.msdf_size = 96
		_numerals.msdf_pixel_range = 12
	for side in [&"AllyContainer", &"EnemyContainer"]:
		var group := _arena.get_node_or_null(NodePath(side))
		if group != null:
			group.child_order_changed.connect(_scan, CONNECT_DEFERRED)
	var game := get_tree().root.get_node_or_null("Game")
	if game != null:
		_tips = game.get_node_or_null("%HoverTipsContainer")
		if _tips != null:
			_tips.child_entered_tree.connect(_tip, CONNECT_DEFERRED)
	call_deferred("_sync")

func _exit_tree() -> void:
	_clear()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.15:
		_elapsed = 0.0
		_sync()

func _sync() -> void:
	if not is_inside_tree() or not is_instance_valid(_arena):
		return
	var settings: Dictionary = get_tree().root.get_meta("astra_regent_settings", {})
	if not bool(settings.get("enable_ui_icons", true)):
		_clear()
		return
	if not _enabled:
		_enabled = true
		_scan()
		if is_instance_valid(_tips):
			for tip in _tips.get_children():
				_tip(tip)
	for state: Dictionary in _live.values():
		if state.has("layout"):
			state.layout.call()

func _scan() -> void:
	if not _enabled or not is_instance_valid(_arena):
		return
	for name_part in ["AllyContainer", "EnemyContainer"]:
		var group := _arena.get_node_or_null(name_part)
		if group == null:
			continue
		for creature in group.get_children():
			var view := creature.get_node_or_null("HealthBar")
			if view == null or _live.has(view.get_instance_id()) or not view.is_inside_tree():
				continue
			var hp := view.get_node_or_null("HealthBar/HpBarContainer") as Control
			var row := view.get_node_or_null("PowerContainer") as Control
			if hp == null or row == null:
				continue
			var state := _track(view)
			_health(state, hp, creature.has_node("Regent"))
			var watch := _powers.bind(row)
			_connect(state, row.child_order_changed, watch)
			_powers(row)

func _track(host: Node) -> Dictionary:
	var id := host.get_instance_id()
	var state := {"undo": []}
	_live[id] = state
	var restore := _drop.bind(id)
	host.tree_exiting.connect(restore, CONNECT_ONE_SHOT)
	state.undo.append(func() -> void:
		if is_instance_valid(host) and host.tree_exiting.is_connected(restore):
			host.tree_exiting.disconnect(restore)
	)
	return state

func _connect(state: Dictionary, event: Signal, fn: Callable) -> void:
	event.connect(fn, CONNECT_DEFERRED)
	state.undo.append(func() -> void:
		if is_instance_valid(event.get_object()) and event.is_connected(fn):
			event.disconnect(fn)
	)

func _drop(id: int) -> void:
	if not _live.has(id):
		return
	var state: Dictionary = _live[id]
	_live.erase(id)
	for action: Callable in state.undo:
		action.call()

func _clear() -> void:
	_enabled = false
	for id: int in _live.keys():
		_drop(id)

func _texture(key: String) -> Texture2D:
	if not _textures.has(key):
		_textures[key] = load(PREFIX + key + ".png")
	return _textures[key] as Texture2D

func _insert(state: Dictionary, parent: Node, art: Control, title: String, behind: bool) -> void:
	art.name = title
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.focus_mode = Control.FOCUS_NONE
	art.show_behind_parent = behind
	parent.add_child(art)
	state.undo.append(func() -> void:
		if is_instance_valid(art):
			art.hide()
			art.queue_free()
	)

func _sprite(state: Dictionary, parent: Node, key: String, title: String, dims: Vector2, behind: bool) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.texture = _texture(key)
	icon.size = dims
	_insert(state, parent, icon, title, behind)
	return icon

func _plate(state: Dictionary, parent: Control, title: String, kind: int) -> ColorRect:
	var plate := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = FRAME
	mat.set_shader_parameter(&"kind", kind)
	plate.material = mat
	_insert(state, parent, plate, title, true)
	return plate

func _place(plate: ColorRect, center: Vector2, extent: Vector2) -> void:
	if not plate.size.is_equal_approx(extent):
		plate.size = extent
		plate.material.set_shader_parameter(&"extent", extent)
	plate.position = center - extent * 0.5

func _hide_face(state: Dictionary, part: CanvasItem) -> void:
	if part == null:
		return
	var before := part.self_modulate
	part.self_modulate.a = 0.0
	state.undo.append(func() -> void:
		if is_instance_valid(part):
			part.self_modulate = before
	)

func _style(state: Dictionary, label: Label, size: int) -> void:
	# Keep all color overrides authored by RefreshText / RefreshAmount, such
	# as lethal poison green, doom violet and red negative stack counts.
	var face := label.get_theme_font("font") if label.has_theme_font_override("font") else null
	var old_size := label.get_theme_font_size("font_size") if label.has_theme_font_size_override("font_size") else -1
	var props := {&"outline_size": 2, &"shadow_offset_x": 1, &"shadow_offset_y": 1, &"shadow_outline_size": 3}
	var saved := {}
	for k: StringName in props:
		saved[k] = label.get_theme_constant(k) if label.has_theme_constant_override(k) else null
		label.add_theme_constant_override(k, props[k])
	if _numerals != null:
		label.add_theme_font_override("font", _numerals)
	label.add_theme_font_size_override("font_size", size)
	state.undo.append(func() -> void:
		if not is_instance_valid(label):
			return
		if _numerals != null and label.get_theme_font("font") == _numerals:
			if face == null:
				label.remove_theme_font_override("font")
			else:
				label.add_theme_font_override("font", face)
		if old_size < 0:
			label.remove_theme_font_size_override("font_size")
		else:
			label.add_theme_font_size_override("font_size", old_size)
		for k: StringName in saved:
			if saved[k] == null:
				label.remove_theme_constant_override(k)
			else:
				label.add_theme_constant_override(k, saved[k])
	)

func _text_width(label: Label) -> float:
	return ceilf(label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x)

func _health(state: Dictionary, hp: Control, regent: bool) -> void:
	var label := hp.get_node_or_null("HpLabel") as Label
	var mask := hp.get_node_or_null("HpForegroundContainer/Mask") as Control
	var guard := hp.get_node_or_null("../BlockContainer") as Control
	var outline := hp.get_node_or_null("BlockOutline") as Control
	if label == null or mask == null or guard == null or outline == null:
		return
	var fill := mask.get_node_or_null("HpForeground") as Control
	var poison := mask.get_node_or_null("PoisonForeground") as Control
	var doom := mask.get_node_or_null("DoomForeground") as Control
	if fill == null:
		return
	var track := _plate(state, hp, "AstraTrack", 0)
	var value := _plate(state, label, "AstraValue", 1)
	_hide_face(state, hp.get_node_or_null("HpBackground") as CanvasItem)
	_hide_face(state, outline)
	_style(state, label, 22)
	# The native width mask, orange trail, poison and doom layers stay intact.
	if fill.material == null:
		var gradient := ShaderMaterial.new()
		gradient.shader = FILL
		fill.material = gradient
		state.undo.append(func() -> void:
			if is_instance_valid(fill) and fill.material == gradient:
				fill.material = null
		)
	var caps: Array[TextureRect] = []
	if regent:
		for side in ["Left", "Right"]:
			caps.append(_sprite(state, hp, "gem", "Astra" + side, Vector2(20,20), false))
	var shield := guard.get_node_or_null("BlockIcon") as TextureRect
	var count := guard.get_node_or_null("BlockLabel") as Label
	if shield != null and count != null:
		_shield(state, shield, count)
	state.layout = func() -> void:
		if not is_instance_valid(track) or not is_instance_valid(hp) or not is_instance_valid(label):
			return
		_place(track, hp.size * 0.5, Vector2(hp.size.x + 4, 22))
		track.material.set_shader_parameter(&"protected_bar", outline.visible)
		if caps.size() == 2:
			caps[0].visible = not guard.visible
			caps[0].position = Vector2(-8, hp.size.y * .5 - 10)
			caps[1].position = Vector2(hp.size.x - 12, hp.size.y * .5 - 10)
		var alert := (is_instance_valid(poison) and poison.visible) or (is_instance_valid(doom) and doom.visible)
		value.material.set_shader_parameter(&"warning", alert)
		var width := clampf(_text_width(label) + 38.0, 104.0, maxf(104.0, hp.size.x - 52.0))
		_place(value, label.size * .5 + Vector2(0, -0.5), Vector2(width, 37))
		value.visible = not label.text.is_empty()
		if guard.visible and is_instance_valid(count):
			count.scale = Vector2.ONE * clampf(33.0 / maxf(_text_width(count), 1), .52, 1)
	state.layout.call()
	_connect(state, hp.resized, state.layout)
	_connect(state, outline.visibility_changed, state.layout)

func _shield(state: Dictionary, icon: TextureRect, label: Label) -> void:
	var art := _texture("shield")
	var original := icon.texture
	var sampling := icon.texture_filter
	var y := icon.position.y
	var old_pivot := label.pivot_offset
	var old_scale := label.scale
	var old_y := label.position.y
	icon.texture = art
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.position.y -= 3
	label.position.y -= 4
	label.pivot_offset = label.size * .5
	_style(state, label, 21)
	state.undo.append(func() -> void:
		if is_instance_valid(icon) and icon.texture == art:
			icon.texture = original
			icon.texture_filter = sampling
			icon.position.y = y
		if is_instance_valid(label):
			label.position.y = old_y
			label.pivot_offset = old_pivot
			label.scale = old_scale
	)

func _tip(panel: Node) -> void:
	# A native tip's atlas image also sets the title's layout. Leave that
	# node and the localized description alone and draw inside its bounds.
	if not _enabled or not is_instance_valid(panel) or not panel.is_inside_tree():
		return
	if not is_instance_valid(_arena) or (_arena is CanvasItem and not _arena.is_visible_in_tree()):
		return
	for icon: TextureRect in panel.find_children("*", "TextureRect", true, false):
		if icon.texture == null or _live.has(icon.get_instance_id()):
			continue
		var path := icon.texture.resource_path
		if not path.begins_with(NATIVES) and not path.begins_with("res://images/powers/"):
			continue
		var key := path.get_file().get_basename()
		if key not in BUFFS and key not in DEBUFFS:
			continue
		var state := _track(icon)
		var glyph := _sprite(state, icon, key, "AstraTipMark", icon.size, false)
		glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_hide_face(state, icon)

func _powers(row: Control) -> void:
	if not _enabled or not is_instance_valid(row) or not row.is_inside_tree():
		return
	for item in row.get_children():
		if _live.has(item.get_instance_id()) or item.is_queued_for_deletion():
			continue
		var icon := item.get_node_or_null("Icon") as TextureRect
		var amount := item.get_node_or_null("AmountLabel") as Label
		if icon != null and amount != null and icon.texture != null:
			_power(_track(item), item, icon, amount)

func _power(state: Dictionary, item: Control, icon: TextureRect, amount: Label) -> void:
	# Limit substitutions to the game's known atlas paths. Bespoke powers
	# and third-party images keep their own glyphs inside a silver mount.
	var path := icon.texture.resource_path
	var key := path.get_file().get_basename() if path.begins_with(NATIVES) else ""
	var frame := "blessing" if key in BUFFS else ("curse" if key in DEBUFFS else "seal")
	# The native icon tweens its own Y from -24 to 0 on entry. Never cache
	# that transient value. The visual follows the game's slide and hover.
	var rim := _sprite(state, item, frame, "AstraSeal", Vector2(39,36), true)
	rim.position = Vector2(.5, 8.5)
	var mark := TextureRect.new()
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.use_parent_material = true
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mark.texture = _texture(key) if frame != "seal" else icon.texture
	mark.size = Vector2(29,29)
	mark.position = Vector2(5.0,11.0)
	_insert(state, icon, mark, "AstraMark", false)
	_hide_face(state, icon)
	var native_y := amount.position.y
	amount.position.y += 3.0
	state.undo.append(func() -> void:
		if is_instance_valid(amount):
			amount.position.y = native_y
	)
	_style(state, amount, 16)
	var plate := _plate(state, amount, "AstraStack", 2)
	state.layout = func() -> void:
		if not is_instance_valid(amount) or not is_instance_valid(plate):
			return
		if frame == "seal" and is_instance_valid(icon) and is_instance_valid(mark) and mark.texture != icon.texture:
			mark.texture = icon.texture
		plate.visible = not amount.text.is_empty()
		if plate.visible:
			var width := clampf(_text_width(amount)+11, 22, 48)
			_place(plate, Vector2(amount.size.x - width * .5 + 4.5, amount.size.y * .5 + 2), Vector2(width, 23))
	state.layout.call()

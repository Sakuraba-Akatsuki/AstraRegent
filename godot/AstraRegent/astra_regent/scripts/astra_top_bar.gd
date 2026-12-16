extends Node

# This node travels with the Regent icon. Other copies of the icon (e.g.
# history) and other characters never take ownership of the common run UI.
const PORTRAIT := "LeftAlignedStuff/PortraitContainer/TopBarPortraitTip"
const POTIONS := "LeftAlignedStuff/PotionMarginifier/PotionContainer"
const HOLDERS := POTIONS + "/MarginContainer/PotionHolders"
const ART := "res://astra_regent/ui/royal_top_"
const GOLD := Color("ffdd86")
const IVORY := Color("fff2db")

var _top: Control
var _badge: TextureRect
var _slots: Control
var _layer: Control
var _band: TextureRect
var _bars: Array[TextureRect] = []
var _icons: Dictionary = {}
var _numbers: SystemFont
var _undo: Array[Callable] = []
var _wait := 0.0
var _active := false

func _ready() -> void:
	_badge = get_parent() as TextureRect
	_top = find_parent("TopBar") as Control
	if _top == null or _badge == null or _top.get_node_or_null(PORTRAIT + "/TopBarPortrait/RegentIcon") != _badge:
		set_process(false)
		return
	_slots = _top.get_node_or_null(HOLDERS) as Control
	if _slots == null or not _top.has_node("BgImage"):
		set_process(false)
		return
	_slots.child_order_changed.connect(_fit_slots, CONNECT_DEFERRED)
	# Use the same numeric face as design A only when the OS supplies it.
	# Neither a font file nor a system-specific font path is bundled.
	if OS.get_system_fonts().has("Georgia"):
		_numbers = SystemFont.new()
		_numbers.font_names = PackedStringArray(["Georgia"])
		_numbers.font_weight = 700
		# The logical 1080p viewport also renders at double density. Raster
		# glyphs would be enlarged alongside it, unlike the game's MSDF font.
		_numbers.multichannel_signed_distance_field = true
		_numbers.msdf_size = 96
		_numbers.msdf_pixel_range = 12
	for row: String in ["LeftAlignedStuff", "RightAlignedStuff"]:
		var box := _top.get_node_or_null(row) as Container
		if box != null:
			box.sort_children.connect(_layout, CONNECT_DEFERRED)
	call_deferred("_sync")

func _process(delta: float) -> void:
	_wait += delta
	if _wait >= 0.16:
		_wait = 0.0
		_sync()

func _exit_tree() -> void:
	_restore()

func _sync() -> void:
	if not is_inside_tree() or not is_instance_valid(_top):
		return
	var config: Dictionary = get_tree().root.get_meta("astra_regent_settings", {})
	if not bool(config.get("enable_ui_icons", true)):
		_restore()
		return
	if not _active:
		_apply()
	_layout()

func _asset(key: String) -> Texture2D:
	if not _icons.has(key):
		_icons[key] = load(ART + key + ".png")
	return _icons[key] as Texture2D

func _art(parent: Node, title: String, texture: Texture2D, extent: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.name = title
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.focus_mode = Control.FOCUS_NONE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.texture = texture
	art.size = extent
	parent.add_child(art)
	return art

func _apply() -> void:
	_active = true
	_swap("BgImage", "bar")
	_layer = Control.new()
	_layer.name = &"AstraInlay"
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(_layer)
	_top.move_child(_layer, _top.get_node("BgImage").get_index() + 1)
	_band = _art(_layer, "Starmap", _asset("inlay"), Vector2(720, 80))
	for i in range(6):
		_bars.append(_art(_layer, "Divider" + str(i), _asset("divider"), Vector2(12, 52)))

	# Keep the portrait tip, ascension badge and lock above their own frame.
	_mute(_top.get_node_or_null(PORTRAIT + "/Bg") as CanvasItem)
	_mute(_badge)
	var frame := _art(_badge, "AstraPortrait", _asset("frame"), Vector2(84, 87))
	frame.position = (_badge.size - frame.size) * 0.5 + Vector2(0, 4)
	var face := _art(frame, "Smug", preload("res://astra_regent/cutin/exp_smug.png"), Vector2(60, 66))
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.position = Vector2(12, 12)
	_undo.append(func() -> void: _remove(frame))

	_swap("LeftAlignedStuff/TopBarHp/HpIcon", "ruby")
	_swap("LeftAlignedStuff/TopBarGold/GoldIcon", "coin")
	_ink("LeftAlignedStuff/TopBarHp/HpLabel", Color("ff958c"))
	_ink("LeftAlignedStuff/TopBarGold/GoldLabel", GOLD)
	_mute(_top.get_node_or_null(POTIONS + "/PotionBg") as CanvasItem)
	_fit_slots()

	# Floor, map, deck and pause keep all input, count, hover and hotkey nodes.
	_swap("LeftAlignedStuff/RoomIcons/FloorIcon/FloorIconPositioner/FloorInfoIcon", "steps")
	_ink("LeftAlignedStuff/RoomIcons/FloorIcon/FloorNumLabel", IVORY)
	_swap("RightAlignedStuff/Map/Control/Icon", "map")
	_swap("RightAlignedStuff/Deck/Control/Icon", "deck")
	_swap("RightAlignedStuff/PauseButton/Control/Icon", "gear")
	_ink("RightAlignedStuff/Deck/DeckCardCount", IVORY)
	_deck_badge()

func _deck_badge() -> void:
	var count := _top.get_node_or_null("RightAlignedStuff/Deck/DeckCardCount") as Label
	if count == null:
		return
	var saved := count.get_theme_font_size("font_size")
	var overridden := count.has_theme_font_size_override("font_size")
	var native_y := count.position.y
	if _numbers != null:
		count.position.y -= 5.0
	count.add_theme_font_size_override("font_size", 22)
	var shade := Panel.new()
	shade.name = &"AstraDeckCount"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.show_behind_parent = true
	var style := StyleBoxFlat.new()
	style.bg_color = Color("100e23ee")
	style.set_corner_radius_all(6)
	shade.add_theme_stylebox_override("panel", style)
	count.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = -1
	shade.offset_right = 1
	shade.offset_top = 14 if _numbers != null else 8
	shade.offset_bottom = -3 if _numbers != null else -7
	_undo.append(func() -> void:
		_remove(shade)
		if is_instance_valid(count):
			count.position.y = native_y
			if overridden:
				count.add_theme_font_size_override("font_size", saved)
			else:
				count.remove_theme_font_size_override("font_size")
	)

func _mute(item: CanvasItem) -> void:
	if item == null:
		return
	var saved := item.self_modulate
	item.self_modulate.a = 0.0
	_undo.append(func() -> void:
		if is_instance_valid(item):
			item.self_modulate = saved
	)

func _swap(path: String, key: String) -> void:
	var rect := _top.get_node_or_null(path) as TextureRect
	if rect == null or rect.texture == null:
		return
	var original := rect.texture
	var sampling := rect.texture_filter
	var art := _asset(key)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.texture = art
	_undo.append(func() -> void:
		if is_instance_valid(rect):
			if rect.texture == art:
				rect.texture = original
			rect.texture_filter = sampling
	)

func _ink(path: String, fill: Color) -> void:
	var label := _top.get_node_or_null(path) as Label
	if label == null:
		return
	# Native labels retain the text, auto-sizing and value tweens.
	var original_font := label.get_theme_font("font") if label.has_theme_font_override("font") else null
	if _numbers != null:
		label.add_theme_font_override("font", _numbers)
	var colors := {&"font_color": fill, &"font_outline_color": Color("100c20"), &"font_shadow_color": Color("05031699")}
	var widths := {&"outline_size": 4, &"shadow_outline_size": 2, &"shadow_offset_x": 1, &"shadow_offset_y": 2}
	var saved_colors := {}
	var saved_widths := {}
	for key: StringName in colors:
		saved_colors[key] = label.get_theme_color(key) if label.has_theme_color_override(key) else null
		label.add_theme_color_override(key, colors[key])
	for key: StringName in widths:
		saved_widths[key] = label.get_theme_constant(key) if label.has_theme_constant_override(key) else null
		label.add_theme_constant_override(key, widths[key])
	_undo.append(func() -> void:
		if not is_instance_valid(label):
			return
		if _numbers != null and label.get_theme_font("font") == _numbers:
			if original_font != null:
				label.add_theme_font_override("font", original_font)
			else:
				label.remove_theme_font_override("font")
		for key: StringName in colors:
			if saved_colors[key] == null:
				label.remove_theme_color_override(key)
			else:
				label.add_theme_color_override(key, saved_colors[key])
		for key: StringName in widths:
			if saved_widths[key] == null:
				label.remove_theme_constant_override(key)
			else:
				label.add_theme_constant_override(key, saved_widths[key])
	)

func _fit_slots() -> void:
	if not _active or not is_instance_valid(_slots):
		return
	# The game owns capacity and creates new holders. Put the
	# backing behind that holder's own placeholder, item, reticle and popup.
	for holder in _slots.get_children():
		var empty := holder.get_node_or_null("EmptyIcon") as TextureRect
		if empty == null or holder.has_node("AstraSlot"):
			continue
		var rim := _art(holder, "AstraSlot", _asset("slot"), Vector2(60, 60))
		rim.show_behind_parent = true
		rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rim.set_meta("source", empty.texture)
		rim.set_meta("sampling", empty.texture_filter)
		empty.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		empty.texture = _asset("empty")

func _layout() -> void:
	if not _active or not is_instance_valid(_layer):
		return
	# Convert the live container bounds to top-bar space. Three-digit HP and
	# extra bottles can shift the entire remaining row, including floor icons.
	var left := _top.get_node("LeftAlignedStuff") as Control
	var right := _top.get_node("RightAlignedStuff") as Control
	var gold := left.get_node("TopBarGold") as Control
	var pot := left.get_node("PotionMarginifier") as Control
	var rooms := left.get_node("RoomIcons") as Control
	var map_btn := right.get_node("Map") as Control
	var deck := right.get_node("Deck") as Control
	var menu := right.get_node("PauseButton") as Control
	var cuts := [left.position.x + gold.position.x + 5, left.position.x + pot.position.x - 8,
		left.position.x + rooms.position.x - 12, right.position.x + map_btn.position.x - 18,
		right.position.x + deck.position.x, right.position.x + menu.position.x]
	for i in range(_bars.size()):
		_bars[i].position = Vector2(cuts[i] - 6, 14)
	var start := left.position.x + rooms.position.x + rooms.size.x + 3
	var finish := float(cuts[3]) - 12.0
	for key: String in ["TimerContainer", "SaveIndicator"]:
		var info := right.get_node_or_null(key) as Control
		if info != null and info.visible and info.modulate.a > 0.001:
			finish = minf(finish, right.position.x + info.position.x - 14)
	var modifiers := left.get_node_or_null("Modifiers") as Control
	if modifiers != null and modifiers.visible:
		start = maxf(start, left.position.x + modifiers.position.x + modifiers.size.x + 10)
	var blitz := _top.get_node_or_null("BlitzMap/BlitzMapContainer") as Control
	_band.visible = finish - start >= 300 and (blitz == null or not blitz.visible or blitz.size.x < 80)
	if _band.visible:
		_band.size = Vector2(minf(720.0, finish - start), 80)
		_band.position = Vector2((finish + start - _band.size.x) * 0.5, 1)

func _remove(node: CanvasItem) -> void:
	if is_instance_valid(node):
		node.hide()
		node.queue_free()

func _restore() -> void:
	if not _active:
		return
	_active = false
	if is_instance_valid(_slots):
		for holder in _slots.get_children():
			var rim := holder.get_node_or_null("AstraSlot") as TextureRect
			if rim == null:
				continue
			var empty := holder.get_node_or_null("EmptyIcon") as TextureRect
			if empty != null and empty.texture == _asset("empty"):
				empty.texture = rim.get_meta("source")
				empty.texture_filter = rim.get_meta("sampling")
			_remove(rim)
	_remove(_layer)
	_bars.clear()
	for reset in _undo:
		reset.call()
	_undo.clear()

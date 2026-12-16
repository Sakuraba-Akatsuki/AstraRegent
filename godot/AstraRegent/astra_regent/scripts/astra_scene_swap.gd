extends Node
# Local appearance toggles for native Regent scenes:
#   - rest_site (SpineSprite2 -> astra_rest_skel_data.tres)
#   - merchant  (SpineSprite  -> astra_merchant_skel_data.tres)
#   - select    (SpineSprite  -> astra_select_skel_data.tres + cosmic particles)
#   - trail     (OuterTrail / InnerTrail tint to starry indigo & silver-gold)
#   - icon      (TextureRect  -> character_icon_regent.png)

@export var scene_kind: String = "rest_site"
const NATIVE_ICON := "res://images/ui/top_panel/character_icon_regent.png"
const ASTRA_ICON := "res://astra_regent/ui/character_icon_regent.png"

var _applied: bool = false
var _vanilla_res: Variant = null
var _vanilla_extra: Variant = null
var _poll: float = 0.0
var _select_fit_frames: int = 0

func _ready() -> void:
	call_deferred("_capture_and_sync")

func _get_setting(key: String, def_val: Variant) -> Variant:
	var root := get_tree().root
	if root and root.has_meta("astra_regent_settings"):
		var d = root.get_meta("astra_regent_settings")
		if typeof(d) == TYPE_DICTIONARY and d.has(key):
			return d[key]
	return def_val

func _setting_key() -> String:
	match scene_kind:
		"rest_site": return "enable_rest_site"
		"merchant": return "enable_merchant"
		"select": return "enable_char_select"
		"trail": return "enable_card_vfx"
		"icon": return "enable_ui_icons"
		_: return "enable_combat_model"

func _capture_and_sync() -> void:
	var p := get_parent()
	if p == null:
		return
	match scene_kind:
		"rest_site":
			var sp := p.get_node_or_null("SpineSprite2")
			if sp != null and "skeleton_data_res" in sp:
				_vanilla_res = sp.get("skeleton_data_res")
		"merchant":
			var sp := p.get_node_or_null("SpineSprite")
			if sp != null and "skeleton_data_res" in sp:
				_vanilla_res = sp.get("skeleton_data_res")
		"select":
			var sp := p.get_node_or_null("SpineSprite")
			if sp != null and "skeleton_data_res" in sp:
				_vanilla_res = sp.get("skeleton_data_res")
				_vanilla_extra = [sp.position, sp.scale]
	_sync()

func _process(delta: float) -> void:
	if scene_kind == "select" and _applied and _select_fit_frames < 6:
		_select_fit_frames += 1
		_fit_select_visuals()
	_poll += delta
	if _poll >= 0.25:
		_poll = 0.0
		_sync()
		if scene_kind == "select" and _applied:
			_fit_select_visuals()

func _sync() -> void:
	if not is_inside_tree():
		return
	var want := bool(_get_setting(_setting_key(), true))
	if scene_kind == "icon":
		# A newly assigned texture can arrive after _ready on the same control.
		# Only replace the two paths owned by the Regent icon and its Astra variant.
		var icon := get_parent() as TextureRect
		if icon == null or icon.texture == null:
			return
		var source := NATIVE_ICON if want else ASTRA_ICON
		var target := ASTRA_ICON if want else NATIVE_ICON
		if icon.texture.resource_path != source:
			return
		# Another mod may remap the native PNG to its own compressed texture.
		if want and icon.texture is CompressedTexture2D and icon.texture.has_method("get_load_path"):
			if not str(icon.texture.call("get_load_path")).begins_with("res://.godot/imported/"):
				return
		if ResourceLoader.exists(target):
			var replacement := load(target) as Texture2D
			if replacement != null:
				icon.texture = replacement
		return
	if want == _applied:
		return
	_applied = want
	var p := get_parent()
	if p == null:
		return

	match scene_kind:
		"rest_site":
			var sp := p.get_node_or_null("SpineSprite2")
			if sp != null and "skeleton_data_res" in sp:
				if want and ResourceLoader.exists("res://astra_regent/spine/astra_rest_skel_data.tres"):
					sp.set("skeleton_data_res", load("res://astra_regent/spine/astra_rest_skel_data.tres"))
					_play_anim(sp, "idle_loop")
				elif _vanilla_res != null:
					sp.set("skeleton_data_res", _vanilla_res)
					_play_anim(sp, "idle_loop")
		"merchant":
			var sp := p.get_node_or_null("SpineSprite")
			if sp != null and "skeleton_data_res" in sp:
				if want and ResourceLoader.exists("res://astra_regent/spine/astra_merchant_skel_data.tres"):
					sp.set("skeleton_data_res", load("res://astra_regent/spine/astra_merchant_skel_data.tres"))
					_play_anim(sp, "relaxed_loop")
				elif _vanilla_res != null:
					sp.set("skeleton_data_res", _vanilla_res)
					_play_anim(sp, "relaxed_loop")
		"select":
			var sp := p.get_node_or_null("SpineSprite")
			if sp != null and "skeleton_data_res" in sp:
				if want and ResourceLoader.exists("res://astra_regent/spine/astra_select_skel_data.tres"):
					sp.set("skeleton_data_res", load("res://astra_regent/spine/astra_select_skel_data.tres"))
					_select_fit_frames = 0
					_fit_select_visuals()
					_play_anim(sp, "animation")
				elif _vanilla_res != null:
					sp.set("skeleton_data_res", _vanilla_res)
					if _vanilla_extra is Array and _vanilla_extra.size() == 2:
						sp.position = _vanilla_extra[0]
						sp.scale = _vanilla_extra[1]
					_play_anim(sp, "animation")
			var stars := p.get_node_or_null("stars")
			if stars is CPUParticles2D:
				stars.color = Color(0.82, 0.78, 1.0, 0.21) if want else Color(0.878, 0.498, 0.392, 0.61)
		"trail":
			var outer := p.find_child("OuterTrail", true, false)
			var inner := p.find_child("InnerTrail", true, false)
			if outer is Line2D:
				outer.modulate = Color(0.45, 0.42, 0.96, 0.82) if want else Color(0.624, 0.276, 0.0, 0.753)
			if inner is Line2D:
				inner.modulate = Color(0.98, 0.94, 0.78, 0.75) if want else Color(1.0, 1.0, 0.0, 0.502)

func _fit_select_visuals() -> void:
	var p := get_parent() as CanvasItem
	if p == null or not p.is_inside_tree():
		return
	var sp := p.get_node_or_null("SpineSprite") as Node2D
	if sp == null:
		return
	var vp := p.get_viewport()
	if vp == null:
		return
	var vp_rect := vp.get_visible_rect()
	if vp_rect.size.x < 10.0 or vp_rect.size.y < 10.0:
		return
	var gxform := p.get_global_transform_with_canvas()
	var ps := gxform.get_scale()
	if absf(ps.x) < 0.01 or absf(ps.y) < 0.01:
		return
	var center_canvas := vp_rect.position + vp_rect.size * 0.5
	var cover := maxf(vp_rect.size.x / 1920.0, vp_rect.size.y / 1080.0) * 1.003
	# On ultrawide displays crop more of the dais before cropping Astra's horns.
	var excess_y := maxf(0.0, (1080.0 * cover - vp_rect.size.y) * 0.5)
	center_canvas.y += maxf(0.0, excess_y - 34.0 * cover)
	# Keep the wing and compass in frame on narrower windows.
	var excess_x := maxf(0.0, (1920.0 * cover - vp_rect.size.x) * 0.5)
	center_canvas.x -= maxf(0.0, excess_x - 12.0 * cover)
	var local_center := gxform.affine_inverse() * center_canvas
	sp.position = local_center
	sp.rotation = 0.0
	sp.scale = Vector2(cover / absf(ps.x), cover / absf(ps.y))

func _play_anim(sp: Node, anim: String) -> void:
	if sp.has_method("get_animation_state"):
		var st = sp.get_animation_state()
		if st != null and st.has_method("set_animation"):
			st.set_animation(anim, true, 0)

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
const LAKESHORE_RIG := preload("res://astra_regent/scripts/astra_lakeshore.gd")
const MOON_RIG := preload("res://astra_regent/scripts/astra_moon.gd")

var _applied: bool = false
var _vanilla_res: Variant = null
var _vanilla_extra: Variant = null
var _rest_animation := ""
var _poll: float = 0.0
var _select_fit_frames: int = 0
var _room_moon: Node2D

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
	if scene_kind=="select":_show_idle(delta)
	if scene_kind == "select" and _applied and _select_fit_frames < 6:
		_select_fit_frames += 1
		_fit_select_visuals()
	_poll += delta
	if _poll >= 0.25:
		_poll = 0.0
		_sync()
		if scene_kind == "select" and _applied:
			_fit_select_visuals()
	if is_instance_valid(_room_moon):
		_room_moon.call("tick",delta,false)

# Keep the game's character node, animation tracks, click targets and bubbles.
# Draw the HD rig next to its Spine sprite, below the camp's ControlRoot.
func _sync_room_moon(want:bool) -> void:
	if not want:
		if is_instance_valid(_room_moon):
			_room_moon.call("cancel")
			_room_moon.queue_free()
			_room_moon=null
		return
	if is_instance_valid(_room_moon):return
	var host:=get_parent()
	var sp:=host.get_node_or_null("SpineSprite2" if scene_kind=="rest_site" else "SpineSprite") as Node2D
	if sp==null:return
	if scene_kind=="rest_site":
		_room_moon=LAKESHORE_RIG.new()
	else:
		_room_moon=MOON_RIG.new()
	_room_moon.name="AstraRoomMoon"
	host.add_child(_room_moon)
	host.move_child(_room_moon,sp.get_index()+1)
	_room_moon.call("bind",sp,false,false,scene_kind)
	_room_moon.call("tick",0.,false)

func _sync() -> void:
	if not is_inside_tree():
		return
	var want := bool(_get_setting(_setting_key(), true))
	if scene_kind in ["merchant","rest_site"]:
		var hd:=bool(_get_setting("enable_combat_model",true)) and int(_get_setting("combat_model_style",0))==1
		_sync_room_moon(want and hd)
		if is_instance_valid(_room_moon):want=false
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
					# The native rest skeleton does not have Astra's idle_loop.
					var state = sp.get_animation_state()
					var track = state.get_current(0) if state!=null else null
					if track!=null and track.get_animation()!=null:
						_rest_animation=str(track.get_animation().get_name())
					sp.set("skeleton_data_res", load("res://astra_regent/spine/astra_rest_skel_data.tres"))
					_play_anim(sp, "idle_loop")
				elif _vanilla_res != null:
					sp.set("skeleton_data_res", _vanilla_res)
					if _rest_animation!="":_play_anim(sp, _rest_animation)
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

# A selected, visible Regent is the only owner of the decoder. The original
# scene remains behind it until a complete frame exists. Other scenes (camp,
# shop, trail and portrait) run the stock swap logic without starting a film.
const SELECT_LOOP:="res://astra_regent/observatory/idle.ogv"
var _film:VideoStreamPlayer
var _opening:=0.
var _abandoned:=false
var _select_screen:Control
var _old_position:=0.
var _starved:=0.
var _cover_start:=.0

func _stop_idle()->void:
	if is_instance_valid(_film):
		_film.hide()
		_film.stop()
		_film.stream=null
		_film.queue_free()
	_film=null
	_opening=.0
	_old_position=.0
	_starved=.0
	_cover_start=.0

func _exit_tree()->void:
	if scene_kind=="select":_stop_idle()
	if is_instance_valid(_room_moon):_sync_room_moon(false)

func _show_idle(delta:float)->void:
	var host:=get_parent() as Control
	if host==null:return
	if not is_instance_valid(_select_screen):
		_select_screen=host.find_parent("CharacterSelectScreen") as Control
	var entered:bool=is_instance_valid(_select_screen) and _select_screen.is_visible_in_tree() and bool(_select_screen.get_meta("astra_outfit",false))
	entered=entered or bool(host.get_meta("astra_lens_selected",false))
	var wanted:bool=_applied and entered and host.is_visible_in_tree() and host.modulate.a>.001
	if not wanted:
		if is_instance_valid(_film):_stop_idle()
		_abandoned=false
		return
	if _abandoned:return
	if not is_instance_valid(_film):
		if not FileAccess.file_exists(SELECT_LOOP):
			_abandoned=true
			return
		var stream:=VideoStreamTheora.new()
		stream.file=SELECT_LOOP
		_film=VideoStreamPlayer.new()
		_film.name="AstraLivingPortrait"
		_film.expand=true
		_film.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_film.focus_mode=Control.FOCUS_NONE
		_film.loop=true
		_film.volume_db=-80.
		_film.stream=stream
		_film.modulate.a=.0
		host.add_child(_film)
		var stars:=host.get_node_or_null("stars")
		if stars:host.move_child(_film,stars.get_index())
		_film.play()
		if OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":print("ASTRA_SELECT portrait active")
	var visible_area:=host.get_viewport().get_visible_rect()
	var transform0:=host.get_global_transform_with_canvas()
	var basis:=transform0.get_scale().abs()
	if basis.x<.001 or basis.y<.001:return
	var cover:=maxf(visible_area.size.x/1920.,visible_area.size.y/1080.)*1.003
	var extra_y:=maxf((1080.*cover-visible_area.size.y)*.5-34.*cover,.0)
	var extra_x:=maxf((1920.*cover-visible_area.size.x)*.5-12.*cover,.0)
	var midpoint:=visible_area.get_center()+Vector2(-extra_x,extra_y)
	_film.size=Vector2(1920.,1080.)
	_film.scale=Vector2(cover,cover)/basis
	_film.position=transform0.affine_inverse()*(midpoint-Vector2(960.,540.)*cover)
	_opening+=delta
	var now:=_film.stream_position
	if absf(now-_old_position)>.0001:
		_old_position=now
		_starved=.0
	else:_starved+=delta
	var frame_tex:=_film.get_video_texture()
	if _cover_start==.0 and frame_tex!=null and frame_tex.get_width()>0 and now>.001:_cover_start=_opening
	if _cover_start>.0:_film.modulate.a=smoothstep(.0,.166,_opening-_cover_start)
	if _starved>2.2 or (_opening>2.8 and _cover_start<=.0):
		_abandoned=true
		_stop_idle()
		push_warning("Astra selection: using the original portrait for this selection")

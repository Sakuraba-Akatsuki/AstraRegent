extends CanvasLayer

# The result layer is still active while its wipe uncovers the room.
signal uncovering_room
# Astra · 君王之剑. Only the live scene and isolated target meshes may contain enemies.
# This interface is also used when a forecast is confirmed after the picture has started.
const NIGHT:="res://astra_regent/show/night/"
const NightPass=preload("res://astra_regent/scripts/night_entry.gd")
const NightTargets=preload("res://astra_regent/scripts/night_targets.gd")
const STAR_CARDS:=["astral_pulse","bombardment","celestial_might","comet","crescent_spear","devastate","dying_star","falling_star","gamma_blast","guiding_star","lunar_blast","meteor_shower","photon_cut","radiate","seven_stars","solar_strike","stardust","supermassive","black_hole"]
var _stars:=false
var _caster_star:=Vector2(465.,454.)
const Entry=preload("res://astra_regent/scripts/blade_entry.gd")
var _entry:Entry
const Decree=preload("res://astra_regent/scripts/blade_decree.gd")
const Targets = preload("res://astra_regent/scripts/blade_targets.gd")
const DIR := "res://astra_regent/show/blade/"
const MOVIE := DIR+"judgment.ogv"
const REST := DIR+"rest.ogv"
const UI_BIT := 1 << 19
const BASE := Vector2(1920.,1080.)
const LENGTH := 12.20
const DEFAULT_REPORT_SECONDS := 10
var _film_speed := 1.0
var _report_seconds := float(DEFAULT_REPORT_SECONDS)
const EXIT_TIME := .64
enum Phase { INIT, FILM, HOLD, OUT, DONE }
enum SkipInput { NONE, MOUSE, KEY, GAMEPAD, TOUCH, ACTION, GAMEPAD_AXIS }
signal capture_finished
var _phase:int=Phase.INIT
var _capturing:=false
var _age:=0.
var _t:=0.
var _skipping:=false
var _held_skip_buttons:Dictionary={}
var _marks:Dictionary={}
var _restore_view:Viewport
var _target_masks=Targets.new()
var _battle:Texture2D
var _empty_room:Texture2D
var _added_bits:=0
var _movie:VideoStreamPlayer
var _rest:VideoStreamPlayer
var _film_mat:ShaderMaterial
var _actor_shader:Shader
var _hit_shader:Shader
var _root:Control
var _scene:ColorRect
var _world:Node2D
var _exit:ColorRect
var _exit_mat:ShaderMaterial
var _stats:Decree
var _tier:=1
var _vp:=BASE
var _extent:=BASE
var _actor_shift:=0.
var _hit_meta:Dictionary={}
var _forecast:=false
var _opening:=false
var _last_contact:=0.
var _tick:int=0
var _armed:=false
var _last_position:=-1.
var _stall:=0.
var _rest_ready:=false
var _hold_start_usec:int=0
var _logging:=false
var _saw_stats:=false
var _reported:int=0
var _material_list:Array[ShaderMaterial]=[]
var _video_source:Texture2D
var _pending_layers:Array[SubViewport]=[]
var _body_sources:Array[SubViewport]=[]
var _body_names:Array[String]=[]
var _source_extent:Vector2
var _expected:=0
var _next_mesh:=0
var _aligned:=false
var _plaque_job:Thread
var _stats_ready:=false


func _note(text:String) -> void:
	if _logging:
		print("[BladeShow] ",text)

func _get_setting(key:String, default_value:Variant) -> Variant:
	var root:=get_tree().root
	if root!=null and root.has_meta("astra_regent_settings"):
		var cfg:Variant=root.get_meta("astra_regent_settings")
		if typeof(cfg)==TYPE_DICTIONARY:
			return cfg.get(key,default_value)
	return default_value

func _ready() -> void:
	hide()
	layer=100
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_process(false)
	set_process_input(false)
	_logging=OS.get_environment("BLADE_TRACE")=="1"
	get_window().focus_exited.connect(_on_focus_exited)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	_vp=get_viewport().get_visible_rect().size
	if _vp.x<100. or _vp.y<100.:
		_vp=BASE
	var z:=minf(_vp.x/BASE.x,_vp.y/BASE.y)
	_extent=_vp/z
	if _root==null:
		return
	if _entry!=null:
		_entry.size=_vp
	_root.size=_vp
	_scene.size=_vp
	_world.position=(_vp-BASE*z)*.5
	_world.scale=Vector2.ONE*z
	_exit.size=_vp
	_stats.scale=Vector2.ONE*z
	_stats.position=_world.position
	for mat in _material_list:
		mat.set_shader_parameter("screen_space",_extent)
	if _rest!=null:
		_rest.position=_world.position
		_rest.size=BASE*z

func prepare(info:Dictionary,bodies:Array,ui_hide:Array=[]) -> void:
	_layout()
	_forecast=bool(info.get("forecast",false))
	_opening=bool(info.get("opening",false))
	_hit_meta=info.duplicate()
	var actor:Vector2=info.get("actor_feet",_vp*Vector2(.25,.67))
	_actor_shift=clampf((actor.x/_vp.x-.25)*.82,-.12,.13)
	if DisplayServer.get_name()=="headless":
		return
	_stars=STAR_CARDS.has(str(info.get("card_id","")).to_lower()) and FileAccess.file_exists(NIGHT+"event.ogv")
	if _stars:
		_caster_star=(actor-.5*_vp)/minf(_vp.x/1920.,_vp.y/1080.)+Vector2(941.,230.)
		_note("sky origin %s actor %s"%[_caster_star,actor])
		_target_masks=NightTargets.new()
		_entry=NightPass.new()
	else:
		_entry=Entry.new()
	_note("edition %s for %s"%["stars" if _stars else "blade", info.get("card_id","")])
	add_child(_entry)
	if _entry.take(get_viewport(),_vp,actor,_actor_shift,int(_get_setting("fx_tier",1))==0):
		if not _forecast:
			show()
	else:
		_entry.queue_free()
		_entry=null
	_capturing=true
	await _capture(bodies,ui_hide)
	_capturing=false
	capture_finished.emit()

func _mark(item:CanvasItem,mask:int) -> void:
	_marks[item]=mask
	RenderingServer.canvas_item_set_visibility_layer(item.get_canvas_item(),mask)

func _restore_capture_state() -> void:
	for item in _marks:
		if is_instance_valid(item):
			RenderingServer.canvas_item_set_visibility_layer(item.get_canvas_item(),item.visibility_layer)
	_marks.clear()
	if is_instance_valid(_restore_view):
		_restore_view.canvas_cull_mask &= ~_added_bits
	_added_bits=0
	_restore_view=null

func _vp_copy(top:Viewport,mask:int,transparent:bool) -> SubViewport:
	var v:=SubViewport.new()
	v.size=Vector2i(_vp)
	v.disable_3d=true
	v.transparent_bg=transparent
	v.canvas_cull_mask=mask
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(v)
	v.world_2d=top.find_world_2d()
	v.canvas_transform=top.canvas_transform
	v.global_canvas_transform=top.global_canvas_transform
	return v

func _capture(bodies:Array,ui_hide:Array) -> void:
	var top:=get_viewport()
	var visible_mask:=top.canvas_cull_mask
	var seen:Dictionary={}
	var groups:Array[Array]=[]
	var flags:=0
	for body in bodies:
		if not is_instance_valid(body) or not body is CanvasItem or body.get_viewport()!=top or seen.has(body):
			continue
		seen[body]=true
		# Reserve independent bits for every ordinary enemy. Excess objects share the last pass.
		var slot:=mini(17,seen.size()-1)
		var bit:=1<<(18-slot)
		if slot==groups.size():
			groups.append([])
		groups[slot].append(str(body.get_parent().name))
		flags|=bit
		var branch:Array[Node]=body.find_children("*","CanvasItem",true,false)
		var ancestor:Node=body.get_parent()
		branch.append(body)
		for render_item:CanvasItem in branch:
			if render_item.get_viewport()==top and (render_item.visibility_layer&visible_mask)!=0:
				_mark(render_item,bit)
		branch.clear()
		while ancestor!=null and not (ancestor is CanvasLayer or ancestor is Viewport):
			if ancestor is CanvasItem:
				branch.append(ancestor)
			ancestor=ancestor.get_parent()
		for item:CanvasItem in branch:
			if item.get_viewport()==top and (item.visibility_layer & visible_mask)!=0:
				_mark(item,int(_marks.get(item,item.visibility_layer))|bit)
	var ignored:=ui_hide.duplicate()
	var room:=get_parent()
	for sword in top.find_children("SpineSword","CanvasItem",true,false):
		var item:Node=sword.get_parent()
		if item is CanvasItem and (item.name==&"SovereignBlade" or item.scene_file_path.ends_with("/sovereign_blade.tscn") or item.has_node("SpineSword/SwordBone/ScaleContainer/AstraBladeRoot")):
			ignored.append(item)
			_note("hidden native blade from capture")
	for fx_root in room.find_children("AstraFxLayer","CanvasItem",true,false):
		# The HD throne model is a sibling of the transient effects, not an effect.
		for child in fx_root.get_children():
			if child is CanvasItem and child.name!=&"AstraMoonlight":
				ignored.append(child)
	for pattern in ["AstraHeadCutin","AstraFirmament_*","AstraCosmos_*","AstraRepertoireSky_*"]:
		for effect in room.find_children(pattern,"CanvasItem",true,false):
			if is_instance_valid(effect) and effect.is_visible_in_tree():
				ignored.append(effect)
	_added_bits=(flags|UI_BIT)&~visible_mask
	if _added_bits!=0:
		_restore_view=top
		top.canvas_cull_mask|=_added_bits
	for ui in ignored:
		if not is_instance_valid(ui) or not ui is Node:
			continue
		# Canvas visibility cascades through the parent. Cull the whole UI branch once.
		if ui is CanvasItem and ui.get_viewport()==top and (ui.visibility_layer&visible_mask)!=0:
			_mark(ui,UI_BIT)
	var copies:Array[SubViewport]=[_vp_copy(top,(visible_mask | flags) & ~UI_BIT,top.transparent_bg),_vp_copy(top,visible_mask & ~UI_BIT & ~flags,top.transparent_bg)]
	for index in groups.size():
		copies.append(_vp_copy(top,1<<(18-index),true))
	for n in top.find_children("*","CanvasLayer",true,false):
		var layer_node:=n as CanvasLayer
		if layer_node==self or not layer_node.visible:
			continue
		var host:Viewport=layer_node.custom_viewport if layer_node.custom_viewport!=null else layer_node.get_viewport()
		if host!=top:
			continue
		var canvas:=layer_node.get_canvas()
		for capture in copies:
			var rid:=capture.get_viewport_rid()
			RenderingServer.viewport_attach_canvas(rid,canvas)
			RenderingServer.viewport_set_canvas_transform(rid,canvas,layer_node.get_final_transform())
			RenderingServer.viewport_set_canvas_stacking(rid,canvas,layer_node.layer,layer_node.get_index())
	await RenderingServer.frame_post_draw
	_restore_capture_state()
	if _phase!=Phase.DONE and is_inside_tree() and not is_queued_for_deletion():
		# Keep the frozen battle textures on the GPU. Read only enemy masks and do that
		# while the camera is already moving.
		for v in copies:
			v.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_pending_layers=[copies[0],copies[1]]
		_battle=copies[0].get_texture()
		_empty_room=copies[1].get_texture()
		_source_extent=_extent
		_expected=bodies.size()
		for index in groups.size():
			_body_sources.append(copies[index+2])
			_body_names.append(",".join(groups[index]))
		return
	for v in copies:
		if is_instance_valid(v):
			v.queue_free()

func _release_snapshots() -> void:
	for list in [_body_sources,_pending_layers]:
		for v in list:
			if is_instance_valid(v) and not v.is_queued_for_deletion():
				v.queue_free()
		list.clear()

func _progress_setup(pos:float) -> void:
	# The first impact is more than five seconds away. Spread the work over separate draws.
	if pos<.32 or (_stats_ready and _rest.stream!=null):
		return
	if not _aligned:
		if not _body_sources.is_empty():
			var v:SubViewport=_body_sources.pop_front()
			var label:String=_body_names.pop_front()
			var img:=v.get_texture().get_image()
			if not _target_masks.accept(img,_source_extent,label):
				_note("no visible silhouette for "+label)
			v.queue_free()
			return
		_target_masks.arrange()
		_aligned=true
		for mat in _material_list:
			mat.set_shader_parameter("focal",_target_masks.focal)
			mat.set_shader_parameter("zoom",_target_masks.zoom)
			mat.set_shader_parameter("tilt",_target_masks.tilt)
		_note("captured %d/%d masks, size %s, centre %s, zoom %.3f, roll %.3f"%[_target_masks.subjects.size(),_expected,_vp,_target_masks.focal,_target_masks.zoom,_target_masks.tilt])
		return
	if _next_mesh<_target_masks.subjects.size():
		_add_target(_next_mesh)
		_next_mesh+=1
		if _next_mesh==_target_masks.subjects.size():
			_note("ready: %d fragments at %.3f"%[_target_masks.shards,pos])
		return
	# Keep the PNG decode and mipmap work off the combat thread. UI nodes and
	# textures are still created on the main thread once the worker has returned.
	if pos>=1.55 and not _stats_ready:
		if _plaque_job==null:
			_plaque_job=Thread.new()
			if _plaque_job.start(Decree.decode_plaque)!=OK:
				_plaque_job=null
				_fill_board()
		elif not _plaque_job.is_alive():
			_fill_board()
		return
	if pos>=3.1 and _rest.stream==null:
		_prepare_hold()

func _prepare_hold()->void:
	if _rest.stream==null:
		var rest_stream:=VideoStreamTheora.new()
		rest_stream.file=NIGHT+"rest.ogv" if _stars else REST
		_rest.stream=rest_stream

func _fill_board()->void:
	var image:Image
	if _plaque_job!=null and _plaque_job.is_started():
		image=_plaque_job.wait_to_finish() as Image
		_plaque_job=null
	_stats.configure(_hit_meta,_tier==0,image)
	_stats_ready=true

func _movie_node(file:String,loop:bool) -> VideoStreamPlayer:
	var pl:=VideoStreamPlayer.new()
	pl.name="BladeHold" if loop else "BladeFilm"
	pl.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pl.expand=true
	pl.loop=loop
	pl.volume_db=-80.
	pl.bus=&"SFX" if AudioServer.get_bus_index("SFX")>=0 else &"Master"
	if not loop:
		var stream:=VideoStreamTheora.new()
		stream.file=file
		pl.stream=stream
		pl.speed_scale=_film_speed
	pl.position=Vector2(-12.,-12.)
	pl.size=Vector2(1.,1.)
	_root.add_child(pl)
	return pl

func _shader(key:String) -> Shader:
	var sh:=Shader.new()
	sh.code=FileAccess.get_file_as_string((NIGHT if _stars else DIR)+key+".gdshader")
	return sh

func _mat(sh:Shader) -> ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=sh
	material.set_shader_parameter("tier",float(_tier))
	material.set_shader_parameter("focal",_target_masks.focal)
	material.set_shader_parameter("zoom",_target_masks.zoom)
	material.set_shader_parameter("tilt",_target_masks.tilt)
	material.set_shader_parameter("screen_space",_extent)
	if _video_source!=null:
		material.set_shader_parameter("film",_video_source)
	_material_list.append(material)
	return material

func _set_frame_source(s:Texture2D) -> void:
	if s==null or s==_video_source:
		return
	_video_source=s
	for m in _material_list:
		m.set_shader_parameter("film",s)

func _add_target(i:int) -> void:
	if _stars:
		_night_target(i)
		return
	var u:Dictionary=_target_masks.subjects[i]
	var mesh:Mesh=_target_masks.fragment_mesh(i,_tier)
	if mesh==null or mesh.get_surface_count()==0:
		return
	var pic:Texture2D=u.tex
	var m:=_mat(_actor_shader)
	m.set_shader_parameter("actor",pic)
	m.set_shader_parameter("texel_size",Vector2.ONE/pic.get_size())
	m.set_shader_parameter("unit_scale",float(u.unit.x))
	m.set_shader_parameter("orientation",_target_masks.orientation)
	m.set_shader_parameter("pivot",u.anchor)
	m.set_shader_parameter("span",u.span)
	m.set_shader_parameter("clock_seed",float(i)*.271)
	var node:=MeshInstance2D.new()
	node.name="Victim"+str(i)
	node.texture=pic
	node.mesh=mesh
	node.material=m
	_world.add_child(node)
	var sparkle:=_rect(_world,"Hit"+str(i))
	sparkle.size=Vector2(680.,402.)
	sparkle.z_index=2
	sparkle.color=Color.WHITE
	sparkle.position=Vector2.ZERO
	var gl:=_mat(_hit_shader)
	gl.set_shader_parameter("span",u.span)
	gl.set_shader_parameter("size_mul",1.16 if _target_masks.subjects.size()==1 else .77)
	gl.set_shader_parameter("seed",float(i)+1.3)
	sparkle.material=gl
	_note("target %s rect %s contact %s span %.1f"%[u.name,u.box,u.anchor,u.span])

func _rect(parent:Node,key:String) -> ColorRect:
	var r:=ColorRect.new()
	r.name=key
	r.color=Color.BLACK
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

func _build() -> void:
	_root=Control.new()
	_root.name="SovereignJudgment"
	_root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_scene=_rect(_root,"LiveBattle")
	_scene.color=Color.WHITE
	_film_mat=_mat(_shader("field"))
	_film_mat.set_shader_parameter("battle",_battle)
	_film_mat.set_shader_parameter("empty_room",_empty_room if _empty_room!=null else _battle)
	_film_mat.set_shader_parameter("actor_shift",_actor_shift)
	if _stars:
		_film_mat.set_shader_parameter("caster",_caster_star)
	if is_instance_valid(_entry) and _entry.carries():
		_film_mat.set_shader_parameter("carries",1.)
	_scene.material=_film_mat
	_movie=_movie_node((NIGHT+"event.ogv") if _stars else MOVIE,false)
	_world=Node2D.new()
	_world.name="CapturedBodies"
	_root.add_child(_world)
	_actor_shader=_shader("body")
	_hit_shader=_shader("dust" if _stars else "contact")
	_world.visible=false
	# The last still bridges the new stream's first decode and is also the silent fallback.
	_rest=_movie_node(REST,true)
	_rest.visible=false
	_stats=Decree.new()
	_stats.name="RealResult"
	_stats.size=BASE
	_stats.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stats)
	_stats.hide()
	_stats.wait_seconds=_report_seconds
	_exit=_rect(_root,"ReturnToRewards")
	_exit.visible=false
	_exit.color=Color.WHITE
	_exit_mat=ShaderMaterial.new()
	_exit_mat.shader=_shader("exit")
	_exit.material=_exit_mat
	_layout()
	_sync_sound()
	_movie.finished.connect(_completed)
	if _entry==null:
		_movie.play()
	_set_frame_source(_movie.get_video_texture())
	_note("play %s forecast=%s tier=%s"%[_hit_meta.get("card_id",""),_forecast,_tier])

# Reserve the screen synchronously at CardPlayStarted. Do not ask the director to
# hide its combat model until the one-shot viewports have seen the equipped skin.
func reserve_opening(director:Node,info:Dictionary)->void:
	show()
	if _capturing:
		await capture_finished
	if _phase==Phase.DONE or not is_inside_tree() or is_queued_for_deletion():
		return
	if not is_instance_valid(director) or not director.is_inside_tree():
		_finish()
		return
	director.call("_play_kill_show",self,info)

func start(info:Dictionary,_amount:float) -> void:
	if _phase==Phase.DONE or is_queued_for_deletion():
		return
	# Latch this solo presentation once. The combat clock, victory prediction,
	# input guards and looping portrait use the original time base.
	var percent:=int(_get_setting("kill_show_speed_pct",100))
	_film_speed=float(percent)*.01 if percent in [125,150] else 1.0
	_report_seconds=float(clampi(int(_get_setting("kill_show_report_seconds",DEFAULT_REPORT_SECONDS)),2,10))
	_tier=clampi(int(_get_setting("fx_tier",1)),0,2)
	if not bool(_get_setting("enable_kill_show",true)) or not FileAccess.file_exists(NIGHT+"event.ogv" if _stars else MOVIE):
		_finish()
		return
	show()
	set_process_input(true)
	if _capturing:
		await capture_finished
	if _phase==Phase.DONE or not is_inside_tree() or is_queued_for_deletion():
		return
	if _battle==null:
		_note("no battle capture, release")
		_finish()
		return
	if not _saw_stats:
		_hit_meta=info.duplicate()
		# The settled path starts only from OnVictory. A forecast reports real stats later.
		_saw_stats=not _forecast
	_build()
	_age=0.
	_t=0.
	_tick=Time.get_ticks_usec()
	_phase=Phase.FILM
	set_process(true)

func attack_progress() -> void:
	# A continuing multi-hit play owns only its short opening, not an unbounded wait.
	if _opening and not _saw_stats:
		_last_contact=_t

func update_settled_stats(info:Dictionary) -> void:
	_saw_stats=true
	_hit_meta=info.duplicate()
	if is_instance_valid(_stats):
		_stats.bind_result(_hit_meta)
	_note("settled damage=%s hits=%s"%[info.get("damage",0),info.get("hits",0)])

func _sync_sound() -> void:
	if _movie==null:
		return
	var enabled:=bool(_get_setting("enable_sfx",true))
	var vol:=clampf(float(_get_setting("sfx_volume",85))/100.,0.,1.5)
	if _phase==Phase.OUT:
		vol*=1.-smoothstep(0.,.20,_t)
	var db:=linear_to_db(vol)-1.0 if enabled and vol>.001 else -80.
	if not is_equal_approx(_movie.volume_db,db):
		_movie.volume_db=db

func _completed() -> void:
	if _phase==Phase.FILM:
		_enter_hold()

func _enter_hold() -> void:
	if _phase!=Phase.FILM:
		return
	_phase=Phase.HOLD
	_hold_start_usec=Time.get_ticks_usec()
	_t=0.
	_world.hide()
	# Freeze the exact last presented frame rather than clearing the screen during handover.
	var shot:=get_viewport().get_texture().get_image()
	if shot!=null and not shot.is_empty():
		_film_mat.set_shader_parameter("battle",ImageTexture.create_from_image(shot))
		_film_mat.set_shader_parameter("armed",0.)
	if _movie.is_playing():
		_movie.stop()
	_prepare_hold()
	if not _stats_ready:
		_fill_board()
	_rest.play()
	_stats.bind_result(_hit_meta)
	_note("hold age=%.3f"%_age)

func _out() -> void:
	if _phase==Phase.OUT or _phase==Phase.DONE:
		return
	var snap:=get_viewport().get_texture().get_image()
	if snap==null or snap.is_empty():
		_finish()
		return
	_exit_mat.set_shader_parameter("poster",ImageTexture.create_from_image(snap))
	uncovering_room.emit()
	_exit_mat.set_shader_parameter("progress",0.)
	_exit_mat.set_shader_parameter("aspect",_vp.x/_vp.y)
	_exit_mat.set_shader_parameter("mild",_tier==0)
	if is_instance_valid(_entry):
		_entry.hide()
	_scene.hide()
	_world.hide()
	_rest.hide()
	if _rest.stream!=null and _rest.is_playing():
		_rest.stop()
	_stats.hide()
	_exit.show()
	_phase=Phase.OUT
	_t=0.
	_note("release age=%.3f skipped=%s"%[_age,_skipping])

func _process(_delta:float) -> void:
	if _phase==Phase.INIT or _phase==Phase.DONE:
		return
	var now:=Time.get_ticks_usec()
	var dt:=clampf(float(now-_tick)/1000000.,0.,.125)
	_tick=now
	_age+=dt
	_t+=dt
	if not bool(_get_setting("enable_kill_show",true)):
		_finish()
		return
	_sync_sound()
	match _phase:
		Phase.FILM:
			# A card preview can authorize a windup, never a result. Only the actual combat
			# victory unlocks the film and the statistics. The game owns all play timing.
			if _opening and not _saw_stats:
				if is_instance_valid(_entry):
					_entry.windup(dt)
				if _t-_last_contact>1.75 or _t>6.:
					_note("opening timed out before confirmed victory")
					_finish()
				return
			if _skipping:
				_out()
				return
			if is_instance_valid(_entry) and _entry.step(dt,_movie):
				_entry.hide()
				_entry.queue_free()
				_entry=null
			var pos:=_movie.stream_position
			_progress_setup(pos)
			var tex:=_movie.get_video_texture()
			if tex!=null:
				_set_frame_source(tex)
				if not _armed and tex.get_width()>0 and pos>.004:
					_armed=true
					_film_mat.set_shader_parameter("armed",1.)
			_world.visible=_armed and ((pos>=8.82 and pos<=12.79) if _stars else (pos>=5.48 and pos<=8.64))
			if pos>_last_position:
				_last_position=pos
				_stall=0.
			else:
				_stall+=dt
			if _logging and (_reported==0 or int(pos*60.)>=_reported):
				_note("clock frame=%d time=%.3f age=%.3f"%[int(pos*60.),pos,_age])
				_reported=int(pos*60.)+30
			if _stall>2. or _age>20.:
				_note("decoder stalled, release")
				_finish()
			elif pos>=(15.6 if _stars else LENGTH)-.034:
				_enter_hold()
		Phase.HOLD:
			# Real elapsed time, independent of the decoder, time scale and stalls.
			_t=maxf(0.,float(now-_hold_start_usec)/1000000.)
			# Keep the final display interval inside the deadline, including the GPU readback.
			var budget:=clampf(dt+.019,.032,.079)
			if _t+budget>=_report_seconds:
				_note("auto return after %.3fs"%_t)
				_out()
				return
			# A native full-frame shot, with no portrait mesh or vertex offsets. Keep the title
			# on a separate layer and leave the last film frame under the first decoder tick.
			if not _rest_ready and _rest.is_playing() and _rest.stream_position>.013:
				var tex:=_rest.get_video_texture()
				if is_instance_valid(tex) and tex.get_width()>0:
					_rest.show()
					_rest_ready=true
					_note("settlement video %dx%d"%[tex.get_width(),tex.get_height()])
			_stats.visible=_saw_stats
			if _stats.visible:
				_stats.reveal(_t)
				_stats.position.y=(_vp.y-BASE.y*_stats.scale.y)*.5+14.*_stats.scale.y*(1.-smoothstep(.02,.37,_t))
		Phase.OUT:
			var duration:=.235 if _skipping else EXIT_TIME
			_exit_mat.set_shader_parameter("progress",clampf(_t/duration,0.,1.))
			if _t>=duration:
				_finish()

func cancel_forecast() -> void:
	_finish()

func _finish() -> void:
	if _phase==Phase.DONE:
		return
	_note("done age=%.3f"%_age)
	_phase=Phase.DONE
	_release_snapshots()
	_restore_capture_state()
	# Direct cancellation can bypass the wipe entirely.
	uncovering_room.emit()
	hide()
	set_process(false)
	for v in [_movie,_rest]:
		if is_instance_valid(v) and v.stream!=null and v.is_playing():
			v.stop()
	if _held_skip_buttons.is_empty():
		queue_free()
	else:
		# Release the large render surfaces even while an input is held down.
		if is_instance_valid(_root):
			_root.queue_free()
			_root=null
		_material_list.clear()
		_battle=null
		_empty_room=null
		_target_masks.subjects.clear()

func _exit_tree() -> void:
	if _plaque_job!=null and _plaque_job.is_started():
		_plaque_job.wait_to_finish()
		_plaque_job=null
	_restore_capture_state()
	if _capturing:
		_capturing=false
		capture_finished.emit()

func _on_joy_connection_changed(device:int,connected:bool) -> void:
	if connected:
		return
	for button:Vector3i in _held_skip_buttons.keys():
		if button.x in [SkipInput.GAMEPAD,SkipInput.GAMEPAD_AXIS] and button.y==device:
			_held_skip_buttons.erase(button)
	if _phase==Phase.DONE and _held_skip_buttons.is_empty():
		queue_free()

func _on_focus_exited() -> void:
	_held_skip_buttons.clear()
	if _phase==Phase.DONE:
		queue_free()

const SKIP_ACTIONS := [&"ui_accept", &"ui_cancel", &"ui_select"]

func _classify_skip_event(event: InputEvent) -> Vector3i:
	var action_index := -1
	for i in SKIP_ACTIONS.size():
		if InputMap.has_action(SKIP_ACTIONS[i]) and event.is_action(SKIP_ACTIONS[i]):
			action_index = i
			break
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] or action_index >= 0:
			return Vector3i(SkipInput.MOUSE, mb.device, mb.button_index)
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode in [KEY_SPACE, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER] or ke.physical_keycode in [KEY_SPACE, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER] or action_index >= 0:
			var code: int = int(ke.physical_keycode) if ke.physical_keycode != 0 else int(ke.keycode)
			return Vector3i(SkipInput.KEY, ke.device, code)
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START] or action_index >= 0:
			return Vector3i(SkipInput.GAMEPAD, jb.device, jb.button_index)
	elif event is InputEventJoypadMotion and action_index >= 0:
		return Vector3i(SkipInput.GAMEPAD_AXIS, event.device, event.axis)
	elif event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		return Vector3i(SkipInput.TOUCH, te.device, te.index)
	elif event is InputEventAction and action_index >= 0:
		return Vector3i(SkipInput.ACTION, event.device, action_index)
	return Vector3i.ZERO

func _input(event: InputEvent) -> void:
	var button := _classify_skip_event(event)
	if _phase == Phase.DONE and not _held_skip_buttons.has(button):
		return

	# Consume both the press and its release before returning focus to rewards.
	get_viewport().set_input_as_handled()

	if button == Vector3i.ZERO:
		return

	var pressed := event.is_pressed()
	if event is InputEventJoypadMotion:
		pressed = false
		for action in SKIP_ACTIONS:
			if InputMap.has_action(action) and event.is_action_pressed(action, false, true):
				pressed = true
				break
	if not pressed:
		_held_skip_buttons.erase(button)
		if _phase == Phase.DONE and _held_skip_buttons.is_empty():
			queue_free()
		return

	if event.is_echo() or _held_skip_buttons.has(button):
		return

	# Wheel bindings deliver a single impulse and may never send a button-up.
	if not (event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]):
		_held_skip_buttons[button] = true

	# Anti-misclick grace windows:
	# - First 0.40s of show (ignores the card-play click that triggered the lethal blow!)
	# - First 0.35s of HOLD (prevents accidental skip as the result appears.)
	if _age < 0.40 or (_phase == Phase.HOLD and _t < 0.35):
		return
	if _skipping or _phase >= Phase.OUT or _phase == Phase.INIT:
		return

	_skipping = (_phase != Phase.HOLD)
	if _opening and not _saw_stats:
		return
	_out()

func _night_target(i:int) -> void:
	var u:Dictionary=_target_masks.subjects[i]
	var pic:Texture2D=u.tex
	var geometry:Mesh=_target_masks.fragment_mesh(i,_tier)
	for pass_id in [0,1,2]:
		var dust:bool=pass_id==2
		var g:Mesh=_target_masks.dust_mesh(i,_tier) if dust else geometry
		if g==null or g.get_surface_count()==0:
			continue
		var mat:=_mat(_hit_shader if dust else _actor_shader)
		mat.set_shader_parameter("actor",pic)
		mat.set_shader_parameter("extent",u.box.size)
		mat.set_shader_parameter("texel_size",Vector2.ONE/pic.get_size())
		mat.set_shader_parameter("placed",u.placed)
		mat.set_shader_parameter("clock_seed",float(i)*.271+.09)
		mat.set_shader_parameter("unit_scale",float(u.unit.x))
		mat.set_shader_parameter("source_center",u.box.get_center())
		if not dust:
			mat.set_shader_parameter("echo",1. if pass_id==0 else 0.)
		var node:=MeshInstance2D.new()
		node.name=("Motes" if dust else ("Mirror" if pass_id==0 else "Captured"))+str(i)
		node.texture=pic
		node.mesh=g
		node.material=mat
		node.z_index=pass_id
		_world.add_child(node)
	_note("stellar mask %s %s -> %s"%[u.name,u.box,u.placed])


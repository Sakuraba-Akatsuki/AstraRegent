extends "res://astra_regent/scripts/astra_eclipse.gd"
# Own only Void Form. Lunar Blast, turn state, damage and the cost of a play
# still come from the base eclipse and the card's owner in the combat bridge.
const TEMPLE_PATH := "res://astra_regent/vfx/void_temple_wide.png"
const GALAXY := preload("res://astra_regent/vfx/sig_dust_galaxy.png")
const OLD_FORM := "res://scenes/vfx/forms/void/vfx_void_form_idle_vfx.tscn"
const POWER_POP := "res://scenes/vfx/power_applied_vfx.tscn"
const POWER_ART := "res://images/powers/void_form_power.png"
const ENEMY_NOTICE := "res://scenes/combat/enemy_turn_banner.tscn"
const PALE := Color("eee6ff")
const LILAC := Color("c0abff")
const SHADOW := Color("100e28")

# p is a position on the posed actor, not a UV in an individual attachment.
# The same star field passes through hair, sleeve, skin and the skirt panels.
const INK := """
uniform vec4 void_ink = vec4(0.);
uniform sampler2D void_cloud : source_color, filter_linear, repeat_disable;
uniform sampler2D void_galaxy : source_color, filter_linear, repeat_disable;
float vf_hash(vec2 cell) {
    vec3 h=fract(cell.xyx*vec3(.1031,.1030,.0973));
    h+=dot(h,h.yzx+33.33);
    return fract((h.x+h.y)*h.z);
}
float vf_points(vec2 v,float t) {
    vec2 cell=floor(v);
    float s=vf_hash(cell);
    vec2 p=fract(v)-(.16+.68*fract(vec2(49.,336.)*s));
    float d=dot(p,p);
    return smoothstep(.51,.987,s)*(.79+.21*sin(t*2.1+128.*s))*
        (exp(-d*137.)+.21*exp(-d*24.));
}
vec3 vf_dye(vec3 base,vec2 p,float edge,float wing,float chair) {
    float t=void_ink.y;
    float glint=void_ink.w;
    float luma=dot(base,vec3(.22,.61,.17));
    // A wave moves from the fingers over the shoulders and down to the hem.
    float distance0=length((p-vec2(.38,-.135))*vec2(.81,1.))+.046*sin(8.9*p.x-5.*p.y);
    float distance1=void_ink.z*2.24-distance0;
    float mask=void_ink.x*smoothstep(-.025,.12,distance1);
    float seam=exp(-abs(distance1)*24.)*void_ink.x;
    float rise=.5+.5*sin(t*.82);
    vec3 rim=mix(vec3(.55,.51,.99),vec3(.99,.75,1.),smoothstep(-.42,.95,p.x+.35*p.y));
    // Preserve the gold crest and the real velvet quilting, even at the peak.
    if(chair>.5) {
        float gilded=smoothstep(.016,.143,base.r-base.b);
        vec3 velvet=base*vec3(.56,.49,.61)*(.38+.55*luma)+vec3(.012,.008,.037);
        velvet+=vec3(.30,.257,.141)*gilded*luma;
        float metal=pow(smoothstep(.55,.963,luma),2.)*(.76+.24*cos(4.81*p.y+t*.84));
        velvet+=vec3(.186,.153,.173)*metal+rim*(.231*edge+.026*glint)*(.66+luma*.4);
        return mix(base,velvet,mask)+seam*rim*.27;
    }
    float face=1.-smoothstep(.032,.117,length((p-vec2(.018,-.278))*vec2(1.33,.91)));
    float upper=1.-smoothstep(-.04,.149,p.y+.22*p.x);
    float hair=clamp(.92*upper+.53*smoothstep(.022,.145,base.b-base.r),0.,1.);
    hair*=1.-.82*face;
    float cloth=smoothstep(.44,.83,p.y);
    vec2 skyUV=vec2(.49,.49)+p*vec2(.204,.291)+.043*vec2(sin(.84*t),cos(.63*t));
    vec3 mist=textureLod(void_cloud,clamp(skyUV,.005,.995),0.).rgb;
    // A narrow oblique galaxy in the gown with a blue-white star nursery.
    vec2 v=p-vec2(-.032+.025*sin(.81*t),.846+.021*cos(.63*t));
    vec2 d=vec2(.802*v.x-.597*v.y,.597*v.x+.802*v.y);
    d.y+=.025*sin(9.*d.x+.83*t);
    vec2 local=d*vec2(.83,3.12);
    vec3 spiral=textureLod(void_galaxy,clamp(.5+local,.003,.997),0.).rgb;
    float milky=dot(spiral,vec3(.34,.33,.33));
    float ribbon=exp(-abs(d.y)*20.-4.*d.x*d.x);
    float filament=exp(-abs(.37*p.x+p.y-.339+.017*sin(p.x*11.+.57*t))*28.);
    float dust=vf_points(p*9.51+vec2(.043,-.052)*t,t)+.39*vf_points(p*19.6-vec2(.051,.143)*t,t);
    // Retain the character's line work and shade the face independently.
    float spec=pow(clamp(luma,0.,1.),3.1);
    float gleam=pow(max(luma,0.),3.36)*hair;
    vec3 ink=vec3(.008,.005,.044)+vec3(.134,.079,.205)*spec;
    ink+=base*.07+vec3(.486,.361,.657)*gleam;
    float frost=smoothstep(.71,.968,luma)*.7*(.37+.63*upper);
    ink+=rim*.139*frost;
    ink+=mist*vec3(.23,.21,.54)*(.42+.51*cloth+.28*glint);
    ink+=vec3(.36,.36,.87)*(.195*ribbon+.229*filament)*(.7+.3*rise);
    ink+=vec3(.49,.56,1.)*milky*(.78+.34*glint)*smoothstep(.29,.71,p.y);
    ink+=vec3(.87,.75,1.)*dust*(.86+.51*ribbon+.31*glint)*(1.-.57*hair);
    ink=mix(ink,vec3(.03,.017,.064)+base*vec3(.227,.151,.286),face*.78);
    ink*=mix(vec3(1.),vec3(.51,.48,.61),wing);
    ink+=rim*edge*(.76+.13*glint);
    return mix(base,ink,mask)+seam*vec3(.54,.50,.97)*.84;
}
"""

# The plate contains only architecture, sky and a bare platform. It is decoded
# once. The player, HP, opponent, moving rock fragments and stars are live.
const TEMPLE := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 moment;
uniform vec4 framing; // ground, caster x, camera zoom, aspect
uniform vec4 invocation; // time, depth, projected palm x, backlight y
uniform float drift_x;
uniform sampler2D mist : source_color, filter_linear, repeat_disable;
varying float opacity;
void vertex(){opacity=COLOR.a;}
void fragment(){
    // The viewport defines coverage. The battle plane defines the horizon.
    // Only UVs on this layer change; the camera, sprites and cards never do.
    vec2 screen=SCREEN_UV;
    float t=moment.x;
    float gate=moment.y;
    float energy=moment.z;
    float swell=moment.w;
    float zoom=clamp(framing.z,.68,1.16);
    float ground=clamp(framing.x,.49,.82);
    float aspect=framing.w;
    float wide=smoothstep(1.8,2.55,aspect);
    float span=clamp(.927*pow(.9/zoom,.38)*pow(aspect/1.778,.44),.63,.985);
    float horizon=clamp(ground-.138*zoom/.9,.38,.71);
    float shift=.49*(1.-span);
    float pan=clamp(drift_x,-shift,shift);
    float ceiling=.001+.012*smoothstep(.75,1.0,zoom)+.023*wide;
    float x=(screen.x-.5)*span+.5-pan;
    float y=screen.y<horizon?mix(ceiling,.63,screen.y/horizon):
        mix(.63,.991-.057*wide,(screen.y-horizon)/(1.-horizon));
    vec2 uv=clamp(vec2(x,y),vec2(.0008),vec2(.9992));
    vec2 dp=(screen-vec2(framing.y,ground-.186*zoom))*vec2(aspect,1.);
    vec3 plate=texture(TEXTURE,uv).rgb;
    vec2 dustUV=uv*vec2(.88,.61)+vec2(.058+.024*sin(t*.28),.165-.061*sin(t*.34));
    vec3 fog=texture(mist,dustUV).rgb;
    float density=dot(fog,vec3(.35,.28,.37));
    float radius=length(dp*vec2(.91,1.01));
    float torn=radius-.094*density+.019*sin(dp.x*15.38+dp.y*19.13);
    float reach=(max(framing.y,1.-framing.y)*aspect+.82)*gate;
    float lived=1.-smoothstep(reach-.18,reach+.03,torn);
    float leading=exp(-16.*abs(reach-torn-.052))*(1.-smoothstep(.76,1.,gate));
    float band=smoothstep(.27,.57,uv.y)*(1.-smoothstep(.61,.698,uv.y));
    float luminous=max(.0,plate.b-plate.r*1.091);
    vec3 light=vec3(.50,.391,.96);
    vec3 colour=plate*vec3(.88,.857,.963)*(.86+.14*energy+.075*swell);
    colour+=light*(leading*(.092+.31*density)+band*density*(.11+.089*swell));
    colour+=light*pow(max(.0,luminous*1.4),2.)*(.24+.61*swell);
    float crack=smoothstep(.76,.864,uv.y)*smoothstep(.12,.32,luminous+.018);
    colour+=crack*vec3(.58,.48,1.)*(.25+.13*sin(t*2.17+uv.x*18.)+.52*swell);
    float halo=(1.-smoothstep(.12,.46,radius));
    colour+=vec3(.054,.021,.12)*halo*swell;
    // Highlights follow the distant stars and the edges of the flagstones.
    float pulse=.5+.5*cos(dot(uv,vec2(391.3,241.))+t*2.86);
    colour+=vec3(.3,.35,.64)*smoothstep(.31,.78,plate.b)*pulse*(1.-smoothstep(.12,.31,uv.y));
    float frost=exp(-pow(abs(radius-.61*gate)*6.,2.))*(1.-smoothstep(.51,1.,gate));
    colour+=light*band*density*frost;
    float wave=exp(-abs(abs(dp.x)-.57*gate)*5.)*swell;
    colour+=vec3(.28,.162,.49)*smoothstep(.085,.20,luminous)*wave*smoothstep(.645,.828,uv.y);
    float cover=mix(lived,1.,smoothstep(.93,1.,gate));
    if (invocation.y>.001) {
        // The actors and HUD sit above this canvas. Darken only the
        // architecture, then reveal the flagstones from the palm strike.
        float age=invocation.x;
        vec2 q=(screen-vec2(invocation.z,ground-.038*zoom))*vec2(aspect,1.);
        float arc=length(q*vec2(.91,1.04))-.11*density+.015*sin(q.x*17.+q.y*13.);
        float dist=(max(invocation.z,1.-invocation.z)*aspect+.89)*gate-.11;
        float pane=smoothstep(-.058,.157,dist-arc);
        float front=exp(-20.*abs(dist-arc-.037))*smoothstep(.961,1.11,age)*(1.-smoothstep(.62,.99,gate));
        vec2 axis=(screen-vec2(mix(framing.y,invocation.z,.47),invocation.w))*vec2(aspect,1.);
        vec2 local=axis*vec2(1.,.77)/zoom;
        float well=exp(-11.*length(local));
        float rays=pow(max(.0,1.-abs(local.x)*4.8),3.)*(.32+.68*density);
        float veil=exp(-2.94*length(local))*(.44+density);
        float gleam=pow(smoothstep(.62,.86,plate.b),2.);
        vec3 sky=vec3(.007,.004,.029)+vec3(.059,.039,.145)*(veil+density*.58);
        sky+=vec3(.21,.143,.51)*(well+rays*.54)*smoothstep(.14,.65,age);
        sky+=vec3(.44,.44,.95)*gleam*.8;
        sky+=plate*vec3(.063,.035,.111);
        sky+=light*(.048+.092*density)*exp(-26.*abs(.17-length(local*.86)));
        vec3 gate_colour=mix(sky,colour,pane);
        gate_colour+=vec3(.29,.222,.625)*front*(.46+density);
        colour=mix(colour,gate_colour,invocation.y);
        cover=mix(cover,1.,invocation.y);
    }
    COLOR=vec4(colour,opacity*cover);
}
"""

var _temple:ShaderMaterial
var _scene:Control
var _stage:CanvasItem
var _contacts:Node2D
var _viewport_fit:=Vector4.ZERO
const UNDER_STAGE:=&"astra_void_behind_count"
var _behind:Array[WeakRef]=[]
var _layer:Node2D
var _hd:Node2D
var _classic:ShaderMaterial
var _director:Node
var _rear:Node2D
var _compact:=false
var _party:=false
var _scale_v:=1.
var _release_tip:=Vector2.ZERO
var _launched:=false
var _elapsed:=12.
var _apex:=.0
var _flash:=.0
var _share:=.0
var _quiet_k:=.0
var _crowd:=.0
var _recharging:=false
var _recast:=false
var _edict:=false
var _ground_x:=.0
var _ink:=Vector4.ZERO
var _sky_alpha:=.0
var _form_ref:WeakRef
var _form_alpha:=1.
var _pop_ref:WeakRef
var _label_ref:WeakRef
var _label_offset:=.0
var _notice:WeakRef
var _notice_y:=.0
var _label_rgb:=Color.WHITE
var _pop_visible:=false
var _puff_ref:WeakRef
var _puff_alpha:=1.
var _stock_host:Node
var _vfx:Node
var _spotted:=false

func _prepare()->void:
	if not is_instance_valid(_layer):
		_layer=get_parent().get_parent() as Node2D
		var actor:=_layer.get_parent()
		_director=actor.get_node_or_null("AstraDirector")
		_stock_host=actor.get_node_or_null("FormVfx")
		var room:=actor.find_parent("CombatRoom")
		if is_instance_valid(room):
			_vfx=room.get_node_or_null("CombatVfxContainer")
			_scene=room.get_node_or_null("CombatSceneContainer") as Control
		_party=int(_layer.get_meta("astra_cp_party",1))>1
	if not is_instance_valid(_temple):
		_temple=_material(TEMPLE)
		_temple.set_shader_parameter("mist",CLOUD_TEX)
	if _hole.material!=_temple:
		_hole.texture=load(TEMPLE_PATH) as Texture2D if ResourceLoader.exists(TEMPLE_PATH) else null
		_hole.material=_temple
		_hole.show_behind_parent=false
		_hole.set_meta(&"astra_void_stage",true)
		for item in _wings:item.hide()
		_contacts=Node2D.new()
		_contacts.name="AstraTempleContact"
		_hole.add_child(_contacts)
		_contacts.draw.connect(_draw_contacts)
	if is_instance_valid(_back) and not is_instance_valid(_rear):
		_rear=Node2D.new()
		_rear.name="AstraVoidStone"
		_back.add_child(_rear)
		_rear.draw.connect(_draw_behind)

func _release_scenery()->void:
	for ref in _behind:
		var node:=ref.get_ref() as CanvasItem
		if not is_instance_valid(node) or not node.has_meta(UNDER_STAGE):continue
		var count:=int(node.get_meta(UNDER_STAGE))-1
		if count>0:
			node.set_meta(UNDER_STAGE,count)
		else:
			if node.z_index== -1:node.z_index=0
			node.remove_meta(UNDER_STAGE)
	_behind.clear()
	_stage=null

func _scenery_below(anchor:CanvasItem)->void:
	# Only the three mixed scenery/actor backgrounds need this. Keep their
	# animation trees untouched and hand back the original relative depth
	# once the last Regent using the effect leaves the room.
	for decoration in _stage.get_children():
		if not decoration is CanvasItem or decoration.get_index()<=anchor.get_index():continue
		var key:=String(decoration.name)
		var scenery:=key=="Foreground"
		if anchor.name==&"TheInsatiable":
			scenery=scenery or key in ["stump_a","stump_b","stump_c","stump_d","fog3","foreground_dark_sand"] or key.begins_with("gpu waterfall ")
		elif anchor.name==&"Repy":
			scenery=scenery or key=="fires" or key.begins_with("light_overlay") or key.begins_with("square_specks") or key.begins_with("twinkle_star_specks")
		if not scenery or (decoration.z_index!=0 and not decoration.has_meta(UNDER_STAGE)):continue
		decoration.set_meta(UNDER_STAGE,int(decoration.get_meta(UNDER_STAGE,0))+1)
		decoration.z_index= -1
		_behind.append(weakref(decoration))

func _mount_stage()->void:
	if not is_instance_valid(_scene):return
	_release_scenery()
	_stage=_scene.get_node_or_null("BackCombatVfxContainer") as CanvasItem
	var anchor:CanvasItem
	# Kaiser Crab's head is a live rig inside the background, separate from
	# both claws. Other bosses have similar actors. Insert the scenery below
	# the named actor without reparenting or hiding a game-owned node.
	var container:=_scene.get_node_or_null("BgContainer")
	if is_instance_valid(container):
		for bg in container.get_children():
			if not bg is CanvasItem:continue
			for node in bg.get_children():
				if not node is CanvasItem:continue
				if node.name==&"KaiserCrab" or node.name==&"TheInsatiable" or node.name==&"Repy":
					_stage=bg
					anchor=node
					break
			if anchor!=null:break
	if not is_instance_valid(_stage):return
	if _hole.get_parent()!=_stage:_hole.reparent(_stage,false)
	var index:=0
	if is_instance_valid(anchor):
		index=anchor.get_index()-int(_hole.get_index()<anchor.get_index())
		_scenery_below(anchor)
	elif _party:
		# A second caster must not replace the first caster's opaque hall
		# with their own partially revealed copy during the opening.
		for sibling in _stage.get_children():
			if sibling==_hole:continue
			if not sibling.has_meta(&"astra_void_stage"):break
			index+=1
	_stage.move_child(_hole,index)

func _place_stage()->void:
	if not is_instance_valid(_stage) or _hole.get_parent()!=_stage:_mount_stage()
	if not is_instance_valid(_stage) or not is_instance_valid(_scene):
		_hole.hide()
		return
	if _party:
		for other in _stage.get_children():
			if other==_hole:break
			if other is Sprite2D and other.visible and other.has_meta(&"astra_void_stage"):
				_hole.hide()
				return
	var view:=get_viewport_rect()
	if view.size.x<1. or view.size.y<1.:return
	var host:=_stage.get_global_transform_with_canvas()
	var camera:=_scene.get_global_transform_with_canvas()
	if absf(host.determinant())<.0001:return
	var seat:=get_global_transform_with_canvas().origin
	var center:=camera*(_scene.size*.5)
	var location:=(seat-view.position)/view.size
	var pan:=(center.x-view.get_center().x)/view.size.x
	_viewport_fit=Vector4(location.y,location.x,camera.x.length(),view.size.aspect())
	_temple.set_shader_parameter("framing",_viewport_fit)
	_temple.set_shader_parameter("drift_x",pan*.72)
	# Project back through the live canvas every frame. Leave 16% beyond
	# each edge for shake and post-layout camera changes.
	_hole.transform=host.affine_inverse()*Transform2D(.0,view.size*1.32/_hole.texture.get_size(),.0,view.get_center())
	_contacts.queue_redraw()

func _draw_contacts()->void:
	if not is_instance_valid(_contacts) or not is_instance_valid(_scene):return
	var appear:=smoothstep(.28,.87,_elapsed)
	if appear<.01:return
	var inv:=_contacts.get_global_transform_with_canvas().affine_inverse()
	for path in ["AllyContainer","EnemyContainer"]:
		var group:=_scene.get_node_or_null(path)
		if not is_instance_valid(group):continue
		for character in group.get_children():
			if not character is Control or not character.is_visible_in_tree():continue
			var hitbox:=character.get_node_or_null("Hitbox") as Control
			if hitbox==null:continue
			var ours:=_layer.get_parent().get_parent()==character
			var xf:Transform2D=inv*character.get_global_transform_with_canvas()
			var root_pos:=xf*Vector2(0.,-18.)
			var radius:=151. if ours else clampf(hitbox.size.x*.59,85.,366.)
			var axes:=Vector2(radius*xf.x.length(),clampf(radius*.133,19.,39.)*xf.y.length())
			_contacts.draw_texture_rect(_bloom,Rect2(root_pos-axes,axes*2.),false,Color("020318",.78*appear))
			var soft:=axes*Vector2(1.28,1.76)
			_contacts.draw_texture_rect(_bloom,Rect2(root_pos-soft,soft*2.),false,Color("07071a",.46*appear))

func _release_coat()->void:
	if is_instance_valid(_hd):_hd.call("dress_void",Vector4.ZERO)
	if is_instance_valid(_classic):
		_classic.set_shader_parameter("void_ink",Vector4.ZERO)
	_hd=null
	_classic=null

func _restore_stock()->void:
	_restore_notice()
	if is_instance_valid(_stock_host) and _stock_host.child_entered_tree.is_connected(_stock_entered):
		_stock_host.child_entered_tree.disconnect(_stock_entered)
	var native:=_form_ref.get_ref() as CanvasItem if _form_ref else null
	if is_instance_valid(native) and native.modulate.a<=.001:native.modulate.a=_form_alpha
	var icon:=_pop_ref.get_ref() as CanvasItem if _pop_ref else null
	if is_instance_valid(icon) and _pop_visible:icon.show()
	var label:=_label_ref.get_ref() as Control if _label_ref else null
	if is_instance_valid(label):
		label.modulate=Color(_label_rgb,label.modulate.a)
		var pop:=label.get_parent() as Control
		if is_instance_valid(pop):pop.position.y+=_label_offset
	var puff:=_puff_ref.get_ref() as CanvasItem if _puff_ref else null
	if is_instance_valid(puff) and puff.modulate.a<.001:puff.modulate.a=_puff_alpha
	_puff_ref=null
	_form_ref=null
	_pop_ref=null
	_label_ref=null
	_label_offset=.0
	_spotted=false

func _stock_entered(child:Node)->void:
	# The native spike sprite can arrive after this node's process step.
	# Claim just the caster's Void Form before its first visible frame.
	if not child is CanvasItem or child.scene_file_path!=OLD_FORM:return
	if _form_ref and _form_ref.get_ref()==child:return
	_form_ref=weakref(child)
	_form_alpha=child.modulate.a
	child.modulate.a=.0

func _restore_notice()->void:
	var banner:=_notice.get_ref() as Control if _notice else null
	if is_instance_valid(banner) and is_equal_approx(banner.position.y,_notice_y):
		banner.position.y=.0
	_notice=null

func _clear_sightline()->void:
	# In central arenas the stock enemy-turn title and the moving face
	# coincide. Keep the title's own tween, duration, text and opacity.
	# Only reposition the stock full-rect parent while it is on screen.
	if _notice:
		var current:=_notice.get_ref() as Control
		if not is_instance_valid(current) or not current.is_visible_in_tree() or _elapsed>3.02 or not _edict:
			_restore_notice()
		return
	if not _edict or _elapsed<.15 or _elapsed>1.48:return
	if _viewport_fit.y<.288 or _viewport_fit.y>.668 or not is_instance_valid(_vfx):return
	var banner:=_vfx.get_parent().get_node_or_null("EnemyTurnBanner") as Control
	if not is_instance_valid(banner) or banner.scene_file_path!=ENEMY_NOTICE:return
	if not banner.is_visible_in_tree() or banner.position.y!=.0 or banner.size.y<=.0:return
	var label:=banner.get_node_or_null("Label") as Control
	if not is_instance_valid(label) or label.size!=banner.size:return
	_notice=weakref(banner)
	_notice_y=-.275*banner.size.y
	banner.position.y=_notice_y

# Keep the label and the power UI. Do not touch unrelated power effects.
func _respect_hud()->void:
	_clear_sightline()
	if is_instance_valid(_stock_host) and not _stock_host.child_entered_tree.is_connected(_stock_entered):
		_stock_host.child_entered_tree.connect(_stock_entered)
		for child in _stock_host.get_children():_stock_entered(child)
	if _spotted or _elapsed>1.17 or not is_instance_valid(_vfx):return
	for item in _vfx.get_children():
		if item.scene_file_path!=POWER_POP or not item is CanvasItem:continue
		var sprite:=item.get_node_or_null("Icon") as TextureRect
		if not is_instance_valid(sprite) or not is_instance_valid(sprite.texture) or sprite.texture.resource_path!=POWER_ART:continue
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*item.get_global_transform_with_canvas().origin
		if absf(p.x)>54. or p.y> -70. or p.y< -310.:continue
		_pop_ref=weakref(sprite)
		_pop_visible=sprite.visible
		sprite.hide()
		var anchor:Vector2=item.get_global_transform_with_canvas().origin
		var label:=item.get_node_or_null("Label") as Control
		if is_instance_valid(label) and not _party:
			# Move the popup container once. The label keeps its stock
			# position tween and opacity, clearing the crescent.
			var centered:=_edict and _viewport_fit.y>=.288 and _viewport_fit.y<=.668
			_label_offset=(12. if centered else 60.)*_scale_v
			_label_ref=weakref(label)
			_label_rgb=label.modulate
			label.modulate=Color(PALE,label.modulate.a)
			item.position.y-=_label_offset
			for fx in _vfx.get_children():
				if not fx is Node2D or fx.scene_file_path!="res://scenes/vfx/ui/vfx_buff_applied.tscn":continue
				var gap:Vector2=anchor-fx.get_global_transform_with_canvas().origin
				if absf(gap.x)>1. or absf(gap.y-200.)>1.:continue
				_puff_ref=weakref(fx)
				_puff_alpha=fx.modulate.a
				fx.modulate.a=.0
				break
		_spotted=true
		break

func _hide_void()->void:
	_edict=false
	if is_instance_valid(_hole):_hole.hide()
	if is_instance_valid(_rear):_rear.hide()
	_release_scenery()
	_release_coat()
	_restore_stock()
	_ink=Vector4.ZERO
	_weight=.0
	_quiet_k=.0
	_share=.0
	_launched=false
	_sky_alpha=.0

func clear_fx()->void:
	_hide_void()
	super.clear_fx()
	_elapsed=12.
	_compact=false
	_recharging=false
	_recast=false

func _exit_tree()->void:
	_release_scenery()
	_release_coat()
	_restore_stock()
	if is_instance_valid(_rear):_rear.queue_free()
	if is_instance_valid(_hole) and _hole.get_parent()!=_back:_hole.queue_free()
	super._exit_tree()

func begin_cast(card_id:String,aim:Vector2,tier:int,compat:bool)->void:
	if card_id=="void_form":
		# Recast the character gesture, never re-open the same room.
		_edict=false
		_ground_x=.0
		_recast=_void_active and _sky_alpha>.99 and not compat
		_launched=false
		_compact=compat
		_elapsed=.0
		_quiet_k=.0
		_recharging=false
		_spotted=false
	super.begin_cast(card_id,aim,tier,compat)

func set_void(active:bool,remaining:int,total:int,tier:int)->void:
	if active:
		if not is_instance_valid(_director) and is_inside_tree():
			_director=get_parent().get_parent().get_parent().get_node_or_null("AstraDirector")
		if is_instance_valid(_director):_compact=bool(_director.call("_get_setting","regentfx_compat",false))
		if remaining!=_remaining or total!=_total:
			_recharging=_void_active and remaining>_remaining
	elif _void_active:
		_recharging=false
	super.set_void(active,remaining,total,tier)

func _coat_actor()->void:
	var moon:=_layer.get_node_or_null("AstraMoonlight") as Node2D
	if is_instance_valid(moon) and moon.is_visible_in_tree() and float(moon.get("ash_t"))<.0:
		if _hd!=moon:
			_release_coat()
			_hd=moon
		_hd.call("dress_void",_ink,not _recast and _elapsed<.16,_voidlevel)
		if _elapsed<.16 and bool(_hd.get("_edict")):_edict=true
		return
	if is_instance_valid(_hd):_release_coat()
	if not is_instance_valid(_director) or not _director.get("_model_applied"):
		if is_instance_valid(_classic):_release_coat()
		return
	# Never claim the original Regent's material or a third party's shader.
	var pass_mat:=_director.get("_hd_normal") as ShaderMaterial
	if pass_mat!=null:
		if _classic!=pass_mat:
			_release_coat()
			_classic=pass_mat
			_classic.set_shader_parameter("void_cloud",CLOUD_TEX)
			_classic.set_shader_parameter("void_galaxy",GALAXY)
		var actor:=_layer.get_parent() as Node2D
		var inv:=actor.global_transform.affine_inverse()
		_classic.set_shader_parameter("void_home",actor.global_position)
		_classic.set_shader_parameter("void_basis",Vector4(inv.x.x,inv.y.x,inv.x.y,inv.y.y))
		_classic.set_shader_parameter("void_ink",_ink)

func _sync_rear(delta:float)->void:
	if not is_instance_valid(_hole):return
	if not (_void_active or _opening>.0) or _compact:
		if is_instance_valid(_temple) and (_weight>.0 or _ink!=Vector4.ZERO or _hole.visible or _form_ref!=null):_hide_void()
		return
	_prepare()
	_elapsed+=delta
	var t:=_elapsed
	_scale_v=[.67,.89,1.][_voidlevel]
	var enter:=smoothstep(.212,.96,t)
	var release:=smoothstep(2.49,3.32,t)
	var active:=1. if _void_active else smoothstep(.0,.30,_opening)
	_charge=1. if _recast else smoothstep(.0,.38,t)
	_apex=enter*(1.-release)*active
	# No changes to timing or the resource counters. The power can be added
	# with no cast (reload), and may first appear at 0/2 on the enemy turn.
	var by_turn:=.0
	if _spent>=0:by_turn=1.-smoothstep(.04,.58,_status_age)
	elif _recharging:by_turn=sin(PI*smoothstep(.01,.82,_status_age))
	_flash=maxf(by_turn*.73,sin(PI*smoothstep(.146,.816,t)))
	var target:=float(_remaining)/float(maxi(1,_total))
	var ease:=1.-exp(-delta*8.6)
	_share=lerpf(_share,target,ease)
	_crowd=lerpf(_crowd,1. if bool(_layer.get_meta("astra_cp_orbit",false)) else .0,ease)
	_quiet_k=lerpf(_quiet_k,smoothstep(.0,.40,_quiet),1.-exp(-delta*9.3))
	var available:=(1.-.66*_quiet_k)*(1.-.22*_crowd)
	_weight=_charge*active*available
	var tone:=lerpf(.727+.156*_share,.996,_apex)*(1.-.28*_quiet_k)
	_ink=Vector4(tone*active,_clock,1. if _recast else smoothstep(.247,.821,t),_flash)
	_sky_alpha=active*(1. if _recast else smoothstep(.162,.423,t))
	if _edict:
		_flash=maxf(_flash,sin(PI*smoothstep(.816,1.265,t)))
		_ink.z=smoothstep(.253,.798,t)
		_ink.w=_flash
		_sky_alpha=active*smoothstep(.103,.612,t)
	_coat_actor()
	_respect_hud()
	_hole.visible=_sky_alpha>.002 and _hole.texture!=null
	if _hole.visible:
		_place_stage()
		_hole.modulate=Color(1.,1.,1.,_sky_alpha)
		var light:=Vector4.ZERO
		var gate:=1. if _recast else enter
		if _edict and t<1.63:
			gate=smoothstep(.94,1.558,t)
			var view:=get_viewport_rect()
			if _ground_x<=.0 or t<.968:
				var x:=_viewport_fit.y+.078
				if is_instance_valid(_hd) and _hd.get("pose")=="apex":
					var palm:Vector2=_hd.call("void_hand_canvas")
					x=(palm.x-view.position.x)/maxf(1.,view.size.x)
				_ground_x=clampf(x,.03,.97)
			light=Vector4(t,1.-smoothstep(1.526,1.621,t),_ground_x,_viewport_fit.x-_viewport_fit.z*(.187+.128*smoothstep(.147,.762,t)))
		_temple.set_shader_parameter("invocation",light)
		_temple.set_shader_parameter("moment",Vector4(_clock,gate,maxf(_apex,_share),_flash))
	if is_instance_valid(_rear):
		_rear.visible=_weight>.003
		_rear.queue_redraw()

# Screen offsets are in the owner's battle plane, including the game's zoom.
# The 3D shard vertices are projected independently, with lit faces and edges.
const SLABS := [
	# horizontal, height, half-length, initial bank, phase, depth
	[-340.,-163.,24.,.738,.84,.66],[-274.,-105.,15.,.651,3.25,.43],
	[-454.,-52.,47.,.461,5.57,.73],[-487.,-7.,23.,.244,.21,.26],
	[-326.,-549.,7.,.76,1.45,.39],[256.,-604.,47.,.341,2.37,.06],
	[270.,-277.,39.,-.775,4.98,.40],[314.,-84.,30.,-.817,4.11,.55],
	[391.,-67.,41.,-.247,1.56,.24],[416.,-293.,9.,-.849,4.38,.32],
	[74.,-579.,11.,-.472,3.4,.14],[-227.,-282.,8.,.87,4.52,.65],
	[-263.,-57.,9.,.41,6.1,.74],[326.,-140.,11.,-.69,4.1,.5]
]
const STONE := [
	Vector3(-1.,-.08,.02),Vector3(-.58,-.42,.24),Vector3(.36,-.47,.14),
	Vector3(.97,-.17,-.02),Vector3(.69,.29,.12),Vector3(-.21,.43,.02),
	Vector3(-.76,.28,-.065),Vector3(-.29,-.135,.565),Vector3(.386,.074,.47),
	Vector3(.16,-.18,-.416),Vector3(-.338,.118,-.34)
]
const FACETS := [
	[0,1,7],[1,2,7],[7,2,8],[8,2,3],[8,3,4],[8,4,5],[7,8,5],[7,5,6],[0,7,6],
	[1,0,9],[2,1,9],[3,2,9],[4,3,9],[10,4,9],[10,5,4],[10,6,5],[0,6,10],[0,10,9]
]
func _basalt(i:int,pos:Vector2,r:float,roll:float,strength:float)->void:
	if r<1.1 or strength<.012:return
	var phase:float=SLABS[i][4]
	var spin:=Basis(Vector3.BACK,roll)*Basis(Vector3.UP,.471*sin(phase+_clock*.349))*Basis(Vector3.RIGHT,.31*sin(_clock*.572+phase))
	var vertex:=PackedVector3Array()
	var xy:=PackedVector2Array()
	for j in STONE.size():
		var base:Vector3=STONE[j]
		var xyz:=spin*(base*Vector3(1.+.141*cos(j*3.103+i),1.+.345*sin(j*1.78+phase),1.))
		vertex.append(xyz)
		xy.append(pos+Vector2(xyz.x,xyz.y)*(r*15./(15.-xyz.z)))
	var light:=Vector3(.21,-.937,.26).normalized()
	var rim:=Color("c4c3ed")
	var silhouette:={}
	for tri in FACETS:
		var a:int=tri[0]
		var b:int=tri[1]
		var c:int=tri[2]
		var n:=(vertex[b]-vertex[a]).cross(vertex[c]-vertex[a])
		if n.z<.005:continue
		var intensity:=maxf(0.,n.normalized().dot(light))
		var base:=Color("0a0919").lerp(Color("423d61"),intensity*intensity)
		var colour:=base.lerp(rim,pow(intensity,9.)*.65)
		colour.a=strength
		var face:=PackedVector2Array([xy[a],xy[b],xy[c]])
		_rear.draw_colored_polygon(face,colour)
		if r>6.:
			for j in 3:
				var pair:=Vector2i(tri[j],tri[(j+1)%3])
				var reverse:=Vector2i(pair.y,pair.x)
				if silhouette.has(reverse):silhouette.erase(reverse)
				else:silhouette[pair]=true
	# Only grazing contours catch the strong sky light. Interior tessellation
	# must not show up as a wire cage when the rock turns.
	for pair in silhouette:
		var edge:Vector2=xy[pair.y]-xy[pair.x]
		var glint:=smoothstep(.13,.92,edge.normalized().x)
		if glint>.02:
			_rear.draw_line(xy[pair.x],xy[pair.y],Color(rim,glint*strength*.92),1.38,true)

func _draw_behind()->void:
	if _weight<.005 or _compact or not is_instance_valid(_rear):return
	var far:=_apex*(1.-.79*_quiet_k)
	var w:=(_weight*(.43+.57*_scale_v))*(1.-.47*_crowd)
	if _edict and _elapsed<1.64:_command(w)
	var cut:=4 if _voidlevel==0 else (9 if _voidlevel==1 else SLABS.size())
	for i in cut:
		var item:Array=SLABS[i]
		var phase:float=item[4]
		var depth:float=item[5]
		var size0:float=item[2]
		var start:=Vector2(item[0],item[1])
		var still:=Vector2(signf(start.x)*(140.+54.*depth),-45.-243.*fmod(phase*.637,1.))
		var rise:=.93+.22*depth
		var p:=start+Vector2(6.*cos(_clock*.537+phase),11.*sin(_clock*.877+phase)-_flash*13.)
		var settle:=1.-smoothstep(2.32,3.37,_elapsed+.14*depth)
		var lift:=smoothstep(.108*depth,.917+.235*depth,_elapsed)
		var from:=Vector2(start.x*(1.067+.16*depth),-39.+19.*cos(phase))
		if start.y< -367.:from.y=start.y-137.
		var hovering:=still+Vector2(7.*sin(.96*_clock+phase),14.*cos(phase+_clock*1.341))
		var retained:=_recast and i<5
		p=(hovering if retained else from).lerp(p,lift)
		p=p.lerp(hovering,1.-settle)
		p*=.68 if _party else 1.
		var amount:=w*(.82+.18*lift if retained else lift)*maxf(settle,.82 if i<5 else .0)
		var scale0:=lerpf(.41,1.,far)*_scale_v*rise
		_basalt(i,p,size0*scale0,float(item[3])+.118*sin(_clock*.69+phase)+.38*(1.-lift),amount)
	if _voidlevel==0:return
	# Pinpricks of starlight suspended in rising dust, no screen-wide wash.
	for i in (12+11*_voidlevel):
		var k:=i*2.3915
		var u:=fmod(i*.3689+_clock*(.083+.047*cos(k)),1.)
		var p:=Vector2(sin(k)*(.79+.29*absf(cos(3.*k))),-u)
		p*=Vector2(172.+221.*far,296.+293.*far)
		if _party:p*=.68
		p.x+=sin(k+u*4.)*18.
		var a:=sin(PI*u)*w*(.21+.49*far)
		_rear.draw_circle(p,.76+.66*sin(k)*sin(k),Color(LILAC,a))

func _moonglow(c:Vector2,k:float)->void:
	if k<.003:return
	# A thin crescent behind the lifted shoulders echoes the gold in
	# the chair crest. It falls apart with her silhouette, before landing.
	var t:=_elapsed
	var r:=(116.+15.*smoothstep(.386,.854,t)+27.*smoothstep(.962,1.274,t))*(.83 if _party else 1.)
	var g:=smoothstep(.371,.712,t)
	var halo:=Vector2.ONE*r*1.52
	_rear.draw_texture_rect(_bloom,Rect2(c-halo,2.*halo),false,Color("5040a4",.35*k))
	var edge:=PackedVector2Array()
	var tint:=PackedColorArray()
	for a in (1 if _voidlevel==0 else 3):
		var radius:float=r+[.0,5.1,-11.8][a]
		edge.clear()
		tint.clear()
		for j in range(85):
			var u:=j/84.
			var theta:float=lerpf(.41,5.11,g)*u+1.33+.089*t
			var bias:=sin(u*PI)
			var at:=c+Vector2.from_angle(theta)*(radius-(6.*bias if a==1 else .0))
			var fleck:=.64+.33*cos(7.*theta-.53*t)
			var alpha:=k*pow(maxf(.0,bias),.61)*fleck
			if a==2:alpha*=.51*(.5+.5*cos(theta*12.))
			edge.append(at)
			tint.append(Color(Color("f7daac") if a==0 else LILAC,alpha*(.88 if a==0 else .56)))
		_rear.draw_polyline_colors(edge,tint,1.56 if a==0 else .92,true)
	if _voidlevel<1:return
	for i in 7:
		var theta:float=1.892+.663*i+.089*t
		var alpha:=k*smoothstep(.085*i,.085*i+.345,g)*(.78+.18*cos(8.*t+1.91*i))
		var v:=Vector2.from_angle(theta)
		var pos:=c+v*r
		var size:=9.2 if i==4 or i==1 else 4.25
		var glow:=Vector2.ONE*2.34*size
		_rear.draw_texture_rect(_bloom,Rect2(pos-glow,glow*2.),false,Color("caadff",.61*alpha))
		var across:=v.orthogonal()
		_rear.draw_colored_polygon(PackedVector2Array([pos+v*size,pos+across*size*.331,pos-v*size,pos-across*size*.331]),Color(PALE,alpha))

func _command(k:float)->void:
	if not is_instance_valid(_hd) or not bool(_hd.get("_edict")):return
	var t:=_elapsed
	if t<.369:return
	var inverse:=_rear.get_global_transform_with_canvas().affine_inverse()
	var tip:Vector2=_hd.call("void_hand_canvas")
	var hand:=inverse*tip
	if t<1.269 and _hd.get("pose")=="apex":
		var brow:Vector2=_hd.call("void_brow_canvas")
		var clarity:=smoothstep(.38,.638,t)*(1.-smoothstep(.991,1.261,t))
		_moonglow(inverse*brow+Vector2(-14.,55.),clarity*k)
	var plinth:=inverse*(get_global_transform_with_canvas()*Vector2(.0,-17.))
	var view:=get_viewport_rect()
	var floor_pos:=inverse*Vector2(view.position.x+_ground_x*view.size.x,view.position.y+_viewport_fit.x*view.size.y)
	floor_pos.y=plinth.y
	var pulse:=smoothstep(.402,.721,t)*(1.-smoothstep(.867,1.137,t))
	var charge:=pulse*k
	if charge>.001:
		var size:=.64+.36*sin(PI*smoothstep(.437,1.04,t))
		var bulb:=Vector2(34.,24.)*size
		_rear.draw_texture_rect(_bloom,Rect2(hand-bulb,bulb*2.),false,Color("c1acff",.73*charge))
		# Converging flecks travel through the wrist, never across the face.
		for i in 6+4*_voidlevel:
			var u:=fmod(t*1.38+i*.417,1.)
			var axis:=Vector2.from_angle(-1.46+2.89*fmod(i*.327,1.))
			var pos:=hand+axis*(1.-u)*(65.+26.*cos(float(i)))
			_rear.draw_circle(pos,1.04+.67*u,Color(PALE,.83*sin(u*PI)*charge))
	if t<.823 or t>=1.60:return
	var path:=PackedVector2Array()
	var tint:=PackedColorArray()
	var hot:=k*smoothstep(.837,.942,t)*(1.-smoothstep(1.007,1.201,t))
	if hot>.001:
		var advance:=pow(smoothstep(.884,1.019,t),2.)
		var axes:=Vector2(68.,15.)*float(.87+.32*advance)
		var flash:=hand+Vector2(2.,8.)
		_rear.draw_texture_rect(_bloom,Rect2(flash-axes,2.*axes),false,Color("decaff",.93*hot))
		if t>.879:
			var spot:=hand.lerp(floor_pos,advance)
			var flare:=Vector2(23.,33.+18.*sin(PI*advance))
			_rear.draw_texture_rect(_bloom,Rect2(spot-flare,2.*flare),false,Color("dabdff",.867*hot))
			_rear.draw_colored_polygon(PackedVector2Array([spot+Vector2(0.,-14.),spot+Vector2(3.,.0),spot+Vector2(.0,10.),spot-Vector2(3.,.0)]),Color(PALE,hot))
			for i in 3+_voidlevel*3:
				var u:=smoothstep(.902+.013*i,1.052+.01*i,t)
				var p:=hand.lerp(floor_pos,u)
				var tilt:=sin(5.53*i+.53)
				p.x+=tilt*(6.+33.*u)
				_rear.draw_line(p,p+Vector2(tilt*1.3,6.+6.*u),Color(LILAC,.717*hot*sin(u*PI)),1.46,true)
	if t<1.008:return
	# Twin, perspective-flattened shock fronts. The moving edge is below
	# the combatants, so bosses keep their hands, nameplates and intent.
	var ground_glint:=Vector2(72.+154.*smoothstep(1.01,1.26,t),31.)
	var strike:=smoothstep(1.004,1.047,t)*(1.-smoothstep(1.048,1.343,t))
	_rear.draw_texture_rect(_bloom,Rect2(floor_pos-ground_glint,2.*ground_glint),false,Color("b8a4ff",.92*strike*k))
	for side in 2:
		var u:=clampf((t-1.008-.065*side)/.493,.0,1.)
		if u<=.0 or u>=1.:continue
		var axes:=Vector2(1.,.122)*(1.-pow(1.-u,2.))*(388.-84.*side)
		if _party:axes*=.71
		var alpha:=k*smoothstep(.0,.086,u)*(1.-smoothstep(.186,.955,u))
		path.clear()
		tint.clear()
		for j in range(81):
			var angle:=j*TAU/80.
			var pos:=floor_pos+axes*Vector2.from_angle(angle)
			path.append(pos)
			tint.append(Color(LILAC if side==1 else PALE,alpha*(.516+.388*cos(4.*angle+u*3.24))))
		_rear.draw_polyline_colors(path,tint,1.72-.71*side,true)

func _point(anchor:Vector2,size:float,colour:Color,brightness:float,angle:float=0.)->void:
	if size<.77 or brightness<.015:return
	_light(anchor,Vector2.ONE*size*3.2,colour,.48*brightness)
	_jewel(anchor,size,colour,brightness,angle)
	if size>3.1:
		_jewel(anchor,size*.54,PALE,brightness,angle)
		draw_circle(anchor,size*.17,Color.WHITE*Color(1.,1.,1.,brightness))

func _mark(i:int,center:Vector2,icon_scale:float)->Vector2:
	var count:=mini(4,_total)
	var row:=floori(i*.25)
	var cols:=mini(count,_total-row*4)
	var x:=(float(i%4)-.5*float(cols-1))
	var delta:=Vector2(x*(19. if count<3 else 15.4),float(row)*16.+x*x*1.45)
	return center+delta*icon_scale

func _tokens(center:Vector2,k:float)->void:
	if _total>8:
		_light(center,Vector2(34.,23.)*k,SHADOW,.96)
		draw_string(ThemeDB.fallback_font,center+Vector2(-31.,8.*k),str(_remaining),HORIZONTAL_ALIGNMENT_CENTER,62,roundi(20.*k),PALE)
		return
	for i in _total:
		var p:=_mark(i,center,k)
		var full:=i<_remaining
		var pulse:=.0
		if full and _recharging:pulse=sin(PI*smoothstep(.0,.47,_status_age-.038*i))
		var rim:=GOLD if full else Color("9286ab")
		var r:=maxf(5.3,k*(5.64 if _total<3 else 4.8))
		var poly:=PackedVector2Array([p+Vector2.UP*r*1.23,p+Vector2.RIGHT*r,p+Vector2.DOWN*r*1.23,p+Vector2.LEFT*r])
		draw_colored_polygon(poly,Color("161128"))
		poly.append(poly[0])
		draw_polyline(poly,rim,maxf(1.,.79*k),true)
		if full:
			_point(p,r*(.94+.37*pulse),Color("ded2ff"),1.)
		else:
			_point(p,r*.67,LILAC,.18+.58*_apex)
			if i==_spent:_point(p,r,LILAC,1.-smoothstep(.0,.18,_status_age))

func _signal_star(finger:Vector2,k:float)->void:
	# Follow the index until release, then keep the launch point in this
	# actor's space so the falling wrist cannot pull the star back down.
	if _elapsed<.135 or _elapsed>1.59:return
	if not _launched:
		_release_tip=finger
		if _elapsed>=.404:_launched=true
	var v:=smoothstep(.405,1.57,_elapsed)
	var alpha:=smoothstep(.13,.354,_elapsed)*(1.-smoothstep(.81,1.56,_elapsed))
	var radius:=.72 if _party else 1.
	var first:=_release_tip
	var tangent:=first+Vector2(67.,-16.)*radius
	var ledge:=first+Vector2(124.,-72.)*radius
	var last:=first+Vector2(155.,-192.)*radius
	var line:=PackedVector2Array()
	var colors:=PackedColorArray()
	for i in 19:
		var u:=i/18.
		var q:=first.bezier_interpolate(tangent,ledge,last,maxf(.0,v-.29*(1.-u)))
		line.append(q)
		colors.append(Color(LILAC,alpha*u*u*.67))
	if v>.02:draw_polyline_colors(line,colors,1.54,true)
	var peak:=sin(PI*smoothstep(.228,.62,_elapsed))
	var point:=line[18]
	_light(point,Vector2(37.+47.*peak,9.+3.*peak)*radius,Color("b9caff"),alpha*.55)
	_point(point,k*(7.2+5.7*peak)*radius,Color("c6b6ff"),alpha,-.22+.49*v)

func _constellation(finger:Vector2,k:float)->void:
	if _edict and _elapsed<1.703:return
	_signal_star(finger,k)
	var amount:=_weight*(.22+.77*_apex+.26*_flash)
	amount*=smoothstep(.479,1.055,_elapsed)
	if amount<.007:return
	var p0:=finger
	var p1:=p0+Vector2(-8.,-26.)*k
	var p2:=p0+Vector2(53.,-36.)*k
	var p3:=p0+Vector2(39.+9.*sin(_clock*.535),-86.)*k
	for i in range(10+5*_voidlevel):
		var u:=fmod(_clock*.447+.381967*i,1.)
		var p:=p0.bezier_interpolate(p1,p2,p3,u)
		p+=Vector2(8.5*cos(i*3.32+u*1.7),4.*sin(i*6.63-u*2.1))*k
		var a:=sin(PI*u)*amount
		if i%5==0:_point(p,k*3.2,Color("ccbaff"),a,.21)
		else:draw_circle(p,.69*k,Color(PALE,a))
	_light(p0,Vector2(16.,8.)*k,LILAC,amount*.59)

func _draw_veil()->void:
	var center:=Vector2(.0,-385.)
	var finger:=Vector2(68.,-158.)
	var k:=1.26
	if not _compact and is_instance_valid(_hd) and _hd.visible:
		var to_fx:=get_global_transform_with_canvas().affine_inverse()
		var mark:Vector2=_hd.call("void_crest_canvas")
		var hand:Vector2=_hd.call("void_hand_canvas")
		center=to_fx*mark
		finger=to_fx*hand
		k=1.12
	if not _compact and _weight>.002 and (not is_instance_valid(_hd) or _hd.get("pose")=="seat"):
		_constellation(finger,k)
	if not _void_active or _total<=0:return
	_tokens(center,k)
	# An empty setting remains visible. Only a confirmed charge change can
	# send a star toward the hand or back into the crown.
	if _compact or _total>8 or _status_age>.66:return
	var replenish:=_recharging and _remaining>0
	if not replenish and _spent<0:return
	var count:=mini(4,_remaining) if replenish else 1
	for j in count:
		var index:=j if replenish else _spent
		var head:=_mark(index,center,k)
		var end:=finger+Vector2(3.,-5.)
		var u:=smoothstep(.0,.53,_status_age-.027*j)
		if u<=.001 or u>=.999:continue
		var points:=PackedVector2Array()
		var colors:=PackedColorArray()
		var visibility:=sin(u*PI)*(.63 if replenish else .96)
		for i in 13:
			var part:=float(i)/12.
			var f:=maxf(.0,u-.265*(1.-part))
			if replenish:f=1.-f
			var p:=head.bezier_interpolate(head+Vector2(146.,-38.)*k,end+Vector2(71.,-49.)*k,end,f)
			points.append(p)
			colors.append(Color(LILAC,part*part*visibility))
		draw_polyline_colors(points,colors,k*1.27,true)
		_point(points[12],6.1*k,LILAC,visibility)

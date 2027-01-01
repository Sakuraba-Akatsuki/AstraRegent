extends Node2D
# Moonlight model A. Coordinates are relative to the lower tip of the throne.
# Each client uses only its own cast/impact notifications and scene delta.
const ATLAS := preload("res://astra_regent/vfx/a1_moon.png")
const PARTS := {"throne":[8,8,868,1338,-456.72,-1155.64,750.82,1157.37],"seat":[1245,8,1041,1430,-212.5,-336.9792,542.1875,744.7917],"apex":[2302,8,1109,1375,-447.2705,-295.2854,687.9653,852.9777],"ascent":[3427,8,565,807,-339,-312,565,807],"settle":[8,1911,579,788,-303,-336,579,788],"rail":[603,1911,390,510,-330.43,-583.01,337.35,441.15],"bend":[1134,1911,501,728,-325,-340,501,728],"brace":[1651,1911,459,719,-273,-354,459,719],"restSleeve":[2126,1911,373,661,-2.3973,-19.5205,127.7397,226.3699],"wing":[2515,1911,859,641,-796,-333,859,641],"strikeSleeve":[8,2715,875,447,-188.0546,-25.7679,298.6348,152.5597],"tail":[899,2715,837,245,-770,-63,837,245],"strikeUpper":[3390,1911,181,225,-78.125,-26.0417,94.2708,117.1875],"locks":[3587,1911,176,203,-90,-6,176,203],"restHand":[1752,2715,310,160,-10.6164,-14.0411,106.1644,54.7945],"innerLocks":[3779,1911,120,136,-59,-65,120,136],"strikeHand":[2078,2715,322,116,-12.4138,-13.4483,111.0345,40],"palm":[2416,2715,188,106,-13.0208,-39.5833,97.9167,55.2083]}
const GUIDE := {"seat":[390,-73,-256,-55,4,-271,261,-115],"apex":[557,-135,-243,-98,-34,-242,237,-135],"brace":[361,-54,-291,-28,41,-296,180,31],"bend":[380,8,-272,39,103,-284,171,63],"ascent":[488,-97,-241,-69,-15,-253,218,58],"settle":[450,-60,-266,-29,24,-272,272,130]}
const VOID_ART := preload("res://astra_regent/scripts/astra_rp_vd_void.gd")
const DETAIL_FRAGMENT := """
shader_type canvas_item;
render_mode unshaded;
""" + VOID_ART.INK + """
uniform vec2 void_belt;
uniform vec2 void_palm;
// x cast time, y dissolved coverage, z forearm roll, w airborne amount.
uniform vec4 edict = vec4(0.);
// Shared, in the body's own model space. No screen sampling or TIME.
// k=0 body/garments, 1 wings and tail, 2 throne and the front armrest.
uniform float farewell = -1.0;
uniform float quality = 1.0;
uniform float hearth = 0.0;
float scatter(vec2 v){
    vec3 a=fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
float mist(vec2 v){
    vec2 tile=floor(v),f=fract(v);
    f=f*f*(3.0-2.0*f);
    return mix(mix(scatter(tile),scatter(tile+vec2(1,0)),f.x),
               mix(scatter(tile+vec2(0,1)),scatter(tile+vec2(1,1)),f.x),f.y);
}
float parting(vec2 p,float k){
    float tide=.084*sin(.021*p.x+.009*p.y)+.052*sin(.029*p.y-.015*p.x);
    float base=0.;
    if (k>1.5){
        float h=clamp((-p.y-45.)/895.,0.,1.);
        base=1.78+.89*h+.039*sin(.013*p.x)+tide*.54;
    }else if(k>.5){
        base=.86-.34*smoothstep(52.,336.,abs(p.x+35.))+tide*.87;
    }else{
        float h=clamp((-p.y-95.)/568.,0.,1.);
        float face=1.-smoothstep(46.,148.,length(p-vec2(15.,-623.)));
        base=.55+.79*h-.27*smoothstep(54.,210.,abs(p.x-13.))+.115*face+tide*(1.-.91*face);
    }
    return base+.23*(mist(p*.023)-.5)+.14*(mist(p*.067)-.5);
}
uniform vec2 home;
uniform vec4 basis_inv;
varying vec4 tint;
varying vec2 ash_local;
void vertex(){
    tint=COLOR;
    vec2 v=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy-home;
    ash_local=vec2(dot(v,basis_inv.xy),dot(v,basis_inv.zw));
}
vec4 depart(vec4 old,vec2 uv,vec2 texel_size,vec2 p){
    vec2 pix=uv/texel_size;
    float k=0.0;
    bool atlas=texel_size.x<.00025;
    if(atlas){
        if((pix.x<885.&&pix.y<1360.) || (pix.x<1000.&&pix.x>600.&&pix.y>1900.&&pix.y<2430.)) k=2.;
        else if((pix.x>2514.&&pix.x<3380.&&pix.y>1900.&&pix.y<2560.)||
                (pix.x>890.&&pix.x<1740.&&pix.y>2700.)) k=1.;
    }else if(p.y>-72.){
        old.a*=1.-smoothstep(1.8,2.71,farewell);
        return old;
    }
    if(quality<-.5){
        if(k<1.5) old.a*=1.-smoothstep(.46,1.4,farewell);
        return old;
    }
    float t=farewell;
    float dim=smoothstep(.38,1.62,t);
    float luma=dot(old.rgb,vec3(.2126,.7152,.0722));
    float power=.61+.22*quality;
    float chair=step(1.5,k);
    vec3 dusk=vec3(.27,.32,.65)*luma+vec3(.014,.017,.048);
    old.rgb=mix(old.rgb,dusk,chair*dim*.83);
    float edge=parting(p,k);
    // A deep field of starlight briefly replaces the receding fabric.
    float core=(1.-chair)*smoothstep(.56,1.26,t)*(1.-smoothstep(.0,.42,edge-t));
    float veil=mist(p*.012+vec2(0.,t*.6));
    vec3 flux=mix(vec3(.145,.119,.44),vec3(.235,.52,.95),veil);
    old.rgb=mix(old.rgb,flux*(.45+luma*.8),core*.76);
    old.rgb+=core*vec3(.72,.83,1.)*smoothstep(.90,.98,scatter(floor(p*.225)));
    float grain=scatter(floor((p+.8*sin(p.y*.06))/3.5));
    float left=edge-t+(grain-.5)*.093;
    float front=1.-smoothstep(.004,mix(.048,.031,chair),abs(left));
    float light=1.-smoothstep(-.02,.19,left);
    float alive=smoothstep(-.027,.017,left);
    vec3 ice=mix(vec3(.375,.49,1.),vec3(.68,.93,1.),grain);
    vec3 amber=mix(vec3(1.,.63,.31),vec3(1.,.96,.72),grain);
    vec3 rim=mix(ice,amber,chair);
    float flash=exp(-abs(left)*12.0)*.45;
    old.rgb=mix(old.rgb,rim,(light*.78+flash*.16)*min(1.,power));
    old.rgb+=power*front*vec3(.43,.44,.44)+rim*flash*power;
    float memory=clamp(.5+.5*sin(p.x*.023+p.y*.036+t*6.),.0,1.);
    old.rgb+=dim*chair*max(luma-.51,.0)*vec3(.64,.53,.52)*(.22+.5*memory);
    old.a*=alive*(1.-.55*chair*smoothstep(1.82,2.73,t));
    return old;
}
vec4 texel(sampler2D tex,vec2 uv,float level){
    vec4 c=textureLod(tex,uv,level);
    return vec4(c.rgb*c.a,c.a);
}
void fragment(){
    // The shared node also draws solid fingers, the radial glow and lines.
    // Only its full atlas receives the coverage and edge reconstruction.
    vec2 dx=dFdx(UV);
    vec2 dy=dFdy(UV);
    if (TEXTURE_PIXEL_SIZE.x > .00025) {
        COLOR=texture(TEXTURE,UV)*tint;
        // Solid digits take the same ink as their cuff. Spare the eyes.
        if (TEXTURE_PIXEL_SIZE.x>.99 && void_ink.x>.001 && distance(ash_local,void_palm)<54.) {
            COLOR.rgb=vf_dye(COLOR.rgb,(ash_local-void_belt+vec2(0.,76.))*.0035,.19,.0,.0);
        }
        if (edict.y>.0 && ash_local.y< -82.) {
            COLOR.a*=1.-smoothstep(.20,.86,edict.y);
        }
    } else {
        float px=max(length(dx/TEXTURE_PIXEL_SIZE),length(dy/TEXTURE_PIXEL_SIZE));
        float lod=clamp(log2(max(1.,px*.44)),0.,2.55);
        vec2 a=(dx+dy)*.261;
        vec2 b=(dx-dy)*.261;
        vec4 center=texel(TEXTURE,UV,lod);
        vec4 wide=texel(TEXTURE,UV+a,lod)+texel(TEXTURE,UV-a,lod)+texel(TEXTURE,UV+b,lod)+texel(TEXTURE,UV-b,lod);
        vec4 ink=mix(center,wide*.25,.81*smoothstep(1.,2.5,px));
        vec4 surround=texel(TEXTURE,UV+.91*dx,lod)+texel(TEXTURE,UV-.91*dx,lod)+texel(TEXTURE,UV+.91*dy,lod)+texel(TEXTURE,UV-.91*dy,lod);
        vec3 rgb=ink.rgb/max(.001,ink.a);
        vec3 neighbour=surround.rgb/max(surround.a,.001);
        float detail=dot(rgb-neighbour,vec3(.23,.65,.12));
        float strength=mix(.35,.69,smoothstep(.7,3.75,px));
        rgb+=clamp(detail*strength,-.112,.084)*smoothstep(.25,.79,min(ink.a,surround.a*.25));
        float aa=clamp(ink.a+.118*(ink.a-surround.a*.25),0.,1.);
        if (void_ink.x>.001 && aa>.001 && farewell<0.) {
            vec2 texel_at=UV/TEXTURE_PIXEL_SIZE;
            float throne=((texel_at.x<885. && texel_at.y<1360.) ||
                (texel_at.x>600. && texel_at.x<1000. && texel_at.y>1900. && texel_at.y<2430.))?1.:0.;
            float membrane=(texel_at.x>2514. && texel_at.x<3380. &&
                texel_at.y>1900. && texel_at.y<2560.)?1.:0.;
            // Grazing light picks up the outside of the real mesh, as well
            // as the inked edges on the loose hair, wrists and skirt.
            float left=textureLod(TEXTURE,UV-2.06*dx,lod).a;
            float right=textureLod(TEXTURE,UV+2.06*dx,lod).a;
            float top=textureLod(TEXTURE,UV-2.28*dy,lod).a;
            float bottom=textureLod(TEXTURE,UV+2.06*dy,lod).a;
            float pearl=1.-dot(vec4(left,right,top,bottom),vec4(.21,.31,.36,.12));
            float bevel=clamp(abs(detail)*1.70+max(0.,ink.a-surround.a*.25)*2.1+1.45*pearl+.43*(1.-aa),0.,1.);
            rgb=vf_dye(rgb,(ash_local-void_belt+vec2(0.,76.))*.0035,bevel,membrane,throne);
            if (edict.x>.0 && throne<.5) {
                vec2 q=ash_local-void_belt;
                // The upturned palm rotates edge on, then the articulated
                // palm-down drawing takes over behind the same gold cuff.
                float apex=step(2301.,texel_at.x)*step(texel_at.x,3412.)*step(texel_at.y,1384.);
                if (apex>.5 && texel_at.y<370.) {
                    float hand=texel_at.x-3267.+.63*(texel_at.y-269.);
                    aa*=1.-smoothstep(-4.,3.,hand)*smoothstep(.39,.56,edict.z);
                }
                float aureole=edict.w*(.25+.75*smoothstep(.53,.93,edict.x));
                rgb+=aureole*bevel*vec3(.22,.19,.36);
                // Keep the flame in the irises, anchored in the actual
                // drawing. It travels with the head through the nod.
                if (apex>.5) {
                    vec2 p=texel_at-vec2(2953.,155.);
                    vec2 eye=vec2(1.,1.44);
                    float dist0=min(length(p*eye),length((p-vec2(46.,0.))*eye));
                    float flame=smoothstep(.39,.685,edict.x)*(1.-smoothstep(1.06,1.219,edict.x));
                    float shade=1.-smoothstep(18.,83.,length((p-vec2(12.,16.))*vec2(.89,1.)));
                    rgb=mix(rgb,vec3(.028,.016,.065)+.34*rgb,shade*flame);
                    rgb+=flame*(vec3(1.22,1.18,1.46)*(1.-smoothstep(6.,15.,dist0))+
                        vec3(.48,.51,1.)*exp(-dist0*.066));
                }
                if(edict.y>.0) {
                    // A noisy boundary breaks up at the hem and fingertips
                    // first. The last part to vanish is the face. Reverse the
                    // topology on the throne so the bodice returns first.
                    vec2 center=edict.x<1.306?vec2(-18.,-128.):vec2(-7.,-124.);
                    vec2 delta=(q-center)*vec2(1.66,.83);
                    float noise=.52*mist(q*.019)+.30*mist(q*.079)+.18*scatter(floor(q*.28));
                    float frontier=.79-.494*clamp(length(delta)/419.,0.,1.)+.34*(noise-.5);
                    float edge0=frontier-edict.y;
                    float seam0=exp(-abs(edge0)*25.);
                    float sparks=smoothstep(.81,.99,scatter(floor(.126*q)));
                    vec3 light=mix(vec3(.31,.25,.87),vec3(.86,.94,1.),noise);
                    rgb+=light*(seam0*1.65+exp(-abs(edge0)*7.)*(.22+sparks*1.08));
                    aa*=smoothstep(-.024,.039,edge0);
                }
            }
        }
        COLOR=vec4(clamp(rgb,vec3(.0),vec3(1.)),aa)*tint;
    }
    if (hearth>0.0) {
        // The rest site's blue flame is low and on the actor's forward side.
        float facing=smoothstep(-190.,260.,ash_local.x+.31*(ash_local.y+460.));
        float light=hearth*facing;
        COLOR.rgb*=vec3(.69,.69,.84)+light*vec3(.17,.39,.26);
        COLOR.rgb+=vec3(.012,.072,.065)*light;
    }
    if (farewell>=0.0 && COLOR.a>0.001) { COLOR=depart(COLOR,UV,TEXTURE_PIXEL_SIZE,ash_local); }
}
"""
const HORN_LENGTH := .57
const HORN_WIDTH := .77
const IVORY := Color("fff6da")
const GOLD := Color("ffcf87")
const ICE := Color("a6ecff")
const IRIS := Color("baa5ff")

var source: Node2D
var tracing := false
var hidden_source := false
var old_alpha := 1.
var idle_scene := ""
var _void_ink:=Vector4.ZERO
var _edict:=false
var _edict_tier:=2
var _edict_roll:=.0
var _edict_cut:=.0
var _edict_press:=.0
var _edict_high:=.0
var _edict_wrist:=Transform2D.IDENTITY
var _edict_node:Node2D
var _edict_material:ShaderMaterial
var model_fit := Transform2D(0.,Vector2.ONE*1.235,0.,Vector2(0.,-22.))
var clock := 0.
var action := ""
var age := 0.
const CHANNELS := ["stardust","heavenly_drill","lunar_blast"]
var phase := ""
var dry := false
var index := 0
var stop := -1.
var party := false
var card_key := 0
var meshes := {}
var halo: GradientTexture2D
var pose := "seat"
var previous := ""
var belly := Vector2.ZERO
var size_k := 1.
var lean := .0
var neck := .0
var feathers := .0
var mantle := .0
var reach := .0
var wrist := .0
var fire := .0
var wing_angle := .0
var length_k := .0
var lift := .0
var step := .0
var drift := .0
var show_vfx := true
# Signed local offsets from the belt pivot to the boot contacts. Do not
# scale a drawing to fit the next one. Move its pivot to the same support.
var cloth_drag := .0
var arm_open := .0
var support_x := .0

func actor_point(p: Vector2) -> Vector2:
	var host:=source.get_parent() as CanvasItem
	return host.get_global_transform_with_canvas().affine_inverse()*(get_global_transform_with_canvas()*p)

func ring_frame() -> Vector4:
	var soles:=belly+Vector2(.0,float(GUIDE[pose][0]))*size_k
	# The first arc appears after the boot plant. The airborne arc stays
	# below the toes. During seated casts both halves pass behind the skirt.
	var free:=action=="big_bang"
	var gain:=smoothstep(.073,.179,age) if free else .61
	# Follow the continuous support path in X. Switching from two planted
	# feet to one pointed boot must not shift the light sideways in a frame.
	var anchor:=Vector2(support_x,soles.y+39.) if free else belly+Vector2(0.,160.)
	var p:=actor_point(anchor)
	var unit:=actor_point(anchor+Vector2.RIGHT).distance_to(p)
	if tracing and free:
		print("MOON ring ",action," ",pose," ",snappedf(age,.001)," ",snappedf(p.x,.01)," ",snappedf(p.y,.01)," ",snappedf(actor_point(soles).y,.01)," ",snappedf(unit,.0001))
	return Vector4(p.x,p.y,unit,gain)

func aura_center() -> Vector2:
	return actor_point(belly+Vector2(-9.,-68.)*size_k)

# Only this seat's short stock block animation belongs behind the custom rig.
# HealthBar/BlockIcon and the shields on other actors are unrelated.
const STOCK_BLOCK:="res://scenes/vfx/vfx_block.tscn"
var _guard_host:CanvasItem
var _guard_refs:Array[WeakRef]=[]

func _bind_guard_host()->void:
	var room:=find_parent("CombatRoom")
	if room==null:return
	_guard_host=room.get_node_or_null("CombatVfxContainer") as CanvasItem
	if not is_instance_valid(_guard_host):return
	if not _guard_host.child_entered_tree.is_connected(_guard_entered):
		_guard_host.child_entered_tree.connect(_guard_entered)

func _guard_entered(child:Node)->void:
	if child.scene_file_path!=STOCK_BLOCK or not child is CanvasItem:return
	# Creation sets the world anchor after add_child on some builds.
	_check_guard.call_deferred(weakref(child))

func _check_guard(ref:WeakRef)->void:
	if not is_inside_tree() or not hidden_source or not show_vfx or not is_visible_in_tree():return
	var item:=ref.get_ref() as CanvasItem
	if not is_instance_valid(item) or not is_instance_valid(_guard_host) or item.get_parent()!=_guard_host:return
	if item.scene_file_path!=STOCK_BLOCK or item.z_index!=0 or not item.z_as_relative:return
	var fx:=get_parent() as CanvasItem
	var box:=fx.get_node_or_null("../../Hitbox") as Control
	var screen:=item.get_global_transform_with_canvas().origin
	var xf:=fx.get_global_transform_with_canvas()
	var here:=xf.affine_inverse()*screen
	var valid_anchor:=absf(here.x)<12. and absf(here.y+178.)<28.
	if is_instance_valid(box) and box.size.length_squared()>.01:
		var centre:=box.get_global_transform_with_canvas()*(box.size*.5)
		valid_anchor=valid_anchor or centre.distance_to(screen)<10.
	if not valid_anchor:return
	# CombatVfxContainer is one layer above CombatSceneContainer in 0.115.
	# Release only nodes we actually moved if the player switches model.
	if _guard_host.z_index!=-9:return
	for i in range(_guard_refs.size()-1,-1,-1):
		if _guard_refs[i].get_ref()==null:_guard_refs.remove_at(i)
	item.z_index=-2
	_guard_refs.append(ref)
	if tracing:print("ASTRA_LAYER guard ",here," ",item.z_index)

func _restore_guard()->void:
	for ref in _guard_refs:
		var item:=ref.get_ref() as CanvasItem
		if is_instance_valid(item) and item.get_parent()==_guard_host and item.z_index==-2:
			item.z_index=0
	_guard_refs.clear()

func bind(sprite: Node2D, report: bool, coop: bool, place: String="") -> void:
	idle_scene=place
	match place:
		"merchant":
			model_fit=Transform2D(0.,Vector2.ONE*.84,0.,Vector2.ZERO)
		"rest_site":
			# Align the seated hip with the log rather than the throne's feet.
			model_fit=Transform2D(0.,Vector2.ONE*1.02,0.,Vector2(-12.,267.))
		_:
			_bind_guard_host()
	source=sprite
	tracing=report
	party=coop
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var shader:=Shader.new()
	shader.code=DETAIL_FRAGMENT
	var detail:=ShaderMaterial.new()
	detail.shader=shader
	material=detail
	hide()
	var ramp := Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.11,.31,.63,1.])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.81),Color(1,1,1,.41),Color(1,1,1,.084),Color(1,1,1,0)])
	halo=GradientTexture2D.new()
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)
	halo.width=96
	halo.height=96
	halo.gradient=ramp
	for name_id in PARTS:
		if place!="" and GUIDE.has(name_id) and name_id!="seat":continue
		if name_id=="strikeSleeve":
			_mesh(name_id,15,10)
			continue
		if name_id not in ["wing","tail"] and not GUIDE.has(name_id):continue
		if name_id=="tail":_mesh(name_id,96,6)
		elif name_id=="wing":_mesh(name_id,14,9)
		elif name_id=="seat":_mesh(name_id,39,49)
		elif name_id=="apex":_mesh(name_id,37,45)
		else:_mesh(name_id,25,31)

func _restore() -> void:
	_restore_guard()
	if hidden_source and is_instance_valid(source) and source.modulate.a<=.0001:
		source.modulate.a=old_alpha
	hidden_source=false
	hide()

func _exit_tree() -> void:
	_restore()

func cancel() -> void:
	_end_edict()
	if ash_t>=.0:moonfall_end()
	if _void_ink.x>.0:dress_void(Vector4.ZERO)
	recoil_left=.0
	_recoil_from=Vector4.ZERO
	_restore()
	ready_pose=""
	attention=.0
	live_score=[]
	intent=.0
	ready_at_play=.0
	arc_start=Vector2.ZERO
	action=""
	card_key=0
	stop=-1.
	previous=""

func begin(id: String, strength: int, key: int, instant: bool, is_attack: bool) -> void:
	if instant:return
	_end_edict()
	grip_stamp=-1.
	press_stamp=-1.
	_play_started(id,is_attack)
	ready_at_play=intent if id=="devastate" else .0
	if tracing and id=="devastate":print("MOON lead ",ready_at_play)
	intent=.0
	arc_start=Vector2.ZERO
	action=id
	age=0.
	phase=""
	dry=id=="stardust" and strength==0
	index=0
	card_key=key
	previous=""
	stop=.36 if dry else -1.
	if tracing:print("MOON start ",id," key=",key)

func impact(id: String, key: int, is_main: bool) -> void:
	# This is only a QA counter. Neither the pose nor its clock reads it.
	if not tracing or id!=action or not is_main or (key!=0 and card_key!=0 and key!=card_key):return
	index+=1
	print("MOON pulse ",id," ",index)

func finish(id: String,key: int) -> void:
	_finish_gesture(id,key)
	if id==action and id in CHANNELS and stop<.0 and (key==card_key or key==0 or card_key==0):
		stop=maxf(.63,age+.245)

func void_crest_canvas()->Vector2:
	return get_global_transform_with_canvas()*(_chair_xf()*Vector2(-143.,-910.))

func void_brow_canvas()->Vector2:
	# The midpoint of the eyes on the open drawing. Use the same neck
	# rotation and torso lean as the skin, including incoming recoil.
	var local:=_edict_point(Vector2(-29.,-204.),.0,.0)
	return get_global_transform_with_canvas()*(belly+local*size_k)

func void_hand_canvas()->Vector2:
	var anchor:=resting*Vector2(72.,3.)
	if _edict and pose=="apex":
		return get_global_transform_with_canvas()*(_edict_wrist*Vector2(59.,2.))
	if action=="void_form" and finger_mix>.005:
		# Index finger matches the three extended phalanges in _flex_hand.
		var angle:=.191-.312*finger_mix-.147*point_index
		var tip:Vector2=KNUCKLES[0]+Vector2.from_angle(angle)*43.
		# The small residual motes settle back at the armrest. Only the
		# leading star leaves the finger on its own trajectory.
		anchor=anchor.lerp(fingers*tip,_window(age,.075,.15,.687,1.276))
	return get_global_transform_with_canvas()*anchor

func dress_void(ink:Vector4,invocation:bool=false,tier:int=2)->void:
	if idle_scene!="" or not is_instance_valid(material):return
	if ink.x<=.0:_end_edict()
	if invocation and ink.x>.0 and not _edict and action=="void_form" and age<.20 and ash_t<.0:
		_edict=true
		_edict_tier=tier
		live_score=[]
		_prime_edict()
	if ink.x>.0 and _void_ink.x<=.0:
		material.set_shader_parameter("void_cloud",VOID_ART.CLOUD_TEX)
		material.set_shader_parameter("void_galaxy",VOID_ART.GALAXY)
	_void_ink=ink
	material.set_shader_parameter("void_ink",ink)
	if ink.x>.0:
		_set_local_basis()
		material.set_shader_parameter("void_belt",belly)
		material.set_shader_parameter("void_palm",fingers*Vector2(44.,4.))

func tick(delta: float, vfx: bool) -> void:
	clock+=delta
	recoil_left=maxf(.0,recoil_left-delta)
	age+=delta
	if not is_instance_valid(source) or not source.is_inside_tree():
		if hidden_source or action!="":cancel()
		return
	if not source.is_visible_in_tree():
		_restore()
		return
	if not hidden_source:
		if source.modulate.a<.035:return
		old_alpha=source.modulate.a
		hidden_source=true
	elif source.modulate.a>.0001:
		old_alpha=source.modulate.a
	var tint:=source.modulate
	tint.a=old_alpha
	modulate=tint
	source.modulate.a=.0
	transform=get_parent().get_global_transform_with_canvas().affine_inverse()*source.get_global_transform_with_canvas()*model_fit
	show_vfx=vfx
	show()
	var end := (stop if stop>=0. else 32.) if action in CHANNELS else (1.05 if action=="devastate" else 1.97)
	if not live_score.is_empty():end=_gesture_end()
	if action!="" and age>=end:
		_end_edict()
		if tracing:print("MOON return ",action," pulses=",index)
		action=""
		live_score=[]
		previous=""
	_animate()
	# AstraMoonlight is the first child of AstraFxLayer. At the idle
	# depth, sibling foreground effects also cover the rig during a cast.
	# Preserve the flight silhouette and the built-in finger sweep.
	z_index=3 if action=="big_bang" or (_edict and _edict_high>.02) else (2 if action=="devastate" else 0)
	if tracing and pose!=previous:
		previous=pose
		print("MOON pose ",pose," t=",snappedf(age,.001)," hip=",belly)
	queue_redraw()

func _window(t: float, a: float,b: float,c: float,d: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func _animate() -> void:
	flight_quill=.0
	flight_wrist=.0
	flight_curl=.0
	flight_locks=.0
	flight_train=.0
	flight_dock=.0
	flight_tip=.0
	var t := age
	var breathe:=sin(2.25*clock)
	var idle:=1. if action=="" else .0
	pose="seat"
	belly=Vector2(6.,-451.-1.85*breathe*idle)
	size_k=fit_ratio
	lean=.004*breathe*idle
	neck=.008*sin(2.25*clock-.7)*idle
	drift=sin(clock*1.85)*.37
	mantle=.0
	reach=.071+.022*sin(clock*2.25+.4)*idle
	wrist=-.035+.021*sin(clock*2.25+.62)*idle
	fire=0.
	step=.0
	lift=.0
	cloth_drag=.0
	arm_open=.0
	support_x=belly.x
	feathers=.0
	length_k=.416
	wing_angle=.092+.024*sin(clock*2.25-.48)*idle
	channel_u=.0
	prep=.0
	stroke_u=.0
	settle_u=.0
	follow=.0
	if action=="" and intent>.001:
		_poise(intent)
	elif action in CHANNELS:
		# Only a card start and its matching finish can drive the joints.
		var drill:=action=="heavenly_drill"
		var lunar:=action=="lunar_blast"
		var duration:=.161 if drill else (.183 if lunar else .136)
		var release_at:=stop-.228 if stop>=0. else 31.77
		var u:=_drive(t/duration)*(1.-smoothstep(release_at,stop if stop>=.0 else 32.,t))
		var pose_phase:="start" if t<duration else ("hold" if t<release_at else "release")
		if dry:u=.0
		channel_u=u
		var aim:=.124 if drill else (-.674 if lunar else -.392)
		var hand_angle:=.612 if drill else (-.35 if lunar else -.106)
		reach=lerpf(reach,aim,u)
		wrist=lerpf(wrist,hand_angle,u)
		lean=lerpf(lean,.161 if drill else (-.098 if lunar else -.046),u)
		neck=lerpf(neck,.038 if drill else (-.195 if lunar else -.11),u)
		belly+=Vector2(25. if drill else 3.,-7.)*u
		wing_angle+=(.21 if drill else .12)*u
		length_k+=(.089 if drill else .046)*u
		mantle=.21*u
		fire=.93*u if action=="stardust" else .0
		if phase!=pose_phase:
			phase=pose_phase
			if tracing:print("MOON stage ",action," ",phase)
		if tracing and phase=="hold":
			print("MOON hold ",action," ",snappedf(reach,.0001)," ",snappedf(wrist,.0001))
	elif action=="devastate":
		_decree(t)
	elif action=="big_bang":
		_ascend(t)
	elif _edict:
		_invoke(t)
	if pose=="seat":
		_gesture()
		if _edict:_edict_seated(t)
		belly+=Vector2(fit_x,float(mount[4])+451.)
		if idle_scene!="":_room_idle()
		_take_hit()
		if ash_t>=.0:_farewell_pose()
		_seated_joints()
		_pose_trace()
		if tracing and CONTACT.has(action):_audit_contact()
	elif recoil_left>.0:
		_take_hit()
	if _edict:
		_sync_edict()
	if tracing and action in ["devastate","big_bang"]:
		print("MOON body ",action," ",pose," ",snappedf(age,.001)," ",snappedf(belly.x,.01)," ",snappedf(belly.y,.01)," ",size_k," ",snappedf(lean,.001)," ",snappedf(reach,.001))

# A quick acceleration, then constant travel and a short brake. No overshoot.
const CAMP_PERIOD := 8.4

func _room_idle() -> void:
	if idle_scene=="merchant":
		# A short glance at the merchant's wares, then back to the vendor.
		var look:=fmod(clock,6.8)
		neck+=.13*_window(look,.74,1.68,2.71,3.76)
		lean+=.056*_window(look,.94,1.98,2.91,4.13)
		eyelid=_window(look,3.10,3.21,3.25,3.43)
		wing_angle+=.075*sin(1.49*clock)
		return
	# Sit on the log. The spine leans first, followed by the shoulder,
	# elbow, wrist and cloth. Keep the original open eyes throughout.
	var t:=fmod(clock,CAMP_PERIOD)
	var warm:=_window(t,.44,2.16,4.62,6.63)
	var reach_out:=_window(t,.85,2.48,4.37,6.19)
	var settle:=_window(t,1.55,3.12,5.03,7.26)
	var breath:=sin(clock*1.78)
	lean+=.054+.13*warm+.012*breath
	neck+=.067+.127*settle-.051*reach_out
	shoulder_shift=-.41*warm
	elbow_shift=-.45*reach_out
	hand_shift=.17*reach_out-.13*_window(t,1.39,2.76,4.22,5.69)
	hem_shift=-.19*_window(t,1.09,2.92,4.58,6.57)
	cloth_drag=.018*sin(clock*1.78-.89)+.024*(warm-settle)
	channel_u=1.
	reach=1.29-1.10*reach_out
	wrist=-1.03+.52*reach_out+.035*breath
	wing_angle+=.09+.05*breath-.35*settle
	feathers=.09+.42*settle
	length_k+=.057-.067*settle
	var light:=.89+.087*sin(clock*5.1)+.052*sin(clock*8.63+.35)+.028*sin(clock*13.8)
	_set_local_basis()
	material.set_shader_parameter("hearth",light)

func _camp_ember() -> void:
	# Follow the lifted palm, then release the light before the hand lowers.
	var t:=fmod(clock,CAMP_PERIOD)
	var glow:=_window(t,1.24,2.65,4.51,5.69)
	if glow<=.001:return
	var cup:=resting*Vector2(49.,-13.)
	var rise:=smoothstep(4.12,5.84,t)
	var incoming:=1.-smoothstep(1.25,2.63,t)
	var p:=cup+Vector2(92.*incoming+54.*rise,-25.+37.*incoming-122.*rise+5.*sin(t*4.2))
	var pulse:=glow*(.94+.06*sin(t*10.3))
	var teal:=Color("55ffef")
	_glow(cup,Vector2(91.,68.),teal,.32*pulse)
	_glow(p,Vector2.ONE*57.,teal,.56*pulse)
	_glow(p,Vector2.ONE*22.,Color("bdfff9"),.9*pulse)
	# One four-point spark. Its two smaller cinders rise at different rates.
	for i in 3:
		var phase:=fmod(t*.83+.5*i,1.)
		var at:=p
		var r:=15.*pulse
		if i>0:
			at+=Vector2(16.*sin(phase*3.+i*3.),-64.*phase)
			r*=.32*sin(phase*PI)
		if r<.75:continue
		var shape:=PackedVector2Array()
		for j in 8:
			var v:=Vector2.RIGHT.rotated(j*PI*.25+.14*sin(t*3.3))
			shape.append(at+v*Vector2(.71,1.24)*r*(1. if j%2==0 else .31))
		draw_colored_polygon(shape,Color(.91,1.,.99,pulse))

func _drive(u: float) -> float:
	var x:=clampf(u,.0,1.)
	if x<.15:return x*x/.255
	if x>.85:return 1.-(1.-x)*(1.-x)/.255
	return (x-.075)/.85

func _plant() -> void:
	# A cel change can move the belt. The shoe is still constrained to
	# the same baseline, without stretching the leg or its surroundings.
	var sole:=Vector2(0.,float(GUIDE[pose][0]))
	if pose!="seat":
		belly.y=-25.-sole.y*size_k-446.*lift-109.*(1.-step)
		if pose=="bend":belly.x-=23.
		if pose=="brace":belly.x-=28.
		if pose=="raise":belly.x+=12.

# Devastate. Only the card's targeting state can wind up ahead of the
# actual play. A cancelled aim unwinds without ever spawning a strike.
var intent := 0.
var ready_at_play := 0.
var arc_start := Vector2.ZERO

func _horn_joint(id: String, point: Vector2) -> Vector2:
	# Fixed seam at the hairline. Only vertices on the exposed tapered
	# shaft are controlled by these two bind-space joints.
	if not GUIDE.has(id):return point
	var m:Array=GUIDE[id]
	var near_x:=float(m[1])
	var near_h:=float(m[2])
	var far_x:=float(m[4])
	var far_h:=float(m[5])
	var split:=float(m[3])
	var y:=point.y
	var x:=point.x
	if x<split and y<near_h:
		var weight:=smoothstep(0.,20.,near_h-y)*smoothstep(0.,9.,split-x)
		var axis:=near_x-.10*(near_h-y)
		x=lerpf(x,axis+(x-axis)*HORN_WIDTH,weight)
		y=near_h+(y-near_h)*HORN_LENGTH
	elif x>far_x-14. and y<far_h:
		var weight:=smoothstep(far_x-14.,far_x-6.,x)
		if id=="seat":weight*=smoothstep(-317.,-291.,y)
		x=lerpf(x,far_x+(x-far_x)*.83,weight*smoothstep(.0,17.,far_h-y))
		y=lerpf(y,far_h+(y-far_h)*.69,weight)
	return Vector2(x,y)

# Devastate R6. The leg, belt, thigh and throne share one bind pose.
# Only the right (near) arm leads. All angles are measured in canvas space.
var hover_age := .0
var channel_u := .0
var prep := .0
var stroke_u := .0
var settle_u := .0
var follow := .0
var upper := Transform2D.IDENTITY
var fore := Transform2D.IDENTITY
var fingers := Transform2D.IDENTITY
var rear := Transform2D.IDENTITY
var resting := Transform2D.IDENTITY
var hem_angle := .0
var depth := .0

func aim_decree(active: bool, dt: float, hovered: bool) -> void:
	if action!="" or not hidden_source:
		hover_age=.0
		intent=.0
		return
	hover_age=hover_age+dt if hovered else .0
	var goal:=1. if active else (.35 if hover_age>.105 else .0)
	intent=move_toward(intent,goal,dt*(3.7 if active else 4.1))

func _poise(f: float) -> void:
	var focus:=smoothstep(.0,.63,f)
	prep=smoothstep(.13,1.,f)
	lean+=.022*focus
	neck+=.051*focus
	wing_angle+=.028*prep

func _decree(t: float) -> void:
	# Aim is optional. In a quick play the eyes lead the elbow, then
	# the shoulder turns before the hand cuts down and out to the right.
	var start:=lerpf(ready_at_play,1.,clampf(t/.113,.0,1.))
	var ease:=smoothstep(.51,.935,t)
	_poise(start)
	stroke_u=smoothstep(.109,.253,t)
	settle_u=smoothstep(.53,.914,t)
	prep*=1.-settle_u
	var press:=smoothstep(.095,.23,t)*(1.-ease)
	follow=smoothstep(.156,.303,t)*(1.-smoothstep(.33,.577,t))
	lean=lean*(1.-ease)+.048*press
	neck=neck*(1.-ease)-.048*press
	wing_angle=.092+.025*prep-.058*press
	feathers=-.034*follow
	cloth_drag=.029*follow-.009*_window(t,.525,.704,.751,.953)
	# Hold the pelvis still. Return to breathing before the action clock ends.
	var breathe:=sin(2.25*clock)*ease
	belly.y-=1.85*breathe
	lean+=.004*breathe
	neck+=.008*sin(2.25*clock-.7)*ease
	wing_angle+=.024*sin(clock*2.25-.48)*ease

func _project_arm(angle: float, yaw: float, unit: float, pivot: Vector2) -> Transform2D:
	# Rotate in the plane of the arm, then turn the plane in depth.
	# Project the two axes orthographically, just like the wing joints.
	var plane:=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,angle)
	return Transform2D(Vector2(plane.x.x,plane.x.y)*unit,Vector2(plane.y.x,plane.y.y)*unit,pivot)

func _seated_joints() -> void:
	# The deltoid, elbow, cuff and knuckles form one forward-kinematic
	# chain. No rescaling of a bone and no frame-dependent integration.
	var cut:=stroke_u*(1.-settle_u)
	var shoulder:=belly+Vector2(-44.,-112.).rotated(lean)*size_k
	var turn:=lean-.052+.021*prep-.737*cut
	# Clear the resting wrist before the elbow finishes travelling.
	var swing:=.423-1.013*prep+.877*cut+.076*sin(PI*stroke_u)*(1.-settle_u)
	var hand:=swing-.124+.118*prep+.051*cut
	depth=1.075*(prep-cut)
	turn+=shoulder_shift
	swing+=elbow_shift
	hand+=elbow_shift+hand_shift
	depth+=foreshorten
	upper=Transform2D(turn,Vector2.ONE*size_k,.0,shoulder)
	var elbow:=upper*Vector2(-36.,80.)
	fore=_project_arm(swing+.071,depth,size_k,elbow)
	fingers=_project_arm(hand,.81*depth,.88*size_k,fore*Vector2(112.,-8.))
	hem_angle=-.105-.164*prep+.295*cut-.23*follow
	hem_angle+=hem_shift
	# The left cuff is anchored in throne space. The sleeve can foreshorten
	# as the shoulder moves. The left hand rests against the same gold rim.
	var pivot:=belly+Vector2(51.,-88.).rotated(lean)*size_k
	var support:=Vector2(float(mount[2]),float(mount[3])+1.6*sin(clock*2.25-.31))
	var raised:=pivot+Vector2(74.,-52.).rotated(lean+reach)*size_k
	pivot+=Vector2(-19.,-9.).rotated(lean)*size_k
	var cuff:=support.lerp(raised,channel_u)
	var span:=cuff-pivot
	rear=Transform2D(span.angle(),Vector2(span.length()/127.,size_k),.0,pivot)
	var angle:=lerpf(.383,lean+reach+wrist,channel_u)
	if action=="the_sealed_throne":angle+=.128*_window(age,.022,.209,.276,.643)
	resting=Transform2D(angle,Vector2.ONE*size_k,.0,cuff)
	if tracing and (action=="devastate" or intent>.0):
		var l:=resting*Vector2(47.,10.)
		var r:=fingers*Vector2(48.,8.)
		var tip:=_finger()
		var z1:=(Basis(Vector3.UP,depth)*Basis(Vector3.BACK,swing+.071)*Vector3(112.,-8.,0.)).z*size_k
		var z2:=(Basis(Vector3.UP,.81*depth)*Basis(Vector3.BACK,hand)*Vector3(98.,14.,0.)).z*size_k*.88
		var points:=[age if action!="" else -intent,belly.x,l.x,l.y,r.x,r.y,tip.x,tip.y,shoulder.distance_to(elbow),Vector2(elbow.distance_to(fingers.origin),z1).length(),Vector2(fingers.origin.distance_to(tip),z2).length(),fingers.get_rotation()-fore.get_rotation(),hem_angle,lean,neck]
		var row:=PackedStringArray()
		for v in points:row.append(str(snappedf(v,.0001)))
		print("MOON throne "," ".join(row))
		if action=="devastate" and age<.32:print("MOON hand seat ",snappedf(age,.001)," ",actor_point(tip))

func _finger() -> Vector2:
	return fingers*Vector2(98.,14.)

func cut_tip_world() -> Vector2:
	return get_global_transform_with_canvas()*_finger()

func _seat_back(rim: Color) -> void:
	_part("restSleeve",rear,rim)
	if channel_u<.44:_part("restHand",resting,rim)
	else:_part("palm",resting,rim)

func _seat_front(rim: Color) -> void:
	_part("strikeUpper",upper,rim)
	# Skin only the loose, hanging part of the bell sleeve. Its mouth
	# and bracelet stay on the forearm through the whole swing.
	var hem:=Transform2D(hem_angle,Vector2.ONE*size_k,.0,fore.origin)
	var points:=PackedVector2Array()
	var vertices:PackedVector2Array=meshes.strikeSleeve[0]
	for p in vertices:
		var loose:=smoothstep(16.,96.,p.y)*(1.-smoothstep(22.,89.,p.x))
		var loose_hem:=Vector2(p.x*(1.-.18*smoothstep(.0,142.,-p.x)),p.y)
		points.append((fore*p).lerp(hem*loose_hem,loose))
	_submit("strikeSleeve",points,rim)
	if finger_mix>.005:_flex_hand(rim)
	else:_part("strikeHand",fingers,rim)
	_accent()
	if show_vfx and CONTACT.has(action):_contact_light()
	if show_vfx and fire>.0:_crystal(resting*Vector2(40.,-63.),fire)
	if action=="devastate":_swipe()

func _swipe() -> void:
	if not show_vfx:return
	var tip:=_finger()
	if age<=.121 or arc_start==Vector2.ZERO:arc_start=tip
	var glow:=_window(age,.098,.163,.202,.285)
	if glow<.005:return
	var mid:=Vector2(lerpf(arc_start.x,tip.x,.81),lerpf(arc_start.y,tip.y,.17))
	var crop:=smoothstep(.173,.274,age)
	var prev:=arc_start.lerp(mid,crop).lerp(mid.lerp(tip,crop),crop)
	for j in range(1,15):
		var f:=j/14.
		var u:=lerpf(crop,1.,f)
		var p:=arc_start.lerp(mid,u).lerp(mid.lerp(tip,u),u)
		var w:=glow*sin(f*1.94)
		draw_line(prev,p,Color("ff7044",.43*w),15.*w,true)
		draw_line(prev,p,Color(IVORY,.95*w),4.3*w,true)
		prev=p
	_glow(tip,Vector2(59.,47.),Color("ffb15f"),glow*.84)


# Motion 06. Age in seconds drives one coherent body/wing/cloth performance.
# Keys are height, forward carry, three wing joints, chest, neck, shoulders,
# two locks, two cloth hinges and two tail joints. Generated by forge/flight.cjs.
const FLIGHT_HZ:=120.
const FLIGHT_KEYS:=[[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0.008177,0,0,0,0,0,0,0,0,0,0,0,0],[0.015675,0.017626,0,0,0,0,0,0,0,0,0,0,0,0],[0.050523,0.027235,0,0,0,0,0,0,0,0,0,0,0,0],[0.084318,0.037,0,0,0,0,0,0,-0.000028,-0.000011,-0.000021,-0.000006,-0.000029,-0.000019],[0.117093,0.046918,0,0,0,0,0,0,-0.00022,-0.00009,-0.000166,-0.000047,-0.000229,-0.000154],[0.148877,0.056982,0,0,0,0,0,0,-0.000749,-0.000321,-0.000573,-0.000169,-0.00079,-0.000546],[0.179701,0.067189,0,0,0,0,0,0,-0.001792,-0.000809,-0.001386,-0.000432,-0.001911,-0.00136],[0.209593,0.077533,0,0,0,0,0,0,-0.003493,-0.00167,-0.002732,-0.000905,-0.003774,-0.00277],[0.238581,0.088011,0,0,0,-0.000001,0,0,-0.005953,-0.003024,-0.004714,-0.001661,-0.006519,-0.004945],[0.266692,0.098616,0,0,0,-0.000006,0,0,-0.009218,-0.004988,-0.007395,-0.002778,-0.010241,-0.008041],[0.293954,0.109345,0,0,0,-0.000023,0,0,-0.013283,-0.007666,-0.010799,-0.004331,-0.014978,-0.012189],[0.320391,0.120193,0,0,0,-0.000064,0.000002,0,-0.018089,-0.011143,-0.014912,-0.006391,-0.020717,-0.017489],[0.346028,0.131155,0,0,0,-0.000145,0.000005,0,-0.023537,-0.015474,-0.019684,-0.009013,-0.027392,-0.024006],[0.37089,0.142226,0,0,0,-0.00029,0.000013,0,-0.029497,-0.020684,-0.02503,-0.012242,-0.034894,-0.031761],[0.395,0.153402,0,0,0,-0.000524,0.000028,0,-0.035813,-0.026757,-0.030841,-0.016101,-0.043075,-0.04073],[0.418381,0.164679,0.000294,0.000003,0,-0.000874,0.000057,0,-0.04232,-0.033638,-0.036988,-0.02059,-0.051757,-0.050844],[0.441055,0.17605,0.001281,0.000032,0.000001,-0.001371,0.000105,0,-0.048845,-0.041231,-0.043325,-0.025684,-0.06074,-0.061982],[0.463043,0.187512,0.003092,0.000143,0.000005,-0.002039,0.000181,-0.000001,-0.055224,-0.049401,-0.049701,-0.031333,-0.069809,-0.07398],[0.484366,0.19906,0.005829,0.000416,0.000021,-0.002901,0.00029,-0.000009,-0.0613,-0.057976,-0.055957,-0.037455,-0.07874,-0.086628],[0.505043,0.210689,0.009555,0.000954,0.000066,-0.003974,0.000432,-0.000042,-0.066933,-0.066755,-0.06194,-0.043946,-0.087309,-0.099675],[0.525094,0.222395,0.014284,0.001867,0.000168,-0.005265,0.000602,-0.000128,-0.072,-0.075514,-0.0675,-0.050672,-0.095293,-0.112834],[0.544538,0.234172,0.019986,0.003263,0.000368,-0.006773,0.000789,-0.000302,-0.076398,-0.084012,-0.072498,-0.057479,-0.10248,-0.125788],[0.563392,0.246017,0.026577,0.005232,0.000719,-0.008482,0.000981,-0.000603,-0.080046,-0.092,-0.076807,-0.06419,-0.108666,-0.138198],[0.581674,0.257924,0.033919,0.007835,0.001279,-0.010365,0.00116,-0.00107,-0.082879,-0.099229,-0.080312,-0.070613,-0.113664,-0.149706],[0.5994,0.269889,0.041821,0.011095,0.002107,-0.012381,0.001311,-0.001736,-0.08485,-0.105456,-0.082916,-0.076544,-0.117305,-0.159945],[0.616586,0.281906,0.050038,0.014982,0.003256,-0.014475,0.00142,-0.002623,-0.085924,-0.110453,-0.084537,-0.081772,-0.119442,-0.168549],[0.633249,0.293972,0.058276,0.019412,0.004761,-0.016576,0.001472,-0.003738,-0.086076,-0.114011,-0.085107,-0.086081,-0.119953,-0.175155],[0.649402,0.306082,0.066463,0.024339,0.006656,-0.018677,0.001466,-0.005087,-0.085638,-0.116426,-0.084927,-0.089631,-0.119237,-0.18016],[0.66506,0.318231,0.074836,0.029827,0.009002,-0.020851,0.001406,-0.006698,-0.085177,-0.118389,-0.084542,-0.092903,-0.118044,-0.184578],[0.680237,0.330414,0.083332,0.035843,0.011834,-0.023086,0.001289,-0.00858,-0.084732,-0.119929,-0.083983,-0.095889,-0.116397,-0.188407],[0.694946,0.342626,0.091882,0.04234,0.015173,-0.025364,0.001116,-0.010734,-0.084331,-0.121071,-0.083276,-0.098579,-0.114313,-0.191634],[0.709199,0.354863,0.100416,0.049268,0.019033,-0.027671,0.000885,-0.013158,-0.083994,-0.121846,-0.082441,-0.100964,-0.111812,-0.194254],[0.723009,0.36712,0.108867,0.056568,0.023416,-0.029988,0.000598,-0.015847,-0.083736,-0.122289,-0.081499,-0.103041,-0.108915,-0.196262],[0.736387,0.379393,0.117165,0.064179,0.028313,-0.032301,0.000258,-0.018788,-0.083565,-0.122435,-0.080466,-0.104809,-0.105648,-0.197659],[0.749345,0.391677,0.125242,0.072034,0.033706,-0.03459,-0.000133,-0.021969,-0.083484,-0.122322,-0.079357,-0.106272,-0.102039,-0.198449],[0.761893,0.403966,0.133029,0.080065,0.039567,-0.03684,-0.000572,-0.025373,-0.08349,-0.121989,-0.078184,-0.107434,-0.098118,-0.198638],[0.77404,0.416257,0.140457,0.088203,0.045861,-0.039032,-0.001056,-0.028978,-0.083577,-0.121473,-0.076958,-0.108303,-0.093918,-0.198237],[0.785797,0.428544,0.147458,0.096377,0.052544,-0.041149,-0.00158,-0.032764,-0.083732,-0.12081,-0.075686,-0.10889,-0.089476,-0.19726],[0.797173,0.440823,0.153962,0.104514,0.059565,-0.043175,-0.00214,-0.036705,-0.083943,-0.120033,-0.074375,-0.109205,-0.084829,-0.195724],[0.808176,0.45309,0.159902,0.112543,0.066871,-0.045091,-0.002732,-0.040775,-0.084192,-0.119173,-0.073028,-0.109263,-0.080015,-0.193646],[0.818814,0.465339,0.165209,0.120391,0.074399,-0.04688,-0.003353,-0.044946,-0.08446,-0.118257,-0.071648,-0.109076,-0.075076,-0.191049],[0.829096,0.477566,0.169813,0.127986,0.082088,-0.048525,-0.003998,-0.04919,-0.084726,-0.11731,-0.070238,-0.10866,-0.070051,-0.187958],[0.839029,0.489766,0.173646,0.135257,0.08987,-0.050012,-0.004663,-0.053477,-0.084971,-0.11635,-0.068798,-0.10803,-0.064982,-0.1844],[0.84862,0.501934,0.176639,0.142132,0.097677,-0.051333,-0.005344,-0.057775,-0.085172,-0.115392,-0.067328,-0.107201,-0.059908,-0.180403],[0.857875,0.514066,0.178724,0.148539,0.105439,-0.052489,-0.006036,-0.062055,-0.08531,-0.114448,-0.065827,-0.106188,-0.054869,-0.175999],[0.866801,0.526157,0.179832,0.154408,0.113084,-0.053486,-0.006735,-0.066285,-0.085363,-0.113526,-0.064295,-0.105006,-0.049904,-0.171222],[0.875403,0.538202,0.18,0.159669,0.12054,-0.054334,-0.007435,-0.070431,-0.085313,-0.112627,-0.06273,-0.10367,-0.045048,-0.166105],[0.883687,0.550197,0.18,0.164268,0.127735,-0.055043,-0.008128,-0.074464,-0.085142,-0.111753,-0.06113,-0.102193,-0.040336,-0.160685],[0.891658,0.562137,0.18,0.168193,0.134599,-0.055628,-0.008807,-0.078349,-0.084836,-0.110899,-0.059493,-0.100589,-0.0358,-0.154999],[0.899321,0.574018,0.18,0.171468,0.141066,-0.056103,-0.009461,-0.082056,-0.084379,-0.110058,-0.057816,-0.098869,-0.031471,-0.149086],[0.906681,0.585833,0.18,0.174139,0.147081,-0.056481,-0.010078,-0.085551,-0.083761,-0.109222,-0.056097,-0.097046,-0.027373,-0.142983],[0.913741,0.59758,0.17997,0.176266,0.152598,-0.056775,-0.010647,-0.088803,-0.082974,-0.108379,-0.054332,-0.09513,-0.023528,-0.136731],[0.920505,0.609252,0.178442,0.177898,0.157587,-0.056999,-0.011154,-0.091782,-0.082012,-0.107516,-0.052521,-0.093129,-0.019955,-0.130368],[0.926977,0.620846,0.174691,0.179011,0.162029,-0.057162,-0.011592,-0.094471,-0.080873,-0.106621,-0.050661,-0.091052,-0.016665,-0.123932],[0.933161,0.632357,0.16884,0.179508,0.165913,-0.057277,-0.011959,-0.096862,-0.079558,-0.105677,-0.048752,-0.088908,-0.013665,-0.117462],[0.939058,0.64378,0.161008,0.179258,0.169226,-0.057347,-0.012258,-0.098961,-0.078073,-0.104671,-0.046793,-0.086701,-0.010956,-0.110993],[0.944673,0.65511,0.151318,0.178111,0.171945,-0.057367,-0.012494,-0.10078,-0.076422,-0.103588,-0.044786,-0.084438,-0.008538,-0.104561],[0.950007,0.666342,0.139889,0.175921,0.174037,-0.057321,-0.012676,-0.102332,-0.074613,-0.102415,-0.042729,-0.082123,-0.006408,-0.098199],[0.955063,0.677473,0.126845,0.172556,0.175455,-0.057192,-0.012812,-0.103622,-0.072652,-0.101139,-0.040624,-0.079761,-0.004561,-0.091938],[0.959842,0.688497,0.112305,0.167906,0.176135,-0.056956,-0.012914,-0.104637,-0.070544,-0.099749,-0.03847,-0.077355,-0.002997,-0.085806],[0.964348,0.699409,0.096391,0.161884,0.176004,-0.056592,-0.012992,-0.105354,-0.068291,-0.098235,-0.036266,-0.074907,-0.001715,-0.07983],[0.96858,0.710205,0.079224,0.154434,0.174981,-0.056078,-0.013059,-0.105741,-0.065894,-0.096588,-0.03401,-0.07242,-0.000719,-0.074033],[0.972541,0.720881,0.060925,0.145525,0.172981,-0.055395,-0.013126,-0.105765,-0.06335,-0.0948,-0.031699,-0.069895,-0.000013,-0.068438],[0.976233,0.73143,0.041616,0.135153,0.16992,-0.054526,-0.013197,-0.105393,-0.060658,-0.092866,-0.029332,-0.067333,0.000393,-0.063062],[0.979655,0.74185,0.021417,0.123338,0.165723,-0.053457,-0.013266,-0.104595,-0.057812,-0.090781,-0.026907,-0.064734,0.000493,-0.057924],[0.982809,0.752134,0.00045,0.110119,0.160321,-0.052177,-0.013328,-0.103345,-0.054808,-0.08854,-0.024422,-0.0621,0.00028,-0.053039],[0.985697,0.762279,-0.021164,0.095558,0.153661,-0.05068,-0.013372,-0.101621,-0.051644,-0.086139,-0.021879,-0.059428,-0.000253,-0.04842],[0.988318,0.772279,-0.043304,0.07973,0.145703,-0.048961,-0.01339,-0.099408,-0.048319,-0.083575,-0.01928,-0.05672,-0.001105,-0.044079],[0.990673,0.78213,-0.065849,0.062722,0.136425,-0.04702,-0.013374,-0.096699,-0.044835,-0.080846,-0.01663,-0.053973,-0.002272,-0.040028],[0.992762,0.791828,-0.088677,0.044634,0.125822,-0.044857,-0.013318,-0.09349,-0.0412,-0.07795,-0.013934,-0.051188,-0.003744,-0.036275],[0.994587,0.801367,-0.111668,0.025572,0.113908,-0.042478,-0.013217,-0.089787,-0.037422,-0.074885,-0.011203,-0.048363,-0.005506,-0.032829],[0.996147,0.810742,-0.1347,0.005652,0.100712,-0.039889,-0.013071,-0.0856,-0.033515,-0.071652,-0.008447,-0.045499,-0.007534,-0.029694],[0.997442,0.81995,-0.157651,-0.015008,0.086279,-0.0371,-0.012881,-0.080945,-0.029495,-0.06825,-0.005679,-0.042593,-0.009801,-0.026875],[0.998472,0.828986,-0.180402,-0.036287,0.070671,-0.034119,-0.01265,-0.075844,-0.02538,-0.064682,-0.002913,-0.039647,-0.012276,-0.024373],[0.999239,0.837844,-0.202831,-0.058059,0.053962,-0.03096,-0.012384,-0.070323,-0.021191,-0.060951,-0.000164,-0.036662,-0.014924,-0.022189],[0.999741,0.84652,-0.224816,-0.0802,0.036236,-0.027637,-0.012089,-0.064412,-0.016947,-0.05706,0.002553,-0.033638,-0.017708,-0.02032],[0.999979,0.855009,-0.246236,-0.102581,0.017589,-0.024162,-0.011774,-0.058147,-0.012669,-0.053017,0.005223,-0.030579,-0.020592,-0.018759],[0.999952,0.863307,-0.26697,-0.125075,-0.001877,-0.020551,-0.01145,-0.051565,-0.008377,-0.048828,0.007832,-0.027487,-0.023538,-0.0175],[0.999659,0.871409,-0.286897,-0.147557,-0.02205,-0.016821,-0.011125,-0.044706,-0.00409,-0.044503,0.010368,-0.024367,-0.026512,-0.016531],[0.999094,0.87931,-0.305897,-0.169899,-0.042815,-0.012988,-0.010811,-0.037614,0.000177,-0.040052,0.01282,-0.021222,-0.029478,-0.015839],[0.998253,0.887005,-0.323846,-0.191974,-0.064053,-0.009068,-0.01052,-0.030333,0.004409,-0.035487,0.015178,-0.018059,-0.032404,-0.015406],[0.997132,0.894491,-0.340626,-0.213658,-0.08564,-0.005078,-0.010263,-0.022911,0.008595,-0.03082,0.017435,-0.014884,-0.035261,-0.015214],[0.995726,0.901761,-0.356113,-0.234824,-0.107452,-0.001037,-0.010052,-0.015395,0.012725,-0.026063,0.019587,-0.011702,-0.038021,-0.015241],[0.994031,0.908812,-0.370188,-0.25535,-0.129363,0.003038,-0.009897,-0.007834,0.016791,-0.021231,0.021628,-0.008521,-0.040659,-0.015463],[0.992042,0.915639,-0.382728,-0.27511,-0.151246,0.007131,-0.009811,-0.000279,0.020787,-0.016338,0.023558,-0.005349,-0.043152,-0.015856],[0.989755,0.922237,-0.393613,-0.293981,-0.172973,0.011222,-0.009805,0.007221,0.024707,-0.011398,0.025374,-0.002193,-0.04548,-0.016394],[0.987165,0.928601,-0.402722,-0.31184,-0.194416,0.015294,-0.009889,0.014614,0.028547,-0.006425,0.027078,0.00094,-0.047626,-0.017048],[0.984268,0.934726,-0.409933,-0.328566,-0.215449,0.019331,-0.010073,0.021849,0.032302,-0.001432,0.028671,0.004041,-0.049571,-0.017791],[0.98106,0.940609,-0.415126,-0.344035,-0.235945,0.023313,-0.010369,0.028874,0.035968,0.003567,0.030154,0.007104,-0.051301,-0.018595],[0.977535,0.946244,-0.418178,-0.358127,-0.255778,0.027224,-0.010787,0.035638,0.03954,0.008559,0.031529,0.01012,-0.0528,-0.019432],[0.97369,0.951626,-0.419,-0.370718,-0.274822,0.031046,-0.011336,0.04209,0.043013,0.013532,0.032798,0.013083,-0.054052,-0.020274],[0.969521,0.956751,-0.419,-0.381708,-0.292953,0.034761,-0.012026,0.048178,0.046379,0.018474,0.033964,0.015986,-0.055043,-0.021094],[0.965022,0.961614,-0.419,-0.391073,-0.31005,0.038352,-0.012866,0.053851,0.04963,0.023374,0.035028,0.018823,-0.055755,-0.021864],[0.960189,0.966211,-0.418639,-0.398874,-0.325999,0.041802,-0.013862,0.059058,0.052756,0.02822,0.035991,0.021589,-0.056168,-0.022558],[0.955017,0.970536,-0.416666,-0.405186,-0.340706,0.045093,-0.015009,0.063767,0.055745,0.033004,0.036853,0.024278,-0.056264,-0.023151],[0.949503,0.974585,-0.413055,-0.410058,-0.354094,0.048208,-0.016295,0.067964,0.058584,0.037714,0.037614,0.026885,-0.056019,-0.023619],[0.943642,0.978354,-0.407892,-0.413515,-0.366107,0.05113,-0.017701,0.071655,0.061259,0.04234,0.038273,0.029406,-0.055413,-0.023938],[0.937429,0.981837,-0.401266,-0.415569,-0.376707,0.053842,-0.019205,0.074858,0.063756,0.046872,0.03883,0.031837,-0.054424,-0.024083],[0.93086,0.98503,-0.393264,-0.416227,-0.385869,0.056326,-0.020781,0.077601,0.06606,0.0513,0.039284,0.034174,-0.053031,-0.024033],[0.92393,0.987928,-0.383975,-0.415497,-0.39358,0.058566,-0.022403,0.079917,0.068159,0.055613,0.039636,0.036415,-0.051216,-0.023765],[0.916635,0.990527,-0.373486,-0.413388,-0.399835,0.060554,-0.024044,0.081844,0.070042,0.0598,0.039885,0.038555,-0.048964,-0.023258],[0.908971,0.992822,-0.361886,-0.409917,-0.404636,0.062289,-0.025672,0.083422,0.0717,0.063851,0.040035,0.040594,-0.046263,-0.022491],[0.900933,0.994808,-0.349262,-0.40511,-0.407989,0.063769,-0.027247,0.084685,0.073125,0.067754,0.040089,0.042527,-0.043105,-0.021445],[0.892516,0.99648,-0.335702,-0.398998,-0.409906,0.064988,-0.028728,0.085652,0.074315,0.071498,0.04005,0.044355,-0.039489,-0.0201],[0.883716,0.997834,-0.321295,-0.391623,-0.410402,0.065937,-0.030071,0.086328,0.075269,0.075072,0.039924,0.046074,-0.035417,-0.018438],[0.874529,0.998865,-0.306128,-0.383033,-0.409498,0.066607,-0.031235,0.086706,0.07599,0.078465,0.039719,0.047684,-0.030898,-0.016442],[0.86495,0.999568,-0.290289,-0.373286,-0.407219,0.066989,-0.032183,0.086775,0.076483,0.081667,0.039444,0.049185,-0.025948,-0.014098],[0.854975,0.999939,-0.273866,-0.362443,-0.403593,0.067076,-0.032883,0.08652,0.076759,0.08467,0.039108,0.050575,-0.020587,-0.011392],[0.844599,0.999852,-0.256947,-0.350573,-0.398657,0.066863,-0.033305,0.085926,0.076829,0.087464,0.038725,0.051856,-0.01484,-0.008313],[0.833818,0.998205,-0.23962,-0.33775,-0.39245,0.066347,-0.033428,0.084979,0.076708,0.090043,0.038307,0.053029,-0.008739,-0.004853],[0.822628,0.994788,-0.221973,-0.324052,-0.385018,0.065529,-0.033233,0.083666,0.076412,0.092402,0.037868,0.054095,-0.002318,-0.001004],[0.811023,0.989665,-0.204094,-0.309559,-0.376414,0.064413,-0.032709,0.081979,0.07596,0.094537,0.037424,0.055058,0.004384,0.003236],[0.798999,0.982904,-0.18607,-0.294354,-0.366693,0.063003,-0.031849,0.079913,0.075371,0.096446,0.036989,0.05592,0.011326,0.007867],[0.786553,0.974569,-0.16799,-0.278523,-0.355918,0.061309,-0.030651,0.077469,0.074663,0.09813,0.036581,0.056686,0.018468,0.012886],[0.773679,0.964726,-0.149942,-0.262153,-0.344154,0.059342,-0.029115,0.074649,0.073856,0.09959,0.036212,0.057361,0.025765,0.018286],[0.760373,0.95344,-0.132014,-0.245333,-0.331474,0.057115,-0.02725,0.071464,0.072969,0.100832,0.035899,0.057952,0.033175,0.024057],[0.74663,0.940778,-0.114293,-0.22815,-0.31795,0.054643,-0.025063,0.067925,0.072018,0.101861,0.035653,0.058464,0.040657,0.030186],[0.732447,0.926805,-0.096867,-0.210694,-0.303661,0.051944,-0.022569,0.064051,0.07102,0.102685,0.035488,0.058906,0.048173,0.036656],[0.717818,0.911586,-0.079825,-0.193056,-0.288688,0.049035,-0.019784,0.059862,0.069988,0.103315,0.035414,0.059286,0.055684,0.043447],[0.70274,0.895187,-0.063254,-0.175324,-0.273113,0.045936,-0.016726,0.055382,0.068937,0.103759,0.03544,0.059614,0.063156,0.050537],[0.687207,0.877674,-0.047243,-0.157589,-0.257022,0.042669,-0.013416,0.050639,0.067876,0.104032,0.035573,0.059899,0.070557,0.057901],[0.671215,0.859112,-0.031879,-0.139939,-0.2405,0.039256,-0.009877,0.045663,0.066815,0.104146,0.035819,0.06015,0.07786,0.065511],[0.654761,0.839567,-0.01725,-0.122465,-0.223636,0.035718,-0.006135,0.040488,0.065761,0.104115,0.036182,0.060379,0.085039,0.073339],[0.637838,0.819105,-0.003444,-0.105256,-0.206518,0.032079,-0.002214,0.035148,0.064722,0.103952,0.036664,0.060595,0.09207,0.081353],[0.620444,0.797791,0.009451,-0.088401,-0.189236,0.028364,0.001857,0.02968,0.063703,0.103673,0.037266,0.06081,0.098935,0.089521],[0.602573,0.775691,0.021346,-0.071989,-0.171877,0.024595,0.006051,0.024122,0.062707,0.103291,0.037987,0.061033,0.105614,0.097813],[0.584221,0.75287,0.032155,-0.056108,-0.154533,0.020798,0.010337,0.018514,0.06174,0.10282,0.038825,0.061275,0.112093,0.106194],[0.565383,0.729395,0.041789,-0.040848,-0.137293,0.016996,0.014686,0.012896,0.060806,0.102274,0.039777,0.061546,0.118358,0.114632],[0.546056,0.70533,0.05016,-0.026297,-0.120248,0.013215,0.019068,0.00731,0.059907,0.101665,0.04084,0.061853,0.124396,0.123094],[0.526234,0.680742,0.05718,-0.012543,-0.103485,0.009479,0.023451,0.001798,0.059048,0.101007,0.042008,0.062207,0.130194,0.13155],[0.505913,0.655695,0.062762,0.000326,-0.087097,0.005813,0.027804,-0.003598,0.058233,0.100311,0.043276,0.062614,0.135743,0.139968],[0.485089,0.630256,0.066816,0.012221,-0.07117,0.002242,0.032097,-0.008835,0.057468,0.099587,0.044639,0.063083,0.141029,0.148318],[0.463757,0.60449,0.069257,0.023054,-0.055796,-0.001209,0.036296,-0.013869,0.056758,0.098847,0.046092,0.063619,0.146043,0.156571],[0.441913,0.578463,0.069991,0.032733,-0.041057,-0.004516,0.040365,-0.018656,0.056104,0.098086,0.047621,0.064218,0.150751,0.164679],[0.419552,0.552241,0.069673,0.041002,-0.026932,-0.007619,0.044082,-0.02305,0.055276,0.096898,0.04901,0.064609,0.154475,0.171874],[0.39667,0.525888,0.068926,0.047665,-0.013659,-0.010436,0.047282,-0.026906,0.054196,0.095135,0.050145,0.064671,0.15687,0.177717],[0.373262,0.499471,0.067781,0.052695,-0.001532,-0.012902,0.049899,-0.030138,0.052906,0.09286,0.051009,0.06442,0.157928,0.18213],[0.349324,0.473056,0.066268,0.056158,0.009222,-0.014965,0.051892,-0.032695,0.051442,0.090135,0.051591,0.063868,0.157658,0.18506],[0.324884,0.446707,0.06442,0.05818,0.01845,-0.016595,0.05324,-0.034544,0.04984,0.087019,0.051878,0.063027,0.156086,0.186474],[0.300158,0.420492,0.062266,0.058924,0.026069,-0.017784,0.053944,-0.03567,0.048124,0.083565,0.051858,0.061907,0.153255,0.186363],[0.275412,0.394474,0.059839,0.058571,0.032065,-0.018543,0.054019,-0.036071,0.04631,0.079825,0.051518,0.060515,0.149225,0.184735],[0.250895,0.36872,0.05717,0.057304,0.036484,-0.018887,0.053492,-0.035771,0.044407,0.075845,0.050849,0.058857,0.144073,0.181622],[0.226831,0.343295,0.053988,0.055295,0.039421,-0.018835,0.052403,-0.034813,0.042419,0.071668,0.049842,0.056941,0.137893,0.177076],[0.203426,0.318266,0.049846,0.052682,0.041006,-0.018412,0.050798,-0.033264,0.040344,0.067335,0.048494,0.054774,0.130798,0.171168],[0.180861,0.293697,0.045006,0.049563,0.041397,-0.017655,0.04873,-0.031205,0.038177,0.062881,0.046805,0.052364,0.122915,0.163992],[0.1593,0.269654,0.039736,0.04602,0.040758,-0.016608,0.046255,-0.028735,0.035914,0.058342,0.044783,0.049722,0.114382,0.155658],[0.138883,0.246204,0.034282,0.042133,0.03926,-0.015322,0.043433,-0.025961,0.033549,0.053748,0.042441,0.046862,0.105344,0.146295],[0.119728,0.223411,0.028865,0.037986,0.037063,-0.013856,0.040326,-0.022995,0.031083,0.04913,0.039799,0.043799,0.095951,0.136048],[0.101935,0.201341,0.02367,0.033674,0.034323,-0.012273,0.036997,-0.019948,0.02852,0.044515,0.036888,0.040555,0.086354,0.125077],[0.085579,0.18006,0.018852,0.0293,0.031184,-0.010633,0.03351,-0.016925,0.02587,0.039932,0.033744,0.037155,0.076699,0.113555],[0.070717,0.159633,0.014526,0.024972,0.027779,-0.008996,0.029929,-0.014021,0.023151,0.03541,0.030414,0.033628,0.067131,0.101666],[0.057383,0.140126,0.010773,0.020795,0.024233,-0.007419,0.026318,-0.011318,0.020389,0.030979,0.026955,0.030012,0.057789,0.089601],[0.04559,0.121605,0.007633,0.01687,0.020661,-0.005947,0.022741,-0.008879,0.017619,0.026674,0.023428,0.026348,0.048808,0.077561],[0.035329,0.104135,0.005114,0.013282,0.017169,-0.004618,0.019256,-0.006749,0.014885,0.022533,0.019905,0.022685,0.040314,0.065751],[0.026571,0.087782,0.003192,0.010101,0.013852,-0.00346,0.015922,-0.004951,0.012237,0.018597,0.016462,0.019079,0.032428,0.054376],[0.019265,0.072612,0.001812,0.007373,0.010792,-0.002486,0.012794,-0.00349,0.00973,0.014914,0.013179,0.015592,0.025259,0.04364],[0.01334,0.05869,0.0009,0.005122,0.00806,-0.001702,0.00992,-0.002346,0.007423,0.011533,0.010134,0.01229,0.018904,0.033741],[0.008702,0.046081,0.000362,0.003346,0.005706,-0.001098,0.007346,-0.001489,0.005371,0.008505,0.007403,0.009242,0.013441,0.024861],[0.005237,0.034852,0.000098,0.002017,0.003764,-0.000656,0.00511,-0.000876,0.003622,0.00588,0.00505,0.00652,0.008921,0.017166],[0.002808,0.025068,0.000008,0.001089,0.002247,-0.000354,0.003247,-0.000464,0.002211,0.003702,0.003126,0.004194,0.005369,0.010794],[0.001259,0.016795,0,0.000498,0.001149,-0.000163,0.001785,-0.000209,0.001155,0.002009,0.001661,0.002327,0.002771,0.00585],[0.000411,0.010098,0,0.000169,0.000442,-0.000056,0.000746,-0.00007,0.000454,0.000825,0.000666,0.000979,0.001077,0.002401],[0.000065,0.005043,0,0.000027,0.00008,-0.000009,0.000149,-0.000011,0.000084,0.000161,0.000126,0.000196,0.000198,0.000469],[0,0.001695,0,0,0,0,0,0,0,0,0,0,0,0],[0,0.00012,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0]]
var flight_quill:=.0
var flight_wrist:=.0
var flight_curl:=.0
var flight_locks:=.0
var flight_train:=.0
var flight_dock:=.0
var flight_tip:=.0

func _flight_sample(t:float)->PackedFloat32Array:
	var f:=clampf(t*FLIGHT_HZ,0.,float(FLIGHT_KEYS.size()-1))
	var k:=mini(floori(f),FLIGHT_KEYS.size()-2)
	var a:Array=FLIGHT_KEYS[k]
	var b:Array=FLIGHT_KEYS[k+1]
	var vals:=PackedFloat32Array()
	for i in range(a.size()):
		vals.append(lerpf(float(a[i]),float(b[i]),f-k))
	return vals

func _ascend(t: float) -> void:
	step=_drive((t-.045)/.208)*(1.-_drive((t-1.604)/.275))
	if t>=.046 and t<1.858:
		if t<.100 or t>=1.776:pose="brace"
		elif t<.157 or t>=1.693:pose="bend"
		elif t<.248 or t>=1.594:pose="settle"
		elif t<.331 or t>=1.485:pose="ascent"
		else:pose="apex"
	var z:=_flight_sample(t)
	lift=z[0]
	var push:=_window(t,.024,.107,.135,.224)
	var fan:=_drive((t-.244)/.198)*(1.-_drive((t-1.39)/.212))
	var wing_press:=_window(t,.187,.263,.327,.461)
	var brake:=_window(t,1.329,1.473,1.519,1.635)
	# Maximum forward reach follows the vertical turning point. The boot
	# contact follows the same X curve as the body through both cel changes.
	belly.x+=(98.*step+120.*z[1])*(.67 if party else 1.)
	var foot:=smoothstep(.247,.474,t)*(1.-smoothstep(1.365,1.594,t))
	support_x=belly.x+lerpf(8.,-74.,foot)*size_k
	_plant()
	lean=.046*push-.028*fan+z[5]
	neck=.077*push-.048*fan+z[6]
	fire=_window(t,.311,.469,1.266,1.548)
	wing_angle=.092+.414*fan-.574*wing_press+.148*brake+z[2]
	length_k=.416+.214*fan
	arm_open=-.046*fan+.51*_window(t,.305,.33,.34,.462)+.48*_window(t,1.32,1.463,1.47,1.55)+z[7]
	feathers=-.24*wing_press+.10*brake+.48*(z[3]-z[2])
	cloth_drag=.052*_window(t,.188,.364,.417,.61)-.045*_window(t,1.36,1.538,1.606,1.733)+z[10]
	flight_wrist=z[3]-z[2]
	flight_quill=z[4]-z[3]
	flight_curl=z[8]-z[10]
	flight_locks=z[9]-z[8]
	flight_train=z[11]-z[10]
	flight_dock=z[12]
	flight_tip=z[13]

# Void Form: leave the chair on its original transform, lift into the open
# drawing, roll the outside wrist, press the palm and return as stardust.
# The chair and the torso both retain their measured bind-space scale.
func _invoke(t:float)->void:
	_edict_roll=smoothstep(.638,.808,t)
	_edict_press=smoothstep(.746,.974,t)-.154*smoothstep(1.004,1.247,t)
	_edict_high=_window(t,.061,.281,1.256,1.723)
	_edict_cut=_window(t,.81,1.298,1.321,1.776)
	var brace:=_window(t,.0,.106,.13,.267)
	var wake:=_window(t,.148,.54,.712,1.009)
	var draw:=_window(t,.349,.707,.751,1.115)
	var fall:=smoothstep(.856,1.359,t)
	var glide:=smoothstep(.174,1.052,t)
	# The shoulders lead the lift. The head and the trailing folds stop
	# at different times so the apex never looks like a still frame.
	var rise:=smoothstep(.116,.794,t)
	lift=rise-.163*fall
	step=smoothstep(.089,.31,t)
	if t<.088 or t>=1.304:
		step=.0
		lift=.0
		return
	if t<.154:pose="brace"
	elif t<.213:pose="bend"
	elif t<.284:pose="settle"
	elif t<.367:pose="ascent"
	else:pose="apex"
	var split:=.69 if party else 1.
	belly.x=-8.+split*(49.*smoothstep(.082,.308,t)+184.*glide+12.*_edict_press)
	belly.y=-477.515+10.*brace-405.*rise+68.*fall
	support_x=belly.x-54.*step
	lean=.058*brace-.053*wake+.108*_edict_press
	neck=.044*brace-.075*draw+.162*_edict_press
	arm_open=.19*(1.-wake)
	feathers=.0
	cloth_drag=.067*_window(t,.11,.389,.49,.859)-.085*draw+.036*_edict_press
	flight_curl=.041*wake-.139*_window(t,.457,.852,.946,1.19)
	flight_locks=.043*draw+.114*fall
	flight_train=-.119*_window(t,.315,.735,.816,1.16)
	flight_dock=.131*rise-.22*fall
	flight_tip=.52*_window(t,.204,.703,.78,1.29)-.27*fall

func _edict_seated(t:float)->void:
	var wait:=_window(t,.0,.081,.108,.218)
	var land:=_window(t,1.286,1.39,1.552,1.932)
	var ease:=smoothstep(1.547,1.964,t)
	lean+=.046*wait+.067*land+.004*sin(2.25*clock)*ease
	neck+=.058*wait+.129*land+.008*sin(2.25*clock-.7)*ease
	shoulder_shift-=.251*land
	elbow_shift-=.311*land
	hand_shift+=.235*land
	hem_shift+=.26*_window(t,1.282,1.39,1.575,1.921)
	belly.y+=6.*wait-1.85*sin(clock*2.25)*ease
	wing_angle+=.024*sin(clock*2.25-.48)*ease
	glint=_window(t,1.386,1.567,1.677,1.941)

func _edict_point(p:Vector2,wind:float,silk:float)->Vector2:
	var q:=p
	var face:=(1.-smoothstep(-162.,-121.,p.y))*(1.-smoothstep(77.,149.,absf(p.x+44.)))
	var skull:=Vector2(-27.,-132.)
	q=skull+(q-skull).rotated(neck*face)
	var draw:=_window(age,.372,.682,.731,.91)
	var opening:=1.-smoothstep(.364,.553,age)
	var follow_arm:=smoothstep(.82,1.019,age)
	if p.x>20.:
		# Shoulder, elbow and carpal joint. The proximal sleeve only
		# follows the upper arm. Its free end falls behind the forearm.
		var upper_arm:=Vector2(34.,-86.)
		var elbow:=Vector2(93.,-89.)
		var joint:=Vector2(150.,-132.)
		var down:=.43*_edict_press-.16*draw+.243*opening
		var bend:=.403*follow_arm-.194*draw+.143*opening
		# Below the elbow the sleeve hangs under gravity. Transmit the
		# displacement, not a rotation across the narrow gap at the waist.
		var contact:=smoothstep(29.,96.,p.x)
		var loose:=smoothstep(-94.,20.,p.y)
		var proximal:=contact*(1.-loose)
		var distal:=smoothstep(91.,138.,p.x)*(1.-smoothstep(-106.,-24.,p.y))
		var palm:=smoothstep(145.,163.,p.x)*(1.-smoothstep(-114.,-80.,p.y))
		var tip:=q-joint
		tip.y*=1.-.84*smoothstep(.0,.533,_edict_roll)
		var roll:=.21*draw+.135*_edict_roll
		q=q.lerp(joint+tip.rotated(roll),palm)
		q=elbow+(q-elbow).rotated(bend*distal)
		q=upper_arm+(q-upper_arm).rotated(down*proximal)
		var train:=loose*smoothstep(58.,135.,p.x)*(1.-smoothstep(86.,261.,p.y))
		q.y+=train*down*84.
		q.x-=train*down*17.
	else:
		var origin:=Vector2(-76.,-96.)
		var extend:=smoothstep(93.,204.,-p.x)*(1.-smoothstep(-82.,139.,p.y))
		var turn:=.212*draw-.209*opening-.126*_edict_press
		q=origin+(q-origin).rotated(extend*turn)
		var locks:=smoothstep(92.,277.,-p.x)*smoothstep(-107.,74.,p.y)*(1.-smoothstep(161.,337.,p.y))
		q=q.rotated((wind+flight_locks*.51)*locks)
	var hem:=smoothstep(101.,467.,p.y)*smoothstep(83.,269.,absf(p.x))
	var ends:=silk+flight_train*smoothstep(94.,356.,p.y)
	return q.rotated(lean*(1.-smoothstep(-49.,208.,p.y))+ends*hem)

func _sync_edict()->void:
	if pose=="apex":
		var hinge:=_edict_point(Vector2(150.,-132.),.0,.0)
		var palm_angle:=-.283+.351*_edict_press
		var section:=lerpf(.12,1.,smoothstep(.453,.968,_edict_roll))
		_edict_wrist=Transform2D(palm_angle,Vector2(1.,section)*size_k*.907,.0,belly+hinge*size_k)
	material.set_shader_parameter("edict",Vector4(age,_edict_cut,_edict_roll,_edict_high))
	if is_instance_valid(_edict_node):
		_edict_node.visible=_edict_tier>0 and age>.897 and age<1.925
		if _edict_node.visible:_edict_material.set_shader_parameter("time_cast",age)

func _end_edict()->void:
	if not _edict:return
	_edict=false
	_edict_high=.0
	_edict_cut=.0
	_edict_press=.0
	_edict_roll=.0
	if is_instance_valid(material):material.set_shader_parameter("edict",Vector4.ZERO)
	if is_instance_valid(_edict_node):_edict_node.hide()

# Bind-space samples from the original airborne and seated drawings.
# The same particle has a location on each silhouette; it is never
# respawned in a random screen rectangle or integrated using frame count.
const EDICT_SAMPLES := [582006,780524,326263,766227,819127,566121,803806,774463,821864,647029,700054,862456,286385,101852,762903,303419,392873,225836,409345,121372,762777,607150,839923,508310,721437,795133,630120,504986,639817,447049,324802,890648,192456,680846,283060,821427,429703,502249,790221,321352,386501,540977,838336,779374,207191,720287,209365,222949,797870,698904,756404,177722,628533,745557,750343,562797,524069,851483,558599,364680,503399,614236,377115,510484,495163,711614,745431,206041,338386,637206,239420,727810,358619,665087,463520,765077,925178,616536,589092,384200,393586,568859,733872,881976,280886,873303,769551,458609,781986,793545,786897,236096,236809,715376,731260,79319,564660,455285,353707,912031,223662,276688,826776,808717,247656,553687,55912,444312,796720,577095,196218,318740,20945,260803,675497,749756,313829,697754,825188,265715,878651,180459,427403,292446,498925,877064,803368,432315,551513,363968,265002,761316,841073,481579,497337,269913,340560,708290,301832,773750,484190,518720,763490,281473,855681,742107,651940,212689,606000,489102,295184,785436,785310,527830,440988,737196,450373,377702,556425,387962,612062,313116,415843,723611,406733,189845,255305,764640,480866,899597,806106,284211,685757,343298,483040,792959,129608,460196,258629,521457,532304,366142,557886,859005,543277,403846,324089,723025,597764,290272,439526,402259,726349,122522,598477,229724,771013,626796,695143,827489,674784,410932,728523,454135,732410,412082,441700,901184,784160,728960,923004,616973,622471,611624,154165,244332,401109,351533,833550,327413,634594,465108,843247,824038,836161,148104,482729,381589,849309,708727,718113,635032,659026,777074,352995,268452,306031,511634,359056,624059,932390,838773,703816,668411,87555,106051,866654,656852,310505,73258,814341,545452,533892,446612,217600,830100,563947,335649,738783,736046,341710,95791,473343,822577,641680,195068,505573,369466,632294,670586,241008,148816,571033,459046,884276,799607,909857,395047,664650,331175,262391,748169,170636,136819,699617,243182,257916,270626,528980,375965,428553,257479,318028,162401,800044,801194,844834,709877,399648,563510,234946,380439,422492,1006086,465694,796283,385350,494013,396197,692532,628970,660176,275975,537216,425229,329001,295770,606713,550363,833861,388675,439837,486490,394736,433465,657564,833424,676647,113136,865067,791809,811017,374377,661763,810891,629683,529693,215426,820714,329587,846571,861743,743694,39441,863917,771139,775613,625209,332325,677084,588654,819253,617686,669999,398498,603389,538803,114286,598915,756842,713202,667261,367292,575944,732721,225123,680408,230035,703379,702229,639506,475517,183783,555275,804518,213839,610912,414256,336086,468432,844397,457459,434926,775924,238270,716963,167312,662350,645879,153015,417580,747019,811604,737322,391412,813191,522919,447762,487952,787610,620297,194756,311655,254155,306743,531154,279299,368879,375527,278149,740957,569572,853070,536066,31205,683146,844708,469893,451961,467282,674910,415406,470606,798457,210515,585330,672173,456872,348796,816515,689081,668849,850770,869979,779248,222512,832274,780836,655264,319178,359769,471756,346622,249243,452673,424079,644417,476667,839486,523632,204453,722898,681559,692843,704966,686470,627383,619147,345472,586918,357906,218751,980504,507160,943674,271063,584180,253718,753080,371053,490252,654114,271776,423642,305593,716526,287535,845984,633444,808280,247069,889187,182633,712051,427840,99989,580856,298508,334499,438376,362380,406020,81493,500075,739496,874890,573770,673323,872153,187982,146953,372203,643267,604539,789071,649329,416993,579269,175548,595153,856394,640967,809430,546602,542127,768401,419168,650790,710464,580419,638356,957971,835011,337236,135669,938763,161251,687620,693993,590242,310942,707140,88705,245482,198955,289122,663937,293596,231185,201129,755254,398935,185245,896710,572183,913181,516546,646591,757992,691382,263541,751930,689207,445899,751493,773313,407170,515833,449223,760166,297358,302269,462370,202279,652653,178872,463958,945537,641093,621885,492863,684296,815803,678234,174398,697443,252568,651503,322939,250394,528543,828950,687931,725199,207777,410495,897423,273238,744845,548189,199542,354145,346933,663500,785747,857544,434615,591392,603826,599627,379289,593566,596303,609450,615823,188695,804956,538366,886450,190156,436076,601215,300682,480429,169486]
const EDICT_MOTES := """
shader_type canvas_item;
render_mode blend_add,unshaded;
uniform float time_cast=0.;
uniform float tier=1.;
varying vec2 ray;
varying vec4 light;
varying float flare;
void vertex(){
    vec2 start=VERTEX;
    vec2 end=vec2(-8.,-477.515)+.788*(vec2(-212.5,-336.979)+COLOR.rg*vec2(542.188,744.792));
    float n=fract(COLOR.a*92.71+COLOR.g*33.936);
    float seed=fract(COLOR.r*87.12+COLOR.a*52.735);
    float w=fract(COLOR.b*53.83+COLOR.r*8.141);
    float t=time_cast;
    float h=smoothstep(-1020.,-390.,start.y);
    float born=.942+.084*seed+.116*(1.-h);
    float duration=.586+.115*w+.086*n;
    float u=clamp((t-born)/duration,0.,1.);
    float p=smoothstep(.0,1.,u);
    float arch=sin(3.14159265*p);
    float angle=6.283185*(n*.54+u*.72)+w*.43;
    float grouping=seed>.5?1.:-1.;
    float depth=sin(angle)*grouping;
    float radius=(138.+177.*w)*arch;
    vec2 mid=mix(start,end,p);
    mid.x+=grouping*radius*cos(angle)+(n-.5)*82.*arch;
    mid.y+=arch*(-109.-102.*n+depth*93.)+(w-.5)*92.*arch;
    float a=smoothstep(.0,.21,u)*(1.-smoothstep(.59,1.,u));
    float gleam=pow(.5+.5*cos(w*56.+u*9.41),5.);
    float jewel=smoothstep(.91,1.,n);
    flare=jewel*(.42+.58*gleam);
    float size=(5.3+9.5*w+3.2*gleam+47.*flare)*(1.+.26*depth);
    vec3 tint=mix(vec3(.52,.37,1.),vec3(.58,.85,1.),seed);
    tint=mix(tint,vec3(1.,.80,.43),smoothstep(.853,.995,w));
    tint=mix(tint,vec3(1.),.32*COLOR.b+.26*flare);
    a*=.34+.44*COLOR.b+.23*gleam+.21*depth;
    if(seed>tier)a=0.;
    ray=UV;
    light=vec4(tint,a);
    VERTEX=mid+UV*(a>.002?size:0.);
}
void fragment(){
    vec2 q=abs(ray);
    float r=length(q);
    float core=exp(-31.*r*r);
    float haze=exp(-4.26*r)*(1.-smoothstep(.62,.96,r));
    float cross0=exp(-min(q.x,q.y)*73.)*pow(max(0.,1.-r),2.);
    float spark=1.-smoothstep(.028,.134,q.x+q.y);
    float lit=mix(.75*core+.68*haze,.51*haze+1.43*cross0+spark,flare);
    COLOR=vec4(mix(light.rgb,vec3(1.),.62*core),clamp(light.a*lit,.0,1.));
}
"""
func _prime_edict()->void:
	if _edict_tier<1:return
	if not is_instance_valid(_edict_node):
		var shader:=Shader.new()
		shader.code=EDICT_MOTES
		_edict_material=ShaderMaterial.new()
		_edict_material.shader=shader
		_edict_node=Node2D.new()
		_edict_node.name="AstraReturningStars"
		_edict_node.material=_edict_material
		_edict_node.hide()
		add_child(_edict_node)
		_edict_node.draw.connect(_draw_returning_stars)
	_edict_material.set_shader_parameter("tier",1. if _edict_tier>1 else .53)

func _draw_returning_stars()->void:
	if not _edict or not is_instance_valid(_edict_node):return
	var points:=PackedVector2Array()
	var tex:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var corners:=[Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]
	var hip:=Vector2(146. if party else 230.,-861.)
	for i in EDICT_SAMPLES.size():
		var first:=points.size()
		var a:int=EDICT_SAMPLES[i]
		var b:int=FALL_SAMPLES.seat[i]
		var uv:=Vector2(a&1023,(a>>10)&1023)*.0009765625
		var p:=_horn_joint("apex",Vector2(-447.2705,-295.2854)+uv*Vector2(687.9653,852.9777))
		var origin:=hip+_edict_point(p,-.022,.0)*fit_ratio
		var label:=Color(float(b&1023)/1024.,float((b>>10)&1023)/1024.,float(b>>20)/255.,float((i*83)%251)/250.)
		for c:Vector2 in corners:
			points.append(origin)
			tex.append(c)
			colors.append(label)
		indices.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))
	RenderingServer.canvas_item_add_triangle_array(_edict_node.get_canvas_item(),indices,points,colors,tex)

# Precompute UVs and topology once per model, retaining separate pivots
# for the cuff, wrist, folded torso and membrane attachment.
func _mesh(id: String,n: int,m: int) -> void:
	var box: Array=PARTS[id]
	var uv:=PackedVector2Array()
	var bind_points:=PackedVector2Array()
	var ix:=PackedInt32Array()
	var extent:=Vector2(box[6],box[7])
	var corner:=Vector2(box[4],box[5])
	var dims:=Vector2(box[2],box[3])
	for j in range(m+1):
		for i in range(n+1):
			var f:=Vector2(float(i)/n,float(j)/m)
			bind_points.append(_horn_joint(id,corner+extent*f))
			uv.append((Vector2(box[0],box[1])+dims*f)/ATLAS.get_size())
			if j<m and i<n:
				var k:=j*(n+1)+i
				ix.append_array(PackedInt32Array([k,k+1,k+n+2,k,k+n+2,k+n+1]))
	meshes[id]=[bind_points,uv,ix]

func _submit(id: String,points: PackedVector2Array,c: Color) -> void:
	var geo:Array=meshes[id]
	if ash_sampling:_grain_mesh(id,points)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),geo[2],points,PackedColorArray([c]),geo[1],PackedInt32Array(),PackedFloat32Array(),ATLAS.get_rid())

func _part(id: String,basis: Transform2D,tint: Color=Color.WHITE) -> void:
	if ash_sampling:_grain_rigid(id,basis)
	var b:Array=PARTS[id]
	draw_set_transform_matrix(basis)
	draw_texture_rect_region(ATLAS,Rect2(b[4],b[5],b[6],b[7]),Rect2(b[0],b[1],b[2],b[3]),tint,false,true)
	draw_set_transform(Vector2.ZERO)

func _glow(p: Vector2,axes: Vector2,c: Color,a: float) -> void:
	if a<.005:return
	draw_texture_rect(halo,Rect2(p-axes,axes*2.),false,Color(c,clampf(a,.0,1.)))

# A spline in the Blender seat's coordinates. Under the elbow the root
# follows the belt. Above the rail the same guide as the rigid prop is
# used, with all lateral sway delayed until the spine clears the side.
var tail_path:=PackedVector2Array()
func _tail() -> void:
	var rest:PackedVector2Array=meshes.tail[0]
	var out:=PackedVector2Array()
	var joints:=PackedVector2Array()
	var normals:=PackedVector2Array()
	var seat_xf:=_chair_xf()
	var hip:=belly+Vector2(-53.,30.)*size_k
	var first:=seat_xf*Vector2(TAIL_GUIDE[0][0],TAIL_GUIDE[0][1])
	var depart:=smoothstep(.04,.948,step)
	var prev_fly:=Vector2.ZERO
	var trail:=Vector2.ZERO
	for j in range(97):
		var t:=j/96.
		var row:Array=TAIL_GUIDE[j]
		var q:=Vector2(row[0],row[1])
		# The largest possible displacement is less than the measured
		# margin stored at this station, even on an empowered card.
		var beat:=clock*1.985-4.1*t
		q+=Vector2(.63*sin(beat)-.20,.50*cos(beat+.6))*float(row[4])
		var base:=seat_xf*q+(hip-first)*(1.-smoothstep(.0,.136,t))
		if idle_scene=="rest_site":
			# Drape over the log and let the tip curl up with a delayed sway.
			var tip:=Vector2(-72.+18.*sin(clock*1.42-1.9),159.+13.*cos(clock*1.64-2.3))
			base=hip+Vector2.ZERO.bezier_interpolate(Vector2(-207.,-7.),Vector2(-267.,224.),tip,t)
		# On standing the tail follows through in front of the receding
		# chair. Keep the full tail attached during the change of cel.
		var fly:=Vector2(-291.*sin(t*2.53),389.*t+43.*t*t)
		fly+=Vector2(27.*sin(clock*2.27-3.9*t),36.*sin(clock*1.75-4.8*t))*t*t
		fly.x+=(.3+.7*lift)*68.*t*t
		fly.y-=48.*smoothstep(.79,1.,t)
		# Use the same physical shortening for every airborne cel. Apply
		# it about the hip after adding follow-through to preserve the root.
		if depart>.0 and (action=="big_bang" or _edict):
			var tilt:=lerpf(flight_dock,flight_tip,smoothstep(.115,.90,t))*smoothstep(.0,.37,t)
			trail+=(fly-prev_fly).rotated(tilt)
			prev_fly=fly
			fly=trail
		joints.append(base.lerp(hip+fly*TAIL_RATIO,depart))
	for j in range(97):
		var d:=joints[mini(j+1,96)]-joints[maxi(0,j-1)]
		normals.append(Vector2(d.y,-d.x).normalized())
	for k in range(rest.size()):
		var j:=96-k%97
		var row:Array=TAIL_GUIDE[j]
		var width:float=float(row[3])*(1.+.19*depart)
		out.append(joints[j]+normals[j]*((rest[k].y-float(row[2]))*width))
	tail_path=joints
	_submit("tail",out,Color(.941,.917,1.))

func _wing(side: float) -> void:
	if _edict and _edict_high>=.999:return
	# The wrist follows the shoulder; the fingers bank about the wrist.
	# Project the two hinges and the membrane camber from 3D.
	var rest:PackedVector2Array=meshes.wing[0]
	var result:=PackedVector2Array()
	var scale_w:=length_k*(.91 if side>0. else 1.)
	if _edict:scale_w*=1.-.996*_edict_high
	var socket:=belly+Vector2(42.*side-24.+31.*lean,-78.)*size_k
	var stroke:=wing_angle+.061*side
	var beat:=action=="big_bang" and step>.0
	if beat:socket+=(Vector2(42.*side-24.,-78.).rotated(lean)-Vector2(42.*side-24.+31.*lean,-78.))*size_k
	var sweep:=.34+.27*side*lean+.41*feathers+.012*sin(clock*2.31)-.18*flight_wrist
	var folded:=1.-smoothstep(.0,.813,step)
	if _void_ink.x>.0 and folded>.0:
		# A quiet seated silhouette. Keep the original wing joints for flight
		# and for the brief recoil on an enemy hit.
		var fold_in:=_void_ink.x*_void_ink.z*folded*(1.-smoothstep(.25,.61,wing_angle))
		scale_w*=1.-.61*fold_in
		sweep+=.36*fold_in
	stroke-=.946*folded
	sweep+=.293*folded
	scale_w*=1.-.286*folded
	var pivot:=Vector3(127.*side,-277.,0.)
	var root_axis:=Basis(Vector3.BACK,side*(.53-.183*stroke))*Basis(Vector3.UP,-side*sweep)
	var elbow_axis:=Basis(Vector3.BACK,-side*(.137+.81*(stroke+flight_wrist)+.143*lift))*Basis(Vector3.UP,-side*(sweep*.75+.18*feathers))
	for p in rest:
		var span:=clampf(-p.x/794.,0.,1.)
		var phalanx:=smoothstep(.106,.49,span)
		var v:=Vector3(-p.x*side,p.y,57.*sin(PI*span)+p.y*.15*feathers)
		var q:Vector3=(root_axis*v).lerp(root_axis*pivot+elbow_axis*(v-pivot),phalanx)
		if beat and span>.48:
			var end_joint:=Vector3(398.*side,-142.,31.)
			var tip_angle:=-side*flight_quill*.96
			var distal:=Basis(Vector3.BACK,tip_angle)*Basis(Vector3.UP,-.24*tip_angle)
			var bend:=elbow_axis*(distal*(v-end_joint)-(v-end_joint))
			q+=bend*smoothstep(.48,.81,span)
		var projection:=1880./(1880.+q.z*scale_w)
		result.append(socket+Vector2(q.x,q.y)*scale_w*projection)
	_submit("wing",result,Color(.976,.959,1.) if side>0. else Color.WHITE)

# Only the open flight cel needs these joints. At the hand and temple
# the bone angles are uniform. Across the overlap they taper gradually
# into the hair mass so neighbouring vertices cannot swap sides.
func _apex_point(p:Vector2, wind:float, silk:float)->Vector2:
	var x:=absf(p.x)
	var face:=(1.-smoothstep(-167.,-112.,p.y))*(1.-smoothstep(128.,228.,x))
	var turn:=1.-smoothstep(-64.,186.,p.y)
	var distal:=smoothstep(83.,209.,x)*smoothstep(-257.,-151.,p.y)
	var arm:=1.-smoothstep(-87.,248.,p.y)
	var locks:=smoothstep(72.,275.,-p.x)*(1.-arm)*(1.-smoothstep(148.,348.,p.y))
	var hem:=.78*smoothstep(97.,471.,p.y)*smoothstep(82.,270.,x)
	var curls:=wind+flight_locks*smoothstep(136.,337.,-p.x)
	var ends:=silk+flight_train*smoothstep(94.,356.,p.y)
	# Limit the last part of the shoulder's closing rotation while the
	# full-length arms are on screen. Value and speed are continuous.
	var excess:=maxf(.0,arm_open-.08)
	var shoulder_angle:=minf(.08,arm_open)+excess/(1.+2.9*excess)
	var rotation_at_shoulder:=shoulder_angle*signf(p.x)*distal*arm+curls*locks
	var pivot:=Vector2(102.*signf(p.x),-103.)
	var neck_joint:=Vector2(.0,-131.)
	var q:=neck_joint+(p-neck_joint).rotated(neck*face)
	q=pivot+(q-pivot).rotated(rotation_at_shoulder)
	# The skirt and chest meet on the belt. The centre pleat, leading
	# knee, ankle and boot stay on the fixed support path.
	return q.rotated(lean*turn+ends*hem)

func _actor() -> void:
	var rest:PackedVector2Array=meshes[pose][0]
	var result:=PackedVector2Array()
	var neck_y:float=-149. if pose in ["seat","brace","gather","bend"] else -131.
	var head_pivot:=Vector2(0.,neck_y)
	var chest:=Transform2D(lean,Vector2.ZERO)
	var skull:=Transform2D(neck,Vector2.ZERO)
	var ends:=cloth_drag+.005*sin(clock*2.35-.71)
	var airborne:=pose in ["open","apex","ascent"]
	var hair:=sin(clock*2.26-.9)*.013+(cloth_drag+flight_curl)*.95+lean*.18
	var rim:=Color(1.+.056*fire,1.+.032*fire,1.+.102*fire)
	for p in rest:
		if pose=="apex":
			var at:=_edict_point(p,hair,ends) if _edict else _apex_point(p,hair,ends)
			result.append(belly+at*size_k)
			continue
		var chest_w:=1.-smoothstep(-110.,-5. if pose=="seat" else 54.,p.y)
		var head_w:=(1.-smoothstep(neck_y-32.,neck_y+15.,p.y))*(1.-smoothstep(77.,127.,absf(p.x)))
		var hair_w:=smoothstep(92.,211.,-p.x)*(1.-smoothstep(122.,245.,p.y))
		var skirt_w:=smoothstep(61.,406.,p.y)*smoothstep(76.,215.,absf(p.x))
		if pose=="seat" and p.x>0.:skirt_w=.0
		var q:=p
		if head_w>.0:q=q.lerp(head_pivot+skull*(p-head_pivot),head_w)
		if skirt_w>.0:q=q.lerp(p.rotated(ends),skirt_w)
		if hair_w>.0:q=q.lerp(p.rotated(hair),hair_w)
		if airborne and absf(p.x)>97. and p.y<55.:
			var sign_x:=signf(p.x)
			var shoulder:=Vector2(sign_x*90.,-99.)
			var arm_w:=smoothstep(97.,200.,absf(p.x))*(1.-smoothstep(-1.,55.,p.y))
			var spread:=arm_open
			q=q.lerp(shoulder+(q-shoulder).rotated(spread*sign_x),arm_w)
		q=q.lerp(chest*q,chest_w)
		result.append(belly+q*size_k)
	if pose=="seat":_seat_back(rim)
	_submit(pose,result,rim)
	if _edict and pose=="apex" and _edict_roll>.41:
		var opacity:=smoothstep(.41,.56,_edict_roll)
		_part("strikeHand",_edict_wrist,Color(rim,opacity))
	if pose=="seat":
		if idle_scene!="rest_site":_part(mount[1],_chair_xf())
		_seat_front(rim)

func _crystal(center: Vector2,energy: float) -> void:
	var f:=1.-smoothstep(.102,.39,age)
	var r:=(19.+6.*sin(clock*7.2)+11.*f)*energy
	if r<3.:return
	var axis:=Vector2.RIGHT.rotated(clock*2.3)
	_glow(center,Vector2.ONE*r*3.7,ICE,energy*.94)
	for i in range(4):
		var q:=Vector2.from_angle(i*PI*.5+age*3.8)
		var v:=Vector2(q.x*r*.68,q.y*r*.29)
		var u:=Vector2(-q.y*r*.68,q.x*r*.29)
		var tint:=ICE if q.x>.0 else IRIS
		for side in [-1.,1.]:
			var tip:=Vector2(0.,r*side)
			if absf((u-v).cross(tip-v))>1.:
				draw_colored_polygon(PackedVector2Array([center+v,center+u,center+tip]),Color(tint if side<0 else IVORY,.83*energy))
	for i in range(6):
		var seed:=float(i)*2.399963
		var q:=center+axis.rotated(seed)*(28.+39.*f+12.*sin(i+age*3.))
		draw_circle(q,1.45+i%3,Color(ICE,energy*.93))
		_glow(q,Vector2.ONE*18.,ICE,energy*.71)

func _draw() -> void:
	if not hidden_source or (ash_t>=3.0 and ash_tier>=0):return
	# A soft shadow remains on the floor. The single luminous ring is
	# supplied by the director, using the current boot contact above.
	if idle_scene=="rest_site":
		_glow(belly+Vector2(7.,67.),Vector2(186.,46.),Color("110e28"),.88)
	else:
		_glow(Vector2(support_x,-17.),Vector2(243.,33.),Color("180f34"),.72-.38*lift)
		if _edict:
			var veil:=1.-.59*_edict_high
			var shade:=Color(veil,veil,.17+.83*veil,1.-.27*_edict_high)
			_part(mount[0],_chair_xf(),shade)
			if pose!="seat":_part(mount[1],_chair_xf(),shade)
		else:
			_part(mount[0],_chair_xf(),Color(1.-.23*step,1.-.24*step,1.,1.-.47*step-.21*lift))
	_tail()
	_wing(1.)
	_wing(-1.)
	_actor()
	if idle_scene=="rest_site":_camp_ember()
	if ash_sampling:_release_grains()

const SCORE := {"collision_course":["arc",0.11,0.246,0.48,0.84,0.96,-0.035],"comet":["arc",0.096,0.23,0.44,0.81,1,0.09],"strike_regent":["arc",0.055,0.149,0.227,0.447,0.64,-0.13],"kingly_kick":["arc",0.083,0.216,0.44,0.76,0.96,-0.5],"solar_strike":["arc",0.104,0.239,0.42,0.83,0.94,0.1],"shining_strike":["arc",0.092,0.204,0.43,0.69,0.82,-0.16],"sovereign_blade":["arc",0.15,0.311,0.58,1.04,1,0.24],"photon_cut":["arc",0.09,0.191,0.36,0.64,0.91,-0.1],"make_it_so":["arc",0.175,0.33,0.56,0.95,0.85,-0.4],"patter":["arc",0.099,0.209,0.455,0.83,0.57,-0.23],"meteor_shower":["fall",0.159,0.306,0.57,0.96,0.81,0.18],"falling_star":["fall",0.11,0.249,0.421,0.754,0.91,0.1],"minion_dive_bomb":["fall",0.153,0.27,0.47,0.86,0.77,0.02],"knockout_blow":["fall",0.126,0.213,0.425,0.78,0.89,0.3],"celestial_might":["fall",0.12,0.226,0.447,0.841,0.98,0.095],"heirloom_hammer":["fall",0.133,0.27,0.48,0.83,0.95,0.16],"beat_into_shape":["fall",0.098,0.198,0.42,0.75,0.825,0.28],"refine_blade":["fall",0.17,0.44,0.69,0.98,0.72,0.24],"crash_landing":["fall",0.174,0.383,0.67,0.97,0.942,0.36],"crush_under":["fall",0.33,0.667,0.923,1.391,1,0.25],"hegemony":["fall",0.113,0.229,0.49,0.773,0.83,0.255],"hammer_time":["fall",0.28,0.45,0.71,1.045,0.86,0.16],"plot":["fall",0.18,0.37,0.51,0.86,0.62,0.06],"gamma_blast":["press",0.113,0.234,0.55,0.925,1,-0.155],"minion_strike":["press",0.071,0.183,0.338,0.661,0.7,-0.025],"kingly_punch":["press",0.102,0.19,0.384,0.711,0.86,0.02],"crescent_spear":["press",0.141,0.251,0.492,0.832,0.978,-0.31],"constellation":["gift",0.19,0.39,0.76,1.14,0.85,-0.14],"largesse":["gift",0.242,0.493,0.77,1.159,0.9,0.13],"supermassive":["gather",0.12,0.323,0.517,0.9,0.925,-0.046],"dying_star":["gather",0.112,0.239,0.509,0.954,1,0.064],"wrought_in_war":["gather",0.12,0.35,0.59,0.863,0.73,0.03],"summon_forth":["gather",0.22,0.489,0.719,1.085,0.865,0.02],"the_smith":["gather",0.235,0.431,0.721,1.21,0.84,0.15],"convergence":["gather",0.194,0.55,0.747,1.075,0.9,0.09],"gather_light":["gather",0.186,0.581,0.83,1.27,0.74,-0.12],"know_thy_place":["gather",0.148,0.369,0.71,1.105,0.93,-0.17],"tyranny":["gather",0.185,0.445,0.678,1.114,0.68,0.035],"the_sealed_throne":["throne",0.218,0.622,0.97,1.556,1,0],"black_hole":["well",0.336,1.29,1.458,1.89,1,0],"venerate":["lift",0.146,0.389,0.676,0.993,0.75,0.065],"radiate":["lift",0.18,0.356,0.737,1.21,0.998,-0.342],"spoils_of_battle":["lift",0.205,0.523,0.81,1.133,0.86,0.11],"furnace":["lift",0.167,0.344,0.583,0.88,0.762,-0.18],"child_of_the_stars":["lift",0.301,0.764,1.24,1.78,0.85,0.1],"terraforming":["lift",0.283,0.814,1.073,1.47,0.93,-0.06],"manifest_authority":["lift",0.211,0.565,0.94,1.297,0.77,-0.03],"royalties":["lift",0.226,0.49,0.804,1.24,0.81,0.22],"hidden_cache":["lift",0.124,0.416,0.69,1.074,0.803,0.025],"genesis":["lift",0.356,0.816,1.352,1.814,0.99,-0.132],"pillar_of_creation":["lift",0.368,0.758,1.155,1.586,0.904,-0.23],"bundle_of_joy":["lift",0.176,0.413,0.7,1.12,0.834,-0.086],"glow":["sun",0.18,0.923,1.322,1.877,1,0],"defend_regent":["guard",0.043,0.157,0.317,0.546,0.84,0.07],"minion_sacrifice":["guard",0.129,0.285,0.595,0.937,0.94,0.185],"bulwark":["guard",0.16,0.354,0.653,1.012,0.94,0.05],"cloak_of_stars":["guard",0.136,0.41,0.73,1.078,0.86,-0.025],"particle_wall":["guard",0.145,0.316,0.575,0.99,0.92,0.24],"neutron_aegis":["guard",0.104,0.297,0.708,1.069,0.86,0.086],"glitterstream":["guard",0.168,0.416,0.834,1.211,0.834,0.173],"i_am_invincible":["guard",0.215,0.538,0.874,1.303,1,-0.126],"parry":["parry",0.252,0.455,0.709,1.147,1,0],"seven_stars":["guide",0.117,0.282,0.656,1.09,0.885,-0.127],"begone":["guide",0.116,0.276,0.461,0.84,0.79,0.34],"charge":["guide",0.16,0.37,0.57,0.856,0.814,0.285],"guards":["guide",0.184,0.428,0.719,0.964,0.748,0.105],"astral_pulse":["guide",0.115,0.284,0.619,0.883,0.92,0.062],"seeking_edge":["guide",0.239,0.507,0.865,1.314,0.89,-0.135],"sword_sage":["guide",0.244,0.546,0.983,1.435,0.945,-0.23],"reflect":["guide",0.194,0.503,0.811,1.195,0.745,0.115],"bombardment":["guide",0.237,0.46,0.694,1.07,0.926,-0.24],"guiding_star":["guide",0.127,0.236,0.542,0.83,0.832,-0.12],"alignment":["guide",0.212,0.518,0.78,1.17,0.8,0.05],"glimmer":["guide",0.157,0.347,0.576,0.891,0.6,0.3],"spectrum_shift":["guide",0.218,0.54,0.844,1.164,0.82,0.01],"conqueror":["guide",0.173,0.421,0.743,1.19,0.941,-0.235],"royal_gamble":["guide",0.125,0.266,0.623,1.02,0.751,-0.024],"quasar":["guide",0.114,0.246,0.45,0.798,0.91,-0.08],"resonance":["guide",0.15,0.276,0.56,0.928,0.694,0.084],"foregone_conclusion":["guide",0.183,0.453,0.793,1.16,0.77,0.152],"decisions_decisions":["guide",0.164,0.391,0.681,0.991,0.681,0.212],"orbit":["guide",0.245,0.634,0.892,1.406,0.917,0.041],"arsenal":["guide",0.248,0.573,0.884,1.249,0.954,-0.078],"tutor":["guide",0.189,0.523,0.781,1.132,0.77,0.125],"cosmic_indifference":["look",0.132,0.355,0.843,1.297,0.66,0.6],"pale_blue_dot":["look",0.24,0.784,1.267,1.691,0.73,-1],"monarchs_gaze":["look",0.072,0.304,1.155,1.766,1,1],"monologue":["look",0.2,0.53,1.071,1.637,0.756,-0.61],"prophesize":["look",0.214,0.632,0.987,1.322,0.795,0.875],"void_form":["look",0.162,0.576,1.03,1.551,0.99,-0.431]}
# Joint offsets are in the seat's bind space, independently evaluated each tick.
# The five R6 sequences never enter a new path. An instantaneous follow-up
# cannot steal a channel from the card whose animation is in progress.
const REPEATED := ["radiate","seven_stars"]
var ready_pose:=""
# Keep the real card ID for hits and completion. Cards without choreography
# use the seated rig for the director's normal .80 s cast or .74 s attack.
const DEFAULT_CAST := ["lift", .14, .32, .49, .80, .76, .04]
const DEFAULT_ATTACK := ["arc", .09, .21, .37, .74, .82, -.08]
var live_score: Array = []
var attention:=.0
var carry:=.0
var shoulder_shift:=.0
var elbow_shift:=.0
var hand_shift:=.0
var hem_shift:=.0
var foreshorten:=.0
var finger_mix:=.0
var fingers_closed:=.0
var pinch:=.0
var point_index:=.0
var eyelid:=.0
var glint:=.0
var sunlight:=.0
var gravity:=.0

func observe_aim(id:String,dt:float) -> void:
	if not hidden_source or action!="" or intent>.0:
		ready_pose=""
		attention=.0
		return
	if SCORE.has(id):
		if id!=ready_pose:attention=.0
		ready_pose=id
		attention=move_toward(attention,1.,dt*4.7)
	else:
		attention=move_toward(attention,.0,dt*5.5)
		if attention<.001:ready_pose=""

func _play_started(id:String,is_attack:bool)->void:
	carry=attention if id==ready_pose else .0
	attention=.0
	ready_pose=""
	if id in CHANNELS or id in ["devastate","big_bang"]:
		live_score=[] # These animate the whole body in _animate().
	else:
		live_score=SCORE.get(id,DEFAULT_ATTACK if is_attack else DEFAULT_CAST)
	if tracing and not live_score.is_empty():print("SEAT begin ",id," ",live_score[0]," prep=",carry)

func _finish_gesture(id:String,key:int)->void:
	if id!=action or id not in REPEATED or (key!=0 and card_key!=0 and key!=card_key):return
	if stop<.0:
		var m:Array=SCORE[id]
		stop=maxf(float(m[3]),age+.18)+float(m[4])-float(m[3])

func _gesture_end()->float:
	if CONTACT.has(action) and action not in REPEATED:return float(CONTACT[action])
	if action in REPEATED:return stop if stop>=.0 else 12.
	return float(live_score[4])

func _gesture()->void:
	shoulder_shift=.0
	elbow_shift=.0
	hand_shift=.0
	hem_shift=.0
	foreshorten=.0
	finger_mix=.0
	fingers_closed=.0
	pinch=.0
	point_index=.0
	eyelid=.0
	glint=.0
	sunlight=.0
	gravity=.0
	if action=="":
		if ready_pose!="":
			var intent_w:=smoothstep(.0,1.,attention)
			neck+=.024*intent_w
			lean+=.017*intent_w
			if SCORE[ready_pose][0] not in ["gift","lift","sun","look","throne"]:
				elbow_shift=-.19*intent_w
				hem_shift=-.04*intent_w
		return
	if live_score.is_empty():return
	var spec:Array=live_score
	var path:=String(spec[0])
	var a:=float(spec[1])
	var b:=float(spec[2])
	var c:=float(spec[3])
	var d:=float(spec[4])
	var k:=float(spec[5])
	var style:=float(spec[6])
	var t:=age
	if action in REPEATED:
		c=_gesture_end()-(d-c)
		d=_gesture_end()
	var back:=1.-smoothstep(c,d,t)
	var up:=smoothstep(.0,a,t)*back
	var beat:=smoothstep(a,b,t)*back
	var floating:=_window(t,a+.019,b+.079,b+.102,maxf(b+.18,minf(d,b+.372)))
	var trailing:=_window(t,c,c+.115,c+.119,d+.014)
	var start_w:=smoothstep(.0,1.,carry)*(1.-smoothstep(.0,a,t))
	var focus:=smoothstep(.0,minf(.136,a),t)*back+start_w
	var breathe:=1.-_window(t,.0,minf(.103,a),c,d)
	belly.y-=1.85*sin(2.25*clock)*breathe
	lean=.004*sin(2.25*clock)*breathe+.016*focus
	neck=.008*sin(2.25*clock-.7)*breathe+.025*focus
	wing_angle+=.024*sin(clock*2.25-.48)*breathe+.015*up
	cloth_drag=.012*floating-.007*trailing
	if path not in ["gift","lift","sun","look","throne"]:elbow_shift=-.19*start_w
	if CONTACT.has(action):
		_contact_motion(start_w,breathe)
		return
	match path:
		"well":
			# The existing lens reaches full size at .32 and contracts
			# from .78 to 1.54. Close the thumb and index during that fall.
			var close:=smoothstep(.814,1.271,t)*back
			var palm:=smoothstep(.035,.356,t)*back
			shoulder_shift=.042*palm-.151*close
			elbow_shift+=-1.101*palm+.197*close
			foreshorten=.50*palm+.291*close
			hand_shift=-.061*palm+.128*close
			hem_shift=-.235*palm+.142*close-.12*_window(t,1.09,1.31,1.33,1.56)
			finger_mix=palm
			fingers_closed=.075*palm+.85*close
			pinch=close
			gravity=_window(t,.171,.364,1.136,1.436)
			neck+=-.093*palm+.104*close
			lean+=.026*palm-.036*close
			feathers=.037*palm-.043*close
			cloth_drag=.014*_window(t,.233,.415,.462,.75)-.016*_window(t,1.161,1.353,1.409,1.699)
		"sun","lift","gift":
			var rise:=smoothstep(.025,b,t)*back
			var open:=smoothstep(.0,minf(b,.353),t)*back
			channel_u=clampf(.42*open+.58*rise,.0,1.)
			reach=.071+(-.51+style)*rise
			wrist=-.035+(.33-.68*style)*rise
			neck-=.14*rise
			lean-=.037*rise
			wing_angle+=.043*rise
			feathers=-.025*floating
			if path=="sun":
				var light_rise:=smoothstep(.101,.785,t)*back
				channel_u=.42*open+.58*light_rise
				reach=.071-.612*light_rise
				wrist=-.035+.46*light_rise
				sunlight=_window(t,.189,.866,1.556,2.048)
				neck-=.031*light_rise
				wing_angle+=.077*light_rise
				cloth_drag=-.021*_window(t,.28,.779,.88,1.416)
			elif path=="gift":
				reach+=.495*beat
				wrist-=.235*beat
				lean+=.099*beat
				neck+=.073*beat
			else:
				channel_u*=.59+.41*k
				if action=="child_of_the_stars":
					neck+=.152*open-.109*beat
					reach+=.237*open
				elif action=="radiate":
					reach-=.026*beat
					wrist-=.315*beat
				elif action=="manifest_authority":
					eyelid=.69*up*(1.-beat)
					neck+=.144*up-.148*beat
				elif action in ["bundle_of_joy","furnace"]:
					wrist+=.149*up-.221*beat
				elif action=="pillar_of_creation":wing_angle+=.116*beat
		"look":
			# Do not release either arm. A small change in the eyelid and
			# chin precedes the much larger eye in the clouds.
			var lower:=smoothstep(.016,b,t)*back
			neck+=.128*lower*style
			lean+=.025*beat
			eyelid=.85*lower*k
			wing_angle-=.046*beat
			if action=="monarchs_gaze":
				eyelid=.67*_window(t,.017,.147,.235,.51)+.37*lower
				glint=_window(t,.164,.317,.609,1.193)
				neck+=.023*up-.022*beat
				cloth_drag=.0
			elif action=="pale_blue_dot":eyelid=.46*(up-beat)
			elif action=="void_form":
				# A small command from the near hand. The far hand stays
				# braced on the armrest and the pelvis stays on the seat.
				var draw_in:=_window(t,.0,.094,.116,.26)
				var raise_arm:=_window(t,.051,.393,.813,1.404)
				var point:=_window(t,.168,.389,.614,1.122)
				var release:=_window(t,.406,.604,.696,1.012)
				var silk:=_window(t,.11,.509,.872,1.50)
				eyelid=.0
				neck+=.052*draw_in-.074*point+.082*release
				lean-=.037*raise_arm
				shoulder_shift=.036*draw_in-.68*raise_arm-.116*release
				elbow_shift=.075*draw_in-1.096*raise_arm+.237*release
				hand_shift=.11*draw_in+.144*raise_arm-.14*point+.218*release
				foreshorten=.16*silk+.077*draw_in
				hem_shift=-.145*silk+.122*release
				finger_mix=_window(t,.078,.356,.77,1.33)
				point_index=point
				cloth_drag-=.029*silk-.032*release
			elif action=="monologue":
				neck+=.039*sin(5.*t)*up
				eyelid*=.39
			elif action=="prophesize":
				neck-=.154*beat
				eyelid=.55*(up-beat)
		"throne":
			neck+=.081*up-.197*beat
			lean-=.064*beat
			eyelid=.76*(up-beat)
			wing_angle+=.243*beat-.086*up
			length_k+=.105*beat
			feathers=.134*floating
			hem_shift+=.083*beat
			cloth_drag=-.037*floating
		"arc":
			var sweep:=beat*k
			shoulder_shift+=.013*up-.604*sweep
			elbow_shift+=-1.048*up*k+(.705+style)*sweep
			hand_shift+=-.20*up+.297*beat
			foreshorten+=.824*(up-beat)*k
			hem_shift+=-.214*up+.296*sweep-.173*floating+.104*trailing
			lean+=.046*sweep
			neck-=.037*sweep
			cloth_drag=.024*floating-.014*trailing
			if action=="kingly_kick":
				elbow_shift+=.6*(up-beat)-.286*beat
				neck-=.088*beat
			if action=="make_it_so":
				elbow_shift+=.322*up-.224*beat
				hand_shift+=.148*up-.31*beat
				finger_mix=up
				point_index=up
			if action=="shining_strike" or action=="patter":hand_shift+=.28*(up-beat)-.15*beat
		"fall":
			shoulder_shift=.058*up-.479*beat*k
			elbow_shift+=-1.176*up*k+(.693+style)*beat*k
			hand_shift=-.062*up+.304*beat
			foreshorten=.52*up-.243*beat
			hem_shift=-.266*up+.327*beat-.132*floating
			neck+=-.089*up+.109*beat
			lean+=.061*beat
			if action in ["heirloom_hammer","beat_into_shape","hammer_time","knockout_blow"]:
				finger_mix=up
				fingers_closed=up
			elif action in ["falling_star","celestial_might","minion_dive_bomb","plot","meteor_shower"]:
				finger_mix=up
				point_index=up
			if action=="crush_under":
				wing_angle+=.115*up-.17*beat
				lean+=.043*beat
				cloth_drag=.031*floating
		"press":
			shoulder_shift=.079*up-.932*beat*k
			elbow_shift+=(-.76+style)*up+.181*beat
			hand_shift=.088*up-.047*beat
			foreshorten=.875*(up-beat)
			hem_shift=-.175*up+.172*beat-.126*floating
			lean+=.079*beat*k
			if action=="kingly_punch":
				finger_mix=up
				fingers_closed=up
			if action=="minion_strike":
				finger_mix=up
				point_index=up
		"gather":
			shoulder_shift=.021*up-.535*(up-beat)*k
			elbow_shift+=(-.773+style)*up-.128*beat
			hand_shift=.107*up-.154*beat
			foreshorten=.196*up+.728*beat*k
			hem_shift=-.111*up-.156*beat+.125*floating
			finger_mix=up
			fingers_closed=.063*up+.937*beat
			lean+=.065*(up-beat)-.031*beat
			neck+=.057*beat
			if action=="know_thy_place":
				_claw_reach(up,beat)
				neck+=.049*beat
			elif action=="dying_star" or action=="tyranny":
				fingers_closed=up-beat
				hand_shift+=.183*beat
			elif action=="summon_forth":
				point_index=up-beat
				hand_shift+=.133*up
		"guard","parry":
			var lift_arm:=up*.42+beat*.58
			var recoil:=_window(t,b,b+.065,b+.073,b+.184)
			shoulder_shift=-.36*lift_arm+.125*recoil
			elbow_shift+=(-1.27+style)*lift_arm
			hand_shift=-.265*lift_arm+.115*recoil
			foreshorten=.272*lift_arm
			hem_shift=-.21*lift_arm+.086*floating
			lean-=.054*lift_arm
			if path=="parry":
				var meet:=smoothstep(.22,.443,t)*back
				var yield_w:=_window(t,.431,.521,.555,.708)
				var turn_out:=smoothstep(.549,.759,t)*back
				shoulder_shift=-.427*meet+.259*yield_w-.152*turn_out
				# The sword takes the blow once. The hand follows the blade
				# from below; the generic upright guard does not stack here.
				elbow_shift=.062*up-.907*meet+.162*yield_w-.201*turn_out
				hand_shift=-.076*meet-.055*yield_w
				hem_shift+=.119*(up-meet)-.144*turn_out
				lean+=.076*meet-.046*yield_w
			elif action in ["cloak_of_stars","neutron_aegis","minion_sacrifice"]:
				foreshorten+=.626*beat
				neck+=.069*beat
			elif action in ["particle_wall","bulwark"]:shoulder_shift-=.425*beat
			elif action=="glitterstream":hand_shift+=.184*beat
		"guide":
			shoulder_shift=.018*up-.556*beat*k
			elbow_shift+=(-.927+style)*up*k+.113*beat
			foreshorten=.57*up-.454*beat
			hand_shift=-.164*up+.253*beat
			hem_shift=-.223*up+.169*beat-.107*floating
			lean+=.034*beat
			neck+=style*.43*beat-.069*up
			finger_mix=up
			point_index=up
			if action in ["arsenal","sword_sage","seeking_edge"]:
				hand_shift+=.137*up-.317*beat
				wing_angle+=.093*beat
			elif action in ["orbit","spectrum_shift","foregone_conclusion","reflect","glimmer","tutor"]:
				hand_shift+=.281*sin(PI*beat)*up
				foreshorten+=.19*(up-beat)
			elif action in ["charge","guards","begone"]:
				neck+=.09*beat
				shoulder_shift+=.41*beat
				elbow_shift+=.303*beat
			elif action in ["royal_gamble","resonance","quasar"]:
				fingers_closed=up-beat
				point_index=.0
				hand_shift-=.198*beat
			elif action=="bombardment":
				neck-=.063*up
				elbow_shift+=.249*beat
				hand_shift+=.188*beat

func _claw_reach(up:float,beat:float)->void:
	foreshorten=.056*up+.514*beat
	shoulder_shift-=.225*up
	hand_shift+=.236*(up-beat)

func _pose_trace()->void:
	if not tracing or live_score.is_empty():return
	var end_point:=fingers*Vector2(98.,14.)
	var grip:=resting*Vector2(47.,10.)
	var row:=PackedStringArray([action,pose])
	for v in [age,belly.x,belly.y,lean,neck,end_point.x,end_point.y,grip.x,grip.y,pinch,eyelid,sunlight,glint,channel_u,fingers_closed,point_index,wing_angle,hem_shift]:
		row.append(str(snappedf(v,.0001)))
	print("SEAT frame "," ".join(row))


# The bracelet and proximal palm retain their original ink. Three joined
# segments form each finger; the thumb moves in opposition to the index.
# Near-side right hand, dorsal view, wrist at the cuff on the R6 atlas.
# The third coordinate is depth into the palm. The hand is rendered from
# the palm side to the back. A fingertip can disappear behind a knuckle,
# it cannot hang below the hand as an unfolded fourth segment.
const KNUCKLES:=[Vector2(49.,-2.),Vector2(51.,5.),Vector2(46.,12.),Vector2(39.,17.75)]
const PHALANGES:=[Vector3(19.,14.,10.),Vector3(21.,15.,11.),Vector3(19.,14.,10.),Vector3(14.,10.,7.)]
const CONTOUR:=Color("926578")
const SKIN:=Color("f8dcd4")
const ROSE:=Color("edc4bf")
const SHADE:=Color("cb909b")

func _project_digit(p:Vector3)->Vector2:
	return Vector2(p.x-.132*p.z,p.y+.33*p.z)

func _chain(origin:Vector2,bones:Vector3,angles:Vector3,splay:float)->PackedVector3Array:
	var p:=Vector3(origin.x,origin.y,.0)
	var joints:=PackedVector3Array([p])
	for i in 3:
		var bend:=angles[i]
		var delta:=Vector3(cos(splay)*cos(bend),sin(splay)*cos(bend),sin(bend))
		p+=delta*bones[i]
		joints.append(p)
	return joints

func _digit_segment(b:Vector2,e:Vector2,r0:float,r1:float,color:Color)->void:
	# Tapered capsule with circular joints; no polyline miters at a folded DIP.
	var u:=e-b
	if u.length_squared()<.04:
		draw_circle(b,r0,color,true,-1.,true)
		return
	var a:=u.angle()
	var hull:=PackedVector2Array()
	for j in 7:
		hull.append(e+Vector2.from_angle(a+PI*(j/6.-.5))*r1)
	for j in 7:
		hull.append(b+Vector2.from_angle(a+PI*(j/6.+.5))*r0)
	draw_colored_polygon(hull,color)

func _render_digit(joints:PackedVector3Array,r:float,shadow:float,border:bool)->void:
	# Farthest tips first. Round caps meet at a shared endpoint, including
	# frames where the far segment points almost directly into the screen.
	for k in [2,1,0]:
		var a:=_project_digit(joints[k])
		var b:=_project_digit(joints[k+1])
		var rim:=.76 if border else .0
		var color:=CONTOUR if border else SKIN.lerp(SHADE,clampf(shadow+.011*joints[k].z+.042*k,.0,.82))
		var r0:float=r*(1.-.098*k)
		var r1:float=r*(.902-.098*k)-(.47 if k==2 else .0)
		_digit_segment(a,b,r0+rim,r1+rim,color)
		if not border and (b-a).length()>4.2 and b.x>a.x:
			# Narrow cel shade under the finger and a single highlight on
			# a visible distal nail. Hidden nails fold away with the DIP.
			var n:=(b-a).normalized().orthogonal()
			draw_line(a+n*(-r0*.68),b+n*(-r1*.68),Color(SHADE,.41),1.22,true)
			if k==2 and joints[k].z<12.:
				_digit_segment(a.lerp(b,.53)+n*.39,b+n*.51,r1*.58,r1*.46,Color("ffebe4",.77))

func _flex_hand(rim:Color)->void:
	var grasp:=clampf(fingers_closed,.0,1.)
	var point:=clampf(point_index,.0,1.)*(1.-grasp)
	var solar:=action=="black_hole"
	var gather:=action=="know_thy_place"
	var fan:=finger_mix
	if solar:fan*=.51
	if gather:fan*=(1.-smoothstep(.04,.87,grasp))*(1.-smoothstep(.83,1.12,age))
	var held:=clampf(pinch,.0,1.)
	var thumb_weight:=maxf(grasp,point*.54)
	# The thumb is opposed on the far side of the palm. In a power grip
	# the pad rests across the folded index rather than continuing beneath it.
	var base:=Vector2(21.,-1.)
	var fixed:=Vector3(17.,15.,12.)
	var opposed:=smoothstep(.05,.86,thumb_weight)
	var opening:=fan*(1.-opposed)
	var thumb:=_chain(base,fixed,Vector3(.38,.42,.75).lerp(Vector3(.12,.43,1.02),opposed),-.069-.692*opening-.262*opposed)
	var chains:Array[PackedVector3Array]=[]
	var shade_k:=PackedFloat32Array()
	var r:=[4.47,4.66,4.41,3.88]
	for j in 4:
		# Ring and little fingers lead, the index closes last. Bend angles
		# accumulate at the metacarpal, proximal and distal joints.
		var fold:=smoothstep(.055*(3-j),.87+.043*(3-j),grasp)
		if j>0:fold=maxf(fold,point*(.89+.03*j))
		if solar and j==0:fold=.36*held
		var splay:=float([.191,.153,.16,.195][j])+float([-.312,-.141,.063,.203][j])*fan
		if j==0:splay-=.147*point
		if solar and j==0:splay=lerpf(-.107*fan,.033,held)
		var angle:=lerpf(.0,1.12+.067*j,fold)
		var middle:=angle+1.428*smoothstep(.0,.923,fold)
		var end:=middle+.832*fold
		var origins:Vector2=KNUCKLES[j]
		var lengths:Vector3=PHALANGES[j]
		chains.append(_chain(origins,lengths,Vector3(angle,middle,end),splay))
		shade_k.append(.025*j+.084*fold)
	var index_tip:=_project_digit(chains[0][3])
	if solar:
		# From resting opposition into a precision grip. Oppose the thumb to
		# the actual index endpoint instead of scaling either digit.
		var thumb_root:=Vector2(33.,10.)
		var abduction:=lerpf(.706,-.015,held)*finger_mix
		thumb=_chain(thumb_root,Vector3(19.,16.,13.),Vector3(.51,.267,.501),abduction)
	# Wrist, metacarpals, knuckles and fingertips share the very same
	# transform. Keep full coverage at the cuff through every sample.
	draw_set_transform_matrix(fingers)
	_render_digit(thumb,5.29,.174,true)
	_render_digit(thumb,5.29,.174,false)
	for j in [3,2,1,0]:_render_digit(chains[j],float(r[j]),shade_k[j],true)
	for j in [3,2,1,0]:
		_render_digit(chains[j],float(r[j]),shade_k[j],false)
	# A continuous dorsal surface hides returning fingertips and the
	# thumb root. Its border runs from the bracelet into the knuckles.
	var box:Array=PARTS.strikeHand
	var len_x:=37.-float(box[4])
	draw_texture_rect_region(ATLAS,Rect2(box[4],box[5],len_x,box[7]),Rect2(box[0],box[1],float(box[2])*len_x/float(box[6]),box[3]),rim,false,true)
	var cover:=PackedVector2Array([Vector2(26.,-8.5),Vector2(38.,-8.2),Vector2(49.4,-5.8),Vector2(53.,1.),Vector2(53.5,9.),Vector2(48.,15.3),Vector2(42.,20.6),Vector2(35.,20.),Vector2(27.,16.7)])
	draw_colored_polygon(cover,SKIN)
	draw_line(Vector2(28.,-9.),Vector2(48.,-6.4),Color(CONTOUR,.73),1.2,true)
	draw_line(Vector2(27.,17.),Vector2(39.,21.1),Color(SHADE,.78),1.84,true)
	draw_colored_polygon(PackedVector2Array([Vector2(25.,16.6),Vector2(33.,13.5),Vector2(36.,11.6),Vector2(40.,13.1),Vector2(49.,15.4),Vector2(39.,21.1)]),Color(ROSE,.68))
	# Short crease marks terminate at the first fold. They never run
	# across a second finger or poke out past the sealed fist.
	for j in 3:
		var crease:=_project_digit(chains[j][0]).lerp(_project_digit(chains[j+1][0]),.5)
		var knuckle:=_project_digit(chains[j][1]).lerp(_project_digit(chains[j+1][1]),.5)
		var gap:=(knuckle-crease).length()
		if gap>2.3:draw_line(crease,crease.lerp(knuckle,.53),Color(SHADE,.56),1.05,true)
	draw_set_transform(Vector2.ZERO)
	if gravity>.01 and show_vfx:
		var pad:=_project_digit(thumb[3])
		var center:=fingers*index_tip.lerp(pad,.5)
		var radius:=maxf(1.8,index_tip.distance_to(pad)*.29)
		_glow(center,Vector2(66.,47.),GOLD,gravity*.92)
		draw_circle(center,radius,Color("241535",gravity))
		draw_arc(center,radius,.0,TAU,20,Color("ffd17f",gravity),2.2,true)
		draw_line(center+Vector2(-1.,.275)*radius*1.72,center+Vector2(1.,-.275)*radius*1.72,Color(IVORY,gravity),1.9,true)
	if tracing and gather:
		var max_error:=.0
		var left:=100.
		var right:=-100.
		var low:=-100.
		var top:=100.
		for j in 4:
			var lengths:Vector3=PHALANGES[j]
			for n in 3:
				max_error=maxf(max_error,absf(chains[j][n].distance_to(chains[j][n+1])-lengths[n]))
			for p in chains[j]:
				var pt:=_project_digit(p)
				left=minf(left,pt.x)
				right=maxf(right,pt.x)
				top=minf(top,pt.y)
				low=maxf(low,pt.y)
		for n in 3:max_error=maxf(max_error,absf(thumb[n].distance_to(thumb[n+1])-fixed[n]))
		print("GRIP03 ",snappedf(age,.0001)," ",snappedf(grasp,.001)," ",snappedf(right,.01)," ",snappedf(low,.01)," ",snappedf(top,.01)," ",snappedf(max_error,.00001)," ",snappedf(_project_digit(thumb[3]).y,.01))

func _face_at(p:Vector2)->Vector2:
	var pivot:=Vector2(.0,-149.)
	return belly+(pivot+(p-pivot).rotated(neck)).rotated(lean)*size_k

func _accent()->void:
	if _void_ink.x>.04 and _void_ink.z>.28 and eyelid<.72 and ash_t<.0:
		var strength:=_void_ink.x*_void_ink.z*(1.-maxf(.0,eyelid))
		var eye:=_face_at(Vector2(1.5,-208.5))
		_glow(eye,Vector2(32.,19.),Color("ae89ff"),.68*strength)
		var glint_edge:=PackedVector2Array([_face_at(Vector2(-11.,-212.)),_face_at(Vector2(10.,-208.)),_face_at(Vector2(7.,-204.)),_face_at(Vector2(-3.,-205.))])
		draw_colored_polygon(glint_edge,Color("f7f6ff",strength))
		draw_circle(eye,3.22,Color(Color.WHITE,strength))
		draw_line(_face_at(Vector2(21.,-204.)),_face_at(Vector2(27.,-206.)),Color(ICE,strength*.86),2.46,true)
	if sunlight>.005 and show_vfx:
		var cup:=resting*Vector2(49.,-45.)
		_glow(cup,Vector2(168.,103.),Color("ff9943"),sunlight*.76)
		_glow(cup,Vector2(59.,37.),IVORY,sunlight*.82)
		_glow(_face_at(Vector2(18.,-178.)),Vector2(143.,112.),Color("ffbf6e"),sunlight*.265)
	if eyelid<.015:return
	var weight:=clampf(eyelid,.0,1.)
	# Use both canthi of the original seat. The outer tip does not move
	# when the upper lid lowers. Neither pupils nor horns get rescaled.
	for eye in [Vector2(1.5,-208.5),Vector2(24.,-202.)]:
		var w:=14. if eye.x< 12. else 5.5
		var mask:=PackedVector2Array()
		var lash:=PackedVector2Array()
		for j in 11:
			var f:=float(j)*.2-1.
			var edge:Vector2=eye+Vector2(f*w,-5.2+3.4*f*f+1.65*f)
			mask.append(_face_at(edge+Vector2.UP*1.15))
			lash.append(_face_at(edge+Vector2.DOWN*weight*(7.9-6.35*f*f)))
		for j in range(10,-1,-1):mask.append(lash[j])
		draw_colored_polygon(mask,Color("efc8c1",.92*weight))
		draw_polyline(lash,Color("45233f",minf(1.,weight*1.55)),2.1,true)
		if glint>.02 and show_vfx:
			var spark:=_face_at(eye+Vector2(2.,1.7))
			_glow(spark,Vector2(23.,12.),Color("ffaf54"),glint*.65)
			draw_circle(spark,1.9,Color(IVORY,glint))



# A single clock per played card. Pose time is independent of the number
# of targets and does not write to combat state, audio or resolution timers.
const CONTACT := {
	"know_thy_place":1.575,
	"parry":1.291, "strike_regent":.469, "defend_regent":.624,
	"crush_under":1.224, "bombardment":1.051, "make_it_so":.877,
	"meteor_shower":.947, "crash_landing":1.017, "celestial_might":1.111,
	"gamma_blast":.843, "seven_stars":1., "radiate":1.
}
var stroke_progress:=.0
var response:=.0
var spark_tint:=ICE
var contact_palm:=false
var grip_stamp:=-1.
var press_stamp:=-1.

func bind_claws(key:int)->void:
	if action!="know_thy_place" or (key!=0 and card_key!=0 and key!=card_key):return
	if grip_stamp<.0:
		grip_stamp=age
	elif press_stamp<.0 and age>grip_stamp:
		press_stamp=age

func _contact_motion(wind_in:float,breathing:float)->void:
	var t:=age
	var last:=_gesture_end()
	var release:=.0
	var draw:=.0
	var stroke:=.0
	var pressure:=.0
	var lag:=.0
	var torso:=.0
	var look:=.0
	var shape:=Vector4.ZERO
	var cloth:=.0
	response=.0
	contact_palm=false
	spark_tint=ICE
	wing_angle=.092
	length_k=.416
	# Curve components are shoulder turn, forearm elevation, wrist deviation,
	# and rotation into depth. The bind skeleton projects the same rigid links.
	match action:
		"know_thy_place":
			# Open in clear air above the far cuff, grasp first, then take up
			# the weight with the elbow. Do not turn the wrist over.
			# The two confirmed debuffs are the closing grip and the
			# downward pin. Never replay the entire gesture on the second.
			var seize:=minf(.72,grip_stamp) if grip_stamp>=.0 else .72
			var press:=minf(seize+.323,press_stamp) if press_stamp>=.0 else seize+.323
			draw=smoothstep(.0,.262,t)
			stroke=smoothstep(seize,seize+.212,t)
			pressure=smoothstep(seize+.111,seize+.309,t)
			var pin:=smoothstep(press,press+.147,t)
			release=smoothstep(minf(press+.234,1.201),minf(press+.666,last),t)
			shape=Vector4(-.385,-.873,.004,.243)*draw
			shape+=Vector4(.286,-.061,-.046,.418)*pressure
			shape+=Vector4(.013,.104,.035,.0)*pin
			torso=.062*draw-.073*pressure+.019*pin
			look=.007*draw+.062*pressure+.031*pin
			lag=_window(t,seize+.078,seize+.288,seize+.314,seize+.571)
			finger_mix=draw
			fingers_closed=stroke
			wing_angle+=.024*draw-.062*pressure
			cloth=-.117*draw-.133*pressure+.113*lag
		"parry":
			draw=smoothstep(.008,.289,t)
			stroke=smoothstep(.366,.624,t)
			pressure=smoothstep(.479,.669,t)
			lag=_window(t,.429,.696,.718,.958)
			release=smoothstep(.805,last,t)
			shape=Vector4(.011,-1.06,-.053,.889)*draw+Vector4(-.649,.943,.161,-.772)*stroke
			torso=-.024*draw+.108*pressure
			look=-.069*draw+.077*stroke
			wing_angle+=.048*draw-.104*pressure
			feathers=-.043*lag
			cloth=-.252*draw+.361*stroke-.251*lag
			response=_window(t,.302,.458,.561,.741)
		"strike_regent":
			# A short horizontal flick, with no sweep through the opposite cuff.
			draw=smoothstep(.0,.069,t)
			stroke=smoothstep(.061,.161,t)
			release=smoothstep(.224,last,t)
			shape=Vector4(.038,-.594,-.123,.509)*draw+Vector4(-.559,.356,.208,-.407)*stroke
			torso=.049*stroke
			look=.028*draw-.041*stroke
			lag=_window(t,.081,.185,.192,.36)
			cloth=-.105*draw+.14*stroke-.136*lag
		"defend_regent":
			draw=smoothstep(.0,.137,t)
			stroke=smoothstep(.073,.165,t)
			var give:=_window(t,.138,.202,.218,.341)
			release=smoothstep(.327,last,t)
			shape=Vector4(-.376,-1.012,-.245,.24)*draw+Vector4(-.106,.011,-.026,.07)*stroke
			shape+=Vector4(.105,-.016,.102,.029)*give
			torso=-.032*draw-.018*give
			look=.069*draw
			lag=_window(t,.078,.207,.219,.403)
			cloth=-.216*draw+.126*lag
			response=.59*_window(t,.052,.15,.209,.384)
			contact_palm=true
		"crush_under":
			# Take the weight, give the downbeat at the damage tick, follow the
			# planet to the floor. Only the last 14% of travel follows contact.
			draw=smoothstep(.004,.142,t)
			stroke=.86*smoothstep(.166,.330,t)+.14*smoothstep(.330,.501,t)
			pressure=smoothstep(.178,.399,t)
			release=smoothstep(.688,last,t)
			shape=Vector4(-.036,-1.094,-.043,.483)*draw+Vector4(-.47,.987,.219,-.284)*stroke
			torso=-.021*draw+.105*pressure
			look=-.119*draw+.159*stroke
			wing_angle+=.087*draw-.14*pressure
			lag=_window(t,.224,.452,.495,.71)
			feathers=-.062*lag
			cloth=-.257*draw+.377*stroke-.264*lag
			response=.71*_window(t,.079,.23,.313,.493)
			contact_palm=true
		"bombardment":
			draw=smoothstep(.015,.222,t)
			stroke=smoothstep(.256,.376,t)
			release=smoothstep(.624,last,t)
			var kick:=_window(t,.371,.424,.459,.571)
			shape=Vector4(-.066,-1.019,-.122,.564)*draw+Vector4(-.493,.419,.206,-.469)*stroke
			shape+=Vector4(.085,-.095,.0,.0)*kick
			torso=.034*stroke
			look=-.165*draw+.137*stroke
			finger_mix=draw
			point_index=draw
			lag=_window(t,.289,.424,.439,.679)
			cloth=-.219*draw+.237*stroke-.176*lag
			response=_window(t,.159,.321,.389,.542)
		"make_it_so":
			# Brush contacts the first page, crosses the low corner, sweeps
			# diagonally up and is lifted before the seal lands.
			draw=smoothstep(.0,.114,t)
			var corner:=smoothstep(.112,.207,t)
			stroke=smoothstep(.201,.351,t)
			var seal:=smoothstep(.368,.421,t)
			release=smoothstep(.468,last,t)
			shape=Vector4(-.01,-.885,-.087,.613)*draw
			shape+=Vector4(-.141,.362,.196,-.12)*corner
			shape+=Vector4(-.512,-.427,-.205,-.389)*stroke
			shape+=Vector4(.066,.081,.087,.015)*seal
			torso=.024*draw+.017*corner-.043*stroke
			look=.068*corner-.137*stroke
			finger_mix=draw
			point_index=draw
			lag=_window(t,.215,.391,.417,.635)
			cloth=-.161*draw+.125*corner-.213*stroke+.112*lag
			spark_tint=Color("ff793c")
			response=_window(t,.08,.172,.325,.429)
		"meteor_shower","crash_landing","celestial_might":
			var sky:=action=="celestial_might"
			var fall:=action=="crash_landing"
			draw=smoothstep(.0,.085 if fall else .073,t)
			stroke=smoothstep(.067,.178 if sky else .194,t)
			var drag:=smoothstep(.179,.374,t)
			release=smoothstep(.746 if sky else .514,last,t)
			lag=_window(t,.103,.256,.295,.514)
			if sky:
				# Leave the finger in place while the following forks strike.
				shape=Vector4(.016,-.964,-.088,.602)*draw+Vector4(-.614,.413,.128,-.448)*stroke
				finger_mix=draw
				point_index=draw
				response=.78*_window(t,.097,.155,.668,.833)
			elif fall:
				shape=Vector4(.028,-.905,-.059,.438)*draw+Vector4(-.447,.631,.149,-.271)*stroke
				shape+=Vector4(-.052,.121,.079,.018)*drag
				wing_angle-=.063*drag
				contact_palm=true
				spark_tint=Color("ff9b63")
				response=.5*_window(t,.064,.121,.211,.36)
			else:
				shape=Vector4(.024,-.797,-.106,.546)*draw+Vector4(-.481,.335,.16,-.289)*stroke
				shape+=Vector4(-.208,.204,.041,-.21)*drag
				finger_mix=draw
				point_index=draw*(1.-drag)
			torso=-.018*draw+(.094 if fall else .061)*stroke
			look=-.103*draw+.102*stroke
			cloth=-.192*draw+.204*stroke-.172*lag
		"seven_stars","gamma_blast":
			var ray:=action=="gamma_blast"
			draw=smoothstep(.0,.068,t)
			stroke=smoothstep(.057,.158,t)
			release=smoothstep(last-(.273 if ray else .39),last,t)
			shape=Vector4(.035,-.68,-.11,.675)*draw
			shape+=(Vector4(-.85,.103,.105,-.619) if ray else Vector4(-.57,.139,.083,-.51))*stroke
			look=-.049*stroke
			torso=(.083 if ray else .055)*stroke
			finger_mix=.0 if ray else draw
			point_index=finger_mix
			lag=_window(t,.079,.191,.221,.417)
			cloth=-.163*draw+.104*stroke-.14*lag
			contact_palm=ray
			spark_tint=Color("8fffc2") if ray else ICE
			response=.69*stroke
		"radiate":
			draw=smoothstep(.0,.089,t)
			stroke=smoothstep(.031,.176,t)
			release=smoothstep(last-.473,last,t)
			# The supporting wrist remains open until the actual channel finishes.
			channel_u=(.292*draw+.708*stroke)*(1.-release)
			reach=.071-.808*channel_u
			wrist=-.035+.161*channel_u
			torso=-.039*stroke
			look=-.104*stroke
			lag=_window(t,.052,.18,.204,.456)
			wing_angle+=.072*channel_u
			feathers=-.045*lag
			sunlight=.62*channel_u
	var strength:=1.-release
	var take_up:=wind_in*(1.-draw)
	var rest:=1.-draw*strength
	if breathing>.0 and t>.18:rest=maxf(rest,breathing*release)
	# Return to the current idle breath with zero acceleration spikes.
	belly.y=-451.-1.85*sin(2.25*clock)*rest
	lean=.004*sin(clock*2.25)*rest+torso*strength+.017*take_up
	neck=.008*sin(2.25*clock-.7)*rest+look*strength+.024*take_up
	wing_angle=.092+(wing_angle-.092)*strength+.024*sin(2.25*clock-.48)*rest
	shoulder_shift=shape.x*strength
	elbow_shift=shape.y*strength-.19*take_up
	hand_shift=shape.z*strength
	foreshorten=shape.w*strength
	finger_mix*=strength
	point_index*=strength
	hem_shift=cloth*strength-.04*take_up+.039*sin(PI*release)
	cloth_drag=.022*lag-.009*sin(PI*release)
	stroke_progress=stroke*strength
	response*=strength

func _contact_light()->void:
	if response<.008:return
	var origin:=fingers*Vector2(39.,7.) if contact_palm else _finger()
	_glow(origin,Vector2(59.,45.),spark_tint,response*.69)
	_glow(origin,Vector2(16.,11.),IVORY,response*.67)

func _audit_contact()->void:
	var p:=_finger()
	var roll:=fingers.get_rotation()-fore.get_rotation()
	var data:=PackedStringArray()
	for value in [age,stroke_progress,p.x,p.y,roll,channel_u,lean,response,foreshorten,hem_shift]:
		data.append(str(snappedf(value,.0001)))
	print("BEAT ",action," "," ".join(data))


const fit_ratio:=.788
const fit_x:=-14.
const mount:=["throne","rail",118.3729,-522.6206,-477.515]
const TAIL_RATIO:=0.78405
const TAIL_GUIDE:=[[-69.71552,-539.66281,15,0.53,0],[-74.32666,-540.53387,14.5,0.53,0],[-78.87364,-542.63579,13.4375,0.51433,0],[-83.2769,-545.82383,12.6875,0.44494,0],[-87.49614,-549.8973,11.7813,0.40821,0],[-91.52495,-554.65524,10.75,0.39421,0],[-95.38027,-559.92493,10.375,0.39609,0],[-99.0893,-565.57188,11.625,0.41122,0],[-102.68284,-571.49217,14.25,0.44805,0],[-106.19143,-577.6057,17.0313,0.46035,0],[-109.6451,-583.8491,19.5938,0.46275,0],[-113.07157,-590.17078,21.9375,0.48173,0],[-116.49829,-596.52454,23.5625,0.48528,0],[-119.9517,-602.86854,24.625,0.46869,0],[-123.45901,-609.15942,25.8438,0.45916,0],[-127.04768,-615.35149,27.4688,0.44669,0],[-130.74721,-621.39188,29.625,0.43215,0],[-134.58739,-627.21721,32.9688,0.42301,0],[-138.60055,-632.74791,38.0313,0.41587,0],[-142.81671,-637.88311,43.6875,0.43858,0],[-147.26128,-642.49656,48.125,0.42758,0],[-151.94711,-646.4358,51.375,0.41142,0],[-156.86391,-649.52709,54.5625,0.39801,0],[-161.96729,-651.60848,58.0313,0.38912,0],[-167.17898,-652.56859,61.75,0.37927,0],[-172.40144,-652.37996,66.5938,0.3692,0],[-177.63161,-651.35723,73.8438,0.36224,0],[-183.0943,-650.12944,82.125,0.41994,0],[-188.79002,-648.71327,88.1563,0.43158,0],[-194.69952,-647.10462,91.5313,0.42563,0],[-200.80177,-645.30041,94.2188,0.4197,0],[-207.07468,-643.29755,97.2188,0.41808,0],[-213.49696,-641.094,100.5938,0.42035,0],[-220.04654,-638.68718,104.875,0.41679,0],[-226.70185,-636.07531,110.8438,0.4215,0],[-233.44109,-633.25709,117.125,0.48628,0],[-240.24346,-630.23048,120.9375,0.49999,0],[-247.08869,-626.99316,122.1563,0.49658,0],[-253.95651,-623.54308,122.6563,0.48943,0],[-260.82715,-619.87871,123.2188,0.47698,0],[-267.68136,-615.9967,123.8438,0.47367,0],[-274.49965,-611.89423,125.4688,0.46562,0],[-281.26301,-607.56899,129.4375,0.45491,0],[-287.95195,-603.0174,134.2813,0.48378,0],[-294.54669,-598.2361,136.5938,0.52039,0],[-301.02723,-593.22306,136.0313,0.52966,0],[-307.37226,-587.9739,134.6563,0.52829,0],[-313.561,-582.48709,133.4063,0.52897,0],[-319.57111,-576.76032,132.3125,0.52654,0],[-325.37949,-570.7923,131.4063,0.51964,0],[-330.9628,-564.58354,131.0313,0.5104,0],[-336.29665,-558.13483,131.6875,0.49892,0],[-341.35666,-551.44974,132.3438,0.49587,0],[-346.11742,-544.53368,131.125,0.52566,0],[-350.55584,-537.39459,128.2188,0.52743,0.00077],[-354.64727,-530.04222,125.0938,0.51651,0.01771],[-358.37145,-522.49071,122.6875,0.49342,0.05775],[-361.85412,-514.81625,121.3438,0.49114,0.12088],[-365.35039,-507.14232,119.7813,0.49299,0.20686],[-368.8423,-499.46427,116.125,0.52535,0.31593],[-372.30521,-491.77365,110.75,0.50019,0.4481],[-375.71294,-484.06173,105.3125,0.47639,0.60312],[-379.0388,-476.31978,101.0313,0.45248,0.78123],[-382.25405,-468.53882,98.6563,0.44917,0.98244],[-385.32711,-460.71013,97.0625,0.49316,1.20674],[-388.22489,-452.82471,94,0.52324,1.45389],[-390.90888,-444.87591,89.3438,0.51861,1.72388],[-393.33751,-436.8573,84.4688,0.50671,2.01723],[-395.46407,-428.76605,80.0625,0.49042,2.33342],[-397.23723,-420.60269,76.3438,0.48955,2.6727],[-398.60053,-412.37286,73.6875,0.48757,3.03483],[-399.49365,-404.08965,72.375,0.49381,3.42031],[-399.85706,-395.77564,71.5625,0.50107,3.82837],[-399.63147,-387.46317,69.8125,0.52698,4.25979],[-398.76812,-379.19561,67.0938,0.52845,4.71405],[-397.2321,-371.02558,64.4063,0.52315,5.19141],[-395.00699,-363.01082,62.6563,0.51871,5.69161],[-392.10203,-355.20753,62.5625,0.49507,6.21517],[-388.60883,-347.64369,63.4688,0.4945,6.76157],[-384.88466,-340.25489,63.6875,0.52401,7.3308],[-380.82505,-333.13479,63.0938,0.5183,7.92314],[-376.41358,-326.35192,62.8438,0.52289,8.53857],[-371.63357,-319.99919,63.6875,0.51536,9.17711],[-366.47116,-314.20466,65.9688,0.4983,9.83848],[-360.92378,-309.14953,69.125,0.49875,10.52295],[-355.01761,-305.09865,72,0.53,11.23052],[-348.8489,-302.4221,74.5938,0.51435,11.96093],[-342.654,-301.58287,78,0.47118,12.71444],[-336.8587,-302.96516,83.25,0.41126,13.49105],[-331.94858,-306.5664,90.1875,0.50354,14.2905],[-328.19335,-311.92899,97.4688,0.49288,15.11305],[-325.5653,-318.45778,104.7813,0.43034,15.95869],[-323.89301,-325.69286,113.2813,0.38465,16.82718],[-322.99116,-333.34395,123.7813,0.30889,17.71876],[-322.70756,-341.23861,136.625,0.24158,18.63344],[-322.92546,-349.27467,150,0.16647,19.57097],[-323.55526,-357.38952,170.5,0.05364,20.53159]]
# A hurt notification used to reveal the underlying Spine actor for 610 ms.
# Absorb the short recoil on this rig without interrupting an active channel.
const RECOIL_TIME:=.84
var recoil_left:=.0
var _recoil_from:=Vector4.ZERO

func receive_hit() -> void:
	if idle_scene!="" or ash_t>=.0:return
	# A second strike starts from the current pose, without a frame at rest.
	_recoil_from=_recoil_weights() if recoil_left>.0 else Vector4.ZERO
	recoil_left=RECOIL_TIME
	if tracing:print("MOON HD hurt ",action)

func _recoil_weights() -> Vector4:
	var t:=RECOIL_TIME-recoil_left
	# Impact, forward recovery, raised forearm and wing spread. Keep the
	# guarding silhouette readable after the enemy's weapon trail clears.
	var pose_weights:=Vector4(
		_window(t,.0,.095,.152,.346),
		_window(t,.16,.368,.482,.82),
		_window(t,.024,.174,.472,.763),
		_window(t,.035,.181,.302,.684))
	return pose_weights+_recoil_from*(1.-smoothstep(.0,.095,t))

func _take_hit()->void:
	if recoil_left<=.0:return
	var w:=_recoil_weights()
	var kick:=w.x
	var catch_body:=w.y
	var cover:=w.z
	var flare:=w.w
	if pose!="seat":
		# Leave the flight path and its landing intact.
		neck-=.078*kick
		wing_angle+=.17*flare
		cloth_drag-=.037*kick
		return
	# Keep the pelvis on the cushion and the far hand on the armrest.
	# During a cast the card still owns the striking hand.
	var hand_free:=action==""
	var amount:=1. if hand_free else .46
	lean+=(-.24*kick+.207*catch_body)*amount
	neck+=-.097*kick+.157*catch_body
	wing_angle+=.73*flare-.23*catch_body
	length_k+=.196*flare
	feathers+=-.35*flare+.37*catch_body
	cloth_drag+=-.043*kick+.054*(flare-catch_body)
	if hand_free:
		shoulder_shift+=-.38*kick+.29*catch_body
		elbow_shift-=1.24*cover
		hand_shift+=.27*kick-.14*catch_body
		foreshorten+=.73*catch_body
		hem_shift+=-.35*flare+.24*catch_body
		finger_mix=cover
		fingers_closed=.77*catch_body

func _chair_xf() -> Transform2D:
	if _edict:return Transform2D(.0,Vector2.ONE*.836,.0,Vector2(12.,-9.+1.6*sin(clock*2.25-.31)))
	var z:=.836-.253*step
	var bob:=1.6*sin(clock*2.25-.31)*(1.-step)
	return Transform2D(-.038*step,Vector2.ONE*z,.0,Vector2(12.-168.*step,-9.-66.*step+bob))


# Moonfall. This layer uses the actor and chair in the approved atlas. No
# texture readback or screen snapshot. All values are local, in rig units.
const FALL_SAMPLES := {"seat":[252300622,164440301,71723443,194844059,250461947,233451331,229487362,205329832,180199903,108738315,234623717,87983197,121950560,246488324,53265591,169209084,196551148,213098784,247950865,221289796,204284671,244996972,192831844,195613068,165415582,238889411,252358178,146352231,169532165,236464645,179709119,53416686,237149652,244025211,185956527,83750011,237522461,89727430,228428350,191225315,257381562,150582525,182320759,76380335,264487118,195826091,230906110,235089296,58560746,202109539,191683201,181574953,139130627,98319516,175940269,205138531,234413848,215911786,184115754,226930718,194594445,207259424,234311779,202959424,205075033,203160452,218916849,180613290,158773430,190504313,144981409,159137565,260470856,184239593,193492464,71104829,189751491,217747638,158985406,172442694,164042911,239738312,245137156,197032086,264579194,247393068,223144478,235443954,167587318,231575308,254631320,147061032,149119173,233579212,109864169,257993987,252304801,236472846,144092308,247407976,261320941,152415294,215886229,149808704,71593456,207193855,228681078,235429640,80566428,163191356,231924049,176576744,227576064,74747251,132893235,209525121,77988223,244064653,244188899,155455783,172917826,194175182,91738479,196440307,161007832,252625204,133020103,97015093,235495082,128352436,200563078,177010178,216946048,159949019,234430154,109336913,219603199,132903684,197507511,159173202,234402436,208193121,219999819,185954827,160344502,161236763,202066542,223603064,235552473,235470494,260392039,167594084,241002222,253341106,237514282,124546976,205003458,237457043,215571805,234316501,235573951,235289050,233293943,234641138,180861098,165848302,241455313,193771153,169383399,232743139,75343020,173339882,197893726,256281682,234384911,231565677,242347373,245939544,238310712,145301726,233402140,216454389,234451734,191801143,231316117,96984413,73809297,87851158,234523350,184893626,97013050,238524011,214712868,242345403,239755781,182677715,243049434,229303428,58425165,73275591,129729453,157781285,222067259,256381368,158111215,49780099,252201327,135220281,194858621,158097207,219128952,246054440,238733158,190484834,136466725,238325078,255301116,191274094,80622717,235284953,235577033,215530649,163455523,194906765,175002196,247596442,254319973,241635806,193864150,87812275,261889332,230341781,246095418,167614147,60193140,127184002,206979564,236506784,139917581,178952757,182421812,79567075,217831773,138099353,187785528,260169060,73340083,205198779,128330970,252795220,75351242,235504308,222911792,186125427,176391425,180236915,235517645,59160965,175936082,165440299,154590526,231871843,144209053,74309868,235592375,239224085,234417910,241642115,196789880,206257950,246688988,172043486,210351761,153653410,221159835,196991636,163543324,248985190,177932428,58073441,262439094,234642147,196236659,234976652,201056492,256142617,169131506,229993585,235498153,189220897,228079038,236202243,57007525,148015440,74304741,251506090,76430481,57396522,148350211,204084419,227771635,181887197,256366051,231689443,77103706,237850074,165110914,243850650,236401368,161192365,207286641,134939285,194302152,234456753,137857268,215375093,199607805,233466394,252289467,178132346,61295944,255354308,192459907,181885146,99104081,67833078,222168838,236682964,250643719,242137871,77421875,171832400,80168305,156961049,250460920,161138535,208243938,125000923,142470577,233190902,186529441,222208393,227294714,209858873,201222613,154988773,258828666,183148161,55966102,206270795,235523917,196977751,259682613,196819315,186104991,177901914,183084171,238140791,94012245,188529894,158080584,198916697,128357652,253350324,193755791,236141992,181119480,129224015,152826723,154926864,125491835,63478087,221413637,143224998,187559399,235122080,174757454,167217635,226936879,261656945,169738837,207133272,203972206,224213579,73693547,81536235,156442857,235613909,235599596,217202929,239567424,152857199,188598744,222059664,164043858,84801641,235476670,98040144,193523172,79506637,235554520,129174732,174464265,196358290,74846616,234468067,196439475,159853644,250042911,59085114,168579758,203019360,214877268,186211779,254830853,74156272,84804379,235446028,148382064,92826938,85682383,252170741,248020433,166547052,151251261,162129518,225162707,168304795,186033410,80595230,241941372,66778359,200193833,158250407,187521810,253996236,176033443,237841877,246090610,239492557,184970368,234394110,157719740,235142393,142105661,235374732,234537492,251174270,85868254,162055541,234055016,240923549,205225491,250307123,194774512,250323400,234541760,131762825,183935119,155827296,195485917,131323200,259990811,148454628,189766974,73714037,240789958,179585414,151836144,162998430,235475720,234550962,185960618,266859007,79021434,154915589,227893727,260974912,185263745,77453573,261385405,183433408,221432033,253496675,238538320,175217081,161081452,214269150,201706957,191376463,229046774,81246605,227688821,267994442,252483966,182378692,91868483,204181003,187603507,250805565,230736185,240584892,252369212,251293105,133009877,180027541,185037017,235520683,181555446,117081296,73333925,246078313,250452401,232356624,212434276,236765646,170382643,238756379,154935069,197797635,251317795,231710970,191763952,195487855,265386252,60780321,236131579,185308665,235635386,206157162,251011520,56365757,112276886,53762422,209906907,235228283,165349791,262478249,238260627,134468831,209521188,137824599,150131112,163513904,236571348,251612993,240698799,183187876,245153166,204186889,238311644,204283297,83602630,253255051,233613024,251437444,243791336,235464440,236460613,237827531,168145048,169224266,94930337,230932742,228265358,226677121,163095606,75446426,151705719,253403562,75047176,238797196,227400207,254523824,231919837,144427166,78924135,69943556,61212989,241465650,170479725,154033730,235622123,203187634,226746795,234337977,74426532,243608048,223105593,79259934,234033554,232181229,218554759,228270998,74265909,153001166,256396680,241821140,200961680,174747185,240597168,233454234,181035400,215639236,242901452,223545561,167613530,213477124,177143320,230838658,234375878,207244482,87376199,183008407,248670493],"throne":[103092727,132746100,250252185,96077173,128849422,106307918,71035462,142393151,200071496,253012275,111041091,247314280,16471605,226807891,68803936,249054509,248924328,202523812,133822305,248740945,94042573,202140572,245535086,94134795,192785941,98217651,173460703,210895042,108347902,215437902,237694728,107092175,157432131,75150933,106097014,231446120,230860183,247750922,66606716,29137716,38320535,65587942,216383066,204266307,211917093,91568340,94203394,72932727,201601574,139991385,249869563,181788790,177429713,94179972,134828741,239246455,153941853,66612937,247641238,97132418,192274485,123797790,203612319,133786278,197367045,263088976,202797251,96197040,26395104,215413328,106177849,109367610,87789064,247180786,165557024,247863589,207300032,65570513,83130755,179506721,126479254,96073162,74096474,202216767,196436195,135867142,54058258,90770705,226222546,94146242,70834466,208756105,211055843,81005902,251213025,207985198,93134347,103132483,139324764,88757189,97103250,170622522,226819162,218864330,245028641,250000959,231620201,247839302,90982795,193632794,94159467,88746563,248957217,152828223,80203102,248898119,239210933,92883244,95265185,100295424,133813972,75331413,95241966,260219176,92879280,226738775,65581779,195999400,101346079,166473437,177752970,162365326,231229253,214378053,77099865,247833171,183866526,77138341,248772684,136922845,156120005,81608139,34474605,30217095,156370250,26965858,152976699,130635611,250261039,243428660,247924986,100296320,90840582,82714185,184227450,196358191,205178722,101161333,238946953,205759612,250070277,65587851,153837174,155840847,173536858,96052616,88642322,206975171,255058981,244533643,155100464,86530857,58201748,198124148,20693308,69793234,92036711,197808376,219699766,267838790,262319509,122163455,251278885,136932969,190124262,103282050,84784868,193861603,89006847,229798435,95208965,96117517,203284445,180271946,134844326,186880231,232885661,216373851,111595973,247869004,83129731,109309438,94026140,111354339,247848105,238979015,134831772,173223196,42826226,107406768,71910873,161381020,248784134,82541438,178784506,176627850,248971554,116047685,94963049,201597485,183010548,69843424,171734895,196804461,247668853,259332200,111351237,66642631,112562580,249051468,255681149,116026612,84891981,64690057,212113502,101590567,155313449,225879173,221516907,249071047,112494940,93073029,198088984,204103656,87925545,110428644,39577532,236873355,112477645,70038076,230375144,75135553,249067961,253031522,230818232,71090754,258686640,65748908,60505047,78356388,148341978,43569370,192095754,91012492,138612290,237128151,173501667,156794707,249063924,72950232,186804379,152193389,110522900,238911437,264646806,134841115,164701605,153228610,93104802,155350370,108231896,120075637,198478061,81497961,171115082,198130338,255319848,155324731,247678055,205932749,172990097,80376764,93981992,247657609,94977386,112006005,247837854,244547658,113138388,134841187,132770461,93079177,75112945,250420127,164141378,239260776,73140779,135782157,242616584,127534927,245629191,94192303,64516711,248707210,223500847,239842227,206958138,103264643,165370230,69798376,205687083,201024792,249016087,204144929,187457022,200176238,192023016,109457904,43751737,210552699,112475614,251122444,182160046,173407360,196613843,61940204,176022974,74170034,209870320,111391063,185919605,232958428,214797582,23492130,202022881,65885050,240997319,186027091,133814077,204897582,248922394,248153639,79566266,95615369,215159092,81420218,103285125,106275329,88766983,260218400,184110591,97309219,237919500,61724364,65574608,238121247,187826669,227063263,197672153,104603906,179812922,40336116,192289000,85815142,249054563,249936153,177567976,110891279,93115908,80206266,204855556,196951442,238855498,95774052,249056656,26990912,133424432,154690074,73985512,252024118,112576949,248979711,93935031,197811461,84687189,248810760,211997261,211163363,103653784,247672052,104246783,197709376,195345645,116510180,113514903,72875559,225891472,226891874,222046100,104692005,249879843,134862573,47851755],"rail":[247514488,73580007,94693957,53398363,228674823,195124490,92474658,180553548,209002851,112811468,94629225,208994670,141857575,197310355,149867046,199847267,73985558,90970690,94693671,235862912,242882091,92980603,51755917,102239422,155262693,184798464,69055113,66756123,202279522,264522065,239939994,70517393,242869813,213649782,59442670,101665522,71711372,90651197,79257162,202735942,245743853,197061394,94681572,187926300,234685128,90920438,248573162,94592342,104091890,186534204,100493549,91440620,101111985,251743579,200212856,189221041,97911040,156084792,73212590,104693952,203669334,241868066],"restSleeve":[202837745,256380605,217551420,64089295,251156223,37144890,241712653,142346826,124078808,206938698,80771213,105129732,224813647,115705132,229185004,157625188,213323439,40908029,100903745,255233612,110317423,188416481,162029404,238885397,180406902,228814536,199011038,217242235,238097318,101738077,175704913],"restHand":[147348039,229936638,146154652,250999594,234262314,135846546,173398189,230106407,232000665,243614295,235113932,230952168,228802954,123112502],"strikeUpper":[238406291,239436389,89783570,239301459,80621089,72787399,240243584,44056250,242438118,79559184,74064361,213236506,171050501,241445805,78324274,21528346,239412860,95507373,23695611,202754950,77242772,240228926,246800007,267715055,185008849,239119990,82578768,65699429,204893956,240219800,215528897,227081648],"strikeSleeve":[191672719,85979211,210814662,63718015,120202589,175514179,68238885,176000516,214156884,116728614,62270835,57738840,188442224,76561190,259606842,255456720,262794685,227762958,55927238,264856953,168643839,148624583,149197694,246541001,251209185,175887602,140629850,235001759,209873790,211056274,212116120,260632255,104525011,133768942,249728753,253046439,117167713,260327100,140156229,130770299,233324963,214787443,51554871,149356034,136340225,251758312,154918361,258082552,246977124,264800858,199610882,261751276,139991801,77794873,227603391,251945692,265401023,112867582,144725665,262787584,205962897,229142182,238746142,130704742,265359068,222341836,96730924,64241087,153667901,244380457,241490536,236093039,152828100,127671884],"strikeHand":[238817758,219057846,218895180,230880639,182294367,194352733,233230814,185494049,188305342,233086309,233222492,232960170,230818082,195673013,166674109,174565065,225186467,199956999,169330883],"wing":[167156496,245650848,246048136,206711392,128597226,228117963,244936240,150255317,184025795,221761919,193346026,120176566,188039964,201680428,179778049,244914832,235526617,154578710,151725153,171631715,171169402,243888694,229085754,183166371,250196346,241607960,195330602,233515418,180850373,236455302,213226966,237615381,209235755,152210079,251217256,259241455,110617784,249136501,227073456,180908868,198526413,181530207,241634750,227092363,155687731,218746092,211298025,232340716,156604144,153466611,173274821,245727950,229064912,247009545,200696488,223977420,216653252,159671958,244903257,247025023,243838350,248068467,206232699,211306199,224797973,232126891,253218489,149288658,199714325,241867957,233202112,221798053,192566130,107773320,236575119,121236618,253320835,243823217,201802276,136963177,198792030,247036828,85419974,160957642,254117161,234353033,173283941,157491868,214616490,234470870,224940385,250656563,228166787,247034244,245974408,188085620,233211308,202741294,210141710,238596860,238560442,226041133,114678482,175400520,242785651,173328046,209130388,201751127,235299240,168890173,201814764,147925768,200856432,233221959,240680576,169096704,204078744,243753395,151526611,206778038,227235972,82277303,212398898,202870497],"tail":[239540025,181324426,260754803,84209662,259607832,159017547,151788874,167423492,258444017,214416690,168475943,246062806,93039357,232594042,229824431,235063256,172880508,265950536,157785038,265741129,187426856,87380971,259257252,205111935,166559410,162275055,126558899,251266495,229250760,198983437,212546273,74386862,240956009,156792798,131746062,185685959,214721112,266939716,166631433,167663271,177862468,247080566,127047555,206781407,239506273,259749291,228326076,248210880,184941470,222505826,161371777,168411970,245643142,246640435,261346203,263754861,112880196,159351291,244128269,260156377,254437835,179955006,208484760,258192131,223190570,123186466,265793276,181131996,160032150,199715741,259556468,252837733,266687270,241295299,156771258,130474675,181855161,227260863,150380753,231369025]}
const ASH_SHADER := """
shader_type canvas_item;
render_mode blend_add,unshaded;
// Shared, in the body's own model space. No screen sampling or TIME.
// k=0 body/garments, 1 wings and tail, 2 throne and the front armrest.
uniform float farewell = -1.0;
uniform float quality = 1.0;
float scatter(vec2 v){
    vec3 a=fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
float mist(vec2 v){
    vec2 tile=floor(v),f=fract(v);
    f=f*f*(3.0-2.0*f);
    return mix(mix(scatter(tile),scatter(tile+vec2(1,0)),f.x),
               mix(scatter(tile+vec2(0,1)),scatter(tile+vec2(1,1)),f.x),f.y);
}
float parting(vec2 p,float k){
    float tide=.084*sin(.021*p.x+.009*p.y)+.052*sin(.029*p.y-.015*p.x);
    float base=0.;
    if (k>1.5){
        float h=clamp((-p.y-45.)/895.,0.,1.);
        base=1.78+.89*h+.039*sin(.013*p.x)+tide*.54;
    }else if(k>.5){
        base=.86-.34*smoothstep(52.,336.,abs(p.x+35.))+tide*.87;
    }else{
        float h=clamp((-p.y-95.)/568.,0.,1.);
        float face=1.-smoothstep(46.,148.,length(p-vec2(15.,-623.)));
        base=.55+.79*h-.27*smoothstep(54.,210.,abs(p.x-13.))+.115*face+tide*(1.-.91*face);
    }
    return base+.23*(mist(p*.023)-.5)+.14*(mist(p*.067)-.5);
}
varying vec2 ray;
varying vec4 spark;
varying float flare;
varying float jewel;
vec2 return_path(float u,float side){
    vec2 start=vec2(1.,-529.);
    vec2 crest=vec2(-110.,-897.);
    float a=sin(3.14159265*u);
    float span=sin(5.42*u+.25);
    return mix(start,crest,u)+vec2(a*(165.*span+side*63.),-a*37.*cos(5.8*u+side*.52));
}
void vertex(){
    ray=UV;
    float kind=floor(COLOR.g*4.+.5);
    float b=COLOR.b;
    float r=COLOR.r;
    float q=scatter(VERTEX+.156*r);
    float w=scatter(vec2(VERTEX.y*1.14,VERTEX.x*2.68)+.479);
    float z=scatter(vec2(q,w)*117.);
    float chair=step(1.5,kind);
    float tier=.56+quality*.22;
    float age=farewell-parting(VERTEX,kind)+.029+.052*(q-.5);
    float life=mix(.72+.96*w,.53+.52*w,chair);
    float u=clamp(age/life,.0,1.);
    float lift=u*(1.65-.65*u);
    vec2 rest=VERTEX;
    float is_hero=step(2.5,kind);
    vec2 at=rest;
    float a=0.;
    float size=0.;
    float angle=0.;
    vec3 color=vec3(1.);
    flare=0.;jewel=is_hero;
    if(kind>3.5){
        jewel=0.;
        float v=rest.x, side=rest.y;
        float j=scatter(vec2(v*144.,side));
        float f=1.5*smoothstep(-.015,1.34,(farewell-1.0)*.88);
        float behind=f-v;
        vec2 locus=return_path(v,side);
        float radial=5.+20.*sin(v*3.14)+17.*max(.0,behind);
        at=locus+radial*vec2(q-.5,j-.5)+vec2(-37.,-76.)*max(0.,behind);
        a=smoothstep(-.027,.021,behind)*(1.-smoothstep(.02,.52,behind))*(.60+.40*sin(v*191.+farewell*4.75));
        a*=smoothstep(.0,.21,v)*(1.-smoothstep(.88,1.,v));
        size=9.+9.*j;
        color=mix(vec3(.51,.57,1.),vec3(1.,.82,.59),v);
        if(quality<.1 && j>.52)a=0.;
    }else if(is_hero>.5){
        // A single fixed glint remains on the crown, with no screen flash.
        float awake=smoothstep(.93,1.48,farewell);
        float journey=smoothstep(.0,1.,(farewell-1.0)*.88);
        float head=1.-smoothstep(.0,.31,abs(farewell-1.32));
        float arrive=1.-smoothstep(.0,.26,abs(farewell-2.1));
        float pulse=1.-smoothstep(.0,.31,abs(farewell-2.735));
        float fade=1.-smoothstep(2.82,3.46,farewell);
        float scale=(.38*head+.28*awake+.27*arrive+.72*pulse)*fade;
        a=min(1.,head*.84+awake)*fade;
        at=return_path(journey,0.);
        at.y-=smoothstep(2.69,3.6,farewell)*59.;
        size=219.*scale*tier;
        angle=.13*sin(4.*farewell);
        color=mix(vec3(.58,.83,1.),vec3(1.,.79,.49),journey);
        flare=1.;
    }else{
        float d=(rest.x+52.)*.0029;
        float flow=sin(.007*rest.y+q*1.22+u*2.1);
        // Displace in the direction of the wind, then let the trail disperse.
        float wind=-.45-.8*u;
        float swirl=.6+1.8*z;
        float scatter_x=(q-.5)*(195.+166.*w)+d*172.+flow*89.;
        float angle0=r*6.28318;
        at.x+=wind*(54.+w*162.)*u+scatter_x*lift+(sin(angle0+u*swirl)-sin(angle0))*(15.+28.*z);
        at.y-=lift*(151.+w*289.+z*128.)*(1.-.34*chair)+u*u*52.;
        at.y+=(cos(angle0+u*swirl)-cos(angle0))*(9.+19.*w);
        a=smoothstep(.0,.12,u)*(1.-smoothstep(.34,1.,u));
        a*=.82+.18*cos(10.*u+angle0);
        float big=smoothstep(.834,1.,z);
        float twinkle=pow(max(0.,cos(10.*u+4.*q)),6.);
        flare=big*(.18+.82*twinkle);
        size=(7.4+8.8*r+5.5*b+71.*flare)*(.67+.33*tier);
        angle=big>.0?.18*sin(3.*u):.42+.54*(q-.5);
        a*=.56+.28*b+twinkle*.49+flare*.45;
        if (chair<.5) {
            float carry=smoothstep(.19,.95,u)*(.24+.61*r);
            vec2 sweep=return_path(clamp((farewell-1.0)*.88-.14-.32*q,0.,1.),z>.5?1.:-1.);
            at=mix(at,sweep+vec2((r-.5)*217.,(w-.5)*84.),carry*smoothstep(.87,1.56,farewell));
        }
        float is_warm=max(chair*.69,smoothstep(.75,.93,r));
        vec3 cool=mix(vec3(.384,.319,1.),vec3(.45,.83,1.),q);
        color=mix(cool,vec3(1.,.76,.38),is_warm);
        color=mix(color,vec3(1.,.97,.91),.37*b+.18*flare);
        if(w>min(.99,.45+.275*quality))a=0.;
    }
    float ca=cos(angle),sa=sin(angle);
    vec2 offset=vec2(ca*UV.x-sa*UV.y,sa*UV.x+ca*UV.y);
    spark=vec4(color,a*tier);
    VERTEX=at+offset*(a>.001?size:0.);
}
void fragment(){
    vec2 p=abs(ray);
    float r=length(p);
    float center=exp(-r*r*38.);
    float halo=exp(-r*4.)*(1.-smoothstep(.58,.99,r));
    float beams=exp(-min(p.x,p.y)*90.)*pow(1.-min(1.,r),2.4);
    float diamond=1.-smoothstep(.047,.185,p.x+p.y);
    float line=max(beams,diamond);
    float glow=mix(center*.78+halo*.78,halo*.38+line*1.38,flare);
    if(jewel>.5){
        vec2 t=vec2(p.x,p.y*.65);
        float blade=exp(-min(t.x,t.y)*165.)*max(0.,1.-r);
        float star=1.-smoothstep(.034,.067,t.x*t.y*17.+(t.x+t.y)*.12);
        glow=halo*.75+blade+star;
    }
    vec3 hue=mix(spark.rgb,vec3(1.,.985,.95),min(.88,center+.5*line*flare));
    COLOR=vec4(hue,clamp(glow*spark.a,0.,1.));
}
"""
var ash_t := -1.0
var ash_tier := 1
var ash_sampling := false
var ash_cloud: Node2D
var ash_material: ShaderMaterial
var _origins := PackedVector2Array()
var _labels := PackedColorArray()
var _end_queued := false

func moonfall_begin(t:float,tier:int) -> void:
	cancel()
	recoil_left=.0
	ash_t=t
	ash_tier=tier
	_end_queued=false
	moonfall_tick(.0,t,tier)
	if tracing:print("MOONFALL begin t=",snappedf(t,.001)," tier=",tier," pos=",global_position)

func moonfall_end()->void:
	ash_t=-1.
	ash_sampling=false
	_end_queued=false
	_clear_stardust()
	if is_instance_valid(material):material.set_shader_parameter("farewell",-1.)
	queue_redraw()

func _clear_stardust() -> void:
	_origins.clear()
	_labels.clear()
	if is_instance_valid(ash_cloud):
		ash_cloud.hide()
		ash_cloud.queue_free()
	ash_cloud=null
	ash_material=null

func _set_local_basis() -> void:
	var inverse:=global_transform.affine_inverse()
	material.set_shader_parameter("home",global_position)
	material.set_shader_parameter("basis_inv",Vector4(inverse.x.x,inverse.y.x,inverse.x.y,inverse.y.y))

func moonfall_tick(delta:float,t:float,tier:int) -> void:
	if not is_instance_valid(source) or not source.is_inside_tree():
		cancel()
		return
	if not hidden_source:
		if source.modulate.a>.0001:old_alpha=source.modulate.a
		hidden_source=true
	source.modulate.a=.0
	if ash_tier!=tier:
		if tier<0:_clear_stardust()
		_end_queued=false
		ash_tier=tier
	if _end_queued:return
	ash_t=t
	transform=get_parent().get_global_transform_with_canvas().affine_inverse()*source.get_global_transform_with_canvas()*model_fit
	visible=source.is_visible_in_tree()
	modulate=Color(1.,1.,1.,old_alpha)
	z_index=0
	show_vfx=false
	age=t
	clock+=delta*(1.-smoothstep(.14,.81,t))
	if t<1.94 or delta==.0:_animate()
	_set_local_basis()
	material.set_shader_parameter("farewell",t)
	material.set_shader_parameter("quality",float(tier))
	if tier>=0 and t>=.28 and t<2.96 and not is_instance_valid(ash_cloud):
		ash_sampling=true
	if is_instance_valid(ash_material):
		ash_material.set_shader_parameter("farewell",t)
		ash_material.set_shader_parameter("quality",float(tier))
	if t>=3.64:
		ash_sampling=false
		_clear_stardust()
		_end_queued=true
		if tracing:print("MOONFALL finish tier=",tier)
	queue_redraw()

func _farewell_pose() -> void:
	# Recoil before the exhale. The left hand keeps its contact with the
	# armrest; elbow, eyelids, cloth, feathers and the two wing joints lag.
	var t:=ash_t
	var hit:=smoothstep(.0,.069,t)*(1.-smoothstep(.105,.36,t))
	var bow:=smoothstep(.12,.59,t)
	var rest:=smoothstep(.38,.91,t)
	var fold:=smoothstep(.13,.60,t)
	var open:=smoothstep(.015,.242,t)*(1.-smoothstep(.29,.74,t))
	eyelid=clampf(.73*hit+smoothstep(.105,.345,t),.0,1.)
	lean+=-.103*hit+.142*bow-.019*rest
	neck+=-.062*hit+.197*smoothstep(.19,.59,t)-.024*rest
	belly+=Vector2(4.*bow,6.*bow-2.*hit)
	shoulder_shift-=.109*bow
	elbow_shift+=.155*bow
	hand_shift+=.211*rest
	hem_shift+=-.07*hit+.12*rest
	wing_angle+=.647*open-.36*fold
	length_k+=.254*open
	feathers+=-.43*open+.47*fold
	cloth_drag+=-.041*hit+.033*bow-.082*smoothstep(.44,1.18,t)

func _grain(p:Vector2,k:int,sample_code:int) -> void:
	var index:=_origins.size()
	_origins.append(p)
	_labels.append(Color(float((index*89)%251)/250.,float(k)*.25,float(sample_code>>20)/255.,1.))

func _grain_rigid(id:String,xf:Transform2D) -> void:
	if not FALL_SAMPLES.has(id):return
	var b:Array=PARTS[id]
	var origin:=Vector2(b[4],b[5])
	var extent:=Vector2(b[6],b[7])
	var layer:=2 if id=="throne" or id=="rail" else 0
	for code:int in FALL_SAMPLES[id]:
		var uv:=Vector2(code&1023,(code>>10)&1023)*.0009765625
		_grain(xf*(origin+uv*extent),layer,code)

func _grain_mesh(id:String,points:PackedVector2Array) -> void:
	if not FALL_SAMPLES.has(id):return
	var dims:Vector2i
	match id:
		"seat":dims=Vector2i(39,49)
		"strikeSleeve":dims=Vector2i(15,10)
		"wing":dims=Vector2i(14,9)
		"tail":dims=Vector2i(96,6)
		_:return
	var layer:=1 if id=="wing" or id=="tail" else 0
	for code:int in FALL_SAMPLES[id]:
		var grid:=Vector2(code&1023,(code>>10)&1023)*Vector2(dims)*.0009765625
		var i:=int(grid.y)*(dims.x+1)+int(grid.x)
		var u:=grid.x-floorf(grid.x)
		var v:=grid.y-floorf(grid.y)
		var p:=points[i].lerp(points[i+1],u)
		var q:=points[i+dims.x+1].lerp(points[i+dims.x+2],u)
		_grain(p.lerp(q,v),layer,code)

func _release_grains() -> void:
	ash_sampling=false
	# The last light is the star from the crest, in the throne's own coordinates.
	_grain(_chair_xf()*Vector2(-146.,-1062.),3,230<<20)
	# Trails follow the same star and carry the last light into the moon.
	for i in 162:
		_grain(Vector2(float(i%81)/80.,-1. if i<81 else 1.),4,(i%27)<<20)
	var field:=Node2D.new()
	field.name="AstraMoonDust"
	var dust_shader:=Shader.new()
	dust_shader.code=ASH_SHADER
	ash_material=ShaderMaterial.new()
	ash_material.shader=dust_shader
	ash_material.set_shader_parameter("farewell",ash_t)
	ash_material.set_shader_parameter("quality",float(ash_tier))
	field.material=ash_material
	ash_cloud=field
	field.draw.connect(_draw_grains)
	add_child(field)
	if tracing:print("MOONFALL grains ",_origins.size())

func _draw_grains() -> void:
	if _origins.is_empty() or not is_instance_valid(ash_cloud):return
	var points:=PackedVector2Array()
	var tex:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var corners:=[Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]
	for j in _origins.size():
		var first:=points.size()
		for c:Vector2 in corners:
			points.append(_origins[j])
			tex.append(c)
			colors.append(_labels[j])
		indices.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))
	RenderingServer.canvas_item_add_triangle_array(ash_cloud.get_canvas_item(),indices,points,colors,tex)

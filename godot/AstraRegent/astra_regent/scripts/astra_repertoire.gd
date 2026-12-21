extends Node2D
# One softly retired scene per actual play. _events only contains real contacts.
# All coordinates use the actor's decor canvas. No game clock or gameplay writes.
const STATES := preload("res://astra_regent/scripts/astra_rp_states.gd")
const VISTA := preload("res://astra_regent/scripts/astra_rp_v2_vista.gd")
const BIRTH := preload("res://astra_regent/scripts/astra_rp_v2_birth.gd")
const NOVA := preload("res://astra_regent/scripts/astra_rp_v3_score.gd")
const FIELD := preload("res://astra_regent/scripts/astra_rp_v3_field.gd")
const EMBLEMS := preload("res://astra_regent/vfx/rp_emblems.png")
const BLADE := preload("res://astra_regent/ui/sovereign_blade.png")
const MAUL := preload("res://astra_regent/vfx/sig_astral_maul.png")
const CROWN := preload("res://astra_regent/vfx/sig_court_crown.png")
const GATE := preload("res://astra_regent/vfx/sig_court_gate.png")
const GALAXY := preload("res://astra_regent/vfx/rp_spiral.png")
const MOON := preload("res://astra_regent/vfx/sig_eclipse_moon.png")
const WING := preload("res://astra_regent/vfx/sig_eclipse_wing.png")
const CLOUDS := preload("res://astra_regent/vfx/sig_firmament.png")
const STARS := preload("res://astra_regent/vfx/sig_stardust.png")
const PALM := Vector2(66.,-189.)
const DIAL := Vector2(0.,-177.)
const GOLD := Color("ffcb65")
const PALE := Color("fff0be")
const FIRE := Color("ff7432")
const ROSE := Color("f985c8")
const MINT := Color("69ffda")
const ICE := Color("79e9ff")
const BLUE := Color("4788ff")
const PURPLE := Color("9063ef")
const LILAC := Color("d7abff")
const RED := Color("e7395d")
const DEEP := Color("171332")
const NIGHT := Color("080a22")
const WHITE := Color("feffff")

const SKY_CODE := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform sampler2D motes : source_color,filter_linear,repeat_disable;
uniform vec3 tint;
uniform vec2 pole;
uniform float clock;
uniform float power;
uniform float strength;
uniform float code;
void fragment(){
    vec2 p=UV;
    vec2 d=(p-pole)*vec2(2.55,1.);
    float r=length(d);
    float a=atan(d.y,d.x+.0001);
    vec2 uv=(p-.5)*.82+.5;
    uv+=vec2(.025*clock,-.016*clock)+.058*power*d*exp(-r*2.);
    vec3 n=texture(TEXTURE,uv).rgb;
    vec3 b=texture(TEXTURE,vec2(1.-uv.x,.46+.23*cos(uv.y*4.+n.b+clock))).rgb;
    float m=dot(n,vec3(.45,.61,.48));
    vec4 dust=texture(motes,(p-.5)*.93+.5+vec2(-.012,.025)*clock);
    vec3 haze=tint*pow(max(0.,m),1.48);
    vec3 col=vec3(.019,.024,.089)+n*.56+haze*.97;
    float bloom=exp(-r*3.4)*(.26+.83*power);
    if(code==1.){
        float twist=d.x+.23*sin(4.*d.y-1.8*clock)+.18*n.r;
        vec3 charge=mix(vec3(.08,.7,1.),vec3(.96,.18,.92),smoothstep(-.29,.42,twist));
        float ring=exp(-abs(r-.77*mod(clock*.8,1.))*20.);
        col=vec3(.03,.03,.14)+n*.37+charge*(m*.94+bloom+.28*ring);
    }else if(code==2.){
        float wall=pow(max(.001,dot(b,vec3(.29,.69,.62))),1.6);
        float rays=pow(.5+.5*cos(13.*a+11.*m-clock*1.3),9.)*exp(-r*2.05)*(.3+.9*m);
        col=vec3(.045,.019,.14)+n*vec3(.83,.41,1.25)+vec3(.52,.21,1.)*wall;
        col+=vec3(1.,.81,.39)*(bloom+rays*(.32+power));
    }else if(code==3.){
        float dune=pow(.5+.5*sin(33.*d.x+9.*d.y+clock*.72+3.*n.b),5.);
        col=vec3(.088,.044,.052)+vec3(1.,.48,.23)*(m*.9+bloom)+.24*b;
        col+=vec3(.26,.19,.081)*dune*(.6+m);
    }else{
        float spiral=pow(.5+.5*cos(a*2.+r*11.+clock*1.4-.6*n.b),4.);
        col+=tint*(bloom+.27*spiral*exp(-r*1.85))+.26*b;
    }
    col+=dust.rgb*dust.a*(.61+.38*sin(p.y*211.+p.x*57.+clock*4.));
    float alpha=smoothstep(.016,.13,p.y)*(1.-smoothstep(.56,.99,p.y+.09*(.32-m)));
    COLOR=vec4(col,alpha*strength);
}
"""
static var _shader: Shader
static var _glow: GradientTexture2D
# Every score has its own actor, attack point, palette, scale and sky.
# [animation, track seconds, release seconds, tint, scale, sky, afterglow]
const BOOK := {
	"astral_pulse":["card/cosmic",1.04,.12,ICE,"large",1,1.18,0],
	"celestial_might":["attack_star",.88,.18,GOLD,"large",2,1.30,1],
	"heavenly_drill":["attack_melee",.74,.15,MINT,"large",3,1.24,2],
	"solar_strike":["attack_star",.88,.18,Color("ffba39"),"medium",0,1.13,3],
	"shining_strike":["attack_melee",.74,.15,Color("b4f1ff"),"medium",0,1.13,4],
	"radiate":["card/cosmic",1.04,.12,Color("ffde80"),"large",4,1.51,5],
	"cloak_of_stars":["card/guard",.86,.12,Color("80efcd"),"small",0,.724,6],
	"particle_wall":["card/guard",.86,.12,Color("87efff"),"medium",0,1.05,7],
	"neutron_aegis":["card/cosmic",1.04,.12,Color("bccfff"),"persistent",0,1.01,8],
	"big_bang":["card/cosmic",1.04,.12,Color("ffe196"),"large",5,1.51,9],
	"supermassive":["card/void",1.,.12,Color("ff9a4c"),"large",0,2.08,10],
	"quasar":["card/cosmic",1.04,.12,Color("68d5ff"),"medium",6,1.13,11],
	"beat_into_shape":["attack_forge",.86,.2,Color("ffa462"),"medium",0,1.13,12],
	"wrought_in_war":["attack_forge",.86,.2,Color("ff8037"),"medium",0,1.13,13],
	"bulwark":["card/guard",.86,.12,Color("ffd287"),"medium",0,1.13,14],
	"refine_blade":["attack_forge",.86,.2,Color("71eafe"),"medium",0,1.13,15],
	"seeking_edge":["attack_forge",.86,.2,Color("b9ceff"),"medium",0,1.13,16],
	"parry":["card/guard",.86,.12,Color("ffefc4"),"persistent",0,1.01,17],
	"summon_forth":["card/decree",.86,.10,Color("76deff"),"medium",0,1.13,18],
	"conqueror":["card/decree",.86,.10,Color("ff7073"),"large",7,1.51,19],
	"sword_sage":["attack_forge",.86,.2,Color("dfc9ff"),"persistent",0,1.01,20],
	"furnace":["attack_forge",.86,.2,Color("ff7d2a"),"persistent",0,1.01,21],
	"the_smith":["attack_forge",.86,.2,Color("ffd371"),"large",3,1.51,22],
	"hammer_time":["attack_forge",.86,.2,Color("c6a1ff"),"persistent",0,1.01,23],
	"begone":["card/decree",.86,.10,Color("8cfcff"),"small",0,0.65,24],
	"charge":["card/decree",.86,.10,Color("ffb970"),"medium",0,1.13,25],
	"guards":["card/guard",.86,.12,Color("80baff"),"medium",0,1.13,26],
	"alignment":["cast",.88,.1,Color("a5efff"),"small",0,0.65,27],
	"convergence":["card/cosmic",1.04,.12,Color("77c6ff"),"medium",0,1.13,28],
	"hidden_cache":["cast",.88,.1,Color("fac471"),"medium",0,1.13,29],
	"glow":["card/cosmic",1.04,.12,Color("ffc483"),"medium",0,1.13,30],
	"glimmer":["cast",.88,.1,Color("c3ff91"),"small",0,0.65,31],
	"glitterstream":["card/guard",.86,.12,Color("acbeff"),"medium",0,1.13,32],
	"photon_cut":["attack_melee",.74,.15,Color("84efff"),"small",0,0.65,33],
	"crescent_spear":["attack_star",.88,.18,Color("a3c5ff"),"medium",0,1.08,34],
	"devastate":["card/void",1.,.12,Color("f997da"),"large",8,1.51,35],
	"bombardment":["attack_star",.88,.18,Color("ff913e"),"medium",0,1.13,36],
	"collision_course":["attack_melee",.74,.15,Color("94cfff"),"medium",0,1.13,37],
	"crash_landing":["attack_star",.88,.18,Color("ffb069"),"large",2,1.51,38],
	"guiding_star":["attack_star",.88,.18,Color("9bdaff"),"small",0,0.65,39],
	"hegemony":["attack_melee",.74,.15,Color("ffc672"),"medium",0,1.13,40],
	"make_it_so":["attack_melee",.74,.15,Color("ffebb4"),"small",0,0.65,41],
	"crush_under":["attack_star",.88,.18,Color("c3b4ff"),"medium",0,1.13,42],
	"know_thy_place":["card/decree",.86,.10,Color("f4807a"),"medium",0,1.13,43],
	"monarchs_gaze":["card/decree",.86,.10,Color("ff7d9a"),"persistent",0,1.01,44],
	"genesis":["card/cosmic",1.04,.12,Color("ffe2a1"),"persistent",5,1.01,45],
	"pillar_of_creation":["card/cosmic",1.04,.12,Color("ffca6c"),"persistent",0,1.64,46],
	"arsenal":["attack_forge",.86,.2,Color("ffc962"),"persistent",0,1.01,47],
	"the_sealed_throne":["card/decree",.86,.10,Color("ffd26c"),"persistent",8,1.01,48],
	"tyranny":["card/void",1.,.12,Color("d783ff"),"persistent",6,1.01,49],
	"monologue":["card/decree",.86,.10,Color("ffe4b9"),"persistent",0,1.01,50],
	"gather_light":["card/guard",.86,.12,Color("ffeb9c"),"small",0,0.65,51],
	"child_of_the_stars":["card/cosmic",1.04,.12,Color("94dfff"),"persistent",0,1.01,52],
	"patter":["card/guard",.86,.12,Color("efb6ff"),"small",0,0.65,53],
	"reflect":["card/guard",.86,.12,Color("91e5ff"),"persistent",0,1.01,54],
	"i_am_invincible":["card/guard",.86,.12,Color("ffe77f"),"large",4,1.51,55],
	"cosmic_indifference":["card/void",1.,.12,Color("94b9ff"),"small",0,0.65,56],
	"bundle_of_joy":["cast",.88,.1,Color("ffa5de"),"medium",0,1.13,57],
	"spectrum_shift":["card/cosmic",1.04,.12,Color("5ceada"),"persistent",0,1.01,58],
	"manifest_authority":["card/decree",.86,.10,Color("ffbd71"),"medium",0,1.13,59],
	"prophesize":["cast",.88,.1,Color("bba1ff"),"small",0,0.65,60],
	"foregone_conclusion":["cast",.88,.1,Color("99e8fe"),"medium",0,1.13,61],
	"decisions_decisions":["card/decree",.86,.10,Color("ffa7ee"),"medium",0,1.13,62],
	"pale_blue_dot":["card/void",1.,.12,Color("87bbff"),"persistent",0,1.01,63],
	"terraforming":["card/guard",.86,.12,Color("8ef8af"),"medium",0,1.13,64],
	"resonance":["cast",.88,.1,Color("e6aeff"),"medium",0,1.13,65],
	"royal_gamble":["cast",.88,.1,Color("ffd663"),"small",0,0.65,66],
	"spoils_of_battle":["attack_forge",.86,.2,Color("ffb15c"),"medium",0,1.13,67],
	"royalties":["card/decree",.86,.10,Color("ffe290"),"persistent",0,1.01,68],
	"constellation":["card/cosmic",1.04,.12,Color("a6dfff"),"medium",0,1.13,69],
	"largesse":["card/decree",.86,.10,Color("f9a7bd"),"medium",0,1.13,70],
	"tutor":["card/decree",.86,.10,Color("ffeb9e"),"small",0,0.65,71],
	"plot":["card/cosmic",1.04,.12,Color("c9dbff"),"persistent",0,1.01,72],
}

static func profile(card_id: String) -> Dictionary:
	if not BOOK.has(card_id):
		return {}
	var v: Array=BOOK[card_id]
	var ink: Color=Color(NOVA.CUES[card_id].tint) if NOVA.CUES.has(card_id) else v[3]
	return {"anim":v[0],"duration":v[1],"prep":v[2],"color":ink,"scale":v[4]}

var _persistent := false
var _index := 0
var _mode := ""
var _clock := 0.
var _land := -1.
var _live := 0.
var _hits := 0
var _steps := 0
var _tier := 1
var _compact := false
var _expired := false
var _stop := 1.2
var _retired := -1.
var _done := false
var _rest := .65
var _last := -1.
var _power := 0.
var _size := 1.
var _aim := Vector2.ZERO
var _side := 1.
var _sky: TextureRect
var _back: Node2D
var _mat: ShaderMaterial
var _ink := WHITE
var _tag := ""
var _events: Array[Dictionary]=[]
var _signals: Dictionary={}
var _vantage := Vector2.ZERO
var _horizon := Vector2.ZERO
var _flash := 0.
var _vista: Node2D
var _birth: Node2D
var _nova: Node2D
var _confirmed_at := {}
var _born: Array[float]=[]
var _vista_host: WeakRef
var _read_hand: Callable
var _wall_trace := 0

func observe_hand(read_hand: Callable,key: int,trace: bool) -> void:
	if _expired or _retired>=0. or _mode!="particle_wall" or _compact:
		return
	_read_hand=read_hand
	_wall_trace=key if trace else 0

func setup(card_id: String, aim: Vector2, tier: int,compact: bool,back: Control) -> void:
	_mode=card_id
	_aim=aim
	_tier=clampi(tier,0,2)
	_compact=compact
	if not BOOK.has(_mode):
		abort()
		return
	var card: Array=BOOK[_mode]
	_index=card[7]
	_ink=card[3]
	_tag=card[4]
	_rest=card[6]
	_size=[.73,.89,1.][_tier]
	_stop=1.45 if _tag=="large" else _rest+.25
	if _glow==null:
		var stops := Gradient.new()
		stops.offsets=PackedFloat32Array([0.,.09,.24,.53,.79,1.])
		stops.colors=PackedColorArray([WHITE,Color(1,1,1,.8),Color(1,1,1,.49),Color(1,1,1,.122),Color(1,1,1,.022),Color(1,1,1,0.)])
		_glow=GradientTexture2D.new()
		_glow.width=144
		_glow.height=144
		_glow.gradient=stops
		_glow.fill=GradientTexture2D.FILL_RADIAL
		_glow.fill_from=Vector2(.5,.5)
		_glow.fill_to=Vector2(1.,.5)
	var xf := get_global_transform_with_canvas()
	var vp := get_viewport_rect().size
	var q := xf*aim
	_side=1. if q.x>vp.x*.74 else -1.
	_vantage=xf.affine_inverse()*Vector2(clampf(q.x,vp.x*.65,vp.x*.84),vp.y*.253)
	_horizon=xf.affine_inverse()*(vp*Vector2(.51,.236))
	if compact:
		_stop=.36
	elif NOVA.CUES.has(_mode):
		_rest=float(NOVA.CUES[_mode].tail)
		_ink=Color(NOVA.CUES[_mode].tint)
		_stop=_rest+.22
		if _mode=="prophesize":_stop=maxf(_stop,2.28)
		if is_instance_valid(back):
			_vista_host=weakref(back)
	elif VISTA.supports(_mode):
		_stop=_rest+.22
		if is_instance_valid(back):
			_vista_host=weakref(back)
	elif is_instance_valid(back) and _tier>0 and card[5]>0:
		_sky=TextureRect.new()
		_sky.name="AstraRepertoireSky_"+str(get_instance_id())
		_sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_sky.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		_sky.texture=CLOUDS
		if _shader==null:
			_shader=Shader.new()
			_shader.code=SKY_CODE
		_mat=ShaderMaterial.new()
		_mat.shader=_shader
		_mat.set_shader_parameter("tint",Vector3(_ink.r,_ink.g,_ink.b))
		_mat.set_shader_parameter("motes",STARS)
		_mat.set_shader_parameter("code",float(card[5]))
		_sky.material=_mat
		_sky.hide()
		back.add_child(_sky)
		_back=Node2D.new()
		_sky.add_child(_back)
		_back.draw.connect(_rear)
	_update_canvas()

func impact(where: Vector2,foot: Vector2,step: int,primary: bool) -> void:
	if _expired or _retired>=0.:
		return
	if _land<0.:
		_land=_clock
	_hits+=1
	if primary:
		_steps+=1
		_power=1.
	_last=_clock
	if not _compact:
		_stop=_clock+_rest
		_events.append({"p":where,"foot":foot,"step":step,"main":primary,"at":_clock})
		if _events.size()>28:
			_events.pop_front()

func confirm(event: String,amount: int) -> void:
	if _expired or _retired>=0. or amount<=0:
		return
	_signals[event]=int(_signals.get(event,0))+amount
	_confirmed_at[event]=_clock
	if event=="deferred" and _mode=="decisions_decisions":_stop=_clock+.711
	if _mode=="prophesize" and event=="draw" and not _compact:
		_stop=maxf(_stop,_clock+2.04)
	if event=="transform" and not _compact and _mode in ["charge","guards","begone"]:
		_stop=maxf(_stop,_clock+1.14)
	if event=="trigger":
		_clear_sky()
		_stop=.78
		if _mode=="arsenal" and not _compact:
			_signals["vault_count"]=int(_signals.get("vault_count",0))+1
			_stop=_clock+.934
			if OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":
				print("ASTRA_VAULT flash node=",get_instance_id()," index=",_signals["vault_count"]," amount=",amount," at=",_clock)
		if _mode=="pillar_of_creation" and not _compact:
			_signals["blooms"]=int(_signals.get("blooms",0))+1
			_born.append(_clock)
			if _born.size()>5:
				_born.pop_front()
			_stop=_clock+(.96 if _tier==0 else 1.26)
	_flash=_clock
	_power=1.
	if not _compact and event!="trigger":
		_stop=maxf(_stop,_clock+.59)

func finish() -> void:
	if _done or _expired:
		return
	_done=true
	if not _compact and _land<0. and not _signals.has("trigger"):
		_stop=minf(_stop,_clock+_rest)

func retire() -> void:
	if _retired<0.:
		_retired=_clock

func abort() -> void:
	if _expired:
		return
	_expired=true
	if is_instance_valid(_vista):
		_vista.call("clear")
	if is_instance_valid(_birth):
		_birth.call("clear")
	if is_instance_valid(_nova):
		_nova.call("clear")
	hide()
	if is_instance_valid(_sky):
		_sky.hide()
	set_process(false)
	queue_free()

func _exit_tree() -> void:
	_clear_sky()

func _process(delta: float) -> void:
	_clock+=delta
	if _persistent:
		queue_redraw()
		return
	_power=maxf(0.,_power-delta*3.9)
	while not _events.is_empty() and _clock-float(_events[0].at)>1.58:
		_events.pop_front()
	if _mode=="glimmer" and not _compact and _retired<.0 and not _done and _signals.has("draw") and not _signals.has("move"):
		_stop=maxf(_stop,_clock+1.112)
	var limit := minf(_stop,_retired+.19) if _retired>=0. else _stop
	if _clock>=limit:
		abort()
		return
	if _read_hand.is_valid() and _done and _retired<0. and _clock<limit-.18:
		if _read_hand.call():
			_read_hand=Callable()
			_signals["move"]=1
			_signals["return_time"]=_clock
			if _wall_trace>0:
				print("ASTRA_RP confirm particle_wall move amount=1 key=",_wall_trace," time=",_clock)
	_live=smoothstep(.0,.064,_clock)*(1.-smoothstep(maxf(.071,limit-minf(.39,_rest*.53)),limit,_clock))
	modulate.a=_live
	if not _born.is_empty():
		if not is_instance_valid(_birth):
			_birth=BIRTH.new()
			add_child(_birth)
			_birth.call("start",_tier,_glow,_vista_host.get_ref() if _vista_host!=null else null)
		_birth.call("step",_clock,_live,_born,int(_signals["blooms"]))
	elif not _compact and NOVA.CUES.has(_mode):
		if not is_instance_valid(_nova):
			var cue: Dictionary=NOVA.CUES[_mode]
			if NOVA.CASTS.has(_mode) and not _signals.has("trigger") and not _signals.has("deferred"):
				cue=NOVA.CASTS[_mode]
			_nova=NOVA.GROUPS[cue.group].new()
			add_child(_nova)
			_nova.call("start",_mode,_tier,_glow,_vista_host.get_ref() if _vista_host!=null else null,cue,_signals)
		_nova.call("sync",_clock,_land,_aim,_signals,_confirmed_at,_events,_steps,_last,_live,limit,_done)
	elif not _compact and VISTA.supports(_mode) and not _signals.has("trigger") and not _signals.has("deferred"):
		if not is_instance_valid(_vista):
			_vista=VISTA.new()
			add_child(_vista)
			_vista.call("start",_mode,_tier,_glow,_vista_host.get_ref() if _vista_host!=null else null)
		_vista.call("step",_clock,_land,_aim,_signals,_events,_live,limit)
	_update_canvas()
	queue_redraw()

func _update_canvas() -> void:
	if not is_instance_valid(_sky):
		return
	var layer := _sky.get_parent() as Control
	if not is_instance_valid(layer) or layer.size.x<1. or layer.size.y<1.:
		return
	_sky.size=layer.size*Vector2(1.,.71)
	var base := _sky.get_global_transform_with_canvas().affine_inverse()*get_global_transform_with_canvas()
	var p := base*_vantage
	_mat.set_shader_parameter("pole",p/_sky.size)
	_mat.set_shader_parameter("clock",_clock)
	_mat.set_shader_parameter("power",_power)
	_mat.set_shader_parameter("strength",_live*(.68 if _tier==1 else .9))
	_sky.visible=_live>.003
	_back.transform=base
	_back.modulate.a=_live
	_back.queue_redraw()

func _orb(node: Node2D,p: Vector2,r: Vector2,c: Color,a: float) -> void:
	if a>.005 and r.x>.25 and r.y>.25:
		node.draw_texture_rect(_glow,Rect2(p-r,2.*r),false,Color(c,minf(1.,a)))

func _spark(node: Node2D,p: Vector2,r: float,angle: float,c: Color,a: float) -> void:
	if a<.005 or r<.38:
		return
	var x := Vector2.from_angle(angle)*r
	var y := x.orthogonal()*.81
	var f := (x+y)*.115
	var g := (x-y)*.115
	node.draw_colored_polygon(PackedVector2Array([p+x,p+f,p+y,p-g,p-x,p-f,p-y,p+g]),Color(c,a))
	node.draw_circle(p,r*.146,Color(WHITE,a))

func _orbit(node: Node2D,p: Vector2,r: Vector2,angle: float,c: Color,a: float,w: float,start: float=0.,arc: float=TAU) -> void:
	if minf(r.x,r.y)<.5 or a<.005 or arc<.02:
		return
	var pts := PackedVector2Array()
	var n := maxi(7,ceili(arc*13.5))
	for j in range(n+1):
		pts.append(p+(Vector2.from_angle(start+arc*float(j)/n)*r).rotated(angle))
	node.draw_polyline(pts,Color(c,a),w,true)

func _ray(node: Node2D,s: Vector2,p: Vector2,c: Color,w: float,a: float) -> void:
	if a<.004 or w<.1 or s.distance_squared_to(p)<.05:
		return
	node.draw_line(s,p,Color(c,.12*a),w*4.3,true)
	node.draw_line(s,p,Color(c,.45*a),w*2.,true)
	node.draw_line(s,p,Color(WHITE,a),w*.56,true)

func _stone(node: Node2D,p: Vector2,r: float,angle: float,c: Color,a: float) -> void:
	if r<.5 or a<.006:
		return
	var x := Vector2.from_angle(angle)*r
	var y := x.orthogonal()*.63
	var A := p-x
	var B := p+x*.42-y
	var C := p+x*.92+y*.16
	var D := p-x*.09+y*.83
	node.draw_colored_polygon(PackedVector2Array([A,B,C,D]),Color(NIGHT,a))
	node.draw_colored_polygon(PackedVector2Array([A,B,p]),Color(c,a*.56))
	node.draw_colored_polygon(PackedVector2Array([p,B,C]),Color(c,a*.31))
	node.draw_line(A,B,Color(c,a),maxf(1.,r*.095),true)

func _bolt(node: Node2D,s: Vector2,e: Vector2,c: Color,seed_value: float,w: float,alpha: float) -> void:
	if alpha<.008:
		return
	var q := s.direction_to(e).orthogonal()
	var prev := s
	for i in range(1,14):
		var f := float(i)/13.
		var nxt := s.lerp(e,f)+q*(sin(i*73.811+seed_value*39.53)*34.+cos(i*29.256+seed_value)*10.)*sin(f*PI)
		_ray(node,prev,nxt,c,w*(1.-f*.45),alpha)
		if i%5==3:
			node.draw_line(nxt,nxt+q*43.+Vector2(31.,19.),Color(c,.69*alpha),w*.45,true)
		prev=nxt

func _rear() -> void:
	if _expired or not is_instance_valid(_back):
		return
	var t := _clock
	if _mode=="astral_pulse":
		for i in range(24):
			var q := float(i)*2.39996+.21*t
			var p := DIAL+Vector2.from_angle(q)*Vector2(303.+51.*sin(i*11.9),223.+56.*sin(i*3.14+t))
			var color := ICE if p.x<0. else ROSE
			_stone(_back,p,7.+fposmod(71.19*i,34.),t*.48+q,color,.93)
		_orb(_back,DIAL,Vector2.ONE*355.*_size,BLUE,.69)
		for j in range(2):
			var ca := ICE if j==0 else ROSE
			var r := (210.+_power*33.+17.*j)*_size
			_orbit(_back,DIAL,Vector2.ONE*r,0.,ca,.15,19.,PI*j-.28,PI)
			_orbit(_back,DIAL,Vector2.ONE*r,0.,ca,.94,3.9,PI*j-.28,PI)
	elif _mode=="celestial_might":
		_orb(_back,_vantage,Vector2(216.,138.),GOLD,.44+.48*_power)
		for j in range(3):
			var turn := t*(.5+j*.14)*(-1. if j==1 else 1.)
			var d := Vector2(134.+j*41.,46.+j*18.)*_size
			for i in range(5):
				var a := TAU*i/5.+turn
				_orbit(_back,_vantage,d,-.18+j*.21,PALE,.7,2.,a,1.01)
				var p := _vantage+(Vector2.from_angle(a)*d).rotated(-.18+j*.21)
				_spark(_back,p,9.+4.*j,a,WHITE,.89)
		_spark(_back,_vantage,56.+_power*32.,-.16,PALE,.92)
		for i in range(3+_tier):
			var p := _horizon+Vector2((i-2)*330.,-72.-float(i%2)*61.)
			var alpha := pow(maxf(0.,cos(t*11.3+i*23.3)),5.)*(.53+.31*_power)
			_bolt(_back,p,p+Vector2(114.*sin(i*9.73),239.),LILAC,float(i)+floor(t*11.3)*.36,3.4,alpha)
	elif _mode=="heavenly_drill":
		for i in range(8):
			var p := _horizon+Vector2((i-3.5)*246.,-36.+38.*cos(i*8.5))
			var v := Vector2(39.+14.*sin(i*3.4),254.)
			for j in range(6):
				_stone(_back,p+v*.5+Vector2(sin(j*14.+i)*26.,float(j)*12.+12.*cos(t*2.+i)),13.-j*1.6,i+t*.52,GOLD,.65-.071*j)
			_back.draw_rect(Rect2(p-v*.5,v),Color(NIGHT,.52))
			_back.draw_rect(Rect2(p-v*.5-Vector2(6.,10.),Vector2(v.x+12.,19.)),Color(GOLD,.56))
			for j in range(5):
				_back.draw_line(p-v*.5+Vector2(6.+j*7.,19.),p+Vector2(-v.x*.5+6.+j*7.,125.),Color(GOLD,.46),1.5,true)
			_orbit(_back,p+Vector2(122.,-119.),Vector2(123.,136.),0.,GOLD,.39,23.,PI,PI)
			_orbit(_back,p+Vector2(122.,-119.),Vector2(136.,150.),0.,PALE,.64,2.,PI,PI)

func _draw() -> void:
	if _expired or _live<.004:
		return
	if _persistent:
		STATES.badge(self,_mode,_clock,_ink)
		return
	if not _compact and NOVA.CUES.has(_mode):
		return
	if _signals.has("deferred"):
		var progress := smoothstep(.0,.62,_clock)
		var signal_point := DIAL+Vector2(90.*sin(PI*progress),-137.+88.*progress)
		_badge(signal_point,53.*sin(PI*progress),.89)
		_path(signal_point,PALM,Vector2(42.,-61.),progress,_ink,16.,.94)
		return
	if _signals.has("trigger"):
		if not _born.is_empty():
			return
		STATES.trigger(self,_mode,_clock,int(_signals.trigger),_ink)
		return
	if _compact:
		_orb(self,PALM,Vector2.ONE*64.,_ink,.68)
		_spark(self,PALM,23.,_clock,_ink,1.)
		return
	if VISTA.supports(_mode):
		return
	match _mode:
		"astral_pulse": _pulse()
		"celestial_might": _thunder()
		"heavenly_drill": _drill()
		_:
			if _index<12:
				_celestial()
			elif _index<24:
				_metal()
			elif _index<33:
				_court()
			elif _index<45:
				_judgement()
			elif _index<57:
				_sanctuary()
			else:
				_oracle()
			_contacts()

func _pulse() -> void:
	var t := _clock
	var lift := smoothstep(.0,.16,t)
	for k in range(2):
		var angle := .46 if k==0 else -.53
		var color := ICE if k==0 else ROSE
		var radii := Vector2(299.+18.*_power,67.+12.*_power)*_size*lift
		_orbit(self,DIAL,radii,angle,color,.3,11.,.13,2.82)
		_orbit(self,DIAL,radii,angle,color,.97,3.4,.13,2.82)
		_orbit(self,DIAL,radii,angle,color,.43,1.8,PI,PI)
		var p := DIAL+(Vector2.from_angle(t*3.29+PI*k)*radii).rotated(angle)
		_orb(self,p,Vector2.ONE*72.,color,.91)
		_spark(self,p,22.,0.,WHITE,1.)
	for e in _events:
		var age := t-float(e.at)
		if age>.85:
			continue
		var p: Vector2=e.p
		var ground: Vector2=e.foot
		var color := ICE if int(e.step)%2==1 else ROSE
		var progress := 1.-exp(-age*5.3)
		var alpha := 1.-smoothstep(.09,.74,age)
		if e.main:
			var r := DIAL.distance_to(p)+progress*450.
			var q := DIAL+Vector2(0.,108.)
			_orbit(self,q,Vector2(r,r*.18),-.023,color,.20*alpha,21.,5.78,.92)
			_orbit(self,q,Vector2(r,r*.18),-.023,WHITE,.81*alpha,3.3,5.78,.92)
		var extent := Vector2(63.+157.*progress,18.+35.*progress)*_size
		_orbit(self,ground+Vector2.UP*28.,extent,.035,color,alpha,3.)
		_orbit(self,p,extent,-.77,color,.74*alpha,2.)
		_orbit(self,p,extent,.77,WHITE,.79*alpha,1.7)
		_orb(self,p,Vector2(202.,145.),color,.8*alpha)
		_spark(self,p,64.*alpha,.05,WHITE,alpha)
		for i in range(7+5*_tier):
			var d := Vector2.from_angle(2.39996*i)
			var q := p+d*Vector2(136.,97.)*progress
			_stone(self,q,11.*alpha,i+age*4.,color,alpha)

func _thunder() -> void:
	var t := _clock
	var head := PALM+Vector2(91.,-71.)
	for i in range(3):
		var q := head+Vector2(27.*i,-6.*i)
		_orbit(self,q,Vector2(27.,78.-12.*i)*_size,.13*sin(i+t*4.),GOLD,.89,2.8)
	_orb(self,head,Vector2.ONE*125.,GOLD,.72)
	_spark(self,head,31.+_power*24.,t*.83,PALE,.97)
	if _hits==0:
		_bolt(self,head,head+Vector2(233.,-97.),GOLD,floor(t*13.),2.,.68)
	for e in _events:
		var age := t-float(e.at)
		if age>.58:
			continue
		var p: Vector2=e.p
		var position_id := int(e.step)
		var theta := -PI*.5+.61*sin(position_id*4.83)
		var q := p+Vector2.from_angle(theta)*431.
		var axis := q.direction_to(p)
		var a := 1.-smoothstep(.025,.53,age)
		var flash := 1.-smoothstep(.01,.24,age)
		_orbit(self,q,Vector2(102.,29.)*_size,theta+PI*.5,GOLD,a,4.)
		_orbit(self,q,Vector2(86.,25.)*_size,theta+PI*.5,PALE,a,1.8)
		_orb(self,q,Vector2.ONE*130.,GOLD,.67*a)
		_bolt(self,q,p,LILAC,float(position_id)+floor(age*13.),4.,.67*a)
		_ray(self,q,p,GOLD,11.*_size,flash)
		var center := p-axis*(24.+age*202.)
		var ortho := axis.orthogonal()
		var width := (18.+19.*flash)*_size
		draw_colored_polygon(PackedVector2Array([center+axis*58.,center+ortho*width,q,center-ortho*width]),Color(GOLD,.85*a))
		_spark(self,center,width*2.1,axis.angle(),PALE,a)
		_orb(self,p,Vector2(178.,108.)*_size,GOLD,.82*a)
		for j in range(9+_tier*5):
			var v := Vector2.from_angle(j*2.39996)
			var end := p+v*(41.+(1.-a)*159.)*Vector2(1.,.63)
			draw_line(end,end-v*(10.+21.*flash),Color(GOLD if j%2==0 else PALE,a),1.9,true)

func _drill() -> void:
	# Silhouette of a rotating screw from three projected helices on one cone.
	# Only confirmed contacts put its tip in the target. Spin also shows X=0.
	var t := _clock
	var pull := 1.-smoothstep(.0,.21,t)
	var recoil := 0. if _last<0. else smoothstep(.14,.78,t-_last)
	var p: Vector2=_aim if _events.is_empty() else _events[_events.size()-1].p
	var angle := .69+.37*pull-.22*recoil
	var axis := Vector2(cos(angle)*_side,sin(angle))
	var ortho := Vector2(-axis.y*_side,axis.x*_side)
	var tip := p-axis*((75. if _hits==0 else 8.)+180.*pull+223.*recoil-14.*_power)
	var length := (386.+_power*18.)*_size
	var center := tip-axis*length
	var spin := t*15.6
	var heft := 1.-.42*recoil
	_orb(self,center,Vector2.ONE*265.*_size,GOLD,.76*heft)
	for j in range(3):
		var ext := Vector2(73.+j*12.,144.+j*27.)*_size
		var ca := PALE if j==0 else (MINT if j==1 else GOLD)
		_orbit(self,center,ext,axis.angle(),ca,.77*heft,4.-j)
		for i in range(6):
			var q := float(i)*PI/3.+spin*(.13+.06*j)
			var pt := center+(Vector2.from_angle(q)*ext).rotated(axis.angle())
			_spark(self,pt,12.,-spin*.17,ca,heft)
	draw_colored_polygon(PackedVector2Array([center-ortho*98.*_size,tip,center+ortho*98.*_size]),Color(DEEP,heft))
	# Conical borer. Project a rotating helix, with a flared gold lip, a
	# recessed turquoise seam and a fixed highlight on the lit bevel.
	var count := 72
	var last_r := 1.
	var last_p := tip
	for i in range(1,count+1):
		var u := float(i)/count
		var v := (i-.5)/count
		var pos := tip-axis*u*length
		var r := (1.+102.*pow(u,.89))*_size
		var bands := 13
		for j in range(bands):
			var k := float(j)/bands
			var lo := k*2.-1.
			var hi := (k+1./bands)*2.-1.
			var y := .5*(lo+hi)
			var facing := sqrt(maxf(0.,1.-y*y))
			var cycle := fposmod(3.6*v-spin/TAU-asin(y)/TAU+.35,1.)
			var lip := smoothstep(.58,.82,cycle)
			var valley := 1.-smoothstep(.024,.10,absf(cycle-.125))
			var shine := exp(-pow(absf(y+.39+.06*cos(17.*v-spin))*7.2,2.))
			var depth := clampf(.08+.44*facing-.24*y+.26*lip-.35*valley+.12*cos(v*9.-spin),0.,1.)
			var c := Color("462039").lerp(Color("e79224"),depth).lerp(PALE,shine*.98)
			if cycle>.86:
				c=GOLD.lerp(WHITE,.45+.48*facing)
			if cycle<.20:
				c=DEEP.lerp(MINT,valley*.98)
			draw_colored_polygon(PackedVector2Array([last_p-ortho*last_r*(-lo),pos+ortho*r*lo,pos+ortho*r*hi,last_p+ortho*last_r*hi]),Color(c,heft))
		draw_line(last_p-ortho*last_r,pos-ortho*r,Color(PALE,heft),2.4,true)
		last_r=r
		last_p=pos
	for i in range(138):
		var u := float(i)/138.
		var v := float(i+1)/138.
		var q := u*22.62-spin+1.414
		if cos(q)<.0:
			continue
		var edge := tip-axis*length*u+ortho*sin(q)*(105.*pow(u,.89))*_size
		var end := tip-axis*length*v+ortho*sin(v*22.62-spin+1.414)*(105.*pow(v,.89))*_size
		var w := (3.+sqrt(u)*11.)*_size
		draw_line(edge,end,Color(DEEP,.92*heft),w*1.6,true)
		draw_line(edge,end,Color(MINT,.92*heft),w,true)
		draw_line(edge,end,Color(WHITE,.95*heft),w*.26,true)
	for i in range(6+7*_tier):
		var v := fposmod(t*1.85+i*.457,1.)
		var angle2 := i*2.39996+spin*.59
		var pos := center.lerp(tip,v)+ortho*(132.-68.*v)*sin(angle2)*_size
		_ray(self,pos-axis*(21.+v*31.),pos,GOLD,1.8*heft,sin(v*PI)*heft)
	if _steps>0:
		_orb(self,p,Vector2.ONE*137.,FIRE,_power)
		_spark(self,p,26.+_power*59.,spin*.16,WHITE,_power)
	for e in _events:
		var age := t-float(e.at)
		if age>.59:
			continue
		var area: Vector2=e.foot
		var mark: Vector2=e.p
		var fade := 1.-smoothstep(.084,.59,age)
		var rad := (1.-exp(-age*7.))*172.*_size
		_orbit(self,area+Vector2(0.,-20.),Vector2(rad,rad*.22),.0,MINT,fade,2.7)
		for i in range(12+_tier*6):
			var vel := Vector2.from_angle(3.17+fposmod(float(i)*2.4+float(e.step),3.05))*(164.+fposmod(i*133.41,473.))
			var pt := mark+age*vel+Vector2.DOWN*age*age*763.
			if pt.y>area.y:
				continue
			_ray(self,pt-vel*.045,pt,GOLD,2.1,fade*.81)
			_stone(self,pt,(4.+float(i%5)*3.1)*_size,age*12.+i,GOLD,fade)

func _clear_sky() -> void:
	if is_instance_valid(_sky):
		_sky.hide()
		_sky.queue_free()
	_sky=null
	_back=null
	_mat=null

func set_persistent(active: bool) -> void:
	if not active:
		abort()
		return
	_persistent=true
	_clear_sky()
	_live=1.
	modulate.a=1.
	queue_redraw()

func _badge(p: Vector2,r: float,a: float=1.,roll: float=0.,alt: int=-1) -> void:
	if a<.01 or r<.52:
		return
	var j := _index if alt<0 else alt
	var uv := Rect2(float(j%9)*160.,floorf(float(j)/9.)*160.,160.,160.)
	draw_set_transform(p,roll)
	draw_texture_rect_region(EMBLEMS,Rect2(-r,-r,2.*r,2.*r),uv,Color(1.,1.,1.,a))
	draw_set_transform(Vector2.ZERO)

func _art(tex: Texture2D,p: Vector2,r: Vector2,angle: float,a: float) -> void:
	if a<.01 or minf(r.x,r.y)<.1:
		return
	draw_set_transform(p,angle)
	draw_texture_rect(tex,Rect2(-r,r*2.),false,Color(1.,1.,1.,a))
	draw_set_transform(Vector2.ZERO)

func _stroke(p: Vector2,q: Vector2,width: float,tint: Color,a: float) -> void:
	_ray(self,p,q,tint,width,a)

func _star(p: Vector2,r: float,c: Color,a: float,theta: float=.0) -> void:
	_orb(self,p,Vector2.ONE*r*2.82,c,.7*a)
	_spark(self,p,r,theta,WHITE,a)

func _ring(p: Vector2,w: float,h: float,theta: float,c: Color,a: float,weight: float=2.1) -> void:
	_orbit(self,p,Vector2(w,h),theta,c,a,weight)

func _sweep(p: Vector2,r: Vector2,theta: float,start: float,span: float,c: Color,a: float,w: float) -> void:
	_orbit(self,p,r,theta,c,.18*a,4.*w,start,span)
	_orbit(self,p,r,theta,c,.94*a,w,start,span)
	_orbit(self,p,r,theta,WHITE,.87*a,w*.36,start,span)
	_star(p+(Vector2.from_angle(start+span)*r).rotated(theta),w*2.,c,a,theta)

func _sun(p: Vector2,r: float,ink: Color,a: float,rot: float) -> void:
	if r<.4 or a<.01:
		return
	_orb(self,p,Vector2.ONE*r*2.8,ink,.85*a)
	draw_circle(p,r,Color(ink.darkened(.57),a))
	draw_circle(p-Vector2(r*.19,r*.21),r*.72,Color(ink,a))
	_orb(self,p-Vector2(.24,.27)*r,Vector2.ONE*r,WHITE,.63*a)
	_ring(p,r,r,0.,PALE,a,2.)
	for i in range(3):
		_sweep(p,Vector2.ONE*r*1.07,0.,rot+2.094*i,1.16,ink,a,2.7)

func _swarm(center: Vector2,n: int,r: Vector2,t: float,c: Color,inward: bool=false) -> void:
	for i in range(n):
		var f := fposmod(t+i*.61803399,1.)
		var s := 1.-f if inward else f
		var p := center+Vector2.from_angle(i*2.39996+.72*s)*r*(.14+.86*s)
		draw_circle(p,1.2+float(i%3),Color(c,sin(f*PI)))
		if i%3==0:
			_star(p,5.+float(i%7),c,sin(f*PI),t)

func _shield(p: Vector2,r: float,col: Color,a: float) -> void:
	if r<.7 or a<.01:
		return
	var poly := PackedVector2Array()
	for x in [Vector2(-.68,-.66),Vector2(0.,-.92),Vector2(.68,-.66),Vector2(.62,.22),Vector2(.41,.55),Vector2(.0,.91),Vector2(-.41,.55),Vector2(-.62,.22)]:
		poly.append(p+Vector2(x.x,x.y)*r)
	draw_colored_polygon(poly,Color(DEEP,.65*a))
	for i in range(8):
		var f := poly[i]
		var q := poly[(i+1)%8]
		draw_colored_polygon(PackedVector2Array([p,f,q]),Color(col,(.14+.18*float(i%2))*a))
		draw_line(f,q,Color(col,a),3.,true)
		draw_line(f.lerp(p,.11),q.lerp(p,.11),Color(WHITE,a*.74),1.45,true)
	_star(p,r*.45,col,a)

func _path(s: Vector2,e: Vector2,bend: Vector2,t: float,c: Color,r: float,a: float) -> void:
	if a<.006:
		return
	var mid := s.lerp(e,.5)+bend
	var f := clampf(t,0.,1.)
	var start := maxf(0.,f-.48)
	var prev := s.bezier_interpolate(mid,mid,e,start)
	for j in range(1,14):
		var k := j/13.
		var pos := s.bezier_interpolate(mid,mid,e,lerpf(start,f,k))
		draw_line(prev,pos,Color(c,k*a),.6+k*r*.27,true)
		prev=pos
	_star(prev,r,c,a,t*.45)

func _scroll(p: Vector2,r: float,angle: float,c: Color,a: float) -> void:
	if r<.45 or a<.01:
		return
	draw_set_transform(p,angle)
	var box := Rect2(-r*.64,-r,r*1.28,r*2.)
	draw_rect(box,Color(NIGHT,.89*a))
	draw_rect(box,Color(c,.86*a),false,2.,true)
	draw_rect(box.grow(-.09*r),Color(GOLD,.81*a),false,1.4,true)
	for i in range(4):
		var q := Vector2.from_angle(PI*.5*i)*r*.42
		draw_line(q,q.rotated(PI*.5),Color(c,a),1.7,true)
	draw_set_transform(Vector2.ZERO)
	_star(p,r*.31,c,a,angle)

func _spark_shower(p: Vector2,r: float,time: float,color: Color,alpha: float) -> void:
	for i in range(6+7*_tier):
		var dir := Vector2.from_angle(3.24+fposmod(1.99*i,2.94))
		var v := dir*r*(.49+fposmod(4.91*i,.75))
		var q := p+v*time+Vector2.DOWN*r*.83*time*time
		if q.y>p.y+40.:
			continue
		_stroke(q-v*.069,q,2.3,color,alpha)
		if i%4==0:
			_spark(self,q,8.,time*6.,WHITE,alpha)

func _weave(s: Vector2,e: Vector2,reach: float,rot: float,turns: float,c: Color,a: float,w: float) -> void:
	var n := s.direction_to(e).orthogonal()
	var prev := s
	for i in range(1,33):
		var u := i/32.
		var p := s.lerp(e,u)+n*sin(PI*u)*reach*sin(u*TAU*turns-rot)
		draw_line(prev,p,Color(c,a*(.56+.39*sin(PI*u))),w*(.5+sin(PI*u)),true)
		prev=p

# Rounds 02–04. Sunlight, protective fabrics and astronomical events.
func _celestial() -> void:
	var t := _clock
	var u := clampf(t/_rest,0.,1.)
	var s := _size*smoothstep(.0,.15,t)
	var end := smoothstep(.53,1.,u)
	var p := PALM+Vector2(117.,-43.)
	match _mode:
		"solar_strike":
			var q := p+Vector2(-12.,-137.*s+38.*end)
			var r := 91.*s*(1.-.81*end)
			_sun(q,r,GOLD,1.,t*2.5)
			_sweep(q,Vector2(r*1.63,r*.53),-.5,-1.+t*6.,3.9,PALE,1.-end,4.8)
			if _signals.has("stars"):
				_path(_aim,PALM,Vector2(0.,-270.),(t-_flash)*2.05,GOLD,18.,1.)
		"shining_strike":
			var v := smoothstep(0.,.21,t)
			var q := PALM.lerp(_aim,v*.67)
			q.y-=139.*sin(PI*v)
			if _land>=0.:
				q=_aim+Vector2(-120.,-95.)*smoothstep(.04,.59,t-_land)
			_scroll(q,61.*s,t*5.,ICE,1.-end)
			_badge(q,39.*s,1.-end,t*5.)
			if _signals.has("stars"):
				_path(_aim,PALM,Vector2(0.,-143.),(t-_flash)*2.45,ICE,15.,1.)
		"radiate":
			var sun := DIAL+Vector2(0.,-198.)
			_art(CROWN,sun,Vector2.ONE*174.*s,t*.36,1.-end*.55)
			_sun(sun,63.*s*(1.+_power*.37),FIRE,.95,t)
			for i in range(9+_tier*7):
				var n := Vector2.from_angle(i*2.4+t*.17)
				_stroke(sun+n*78.*s,sun+n*(113.+_power*67.)*s,3.,GOLD,.81)
		"cloak_of_stars":
			var prev := DIAL
			for i in range(24):
				var f := 1.-float(i)/24.
				var q := DIAL+Vector2(110.-f*291.*s+end*215.,-73.+f*206.+31.*sin(t*10.+f*6.4))
				draw_line(q,q+Vector2(76.+117.*f,37.+48.*f),Color(BLUE.lerp(PURPLE,f),.23+.19*absf(sin(12.*f))),16.,true)
				if i>0:
					draw_line(prev,q,Color(PALE,.91),2.,true)
				if i%3==0:
					_star(q,10.,ICE,1.,t)
				prev=q
		"particle_wall":
			for i in range(28):
				var col := i%4
				var row := floori(i/4.)
				var build := smoothstep(.0,.39,t-row*.025)
				var phase := smoothstep(.51,.99,u-float(3-col)*.033) if _signals.has("move") else 0.
				var goal := DIAL+Vector2(184.+(col-1.5)*37.+(row%2)*15.,(row-3.)*39.)
				var pt := (goal+Vector2.from_angle(i*2.4)*154.*(1.-build)).lerp(PALM,phase)
				var half := (6.+10.*build+3.*_power)*s*(1.-.62*phase)
				var rect := Rect2(pt-Vector2.ONE*half,Vector2.ONE*half*2.)
				draw_rect(rect,Color(BLUE,.25+.45*_power))
				draw_rect(rect,Color(ICE,.91 if _signals.has("block") else .55),false,1.8,true)
		"neutron_aegis":
			_sun(p,51.*s,ICE,1.,-t*2.)
			for j in range(4):
				var r := 111.*s*(1.-end*.52)+13.*j
				_sweep(p,Vector2(r,43.*s),.72*j+.35*sin(t*5.),t*(3.+j)*(-1. if j%2 else 1.),4.9,WHITE if j%2 else BLUE,.88,3.5)
			_badge(p,31.*s)
		"big_bang":
			var q := _horizon+Vector2(-177.,37.)
			var birth := smoothstep(.05,.5,t)
			_orb(self,q,Vector2.ONE*(31.+birth*380.),LILAC,.58)
			_art(GALAXY,q,Vector2(420.,233.)*s*birth,.45-.36*t,.88)
			_star(q,(74.+107.*exp(-pow((t-.24)/.09,2.)))*s,PALE,1.,.24)
			for i in range(7):
				_orbit(self,q,Vector2(193.+37.*i,70.+14.*i)*birth*s,.31,Color.from_hsv(.14*i,.53,1.),.58*(1.-end),2.6,.86*i+t*1.4,2.18)
			for j in range(3):
				var key: String=["draw","energy","stars"][j]
				if _signals.has(key):
					var tint: Color=[LILAC,ICE,GOLD][j]
					_path(q,DIAL+Vector2(-136.+j*151.,34.+51.*j),Vector2(-248.+j*211.,11.),smoothstep(.11,.78,t),tint,27.,1.)
		"supermassive":
			var center := _vantage+Vector2(0.,93.*_power)
			var rad := (121.+32.*sin(PI*u)+minf(70.,float(_signals.get("mass",0))*.78))*s
			_orb(self,center,Vector2.ONE*rad*2.6,PURPLE,.93)
			for i in range(23):
				var f := fposmod(1.17*t+float(i)*.39,1.)
				var pt := center+Vector2.from_angle(i*2.4+1.33*f)*rad*(2.32-f*1.53)
				_stone(self,pt,11.+11.*sin(PI*f),t*2.+i,LILAC,sin(PI*f))
			_sweep(center,Vector2(1.91,.37)*rad,.21,PI,PI,LILAC,.9,9.)
			draw_circle(center,rad,Color(NIGHT,.985))
			_ring(center,rad,rad,0.,ROSE,.82,3.)
			_sweep(center,Vector2(1.91,.37)*rad,.21,0.,PI,PALE,.97,6.)
		"quasar":
			var center := PALM+Vector2(86.,-138.)
			_sun(center,48.*s,LILAC,1.,t)
			_sweep(center,Vector2(155.,31.)*s,-.39+.21*sin(3.*t),t*5.,5.8,ICE,.99,6.)
			for j in range(-1,2):
				var target := center+Vector2(132.*j,171.-absf(j)*67.)*s
				_stroke(center,target,3.7,ICE,.89*(1.-end))
				_scroll(target,33.*s,.28*j,PALE,1.-end)
			if _signals.has("generate"):
				_path(center,PALM,Vector2(55.,-30.),(t-_flash)*3.,GOLD,19.,1.)

func _metal() -> void:
	var t := _clock
	var u := clampf(t/_rest,0.,1.)
	var lift := smoothstep(.0,.15,t)
	var out := smoothstep(.56,.99,u)
	var p := PALM+Vector2(126.,-6.)
	var s := _size*lift*(1.-.5*out)
	var heat := .41+.57*_power
	var v := smoothstep(.01,.34,t)
	var forge := _signals.has("forge")
	match _mode:
		"beat_into_shape":
			var center := _aim+Vector2(0.,37.)
			var swing := smoothstep(.0,.18,t) if _land<0. else 1.-.31*smoothstep(.04,.33,t-_land)
			_badge(center,94.*s,1.-out)
			var q := center+Vector2(-36.*(1.-swing),-263.+139.*swing)
			_art(MAUL,q,Vector2.ONE*142.*s,-.92+.89*swing,.95)
			if forge:
				_badge(p,44.*s,.94)
		"wrought_in_war":
			_art(BLADE,p,Vector2(51.,159.)*s,-1.06+.67*v,.89)
			for j in range(3):
				_weave(PALM,_aim.lerp(PALM,.24 if _hits==0 else .0),28.+11.*j,9.*t+j,1.5,FIRE,.79*(1.-out),3.4+j)
			if forge:
				_path(_aim,p,Vector2(-28.,-111.),(t-_flash)*2.88,GOLD,22.,1.)
		"bulwark":
			for j in range(4):
				for i in range(9):
					if j==3 and i%2==0:
						continue
					var pt := Vector2(-161.+i*45.+12.*(j%2),-25.-j*37.)
					var h := smoothstep(0.,.32,t-.048*j-absf(i-4.)*.015)*(1.-out)
					if h<.01:
						continue
					pt.y=lerpf(2.,pt.y,h)
					var box := Rect2(pt-Vector2(20.,16.*h),Vector2(40.,32.*h))
					draw_rect(box,Color(DEEP,.84*h))
					draw_rect(box,Color(GOLD,.8*h),false,1.8,true)
					if forge and i%3==0:
						_star(pt,9.*h,FIRE,h)
			_badge(Vector2(19.,-75.),47.*s,1.-out)
		"refine_blade":
			var bath := p+Vector2(12.,119.)
			var sword := p+Vector2(0.,-142.+v*128.)
			_art(BLADE,sword,Vector2(57.,178.)*s,PI-.12,.98)
			for i in range(4):
				_ring(bath,(58.+29.*i)*s,11.+6.*i,.035,ICE,.95-.14*i)
			for i in range(21):
				var f := fposmod(t*1.16+.37*i,1.)
				_orb(self,bath+Vector2(49.*sin(f*8.+i*2.),-226.*f),Vector2.ONE*(17.+33.*f),ICE,.62*heat*sin(PI*f))
			_star(sword+Vector2.DOWN*143.*s,29.*s,ICE,.9)
		"seeking_edge":
			var q := p+Vector2(3.,-66.)
			_art(BLADE,q,Vector2(43.,146.)*s,.54,.95)
			var point := q+Vector2(71.,-116.)*s
			for j in range(-2,3):
				var d := Vector2.from_angle(j*.43-.17)
				_path(point,point+d*246.*s,Vector2(31.,23.*j),sin(PI*u),ICE if j%2 else PALE,17.,.96)
		"parry":
			for j in [-1,1]:
				var q := p+Vector2(float(j)*128.*(1.-v),0.)
				_art(BLADE,q,Vector2(49.,161.)*s,float(j)*(.94-.31*v),.97)
			_shield(p,91.*s,GOLD,heat)
			_star(p,31.+42.*_power,WHITE,v)
		"summon_forth":
			var q := PALM+Vector2(266.,-231.)
			_ring(q,98.*s,40.*s,.14,ICE,.87)
			_sweep(q,Vector2(122.,50.)*s,.14,t*3.,4.37,GOLD,.91,3.2)
			var pt := q.lerp(PALM,smoothstep(.18,.82,t) if _signals.has("move") or _signals.has("generate") else 0.)
			_art(BLADE,pt,Vector2(54.,168.)*s,.63-.84*u,.9)
			_path(q,PALM,Vector2(-42.,-52.),u,LILAC,19.,.86)
		"conqueror":
			for k in [-1.,1.]:
				var point := DIAL+Vector2(k*185.,-227.*lift)
				_stroke(point,point+Vector2(0.,367.),3.,GOLD,.91)
				var prev := point
				for i in range(1,19):
					var q := point+Vector2(k*i*9.,19.*sin(.51*i-8.*t))
					var base := Vector2.DOWN*(126.-3.*i)
					draw_colored_polygon(PackedVector2Array([prev,q,q+base,prev+base]),Color(RED,.69+.17*sin(.41*i-8.*t)))
					draw_line(prev+base,q+base,Color(GOLD,.98),3.,true)
					prev=q
			_art(BLADE,p,Vector2(56.,191.)*s,-.14,.89)
			_badge(DIAL+Vector2(0.,-232.*lift),83.*s,.98)
		"sword_sage":
			for j in range(-2,3):
				var q := p+Vector2(62.*j*sin(PI*u),-48.+absf(j)*14.)
				_art(BLADE,q,Vector2(48.,155.)*s,.31*j*sin(PI*u),.95-absf(j)*.22)
			_star(p,37.,LILAC,.93)
		"furnace":
			var q := Vector2(56.,-64.)
			_ring(q,143.*s,46.*s,0.,FIRE,.85,8.)
			_orb(self,q,Vector2(254.,135.),FIRE,heat)
			for j in range(23):
				var f := fposmod(t*1.53+.341*j,1.)
				var pt := q+Vector2(cos(2.4*j)*(113.-f*68.)+sin(t*17.+j)*13.,-f*181.)
				_orb(self,pt,Vector2(23.,44.),GOLD.lerp(RED,f),sin(f*PI)*.86)
			_badge(q,57.*s,.94)
		"the_smith":
			var q := PALM+Vector2(141.,-94.)
			_art(BLADE,q,Vector2(72.,233.)*s,.0,.92)
			for k in [-1.,1.]:
				var hand := q+Vector2(k*(82.+171.*(1.-v)+out*141.),91.)
				_orb(self,hand,Vector2.ONE*177.*s,FIRE,.79)
				for j in range(5):
					var base := hand+Vector2((j-2.)*21.*k,7.*absf(j-2.))
					var tip := base+Vector2(k*(j-4.)*21.*v,-110.+float(j)*11.)
					_stroke(base,tip,10.+2.*j,GOLD,.86)
					_star(tip,12.,GOLD,.86)
				_badge(hand,62.*s,.9)
			if forge:
				_spark_shower(q,431.,t-_flash,GOLD,heat)
		"hammer_time":
			_badge(p,72.*s)
			_art(MAUL,p+Vector2(0.,-133.-63.*(1.-v)),Vector2.ONE*140.*s,-.38+.37*v,.82)
			for j in range(4):
				var f := fposmod(t*.86+.24*j,1.)
				_ring(p,263.*f,138.*f,.07,LILAC,sin(f*PI),2.1)

func _court() -> void:
	var t := _clock
	var u := clampf(t/_rest,0.,1.)
	var k := smoothstep(.0,.14,t)
	var s := _size*k
	var end := smoothstep(.6,.97,u)
	var p := PALM+Vector2(125.,-63.)
	var n := clampi(int(_signals.get("transform",0)),0,10)
	var el := maxf(0.,t-_flash)
	match _mode:
		"begone":
			_weave(PALM,p,18.*(1.-u),t*7.,1.,ICE,0. if n>0 else .85,1.9)
			_stroke(p+Vector2(-43.,53.),p+Vector2(44.,-59.),5.,WHITE,sin(PI*u))
			if n>0:
				_scroll(p+Vector2(47.,14.),39.*s,.4,ICE,.86)
				_cadet(p+Vector2(25.,57.*el),s,t,ICE)
		"charge":
			_stroke(p+Vector2.DOWN*86.,p+Vector2.UP*108.,2.,PALE,.94)
			var a := p+Vector2.UP*104.
			draw_colored_polygon(PackedVector2Array([a,a+Vector2(121.,13.+24.*sin(t*11.)),a+Vector2(0.,56.)]),Color(FIRE,.76))
			_badge(a+Vector2(36.,26.),24.*s)
			for i in range(n):
				_cadet(p+Vector2(43.*i-139.*end,56.+9.*sin(9.*t+i)),s*.79,t+i,GOLD)
		"guards":
			var total := mini(n,7)
			_ring(p,127.*s,47.*s,.19,ICE,.58)
			for i in range(total):
				var q := p+Vector2.from_angle(i*TAU/total+el*1.93)*Vector2(148.,71.)*s*(1.-end)
				_cadet(q+Vector2.UP*31.,.71*s,t+i,ICE)
				_shield(q,37.*s,ICE,.9)
		"alignment":
			var y := smoothstep(.0,.34,t)
			for j in range(-1,2):
				var q := p+Vector2(99.*j,79.*j*(1.-y))
				_sun(q,31.*s,ICE if j!=0 else GOLD,.91,t+j)
				_ring(q,47.*s,47.*s,0.,PALE,.86)
				for i in range(12):
					var normal := Vector2.from_angle(i*PI/6.+y*PI)
					draw_line(q+normal*38.*s,q+normal*52.*s,GOLD,3.,true)
			if _signals.has("energy"):
				_stroke(p+Vector2(-174.,0.),p+Vector2(174.,0.),4.,WHITE,1.-end)
				_path(p,DIAL,Vector2(-98.,39.),el*2.9,ICE,19.,1.)
		"convergence":
			for d in [-1.,1.]:
				var q := p+Vector2(247.*d,-146.)
				_path(q,p,Vector2(-123.*d,-92.),k,ICE if d<0. else LILAC,27.,.95)
				_weave(q,p,53.*(1.-end),4.*t,1.5,GOLD,.83,2.4)
				_sweep(p+Vector2(43.*d,0.),Vector2(71.,32.)*s,d*.54,PI*u,5.71,LILAC,.89,3.)
			_badge(p,36.*s)
		"hidden_cache":
			_scroll(p,83.*s,.0,PALE,.95)
			_badge(p,59.*s)
			_stroke(p+Vector2(-49.,0.),p+Vector2(49.,0.),2.1,GOLD,.98)
			for j in range(mini(int(_signals.get("stars",0)),7)):
				_path(p,PALM,Vector2(-37.+21.*j,-142.),el*2.33-.055*j,GOLD,15.,1.)
		"glow":
			for j in range(2):
				var progress := smoothstep(0.,.63,t-.13*j)
				var q := p+Vector2((j-.5)*151.,55.-156.*progress)
				var c := GOLD if j==0 else ICE
				_orb(self,q,Vector2(225.,116.)*s,c,.75*(1.-end))
				_sweep(q,Vector2(89.,91.)*s,0.,PI,PI*progress,c,.85,3.2)
				_stroke(q+Vector2(-127.,0.),q+Vector2(127.,0.),2.5,c,progress)
				if _signals.has("stars" if j==0 else "draw"):
					_path(q,PALM+Vector2(178.*j,86.*j),Vector2(21.,-57.),el*2.3,c,16.,1.)
		"glimmer":
			for i in range(7):
				var q := p+Vector2(39.*sin(8.*t+i*1.7),55.*cos(5.*t+i*1.63))
				_star(q,6.+12.*absf(sin(5.*t+i)),MINT,.85,t)
			if _signals.has("draw"):
				_path(p,PALM,Vector2(-33.,-98.),el*3.14,MINT,18.,.96)
			if _signals.has("move"):
				_path(PALM,p,Vector2(-124.,51.),el*2.75,ICE,22.,.9)
		"glitterstream":
			for j in range(4):
				var q := p+Vector2(-119.,-127.+j*9.)
				var c := Color.from_hsv(.52+.079*j,.54,1.)
				_weave(q,p+Vector2(-68.,168.),179.,2.7*t+1.12*j,.75,c,.79,5.)
			if _signals.has("block"):
				_shield(p,113.*s,ICE,.79)

func _cadet(p: Vector2,s: float,t: float,c: Color) -> void:
	if s<.09:
		return
	draw_circle(p,26.*s,Color(DEEP,.92))
	_ring(p,26.*s,26.*s,-.24,c,.93,2.3)
	for j in [-1.,1.]:
		draw_circle(p+Vector2(j*8.,2.)*s,3.5*s,WHITE)
		_spark(self,p+Vector2(27.*j,-8.)*s,13.*s,t*.57,c,.85)
	_spark(self,p+Vector2.UP*27.*s,15.*s,t,GOLD,1.)

# Each attack has a telegraph, followed only by observed impacts.
func _judgement() -> void:
	var t := _clock
	var s := _size*smoothstep(.0,.12,t)
	var p := _aim
	var u := smoothstep(.02,.28,t)
	var v := 0. if _land<0. else smoothstep(.05,.71,t-_land)
	var q := PALM+Vector2(113.,-78.)
	var color := _ink
	match _mode:
		"photon_cut":
			_path(PALM,p+Vector2(-68.,54.),Vector2(-37.,-78.),u,ICE,16.,1.-v)
			if _signals.has("draw"):
				_scroll(q,41.*s,t*1.5,ICE,.83)
		"crescent_spear":
			var center := PALM.lerp(p,u*.72+.28*v)
			_sweep(center,Vector2(108.,139.)*s*(1.+minf(.4,float(_signals.get("mass",0))*.01)),-.58,1.+v,4.,LILAC,.84,14.)
			_art(MOON,q,Vector2.ONE*74.*s,-.37,.65*(1.-v))
		"devastate":
			for j in [-1.,1.]:
				var gate := p+Vector2(j*(199.-130.*u+45.*v),-125.)
				draw_set_transform(gate,0.,Vector2(-j,1.))
				draw_texture_rect(GATE,Rect2(-134.,-207.,268.,414.),false,Color(1.,.74,.52,1.-.8*v))
				draw_set_transform(Vector2.ZERO)
			_swarm(p,24,Vector2(245.,211.),t,ROSE,true)
		"bombardment":
			var m := p+Vector2.UP*(368.+37.*u)
			for i in range(3):
				_ring(m,(97.+38.*i)*s,26.+9.*i,-.17,GOLD,.96-.2*i)
			_sweep(p,Vector2(132.,33.)*s,.0,t*5.,4.75,FIRE,.85,3.1)
			_badge(m,52.*s,1.-v)
		"collision_course":
			for j in [-1.,1.]:
				var point := p+Vector2(j*(268.-222.*u),-117.+102.*u)
				var c := BLUE if j<0. else RED
				_sun(point,48.*s,c,1.-v,t*5.)
				_stroke(point,point+Vector2(j*126.,-63.),11.,c,1.-v)
		"crash_landing":
			var center := _vantage.lerp(p+Vector2(-84.,-91.),u)
			for i in range(19):
				var pt := center+Vector2.from_angle(i*2.4)*(84.+60.*cos(i*8.4))
				_stone(self,pt,(23.+float(i%6)*4.)*s,i+t*3.,FIRE,1.-v)
				_stroke(pt,pt+Vector2(-133.,-176.),4.,GOLD,1.-v)
		"guiding_star":
			var star := PALM.lerp(p,.8*u)+Vector2.UP*72.*sin(u*PI)
			_star(star,43.*s,ICE,1.,t*.82)
			for i in range(14):
				draw_circle(PALM.lerp(star,i/14.),2.5,PALE)
			_badge(q,48.*s,1.,t*.35)
		"hegemony":
			var seal := p+Vector2.UP*(299.-212.*u+35.*v)
			_badge(seal,107.*s,1.-v)
			_ring(seal,124.*s,79.*s,.0,RED,.97,3.7)
		"make_it_so":
			var paper := PALM.lerp(p,.86*u)
			_scroll(paper,65.*s,1.29-u*1.57,PALE,1.-v)
			_badge(paper,37.*s,1.-v,1.29-u*1.57)
		"crush_under":
			_ring(_vantage,211.*s,49.*s,.0,LILAC,1.-v,5.)
			for i in range(13):
				var pt := _vantage+Vector2(32.*(i-6),32.*u)
				_stroke(pt,pt+Vector2.DOWN*127.*u,2.8,LILAC,1.-v)
		"know_thy_place":
			for j in [-1.,1.]:
				for i in range(15):
					var pt := p+Vector2(j*(227.*(1.-i/17.)+127.*(1.-u)),(i-11.)*19.)
					_ring(pt,18.,8.+3.*sin(i*4.),-j*.87,GOLD,.86,3.)
			if _signals.has("power"):
				_badge(p,67.*s)
		"monarchs_gaze":
			var eye := DIAL+Vector2.UP*185.
			_orb(self,eye,Vector2(201.,118.),RED,.63)
			_ring(eye,142.*s,61.*s,.0,GOLD,.91,5.)
			_sweep(eye,Vector2(159.,77.)*s,.0,PI,PI,PALE,1.,4.)
			_sun(eye,41.*s,FIRE,1.,t*4.)
			draw_set_transform(eye,.11*sin(t*5.),Vector2(.25,1.))
			draw_circle(Vector2.ZERO,39.*s,NIGHT)
			draw_set_transform(Vector2.ZERO)
		_:
			_badge(q,57.*s,.8)

func _sanctuary() -> void:
	var t := _clock
	var u := smoothstep(.0,_rest,t)
	var s := _size*smoothstep(.0,.16,t)
	var end := smoothstep(.56,1.,u)
	var p := PALM+Vector2(117.,-41.)
	var q := DIAL+Vector2.UP*193.
	var power := .38+.62*_power
	match _mode:
		"genesis":
			_art(GALAXY,q,Vector2(296.,144.)*s,.21-.31*t,.93)
			for i in range(3):
				var pt := q+Vector2.from_angle(t*3.+i*TAU/3.)*Vector2(149.,79.)*s
				_star(pt,15.+13.*end,PALE,.92)
				_path(pt,q,Vector2.UP*67.,u,GOLD,11.,.83)
		"pillar_of_creation":
			var tip := p+Vector2(23.,151.-381.*s)
			for i in range(42):
				var f := fposmod(.64*t+i*.329,1.)
				var pt := Vector2(tip.x+cos(5.3*i+8.*f)*49.,lerpf(-32.,tip.y,f))
				_orb(self,pt,Vector2(51.,84.),MINT if i%3 else GOLD,.76*sin(PI*f))
			_badge(tip,57.*s,1.-end)
			if _signals.has("block"):
				_shield(p,119.*s,MINT,.89)
		"arsenal":
			for j in [-1.,1.]:
				var point := DIAL+Vector2(j*192.,-29.)
				_stroke(point+Vector2(-83.,0.),point+Vector2(83.,0.),6.,GOLD,.87)
				for i in range(3):
					var f := smoothstep(.04,.32,t-.078*i)
					_art(BLADE,point+Vector2(j*(i-1.)*53.,-33.*f),Vector2(29.,123.)*s*f,j*.22*(i-1),.9)
		"the_sealed_throne":
			var opening := smoothstep(.15,.72,t)
			for k in [-1.,1.]:
				var pt := DIAL+Vector2(k*(155.+93.*opening),-94.)
				draw_set_transform(pt,0.,Vector2(-k,1.))
				draw_texture_rect(GATE,Rect2(-128.,-189.,256.,378.),false,Color(1.,1.,1.,.85))
				draw_set_transform(Vector2.ZERO)
				for j in range(17):
					var chain := pt.lerp(DIAL+Vector2(0.,129.),j/16.)
					chain+=Vector2(k*opening*j*4.,opening*91.*sin(PI*j/16.))
					_ring(chain,19.,7.,-k*.97,GOLD,1.-end,2.5)
			_badge(q,76.*s,1.-end)
			_swarm(q,36,Vector2(251.,177.),t,GOLD)
		"tyranny":
			_sweep(p,Vector2(132.,73.)*s,-.57,t*6.,5.82,PURPLE,.87,11.)
			draw_circle(p,53.*s,NIGHT)
			var pos := p+Vector2.from_angle(u*6.)*154.*(1.-u)
			_scroll(pos,72.*s*(1.-u),t*3.,LILAC,.96)
			_swarm(p,24,Vector2.ONE*152.,t,PURPLE,true)
		"monologue":
			var source := DIAL+Vector2(53.,-73.)
			for i in range(26):
				var q1 := source+Vector2(i*9.,-32.*sin(i*.3))
				var f := fposmod(t*.93-i*.022,1.)
				var h := Vector2(0.,sin(f*PI)*absf(sin(i*6.92+t*7.))*61.*s)
				_stroke(q1-h,q1+h,2.8,GOLD,sin(f*PI))
			_badge(p+Vector2.UP*78.,37.*s)
		"gather_light":
			_swarm(p,19,Vector2.ONE*152.,u,GOLD,true)
			_sweep(p,Vector2(103.,71.)*s,.0,0.,PI,PALE,.84,6.)
			_badge(p+Vector2.DOWN*33.,54.*s)
			if _signals.has("stars"):
				_path(p,PALM,Vector2.UP*126.,(t-_flash)*3.,GOLD,13.,1.)
		"child_of_the_stars":
			_sun(p,67.*s,ICE,.89,t)
			for j in range(4):
				var off := Vector2.from_angle(t*2.1+j*PI*.5)*Vector2(146.,69.)*s
				_sun(p+off,16.*s,GOLD,.89,-t)
				_stroke(p,p+off,1.4,MINT,power)
			_ring(p,145.*s,69.*s,0.,ICE,.86)
		"patter":
			for i in range(5):
				for j in range(5-abs(i-2)):
					var pt := p+Vector2((i-2)*31.,(j-1)*27.)
					var f := smoothstep(.0,.14,t-.023*(i+j))
					_star(pt,11.*f*s,GOLD if i==2 else ROSE,f)
			_shield(p+Vector2.DOWN*25.,102.*s,ROSE,power)
		"reflect":
			_orb(self,p,Vector2(139.,203.)*s,ICE,.57)
			for j in range(5):
				var f := fposmod(u+j*.2,1.)
				_ring(p,91.*f*s,154.*f*s,.11,ICE,sin(f*PI),2.)
			var glint := p+Vector2(-71.+137.*u,0.)
			_stroke(glint+Vector2(-13.,91.),glint+Vector2(13.,-91.),4.,WHITE,sin(PI*u))
		"i_am_invincible":
			for i in range(5):
				var f := smoothstep(.0,.42,t-.051*i)
				_sweep(Vector2(0.,-26.),Vector2(261.-18.*i,381.-17.*i)*s,.0,PI,PI*f,GOLD,.63,7.-i)
			_ring(Vector2(0.,-32.),267.*s,61.*s,0.,PALE,.9,4.)
			_art(CROWN,q,Vector2.ONE*91.*s,t*.75,1.)
		"cosmic_indifference":
			var center := DIAL+Vector2(-156.,-23.)
			_art(GALAXY,center,Vector2(49.,158.)*s,-.24,.97)
			_sweep(center,Vector2(42.,139.)*s,-.24,t*3.,5.1,LILAC,.91,4.)
			if _signals.has("block"):
				_shield(p,99.*s,LILAC,.86)
			if _signals.has("move"):
				_scroll(center.lerp(PALM,smoothstep(.0,.55,t-_flash)),51.*s,.16,ICE,.91)

func _oracle() -> void:
	var t := _clock
	var u := smoothstep(.0,_rest,t)
	var s := _size*smoothstep(.0,.14,t)
	var end := smoothstep(.59,.98,u)
	var p := PALM+Vector2(111.,-68.)
	var q := PALM+Vector2(117.,67.)
	var cards := mini(8,int(_signals.get("generate",0)))
	var draws := mini(8,int(_signals.get("draw",0)))
	var lag := maxf(0.,t-_flash)
	var active := .35+.65*_power
	match _mode:
		"bundle_of_joy":
			for j in [-1.,1.]:
				var offset := Vector2(71.*end*j,16.*end)
				_sweep(p+offset,Vector2(69.,93.)*s,.16*j,j*PI*.5-PI*.5,PI,ROSE,.97,6.)
			_star(p,51.*s,GOLD,1.)
			for i in range(cards):
				var goal := q+Vector2(-141.+i*72.,0.)
				_scroll(p.lerp(goal,smoothstep(.0,.53,lag-.05*i)),43.*s,.18*i,WHITE,.93)
		"spectrum_shift":
			_stroke(PALM,p,5.,WHITE,1.-end)
			for i in range(7):
				var d := Vector2.from_angle(-.67+.18*i)
				_stroke(p,p+d*190.*s,5.,Color.from_hsv(i*.12,.74,1.),1.-end)
			_badge(p,67.*s,1.,.26*sin(4.*t))
		"manifest_authority":
			_stroke(p+Vector2.UP*153.*s,q,6.2,GOLD,.96)
			_badge(p+Vector2.UP*114.*s,74.*s)
			if _signals.has("block"):
				_shield(p,121.*s,PALE,.89)
			if cards>0:
				_scroll(p+Vector2(107.,0.)*smoothstep(.0,.33,lag),54.*s,.19,WHITE,1.)
		"prophesize":
			_sun(p,71.*s,LILAC,.93,t*1.8)
			_ring(p+Vector2.DOWN*61.*s,71.*s,19.*s,0.,PALE,.95,4.)
			for i in range(draws):
				var turn := smoothstep(.0,.49,lag-.063*i)
				_scroll(p.lerp(q+Vector2(55.*i,16.),turn),32.*s,-.31*turn,WHITE,.9)
		"foregone_conclusion":
			_badge(p,106.*s,1.,PI*smoothstep(.0,.46,t))
			for i in range(15):
				var f := fposmod(t*1.92+i*.21,1.)
				draw_circle(p+Vector2(sin(i*19.37)*29.*absf(f-.5),51.-102.*f)*s,2.9,Color(GOLD,sin(f*PI)))
			_ring(p+Vector2.UP*83.*s,86.*s,14.*s,0.,ICE,.9)
		"decisions_decisions":
			for j in [-1.,1.]:
				var pt := p+Vector2(68.*s*j,-19.*sin(PI*u))
				_scroll(pt,87.*s,j*(.48-.32*end),ROSE,.91)
				for i in range(3):
					var next := pt+Vector2(0.,14.*i)
					_stroke(next+Vector2.LEFT*27.,next+Vector2.RIGHT*27.,1.7,GOLD,.8)
			_badge(p,37.*s)
		"pale_blue_dot":
			var center := DIAL+Vector2(56.,-143.)
			_orb(self,center,Vector2.ONE*137.,NIGHT,.92)
			_sun(center,21.*s,BLUE,1.,t)
			for j in range(3):
				_sweep(center,Vector2.ONE*(51.+19.*j)*s,-.07*j,t*1.2+j*2.1,2.4,ICE,.78,2.1)
			_swarm(center,18,Vector2.ONE*121.,t*.41,ICE)
		"terraforming":
			for j in range(5):
				var f := smoothstep(.0,.56,t-.071*j)
				var pt := Vector2(0.,-23.-17.*f*j)
				_ring(pt,(292.-37.*j)*s,(54.-6.*j)*s,.0,MINT,.91,3.)
				for i in range(7):
					var stone := pt+Vector2.from_angle(i*TAU/7.)*Vector2(254.-37.*j,48.-7.*j)*s
					_stone(self,stone,(12.+j*3.)*f,-j*.33,MINT,.91)
		"resonance":
			var origin := PALM.lerp(_aim,.42)
			_weave(PALM,origin,74.*s,t*12.,2.2,FIRE,.9,3.8)
			_weave(_aim,origin,67.*s,-t*11.,2.2,ICE,.9,3.8)
			_ring(origin,82.*s,82.*s,0.,GOLD,active)
			_star(origin,41.*s,GOLD,.97)
		"royal_gamble":
			var pos := PALM.lerp(p,u)+Vector2.UP*118.*sin(PI*u)
			_badge(pos,61.*s,1.-end,TAU*u)
			if _signals.has("stars"):
				_art(CROWN,pos,Vector2.ONE*78.*s,t*.35,.96)
				_swarm(pos,14,Vector2(126.,82.),lag*1.52,PALE)
		"spoils_of_battle":
			_badge(q,91.*s,1.-.5*end)
			if _signals.has("forge"):
				_spark_shower(q,522.,lag,GOLD,active)
			for i in range(draws):
				_scroll(q.lerp(p+Vector2(58.*i,-64.),smoothstep(.0,.52,lag-.05*i)),58.*s,i*.16,WHITE,.87)
		"royalties":
			_scroll(p,84.*s,-.25,GOLD,.95)
			_badge(p+Vector2.DOWN*(24.-113.*(1.-smoothstep(.0,.21,t))),43.*s,.98)
			_sweep(p,Vector2(121.,67.)*s,.15,t*3.,3.53,GOLD,.86,3.1)
		"constellation":
			var axis := _aim-PALM
			for j in range(3):
				var tint := GOLD if j==0 else (ICE if j==1 else LILAC)
				var mid := axis*.5+PALM+Vector2.UP*(84.+52.*j)
				_stroke(PALM,mid,2.,tint,.91)
				_stroke(mid,_aim,2.,tint,.91)
				_star(mid,17.*s,tint,.91)
				var key: String=["energy","draw","block"][j]
				if _signals.has(key):
					_path(PALM,_aim,Vector2.UP*(111.+76.*j),lag*2.4,tint,23.,1.)
		"largesse":
			var target := PALM.lerp(_aim,.81*s)
			var gift := PALM.bezier_interpolate(PALM+Vector2.UP*216.,target+Vector2.UP*216.,target,u)
			_badge(gift,72.*s,1.,.29*sin(u*TAU))
			for k in [-1.,1.]:
				_weave(gift,gift+Vector2(76.*k,128.),28.,6.*t,1.34,ROSE,.71,5.)
			if cards>0:
				_scroll(gift+Vector2.UP*87.*smoothstep(.0,.37,lag),39.*s,.17,WHITE,.87)
		"tutor":
			var guide := PALM.lerp(_aim,.8*u)
			_path(PALM,guide,Vector2.UP*71.,u,GOLD,17.,.81)
			_badge(guide+Vector2.UP*41.,57.*s,.93,-.36+u*.76)
			if draws>0:
				_scroll(_aim+Vector2.UP*67.,47.*s,.09,GOLD,1.-end)
		"plot":
			var center := PALM+Vector2(11.,-91.)
			_art(GALAXY,center,Vector2(239.,84.)*s,.05,.85)
			_ring(center,228.*s,81.*s,.05,ICE,.96,4.)
			for j in range(12):
				var tick := center+Vector2.from_angle(j*PI/6.+.31*t)*Vector2(215.,73.)*s
				_star(tick,10.,LILAC,.98)
				if j%3==0:
					_stroke(center,tick,1.42,PALE,.74)
			_badge(center,57.*s)

func _contacts() -> void:
	for e in _events:
		var dt := _clock-float(e.at)
		if dt>.74:
			continue
		var hit: Vector2=e.p
		var ground: Vector2=e.foot
		var a := 1.-smoothstep(.07,.62,dt)
		var s := _size*(1.-exp(-dt*9.))
		var flash := 1.-smoothstep(.04,.32,dt)
		match _mode:
			"solar_strike":
				_sweep(hit,Vector2(211.,88.)*_size,-.67,-1.+s,2.8,GOLD,a,12.)
				_stroke(hit+Vector2(-144.,117.),hit+Vector2(144.,-117.),6.3,FIRE,flash)
			"shining_strike":
				for j in range(-3,4):
					_stroke(hit,hit+Vector2.from_angle(-.35+j*.34)*(91.+149.*s),6.,ICE,a)
			"radiate":
				if e.main:
					_sweep(DIAL+Vector2.UP*198.,Vector2(1314.,536.*s),.09,.06,2.85,GOLD,a,19.)
				for j in range(3):
					_ring(hit,66.+127.*s,41.+47.*s,j*PI/3.,GOLD,a,2.)
			"supermassive":
				for j in range(18):
					var n := Vector2.from_angle(j*2.4)
					_stone(self,hit+n*(45.+219.*(1.-s)),13.+float(j%7),dt*11.,LILAC,a)
				_ring(ground+Vector2.UP*23.,213.*s,39.*s,.0,ROSE,a,3.)
			"beat_into_shape":
				_spark_shower(hit,651.,dt,FIRE,a)
				var r := 31.+67.*s
				draw_rect(Rect2(hit-Vector2.ONE*r,Vector2.ONE*r*2.),Color(GOLD,a),false,5.*a+.3,true)
			"wrought_in_war":
				_spark_shower(hit,578.,dt,GOLD,a)
				_ring(ground+Vector2.UP*18.,191.*s,33.*s,.06,FIRE,a,4.)
			"photon_cut":
				_stroke(hit+Vector2(-154.,76.),hit+Vector2(154.,-76.),6.,ICE,a)
				_sweep(hit,Vector2(136.,31.)*_size,-.47,.0,PI,BLUE,a,4.)
			"crescent_spear":
				_stroke(hit+Vector2(-330.,-79.),hit+Vector2(153.,42.),11.,LILAC,a)
				_spark_shower(hit,453.,dt,ICE,a)
			"devastate":
				_stroke(hit+Vector2.UP*(279.-173.*s),hit+Vector2.DOWN*71.,22.,GOLD,a)
				_ring(ground,227.*s,33.*s,.0,ROSE,a)
			"bombardment":
				_stroke(hit+Vector2.UP*461.,hit,29.,FIRE,a)
				_spark_shower(hit,613.,dt,GOLD,a)
			"collision_course":
				_spark_shower(hit,570.,dt,BLUE,a)
				_spark_shower(hit,415.,dt,RED,a)
			"crash_landing":
				for i in range(9):
					_stone(self,hit+Vector2.from_angle(i*2.39)*166.*s,21.*a,i+dt*7.,GOLD,a)
				_ring(ground,269.*s,43.*s,.0,FIRE,a,3.)
			"guiding_star":
				_badge(hit,91.*s,a,dt*2.45)
			"hegemony":
				_badge(hit,131.*_size,a)
				_ring(hit,169.*s,71.*s,.2,RED,a,5.)
			"make_it_so":
				_scroll(hit,84.*s,-dt,PALE,a)
			"crush_under":
				var rect := Rect2(hit-Vector2(49.,256.-91.*s),Vector2(98.,246.))
				draw_rect(rect,Color(DEEP,.92*a))
				draw_rect(rect,Color(PALE,a),false,3.,true)
				_badge(rect.get_center(),61.,a)
				_spark_shower(ground,363.,dt,LILAC,a)
		_orb(self,hit,Vector2(144.,91.)*_size,_ink,.69*flash)
		_spark(self,hit,61.*_size,.07,WHITE,flash)


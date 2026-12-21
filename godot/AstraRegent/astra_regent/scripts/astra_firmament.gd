extends Node2D
# Only parented to the battle background pass. No screen capture, viewport or global time changes.
const SKY := preload("res://astra_regent/vfx/sig_firmament.png")
const DUST := preload("res://astra_regent/vfx/sig_stardust.png")
const VAULT_SHADER := """
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D sparks: source_color, filter_linear, repeat_disable;
uniform float density;
uniform float age;
uniform float bloom;
uniform float finale;
uniform float fiery;
uniform float north;
uniform float tier;
uniform float build;
uniform int scene_id;
uniform float ascension;
uniform vec2 pole;
void fragment(){
    vec2 uv = UV;
    vec2 axis = vec2(2.68,1.0);
    vec2 radius = (uv-pole)*axis;
    float radial = length(radius);
    float sweep = 0.035*age + 0.026*build - finale*0.042;
    vec2 drift = vec2(sweep*.28, -sweep*.16);
    vec2 offset = radius*exp(-radial*2.2)*(0.08*bloom-0.28*finale);
    if (scene_id == 4) {
        // Swirl the painted sky, never the combat sprites, text or interface.
        float angle = .64*exp(-2.1*radial) * (1.0+age);
        float cr = cos(angle), si = sin(angle);
        offset += mat2(vec2(cr,si),vec2(-si,cr))*radius-radius;
    }
    vec2 p = (uv-.5)*.901+.5 + drift + offset/axis;
    p.y += .014*sin(uv.x*6.5-age*.38) - .005*age;
    vec3 mist = texture(TEXTURE,clamp(p,vec2(.001),vec2(.999))).rgb;
    vec2 starUV = (uv-.5)*.84+.5 - drift*1.95 + vec2(.0,.009*age)+offset*.4;
    vec4 stars = texture(sparks,starUV);
    float twinkle = .72+.28*sin(uv.x*234.0+uv.y*349.0+age*4.6);
    float light = dot(mist,vec3(.27,.52,.21));
    vec3 bronze = mix(vec3(.065,.018,.14),vec3(.65,.235,.08),light);
    bronze += vec3(1.,.56,.2)*light*light*1.65;
    vec3 nebula = mix(mist*vec3(.91,1.03,1.10),bronze,fiery*.82);
    nebula += vec3(.04,.02,.095)*(1.0-light);
    vec3 radiance = mix(vec3(.45,.32,1.),vec3(1.,.45,.09),fiery);
    float core = exp(-radial*3.5);
    float aura = (.06+.09*build+.25*bloom)*core;
    float spokes = pow(abs(sin(radius.x*31.0 + radius.y*4.8 + age*.31)),12.0);
    vec3 color = nebula*(.8+.36*build+.12*bloom) + radiance*(aura+spokes*.08*core*tier);
    color += stars.rgb*stars.a*twinkle*(.46+.29*tier);
    color += (vec3(.68,.38,.75)+.25*mist.rgb)*finale*exp(-radial*1.6);
    if (scene_id == 1) {

        // Night-side limb seen above a thin, incandescent atmosphere.
        float dip=uv.y-(.435+.27*pow(abs(uv.x-.643),2.)-.074*uv.x-.022*age);
        float rim=exp(-abs(dip)*22.);
        float air=exp(-abs(dip)*8.6);
        vec2 offset2=vec2(uv.x*.87-age*.043,.11+.26*log(1.+12.*max(dip,0.)));
        vec3 clouds=texture(TEXTURE,offset2+.032*mist.rb).rgb;
        float weather=dot(clouds,vec3(.31,.5,.25));
        vec3 ocean=vec3(.032,.058,.133)+vec3(.156,.243,.355)*weather;
        vec3 night=vec3(.004,.009,.033)+.29*mist+stars.rgb*stars.a*twinkle;
        float land=smoothstep(-.002,.007,dip);
        float heat=exp(-abs(uv.x-.74)*4.)*(.4+.58*bloom);
        color=mix(night,ocean+vec3(.27,.255,.28)*weather*weather,land);
        color+=mix(vec3(.095,.39,.84),vec3(1.,.32,.08),heat)*air*.7;
        color+=vec3(.31,.64,1.)*rim*(.7+.3*weather);
        color+=vec3(1.,.81,.55)*exp(-abs(dip)*139.)*(.69+.33*bloom);
        color+=vec3(.8,.27,.042)*bloom*land*weather*exp(-abs(uv.x-.73)*6.);
    } else if (fiery>.5) {
        vec2 d=vec2((uv.x-pole.x)*2.68,uv.y-.89);
        float radial2=length(d);
        float ang=atan(d.y,d.x);
        float ripples=texture(TEXTURE,uv*.74+.112+vec2(age*.028,-age*.02)).b;
        float hair=texture(TEXTURE,vec2(.55,.43)+d*.29).g;
        float plume=pow(max(.01,.49*ripples+.87*light),2.3);
        color=mix(vec3(.014,.012,.06),vec3(.15,.066,.284),.43+light)+stars.rgb*stars.a;
        color+=mix(vec3(.316,.136,.529),vec3(1.,.374,.091),smoothstep(.11,.86,uv.x))*plume*1.16;
        float phase=ang*6.0+.503*ripples+.83*hair+.078*sin(39.*radial2);
        float branch=abs(sin(phase));
        float breakoff=smoothstep(.09,.41,age)*(1.-smoothstep(.48,1.32,age));
        color+=vec3(1.,.465,.112)*breakoff*exp(-radial2*1.2)*(exp(-branch*14.)+.373*exp(-branch*3.));
        color+=vec3(1.,.49,.121)*exp(-radial2*2.46)*(.24+1.76*bloom);
        color+=vec3(1.,.76,.49)*breakoff*exp(-branch*77.)*exp(-radial2*.81);

    } else if (scene_id == 2) {
        color = mix(color,vec3(.11,.20,.37)*light+vec3(.015,.023,.075),.66);
        color += stars.rgb*stars.a*.72;
        color += vec3(.26,.40,.64)*core*(.23+bloom*.87);
        color += vec3(.37,.19,.33)*exp(-abs(radial-.264)*34.);
    } else if (scene_id == 3) {
        float column = exp(-abs(radius.x)*2.45);
        float ribs = pow(.5+.5*cos(77.*radius.x+.39*sin(4.*age)),6.);
        color = mix(color,vec3(.035,.025,.16)+vec3(.82,.57,.44)*light,.53);
        color += (column+.07)*vec3(.88,.50,.18)*(.25+.65*ascension)*(.6+.4*ribs+.6*bloom);
        color += stars.rgb*stars.a*vec3(.47,.32,.16);
    } else if (scene_id == 4) {
        color = color*vec3(.67,.22,.81) + vec3(.20,.04,.32)*exp(-abs(radial-.36)*6.);
        color *= .55+.45*smoothstep(.0,.48,radial);
    }
    if(north>.5){
        float st=dot(mist,vec3(.22,.52,.26));
        float ribbon=uv.y-.37+.197*sin(3.78*uv.x+.31)+.12*st-.027*age;
        float dust_cloud=texture(TEXTURE,uv*.71+vec2(.08,.127)+.019*age).b;
        float rim0=exp(-abs(ribbon)*6.);
        float sky_dust=texture(sparks,uv*.68+.15).a;
        vec3 background=vec3(.008,.019,.073)+st*vec3(.041,.101,.249);
        background+=mist*.174+vec3(.05,.29,.63)*rim0*st;
        background+=vec3(.115,.28,.52)*exp(-abs(ribbon)*13.)*dust_cloud*.58;
        background+=stars.rgb*stars.a*twinkle*(.57+.37*tier);
        float curtain=pow(max(0.,sin(36.*uv.x+.24*sin(7.*uv.y)+1.7*age)),7.);
        background+=vec3(.214,.205,.334)*curtain*sky_dust*rim0;
        background+=vec3(.23,.153,.041)*core*(.11+build*.58+bloom*.4);
        color=background*(1.-.28*finale)+vec3(.22,.192,.146)*finale;
    }
    float horizon = 1.-smoothstep(.53, .98, uv.y + .18*(.31-light));
    // Let the edge of the sky feather into the original ground behind the feet.
    float top = smoothstep(.015,.115,uv.y);
    COLOR=vec4(color,clamp(density*top*horizon,0.0,1.0));
}
"""

class Wake:
	var p: Vector2
	var hot: bool
	var heavy: bool
	var size: float
	var elapsed := 0.0
	var duration: float
	var tint: Color

var _sky: TextureRect
var _shader: ShaderMaterial
var _halo: GradientTexture2D
var _waves: Array[Wake] = []
var _id := ""
var _tier := 0
var _tick := 0.0
var _hold := 0.0
var _pulse := 0.0
var _burst := 0.0
var _build := 0.0
var _density := 0.0
var _focus := Vector2.ZERO
var _last_stage := -1
var _scene_id := 0
var _ascension := 0.0
var _tracing := OS.get_environment("ASTRA_PREVIEW_TRACE") == "1"

func _ready() -> void:
	_sky = TextureRect.new()
	_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.texture = SKY
	_sky.show_behind_parent = true
	_shader = ShaderMaterial.new()
	var code := Shader.new()
	code.code = VAULT_SHADER
	_shader.shader = code
	_shader.set_shader_parameter("sparks", DUST)
	_sky.material = _shader
	add_child(_sky)
	var stops := Gradient.new()
	stops.offsets = PackedFloat32Array([0.0,0.15,0.41,0.68,1.0])
	stops.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.79),Color(1,1,1,.30),Color(1,1,1,.074),Color(1,1,1,0)])
	_halo = GradientTexture2D.new()
	_halo.width = 144
	_halo.height = 144
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5,.5)
	_halo.fill_to = Vector2(1,.5)
	_halo.gradient = stops
	clear_fx()

func clear_fx() -> void:
	_id = ""
	_density = 0.0
	_hold = 0.0
	_waves.clear()
	hide()
	set_process(false)

func begin(card: String, source: Vector2, target: Vector2, tier: int, strength: int = 0) -> void:
	_id = card
	_tier = clampi(tier,0,2)
	_focus = Vector2(target.x, maxf(170.0, target.y-390.0)) if card == "heirloom_hammer" else source + Vector2(-6,-514)
	_scene_id = 0
	_ascension = 0.0
	match card:
		"meteor_shower":
			_scene_id = 1
			_focus = target - Vector2(0,460)
		"lunar_blast":
			_scene_id = 2
			_focus = source + Vector2(89,-472)
		"sovereign_blade":
			_scene_id = 3
			_ascension = 1.0 if strength >= 80 else (.67 if strength >= 50 else (.33 if strength >= 20 else .0))
			_focus = source + Vector2(0,-360)
		"void_form":
			_scene_id = 4
			_focus = source + Vector2(0,-414)
	_tick = 0.0
	_hold = 1.65 if card == "void_form" else 1.2
	_build = .035
	_pulse = 0.0
	_burst = 0.0
	_last_stage = -1
	_update_uniforms()
	show()
	set_process(true)
	if _tracing:
		print("ASTRA_R2 sky ",card," tier=",tier," focus=",_focus," bounds=",_sky.size)

func touch(card: String, pos: Vector2, step: int, primary: bool) -> void:
	if _id != card or not visible:
		return
	var forge := card == "heirloom_hammer"
	if primary:
		_last_stage = step
		_build = 1.0 if forge else minf(1.0, step/7.0)
		_pulse = 1.0
		if card == "seven_stars" and step == 7:
			_burst = 1.0
		_hold = 1.27 if forge else (0.97 if step >= 7 else 1.05)
		if _scene_id != 0:
			_build = .73 + .27*_ascension
			_hold = 1.56 if _scene_id == 1 else .93
	var w := Wake.new()
	w.p = pos
	w.hot = forge
	w.heavy = forge or step == 7
	w.size = (302.0 if forge else (245.0 if w.heavy else 149.0))*(.67 + .165*_tier)
	w.duration = .90 if w.heavy else .43
	w.tint = Color("ffa044") if forge else (Color("ffcd7b") if w.heavy else Color("8e94ff"))
	if _scene_id == 1:
		w.tint = Color("ff9647")
		w.duration = .78
		w.size *= 1.47
	elif _scene_id == 2:
		w.tint = Color("c1d6ff")
	elif _scene_id == 3:
		w.tint = Color("ffd173")
		w.size *= 1.08 + _ascension*.49
		w.duration = .69
	if _waves.size() >= 14:
		_waves.pop_front()
	_waves.append(w)
	queue_redraw()

func finish(card: String) -> void:
	if _id != card:
		return
	if _scene_id != 0:
		if _scene_id != 4:
			_hold = minf(_hold,1.45 if _scene_id == 1 else .78)
		return
	_hold = minf(_hold, 1.08 if card == "heirloom_hammer" else (.75 if _last_stage >= 7 else .21))

func _process(delta: float) -> void:
	_tick += delta
	_hold -= delta
	_pulse = maxf(0.0,_pulse-delta*3.9)
	_burst = maxf(0.0,_burst-delta*1.60)
	for i in range(_waves.size()-1,-1,-1):
		_waves[i].elapsed += delta
		if _waves[i].elapsed >= _waves[i].duration:
			_waves.remove_at(i)
	if _hold <= 0.0 and _waves.is_empty():
		clear_fx()
		return
	var weight := .31 if _tier == 0 else (.76 if _tier == 1 else .96)
	var fade_in := .15 if _id == "heirloom_hammer" else .24
	if _scene_id != 0:
		fade_in = .14
		if _scene_id == 3:
			weight *= .55+.45*_ascension
	if _tier==0 and _id in ["heirloom_hammer","meteor_shower"]:weight=0.
	_density = weight*smoothstep(0.0,fade_in,_tick)*smoothstep(0.0,.44,_hold)
	_update_uniforms()
	queue_redraw()

func _update_uniforms() -> void:
	var area := (get_parent() as Control).size
	if area.x <= 0.0 or area.y <= 0.0:
		area = get_viewport_rect().size
	_sky.size = Vector2(area.x,area.y*.675)
	_shader.set_shader_parameter("pole", _focus/_sky.size)
	_shader.set_shader_parameter("age", minf(_tick,4.0))
	_shader.set_shader_parameter("tier",float(_tier))
	_shader.set_shader_parameter("fiery",1.0 if _id == "heirloom_hammer" else 0.0)
	_shader.set_shader_parameter("north",1. if _id=="seven_stars" else 0.)
	_shader.set_shader_parameter("bloom",_pulse)
	_shader.set_shader_parameter("density",_density)
	_shader.set_shader_parameter("finale",_burst)
	_shader.set_shader_parameter("build",_build)
	_shader.set_shader_parameter("scene_id",_scene_id)
	_shader.set_shader_parameter("ascension",_ascension)

func _wash(where: Vector2, radius: Vector2, color: Color, a: float) -> void:
	draw_texture_rect(_halo, Rect2(where-radius,radius*2.0),false,Color(color,a))

func _draw() -> void:
	for w in _waves:
		var u := w.elapsed/w.duration
		var rise := 1.0 - pow(1.0-u,3.0)
		var cover := (1.0-u)*(.52+.21*_tier)
		var reach: float = w.size*(.19+.81*rise)
		var c := w.tint
		_wash(w.p, Vector2(w.size*1.16,w.size*.24), c,cover*.77)
		_wash(w.p, Vector2(143,18),Color("fff2bb"),cover*.85)
		draw_set_transform(w.p,0,Vector2(1.0,.195))
		draw_arc(Vector2.ZERO,reach,.0,TAU,54,Color(c,cover*.60),4.4,true)
		draw_arc(Vector2.ZERO,reach*.94,.12,2.67,30,Color("fff2cf",cover*.8),2.6,true)
		if w.heavy and _tier > 0:
			draw_arc(Vector2.ZERO,reach*1.27,0.0,TAU,58,Color(c,cover*.44),2.6,true)
		draw_set_transform(Vector2.ZERO)
		if not w.hot or _tier < 1:
			continue
		# Stable fracture paths. Only the wave radius changes as the impact travels.
		for j in range(6+_tier*3):
			var angle := float(j)*2.39996+.04
			var dir := Vector2(cos(angle),sin(angle)*.22)
			var last := w.p
			for z in range(1,8):
				var f := z/7.0
				var kink := Vector2(sin(j*8.4+z*2.1)*13.0,cos(j*21.3-z*8.2)*4.5)
				var tip := w.p+dir*reach*f*(.78+.16*sin(j*1.77)) + kink
				var width := lerpf(3.3,.38,f)
				draw_line(last,tip,Color("ff590c",.68*cover),width*1.95,true)
				draw_line(last,tip,Color("fff5b5",cover),width,true)
				if z == 4 or z == 6:
					draw_line(tip,tip+dir*19.0-kink*2.0,Color(c,.79*cover),1.22,true)
				last = tip

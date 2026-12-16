extends Node2D
# The sky lives in the room's back VFX pass. A single, transient foreground
# pass paints the real contacts above creature sprites, never above the HUD.
const DOME := preload("res://astra_regent/vfx/sig_firmament.png")
const SEEDS := preload("res://astra_regent/vfx/sig_stardust.png")
const GALAXY := preload("res://astra_regent/vfx/sig_dust_galaxy.png")
const PALM := Vector2(64,-189)
const WHITE := Color("fffceb")
const GOLD := Color("ffda88")
const ROSE := Color("ff97c4")
const IRIS := Color("9874ff")
const ICE := Color("88efff")
const BLUE := Color("538efc")
const NIGHT := Color("181238")

# Warp only the original astronomical artwork. The ground and game world
# are never sampled, so even the deepest lens can't smear numbers or cards.
const CLOUD_SHADER := """
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D seeds : source_color, filter_linear, repeat_disable;
uniform float age;
uniform vec2 center;
uniform float amount;
uniform float twist;
uniform float blush;
uniform sampler2D galaxy : source_color, filter_linear, repeat_disable;
uniform vec4 stellar; // age, envelope, age of last real hit, quality
uniform vec4 stage;   // core UV, aspect ratio and projected radius
uniform vec4 spin;    // roll, inclination, consumed by lens, accumulated light
mat2 turn(float a) {
	float s=sin(a), c=cos(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
float bell(float x){return exp(-x*x);}

// A remote crescent catches the light of the core. The ring passes behind
// the body on its far side and cuts across its atmosphere on the near side.
vec3 crescent(vec3 bg, vec2 d, float t) {
	float r=length(d);
	vec2 ring=turn(.39)*d;
	float belt=length(ring*vec2(1.,5.7));
	float rim=bell((belt-1.70)*6.2)*(.52+.24*sin(79.*belt))+.37*bell((belt-2.03)*61.);
	float b=exp(-abs(r-1.)*5.)*.37;
	float face=clamp(.51+.53*d.x-.12*d.y,0.,1.);
	bg+=vec3(.27,.49,1.)*b*face;
	if (r<1.01) {
		float z=sqrt(max(.00001,1.-r*r));
		vec3 n=vec3(d,z);
		float l=max(dot(n,normalize(vec3(1.,-.14,-.37))),0.);
		float lat=dot(n,vec3(.38,.91,.18))+.012*sin(9.*n.x-.37*t);
		float gas=.74+.21*sin(28.*lat+.58*sin(18.*lat+t))+.08*sin(83.*lat+3.*n.x+t);
		vec3 surface=vec3(.027,.021,.082)+vec3(.23,.49,.94)*gas*(l+.074);
		surface+=vec3(.52,.64,.72)*pow(l,3.)+vec3(.50,.76,1.15)*face*exp(-z*5.4);
		bg=mix(bg,surface,1.-smoothstep(.986,1.006,r));
	}
	if (r>1. || ring.y>0.) bg+=vec3(.71,.84,1.)*rim*(.53+.36*face);
	return bg;
}

vec3 deep_field(vec3 back, vec2 uv, vec4 seeds_here) {
	float t=stellar.x;
	float quality=stellar.w;
	float sink=spin.z;
	vec2 delta=(uv-stage.xy)*vec2(stage.z,1.);
	vec2 q=turn(-spin.x)*delta/stage.w;
	// Intersect the camera ray with the oblique galactic plane. Nearby
	// stars sweep past faster than the outer dust and distant sky.
	q.y/=spin.y;
	q/=max(.6,1.+q.y*.17);
	float r=length(q);
	float corelight=exp(-r*4.1);
	float catch_up=1.-smoothstep(.0,.54,t);
	float phi=.46-t*(.21+.52*corelight)+catch_up*.68-sink*(1.26+1.18*corelight);
	vec2 p=turn(phi)*q;
	float outer=1.-smoothstep(.89,1.,r);
	vec3 spiral=texture(galaxy,p*.5+.5).rgb*outer;
	float clumps=0.;
	float lanes=0.;
	if(quality>.1 && r<.95){
		vec2 f=turn(.18+.074*t+.19*corelight)*p;
		vec3 high=texture(galaxy,f*.64+.5+vec2(.0,-.016)).rgb;
		clumps=high.b*high.b;
		lanes=max(0.,high.b-high.g*.83)*outer;
	}
	// Preserve dark channels between the arms. The original nebula and
	// stars remain just visible through the translucent outer edge.
	vec3 sky=back*vec3(.62,.62,.82)+vec3(.016,.019,.055);
	sky*=1.-.73*exp(-r*r*1.54);
	sky+=vec3(.19,.055,.36)*bell((r-.67)*2.7)*(.43+seeds_here.a);
	float bright=clamp(spiral.r*.4+spiral.g*.48+spiral.b*.36,0.,1.);
	float beat=exp(-stellar.z*7.);
	float wave=bell((r-.08-1.95*stellar.z)*8.)*exp(-stellar.z*2.85);
	vec3 ink=spiral*vec3(1.19,1.07,1.21);
	ink*=.98+.16*spin.w+.40*wave+.22*catch_up;
	ink+=vec3(.18,.25,.50)*clumps*.70;
	ink*=1.-clamp(lanes*.55,0.,.54);
	ink+=vec3(.41,.22,.10)*wave*(.23+.77*bright);
	// Leave dark seams between the inner arms. Apply a soft highlight
	// shoulder before adding the sun so only its tiny centre reaches white.
	float bulge=1.-smoothstep(.09,.57,r);
	ink*=mix(vec3(1.),vec3(.85,.62,.42),bulge);
	sky=sky*(1.-.42*bulge)+ink*(1.-min(vec3(.9),sky)*.74);
	vec3 knee=vec3(.61,.54,.59);
	vec3 span=vec3(.33,.34,.38);
	sky=min(sky,knee)+span*(1.-exp(-max(vec3(0.),sky-knee)/span));
	// The central sun is round even at grazing angles. Narrow diffraction
	// spikes and a warm light plume sit in a separate, unprojected plane.
	vec2 pole=delta/stage.w;
	float d=length(pole);
	float glare=bell(d*18.)*.24+bell(d*53.)*.79+bell(d*6.5)*.054;
	vec2 ray=turn(.10+spin.x*.36)*pole;
	float horiz=bell(ray.y*315.)*exp(-abs(ray.x)*6.);
	float vert=bell(ray.x*287.)*exp(-abs(ray.y)*22.);
	sky+=vec3(1.,.80,.60)*glare*(.84+.20*beat);
	sky+=vec3(1.,.86,.67)*(horiz+vert)*(.48+.18*beat);
	if(quality>1.5){
		vec2 planet=(uv-vec2(.112+.007*sin(.58*t),.367-.013*t/(1.+t)))*vec2(stage.z,1.)/.090;
		if(abs(planet.x)<2.29 && abs(planet.y)<1.55) sky=crescent(sky,planet,t);
	}
	return sky;
}
void fragment() {
	vec2 aspect = vec2(2.73,1.);
	vec2 xy = (UV-center)*aspect;
	float rr = length(xy);
	float swirl_angle = (1.2+.28*sin(.91*age))*twist*exp(-2.65*rr);
	vec2 flow = (turn(swirl_angle)*xy-xy)/aspect;
	vec2 sky = UV + flow;
	vec2 wind = vec2(.034*sin(age*.73),.043*cos(age*.84));
	vec2 uv = .5 + (sky-.5)*.882 + wind;
	uv.y += .092*sin(6.7*uv.x + .61*age) + .015*cos(19.*uv.x - age);
	vec3 mist = texture(TEXTURE,clamp(uv,vec2(.002),vec2(.998))).rgb;
	vec3 veil = texture(TEXTURE,clamp(vec2(uv.x,.90-uv.y)-wind*1.4,vec2(.002),vec2(.998))).rgb;
	vec4 grain = texture(seeds,(sky-.5)*.85+.5-wind*.46);
	float twinkle = .76+.24*sin(UV.x*141.0+UV.y*116.0+age*5.35);
	vec3 silk = mix(vec3(.45,.98,1.27),vec3(1.48,.77,1.05),smoothstep(.32,.78,sky.x));
	vec3 lit = mist*silk+vec3(.62,.079,.39)*veil.b*(.48+blush*.45);
	lit += vec3(.02,.005,.064)+twinkle*grain.a*grain.rgb*1.22;
	lit += vec3(.35,.093,.17)*blush*smoothstep(.32,.85,mist.b);
	float rim = smoothstep(.025,.17,UV.y)*(1.-smoothstep(.55,.99,UV.y));
	if(stellar.y>.001) {
		vec3 wide=deep_field(lit,UV,grain);
		float shade=1.-smoothstep(.58,.925,UV.y);
		wide*=.38+.62*shade;
		lit=mix(lit,wide,stellar.y);
		rim=mix(rim,smoothstep(.023,.114,UV.y)*(1.-smoothstep(.61,.991,UV.y)),stellar.y);
	}
	COLOR = vec4(lit,amount*rim);
}
"""

# Analytic inclined accretion disc. Three images of one rotating stream:
# the foreground, the upper arc bent over the shadow and its lower echo.
# The emission changes along the orbit, with a hot approaching side.
const LENS_SHADER := """
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform float age;
uniform float density;
uniform float surge;
uniform float pinch;
float filament(float u, float v, float t) {
	float f = u*34.0 + 1.6*sin(v*5.0-t*2.8) + .67*sin(v*11.0+u*6.0+t*1.6);
	return .71+.20*sin(f)+.12*sin(1.87*f+v*8.0)+.065*sin(3.61*f+v*17.0-t*7.0);
}
float glow(float x) { return 1./(1.+x*x); }
void fragment(){
	vec2 p=(UV-.5)*vec2(8.4,4.9);
	float r=length(p);
	float az=atan(p.y,p.x+.00002);
	float ax=abs(p.x);
	float side=clamp(.81-.21*p.x,.38,1.32);
	float hole=1.-smoothstep(.94,1.01,r);
	float envelope=glow((r-1.08)*2.54);
	float g=exp(-max(0.0,r-1.0)*1.48);
	float shade=.08+.10*sin(az*6.0-r*18.0+age*3.5);
	float photon=glow((r-1.013)*58.)+.43*glow((r-1.02)*18.);
	vec3 void_tint=vec3(.011,.004,.038)+vec3(.061,.014,.15)*pow(min(1.,r),7.);
	float y=p.y-.222+.096*min(ax,2.75);
	float bend=pow(max(0.,1.0-ax*ax*.372),.68);
	float reach=sqrt(max(.01,1.0-p.x*p.x*.084));
	float thickness=(.195+.038*surge)*reach+.020;
	float plume=1.-smoothstep(2.21,3.44,ax);
	float lobe=(y+1.399*bend)/thickness;
	float echo=(y-1.016*bend)/(thickness*.68);
	float haze_top=glow(lobe*1.14)*filament(lobe*.19,az,age);
	float haze_low=glow(echo*1.52)*filament(echo*.17,az,-age);
	float warp=plume*side*(haze_top*1.91+haze_low*.69)*(1.0-hole);
	float front=y/thickness;
	float radius=sqrt(p.x*p.x+front*front*.32);
	float band=glow(front*1.60)*1.61+.33*glow(front*.68);
	float short_edge=smoothstep(.84,2.41,ax);
	float flare=band*plume*side*filament(front*.19,ax*1.37,age)*(.72+.38*short_edge);
	float jets=glow((y-.033*sin(4.*p.x+age)) * 28.)*.39*(1.-smoothstep(2.69,4.10,ax));
	float matter=warp+flare+jets;
	float filament_heat=filament(r,az,age)*(.35+pinch*.20);
	float hot=glow((r-1.15)*9.4)*filament_heat;
	// Compress peaks before the engine bloom pass. Thin nested wakes
	// should stay honey-gold even where the folded arcs cross the disc.
	vec3 violet = vec3(.38,.116,.76)*g*(.78+shade)+vec3(.43,.085,.56)*envelope;
	vec3 emission=mix(violet,void_tint,hole);
	emission+=vec3(.27,.095,.53)*glow(front*.62)*plume;
	float stream=matter+hot+photon*.91+surge*.14*glow(front*5.);
	float ripples=.20+.80*filament(radius*.68,az,age*1.75);
	stream*=mix(1.,ripples,.49);
	vec3 metal=mix(vec3(.96,.32,.097),vec3(1.,.76,.322),smoothstep(.1,1.3,stream));
	metal=mix(metal,vec3(1.,.97,.77),smoothstep(1.32,3.42,stream));
	emission=mix(emission,metal,1.-exp(-1.96*stream));
	float alpha = clamp(hole + .96*envelope + matter*1.81 + g*.61 + glow(front*.69)*.50*plume,0.,1.);
	alpha*=1.-smoothstep(.82,1.,max(abs(UV.y-.5),abs(UV.x-.5))*2.);
	COLOR=vec4(emission,density*alpha);
}
"""

class Contact:
	var pos: Vector2
	var index: int
	var age := 0.0
	var gravity: bool
	var duration: float

var _front: Node2D
var _fx: Node2D
var _clouds: TextureRect
var _disc: TextureRect
var _halo: GradientTexture2D
var _events: Array[Contact] = []
var _clock := 0.0
var _rest_dt := 0.0
var _tier := 1
var _compact := false
var _slots := 0
var _other := PackedInt32Array()
var _hole := 0
var _orbit_age := 8.0
var _hole_age := 8.0
var _dust_age := 8.0
var _dust_left := 0.0
var _dust_x := 0
var _dust_hits := 0
var _dust_since_hit := 8.0
var _dust_release := -1.0
var _galaxy_pos := Vector2.ZERO
var _galaxy_size := 0.0
var _galaxy_roll := 0.0
var _galaxy_depth := 0.0
var _galaxy_gain := 0.0
var _galaxy_sink := 0.0
var _blast_age := 8.0
var _refund_age := 8.0
var _step_age := 8.0
var _flick_age := 8.0
var _flick_color := GOLD
var _actor := Transform2D.IDENTITY
var _unit := 1.0
var _area := Vector2(1920,1080)
var _focus := Vector2(1430,294)
var _dial := Vector2(480,344)
var _sky_alpha := 0.0
var _moon_alpha := 0.0
var _ring_alpha := 0.0
var _lens_r := 0.0
var _heat := 0.0
var _expand := 0.0
var _shine := 0.0
var _link := 0.0
var _trace := OS.get_environment("ASTRA_PREVIEW_TRACE") == "1"

func _plane(tag: String, source: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = tag
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture = DOME
	rect.show_behind_parent = true
	var code := Shader.new()
	code.code = source
	var mat := ShaderMaterial.new()
	mat.shader = code
	rect.material = mat
	rect.hide()
	add_child(rect)
	return rect

func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,.12,.30,.64,1.0])
	ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.83),Color(1,1,1,.42),Color(1,1,1,.08),Color(1,1,1,0)])
	_halo = GradientTexture2D.new()
	_halo.width = 96
	_halo.height = 96
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5,.5)
	_halo.fill_to = Vector2(1,.5)
	_halo.gradient = ramp
	clear_fx()

func setup(layer: Node2D) -> void:
	if is_instance_valid(_front):
		return
	_fx = layer
	_front = Node2D.new()
	_front.name = "AstraCosmosContacts"
	_front.z_index = 1
	_front.draw.connect(_draw_contacts)
	_front.hide()
	_fx.add_child(_front)

func _exit_tree() -> void:
	if is_instance_valid(_front):
		_front.hide()
		_front.queue_free()
	_front = null
	_fx = null

func clear_fx() -> void:
	_hole = 0
	_slots = 0
	_other.clear()
	_events.clear()
	_orbit_age = 8.0
	_hole_age = 8.0
	_dust_age = 8.0
	_dust_left = 0.0
	_dust_x = 0
	_dust_hits = 0
	_dust_release = -1.0
	_dust_since_hit = 8.0
	_galaxy_gain = 0.0
	_galaxy_sink = 0.0
	_blast_age = 8.0
	_refund_age = 8.0
	_step_age = 8.0
	_flick_age = 8.0
	_sky_alpha = 0.0
	_moon_alpha = 0.0
	_ring_alpha = 0.0
	_link = 0.0
	for part in [_front,_clouds,_disc]:
		if is_instance_valid(part):
			part.hide()
	set_process(false)
	hide()

func _style(tier: int, compact: bool) -> void:
	_tier = clampi(tier,0,2)
	if compact != _compact:
		clear_fx()
		_compact = compact

func set_powers(orbit_remaining: int, hole_amount: int, tier: int, compact: bool = false, extra_orbits: PackedInt32Array = PackedInt32Array()) -> void:
	_style(tier,compact)
	if compact:
		return
	var slots := clampi(orbit_remaining,0,4)
	var mass := maxi(0,hole_amount)
	if slots == _slots and mass == _hole and extra_orbits == _other:
		return
	if slots != _slots and _slots > 0 and slots != 0:
		_step_age = 0.0
	if _slots > 0 and slots == 0:
		_orbit_age = 8.0
		_refund_age = 8.0
		_step_age = 8.0
	if _hole > 0 and mass == 0:
		_hole_age = 8.0
		_blast_age = 8.0
		for i in range(_events.size()-1,-1,-1):
			if _events[i].gravity:
				_events.remove_at(i)
	_slots = slots
	_hole = mass
	_other = extra_orbits.duplicate()
	_wake()

func _wake() -> void:
	if not is_inside_tree() or not is_instance_valid(_fx):
		return
	show()
	set_process(true)
	_update_canvas()

func _update_canvas() -> void:
	if not is_instance_valid(_fx) or not _fx.is_inside_tree():
		clear_fx()
		return
	_actor = get_global_transform_with_canvas().affine_inverse()*_fx.get_global_transform_with_canvas()
	_unit = maxf(.05,_actor.x.length())
	var layer := get_parent() as Control
	_area = layer.size if is_instance_valid(layer) else Vector2.ZERO
	if _area.x<=0 or _area.y<=0:
		_area = get_viewport_rect().size
	var view := _area/_unit
	var base := _actor.origin/_unit
	var brightness := .52+.24*_tier
	var dusk := smoothstep(0,.18,_dust_age)*smoothstep(.0,.54,_dust_left)
	_heat = smoothstep(0,.102,_blast_age)*(1.-smoothstep(.24,.93,_blast_age))
	_expand = smoothstep(0,.32,_hole_age)*(1.-smoothstep(.78,1.54,_hole_age))
	_shine = smoothstep(0,.10,_refund_age)*(1.-smoothstep(.36,.98,_refund_age))
	var solar := smoothstep(0,.29,_orbit_age)*(1.-smoothstep(.81,1.42,_orbit_age))
	_link = maxf(solar,_shine)
	_sky_alpha = brightness*maxf(dusk,maxf(_heat*.62,maxf(_expand*.78,_link*.43)))
	var plunge := maxf(_heat,_expand)
	var has_hole := _hole>0 or _hole_age<1.54 or _blast_age<.95
	var has_orbit := _slots>0 or _orbit_age<1.42 or _refund_age<.98
	# Keep the nucleus to the right of the card stand. Leave a clear gap
	# for the event horizon when Black Hole is present.
	_galaxy_gain = 0.0
	if _dust_x>0 and _dust_left>0.0:
		var rise := smoothstep(0.,.44,_dust_age)
		var end := smoothstep(0.,.88,_dust_release)
		var charge := minf(float(_dust_hits)/8.,1.)
		_galaxy_gain = smoothstep(0.,.15,_dust_age)*smoothstep(0.,.68,_dust_left)
		_galaxy_sink = smoothstep(.035,.74,_blast_age)*end if has_hole and _blast_age<=_dust_release+.08 and _dust_release>=0. else 0.
		_galaxy_roll = -.174+.035*sin(_dust_age*1.6)-.066*end
		_galaxy_depth = .29+.068*rise+.028*sin(.91*_dust_age)+.08*end
		_galaxy_size = minf(view.x*.491,view.y*.87)*(.48+.49*rise+.085*charge+.08*end)*(1.-.76*_galaxy_sink)
		var nx := .607 if has_hole else .652
		_galaxy_pos = Vector2(view.x*nx,view.y*(.222-.013*rise+.015*end))
		_galaxy_pos = _galaxy_pos.lerp(_focus,_galaxy_sink)
		_sky_alpha = maxf(_sky_alpha, (.74+.125*_tier)*_galaxy_gain)
	_moon_alpha = 0.0
	_ring_alpha = 0.0
	if has_hole:
		_moon_alpha = (.71+.29*plunge)*smoothstep(0,.105,_hole_age)
		if _hole==0:
			_moon_alpha *= maxf(_expand,_heat)
	if has_orbit:
		_ring_alpha = smoothstep(0,.14,_orbit_age)
		if _slots==0:
			_ring_alpha *= _link
	var r0 := 28.0+3.0*_tier
	var max_r := (79.0+18.0*_tier)*minf(1.,view.y/1060.)
	_lens_r = lerpf(r0,max_r,plunge)*(1.0+.07*sin(16.0*_blast_age)*_heat)
	_focus = Vector2(view.x*.739,clampf(base.y-448.0,165.,view.y*.36))
	# Keep the local sky and a separate lens for each other player.
	var lane := int(_fx.get_meta("astra_lane", 0))
	if lane > 0:
		_sky_alpha = 0.0
		_lens_r *= 0.68
		_focus.x = view.x * float([0.60, 0.88, 0.49][(lane - 1) % 3])
	# The base game's power name rises through the air above the actor.
	var launch := smoothstep(0.,.22,_orbit_age)*(1.-smoothstep(.86,1.43,_orbit_age))
	_dial = Vector2(clampf(base.x+22.,162.,view.x-162.),maxf(192.,base.y-375.-41.*_link-78.*launch))
	if _sky_alpha > .012:
		if not is_instance_valid(_clouds):
			_clouds = _plane("AstraCosmosClouds",CLOUD_SHADER)
			move_child(_clouds,0)
			(_clouds.material as ShaderMaterial).set_shader_parameter("seeds",SEEDS)
		_clouds.size = Vector2(_area.x,_area.y*.674)
		var cloud_mat := _clouds.material as ShaderMaterial
		cloud_mat.set_shader_parameter("age",_clock)
		cloud_mat.set_shader_parameter("center",_focus*_unit/_clouds.size)
		cloud_mat.set_shader_parameter("amount",_sky_alpha*.97)
		cloud_mat.set_shader_parameter("twist",plunge*.94+_moon_alpha*.24)
		cloud_mat.set_shader_parameter("blush",dusk)
		if _galaxy_gain>.0:
			cloud_mat.set_shader_parameter("galaxy",GALAXY)
			cloud_mat.set_shader_parameter("stage",Vector4(_galaxy_pos.x/view.x,_galaxy_pos.y/(view.y*.674),view.x/(view.y*.674),_galaxy_size/(view.y*.674)))
			cloud_mat.set_shader_parameter("spin",Vector4(_galaxy_roll,_galaxy_depth,_galaxy_sink,minf(_dust_hits*.125,1.)))
		cloud_mat.set_shader_parameter("stellar",Vector4(_dust_age,_galaxy_gain,_dust_since_hit,float(_tier)))
		_clouds.show()
	elif is_instance_valid(_clouds):
		_clouds.hide()
	if _moon_alpha > .01:
		if not is_instance_valid(_disc):
			_disc = _plane("AstraCosmosDisc",LENS_SHADER)
		_disc.size = Vector2(8.4,4.9)*_lens_r*_unit
		_disc.pivot_offset = _disc.size*.5
		_disc.position = _focus*_unit-_disc.pivot_offset
		_disc.rotation = -.225-.091*plunge+.029*sin(_clock*1.07)
		var lens_mat := _disc.material as ShaderMaterial
		lens_mat.set_shader_parameter("age",_clock)
		lens_mat.set_shader_parameter("density",_moon_alpha)
		lens_mat.set_shader_parameter("surge",_heat)
		lens_mat.set_shader_parameter("pinch",plunge)
		_disc.show()
	elif is_instance_valid(_disc):
		_disc.hide()
	if is_instance_valid(_front):
		_front.visible = _flick_age<.36 or not _events.is_empty() or _refund_age<.93
		if _front.visible:
			_front.queue_redraw()
	queue_redraw()

func _light(pass_node: Node2D, p: Vector2, span: Vector2, tint: Color, power: float) -> void:
	if power > .003:
		pass_node.draw_texture_rect(_halo,Rect2(p-span,span*2.),false,Color(tint,minf(1.0,power)))

func _glint(layer: Node2D, p: Vector2, length_px: float, angle: float, c: Color, a: float) -> void:
	if a<.012 or length_px<1.:
		return
	var u := Vector2.from_angle(angle)*length_px
	var v := u.orthogonal()*.72
	var l := (u+v)*.16
	var r := (u-v)*.16
	layer.draw_colored_polygon(PackedVector2Array([p+u,p+l,p+v,p-r,p-u,p-l,p-v,p+r]),Color(c,a))
	if length_px>7:
		layer.draw_circle(p,length_px*.116,Color(WHITE,a))

func _ellipse(layer: Node2D, p: Vector2, axes: Vector2, tilt: float, c: Color, w: float) -> void:
	var points := PackedVector2Array()
	for j in range(61):
		points.append(p+(Vector2.from_angle(TAU*float(j)/60.)*axes).rotated(tilt))
	layer.draw_polyline(points,c,w,true)

func _crystal(p: Vector2, a: float, lit: bool, scale_factor: float, spark: float, index: int) -> void:
	var c := ICE if index%2==0 else GOLD
	var size := 14.0*scale_factor
	var hue := c if lit else Color("7c7899")
	_light(self,p,Vector2(71,71)*scale_factor,c,a*((.71 if lit else .20)+spark*.44))
	# Dark enamel mounts and a thin, bright north edge keep unlit cells distinct.
	draw_circle(p,size+3.,Color(NIGHT,a))
	draw_arc(p,size+1.,0,TAU,24,Color(GOLD,a*.88),2.,true)
	draw_arc(p,size+4.,3.58,5.92,11,Color(WHITE,a*.98),1.63,true)
	draw_circle(p,size*.84,Color(hue,a*(.92 if lit else .28)))
	draw_circle(p+Vector2(-2.,3.)*scale_factor,size*.53,Color(NIGHT,a*(.27 if lit else .87)))
	if lit:
		_glint(self,p,size*(1.17+.47*spark),-.21,WHITE,a)
		_glint(self,p+Vector2(10,-13),size*.46,.27,WHITE,a)
	else:
		draw_circle(p-Vector2(3,4)*scale_factor,size*.20,Color(WHITE,a*.58))

func _draw_orbit() -> void:
	var a := _ring_alpha
	var rock := _link
	var wind := smoothstep(.0,.68,_refund_age)
	var flash := smoothstep(0,.08,_step_age)*(1.-smoothstep(.075,.435,_step_age))
	var radius := 124.0+rock*71.0
	var phase := _clock*.45+TAU*wind
	var pt := _dial
	var sun := pt+Vector2(0.,-7.)
	_light(self,sun,Vector2(222,88),BLUE,a*(.18+.52*rock))
	_light(self,sun,Vector2(120,72),GOLD,a*(.23+.78*rock))
	# A fine dotted ecliptic and two precessing meridians. The four sockets
	# occupy fixed angular addresses, even while the armillary turns beneath.
	var tilt := -.122+.073*sin(_clock*.81)
	var axes := Vector2(radius,33.+rock*31.)
	_ellipse(self,pt,axes,tilt,Color(GOLD,a*.83),2.)
	_ellipse(self,pt,axes*Vector2(.95,.82),tilt,Color(ICE,a*.49),1.2)
	if rock>.005:
		var twist := .48*sin(_clock*1.99+2.*PI*wind)
		_ellipse(self,sun,Vector2(radius*.7,48.),twist+.31,Color(WHITE,a*rock*.92),2.2)
		_ellipse(self,sun,Vector2(radius*.47,76.),-twist-.59,Color(ICE,a*rock*.75),1.9)
		_ellipse(self,sun,Vector2(radius*.80,54.),-twist-.41,Color(GOLD,a*rock*.85),1.6)
		for i in range(18+_tier*8):
			var theta := float(i)*2.39996+phase*1.7
			var bead := sun+(Vector2.from_angle(theta)*Vector2(radius*1.22,74.)).rotated(tilt)
			draw_circle(bead,1.5+float(i%3)*.62,Color(WHITE,a*rock*.81))
	for i in range(2):
		var q := pt+(Vector2.from_angle(phase+i*PI)*axes).rotated(tilt)
		var tint := ICE if i==0 else GOLD
		_light(self,q,Vector2(37,37),tint,a*.8)
		_glint(self,q,10.+7.*rock,PI*.5+tilt,tint,a)
	_glint(self,sun,17.+32.*rock+11.*flash,.29,GOLD,a)
	_glint(self,sun,11.+17.*rock+8.*flash,.94,WHITE,a)
	if rock>.02:
		_light(self,sun,Vector2(165,12)*rock,WHITE,a*.65*rock)
	for i in range(4):
		var theta := PI*1.5+(float(i)-1.5)*.792
		var loc := pt+(Vector2.from_angle(theta)*axes).rotated(tilt)
		var lit := (i<4-_slots and _slots>0) or (_refund_age<.32)
		var spike := maxf(_shine,flash if i==3-_slots else 0.)
		_crystal(loc,a,lit,1.0+.29*rock+.12*spike,spike,i)
	# Additional Orbit instances may be applied on different plays. Never
	# combine their charge counts or let them obscure the combatant.
	for j in range(mini(3,_other.size())):
		var loc := pt+Vector2(0,-93.-22.*j-17.*rock)
		draw_line(loc-Vector2(39,0),loc+Vector2(39,0),Color(GOLD,a*.48),1.9,true)
		for i in range(4):
			var q := loc+Vector2(24.*(float(i)-1.5),0)
			draw_circle(q,7.,Color(NIGHT,a))
			draw_arc(q,6.,0,TAU,15,Color(GOLD,a*.87),1.5,true)
			if i<4-_other[j]:
				_glint(self,q,8.,.25,ICE,a)

# Each trajectory is drawn as an animated band of rays and grains. They
# represent one strike. Nothing on the path can callback into battle state.
func _filament(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color, fade: float, tail: float, tip: float, thickness: float, seed: float, fall: float = -1.) -> void:
	if fade<.015 or tip-tail<.01:
		return
	var samples := 15+5*_tier
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var aura := PackedColorArray()
	var edge := PackedVector2Array()
	var amount := clampf(fade,.0,1.)
	for i in range(samples+1):
		var k := float(i)/samples
		var at := lerpf(tail,tip,k)
		var p := a.bezier_interpolate(b,c,d,at)
		var opacity := pow(k,.31 if fall>=0. else .64)*amount
		var shade := color.lerp(WHITE,k*.83)
		points.append(p)
		colors.append(Color(shade,opacity))
		aura.append(Color(color,(.39 if fall>=0. else .23)*opacity))
		edge.append(p+Vector2(13.*sin(7.3*at+seed),14.*cos(6.1*at-seed))*thickness*sin(k*PI))
	draw_polyline_colors(points,aura,26.*thickness,true)
	draw_polyline_colors(points,colors,4.6*thickness,true)
	draw_polyline_colors(edge,colors,1.65*thickness,true)
	if fall>=0.:
		# The first image already touches the real target. A moving packet
		# of gold races down the remaining wake on the next few frames.
		var packet := lerpf(.19,1.,smoothstep(.0,.365,fall))
		var head := a.bezier_interpolate(b,c,d,packet)
		var flare := amount*(1.-smoothstep(.25,.55,fall))
		_light(self,head,Vector2(88,88),GOLD,flare)
		_glint(self,head,35.,seed+fall,WHITE,flare)
		for i in range(12+_tier*8):
			var f := fposmod(i*.75488+fall*1.92,1.)
			var q := a.bezier_interpolate(b,c,d,f)
			var offset := Vector2.from_angle(2.39*i+seed)*(9.+float(i%6)*7.)
			_glint(self,q+offset,4.+float(i%5)*1.64,seed+i,GOLD,amount*sin(f*PI))
	if _tier>0:
		for i in range(samples):
			var f := fposmod(i*.618+seed+_clock*.91,1.)
			var at := lerpf(tail,tip,f)
			var p := a.bezier_interpolate(b,c,d,at)
			var q := p+Vector2.from_angle(i*2.39+seed)*(4.+float(i%7)*5.5)*thickness
			draw_circle(q,1.22+float(i%4)*.45,Color(WHITE,amount*sin(f*PI)))
	_glint(self,points[-1],20.*thickness,.35+seed,WHITE,amount)
	_light(self,points[-1],Vector2(65,65)*thickness,color,amount*.85)

func _palm(tint: Color) -> void:
	_flick_age = 0.0
	_flick_color = tint
	_wake()

func begin_cast(card_id: String, tier: int, compact: bool = false, star_x: int = -1) -> void:
	_style(tier,compact)
	if compact or (card_id == "stardust" and star_x == 0):
		_palm(IRIS if card_id=="black_hole" else (ICE if card_id=="orbit" else GOLD))
		return
	match card_id:
		"orbit":
			_orbit_age = 0.0
		"black_hole":
			_hole_age = 0.0
		"stardust":
			_dust_age = 0.0
			_dust_left = 2.0
			_dust_x = maxi(1,star_x)
			_dust_release = -1.0
			_dust_since_hit = 8.0
			_dust_hits = 0
			if _trace:
				print("ASTRA_R8 galaxy begin x=",star_x," tier=",_tier)
		_:
			return
	_wake()

func hit(card_id: String, hit_pos: Vector2, step: int, primary: bool) -> void:
	if card_id not in ["stardust","black_hole"]:
		return
	var gravity := card_id == "black_hole"
	if _compact:
		if primary:
			_palm(IRIS if gravity else GOLD)
		return
	if gravity:
		if primary:
			_blast_age = 0.0
			if _dust_left > 0.0:
				_dust_left = maxf(.86,_dust_left)
	else:
		if _dust_left <= 0.0:
			_dust_age = 0.0
		_dust_left = maxf(_dust_left,1.45)
		if primary and _dust_x>0:
			_dust_hits += 1
			_dust_since_hit = 0.0
			if _trace:
				print("ASTRA_R8 galaxy pulse step=",step)
	var e := Contact.new()
	e.index = maxi(1,step)
	e.pos = hit_pos
	e.gravity = gravity
	e.duration = .74 if gravity else .48
	if _events.size() >= 18:
		_events.pop_front()
	_events.append(e)
	_wake()

func orbit_refund(amount: int) -> void:
	if amount <= 0:
		return
	if _compact:
		_palm(ICE)
		return
	_refund_age = 0.0
	_wake()

func finish(card_id: String) -> void:
	if card_id == "stardust" and _dust_x>0 and _dust_left>0.0 and _dust_release<0.:
		_dust_release = 0.0
		_dust_left = 1.1 if _dust_hits>0 else .28
		if _trace:
			print("ASTRA_R8 galaxy finish hits=",_dust_hits)

func _process(delta: float) -> void:
	_clock += delta
	_orbit_age += delta
	_hole_age += delta
	_dust_age += delta
	_dust_since_hit += delta
	if _dust_release>=0.0:
		_dust_release += delta
	_dust_left = maxf(0.0,_dust_left-delta)
	if _dust_left<=0.:
		_dust_x = 0
	_blast_age += delta
	_refund_age += delta
	_step_age += delta
	_flick_age += delta
	for i in range(_events.size()-1,-1,-1):
		_events[i].age += delta
		if _events[i].age >= _events[i].duration:
			_events.remove_at(i)
	var active := _dust_left>0.0 or _hole_age<1.56 or _orbit_age<1.45 or _refund_age<1.1 or _step_age<.45 or _blast_age<1.04 or _flick_age<.36 or not _events.is_empty()
	if not active and _slots==0 and _hole==0:
		clear_fx()
		return
	if not active:
		_rest_dt += delta
		if _rest_dt < .048:
			return
	_rest_dt = 0.0
	_update_canvas()

# Project the star clusters through the same tilted disc as the sky shader.
# The two signed heights separate the near dust from the more distant arms.
func _star_point(phase: float, r: float, height: float) -> Vector2:
	var v := Vector2.from_angle(phase)*r
	var proj := 1.0 / (1.0-.17*v.y)
	v.y = v.y*_galaxy_depth + height
	return _galaxy_pos + v.rotated(_galaxy_roll)*(_galaxy_size*proj)

func _draw_constellations(view: Vector2) -> void:
	var gain := _galaxy_gain*(.55+.225*_tier)*(1.-_galaxy_sink*.77)
	var t := _dust_age
	var after := smoothstep(.0,.92,_dust_release)
	var surge := exp(-_dust_since_hit*7.0)
	var beam := gain*(.59+.16*surge+.23*after)
	var tilt := _galaxy_roll*.42
	_glint(self,_galaxy_pos,46.*gain*(1.+.29*surge),tilt+.785,WHITE,.94*gain)
	# Faint, slowly precessing stellar diffraction in front of the dust.
	for k in range(4):
		var axis := Vector2.from_angle(tilt+.5*PI*k)
		var length_px := (196.0 if k%2==0 else 79.0)*gain*(1.+.17*surge+.26*after)
		var w := axis.orthogonal()*(2.0+surge)
		var p := _galaxy_pos
		draw_colored_polygon(PackedVector2Array([p-w,p+axis*length_px,p+w]),Color(WHITE,beam*.74))
	if _tier==0:
		return
	var sweep := .69*smoothstep(0.,.54,t)+1.08*_galaxy_sink
	var born := 1.0-smoothstep(0.,.46,t)
	var density := 50+_tier*35
	for i in range(density):
		var seed := float(i)
		var r := .128+.824*fposmod(seed*.618034,.9999)
		var omega := .23+.55*exp(-r*4.)+.09*sin(seed*456.81)
		var a := (float(i%3)*TAU/3.)+2.73*log(.112+r)+.24*r-.46+t*omega+sweep-.69
		var vertical := .085*sin(5.7*seed+.63*t)
		var p := _star_point(a,r,vertical)
		if p.x<3. or p.x>view.x-3. or p.y<view.y*.086 or p.y>view.y*.51:
			continue
		var fade := smoothstep(.086,.13,p.y/view.y)*(1.-smoothstep(.35,.51,p.y/view.y))
		var intensity := (.55+.39*sin(t*4.13+seed*93.6))*gain*fade
		var shade := ICE if i%3==0 else (GOLD if i%3==1 else WHITE)
		var depth := .72+.26*sin(a)
		var extent := (2.45+float(i%5)*1.15)*depth
		if i%7==0:
			_glint(self,p,extent*2.94,tilt+.34*t,shade,intensity)
			_light(self,p,Vector2.ONE*extent*5.1,shade,intensity*.52)
		else:
			draw_circle(p,maxf(.7,extent*.39),Color(shade,intensity),true,-1.,true)
		if i%4==0 or born>.05 or _galaxy_sink>.05:
			var head := p
			for j in range(1,5):
				var u := j*.25
				var q := _star_point(a-u*(.034+.20*born+.63*_galaxy_sink+.09*after),r*(1.+_galaxy_sink*u*.29),vertical)
				draw_line(head,q,Color(shade,intensity*(1.-u*.91)*.71),1.45,true)
				head = q

func _draw() -> void:
	if _compact:
		return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*_unit)
	var hand := (_actor*PALM)/_unit
	var view := _area/_unit
	var dust := smoothstep(.0,.14,_dust_age)*smoothstep(.0,.46,_dust_left)
	var swirl := maxf(_expand,_heat)
	# Shared upper stream. It starts on the sun of the orrery if one exists,
	# otherwise the hand. Only gravity can bend it toward the event horizon.
	var elevated := _ring_alpha>.01
	var start := _dial if elevated else hand
	var end := _focus+Vector2(-_lens_r*1.18,.45*_lens_r) if _moon_alpha>.0 else Vector2(view.x*.815,_dial.y-68.)
	if _galaxy_gain>.004:
		_draw_constellations(view)
		var knot := _star_point(3.48+.21*sin(_dust_age*1.85),.182,-.014)
		end = end.lerp(knot,smoothstep(.0,.34,_galaxy_gain)*(1.-_galaxy_sink))
	var bridge := maxf(dust,swirl)
	bridge *= 1.-.46*_galaxy_gain
	if bridge>.015:
		var y := clampf(_dial.y-193.,124.,view.y*.33)
		var sweep := smoothstep(.0,.33,minf(_dust_age,minf(_hole_age,_blast_age)))
		for j in range(1+_tier):
			var offset := float(j)*45.
			var tone := GOLD if j==0 else (ROSE if j==1 else ICE)
			var bend := Vector2(start.x+180.,y+offset-35.)
			var far := Vector2(end.x-225.-offset,y-28.+sin(_clock*2.+j)*62.)
			var tail := maxf(.0,sweep-.84-float(j)*.05)
			_filament(start,bend,far,end,tone,bridge*(.95-.17*j),tail,sweep,.71-.12*j,2.5*j)
		for k in range(18+19*_tier):
			var u := fposmod(.61803399*k+.56*_clock+.17*swirl,1.)
			var q := start.bezier_interpolate(Vector2(start.x+195.,y),Vector2(end.x-285.,y+35.),end,u)
			q += Vector2.from_angle(k*2.39+_clock*.58)*(21.+float(k%7)*14.)*sin(PI*u)
			var a := bridge*sin(u*PI)
			_glint(self,q,3.7+float(k%5)*1.96,_clock+.6*k,WHITE if k%2==0 else GOLD,a)
	if _ring_alpha>.012:
		_draw_orbit()
		var orb := minf(_refund_age,_orbit_age)
		if orb<.80:
			var rise := smoothstep(.0,.44,orb)
			var lag := smoothstep(.16,.80,orb)
			var flash := _ring_alpha*(1.-smoothstep(.44,.80,orb))
			var f := _dial+Vector2(177.,-65.)
			var g := hand+Vector2(172.,-58.)
			if _refund_age<_orbit_age:
				_filament(_dial,f,g,hand,ICE,flash,lag,rise,1.43,1.6)
			else:
				_filament(hand,g,f,_dial,GOLD,flash,lag,rise,.92,.4)
	if _moon_alpha>.01 and swirl>.015:
		var r := _lens_r
		var theta := -.225-.091*swirl+.029*sin(_clock*1.07)
		for k in range(15+18*_tier):
			var phase := fposmod(k*.3877+_clock*.52+.24*_heat,1.)
			var angle := .87*k+.83*_clock+3.4*phase
			var dist := r*(1.54+2.12*(1.-phase))
			var q := (Vector2.from_angle(angle)*Vector2(dist,.34*dist)).rotated(theta)
			if q.length()<r*1.15:
				continue
			var brightness := swirl*sin(phase*PI)
			var tone := GOLD if k%3==0 else Color("c3aeff")
			var v := (Vector2.from_angle(angle-.14)*Vector2(dist+13.,dist*.34+3.)).rotated(theta)
			draw_line(_focus+v,_focus+q,Color(tone,.65*brightness),1.4,true)
			if k%3==0:
				_glint(self,_focus+q,6.+float(k%5),angle,tone,brightness)
	for e in _events:
		var u := e.age/e.duration
		var target := (_actor*e.pos)/_unit
		var s := float(e.index)
		if e.gravity:
			# Across a group, one lens pulse collects separate target streams.
			var side := 1.0 if target.x>_focus.x else -1.0
			var anchor := _focus+Vector2(side*_lens_r*.88,-side*_lens_r*.32)
			var gate := anchor+Vector2(side*188.,115.)
			var bow := target+Vector2(side*125.,-207.)
			var head := .16+.84*smoothstep(.0,.60,u)
			var tail := smoothstep(.09,.98,u)
			var a := (1.-smoothstep(.48,.98,u))*(.6+.2*_tier)
			_filament(target,bow,gate,anchor,IRIS,a,tail,head,1.14,target.x*.013)
			if _tier>0:
				_filament(target+Vector2(-side*40.,0.),bow-Vector2(side*172.,0.),gate,anchor,ROSE,a*.83,tail,head,.53,target.y*.02)
		else:
			var side := 1.0 if e.index%2==0 else -1.0
			var variance := sin(s*2.4)
			var x := clampf(target.x+side*239.+variance*167.,view.x*.352,view.x*.944)
			var source := Vector2(x,view.y*(.149+.065*fposmod(s*.618,1.)))
			if _galaxy_gain>.01:
				var azimuth := (.54 if e.index%2==0 else 2.51)+.42*variance
				var launch := _star_point(azimuth,.28+.184*fposmod(s*.618,1.),-.041)
				source = Vector2(clampf(launch.x,view.x*.335,view.x*.926),clampf(launch.y,view.y*.118,view.y*.339))
			if _moon_alpha>.0 and source.distance_to(_focus)<_lens_r*1.58:
				source = _focus+Vector2(side*_lens_r*1.82,-side*_lens_r*.47)
			var bend := source+Vector2(side*234.,86.+39.*variance)
			var approach := target+Vector2(-side*(151.+74.*variance),-174.)
			var a := (1.0-smoothstep(.23,.83,u))*(.59+.20*_tier)
			var hue := GOLD if e.index%3==0 else (ICE if e.index%3==1 else ROSE)
			_filament(source,bend,approach,target,hue,a,smoothstep(.09,.83,u),1.,1.63,s,u)
			if _tier>0:
				_filament(source+Vector2(side*90.,17.),bend+Vector2(-side*142.,-63.),approach,target,GOLD,a*.91,smoothstep(.06,.75,u),1.,.84,-s)
			_glint(self,source,29.*(1.-u),.27,hue,a)
	draw_set_transform(Vector2.ZERO)

func _draw_contacts() -> void:
	if _flick_age<.36:
		var t := _flick_age/.36
		var a := 1.-smoothstep(.23,1.,t)
		_light(_front,PALM,Vector2(78,78),_flick_color,a*.76)
		_glint(_front,PALM,11.+20.*sin(PI*t),2.8*t,WHITE,a)
		_ellipse(_front,PALM,Vector2(21.+51.*t,11.+17.*t),-.29,Color(_flick_color,a),2.)
	if _compact:
		return
	if _refund_age<.93:
		var t := _refund_age
		var a := smoothstep(.26,.43,t)*(1.-smoothstep(.49,.93,t))
		_light(_front,PALM,Vector2(124,105),ICE,a*.64)
		_glint(_front,PALM,51.*a,t,WHITE,a)
		for i in range(4):
			var p := PALM+Vector2.from_angle(.38+i*PI*.5+t*4.0)*(65.-39.*a)
			_glint(_front,p,13.,.6*t,GOLD,a)
	for e in _events:
		var u := e.age/e.duration
		var a := (1.-smoothstep(.09,.74,u))*(.55+.22*_tier)
		if a<.007:
			continue
		var p := e.pos
		var phase := e.index*2.39996
		var tint := IRIS if e.gravity else (GOLD if e.index%3==0 else (ICE if e.index%3==1 else ROSE))
		_light(_front,p,Vector2(140,99),tint,.76*a)
		_light(_front,p,Vector2(142,21),GOLD,.56*a)
		if e.gravity:
			var compress := 1.-smoothstep(.0,.52,u)
			var width := 37.+112.*compress
			_ellipse(_front,p,Vector2(width,width*.26),-.26,Color(ROSE,a*.87),3.)
			_ellipse(_front,p,Vector2(width*.83,width*.41),.31,Color(GOLD,a),2.4)
			_glint(_front,p,19.+34.*(1.-compress),-.27,WHITE,a)
		else:
			var flash := 1.-smoothstep(.018,.44,u)
			_glint(_front,p,68.*flash,phase,tint,a)
			_glint(_front,p,49.*flash,phase+.83,WHITE,a)
		for j in range(7+_tier*4):
			var axis := Vector2.from_angle(phase+j*2.39996)
			var reach := 51.+float(j%5)*18.
			var travel := smoothstep(.0,.68,u)
			var radius := reach*((1.-travel) if e.gravity else travel)
			var q := p+axis*(12.+radius)
			var hue := WHITE if j%2==0 else GOLD
			_front.draw_line(q,q-axis*14.0,Color(hue,a*.86),1.88,true)
			if j%2==0:
				_glint(_front,q,9.0*(1.-u),phase+2.3*u,hue,a)

extends Node2D
# The sky lives in the room's back VFX pass. A single, transient foreground
# pass paints the real contacts above creature sprites, never above the HUD.
const DOME := preload("res://astra_regent/vfx/sig_firmament.png")
const SEEDS := preload("res://astra_regent/vfx/sig_stardust.png")
var GALAXY: Texture2D:
	get:
		if GALAXY == null:
			GALAXY = load("res://astra_regent/vfx/sig_dust_galaxy.png") as Texture2D
		return GALAXY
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
uniform vec4 nursery;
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
	float phi=.48+t*(1.43+.62*corelight)+.91*(t-.23*(1.-exp(-t/.23)));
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
 vec2 arm=q-nursery.xy;
 vec2 axis=normalize(nursery.xy+vec2(.0001));
 float ring=dot(arm,axis);
 float along=dot(arm,vec2(axis.y,-axis.x));
 float wavefront=bell((ring-.09*along+along*along*.83)*14.)*bell((along+.081)*4.52);
 float froth=(.34+bright+.61*clumps)*wavefront*nursery.z;
 ink+=froth*vec3(.135,.78,1.63);
 ink*=1.-.56*nursery.w*wavefront;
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
	float horiz=bell(ray.y*315.)*exp(-abs(ray.x)*36.);
	float vert=bell(ray.x*287.)*exp(-abs(ray.y)*36.);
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

# Cache only the ray solution. Every seat retains its own material and timers.
const LENS_SHADER := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform float age;
uniform float density;
uniform float surge;
uniform float pinch;
uniform sampler2D paths : filter_linear,repeat_disable;
uniform sampler2D grains : filter_linear,repeat_enable;
uniform sampler2D sky_map : source_color,filter_linear,repeat_disable;
const bool HIGH_VIEW = false;

float sat7(float f){return clamp(f,0.,1.);}
float fall7(float d,float k){return exp(-abs(d)*k);}
float sq7(float x){return x*x;}
float gate7(float d,float width){return exp(-sq7(d*width));}

// Same luminous disk sampled at successive intersections of the bent ray.
// Later passes are seen through the thinner outer bands of the first one.
vec4 emission7(float u,float phi,float x,float incl,float turn,float order){
 float R=1./max(.001,u);
 float inner=2.694;
 float outer=HIGH_VIEW?8.37:9.16;
 if(R<inner-.31||R>outer+1.)return vec4(.0);
 float a=atan(cos(phi)/cos(incl),sin(phi)*x+.00001);
 float lane=log(R/inner);
 float speed=pow(inner/R,1.49);
 float orbit=a*.159154943+turn*(.22+.662*speed);
 float warm=pow(sat7(1.-lane*.72),1.11);
 vec2 f=vec2(orbit*3.+.077*lane,lane*2.73+.084*turn);
 vec3 g=texture(grains,f).rgb;
 vec3 n=texture(grains,vec2(orbit*7.,lane*7.2-.26*turn)+.057*g.gr).rgb;
 float turbulence=.51*g.b+.37*n.g+.12*g.r;
 float width=sat7(R*.018);
 float track=R+.198*(g.g-.5)+.091*(n.b-.5);
 float alpha=smoothstep(inner-.168-width*.39,inner+.18+width,track);
 alpha*=1.-smoothstep(outer-3.93,outer+.237,track);
 float swirl=.044*sin(4.*a+32.*lane+turn*3.)+.074*(n.b-.57);
 float filaments=.5+.5*sin(96.*(lane+swirl*.296)+2.*g.r+3.4*turn);
 float ring=fall7(lane-.128+.017*g.b,26.)+.59*fall7(lane-.319+.022*n.g,17.);
 float knots=sat7((turbulence-.29)*2.18);
 float approaching=sat7(.5-.55*cos(a)*cos(incl));
 float asym=.593+1.13*pow(approaching,1.8);
 float heat=(.543+.398*filaments+.387*ring+knots*knots*.73)*(.52+.71*warm);
 heat*=asym*(1.+.34*surge)*(.68+.32*pinch);
 vec3 rim=HIGH_VIEW?vec3(.154,.078,.462):vec3(.471,.052,.014);
 vec3 body=HIGH_VIEW?vec3(.512,.277,.997):vec3(1.,.382,.075);
 vec3 hot=HIGH_VIEW?vec3(.344,.842,1.):vec3(1.,.793,.384);
 vec3 c=mix(rim,body,sat7(heat*.833+.12*knots));
 c=mix(c,hot,sat7(heat-.84));
 c=mix(c,vec3(1.,.966,.913),sat7(.6*(heat-1.69)));
 float teeth=pow(1.-abs(sin(53.*lane+swirl*3.+.88*turn)),3.);
 c*=.538+.322*knots+.217*teeth+.221*filaments+.125*warm;
 c+=body*(.251+.29*knots)*ring;
 alpha*=sat7(.558+.357*warm+.152*knots);
 return vec4(c,alpha*(1.-.126*order));
}

void fragment(){
 vec2 p=(UV-.5)*vec2(8.4,4.9);
 float r=max(.0002,length(p));
 vec2 n=p/r;
 float phi=atan(n.y,n.x+.00001);
 float incl=HIGH_VIEW?.461+.071*pinch:.139+.027*pinch;
 float crossing=atan(sin(incl),n.y*cos(incl));
 vec4 u=texture(paths,vec2(r/5.12,(.5+256.*crossing/3.14159265)/257.));
 float turn=age*.318;
 vec4 front=emission7(u.r,crossing,n.x,incl,turn,.0);
 vec4 back=emission7(u.g,crossing+3.14159265,n.x,incl,turn,1.);
 vec4 inner=emission7(u.a,crossing+6.28318531,n.x,incl,turn,2.);
 float dark=1.-smoothstep(.989,1.006,r);
 float ring=fall7(r-1.008,66.)+.49*fall7(r-1.034,34.);
 float haze=fall7(r-1.083,2.59);
 vec2 uv1=vec2(.517,.449)+n*.214*sin(max(u.b,.0)*1.32)+p*.056;
 vec3 field=texture(sky_map,clamp(uv1,vec2(.002),vec2(.998))).rgb;
 vec3 deep=mix(vec3(.037,.018,.094)+field*.659,vec3(.001,.001,.008),dark);
 vec3 tint=HIGH_VIEW?vec3(.417,.213,.969):vec3(.876,.328,.113);
 vec3 line=HIGH_VIEW?vec3(.451,.867,1.):vec3(1.,.791,.389);
 vec3 c=deep+tint*haze*.312*(1.-dark)+line*ring*.79;
 float alpha=sat7(dark+.839*haze+.376*ring);
 for(int i=0;i<3;i++){
  vec4 gas=i==0?inner:(i==1?back:front);
  c=mix(c,gas.rgb,gas.a);
  alpha=max(alpha,gas.a);
 }
 // Sparse, turbulent wakes above and below the hot plasma sheet.
 float rad=abs(p.x);
 float y=p.y-(HIGH_VIEW?.534:.131)*sqrt(max(.0,3.24-p.x*p.x));
 float wind=gate7(y,HIGH_VIEW?1.96:3.7)*(1.-smoothstep(2.38,4.047,rad));
 float softness=wind*(.28+.33*front.a);
 c+=tint*softness*(.27+.501*pinch);
 alpha=max(alpha,softness);
 // At rest retain a thin luminous rim rather than a black speck over
 // a bright galaxy. Fade it as soon as the disk grows to full scale.
 float edge7=fall7(r-1.069,12.1)*(1.-pinch);
 c+=line*edge7*.763;
 // The shadow is behind the near-side disk, not a filter on its light.
 c*=1.-dark*gate7(r,1.11)*.71*(1.-front.a);
 alpha=max(alpha,.97*edge7);
 float frame=1.-smoothstep(.816,.998,max(abs(UV.x-.5),abs(UV.y-.5))*2.);
 COLOR=vec4(c,sat7(alpha*density*(1.+dark*.42+.27*(1.-pinch)))*frame);
}
"""
static var _c7_paths: ImageTexture
static func _c7_tables() -> ImageTexture:
	if _c7_paths==null:
		var bytes := FileAccess.get_file_as_bytes("res://astra_regent/vfx/c7_orbits.f32")
		var solution := Image.create_from_data(1024,257,false,Image.FORMAT_RGBAF,bytes)
		_c7_paths=ImageTexture.create_from_image(solution)
	return _c7_paths

class Contact:
	var release := Vector3(0.,0.,-1.)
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
var _blast_age := 8.0
var _refund_age := 8.0
var _step_age := 8.0
var _flick_age := 8.0
var _flick_color := GOLD
var _actor := Transform2D.IDENTITY
var _unit := 1.0
var _area := Vector2(1920,1080)
var _focus := Vector2(1430,294)
var _cp_adding := false
const SKYWAY := preload("res://astra_regent/scripts/astra_cp_orbit.gd")
var _skyway: Node2D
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
	_cp_adding=false
	if is_instance_valid(_skyway):_skyway.call("sleep_now")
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
		var rise := smoothstep(0.,.21,_dust_age)
		var end := smoothstep(0.,.88,_dust_release)
		var charge := minf(float(_dust_hits)/8.,1.)
		_galaxy_gain = smoothstep(-.028,.096,_dust_age)*smoothstep(0.,.68,_dust_left)
		_galaxy_roll = -.174+.035*sin(_dust_age*1.6)-.066*end
		_galaxy_depth = .29+.068*rise+.028*sin(.91*_dust_age)+.08*end
		_galaxy_size = minf(view.x*.491,view.y*.87)*(.69+.28*rise+.085*charge+.08*end)
		var nx := .607 if has_hole else .652
		_galaxy_pos = Vector2(view.x*nx,view.y*(.222-.013*rise+.015*end))
		_sky_alpha = maxf(_sky_alpha, (.74+.125*_tier)*_galaxy_gain)
	_moon_alpha = 0.0
	_ring_alpha = 0.0
	if has_hole:
		_moon_alpha = (.71+.29*plunge)*smoothstep(0,.105,_hole_age)
		if _hole==0:
			_moon_alpha *= maxf(_expand,_heat)
	if has_orbit:
		_ring_alpha = 1. if _cp_adding or not _other.is_empty() else smoothstep(0,.14,_orbit_age)
		if _slots==0:
			_ring_alpha *= _link
	var r0 := 28.0+3.0*_tier
	var max_r := (93.0+21.0*_tier)*minf(1.,view.y/1060.)
	_lens_r = lerpf(r0,max_r,plunge)*(1.0+.07*sin(16.0*_blast_age)*_heat)
	_focus = Vector2(view.x*.739,clampf(base.y-448.0,view.y*.293,view.y*.36))
	# Keep the local sky and a separate lens for each other player.
	var lane := int(_fx.get_meta("astra_lane", 0))
	if lane > 0:
		_sky_alpha = 0.0
		_lens_r *= 0.68
		_focus.x = view.x * float([0.60, 0.88, 0.49][(lane - 1) % 3])
	if _ring_alpha>.002:
		if not is_instance_valid(_skyway):
			_skyway=SKYWAY.new()
			_skyway.name="AstraOrbitalArc"
			add_child(_skyway)
			_skyway.call("bind_actor",_fx,_halo)
		_skyway.transform=_actor
		_skyway.call("sync",_clock,_tier,_slots,_other,_orbit_age,_step_age,_refund_age,_ring_alpha,_link,_heat)
	elif is_instance_valid(_skyway) and _skyway.visible:_skyway.call("sleep_now")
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
			cloud_mat.set_shader_parameter("nursery",_c7_emission())
			cloud_mat.set_shader_parameter("stage",Vector4(_galaxy_pos.x/view.x,_galaxy_pos.y/(view.y*.674),view.x/(view.y*.674),_galaxy_size/(view.y*.674)))
			cloud_mat.set_shader_parameter("spin",Vector4(_galaxy_roll,_galaxy_depth,0.,minf(_dust_hits*.125,1.)))
		cloud_mat.set_shader_parameter("stellar",Vector4(_dust_age,_galaxy_gain,_dust_since_hit,float(_tier)))
		_clouds.show()
	elif is_instance_valid(_clouds):
		_clouds.hide()
	if _moon_alpha > .01:
		if not is_instance_valid(_disc):
			_disc = _plane("AstraCosmosDisc",LENS_SHADER)
			var optics := _disc.material as ShaderMaterial
			optics.set_shader_parameter("paths",_c7_tables())
			optics.set_shader_parameter("grains",load("res://astra_regent/vfx/rp_v3_v5_turbine.png"))
			optics.set_shader_parameter("sky_map",GALAXY)
		_disc.size = Vector2(8.4,4.9)*_lens_r*_unit
		_disc.pivot_offset = _disc.size*.5
		_disc.position = _focus*_unit-_disc.pivot_offset
		_disc.rotation = -.116-.054*plunge+.021*sin(_clock*1.07)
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
			_cp_adding=_slots>0 and is_instance_valid(_skyway) and _skyway.visible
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
	var disk_release := Vector3(0.,0.,-1.) if gravity else _c7_detach(maxi(1,step))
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
	e.release = disk_release
	e.gravity = gravity
	e.duration = .74 if gravity else .48
	if _events.size() >= 18:
		_events.pop_front()
	_events.append(e)
	_wake()

func orbit_refund(amount: int,instance: int = 0) -> void:
	if amount <= 0:
		return
	if _compact:
		_palm(ICE)
		return
	_refund_age = 0.0
	_wake()
	if is_instance_valid(_skyway):_skyway.call("credit",instance,amount)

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
	if not active and _slots==0:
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
	var gain := _galaxy_gain*(.55+.225*_tier)
	var t := _dust_age
	var after := smoothstep(.0,.92,_dust_release)
	var surge := exp(-_dust_since_hit*7.0)
	var beam := gain*(.59+.16*surge+.23*after)
	var tilt := _galaxy_roll*.42
	_glint(self,_galaxy_pos,46.*gain*(1.+.29*surge),tilt+.785,WHITE,.94*gain)
	# Faint, slowly precessing stellar diffraction in front of the dust.
	for k in range(4):
		var axis := Vector2.from_angle(tilt+.5*PI*k)
		var length_px := (53.0 if k%2==0 else 29.0)*gain*(1.+.17*surge+.26*after)
		var w := axis.orthogonal()*(2.0+surge)
		var p := _galaxy_pos
		draw_colored_polygon(PackedVector2Array([p-w,p+axis*length_px,p+w]),Color(WHITE,beam*.74))
	if _tier==0:
		return
	var sweep := .69*smoothstep(0.,.54,t)
	var density := 50+_tier*35
	for i in range(density):
		var seed := float(i)
		var r := .128+.824*fposmod(seed*.618034,.9999)
		var omega := .23+.55*exp(-r*4.)+.09*sin(seed*456.81)
		var a := (float(i%3)*TAU/3.)+2.73*log(.112+r)+.24*r-.46-t*omega*7.1-sweep+.69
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

func _draw() -> void:
	if _compact:
		return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*_unit)
	var swirl := maxf(_expand,_heat)
	if _galaxy_gain>.004:
		_draw_constellations(_area/_unit)
		_c7_load_arm()
	if _moon_alpha>.01 and swirl>.015:
		var r := _lens_r
		var theta := _disc.rotation if is_instance_valid(_disc) else -.126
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
		if not e.gravity:
			_c7_strike(e)
			continue
		var tint := IRIS
		_light(_front,p,Vector2(140,99),tint,.76*a)
		_light(_front,p,Vector2(142,21),GOLD,.56*a)
		var compress := 1.-smoothstep(.0,.52,u)
		var width := 37.+112.*compress
		_ellipse(_front,p,Vector2(width,width*.26),-.26,Color(ROSE,a*.87),3.)
		_ellipse(_front,p,Vector2(width*.83,width*.41),.31,Color(GOLD,a),2.4)
		_glint(_front,p,19.+34.*(1.-compress),-.27,WHITE,a)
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

# Stardust R5. The nursery is a patch of the near spiral arm. Carry one
# packet across the layer boundary, then move it to the confirmed contact.
const C7_ICE := true
var C7_MATTER: Texture2D:
	get:
		if C7_MATTER == null:
			C7_MATTER = load("res://astra_regent/vfx/rp_v3_c7_sling.png") as Texture2D
		return C7_MATTER

func _c7_phase(step: int) -> float:
	if step==1:return clampf((_dust_age+.018)/.129,.0,1.)
	return clampf((_dust_since_hit-.056)/.308,.0,1.)

func _c7_lift(u: float) -> float:
	return pow(clampf((u-.646)/.354,.0,1.),1.43)

func _c7_orbit(step: int, u: float) -> Vector2:
	var shift := sin(2.399963*step)
	var winding := minf(1.,u/.789)
	if C7_ICE:
		return Vector2(2.176-.638*winding+.059*shift,.233+.288*winding+.021*shift)
	return Vector2(1.72-.428*winding+.071*shift,.276+.286*winding+.032*shift)

func _c7_site(step: int, u: float) -> Vector2:
	var orbital := _c7_orbit(step,u)
	# A target-independent tangent takes the body off the rim. The
	# destination first enters the path when the real hit is delivered.
	var fall := _c7_lift(u)
	var release := Vector2(.119*fall,.147*fall*fall) if C7_ICE else Vector2(.083*fall,.124*fall)
	return _star_point(orbital.x,orbital.y,.0)+release*_galaxy_size

func _c7_emission() -> Vector4:
	var pending := _dust_release<0. and _dust_hits<_dust_x
	var step := _dust_hits+1 if pending else maxi(1,_dust_hits)
	var u := _c7_phase(step) if pending else 1.
	var orbital := _c7_orbit(step,u)
	var v := Vector2.from_angle(orbital.x)*orbital.y
	var glow := smoothstep(.0,.52,u)*(1.-.65*_c7_lift(u)) if pending else .0
	return Vector4(v.x,v.y,glow,exp(-_dust_since_hit*12.))

func _c7_detach(step: int) -> Vector3:
	if _dust_x<=0 or _galaxy_size<=1. or _dust_left<=.0:return Vector3(0.,0.,-1.)
	var u := _c7_phase(step)
	var local := _actor.affine_inverse()*(_c7_site(step,u)*_unit)
	return Vector3(local.x,local.y,u)

func _c7_tile(layer: Node2D, p: Vector2, angle: float, stretch: Vector2, frame: int, a: float) -> void:
	if frame<0 or frame>=30 or a<.005:return
	var factor := _unit if layer==self else 1.
	var span := Vector2(672.,448.)
	var tile := Vector2(frame%6,floorf(frame/6.))*span
	layer.draw_set_transform(p*factor,angle,stretch*factor)
	layer.draw_texture_rect_region(C7_MATTER,Rect2(Vector2(-425.,-291.),span),Rect2(tile,span),Color(1.,1.,1.,a),false,true)
	layer.draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*factor)

func _c7_load_arm() -> void:
	if _dust_x<=_dust_hits or _dust_release>=.0:return
	var step := _dust_hits+1
	var u := _c7_phase(step)
	var a := _galaxy_gain*(.6+.198*_tier)*smoothstep(.0,.37,u)
	if a<.002:return
	var k := .74+.13*_tier
	var orbital := _c7_orbit(step,u)
	var site := _c7_site(step,u)
	# A short patch of orbiting material folds into the leading mass.
	# There are no paths, ribbons, or beams to an enemy or to the lens.
	for j in range(2+_tier):
		var f := (j+1.)/(3.+_tier)
		var ang := orbital.x+f*(.54-.226*u)
		var r := orbital.y+(.024+.043*f)*sin(3.4*j+u*5.5)
		var q := _star_point(ang,r,.009*cos(j*2.89+u*2.63))
		q=q.lerp(site,(1.-f*.75)*_c7_lift(u))
		var size := (.113+.084*f if C7_ICE else .43-.118*f)*k
		var shade := a*(1.-f*.58)*(1.-.72*u if C7_ICE else .83)
		_c7_tile(self,q,_galaxy_roll-.36+f*.32,Vector2(size,size*.74),j,shade)
	var scale_fx := (.31+.444*u if C7_ICE else .36+.45*u)*k
	var turn := _c7_turn(u)
	_c7_tile(self,site,turn,Vector2(scale_fx,scale_fx*(1. if C7_ICE else .69)),roundi(4.*u),a)

func _c7_turn(u: float) -> float:
	return -.19+.27*u+.69*_c7_lift(u) if C7_ICE else .28+.23*u+.48*_c7_lift(u)

func _c7_strike(e: Contact) -> void:
	var k := .74+.13*_tier
	var gain := .58+.21*_tier
	var p := Vector2(e.release.x,e.release.y)
	var u := e.release.z
	var flight := (.111-.032*_c7_lift(u) if C7_ICE else .089-.019*_c7_lift(u)) if u>=.0 else .0
	var d := e.pos-p
	# Continue along the tangent before gravity takes over. The whole
	# packet travels, with no visible connection left behind it.
	var bend := p+Vector2(clampf(54.+d.x*.41,-62.,168.),d.y*.31)
	if not C7_ICE:bend=p+Vector2(.43*d.x+25.,d.y*.265)
	if e.age<flight:
		var t := e.age/flight
		var h := t*(1.08-.08*t)
		var q := p.lerp(bend,h).lerp(bend.lerp(e.pos,h),h)
		var start := _c7_turn(u)
		var tilt := lerp_angle(start,(bend-p).lerp(e.pos-bend,h).angle(),smoothstep(.0,.61,h))
		var size := lerpf(.31+.444*u if C7_ICE else .36+.45*u,1.08,h)*k
		var stretch := Vector2(size,size if C7_ICE else size*(.69+.49*h))
		var frame := roundi(lerpf(4.*u,9.,h))
		_c7_tile(_front,q,tilt,stretch,frame,gain)
	# The back of the wide shower peels off a little later. It shares
	# one hit, with the leading grains and the dust cloud.
	if not C7_ICE and flight>.0:
		for j in range(2):
			var t := (e.age-.012*j)/(.112+.012*j)
			if t<.0 or t>=1.:continue
			var q := p.lerp(e.pos,t)+Vector2(-57.+75.*j,-59.+31.*j)*(1.-t)
			q.y-=d.y*.46*t*(1.-t)
			var v := (.56+.16*t)*k
			_c7_tile(_front,q,d.angle()+.21*(j-.5),Vector2(v,v*.79),roundi(2.+7.*t),gain*.76*(1.-smoothstep(.73,1.,t)))
	var elapsed := e.age-flight+.013
	if elapsed>=.0:
		var frame := 10+floori(elapsed*82.)
		var facing := -1. if d.x<0. else 1.
		var fade := 1.-smoothstep(.146,.238,elapsed)
		_c7_tile(_front,e.pos,.059*sin(e.index*2.4),Vector2(facing,1.)*k,frame,gain*fade)

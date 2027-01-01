extends Node
# AstraRegent Combat Director (v2.1 Calibrated Scale + Living Reactivity Edition)
# Drives:
#   - Calibrated Spine 4.2 multi-part + deformable weighted-mesh rig (~310px tall, matching vanilla Regent & ClaudeFool)
#   - 60fps procedural cursor / card-hover / card-aim gaze, wing-flare, palm-star tint & throne anticipation lean
#   - Periodic calm-idle star-toss flourish (Track 2)
#   - ClaudeFool-inspired tactile combat juice: Spine-local Hit-Stop (~48ms), directional archetype Rim-Light & back-aura,
#     and live in-play 3D split perspective Astral Halo sweeping around Astra on Powers, Shields, Decrees & Signatures
#   - All 94 Regent cards mapped to 4 distinct throne attack choreographies + themed VFX + 18 signature choreographies
#   - Streamlined 5-expression Cut-in anchored beside Astra's calibrated head + 2-stage in-field Throne Defeat (no defeat CG)

const ASTRA_SKEL_PATH := "res://astra_regent/spine/astra_combat_skel_data.tres"
const SFX_SCRIPT_PATH := "res://astra_regent/scripts/astra_sfx.gd"
const SIGNATURE_FX := preload("res://astra_regent/scripts/astra_signature_fx.gd")
const GUARD_CUT := preload("res://astra_regent/scripts/astra_guard_cut.gd")
const FALLING_STAR := preload("res://astra_regent/scripts/astra_falling_star.gd")
const VENERATE := preload("res://astra_regent/scripts/astra_venerate.gd")
const COSMOS_FX := preload("res://astra_regent/scripts/astra_cosmos.gd")
const COSMIC_CARDS := {"stardust":"dust","orbit":"orbit","black_hole":"hole"}
const DUST_NOTES := ["dust_hit","dust_hit_b","dust_hit_c","dust_hit_b","dust_hit","dust_hit_c"]
var _read_cosmos: Callable
var _cosmos: Node2D
var _cosmic_state := PackedInt32Array()
var _cosmic_enabled := false
var _dust_sound := -1
var _dust_count := 0
var _orbit_frame := -1
const MINION_FX := preload("res://astra_regent/scripts/astra_minion.gd")
const MOON_PATH := "res://astra_regent/scripts/astra_moon.gd"
var _moon: Node2D
const REPERTOIRE := preload("res://astra_regent/scripts/astra_repertoire.gd")
var _rp_serial := 0
var _rp_clock := 0.
var _rp_casts: Dictionary={}
var _rp_badges: Dictionary={}
var _rp_last: Dictionary={}
var _rp_read_badges: Callable
var _rp_birth: Node2D
var _rp_vault: Node2D
const STELLAR_FX := preload("res://astra_regent/scripts/astra_stellar.gd")
const STELLAR := {"comet":"comet","gamma_blast":"gamma","dying_star":"nova"}
var _stellar_casts: Dictionary = {}
var _stellar_serial := 0
var _stellar_sharing := false
const ZODIAC_FX := preload("res://astra_regent/scripts/astra_zodiac.gd")
const ZODIAC := {"kingly_punch":"leo","kingly_kick":"pegasus","knockout_blow":"orion"}
var _zodiac_casts: Dictionary = {}
var _zodiac_id := 0
const MINIONS := {"minion_strike":"pounce","minion_dive_bomb":"dive","minion_sacrifice":"aegis"}
const SHIELD_CENTER := Vector2(157,-163)
var _minion_casts: Dictionary = {}
var _minion_serial := 0
const STARTERS := {"strike_regent":"strike","defend_regent":"guard","falling_star":"fall","venerate":"venerate"}
var _guard_cut: Node2D
var _fall: Node2D
var _offering: Node2D
var _cut_alt := false
const CUES := {
	"seven_stars": "seven", "meteor_shower": "rain", "lunar_blast": "lunar",
	"sovereign_blade": "blade", "heirloom_hammer": "hammer", "void_form": "void"
}
const FIRMAMENT := preload("res://astra_regent/scripts/astra_firmament.gd")
const WIND_IMPACTS := ["seven_hit","seven_hit_b","seven_hit_c","seven_hit_b","seven_hit","seven_hit_c","seven_hit"]
const WIND_DB := [1.5,0.0,2.0,0.0,1.0,0.0,1.5]
var _read_back_layer: Callable
var _sky: Node2D
var _sound_on := true
var _cast_audible := true
var _signature: Node2D
var _read_void_stars: Callable
var _void_state := Vector2i.ZERO
var _trace := OS.get_environment("ASTRA_PREVIEW_TRACE") == "1"
var _pose := ""
var _pose_at := -10.0
var _last_note := -999
var _last_note_card := ""
var _art_on := true
var _instant := false
var _sound_generation := 0
var _armed_tails: Dictionary = {}

const COL_SILVER := Color(0.95, 0.96, 1.0, 1.0)
const COL_LAVENDER := Color(0.76, 0.64, 1.0, 1.0)
const COL_GOLD := Color(1.0, 0.89, 0.62, 1.0)
const COL_CYAN := Color(0.66, 0.90, 1.0, 1.0)
const COL_VOID := Color(0.48, 0.24, 0.88, 1.0)

# Portrait centred just outside the throne. Coordinates are in the actor's space.
const CUTIN_CENTRE := Vector2(304.0, -292.0)
const CUTIN_SIZE := Vector2(400.0, 280.0)
const CUTIN_OUT := 0.20
const CUTIN_REACTION := {"smug":0, "keen":1, "awaken":2, "dark":3, "hurt":4}
const CUTIN_MIN := {"smug":1.10, "keen":1.00, "awaken":1.05, "dark":1.00, "hurt":0.90}
const CUTIN_ACCENT := {
	"smug":Color("dfc3ff"), "keen":Color("60deff"), "awaken":Color("ffc371"),
	"dark":Color("b363ff"), "hurt":Color("ff6977")
}

# 8 Marquee finisher cards that trigger Cut-in (5 core expressions only: keen / smug / awaken / dark / hurt)
const CUTIN_CARDS := {
	"sovereign_blade": "awaken",
	"big_bang": "awaken",
	"supermassive": "awaken",
	"seven_stars": "awaken",
	"meteor_shower": "keen",
	"black_hole": "dark",
	"void_form": "dark",
	"the_sealed_throne": "smug",
}

# 4 Distinct Attack Archetypes (Sovereign Blade Exclusive / Forge Warhammer / Melee Light-Blade / Celestial Star-Call)
const FORGE_ATTACK_IDS := {
	"beat_into_shape": 1, "wrought_in_war": 1, "heirloom_hammer": 1,
}
const STAR_ATTACK_IDS := {
	"falling_star": 1, "meteor_shower": 1, "seven_stars": 1, "astral_pulse": 1,
	"celestial_might": 1, "comet": 1, "stardust": 1, "lunar_blast": 1,
	"gamma_blast": 1, "radiate": 1, "shining_strike": 1, "solar_strike": 1,
	"guiding_star": 1, "dying_star": 1, "supermassive": 1, "bombardment": 1,
	"collision_course": 1, "crash_landing": 1, "crush_under": 1,
	"hegemony": 1, "make_it_so": 1,
}
const MELEE_ATTACK_IDS := {
	"strike_regent": 1, "photon_cut": 1, "crescent_spear": 1, "heavenly_drill": 1,
	"devastate": 1, "knockout_blow": 1, "kingly_punch": 1, "kingly_kick": 1,
}

# 18 Signature rare/core cards -> [action_anim, vfx_style]
const SIGNATURE_CARDS := {
	"sovereign_blade": ["attack_sovereign", "sovereign_mega"],
	"big_bang": ["card/cosmic", "big_bang"],
	"black_hole": ["card/void", "black_hole"],
	"supermassive": ["attack_star", "big_bang"],
	"meteor_shower": ["attack_star", "meteor_shower"],
	"seven_stars": ["attack_star", "seven_stars"],
	"pillar_of_creation": ["card/cosmic", "pillar"],
	"void_form": ["card/void", "void_form"],
	"genesis": ["card/cosmic", "pillar"],
	"the_sealed_throne": ["card/decree", "royal_decree"],
	"quasar": ["card/cosmic", "star_burst"],
	"gamma_blast": ["attack_star", "star_burst"],
	"crash_landing": ["attack_star", "meteor_shower"],
	"monarchs_gaze": ["card/decree", "royal_decree"],
	"heirloom_hammer": ["attack_forge", "forge_mega"],
	"dying_star": ["attack_star", "black_hole"],
	"heavenly_drill": ["attack_melee", "sovereign_mega"],
	"alignment": ["card/cosmic", "seven_stars"],
}

const FORGE_IDS := {
	"beat_into_shape": 1, "conqueror": 1, "furnace": 1, "hammer_time": 1,
	"heirloom_hammer": 1, "refine_blade": 1, "seeking_edge": 1, "spoils_of_battle": 1,
	"summon_forth": 1, "sword_sage": 1, "the_smith": 1, "wrought_in_war": 1, "arsenal": 1,
}
const SHIELD_IDS := {
	"defend_regent": 1, "bulwark": 1, "cloak_of_stars": 1, "i_am_invincible": 1,
	"neutron_aegis": 1, "parry": 1, "particle_wall": 1, "reflect": 1,
	"royal_corona": 1, "terraforming": 1, "manifest_authority": 1, "cosmic_indifference": 1,
}
const DECREE_IDS := {
	"begone": 1, "bundle_of_joy": 1, "decisions_decisions": 1, "foregone_conclusion": 1,
	"guards": 1, "hegemony": 1, "hidden_cache": 1, "know_thy_place": 1,
	"largesse": 1, "make_it_so": 1, "monarchs_gaze": 1, "monologue": 1,
	"patter": 1, "plot": 1, "prophesize": 1, "reserves": 1,
	"royal_gamble": 1, "royalties": 1, "the_sealed_throne": 1, "tutor": 1, "tyranny": 1,
}
const SLASH_IDS := {
	"strike_regent": 1, "sovereign_blade": 1, "charge": 1, "collision_course": 1,
	"crescent_spear": 1, "crush_under": 1, "devastate": 1, "heavenly_drill": 1,
	"kingly_kick": 1, "kingly_punch": 1, "knockout_blow": 1, "photon_cut": 1,
	"shining_strike": 1, "solar_strike": 1, "bombardment": 1, "crash_landing": 1,
}
const VOID_IDS := {
	"black_hole": 1, "dying_star": 1, "void_form": 1, "orbit": 1, "pale_blue_dot": 1,
}

var _visuals: Node2D = null
var _vanilla_skel: Resource = null
var _astra_skel: Resource = null
var _model_applied: bool = false
var _finisher: CanvasLayer
var _last_hurt_fx_ms: int = 0
var _sfx: Node = null
var _fx_layer: Node2D = null
var _aura_glow: Sprite2D = null

var _cutin_holder: Node2D = null
var _cutin_tex: TextureRect
var _cutin_material: ShaderMaterial
var _cutin_mode := ""
var _cutin_shown_exp := ""
var _cutin_age := 0.0
var _cutin_hold := 0.0
var _cutin_in := 0.0
var _cutin_start_alpha := 0.0
var _cutin_from := Vector2.ZERO
var _cutin_anchor := CUTIN_CENTRE
var _cutin_fade := 0.0
var _cutin_motion := 1.0

var _hover_candidate_exp: String = ""
var _hover_dwell: float = 0.0
const HOVER_DWELL_SEC := 0.20

# Live 60fps Procedural Reactivity & Idle Flourish State
var _flourish_timer: float = 11.5
var _hovered_card_id: String = ""
var _hovered_card_type: String = ""
var _hovered_card_x: float = 960.0
var _aimed_card_id: String = ""
var _aimed_card_type: String = ""

var _proc_head_rot: float = 0.0
var _proc_arm_rot: float = 0.0
var _proc_wing_flare: float = 0.0
var _proc_throne_x: float = 0.0
var _proc_throne_rot: float = 0.0
var _proc_star_x: float = 0.0
var _proc_star_y: float = 0.0
var _proc_star_scale: float = 1.0
var _proc_halo_spin_accum: float = 0.0
var _proc_halo_speed_boost: float = 0.0
var _proc_star_col: Color = Color.WHITE

# Combat Juice: Spine-Local Hit-Stop, Directional Rim-Light & Live 3D Split Astral Halo
const HITSTOP_SPEED := 0.06
var _hitstop_timer: float = 0.0
var _hitstop_state: Object
var _hitstop_previous_speed: float = 1.0
var _rim_flash: float = 0.0
var _rim_col: Color = COL_GOLD
var _aura_hover_alpha: float = 0.0
var _aura_col: Color = COL_LAVENDER

var _combat_halo_back: ColorRect = null
var _combat_halo_front: ColorRect = null
var _combat_halo_mats: Array = []
var _combat_halo_on: bool = false
var _combat_halo_t: float = 0.0
var _combat_halo_dur: float = 0.58
var _combat_halo_ascend: bool = true

# Defeat State
var _moon_falling := false
var _dying: bool = false
var _die_t: float = 0.0
var _die_flash: float = 0.0
var _die_marks: Dictionary = {}
var _whitened: bool = false
var _death_halo_back: ColorRect = null
var _death_halo_front: ColorRect = null
var _death_halo_mats: Array = []
var _death_halo_on: bool = false
var _death_halo_t: float = 0.0
var _death_lens_back: ColorRect = null
var _death_lens_back_mat: ShaderMaterial = null
var _death_lens_copy: BackBufferCopy = null
var _death_lens: ColorRect = null
var _death_lens_mat: ShaderMaterial = null
const DEATH_HALO_TIME := 1.25

const DEATH_HALO_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform float side = 1.0;
uniform float flare = 0.0;
uniform float show = 0.0;
uniform float gain = 1.0;
uniform float turn = 0.0;
uniform float squash = 0.24;
uniform float aspect = 0.264;
uniform vec3 tint = vec3(1.0, 0.88, 0.62);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 q = vec2(p.x, p.y * aspect / squash);
	float r = length(q);
	float ang = atan(q.y, q.x);
	float keep = step(0.0, side * q.y);
	float depth = 0.5 + 0.5 * sin(ang);
	float w = 0.045 + 0.050 * depth;
	float band = smoothstep(w, w * 0.25, abs(r - 0.84));
	float soft = exp(-abs(r - 0.84) * 13.0) * 0.32;
	float outer = smoothstep(0.018, 0.0, abs(r - 0.95)) * 0.55;
	float inner = smoothstep(0.014, 0.0, abs(r - 0.73)) * 0.40;
	float tick = step(0.82, fract((ang + turn) * 32.0 / 6.2831853)) * smoothstep(0.05, 0.0, abs(r - 0.90));
	float glint = pow(max(0.0, cos(ang - turn * 1.7)), 24.0) * band;
	float dim = side > 0.0 ? 1.0 : 0.55;
	float a = (band * (0.65 + 0.45 * depth) + soft + outer + inner + 0.7 * tick + 1.2 * glint) * (0.85 + 0.7 * flare) * dim;
	vec3 gold = tint * vec3(0.96, 0.88, 1.0);
	vec3 col = mix(gold, vec3(1.0), clamp(0.10 + 0.55 * glint + 0.28 * flare + 0.22 * depth * band, 0.0, 1.0));
	COLOR = vec4(col, clamp(a, 0.0, 1.0) * show * keep * gain);
}
"""

const DEATH_LENS_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float defocus = 0.0;
uniform float bloom = 0.0;
uniform float glitch = 0.0;
uniform float t = 0.0;

float h1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

vec3 pal(float k) {
	if (k < 1.0) return vec3(0.56, 0.88, 1.0);
	if (k < 2.0) return vec3(0.84, 0.52, 1.0);
	if (k < 3.0) return vec3(1.0, 0.88, 0.54);
	if (k < 4.0) return vec3(0.32, 0.48, 1.0);
	return vec3(1.0, 0.36, 0.72);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float seed = floor(t * 26.0);
	float band = floor(UV.y * 42.0);
	float torn = step(1.0 - glitch * 0.8, h1(band * 7.13 + seed));
	uv.x += (h1(band + seed * 1.7) - 0.5) * 0.07 * glitch * torn;
	float lod = defocus * 3.6;
	float split = glitch * 0.011 + defocus * 0.0025;
	vec3 c;
	c.r = textureLod(screen_tex, uv + vec2(split, 0.0), lod).r;
	c.g = textureLod(screen_tex, uv, lod).g;
	c.b = textureLod(screen_tex, uv - vec2(split, split * 0.4), lod).b;
	vec3 glow = textureLod(screen_tex, uv, 4.6).rgb;
	c += glow * glow * bloom * 1.25;
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		float on = step(1.0 - glitch * 0.95, h1(fi * 11.3 + seed * 0.97));
		vec2 p0 = vec2(h1(fi * 3.7 + seed * 1.13) * 0.85 - 0.05, h1(fi * 5.3 + seed * 0.71) * 0.92);
		float hh = h1(fi * 9.7 + seed * 1.91);
		vec2 sz = vec2(0.14 + 0.6 * h1(fi * 7.1 + seed * 2.31), 0.01 + 0.11 * hh * hh);
		vec2 inr = step(p0, UV) * step(UV, p0 + sz);
		float inside = inr.x * inr.y * on;
		vec3 col = pal(mod(fi + seed, 5.0));
		vec3 smp = textureLod(screen_tex, uv + vec2((h1(fi + seed * 3.1) - 0.5) * 0.09, 0.0), 0.0).rgb;
		vec3 dyed = smp * col * 1.45 + col * 0.22;
		c = mix(c, dyed, inside * (0.28 + 0.22 * h1(fi * 2.3 + seed)));
	}
	c *= 1.0 - glitch * 0.12 * step(0.5, fract(UV.y * 180.0 + t * 3.0));
	vec2 e = min(UV, 1.0 - UV);
	float edge = smoothstep(0.0, 0.16, min(e.x, e.y));
	COLOR = vec4(c, edge * clamp(max(max(defocus * 1.3, glitch * 1.6), bloom), 0.0, 1.0));
}
"""

var _ambient_particles: CPUParticles2D = null
var _read_hovered_card: Callable
var _in_card_play: Callable
var _read_hp_ratio: Callable
# Simulation seconds local to the visual director. Never alter Engine.time_scale.
var _v5_clock := 0.0
var _v5_motion_id := 0
var _v5_idle_at := 0.0
var _action_lock_until: float = 0.0
var _locked_anim: String = ""
var _locked_attack_cat: String = ""
var _locked_is_attack: bool = false
var _locked_dur: float = 0.0
var _locked_prep_end: float = 0.0
var _locked_started_at: float = 0.0
var _combo_hits_seen: int = 0
var _suppress_anim_hook: bool = false
var _last_hit_fx_by_target: Dictionary = {}
var _hit_fx_frame_id: int = -1
var _hit_fx_frame_count: int = 0
var _poll_accum: float = 0.0
var _tex_cache: Dictionary = {}

# NCreature.Create binds each player before this node enters the combat room.
# These fields never go into the root settings shared by the party.
var _party_size := 1
var _party_remote := false
var _party_seat := ""
var _party_lane := 0
const PARTY_VIEWS := &"astra_party_views"

func _bind_party_view(count: int, local: bool, seat: String, lane: int) -> void:
	_party_size = count
	_party_remote = not local
	_party_seat = seat
	_party_lane = lane
	add_to_group(PARTY_VIEWS)

func _party_portrait() -> Vector2:
	# Work in the game's design space, below the top bar and above the party.
	# Leave the left column for names, HP, map votes and teammate intent.
	var actor := get_parent() as Node2D
	var factor := 0.74 if _party_size == 2 else 0.60
	var half := CUTIN_SIZE * factor * 0.5
	_cutin_holder.scale = Vector2.ONE * factor
	var origin := actor.global_position
	# Three and four player formations have a second row 120 units higher.
	var top := origin.y - 365.0 if _party_size == 2 else 271.0
	var centre := Vector2(maxf(origin.x, 282.0 + half.x), maxf(103.0 + half.y, top - half.y))
	return actor.to_local(centre).round()

func _party_focus(flash: bool) -> bool:
	# Remote players keep their actor and cast. Explicit hover previews one face
	# at a time. A reaction by the local character has priority over previews.
	if _party_remote and flash:
		return false
	for view in get_tree().get_nodes_in_group(PARTY_VIEWS):
		if view == self or view.get_viewport() != get_viewport() or view.is_queued_for_deletion():
			continue
		var mode: String = view.get("_cutin_mode")
		if mode == "flash" and not flash:
			return false
		if mode != "":
			view.call("_hide_cutin", true)
	return true

func _party_tutor_arrival(point: Vector2) -> void:
	if not is_inside_tree() or _party_size < 2 or _dying or not is_instance_valid(_fx_layer):
		return
	if _trace:
		print("ASTRA_PARTY tutor received at=",point)
	if bool(_get_setting("enable_sfx",true)):
		_play_cue("rp_tutor_hit",-4.0,1.0,0.0)
	if bool(_get_setting("enable_card_vfx",true)) and not bool(_get_setting("regentfx_compat",false)):
		var mark := point + Vector2(0.0,-54.0)
		_spawn_ring(mark, COL_GOLD, 0.12, 0.56, 0.32)
		_spawn_star_burst(mark, COL_GOLD, 4 if _fx_tier() == 0 else 7, 0.60)

func _enter_tree() -> void:
	if _moon_falling and _dying:call_deferred("_resume_after_reparent")

func _resume_after_reparent() -> void:
	if is_inside_tree() and _dying and _moon_falling and is_instance_valid(_moon) and _moon.is_inside_tree():
		_moon.call("moonfall_tick",0.,_die_t,_moonfall_tier())
		if _trace:print("MOONFALL reattached t=",_die_t)

func _ready() -> void:
	_visuals = get_parent().get_node_or_null("Visuals") as Node2D
	if _visuals != null and "skeleton_data_res" in _visuals:
		_vanilla_skel = _visuals.get("skeleton_data_res")
	var sfx_script = load(SFX_SCRIPT_PATH)
	if sfx_script != null:
		_sfx = sfx_script.new()
		if _party_remote:
			_sfx.set_meta("astra_party_db", -6.0 if _party_size == 2 else -9.0)
		add_child(_sfx)
	_flourish_timer = randf_range(11.0, 17.0)
	_connect_spine_node(_visuals)
	_setup_layers()
	call_deferred("_setup_death_nodes")
	call_deferred("_sync_combat_settings")

func _get_setting(key: String, def_val: Variant) -> Variant:
	var root := get_tree().root
	if root and root.has_meta("astra_regent_settings"):
		var d = root.get_meta("astra_regent_settings")
		if typeof(d) == TYPE_DICTIONARY and d.has(key):
			return d[key]
	return def_val

func _fx_tier() -> int:
	if _party_remote:
		return 0
	return clampi(int(_get_setting("fx_tier", 1)), 0, 2)

func _tier_scale() -> float:
	match _fx_tier():
		0: return 0.62
		2: return 1.38
		_: return 1.0

func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	if ResourceLoader.exists(path):
		var t = load(path)
		if t is Texture2D:
			_tex_cache[path] = t
			return t
	return null

func _setup_layers() -> void:
	_fx_layer = Node2D.new()
	_fx_layer.name = "AstraFxLayer"
	_fx_layer.add_to_group(&"astra_cp_hosts")
	_fx_layer.set_meta("astra_cp_party",_party_size)
	_fx_layer.set_meta("astra_seat", _party_seat)
	_fx_layer.set_meta("astra_remote", _party_remote)
	_fx_layer.set_meta("astra_lane", _party_lane)
	_signature = SIGNATURE_FX.new()
	_signature.name = "AstraSignature"
	_fx_layer.add_child(_signature)
	_guard_cut = GUARD_CUT.new()
	_guard_cut.name = "AstraGuardCut"
	# Step in front of the combatants, keeping the card and HUD passes above.
	_guard_cut.z_index = 1
	_fx_layer.add_child(_guard_cut)
	_fall = FALLING_STAR.new()
	_fall.name = "AstraFallingStar"
	_fall.z_index = 1
	_fx_layer.add_child(_fall)
	_offering = VENERATE.new()
	_offering.name = "AstraOffering"
	_offering.connect("arrived",_on_star_arrival)
	_fx_layer.add_child(_offering)
	get_parent().call_deferred("add_child", _fx_layer)

	# Calibrated ambient gentle floating astral starlight motes around Astra (~310px tall throne)
	_ambient_particles = CPUParticles2D.new()
	_ambient_particles.position = Vector2(0, -155)
	_ambient_particles.amount = 14
	_ambient_particles.lifetime = 2.8
	_ambient_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_particles.emission_rect_extents = Vector2(98, 128)
	_ambient_particles.direction = Vector2(0, -1)
	_ambient_particles.spread = 35.0
	_ambient_particles.gravity = Vector2(0, -14)
	_ambient_particles.initial_velocity_min = 10.0
	_ambient_particles.initial_velocity_max = 26.0
	_ambient_particles.scale_amount_min = 0.035
	_ambient_particles.scale_amount_max = 0.095
	_ambient_particles.color = Color(0.88, 0.84, 1.0, 0.62)
	var star_tex := _load_tex("res://astra_regent/vfx/vfx_star4.png")
	if star_tex != null:
		_ambient_particles.texture = star_tex
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_ambient_particles.material = add_mat
	_fx_layer.add_child(_ambient_particles)

	_setup_cutin()

func _connect_spine_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_signal("animation_started"):
		var cb := Callable(self, "_on_spine_anim_started")
		if not node.is_connected("animation_started", cb):
			node.connect("animation_started", cb)
	if node.has_signal("before_animation_state_apply"):
		var cb_pre := Callable(self, "_on_before_animation_state_apply")
		if not node.is_connected("before_animation_state_apply", cb_pre):
			node.connect("before_animation_state_apply", cb_pre)
	if node.has_signal("before_world_transforms_change"):
		var cb_xf := Callable(self, "_on_before_world_transforms_change")
		if not node.is_connected("before_world_transforms_change", cb_xf):
			node.connect("before_world_transforms_change", cb_xf)

func _setup_death_nodes() -> void:
	if _visuals == null or not is_instance_valid(_visuals):
		return
	var host := _visuals.get_parent()
	if host == null:
		return

	# Soft directional back-aura behind Astra (reacts to hovered/aimed card archetype & pulses on card play/hit!)
	var glow_tex := _load_tex("res://astra_regent/ui/star_flash_glow.png")
	if glow_tex != null:
		_aura_glow = Sprite2D.new()
		_aura_glow.name = "AstraBackAura"
		_aura_glow.texture = glow_tex
		_aura_glow.position = _visuals.position + Vector2(0.0, -162.0)
		_aura_glow.scale = Vector2(1.45, 1.75)
		_aura_glow.modulate = Color(0.76, 0.64, 1.0, 0.0)
		var amat := CanvasItemMaterial.new()
		amat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_aura_glow.material = amat
		_aura_glow.visible = false
		host.add_child(_aura_glow)
		host.move_child(_aura_glow, _visuals.get_index())

	var halo_sh := Shader.new()
	halo_sh.code = DEATH_HALO_SHADER

	# 1) Live Combat 3D Split Perspective Astral Halo (back behind _visuals, front in front of _visuals!)
	for side in [-1.0, 1.0]:
		var chr := ColorRect.new()
		chr.name = "AstraCombatHaloBack" if side < 0.0 else "AstraCombatHaloFront"
		chr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chm := ShaderMaterial.new()
		chm.shader = halo_sh
		chm.set_shader_parameter("side", side)
		chm.set_shader_parameter("show", 0.0)
		chr.material = chm
		chr.visible = false
		host.add_child(chr)
		if side < 0.0:
			host.move_child(chr, _visuals.get_index())
			_combat_halo_back = chr
		else:
			_combat_halo_front = chr
		_combat_halo_mats.append(chm)

	# 2) Defeat Descending 3D Split Celestial Halo
	for side in [-1.0, 1.0]:
		var hr := ColorRect.new()
		hr.name = "AstraDeathHaloBack" if side < 0.0 else "AstraDeathHaloFront"
		hr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hm := ShaderMaterial.new()
		hm.shader = halo_sh
		hm.set_shader_parameter("side", side)
		hm.set_shader_parameter("show", 0.0)
		hr.material = hm
		hr.visible = false
		host.add_child(hr)
		if side < 0.0:
			host.move_child(hr, _visuals.get_index())
			_death_halo_back = hr
		else:
			_death_halo_front = hr
		_death_halo_mats.append(hm)

	var lens_sh := Shader.new()
	lens_sh.code = DEATH_LENS_SHADER
	_death_lens_back = ColorRect.new()
	_death_lens_back.name = "AstraDeathFocus"
	_death_lens_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_lens_back_mat = ShaderMaterial.new()
	_death_lens_back_mat.shader = lens_sh
	_death_lens_back.material = _death_lens_back_mat
	_death_lens_back.visible = false
	host.add_child(_death_lens_back)
	host.move_child(_death_lens_back, _visuals.get_index())

	_death_lens_copy = BackBufferCopy.new()
	_death_lens_copy.name = "AstraDeathCopy"
	_death_lens_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_death_lens_copy.visible = false
	host.add_child(_death_lens_copy)

	_death_lens = ColorRect.new()
	_death_lens.name = "AstraDeathLens"
	_death_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_lens_mat = ShaderMaterial.new()
	_death_lens_mat.shader = lens_sh
	_death_lens.material = _death_lens_mat
	_death_lens.visible = false
	host.add_child(_death_lens)

func _is_death_anim(lower_name: String) -> bool:
	return lower_name == "die" or lower_name == "dead" or lower_name == "dead_loop"

func _clear_overlay_tracks() -> void:
	if _visuals == null or not is_instance_valid(_visuals):
		return
	if _visuals.get("skeleton_data_res") != _astra_skel:
		return
	var st = _visuals.get_animation_state()
	if st != null and st.has_method("clear_track"):
		st.clear_track(2)

func _exit_tree() -> void:
	if is_instance_valid(_moon):_moon.call("cancel")
	_rp_clear()
	_clear_stellar()
	_rp_casts.clear()
	_stellar_casts.clear()
	_clear_zodiac()
	if is_instance_valid(_cosmos):
		_cosmos.call("clear_fx")
		_cosmos.queue_free()
	_cosmos = null
	_clear_minions()
	if is_instance_valid(_sky):
		_sky.hide()
		_sky.queue_free()
	_sky = null
	_end_hitstop()

func _reset_combat_juice() -> void:
	if is_instance_valid(_moon) and not _moon_falling:_moon.call("cancel")
	_clear_action_lock()
	_rp_casts.clear()
	_stellar_casts.clear()
	_zodiac_casts.clear()
	_pose = ""
	_clear_cosmos()
	_minion_casts.clear()
	_void_state = Vector2i.ZERO
	_sound_generation += 1
	_armed_tails.clear()
	if is_instance_valid(_sky):
		_sky.call("clear_fx")
	if is_instance_valid(_sfx):
		_sfx.call("stop_all")
	if is_instance_valid(_signature):
		_signature.call("clear_fx")
	_clear_starters()
	_end_hitstop()
	_rim_flash = 0.0
	_aura_hover_alpha = 0.0
	_combat_halo_on = false
	_aimed_card_id = ""
	_aimed_card_type = ""
	_hovered_card_id = ""
	for node in [_combat_halo_back, _combat_halo_front, _aura_glow]:
		if node != null and is_instance_valid(node):
			node.visible = false
	if not _dying and not _whitened and _visuals != null and is_instance_valid(_visuals):
		_visuals.modulate = Color(1.0, 1.0, 1.0, _visuals.modulate.a)

func _reset_death_fx() -> void:
	_dying = false
	if _moon_falling:
		_moon_falling=false
		if is_instance_valid(_moon):_moon.call("cancel")
		if is_inside_tree() and _moon_requested():_moon_step(0.)
	_die_t = 0.0
	_die_flash = 0.0
	_die_marks.clear()
	_death_halo_on = false
	if _whitened and _visuals != null and is_instance_valid(_visuals):
		_visuals.modulate = Color(1.0, 1.0, 1.0, _visuals.modulate.a)
		_whitened = false
	for node in [_death_halo_back, _death_halo_front, _death_lens_back, _death_lens_copy, _death_lens]:
		if node != null and is_instance_valid(node):
			node.visible = false

func _start_death_fx(initial_time: float = 0.0) -> void:
	if not _dying and _moon_requested():
		if not is_instance_valid(_moon):_moon_step(0.)
		_moon_falling=is_instance_valid(_moon) and _moon.is_inside_tree()
	_hide_cutin(true)
	_clear_overlay_tracks()
	_reset_combat_juice()
	if _ambient_particles != null:
		_ambient_particles.emitting = false
	if _dying:
		return
	_dying = true
	_die_t = maxf(0.0, initial_time)
	if _moon_falling:
		_moon.call("moonfall_begin",_die_t,_moonfall_tier())
	_die_flash = 0.0
	_die_marks.clear()
	_death_halo_on = false
	_death_halo_t = 0.0

func _sync_combat_settings() -> void:
	if not is_inside_tree():
		return
	if _ambient_particles != null:
		_ambient_particles.emitting = not _dying and bool(_get_setting("enable_card_vfx", true))
		_ambient_particles.amount = 8 if _fx_tier() == 0 else (24 if _fx_tier() == 2 else 14)

	var want := bool(_get_setting("enable_combat_model", true))
	if want == _model_applied or _visuals == null or not ("skeleton_data_res" in _visuals):
		return
	if want:
		if _astra_skel == null:
			_astra_skel = load(ASTRA_SKEL_PATH)
		if _astra_skel == null:
			return
		var prev_anim := ""
		var prev_loop := true
		var prev_time := 0.0
		var pre_st = _visuals.get_animation_state()
		if pre_st != null and pre_st.has_method("get_current"):
			var cur = pre_st.get_current(0)
			if cur != null and cur.has_method("get_animation"):
				var ca = cur.get_animation()
				if ca != null and ca.has_method("get_name"):
					prev_anim = str(ca.get_name())
				if cur.has_method("get_loop"):
					prev_loop = bool(cur.get_loop())
				if cur.has_method("get_track_time"):
					prev_time = float(cur.get_track_time())
		_hd_begin()
		_visuals.set("skeleton_data_res", _astra_skel)
		_model_applied = true
		var prev_lower := prev_anim.to_lower()
		if _is_death_anim(prev_lower):
			var dst_anim := "dead_loop" if prev_lower == "dead_loop" or prev_lower == "dead" and prev_loop else "die"
			var dst_loop := dst_anim == "dead_loop"
			var st_after = _visuals.get_animation_state()
			if st_after != null and st_after.has_method("set_animation"):
				var entry = st_after.set_animation(dst_anim, dst_loop, 0)
				if entry != null and entry.has_method("set_track_time") and prev_time > 0.0:
					entry.set_track_time(prev_time)
			if dst_anim == "die":
				_start_death_fx(prev_time)
			else:
				_hide_cutin(true)
				if _ambient_particles != null:
					_ambient_particles.emitting = false
		else:
			_play_spine(_idle_anim_name(), true)
	else:
		_model_applied = false
		_hd_end()
		_reset_combat_juice()
		_reset_death_fx()
		if _vanilla_skel != null and _visuals.get("skeleton_data_res") == _astra_skel:
			_visuals.set("skeleton_data_res", _vanilla_skel)
			var st = _visuals.get_animation_state()
			if st != null:
				st.set_animation("idle_loop", true, 0)

func _card_archetype_color(card_id: String, card_type: String = "") -> Color:
	if card_id == "":
		return Color.WHITE
	if card_id == "sovereign_blade" or FORGE_IDS.has(card_id) or DECREE_IDS.has(card_id):
		return COL_GOLD
	if SHIELD_IDS.has(card_id):
		return COL_CYAN
	if VOID_IDS.has(card_id):
		return COL_VOID
	if STAR_ATTACK_IDS.has(card_id) or card_type == "power":
		return COL_LAVENDER
	if card_type == "attack" or SLASH_IDS.has(card_id):
		return Color(0.88, 0.78, 1.0, 1.0)
	return COL_SILVER

func _v5_pose_time() -> float:
	return _v5_clock

func _process(delta: float) -> void:
	_v5_clock += delta
	_moon_step(delta)
	_tick_cutin(delta)
	if _hitstop_state != null:
		_hitstop_timer -= delta
		if _hitstop_timer <= 0.0:
			_end_hitstop()
	_poll_accum += delta
	if _poll_accum >= 0.06:
		var dt := _poll_accum
		_poll_accum = 0.0
		_sync_combat_settings()
		if not _dying and not _showing_finisher():
			_poll_signature_state()
			_poll_card_interaction()
			_update_hover_cutin(dt)

	if _dying:
		_tick_death_fx(delta)
		return

	if _model_applied and _visuals != null:
		if absf(_visuals.rotation) > 0.001:
			_visuals.rotation = lerpf(_visuals.rotation, 0.0, minf(1.0, delta * 18.0))
		_tick_live_reactivity(delta)
		_tick_combat_juice(delta)

func _poll_card_interaction() -> void:
	if _party_remote:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var hovered := vp.gui_get_hovered_control()
	var found_id := ""
	var found_type := ""
	var found_x := 960.0
	if hovered != null and _read_hovered_card.is_valid():
		var card: Variant = _read_hovered_card.call(hovered)
		if card is Dictionary:
			found_id = str(card.get("id", ""))
			found_type = str(card.get("type", ""))
			found_x = float(card.get("center_x", 960.0))

	if found_id!=_hovered_card_id and REPERTOIRE.NOVA.CUES.has(found_id) and bool(_get_setting("enable_card_vfx",true)) and not bool(_get_setting("regentfx_compat",false)):
		REPERTOIRE.FIELD.warm(REPERTOIRE.NOVA.CUES[found_id].art)
	if found_id=="" and _hovered_card_id=="devastate" and _aimed_card_id=="" and _in_card_play.is_valid() and bool(_in_card_play.call()):
		_aimed_card_id=_hovered_card_id
		_aimed_card_type=_hovered_card_type
	_hovered_card_id = found_id
	_hovered_card_type = found_type
	if found_id != "":
		_hovered_card_x = found_x

	# Click-to-target can outlive a mouse press. The hand knows when targeting ends.
	var pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if pressed and found_id != "":
		_aimed_card_id = found_id
		_aimed_card_type = found_type
	elif _aimed_card_id != "":
		var playing := bool(_in_card_play.call()) if _in_card_play.is_valid() else pressed
		if not playing or (found_id != "" and found_id != _aimed_card_id):
			_aimed_card_id = ""
			_aimed_card_type = ""

func _tick_live_reactivity(delta: float) -> void:
	var now := _v5_pose_time()
	var in_action := _locked_anim != "" and now < _action_lock_until

	# 1. Periodic Calm-Idle Star-Play Flourish (Track 2)
	if not in_action:
		if _hovered_card_id == "" and _aimed_card_id == "":
			_flourish_timer -= delta
			if _flourish_timer <= 0.0:
				_trigger_idle_flourish()
				_flourish_timer = randf_range(14.0, 21.0)
	else:
		_flourish_timer = maxf(_flourish_timer, 7.5)

	# 2. Compute 60fps Critically-Damped Procedural Bone Targets
	var tgt_head_rot := 0.0
	var tgt_arm_rot := 0.0
	var tgt_wing_flare := 0.0
	var tgt_throne_x := 0.0
	var tgt_throne_rot := 0.0
	var tgt_star_x := 0.0
	var tgt_star_y := 0.0
	var tgt_star_scale := 1.0
	var tgt_halo_boost := 0.0
	var tgt_star_col := Color.WHITE
	var tgt_aura_alpha := 0.0
	var tgt_aura_col := COL_LAVENDER

	var parent_n2d := get_parent() as Node2D
	if not in_action and parent_n2d != null:
		var lm := parent_n2d.get_local_mouse_position()
		var head_origin := Vector2(8.0, -245.0)
		var rel := lm - head_origin
		var nx := clampf(rel.x / 520.0, -1.0, 1.0)
		var ny := clampf(rel.y / 320.0, -1.0, 1.0)

		# Subtle living cursor gaze & palm-star magnetic drift
		tgt_head_rot = clampf(-nx * 2.1 - ny * 1.1, -3.6, 3.6)
		tgt_star_x = clampf(nx * 5.0, -5.5, 5.5)
		tgt_star_y = clampf(-ny * 4.2, -4.5, 5.5)

		var active_id := _aimed_card_id if _aimed_card_id != "" else _hovered_card_id
		var active_type := _aimed_card_type if _aimed_card_id != "" else _hovered_card_type
		var is_aiming := _aimed_card_id != "" and lm.y < -45.0

		if active_id != "":
			var arch_col := _card_archetype_color(active_id, active_type)
			var is_sig := SIGNATURE_CARDS.has(active_id)
			tgt_star_col = arch_col
			tgt_aura_col = arch_col

			if is_aiming:
				# Aiming / dragging card into the arena: keen battle readiness!
				var is_atk := _classify_attack(active_id, active_type == "attack") != ""
				tgt_head_rot = clampf(-2.6 - nx * 1.6, -5.0, 1.8) if is_atk else clampf(1.8 - nx * 1.2, -3.5, 4.0)
				tgt_wing_flare = 7.8 if is_sig else 5.8
				tgt_arm_rot = 8.2 if not is_atk else 5.6
				tgt_throne_x = 4.6 if is_atk else 1.8
				tgt_throne_rot = -1.45 if is_atk else -0.6
				tgt_star_y += 9.5
				tgt_star_scale = 1.34 if is_sig else 1.22
				tgt_halo_boost = 95.0 if is_sig else 58.0
				tgt_aura_alpha = 0.28 if is_sig else 0.19
			else:
				# Hovering card in hand: curious glance down toward the card + gentle wing perk & star resonance!
				var vp_w := maxf(1.0, get_viewport().get_visible_rect().size.x)
				var hand_nx := clampf((_hovered_card_x / vp_w - 0.35) * 2.0, -1.0, 1.0)
				tgt_head_rot = clampf(-1.4 - hand_nx * 1.6, -4.2, 2.8)
				tgt_wing_flare = 4.6 if is_sig else 3.0
				tgt_arm_rot = 5.4 if is_sig else 3.6
				tgt_star_y += 5.5
				tgt_star_scale = 1.22 if is_sig else 1.12
				tgt_halo_boost = 52.0 if is_sig else 28.0
				tgt_aura_alpha = 0.20 if is_sig else 0.12

	# The seated casts keep the weighted mesh visible. The weapon poses use
	# the original full-body frames and a separate throne recoil.
	var pose_age := now - _pose_at
	if _pose.begins_with("nova/") and pose_age<1.24:
		var key := _pose.trim_prefix("nova/")
		var spec: Dictionary=REPERTOIRE.NOVA.CUES[key]
		var gesture: Array=spec.motion
		var extension := smoothstep(.0,.082,pose_age)*(1.-smoothstep(.29,.83,pose_age))
		var flex := sin(PI*clampf(pose_age/.44,0.,1.))
		var answer := smoothstep(.08,.26,pose_age)*(1.-smoothstep(.35,1.04,pose_age))
		tgt_arm_rot+=float(gesture[0])*extension-float(gesture[0])*.58*answer
		tgt_wing_flare+=float(gesture[1])*answer
		tgt_head_rot+=float(gesture[2])*extension
		tgt_throne_x+=float(gesture[3])*flex+float(gesture[4])*answer
		tgt_throne_rot-=float(gesture[4])*.26*flex
		tgt_star_scale+=extension*.52
		tgt_star_col=Color(spec.tint)
		tgt_halo_boost+=extension*87.
	elif _pose.begins_with("vista/") and pose_age<1.06:
		var raise := smoothstep(.0,.105,pose_age)*(1.-smoothstep(.24,.71,pose_age))
		var drive := smoothstep(.08,.26,pose_age)*(1.-smoothstep(.36,.92,pose_age))
		var push := sin(PI*clampf(pose_age/.4,0.,1.))
		tgt_star_scale+=raise*.42
		tgt_halo_boost+=raise*73.
		match _pose:
			"vista/supermassive":
				tgt_star_col=Color("ff9c42")
				tgt_arm_rot+=raise*18.-drive*21.
				tgt_head_rot+=raise*2.-drive*4.
				tgt_wing_flare+=drive*12.
				tgt_throne_rot+=drive*2.5
				tgt_throne_x+=drive*6.
			"vista/crescent_spear":
				tgt_star_col=Color("dbe7ff")
				tgt_arm_rot+=raise*12.-push*6.
				tgt_wing_flare+=push*8.
				tgt_throne_x+=push*13.-drive*5.
				tgt_throne_rot-=push*3.
			"vista/particle_wall":
				tgt_star_col=Color("7ff5ff")
				tgt_arm_rot+=push*13.-drive*7.
				tgt_throne_x-=push*7.
				tgt_head_rot-=drive*2.
			"vista/cloak_of_stars":
				tgt_star_col=Color("78ffda")
				tgt_wing_flare-=push*13.
				tgt_head_rot-=raise*3.6
				tgt_throne_rot+=push*2.
				tgt_arm_rot+=raise*7.
			"vista/pillar_of_creation":
				tgt_star_col=Color("ffce88")
				tgt_head_rot+=drive*3.
				tgt_wing_flare+=drive*11.
				tgt_star_y+=drive*18.
				tgt_arm_rot+=drive*19.
	elif _pose in ["pounce","dive","aegis"]:
		# Follow the spirit with the palm. A dive has a longer airborne arc.
		var span := .94 if _pose == "dive" else .56
		var lift := smoothstep(0.0,.10,pose_age)*(1.0-smoothstep(span*.42,span,pose_age))
		var flick := sin(clampf(pose_age*10.0,0.0,PI))
		tgt_star_col = COL_GOLD if _pose != "aegis" else COL_CYAN
		tgt_star_scale += lift*.36
		tgt_halo_boost += lift*60.0
		match _pose:
			"pounce":
				tgt_arm_rot += 12.0*flick-6.0*lift
				tgt_throne_x += 6.0*flick
				tgt_head_rot -= 2.0*lift
			"dive":
				tgt_arm_rot += 18.0*lift
				tgt_star_y += 12.0*lift
				tgt_wing_flare += 9.0*lift
				tgt_head_rot += 3.0*lift
			"aegis":
				tgt_arm_rot += 7.0*lift
				tgt_wing_flare -= 8.0*lift
				tgt_throne_x -= 4.0*flick
				tgt_head_rot -= 2.8*lift
	elif _pose in ["strike","guard","fall","venerate"] and pose_age<.68:
		var brace := smoothstep(0.0,.095,pose_age)*(1.0-smoothstep(.24,.65,pose_age))
		var accent := sin(clampf(pose_age*8.6,0.0,PI))
		tgt_halo_boost += brace * (43.0 if _pose=="strike" else 78.0)
		tgt_star_scale += .34*brace
		tgt_star_col = COL_GOLD if _pose=="fall" else COL_CYAN
		match _pose:
			"guard":
				tgt_wing_flare -= brace*10.5
				tgt_arm_rot += brace*9.0
				tgt_head_rot -= brace*2.1
				tgt_throne_x -= accent*5.0
			"strike":
				tgt_throne_x += accent*9.0
				tgt_arm_rot -= accent*7.0
				tgt_throne_rot -= accent*1.8
			"fall":
				tgt_arm_rot += 22.0*accent-10.0*brace
				tgt_throne_rot -= 3.0*brace
				tgt_wing_flare += brace*7.0
			"venerate":
				tgt_arm_rot += 10.5*brace
				tgt_star_y += 8.0*brace
				tgt_head_rot += 2.4*accent
				tgt_wing_flare += 5.2*brace
	elif _pose != "" and pose_age < 1.25 and _pose not in ["strike","guard","fall","venerate"]:
		var reach := smoothstep(0.0, 0.14, pose_age) * (1.0 - smoothstep(0.51, 1.14, pose_age))
		var recoil := sin(clampf(pose_age * 4.8, 0.0, PI))
		tgt_halo_boost += reach * (172.0 if _pose == "void" else 123.0)
		tgt_star_scale += reach * 0.60
		tgt_star_col = COL_VOID if _pose == "void" else (COL_GOLD if _pose in ["blade", "hammer"] else COL_CYAN)
		tgt_wing_flare += reach * (14.0 if _pose == "void" else 8.5)
		match _pose:
			"dust":
				tgt_wing_flare += 7.0 * reach
				tgt_arm_rot += 21.0 * recoil - 5.5 * reach
				tgt_star_y += 18.0 * reach
				tgt_star_col = COL_LAVENDER
			"orbit":
				tgt_head_rot += 3.0 * recoil
				tgt_arm_rot += 14.0 * reach
				tgt_star_x += 11.0 * recoil
				tgt_star_y += 9.0 * reach
				tgt_star_col = COL_GOLD
			"hole":
				tgt_wing_flare += 10.0 * reach
				tgt_throne_rot -= 3.0 * recoil
				tgt_head_rot -= 4.5 * reach
				tgt_arm_rot += 22.0 * reach - 5.0 * recoil
				tgt_star_col = COL_VOID
			"seven":
				tgt_head_rot += reach * 4.0
				tgt_arm_rot += reach * 21.0
				tgt_star_y += reach * 13.0
			"rain":
				tgt_arm_rot += 22.0 * recoil - 7.0 * reach
				tgt_throne_rot -= 3.0 * reach
			"lunar":
				tgt_arm_rot += 9.0 * reach
				tgt_throne_x -= 11.0 * recoil
				tgt_star_x += 8.0 * reach
			"blade":
				tgt_throne_x += 12.0 * recoil
			"hammer":
				tgt_throne_rot += 4.0 * recoil - 2.0 * reach
			"void":
				tgt_arm_rot += 16.0 * reach
				tgt_head_rot -= 5.0 * recoil
				tgt_star_y += 12.0 * reach
	var k := 1.0 - exp(-12.5 * delta)
	_proc_head_rot = lerpf(_proc_head_rot, tgt_head_rot, k)
	_proc_arm_rot = lerpf(_proc_arm_rot, tgt_arm_rot, k)
	_proc_wing_flare = lerpf(_proc_wing_flare, tgt_wing_flare, k)
	_proc_throne_x = lerpf(_proc_throne_x, tgt_throne_x, k)
	_proc_throne_rot = lerpf(_proc_throne_rot, tgt_throne_rot, k)
	_proc_star_x = lerpf(_proc_star_x, tgt_star_x, k)
	_proc_star_y = lerpf(_proc_star_y, tgt_star_y, k)
	_proc_star_scale = lerpf(_proc_star_scale, tgt_star_scale, k)
	_proc_halo_speed_boost = lerpf(_proc_halo_speed_boost, tgt_halo_boost, k)
	_proc_halo_spin_accum = fmod(_proc_halo_spin_accum + _proc_halo_speed_boost * delta, 360.0)
	_proc_star_col = _proc_star_col.lerp(tgt_star_col, k)
	_aura_hover_alpha = lerpf(_aura_hover_alpha, tgt_aura_alpha, k)
	_aura_col = _aura_col.lerp(tgt_aura_col, k)

func _on_before_animation_state_apply(_sprite) -> void:
	if not _model_applied or not is_inside_tree() or _visuals == null:
		return
	if _visuals.get("skeleton_data_res") != _astra_skel:
		return
	if _visuals.has_method("get_skeleton"):
		var skel = _visuals.get_skeleton()
		if skel != null and skel.has_method("set_bones_to_setup_pose"):
			skel.set_bones_to_setup_pose()

func _on_before_world_transforms_change(_sprite) -> void:
	if not _model_applied or not is_inside_tree() or _dying or _visuals == null:
		return
	if _visuals.get("skeleton_data_res") != _astra_skel or not _visuals.has_method("get_skeleton"):
		return
	var skel = _visuals.get_skeleton()
	if skel == null or not skel.has_method("find_bone"):
		return

	var b_head = skel.find_bone("head_bone")
	if b_head != null:
		b_head.set_rotation(float(b_head.get_rotation()) + _proc_head_rot)

	var b_arm = skel.find_bone("arm_cast_bone")
	if b_arm != null:
		b_arm.set_rotation(float(b_arm.get_rotation()) + _proc_arm_rot)

	var b_wl = skel.find_bone("wing_l_bone")
	if b_wl != null:
		b_wl.set_rotation(float(b_wl.get_rotation()) - _proc_wing_flare)

	var b_wr = skel.find_bone("wing_r_bone")
	if b_wr != null:
		b_wr.set_rotation(float(b_wr.get_rotation()) + _proc_wing_flare)

	var b_throne = skel.find_bone("throne_bone")
	if b_throne != null:
		b_throne.set_x(float(b_throne.get_x()) + _proc_throne_x)
		b_throne.set_rotation(float(b_throne.get_rotation()) + _proc_throne_rot)

	var b_star = skel.find_bone("star_bone")
	if b_star != null:
		b_star.set_x(float(b_star.get_x()) + _proc_star_x)
		b_star.set_y(float(b_star.get_y()) + _proc_star_y)
		b_star.set_scale_x(float(b_star.get_scale_x()) * _proc_star_scale)
		b_star.set_scale_y(float(b_star.get_scale_y()) * _proc_star_scale)

	if absf(_proc_halo_spin_accum) > 0.01:
		var b_halo = skel.find_bone("throne_halo_bone")
		if b_halo != null:
			b_halo.set_rotation(float(b_halo.get_rotation()) - _proc_halo_spin_accum)
		var b_halo_in = skel.find_bone("throne_halo_inner_bone")
		if b_halo_in != null:
			b_halo_in.set_rotation(float(b_halo_in.get_rotation()) + _proc_halo_spin_accum * 1.25)

	if skel.has_method("find_slot"):
		var s_star = skel.find_slot("star_crest")
		if s_star != null and s_star.has_method("set_color"):
			s_star.set_color(_proc_star_col)

func _trigger_idle_flourish() -> void:
	if _visuals == null or not is_instance_valid(_visuals) or _visuals.get("skeleton_data_res") != _astra_skel:
		return
	var st = _visuals.get_animation_state()
	if st == null or not st.has_method("set_animation"):
		return
	_suppress_anim_hook = true
	var entry = st.set_animation("idle_star_play", false, 2)
	if entry != null and entry.has_method("set_mix_duration"):
		entry.set_mix_duration(0.24)
	_suppress_anim_hook = false
	if bool(_get_setting("enable_card_vfx", true)):
		_spawn_star_burst(Vector2(68.0, -206.0), COL_GOLD, 3, 0.42)

func _trigger_hitstop(dur: float) -> void:
	if not _model_applied or _dying or not is_instance_valid(_visuals):
		return
	if _visuals.get("skeleton_data_res") != _astra_skel or not bool(_get_setting("enable_combat_model", true)):
		return
	var st = _visuals.get_animation_state()
	if st == null or not st.has_method("get_time_scale") or not st.has_method("set_time_scale"):
		return
	if _hitstop_state != st:
		_end_hitstop()
		_hitstop_previous_speed = st.get_time_scale()
		if _hitstop_previous_speed <= HITSTOP_SPEED:
			return
		_hitstop_state = st
		st.set_time_scale(HITSTOP_SPEED)
	_hitstop_timer = maxf(_hitstop_timer, dur)

func _end_hitstop() -> void:
	# Changing the combat model may have replaced the Spine state.
	var st = _hitstop_state
	_hitstop_state = null
	_hitstop_timer = 0.0
	if not is_instance_valid(st) or not is_instance_valid(_visuals):
		return
	if _visuals.get("skeleton_data_res") == _astra_skel and _visuals.get_animation_state() == st:
		if is_equal_approx(st.get_time_scale(), HITSTOP_SPEED):
			st.set_time_scale(_hitstop_previous_speed)

func _pulse_rim_light(col: Color, strength: float = 0.85) -> void:
	_rim_col = col
	_rim_flash = maxf(_rim_flash, clampf(strength, 0.0, 1.35))

func _trigger_combat_halo(col: Color, dur: float = 0.58, ascend: bool = true) -> void:
	if not bool(_get_setting("enable_card_vfx", true)) or _combat_halo_front == null or _combat_halo_back == null:
		return
	_combat_halo_on = true
	_combat_halo_t = 0.0
	_combat_halo_dur = maxf(0.25, dur)
	_combat_halo_ascend = ascend
	var tint_vec := Vector3(col.r, col.g, col.b)
	for m in _combat_halo_mats:
		m.set_shader_parameter("tint", tint_vec)

func _tick_combat_juice(delta: float) -> void:
	# Directional Archetype HDR Rim-Light & Back-Aura Pulse
	if _rim_flash > 0.001:
		_rim_flash = maxf(0.0, _rim_flash - delta * 5.2)
		var rf := _rim_flash * (0.65 if _fx_tier() == 0 else 1.0)
		_visuals.modulate = Color(
			1.0 + rf * (0.28 + 0.34 * _rim_col.r),
			1.0 + rf * (0.24 + 0.34 * _rim_col.g),
			1.0 + rf * (0.28 + 0.38 * _rim_col.b),
			_visuals.modulate.a
		)
	elif not _whitened and (_visuals.modulate.r > 1.002 or _visuals.modulate.g > 1.002 or _visuals.modulate.b > 1.002):
		_visuals.modulate = Color(1.0, 1.0, 1.0, _visuals.modulate.a)

	if _aura_glow != null and is_instance_valid(_aura_glow):
		var pulse_a := _aura_hover_alpha + _rim_flash * 0.44
		if pulse_a > 0.008 and bool(_get_setting("enable_card_vfx", true)):
			_aura_glow.visible = true
			_aura_glow.position = _visuals.position + Vector2(_proc_throne_x * 0.5, -162.0)
			if is_instance_valid(_moon) and _moon.visible:_aura_glow.position=_moon.call("aura_center")
			var breathe := 1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.0045) + _rim_flash * 0.22
			_aura_glow.scale = Vector2(1.42 * breathe, 1.72 * breathe)
			var c := _aura_col.lerp(_rim_col, clampf(_rim_flash, 0.0, 1.0))
			_aura_glow.modulate = Color(c.r, c.g, c.b, clampf(pulse_a * _tier_scale(), 0.0, 0.82))
		else:
			_aura_glow.visible = false

	# 3. Live In-Play 3D Split Perspective Astral Halo Sweep
	if _combat_halo_on and _combat_halo_front != null and _combat_halo_back != null:
		_combat_halo_t += delta
		var u := clampf(_combat_halo_t / _combat_halo_dur, 0.0, 1.0)
		if u >= 1.0:
			_combat_halo_on = false
			_combat_halo_front.visible = false
			_combat_halo_back.visible = false
		else:
			_combat_halo_front.visible = true
			_combat_halo_back.visible = true
			var e := 1.0 - pow(1.0 - u, 3.0)
			var p_low := _visuals.position + Vector2(0.0, -68.0)
			var p_high := _visuals.position + Vector2(0.0, -258.0)
			var hc := p_low.lerp(p_high, e) if _combat_halo_ascend else p_high.lerp(p_low, e)
			var w := lerpf(168.0, 286.0, e)
			var sq := 0.25
			var h_alpha := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.58, 1.0, u))
			var gain := 0.55 if _fx_tier() == 0 else (1.28 if _fx_tier() == 2 else 0.96)
			if is_instance_valid(_moon) and _moon.visible:
				var frame:Vector4=_moon.call("ring_frame")
				hc=Vector2(frame.x,frame.y)
				w=lerpf(351.,487.,e)*frame.z
				sq=.121
				h_alpha*=frame.w
			for part in [_combat_halo_front, _combat_halo_back]:
				part.size = Vector2(w, w * sq * 1.1)
				part.position = hc - part.size * 0.5
			for m in _combat_halo_mats:
				m.set_shader_parameter("show", h_alpha)
				m.set_shader_parameter("gain", gain)
				m.set_shader_parameter("turn", _combat_halo_t * 3.6)
				m.set_shader_parameter("flare", (1.0 - u) * 0.65)
				m.set_shader_parameter("squash", sq)
				m.set_shader_parameter("aspect", sq * 1.1)

func _clear_action_lock() -> void:
	_v5_motion_id += 1
	_v5_idle_at = 0.0
	_action_lock_until = 0.0
	_locked_anim = ""
	_locked_attack_cat = ""
	_locked_is_attack = false
	_combo_hits_seen = 0

func _restore_locked_anim(track_time: float, motion_id: int) -> void:
	if motion_id != _v5_motion_id:
		return
	if _dying or _locked_anim == "" or not _model_applied or not is_inside_tree():
		return
	var now := _v5_pose_time()
	if now >= _action_lock_until:
		return
	_play_spine(_locked_anim, false, true, track_time)

func _on_spine_anim_started(_sprite, _state, track_entry) -> void:
	if _suppress_anim_hook or not is_inside_tree():
		return
	if track_entry != null and track_entry.has_method("get_track_index") and int(track_entry.get_track_index()) != 0:
		return
	var anim_name := ""
	if track_entry != null and track_entry.has_method("get_animation"):
		var a = track_entry.get_animation()
		if a != null and a.has_method("get_name"):
			anim_name = str(a.get_name())
	var lower := anim_name.to_lower()
	if lower == "idle_star_play":
		return
	if lower == "die" or (lower == "dead" and track_entry != null and track_entry.has_method("get_loop") and not bool(track_entry.get_loop())):
		_clear_action_lock()
		_start_death_fx(0.0)
		return
	if lower == "dead_loop" or lower == "dead":
		if not _dying and _moon_requested():
			_start_death_fx(4.0)
			return
		_clear_action_lock()
		_clear_overlay_tracks()
		_reset_combat_juice()
		_hide_cutin(true)
		if _ambient_particles != null:
			_ambient_particles.emitting = false
		return
	if _dying or _whitened:
		_reset_death_fx()
		if _ambient_particles != null:
			_ambient_particles.emitting = bool(_get_setting("enable_card_vfx", true))
	if lower == "hurt" or lower == "hit":
		if is_instance_valid(_moon) and _moon.visible:_moon.call("receive_hit")
		_clear_action_lock()
		_clear_overlay_tracks()
		_end_hitstop()
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_hurt_fx_ms >= 220:
			_last_hurt_fx_ms = now_ms
			_pulse_rim_light(Color(1.0, 0.48, 0.72, 1.0), 0.75)
			if bool(_get_setting("enable_cutin", true)):
				_flash_cutin("hurt", 0.85)
			if bool(_get_setting("enable_card_vfx", true)):
				_play_hurt_impact_vfx()
		return

	var now := _v5_pose_time()
	if _model_applied and _locked_anim != "" and now < _action_lock_until:
		if _locked_is_attack and (lower == "attack" or lower == "attack_sovereign" or lower == "sovereignbladetrigger"):
			_combo_hits_seen += 1
			var elapsed := now - _locked_started_at
			if _combo_hits_seen <= 1 and elapsed < 0.28:
				call_deferred("_restore_locked_anim", clampf(elapsed, 0.0, maxf(0.0, _locked_dur - 0.05)), _v5_motion_id)
			else:
				_locked_started_at = now - _locked_prep_end
				_action_lock_until = now + (_locked_dur - _locked_prep_end) + 0.08
				call_deferred("_restore_locked_anim", _locked_prep_end, _v5_motion_id)
			return
		if lower == "idle_loop" or lower == "idle" or lower == "relaxed_loop" or lower == "relaxed" or lower == "low_health_loop":
			var elapsed_idle := now - _locked_started_at
			# Before the scheduled blend, an external idle may interrupt a cast.
			# The sprite and director can advance in either order on that frame.
			if _locked_anim == lower or now + maxf(0.05, get_process_delta_time()) >= _v5_idle_at:
				return
			if elapsed_idle < _locked_dur - 0.05:
				call_deferred("_restore_locked_anim", maxf(0.0, elapsed_idle), _v5_motion_id)
			return

func _play_hurt_impact_vfx() -> void:
	var ts := _tier_scale()
	var chest := Vector2(10, -182)
	_spawn_ring(chest, Color(0.96, 0.56, 0.78, 0.85), 0.16, 0.88 * ts, 0.34)
	_spawn_star_burst(chest, Color(0.95, 0.72, 1.0, 0.92), int(6 * ts), 0.58)

func _idle_anim_name() -> String:
	if _read_hp_ratio.is_valid() and float(_read_hp_ratio.call()) < 0.35:
		return "low_health_loop"
	return "idle_loop"

func _play_spine(anim_name: String, loop: bool, queue_idle: bool = false, start_time: float = 0.0) -> void:
	if not _model_applied or not is_inside_tree():
		return
	var sp := _visuals
	if not is_instance_valid(sp) or sp.get("skeleton_data_res") != _astra_skel:
		return
	var st = sp.get_animation_state()
	if st == null or not st.has_method("set_animation"):
		return
	if not loop:
		_clear_overlay_tracks()
	_suppress_anim_hook = true
	var entry = st.set_animation(anim_name, loop, 0)
	if start_time > 0.0 and entry != null and entry.has_method("set_track_time"):
		entry.set_track_time(start_time)
	if queue_idle and st.has_method("add_animation"):
		var idle = st.add_animation(_idle_anim_name(), 0.0, true, 0)
		var release := _locked_dur
		if entry != null and entry.has_method("get_animation_end"):
			release = minf(release, float(entry.get_animation_end()))
		if idle != null and idle.has_method("get_delay") and float(idle.get_delay()) > 0.0:
			release = minf(release, float(idle.get_delay()))
		_v5_idle_at = _locked_started_at + release
		if _trace:
			print("ASTRA5 motion ", _v5_motion_id, " ", anim_name, " from=", start_time, " return=", release)
	_suppress_anim_hook = false

func _update_hover_cutin(dt: float) -> void:
	if not bool(_get_setting("enable_cutin", true)):
		# Do not restart the fade every poll before it can finish.
		if _cutin_mode != "":
			_hide_cutin(true)
		_hover_candidate_exp = ""
		_hover_dwell = 0.0
		return
	if _cutin_mode == "flash":
		return

	var wanted_exp := _detect_hover_expression()
	if wanted_exp == "":
		_hover_candidate_exp = ""
		_hover_dwell = 0.0
		if _cutin_mode == "hover":
			_hide_cutin(false)
		return

	if wanted_exp != _hover_candidate_exp:
		_hover_candidate_exp = wanted_exp
		_hover_dwell = 0.0
		return

	_hover_dwell += dt
	if _hover_dwell >= HOVER_DWELL_SEC:
		if _cutin_mode != "hover" or _cutin_shown_exp != wanted_exp or _cutin_anchor != _cutin_target():
			_show_hover_cutin(wanted_exp)

func _detect_hover_expression() -> String:
	# 1. Only show hover Cut-in for the 8 curated marquee finisher cards
	if _hovered_card_id != "" and CUTIN_CARDS.has(_hovered_card_id):
		return str(CUTIN_CARDS[_hovered_card_id])

	return _hp_mood_expression() if _cutin_over_actor() else ""

func _hp_mood_expression() -> String:
	if _read_hp_ratio.is_valid():
		var ratio := float(_read_hp_ratio.call())
		if ratio < 0.35:
			return "hurt"
		if ratio < 0.75:
			return "keen"
	return "smug"

func _classify_attack(card_id: String, is_attack: bool) -> String:
	if card_id == "sovereign_blade":
		return "sovereign"
	if FORGE_ATTACK_IDS.has(card_id):
		return "forge"
	if STAR_ATTACK_IDS.has(card_id):
		return "star"
	if MELEE_ATTACK_IDS.has(card_id) or is_attack:
		return "melee"
	return ""

func _on_card_played(card_id: String) -> void:
	_on_card_played_ex(card_id, false, Vector2(540.0, -155.0))

func _cue(key: String, gain: float, pitch: float = 1.0, jitter: float = 0.01) -> void:
	if not _instant:
		_play_cue(key,gain,pitch,jitter)

# Passive abilities can fire before CardPlayStarted or outside a card entirely.
# For those events the bridge already checked fast mode at dispatch time.
func _play_cue(key: String, gain: float, pitch: float = 1.0, jitter: float = 0.01) -> void:
	if not is_instance_valid(_sfx) or not bool(_get_setting("enable_sfx", true)):
		return
	if _trace:
		print("ASTRA020 audio ", key, " pitch=", pitch)
	_sfx.call("play", "battle_" + key, gain, jitter, pitch)

func _bind_firmament() -> void:
	if _party_remote:
		return
	if is_instance_valid(_sky) or not _read_back_layer.is_valid():
		return
	var layer: Control = _read_back_layer.call()
	if not is_instance_valid(layer) or not layer.is_inside_tree():
		return
	_sky = FIRMAMENT.new()
	_sky.name = "AstraFirmament_" + str(get_instance_id())
	layer.add_child(_sky)

func _in_sky(local_pos: Vector2) -> Vector2:
	var on_canvas := _fx_layer.get_global_transform_with_canvas() * local_pos
	return _sky.get_global_transform_with_canvas().affine_inverse() * on_canvas

func _poll_signature_state() -> void:
	var enabled := bool(_get_setting("enable_card_vfx", true))
	var sound := bool(_get_setting("enable_sfx", true))
	if _sound_on and not sound:
		_cast_audible = false
		_sound_generation += 1
		_armed_tails.clear()
		if is_instance_valid(_sfx):
			_sfx.call("stop_all")
	_sound_on = sound
	var sharing := bool(_get_setting("regentfx_compat", false))
	if sharing and not _stellar_sharing:
		_clear_stellar()
		_rp_clear()
	_rp_badge_tick(enabled,sharing)
	_stellar_sharing=sharing
	_sync_cosmos(enabled,sharing)
	if enabled and not sharing:
		_bind_firmament()
	elif is_instance_valid(_sky) and _sky.visible:
		_sky.call("clear_fx")
	if _art_on and not enabled:
		_signature.call("clear_fx")
		_clear_starters()
	_art_on = enabled
	if not _read_void_stars.is_valid():
		return
	var state: Vector2i = _read_void_stars.call()
	if is_instance_valid(_fx_layer):
		var crowned := enabled and not sharing and state.y>0
		if crowned!=bool(_fx_layer.get_meta("astra_cp_crowned",false)):_fx_layer.set_meta("astra_cp_crowned",crowned)
		_fx_layer.set_meta("astra_cp_acting",_locked_anim!="" and _v5_clock<_action_lock_until)
	if state != _void_state:
		if _cast_audible and state.y > 0 and state.y == _void_state.y and state.x < _void_state.x:
			_cue("void_spend", 0.0)
		if _trace:
			print("ASTRA020 void ", state)
		_void_state = state
	if enabled:
		_signature.call("set_void", state.y > 0, state.x, state.y, _fx_tier())

func _on_astra_cast_finished(card_id: String, minion_key: int = 0) -> void:
	if is_instance_valid(_moon):_moon.call("finish",card_id,minion_key)
	if _rp_casts.has(minion_key) and _rp_casts[minion_key].id==card_id:
		_rp_finish(card_id,minion_key)
		return
	if STELLAR.has(card_id):
		_stellar_casts.erase(minion_key)
		return
	if ZODIAC.has(card_id):
		_zodiac_casts.erase(minion_key)
		return
	if COSMIC_CARDS.has(card_id):
		if is_instance_valid(_cosmos) and _cosmic_enabled:
			_cosmos.call("finish",card_id)
		if card_id == "stardust":
			if _trace:
				print("ASTRA_R7 finish stardust hits=",_dust_count)
			if _dust_count > 0:
				_impact_tail(_dust_sound,"dust_tail",1.0)
			_dust_sound = -1
			_dust_count = 0
		return
	if MINIONS.has(card_id):
		_minion_casts.erase(minion_key)
		return
	if card_id=="seven_stars" and is_instance_valid(_signature):
		var constellation:=_signature.get_node_or_null("AstraNorth")
		if is_instance_valid(constellation):constellation.call("finish_cast")
	if card_id == "seven_stars" and is_instance_valid(_sfx):
		_sfx.call("end_wind")
	if is_instance_valid(_sky):
		_sky.call("finish",card_id)
	var tail_gain: Variant = _armed_tails.get(card_id)
	_armed_tails.erase(card_id)
	if tail_gain == null or not is_inside_tree() or _dying or _showing_finisher():
		return
	_cue(str(CUES[card_id]) + "_tail", float(tail_gain))

func _impact_tail(epoch: int, cue: String, gain: float) -> void:
	if epoch == _sound_generation and not _dying and not _showing_finisher() and is_inside_tree():
		_cue(cue,gain)

func _void_open(epoch: int) -> void:
	if epoch == _sound_generation and not _dying and not _showing_finisher() and is_inside_tree():
		_cue("void_hit", 3.0)
		get_tree().create_timer(0.33).timeout.connect(func() -> void:
			if epoch == _sound_generation and not _dying and not _showing_finisher() and is_inside_tree():
				_cue("void_tail", 2.0)
		)

func _clear_cosmos() -> void:
	if is_instance_valid(_cosmos):
		_cosmos.call("clear_fx")
	_cosmic_enabled = false
	_cosmic_state.clear()
	_dust_count = 0
	_dust_sound = -1

# The sky lives behind the actors. Its script converts points from the local
# character layer into that canvas and keeps its small impact layer in front.
func _bind_cosmos() -> bool:
	if is_instance_valid(_cosmos):
		return not _cosmos.is_queued_for_deletion()
	if not _read_back_layer.is_valid() or not is_instance_valid(_fx_layer) or not _fx_layer.is_inside_tree():
		return false
	var back: Control = _read_back_layer.call()
	if not is_instance_valid(back) or not back.is_inside_tree():
		return false
	_cosmos = COSMOS_FX.new()
	_cosmos.name = "AstraCosmos_" + str(get_instance_id())
	back.add_child(_cosmos)
	_cosmos.call("setup",_fx_layer)
	return true

func _sync_cosmos(enabled: bool, compact: bool, force: bool = false) -> bool:
	if not _read_cosmos.is_valid() or _dying or _showing_finisher():
		return false
	var counters: PackedInt32Array = _read_cosmos.call()
	if counters.size()<2 or counters[0]<0:
		if _cosmic_enabled or _dust_sound>=0:
			_clear_cosmos()
		return false
	if not enabled:
		# Sound can remain enabled when graphics are turned off.
		if _cosmic_enabled and is_instance_valid(_cosmos):
			_cosmos.call("clear_fx")
		_cosmic_enabled = false
		_cosmic_state.clear()
		return false
	if not force and not is_instance_valid(_cosmos) and counters[0]==0 and counters[1]==0:
		return false
	if not _bind_cosmos():
		return false
	_cosmic_enabled = true
	var extra := counters.slice(2)
	if counters != _cosmic_state:
		_cosmic_state = counters
		if _trace:
			print("ASTRA_R7 state orbit=",counters[0]," hole=",counters[1]," extra=",extra)
	_cosmos.call("set_powers",counters[0],counters[1],_fx_tier(),compact,extra)
	return true

func _play_cosmic(card_id: String, star_x: int, now: float, compact: bool) -> void:
	if _instant:
		_clear_cosmos()
		return
	_pose = COSMIC_CARDS[card_id]
	var enabled := bool(_get_setting("enable_card_vfx",true))
	var scatter := card_id=="stardust"
	if _trace:
		print("ASTRA_R7 play ",card_id," tier=",_fx_tier()," compact=",compact," fx=",enabled," x=",star_x)
	if scatter:
		_dust_count = 0
		_dust_sound = _sound_generation if _cast_audible else -1
	if _cast_audible:
		_cue(_pose+"_cast",3.0)
	_clear_overlay_tracks()
	_locked_anim = _idle_anim_name()
	_locked_is_attack = scatter
	_locked_attack_cat = "star" if scatter else ""
	_locked_dur = .93
	_locked_prep_end = .12
	_locked_started_at = now
	_action_lock_until = now + _locked_dur
	_combo_hits_seen = 0
	_play_spine(_locked_anim,true)
	if card_id=="black_hole" and bool(_get_setting("enable_cutin",true)):
		_flash_cutin("dark",.83)
	if _sync_cosmos(enabled,compact,true):
		var tint := COL_LAVENDER if scatter else (COL_VOID if card_id=="black_hole" else COL_GOLD)
		_pulse_rim_light(tint,.38)
		_cosmos.call("begin_cast",card_id,_fx_tier(),compact,star_x if scatter else -1)

func _on_orbit_refund(amount: int) -> void:
	_on_orbit_credit_at(amount,0)

func _on_orbit_credit_at(amount: int,instance: int) -> void:
	if amount<=0 or not is_inside_tree() or _dying or _showing_finisher():
		return
	if _trace:
		print("ASTRA_R7 orbit charge amount=",amount)
	# Several independent orbits can reach their thresholds on the same play.
	var frame := Engine.get_process_frames()
	if frame!=_orbit_frame:
		_orbit_frame = frame
		_play_cue("orbit_charge",2.5)
	if _sync_cosmos(bool(_get_setting("enable_card_vfx",true)),bool(_get_setting("regentfx_compat",false)),true):
		_cosmos.call("orbit_refund",amount,instance)
		_pulse_rim_light(COL_GOLD,.32)

func _cosmic_hit(card_id: String, at: Vector2, step: int, primary: bool) -> void:
	if _trace:
		print("ASTRA_R7 hit ",card_id," step=",step," primary=",primary," at=",at," ms=",Time.get_ticks_msec())
	var dust := card_id=="stardust"
	if primary:
		if dust:
			_impact_tail(_dust_sound,DUST_NOTES[_dust_count % DUST_NOTES.size()],2.0)
			_dust_count += 1
		else:
			_play_cue("hole_hit",2.5)
	if _sync_cosmos(bool(_get_setting("enable_card_vfx",true)),bool(_get_setting("regentfx_compat",false)),true):
		_cosmos.call("hit",card_id,at,step,primary)
		if primary:
			_pulse_rim_light(COL_LAVENDER if dust else COL_VOID,.20 if dust else .31)

func _clear_minions() -> void:
	# A resolved guard may still be fading when a new play starts.
	if is_instance_valid(_fx_layer):
		for child in _fx_layer.get_children():
			if child is MINION_FX and not child.is_queued_for_deletion():
				child.call("abort")

func _clear_starters() -> void:
	_rp_clear()
	_clear_stellar()
	_clear_minions()
	_clear_zodiac()
	for effect in [_guard_cut,_fall,_offering]:
		if is_instance_valid(effect):
			effect.call("clear_fx")

func _on_star_arrival(epoch:int) -> void:
	if epoch >= 0:
		_impact_tail(epoch,"venerate_arrive",3.0)

func _on_venerate_gain(amount:int, local:bool) -> void:
	if _dying or _showing_finisher() or amount <= 0 or _instant:
		return
	if _trace:
		print("ASTRA_R5 gain amount=",amount," local=",local)
	if bool(_get_setting("enable_card_vfx",true)):
		_offering.call("confirm_gain",amount,local)
	elif local and _cast_audible:
		get_tree().create_timer(.34).timeout.connect(_on_star_arrival.bind(_sound_generation))

func _play_starter(card_id:String, target:Vector2, now:float, compact:bool) -> void:
	# No sky pass or portrait cut-in on the starter deck. The attack is still
	# resolved by the base game; this lock only steers the local Spine pose.
	_last_note_card = card_id
	_last_note = -999
	_locked_is_attack = _pose in ["strike","fall"]
	_locked_attack_cat = _classify_attack(card_id,_locked_is_attack)
	_locked_anim = "attack_melee" if _pose=="strike" else _idle_anim_name()
	_locked_dur = .59 if _pose=="strike" else .67
	_locked_prep_end = .12
	_locked_started_at = now
	_action_lock_until = now+_locked_dur
	_combo_hits_seen = 0
	_clear_overlay_tracks()
	_play_spine(_locked_anim,_pose!="strike",_pose=="strike")
	if _trace:
		print("ASTRA_R5 play ",card_id," compact=",compact," tier=",_fx_tier())
	if _cast_audible:
		_cue(_pose+"_cast",3.0)
		if _pose=="guard":
			get_tree().create_timer(.20).timeout.connect(_impact_tail.bind(_sound_generation,"guard_set",2.5))
	if _instant or not bool(_get_setting("enable_card_vfx",true)):
		return
	_pulse_rim_light(COL_GOLD if _pose=="fall" else COL_CYAN,.25)
	match _pose:
		"strike","guard":
			_guard_cut.call("begin_cast",card_id,target,_fx_tier(),compact)
		"fall":
			_fall.call("begin_cast",target,_fx_tier(),compact)
		"venerate":
			_offering.call("begin_cast",_fx_tier(),_sound_generation if _cast_audible else -1)

func _play_minion(card_id: String, key: int, target: Vector2, now: float, compact: bool) -> void:
	if _instant:
		_pose = ""
		_clear_minions()
		_minion_casts.clear()
		return
	_pose = MINIONS[card_id]
	_clear_overlay_tracks()
	_locked_anim = _idle_anim_name()
	_locked_is_attack = _pose != "aegis"
	_locked_attack_cat = ""
	_locked_dur = .96 if _pose == "dive" else .56
	_locked_started_at = now
	_locked_prep_end = .10
	_action_lock_until = now + _locked_dur
	_combo_hits_seen = 0
	_play_spine(_locked_anim,true)
	var tier := _fx_tier()
	var draw_fx := bool(_get_setting("enable_card_vfx",true))
	if _trace:
		print("ASTRA_R6 play ",card_id," tier=",tier," compact=",compact," fx=",draw_fx," key=",key)
	if _cast_audible:
		_cue(_pose+"_cast",3.0)
	var effect: Node2D
	if draw_fx:
		_minion_serial += 1
		effect = MINION_FX.new()
		effect.name = "AstraMinion_" + str(_minion_serial)
		effect.z_index = 1
		_fx_layer.add_child(effect)
		effect.call("setup",_pose,Vector2(64,-189),SHIELD_CENTER if _pose=="aegis" else target,tier,compact)
		_pulse_rim_light(COL_CYAN if _pose=="aegis" else COL_GOLD,.22)
	_minion_casts[key] = {"effect":effect,"started":Time.get_ticks_msec() * .001,"epoch":_sound_generation if _cast_audible else -1,"kind":_pose,"compact":compact}

func _on_minion_guard(key: int, amount: int) -> void:
	if amount <= 0 or not is_inside_tree() or _dying or _showing_finisher() or _instant:
		return
	_resolve_minion("minion_sacrifice",key,SHIELD_CENTER,1,true,amount)

func _resolve_minion(card_id: String, key: int, at: Vector2, step: int, primary: bool, block: int = 0) -> void:
	var cast: Dictionary = _minion_casts.get(key,{})
	if cast.is_empty() or cast.kind != MINIONS[card_id]:
		return
	# Single-target minions can resolve only once. Wait for actual damage or
	# positive block even if the player has the presentation disabled.
	_minion_casts.erase(key)
	var age := Time.get_ticks_msec() / 1000.0 - float(cast.started)
	if _trace:
		if block > 0:
			print("ASTRA_R6 guard amount=",block," dt=",age," key=",key)
		else:
			print("ASTRA_R6 hit ",card_id," step=",step," primary=",primary," at=",at," dt=",age," key=",key)
	if primary and cast.epoch == _sound_generation:
		if block > 0 and age < .18:
			get_tree().create_timer(.18-age).timeout.connect(_impact_tail.bind(cast.epoch,"aegis_hit",2.5))
		else:
			_impact_tail(cast.epoch,cast.kind+"_hit",3.0 if cast.kind=="dive" else 2.5)
	if not bool(_get_setting("enable_card_vfx",true)) or cast.compact or bool(_get_setting("regentfx_compat",false)):
		return
	if is_instance_valid(cast.effect) and not cast.effect.is_queued_for_deletion():
		cast.effect.call("impact",at)
		_pulse_rim_light(COL_CYAN if block>0 else COL_GOLD,.29)

func _rp_owns(id: String) -> bool:
	return not REPERTOIRE.profile(id).is_empty()

func _rp_clear() -> void:
	if is_instance_valid(_fx_layer):
		for item in _fx_layer.get_children():
			if item is REPERTOIRE and not item.is_queued_for_deletion():
				item.call("abort")
	_rp_badges.clear()
	_rp_last.clear()
	_rp_birth=null
	_rp_vault=null
	_rp_serial+=1
	_rp_clock=0.

func _rp_badge_tick(enabled: bool, sharing: bool) -> void:
	if not enabled or sharing or _dying or _showing_finisher() or not _rp_read_badges.is_valid() or not is_instance_valid(_fx_layer):
		return
	var tm := Time.get_ticks_msec()*.001
	if tm<_rp_clock:
		return
	_rp_clock=tm+.16
	var powers: PackedStringArray=_rp_read_badges.call()
	for id in _rp_badges.keys():
		if not powers.has(str(id)):
			if is_instance_valid(_rp_badges[id]):
				_rp_badges[id].call("abort")
			_rp_badges.erase(id)
	var slot := 0
	for id in powers:
		var spec := REPERTOIRE.profile(id)
		if spec.is_empty():
			continue
		if not _rp_badges.has(id) or not is_instance_valid(_rp_badges[id]):
			var icon := REPERTOIRE.new()
			icon.name="AstraEmblem_"+id
			_fx_layer.add_child(icon)
			icon.call("setup",id,Vector2.ZERO,0,false,null)
			icon.call("set_persistent",true)
			_rp_badges[id]=icon
		var crowded := bool(_fx_layer.get_meta("astra_cp_crowned",false))
		var pad := .864 if crowded else 1.
		_rp_badges[id].scale=Vector2.ONE*pad
		_rp_badges[id].position=Vector2(-129.-40.*floorf(slot/6.)-(19. if crowded else .0),(-277. if crowded else -307.)+40.*pad*(slot%6))
		slot+=1

func _rp_start(id: String, key: int, aim: Vector2, level: int, shared: bool, now: float, attack: bool, profile: Dictionary) -> void:
	if _instant:
		_rp_clear()
		_rp_casts.clear()
		return
	_clear_overlay_tracks()
	_locked_anim=profile.anim
	_locked_attack_cat=_classify_attack(id,attack)
	_locked_is_attack=attack
	_locked_dur=profile.duration
	_locked_prep_end=profile.prep
	_locked_started_at=now
	_action_lock_until=now+_locked_dur
	_combo_hits_seen=0
	_play_spine(_locked_anim,false,true)
	_rp_serial+=1
	var fx: Node2D
	if _cast_audible:
		_cue("rp_"+id+"_cast",1.5,1.,0.)
	if bool(_get_setting("enable_card_vfx",true)) and is_instance_valid(_fx_layer):
		if not shared and REPERTOIRE.VISTA.supports(id):
			_pose="vista/"+id
		elif not shared and REPERTOIRE.NOVA.CUES.has(id):
			_pose="nova/"+id
		for item in _fx_layer.get_children():
			if item is REPERTOIRE and str(item.name).begins_with("AstraRepertoire_") and not item.is_queued_for_deletion():
				item.call("retire")
			if (item is STELLAR_FX or item is ZODIAC_FX) and not item.is_queued_for_deletion():
				item.call("retire")
		fx=REPERTOIRE.new()
		fx.name="AstraRepertoire_"+str(_rp_serial)
		fx.z_index=1
		_fx_layer.add_child(fx)
		var host: Control=_read_back_layer.call() if _read_back_layer.is_valid() else null
		fx.call("setup",id,aim,level,shared,host)
		if not shared:
			_pulse_rim_light(profile.color,.59 if profile.scale=="large" else .29)
			if profile.scale=="large":
				_trigger_combat_halo(profile.color,.67,true)
	_rp_casts[key]={"id":id,"fx":fx,"epoch":_sound_generation if _cast_audible else -1,"seen":{},"main":{},"attack":attack,"confirmed":false,"serial":_rp_serial,"stamp":Time.get_ticks_msec() * .001}
	if _trace:
		print("ASTRA_RP play ",id," key=",key," tier=",level," compact=",shared," aim=",aim)

func _rp_hit(id: String, key: int, pos: Vector2, foot: Vector2, victim: int, step: int, primary: bool, strength: int) -> void:
	var cast: Dictionary=_rp_casts.get(key,{})
	if cast.is_empty() or cast.id!=id:
		return
	var stamp := Vector2i(step,victim)
	if cast.seen.has(stamp):
		return
	cast.seen[stamp]=true
	if _trace:
		print("ASTRA_RP hit ",id," step=",step," primary=",primary," at=",pos," victim=",victim," key=",key)
	if primary and not cast.main.has(step):
		cast.main[step]=true
		if cast.epoch==_sound_generation:
			_cue("rp_"+id+"_hit",1. if step==1 else -1.5,1.+.014*((step-1)%4),0.)
		if bool(_get_setting("enable_card_vfx",true)) and not bool(_get_setting("regentfx_compat",false)):
			_pulse_rim_light(REPERTOIRE.profile(id).color,.28)
			if step==1:
				_trigger_hitstop(.032)
	if is_instance_valid(cast.fx) and not cast.fx.is_queued_for_deletion():
		if strength>0 and id in ["crescent_spear","supermassive"]:
			cast.fx.call("confirm","mass",strength)
		cast.fx.call("impact",pos,foot,step,primary)

func _rp_confirm(id: String, key: int, event: String, amount: int) -> void:
	if not is_inside_tree() or _dying or _showing_finisher() or amount<=0 or REPERTOIRE.profile(id).is_empty():
		return
	var cast: Dictionary=_rp_casts.get(key,{})
	if not cast.is_empty() and cast.id!=id:
		return
	if _trace:
		print("ASTRA_RP confirm ",id," ",event," amount=",amount," key=",key)
	if id=="know_thy_place" and event=="power" and is_instance_valid(_moon):_moon.call("bind_claws",key)
	var enabled := bool(_get_setting("enable_card_vfx",true))
	var shared := bool(_get_setting("regentfx_compat",false))
	if not cast.is_empty() and not cast.confirmed and not cast.attack:
		cast.confirmed=true
		if cast.epoch==_sound_generation:
			_cue("rp_"+id+"_hit",-.5,1.,0.)
	if id in ["charge","guards","begone"] and event in ["generate","transform"]:
		if event!="transform" or cast.is_empty() or not enabled:return
		if not is_instance_valid(cast.fx) or cast.fx.is_queued_for_deletion():
			if shared or not is_instance_valid(_fx_layer) or cast.serial!=_rp_serial:return
			var response := REPERTOIRE.new()
			response.name="AstraRepertoire_"+str(cast.serial)+"_selected"
			response.z_index=1
			_fx_layer.add_child(response)
			response.call("setup",id,Vector2.ZERO,_fx_tier(),false,null)
			cast.fx=response
	if not cast.is_empty() and is_instance_valid(cast.fx) and not cast.fx.is_queued_for_deletion():
		cast.fx.call("confirm",event,amount)
		return
	var tm := Time.get_ticks_msec()
	var nursery := id=="pillar_of_creation" and event=="trigger"
	# Successive real flashes energise the same canopy. Don't drop a flash
	# to a timer and don't layer a new sky and a new sound on every card.
	if nursery and enabled and not shared and is_instance_valid(_rp_birth) and not _rp_birth.is_queued_for_deletion():
		_rp_birth.call("confirm",event,amount)
		return
	var silence := tm-int(_rp_last.get(id,-1000))
	var vault := id=="arsenal" and event=="trigger" and enabled and not shared
	if vault and is_instance_valid(_rp_vault) and not _rp_vault.is_queued_for_deletion():
		_rp_vault.call("confirm",event,amount)
		if silence>=130:
			_rp_last[id]=tm
			if bool(_get_setting("enable_sfx",true)):_play_cue("rp_arsenal_hit",-4.,1.,0.)
		return
	if not nursery and silence<130:
		return
	_rp_last[id]=tm
	if event in ["trigger","deferred"] and bool(_get_setting("enable_sfx",true)):
		if nursery:
			if silence>=847:
				_play_cue("rp_pillar_of_creation_bloom",-2.6,1.,0.)
		else:
			_play_cue("rp_"+id+"_hit",-4.,1.,0.)
	if enabled and not shared and is_instance_valid(_fx_layer):
		var pulse := REPERTOIRE.new()
		pulse.name="AstraPassive_"+str(pulse.get_instance_id())
		if vault:_rp_vault=pulse
		_fx_layer.add_child(pulse)
		if nursery:
			_rp_birth=pulse
			var host: Control=_read_back_layer.call() if _read_back_layer.is_valid() else null
			pulse.call("setup",id,Vector2(50.,-182.),_fx_tier(),false,host)
		else:
			pulse.call("setup",id,Vector2(50.,-182.),_fx_tier() if REPERTOIRE.NOVA.CUES.has(id) else 0,false,null)
		pulse.call("confirm",event,amount)
		pulse.call("finish")

func _rp_watch_return(key: int, read_hand: Callable) -> void:
	var cast: Dictionary=_rp_casts.get(key,{})
	if cast.is_empty() or cast.id!="particle_wall" or not is_instance_valid(cast.fx):
		return
	cast.fx.call("observe_hand",read_hand,key,_trace)

func _rp_finish(id: String, key: int) -> void:
	var cast: Dictionary=_rp_casts.get(key,{})
	if cast.is_empty() or cast.id!=id:
		return
	_rp_casts.erase(key)
	if is_instance_valid(cast.fx) and not cast.fx.is_queued_for_deletion():
		cast.fx.call("finish")
	if cast.epoch==_sound_generation and (not cast.attack or not cast.main.is_empty()):
		get_tree().create_timer(.1).timeout.connect(_rp_tail.bind(cast.serial,cast.epoch,id))
	if _trace:
		print("ASTRA_RP end ",id," key=",key," steps=",cast.main.size()," hits=",cast.seen.size())

func _rp_tail(serial: int, epoch: int, id: String) -> void:
	if serial==_rp_serial and _cast_audible:
		_impact_tail(epoch,"rp_"+id+"_tail",-1.)

func _clear_stellar() -> void:
	if is_instance_valid(_fx_layer):
		for child in _fx_layer.get_children():
			if child is STELLAR_FX and not child.is_queued_for_deletion():
				child.call("abort")

func _stellar_start(card_id: String, key: int, aim: Vector2, compact: bool, now: float) -> void:
	if _instant:
		_clear_stellar()
		_stellar_casts.clear()
		return
	var kind: String = STELLAR[card_id]
	var level := _fx_tier()
	var tint := Color("b7eaff") if kind=="comet" else (Color("ccff72") if kind=="gamma" else Color("ff8c6a"))
	_clear_overlay_tracks()
	_locked_attack_cat="star"
	_locked_anim="cast" if kind=="comet" else ("attack_star" if kind=="gamma" else "card/cosmic")
	_locked_is_attack=true
	_locked_dur=1.04 if kind=="nova" else .88
	_locked_prep_end=.13 if kind=="comet" else (.17 if kind=="gamma" else .23)
	_locked_started_at=now
	_action_lock_until=now+_locked_dur
	_combo_hits_seen=0
	_play_spine(_locked_anim,false,true)
	if _cast_audible:
		_cue(kind+"_cast",2.,1.,0.)
	var node: Node2D
	if bool(_get_setting("enable_card_vfx",true)) and is_instance_valid(_fx_layer):
		for child in _fx_layer.get_children():
			if child is STELLAR_FX and not child.is_queued_for_deletion():
				child.call("retire")
		node=STELLAR_FX.new()
		_stellar_serial+=1
		node.name="AstraStellar_"+str(_stellar_serial)
		node.z_index=1
		_fx_layer.add_child(node)
		var backdrop: Control=_read_back_layer.call() if _read_back_layer.is_valid() else null
		node.call("setup",kind,aim,level,compact,backdrop)
		_pulse_rim_light(tint,.55 if not compact else .17)
		if not compact:
			_trigger_combat_halo(tint,.88 if kind=="nova" else .6,kind!="nova")
			if kind=="nova" and level>0 and bool(_get_setting("enable_cutin",true)):
				_flash_cutin("awaken",.74)
	_stellar_casts[key]={"id":card_id,"fx":node,"epoch":_sound_generation if _cast_audible else -1,"seen":{},"main":false}
	if _trace:
		print("ASTRA_STELLAR play ",card_id," key=",key," tier=",level," compact=",compact," aim=",aim)

# Use the stock projectile's own travel budget. Its animation and damage
# continue untouched. A missing, compact or expired cast keeps the stock art.
func _comet_launch(key: int, flight: float) -> bool:
	var cast: Dictionary=_stellar_casts.get(key,{})
	if cast.is_empty() or cast.id!="comet" or not is_instance_valid(cast.fx) or cast.fx.is_queued_for_deletion():
		return false
	if _trace:
		print("ASTRA_STELLAR comet launch key=",key," flight=",flight)
	return bool(cast.fx.call("launch",flight))

func _stellar_hit(id: String, key: int, pos: Vector2, foot: Vector2, victim: int, step: int, primary: bool) -> void:
	var cast: Dictionary=_stellar_casts.get(key,{})
	if cast.is_empty() or cast.id!=id or cast.seen.has(victim):
		return
	cast.seen[victim]=true
	var enabled := bool(_get_setting("enable_card_vfx",true))
	var kind: String=STELLAR[id]
	if _trace:
		print("ASTRA_STELLAR hit ",id," step=",step," primary=",primary," at=",pos," foot=",foot," key=",key," victim=",victim)
	if primary and not cast.main:
		cast.main=true
		_impact_tail(cast.epoch,kind+"_hit",1.5)
		if enabled and not bool(_get_setting("regentfx_compat",false)):
			_trigger_hitstop(.054 if kind=="nova" else .04)
			_pulse_rim_light(Color("d9fbff") if kind!="gamma" else Color("e9ffc0"),.57)
		if cast.epoch==_sound_generation:
			var rest := .25 if kind=="comet" else (.28 if kind=="gamma" else .41)
			get_tree().create_timer(rest).timeout.connect(_stellar_tail.bind(_stellar_serial,cast.epoch,kind))
	if enabled and is_instance_valid(cast.fx) and not cast.fx.is_queued_for_deletion():
		cast.fx.call("impact",pos,foot)

func _stellar_tail(serial: int, epoch: int, kind: String) -> void:
	if serial==_stellar_serial and _cast_audible:
		_impact_tail(epoch,kind+"_tail",-1.)

func _clear_zodiac() -> void:
	if is_instance_valid(_fx_layer):
		for child in _fx_layer.get_children():
			if child is ZODIAC_FX and not child.is_queued_for_deletion():
				child.call("abort")

func _start_zodiac(card_id: String,key: int,aim: Vector2,compact: bool,now: float) -> void:
	if _instant:
		_clear_zodiac()
		_zodiac_casts.clear()
		return
	var mode: String = ZODIAC[card_id]
	var tier := _fx_tier()
	var enabled := bool(_get_setting("enable_card_vfx",true))
	if _trace:
		print("ASTRA_R9 play ",card_id," tier=",tier," compact=",compact," fx=",enabled," key=",key)
	_clear_overlay_tracks()
	_locked_anim = "attack_melee"
	_locked_attack_cat = "melee"
	_locked_is_attack = true
	_locked_dur = .74
	_locked_started_at = now
	_locked_prep_end = .15
	_action_lock_until = now+.74
	_combo_hits_seen = 0
	_play_spine(_locked_anim,false,true)
	if _cast_audible:
		_cue(mode+"_cast",2.5)
	var fx: Node2D
	if enabled and is_instance_valid(_fx_layer):
		for child in _fx_layer.get_children():
			if child is ZODIAC_FX and not child.is_queued_for_deletion():
				child.call("retire")
		fx=ZODIAC_FX.new()
		_zodiac_id+=1
		fx.name="AstraZodiac_"+str(_zodiac_id)
		fx.z_index=1
		_fx_layer.add_child(fx)
		var back: Control = _read_back_layer.call() if _read_back_layer.is_valid() else null
		fx.call("setup",mode,aim,tier,compact,back)
		_pulse_rim_light(COL_GOLD if mode=="leo" else (COL_CYAN if mode=="pegasus" else COL_LAVENDER),.37)
	_zodiac_casts[key]={"fx":fx,"voice":mode,"hit":false,"returned":false,"epoch":_sound_generation if _cast_audible else -1}

func _zodiac_hit(card_id: String,key: int,p: Vector2,foot: Vector2,step: int,primary: bool) -> void:
	var cast: Dictionary = _zodiac_casts.get(key,{})
	if cast.is_empty() or cast.hit or not primary:
		return
	cast.hit=true
	if _trace:
		print("ASTRA_R9 hit ",card_id," step=",step," primary=",primary," at=",p," key=",key)
	_impact_tail(cast.epoch,cast.voice+"_hit",2.5 if cast.voice=="leo" else 1.5)
	if bool(_get_setting("enable_card_vfx",true)) and is_instance_valid(cast.fx) and not cast.fx.is_queued_for_deletion():
		cast.fx.call("impact",p,foot)
		_trigger_hitstop(.043 if cast.voice!="orion" else .052)
		_pulse_rim_light(COL_GOLD if cast.voice!="pegasus" else COL_CYAN,.44)

func _on_orion_gain(key: int,amount: int,local: bool) -> void:
	if not is_inside_tree() or _dying or _showing_finisher() or _instant or amount<=0:
		return
	var cast: Dictionary = _zodiac_casts.get(key,{})
	if cast.is_empty() or cast.voice!="orion" or not cast.hit or cast.returned:
		return
	cast.returned=true
	if _trace:
		print("ASTRA_R9 return amount=",amount," local=",local," key=",key)
	if not local:
		return
	_impact_tail(cast.epoch,"orion_return",2.5)
	if bool(_get_setting("enable_card_vfx",true)) and is_instance_valid(cast.fx) and not cast.fx.is_queued_for_deletion():
		cast.fx.call("reward",amount,local)

func _decision_echo(child_id: String,child_key: int) -> void:
	if _rp_casts.is_empty() or not is_instance_valid(_fx_layer):return
	if not bool(_get_setting("enable_card_vfx",true)):return
	var latest := -1
	var choice := {}
	for key in _rp_casts:
		var entry: Dictionary=_rp_casts[key]
		if entry.id=="decisions_decisions" and key!=child_key and int(entry.serial)>latest:
			latest=int(entry.serial)
			choice=entry
	if latest<0:return
	var index := 1+int(choice.get("echo_steps",0))
	choice["echo_steps"]=index
	var gesture := REPERTOIRE.new()
	gesture.name="AstraPassive_Decision_"+str(gesture.get_instance_id())
	gesture.z_index=1
	_fx_layer.add_child(gesture)
	gesture.call("setup","decisions_decisions",Vector2.ZERO,_fx_tier(),false,null)
	gesture.call("confirm","deferred",index)
	gesture.call("finish")
	if _trace:print("ASTRA_D echo ",child_id," index=",index," serial=",latest)

func _on_card_played_ex(card_id: String, is_attack: bool, target_offset: Vector2, strength: int = 0, instant: bool = false, minion_key: int = 0) -> void:
	if not is_inside_tree() or _dying:
		return
	if _showing_finisher():
		return
	_aimed_card_id = ""
	_aimed_card_type = ""
	_flourish_timer = randf_range(14.0, 20.0)
	var now := _v5_pose_time()
	var regentfx_compat := bool(_get_setting("regentfx_compat", false))
	var attack_cat := _classify_attack(card_id, is_attack)
	var arch_col := _card_archetype_color(card_id, "attack" if is_attack else "")
	var is_sig := SIGNATURE_CARDS.has(card_id)
	_clear_action_lock()
	_instant = instant
	if is_instance_valid(_moon) and _moon_requested():
		_moon.call("begin",card_id,strength,minion_key,instant,is_attack)
	# Some plays finish long after damage. Re-enabling sound mid-play must
	# never produce an orphan tail for a strike made while muted.
	_cast_audible = not instant and bool(_get_setting("enable_sfx", true))
	_pose = str(CUES.get(card_id, STARTERS.get(card_id,"")))
	_pose_at = now
	if card_id!="void_form" and _void_state.y>0 and is_instance_valid(_signature):
		_signature.call("veil_quiet",1.294)
	if not instant and not regentfx_compat:_decision_echo(card_id,minion_key)
	var profile := REPERTOIRE.profile(card_id)
	if not profile.is_empty():
		_rp_start(card_id,minion_key,target_offset,_fx_tier(),regentfx_compat,now,is_attack,profile)
		return
	if is_instance_valid(_fx_layer):
		for item in _fx_layer.get_children():
			if item is REPERTOIRE and str(item.name).begins_with("AstraRepertoire_") and not item.is_queued_for_deletion():
				item.call("retire")
	if STELLAR.has(card_id):
		_stellar_start(card_id,minion_key,target_offset,regentfx_compat,now)
		return
	if ZODIAC.has(card_id):
		_start_zodiac(card_id,minion_key,target_offset,regentfx_compat,now)
		return
	if COSMIC_CARDS.has(card_id):
		_play_cosmic(card_id,strength,now,regentfx_compat)
		return
	if MINIONS.has(card_id):
		_play_minion(card_id,minion_key,target_offset,now,regentfx_compat)
		return
	if STARTERS.has(card_id):
		_play_starter(card_id,target_offset,now,regentfx_compat)
		return
	if _pose != "":
		if _trace:
			print("ASTRA020 cast ", card_id, " aim=", target_offset, " power=", strength, " compat=", regentfx_compat)
		_last_note_card = card_id
		_last_note = -999
		_armed_tails.erase(card_id)
		if _cast_audible:
			var cast_db := 4.0 if _pose in ["seven", "hammer"] else 3.0
			if _pose == "blade" and strength < 20:
				cast_db = 1.0
			_cue(_pose + "_cast", cast_db)
			if _pose == "blade" and strength >= 50:
				_cue("blade_gate",3.0 if strength >= 80 else 0.0)
			if _pose == "seven" and is_instance_valid(_sfx) and bool(_get_setting("enable_sfx", true)):
				_sfx.call("begin_wind")
				if _trace:
					print("ASTRA_R2 wind started")
			if _pose == "void":
				get_tree().create_timer(0.32).timeout.connect(_void_open.bind(_sound_generation))
		if bool(_get_setting("enable_card_vfx", true)) and not instant:
			if not regentfx_compat and _pose!="void":
				_bind_firmament()
				if is_instance_valid(_sky):
					_sky.call("begin",card_id,_in_sky(Vector2.ZERO),_in_sky(target_offset),_fx_tier(),strength)
			_signature.call("begin_cast", card_id, target_offset, _fx_tier(), regentfx_compat, strength)
		if _pose in ["seven", "rain", "lunar", "void"]:
			_clear_overlay_tracks()
			_locked_anim = _idle_anim_name()
			_locked_attack_cat = attack_cat
			_locked_is_attack = is_attack
			_locked_dur = 0.98
			_locked_prep_end = 0.13
			_locked_started_at = now
			_action_lock_until = now + _locked_dur
			_combo_hits_seen = 0
			_play_spine(_locked_anim, true)
			# The transforming face takes the place of the generic portrait
			# and ring during Void Form. Leave other cards and settings alone.
			var throne_scene:=_pose=="void" and not regentfx_compat and bool(_get_setting("enable_card_vfx",true))
			if not throne_scene and not instant and CUTIN_CARDS.has(card_id) and bool(_get_setting("enable_cutin", true)):
				_flash_cutin(str(CUTIN_CARDS[card_id]), 0.83)
			if not throne_scene and not instant and bool(_get_setting("enable_card_vfx", true)):
				_pulse_rim_light(arch_col, 0.35 if _pose == "seven" else 0.42)
				_trigger_combat_halo(arch_col, 0.63, _pose != "void")
			return

	if attack_cat != "":
		var anim_name := "attack_melee"
		var dur := 0.74
		var prep_end := 0.15
		match attack_cat:
			"sovereign":
				anim_name = "attack_sovereign"; dur = 1.04; prep_end = 0.21
			"forge":
				anim_name = "attack_forge"; dur = 0.86; prep_end = 0.20
			"star":
				anim_name = "attack_star"; dur = 0.88; prep_end = 0.18
			_:
				anim_name = "attack_melee"; dur = 0.74; prep_end = 0.15
		_locked_anim = anim_name
		_locked_attack_cat = attack_cat
		_locked_is_attack = true
		_locked_dur = dur
		_locked_prep_end = prep_end
		_locked_started_at = now
		_action_lock_until = now + dur
		_combo_hits_seen = 0
		_play_spine(anim_name, false, true)
		if CUTIN_CARDS.has(card_id) and bool(_get_setting("enable_cutin", true)):
			_flash_cutin(str(CUTIN_CARDS[card_id]), 1.10)
		if bool(_get_setting("enable_card_vfx", true)):
			_pulse_rim_light(arch_col, 0.34 if _pose in ["hammer","blade"] else (0.90 if is_sig else 0.55))
			if is_sig or attack_cat == "sovereign" or attack_cat == "star":
				_trigger_combat_halo(arch_col, 0.62 if is_sig else 0.48, attack_cat != "forge")
			if _pose == "hammer":
				# Keep the bloom on the raised hand rather than washing out the white hair.
				_spawn_star_burst(Vector2(86,-174), COL_GOLD, 4, 0.41)
			elif _pose == "blade":
				_spawn_ring(Vector2(66,-180), COL_GOLD, 0.10, 0.73, 0.33)
			elif is_sig:
				_play_theme_vfx(SIGNATURE_CARDS[card_id][1], true, true, target_offset)
			else:
				_play_attack_origin_vfx(attack_cat)
		return

	if is_sig:
		var sig: Array = SIGNATURE_CARDS[card_id]
		var s_anim: String = sig[0]
		var fx_style: String = sig[1]
		_locked_anim = s_anim
		_locked_attack_cat = ""
		_locked_is_attack = false
		_locked_dur = 0.96
		_locked_prep_end = 0.0
		_locked_started_at = now
		_action_lock_until = now + 0.96
		_play_spine(s_anim, false, true)
		if CUTIN_CARDS.has(card_id) and bool(_get_setting("enable_cutin", true)):
			_flash_cutin(str(CUTIN_CARDS[card_id]), 1.10)
		if bool(_get_setting("enable_card_vfx", true)):
			_pulse_rim_light(arch_col, 1.05)
			_trigger_combat_halo(arch_col, 0.72, not VOID_IDS.has(card_id))
			_play_theme_vfx(fx_style, true, regentfx_compat, target_offset)
		return

	var theme := "star_burst"
	var anim := "cast"
	if FORGE_IDS.has(card_id):
		theme = "forge"; anim = "card/forge"
	elif SHIELD_IDS.has(card_id):
		theme = "astral_shield"; anim = "card/guard"
	elif DECREE_IDS.has(card_id):
		theme = "royal_decree"; anim = "card/decree"
	elif VOID_IDS.has(card_id):
		theme = "black_hole"; anim = "card/void"

	_locked_anim = anim
	_locked_attack_cat = ""
	_locked_is_attack = false
	_locked_dur = 0.80
	_locked_prep_end = 0.0
	_locked_started_at = now
	_action_lock_until = now + 0.80
	_play_spine(anim, false, true)
	if bool(_get_setting("enable_card_vfx", true)):
		_pulse_rim_light(arch_col, 0.72)
		_trigger_combat_halo(arch_col, 0.56, theme != "black_hole")
		_play_theme_vfx(theme, false, regentfx_compat, target_offset)

func _play_attack_origin_vfx(attack_cat: String) -> void:
	var ts := _tier_scale()
	var origin := Vector2(28, -164)
	match attack_cat:
		"forge":
			_spawn_glow(origin + Vector2(15, -18), COL_GOLD, 0.82 * ts, 0.46)
			_spawn_ring(origin, Color(1.0, 0.74, 0.32, 0.92), 0.20, 1.12 * ts, 0.46)
			_spawn_star_burst(origin + Vector2(34, -26), COL_GOLD, int(4 * ts), 0.56)
		"star":
			var hand_pos := Vector2(64, -186)
			_spawn_glow(hand_pos, COL_LAVENDER, 0.78 * ts, 0.44)
			_spawn_ring(hand_pos, COL_GOLD, 0.14, 0.92 * ts, 0.42)
			_spawn_star_burst(hand_pos, COL_SILVER, int(4 * ts), 0.48)
		_:
			var blade_pos := Vector2(56, -160)
			_spawn_ring(blade_pos, COL_LAVENDER, 0.16, 0.84 * ts, 0.34)
			_spawn_star_burst(blade_pos, COL_SILVER, int(3 * ts), 0.44)

func _on_attack_hit(card_id: String, hit_pos: Vector2, receiver_key: int, step: int = 1, primary: bool = true, strength: int = 0, instant: bool = false, foot: Vector2 = Vector2.ZERO, minion_key: int = 0) -> void:
	if not is_inside_tree() or _dying or _showing_finisher() or instant:
		return
	if is_instance_valid(_moon):_moon.call("impact",card_id,minion_key,primary)
	if not REPERTOIRE.profile(card_id).is_empty():
		_rp_hit(card_id,minion_key,hit_pos,foot,receiver_key,step,primary,strength)
		return
	if STELLAR.has(card_id):
		_stellar_hit(card_id,minion_key,hit_pos,foot,receiver_key,step,primary)
		return
	if ZODIAC.has(card_id):
		_zodiac_hit(card_id,minion_key,hit_pos,foot,step,primary)
		return
	if card_id in ["stardust","black_hole"]:
		_cosmic_hit(card_id,hit_pos,step,primary)
		return
	if MINIONS.has(card_id):
		_resolve_minion(card_id,minion_key,hit_pos,step,primary)
		return
	var cat := _classify_attack(card_id, true)
	var is_sig := SIGNATURE_CARDS.has(card_id)
	var now_ms := Time.get_ticks_msec()
	if card_id in ["strike_regent","falling_star"]:
		if _trace:
			print("ASTRA_R5 hit ",card_id," step=",step," primary=",primary," at=",hit_pos)
		if primary and _cast_audible and bool(_get_setting("enable_sfx",true)):
			if card_id == "strike_regent":
				_cue("strike_hit_b" if _cut_alt else "strike_hit",2.5)
				_cut_alt = not _cut_alt
			else:
				_cue("fall_hit",3.0)
				get_tree().create_timer(.14).timeout.connect(_impact_tail.bind(_sound_generation,"fall_tail",1.5))
		if not bool(_get_setting("enable_card_vfx",true)):
			return
		if primary:
			_trigger_hitstop(.033 if card_id=="strike_regent" else .047)
			_pulse_rim_light(COL_SILVER if card_id=="strike_regent" else COL_GOLD,.33)
		if not bool(_get_setting("regentfx_compat",false)):
			if card_id == "strike_regent":
				_guard_cut.call("hit",hit_pos,step,primary,_fx_tier())
			else:
				_fall.call("hit",hit_pos,foot,step,primary,_fx_tier())
		return
	if CUES.has(card_id):
		if _trace:
			print("ASTRA020 hit ", card_id, " ", step, " primary=", primary, " at=", hit_pos)
		if primary and _cast_audible and bool(_get_setting("enable_sfx",true)) and (card_id != _last_note_card or now_ms - _last_note >= 38 or (card_id == "seven_stars" and step == 7)):
			_last_note_card = card_id
			_last_note = now_ms
			var voice := str(CUES[card_id])
			if voice == "seven":
				var n := (step - 1) % WIND_IMPACTS.size()
				_cue(str(WIND_IMPACTS[n]), float(WIND_DB[n]) + 1.5, 1.0, 0.018)
				if step == 7:
					if is_instance_valid(_sfx):
						_sfx.call("end_wind")
					_cue("seven_tail", 4.0)
			elif voice == "hammer":
				_cue("hammer_hit", 3.5)
				get_tree().create_timer(0.12).timeout.connect(_impact_tail.bind(_sound_generation,"hammer_tail",3.0))
			elif voice == "blade":
				_cue("blade_hit", 1.5 if strength < 20 else 3.0)
				if strength >= 80:
					_cue("blade_volley", 2.0)
				if step == 1:
					get_tree().create_timer(.25).timeout.connect(_impact_tail.bind(_sound_generation,"blade_tail",0.0 if strength < 20 else 1.0))
			elif voice == "lunar":
				_cue("lunar_hit_b" if step%2 == 0 else "lunar_hit", 2.5 if step == 1 else 1.0)
				_armed_tails[card_id] = 2.0
			elif voice == "rain":
				_cue("rain_hit",3.0)
				if step == 1:
					get_tree().create_timer(.25).timeout.connect(_impact_tail.bind(_sound_generation,"rain_tail",2.0))
	if not bool(_get_setting("enable_card_vfx", true)):
		return

	# Tactile Spine-local Hit-Stop + Rim-Light impact feedback (safe even in RegentFX mode!)
	if primary:
		_trigger_hitstop(0.032 if step > 1 else (0.056 if (is_sig or cat == "sovereign") else 0.042))
		var rim := 1.05 if (is_sig or cat == "sovereign") else 0.68
		if card_id == "seven_stars" or card_id == "heirloom_hammer":
			rim = 0.50 if step == 7 or card_id == "heirloom_hammer" else 0.32
		elif CUES.has(card_id):
			rim = 0.46 if step == 1 else 0.29
		_pulse_rim_light(_card_archetype_color(card_id, "attack"), rim)

	if bool(_get_setting("regentfx_compat", false)):
		return
	if CUES.has(card_id):
		if is_instance_valid(_sky) and _sky.visible:
			_sky.call("touch",card_id,_in_sky(foot),step,primary)
			if _trace and primary:
				print("ASTRA_R2 ground ", card_id, " ", step, " ", _in_sky(foot))
		_signature.call("hit", card_id, hit_pos, step, primary, _fx_tier(), strength)
		return
	var last_ms := int(_last_hit_fx_by_target.get(receiver_key, -9999))
	if now_ms - last_ms < 36:
		return
	var frame_id := Engine.get_process_frames()
	if frame_id != _hit_fx_frame_id:
		_hit_fx_frame_id = frame_id
		_hit_fx_frame_count = 0
	if _hit_fx_frame_count >= 5:
		return
	_hit_fx_frame_count += 1
	_last_hit_fx_by_target[receiver_key] = now_ms

	match cat:
		"sovereign":
			_spawn_sovereign_wave_hit(hit_pos)
		"forge":
			_spawn_forge_hammer_hit(hit_pos, is_sig)
		"star":
			_spawn_starfall_meteor_hit(hit_pos, is_sig, card_id == "dying_star")
		_:
			_spawn_melee_lightblade_hit(hit_pos, is_sig)

func _spawn_sovereign_wave_hit(hit_pos: Vector2) -> void:
	var ts := _tier_scale()
	var start_pos := Vector2(84, -168)
	var wave_gold := _make_additive_sprite("res://astra_regent/vfx/vfx_slash.png", start_pos, COL_GOLD)
	wave_gold.rotation = -0.34
	wave_gold.scale = Vector2(0.80 * ts, 0.60 * ts)
	var wave_violet := _make_additive_sprite("res://astra_regent/vfx/vfx_slash.png", start_pos + Vector2(-14, 9), COL_LAVENDER)
	wave_violet.rotation = -0.34
	wave_violet.scale = Vector2(0.98 * ts, 0.74 * ts)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(wave_gold, "position", hit_pos, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(wave_gold, "scale", Vector2(2.35 * ts, 1.75 * ts), 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(wave_gold, "modulate:a", 0.0, 0.18).set_delay(0.11)
	tw.tween_property(wave_violet, "position", hit_pos + Vector2(16, -10), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(wave_violet, "scale", Vector2(2.55 * ts, 1.95 * ts), 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(wave_violet, "modulate:a", 0.0, 0.20).set_delay(0.12)
	tw.chain().tween_callback(func():
		if is_instance_valid(wave_gold): wave_gold.queue_free()
		if is_instance_valid(wave_violet): wave_violet.queue_free()
	)

	var seal := _make_additive_sprite("res://astra_regent/vfx/vfx_kill_seal.png", hit_pos, Color(1.0, 0.91, 0.68, 0.90))
	seal.scale = Vector2(0.16 * ts, 0.16 * ts)
	var stw := create_tween()
	stw.set_parallel(true)
	stw.tween_property(seal, "scale", Vector2(0.76 * ts, 0.76 * ts), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stw.tween_property(seal, "rotation", 1.15, 0.40)
	stw.tween_property(seal, "modulate:a", 0.0, 0.26).set_delay(0.14)
	stw.chain().tween_callback(seal.queue_free)

	_spawn_slash(hit_pos + Vector2(0, -18), COL_SILVER, 1.95 * ts, 0.42)
	_spawn_ring(hit_pos, COL_GOLD, 0.25, 2.25 * ts, 0.48)
	_spawn_star_burst(hit_pos, COL_GOLD, int(12 * ts), 0.85)

func _spawn_melee_lightblade_hit(hit_pos: Vector2, is_sig: bool) -> void:
	var ts := _tier_scale()
	var start_pos := Vector2(80, -158)
	var arc := _make_additive_sprite("res://astra_regent/vfx/vfx_slash.png", start_pos, Color(0.84, 0.74, 1.0, 0.95))
	var tilt := randf_range(-0.42, 0.36)
	arc.rotation = tilt
	arc.scale = Vector2(0.50 * ts, 0.36 * ts)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "position", hit_pos, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "scale", Vector2((1.65 if is_sig else 1.25) * ts, (1.18 if is_sig else 0.88) * ts), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "modulate:a", 0.0, 0.16).set_delay(0.08)
	tw.chain().tween_callback(arc.queue_free)

	_spawn_slash(hit_pos, COL_SILVER, (1.42 if is_sig else 1.05) * ts, -tilt + 0.35)
	_spawn_star_burst(hit_pos, COL_LAVENDER, int((8 if is_sig else 5) * ts), 0.62)

func _spawn_forge_hammer_hit(hit_pos: Vector2, is_sig: bool) -> void:
	var ts := _tier_scale()
	var amber := Color(1.0, 0.70, 0.28, 0.96)
	var drop_arc := _make_additive_sprite("res://astra_regent/vfx/vfx_slash.png", hit_pos + Vector2(-48, -140), COL_GOLD)
	drop_arc.rotation = 1.08
	drop_arc.scale = Vector2(0.75 * ts, 0.58 * ts)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(drop_arc, "position", hit_pos + Vector2(8, 12), 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(drop_arc, "scale", Vector2((1.90 if is_sig else 1.48) * ts, (1.40 if is_sig else 1.08) * ts), 0.15)
	tw.tween_property(drop_arc, "modulate:a", 0.0, 0.16).set_delay(0.09)
	tw.chain().tween_callback(drop_arc.queue_free)

	_spawn_glow(hit_pos, COL_GOLD, (1.45 if is_sig else 1.05) * ts, 0.38)
	_spawn_ring(hit_pos + Vector2(0, 22), COL_GOLD, 0.22, (2.15 if is_sig else 1.68) * ts, 0.44)
	_spawn_ring(hit_pos + Vector2(0, 22), amber, 0.16, (1.60 if is_sig else 1.25) * ts, 0.36)
	_spawn_star_burst(hit_pos, COL_GOLD, int((14 if is_sig else 9) * ts), 0.78)

func _spawn_starfall_meteor_hit(hit_pos: Vector2, is_sig: bool, is_void: bool) -> void:
	var ts := _tier_scale()
	_spawn_glow(hit_pos, COL_VOID if is_void else COL_GOLD, 0.74 * ts, 0.18)
	var count := 2 if is_sig else 1
	for i in range(count):
		var jitter := Vector2(randf_range(-28, 28), randf_range(-22, 22)) if i > 0 else Vector2.ZERO
		var dst := hit_pos + jitter
		var sky_offset := Vector2(randf_range(-195.0, -135.0), randf_range(-410.0, -330.0))
		var src := dst + sky_offset
		var dir := (dst - src).normalized()
		var ang := dir.angle()
		var delay := float(i) * 0.055
		var main_col := COL_VOID if is_void else (COL_GOLD if (i == 0) else COL_LAVENDER)

		var tail := _make_additive_sprite("res://astra_regent/vfx/vfx_slash.png", src, Color(main_col.r, main_col.g, main_col.b, 0.90))
		tail.rotation = ang
		tail.scale = Vector2((1.35 if is_sig else 1.05) * ts, 0.32 * ts)

		var star := _make_additive_sprite("res://astra_regent/vfx/vfx_star4.png", src, COL_SILVER if not is_void else COL_LAVENDER)
		star.scale = Vector2((0.46 if is_sig else 0.35) * ts, (0.46 if is_sig else 0.35) * ts)

		var travel := 0.15
		var tw := create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(tail, "position", dst - dir * 28.0, travel).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(tail, "modulate:a", 0.0, 0.11).set_delay(travel * 0.72)
		tw.tween_property(star, "position", dst, travel).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(star, "rotation", 2.4, travel)
		tw.tween_property(star, "scale", Vector2(0.12 * ts, 0.12 * ts), 0.10).set_delay(travel)
		tw.tween_property(star, "modulate:a", 0.0, 0.10).set_delay(travel)
		tw.chain().tween_callback(func():
			if is_instance_valid(tail): tail.queue_free()
			if is_instance_valid(star): star.queue_free()
			_spawn_glow(dst, main_col, (1.25 if is_sig else 0.90) * ts, 0.34)
			_spawn_ring(dst, main_col, 0.18, (1.75 if is_sig else 1.32) * ts, 0.40)
			_spawn_star_burst(dst, COL_GOLD if not is_void else COL_LAVENDER, int((9 if is_sig else 6) * ts), 0.68)
		)

# Each actor owns its cosmetic random stream, independent of combat RNG.
var _cutin_random := RandomNumberGenerator.new()
var _cutin_frames: Array[ShaderMaterial] = []

func _cutin_frame(label: String, source: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = source
	var frame := ShaderMaterial.new()
	frame.resource_name = label
	frame.shader = shader
	frame.set_shader_parameter("galaxy", _load_tex("res://astra_regent/vfx/sig_dust_galaxy.png"))
	frame.set_shader_parameter("cloud", _load_tex("res://astra_regent/vfx/rp_v2_clouds.png"))
	frame.set_shader_parameter("world", _load_tex("res://astra_regent/vfx/stellar_world.png"))
	return frame

func _prepare_cutin_frames() -> void:
	_cutin_random.randomize()
	_cutin_frames.append(_cutin_frame("nebula", """
shader_type canvas_item;
render_mode unshaded;

// Open comet train. The same five unmodified cel portraits share the shader.
uniform sampler2D galaxy : source_color, filter_linear, repeat_disable;
uniform sampler2D cloud : filter_linear, repeat_enable;
uniform sampler2D world : source_color, filter_linear, repeat_disable;
uniform sampler2D previous_face : source_color, filter_linear, repeat_disable;
uniform bool changing = false;
uniform float age = 0.0;
uniform float motion = 1.0;
uniform float reaction = 0.0;
uniform vec4 accent : source_color = vec4(0.8,0.7,1.0,1.);
varying vec4 tint;
void vertex(){tint = COLOR;}

vec2 turn(vec2 p, float a){
    return vec2(p.x*cos(a)-p.y*sin(a),p.y*cos(a)+p.x*sin(a));
}
float line(float d, float w, float aa){
    return 1.0 - smoothstep(w-aa,w+aa,abs(d));
}
vec4 over(vec4 under, vec3 rgb, float a){
    float m=clamp(a,0.,1.);
    return vec4(rgb*m,m)+under*(1.0-m);
}
vec4 gas(vec4 under, vec3 energy) {
    // Bounded screen blend for light, including when two orbits intersect.
    vec3 light=1.-exp(-energy);
    float brightness=max(light.r,max(light.g,light.b));
    return vec4(under.rgb+(1.-under.rgb)*light,under.a+(1.-under.a)*brightness);
}
float sparkle(vec2 p, float size){
    vec2 q=abs(p)/size;
    return 2.8*max(0.,1.0-smoothstep(0.23,1.05,q.x*1.32+q.y+13.*q.x*q.y)) + 0.65*exp(-4.*length(q));
}
vec4 planet(vec4 sky, vec2 d, float radius, vec3 light, float shadow, float aa) {
    vec2 q = d/radius;
    float x = length(q);
    vec3 atmosphere = mix(vec3(.39,.65,1.),light,0.74);
    vec3 sphere = vec3(q,sqrt(max(0.,1.-x*x)));
    float phase = dot(sphere,normalize(vec3(0.80,-0.57,0.18)));
    float lit = smoothstep(-.38,.72,phase);
    vec3 base = texture(world,clamp(.5+q*.46,vec2(.005),vec2(.995))).rgb;
    vec2 storm = vec2(.12,.23)+q*vec2(.067,.16)+sphere.z*vec2(.02,.08);
    vec3 clouds = texture(cloud,storm+vec2(.006*age*motion,.0)).rgb;
    float detail = smoothstep(.10,.77,clouds.x*.57+clouds.y*.43);
    vec3 water = mix(vec3(0.07,0.16,0.52),vec3(.58,.84,1.),detail);
    vec3 rock = mix(vec3(.035,.022,.142),water*0.71+base*.44,lit);
    rock += light*(.12+.68*pow(max(0.,phase),3.0));
    if(radius<10.)rock=mix(vec3(.114,.061,.202),vec3(1.,.87,.66)*(.72+.34*detail),lit);
    if(reaction==2. && radius>10.)rock=mix(vec3(.87,.29,.045),vec3(1.,.93,.62),detail*0.88+lit*.17);
    if(reaction==4. && radius>10.)rock=mix(rock*vec3(.76,.38,.71),vec3(1.,.34,.24),smoothstep(.65,.95,clouds.y));
    rock = mix(rock,vec3(0.021,0.008,0.053),shadow);
    float rim = line(length(d)-radius,0.71,aa);
    sky = gas(sky, atmosphere*0.43*exp(-abs(x-1.)*3.8));
    sky = over(sky,rock,1.-smoothstep(radius-aa,radius+aa,length(d)));
    return gas(sky,atmosphere*rim*(0.54+0.89*clamp(phase+shadow,0.,1.)));
}

// Two open sweeps in portrait space. The lower edge traces the coat and
// accelerates up toward the comet. No circular portrait mask.
float strand(float x) {
    return 54. - x*(0.20+x*(0.00285+0.000014*x));
}
float vane(float x) {
    float notch=(x+87.)/37.;
    float shoulder=(x+31.)/69.;
    return -42.0+x*(-.4+x*(.00265-.000012*x))-24.*exp(-notch*notch)-20.*exp(-shoulder*shoulder);
}
float comet_ray(vec2 d, float angle, float width, float reach) {
    vec2 z=turn(d,angle);
    float k=smoothstep(0.,reach,z.x);
    return exp(-abs(z.y)/max(.15,width*(1.-k)))*(1.-k)*smoothstep(-1.,3.,z.x);
}

void fragment(){
    vec2 p=(UV-0.5)*vec2(320.,224.);
    float aa = max(0.3,0.58*fwidth(p.x));
    float progress = smoothstep(0.0,0.86,age);
    float drift = motion*age;
    float pulse = motion*smoothstep(0.0,0.14,age)*(1.-smoothstep(0.24,0.85,age));
    float arrival = (1.-progress)*motion;
    bool keen = reaction==1.;
    bool awake = reaction==2.;
    bool abyss = reaction==3.;
    bool hurt = reaction==4.;
    float t = (abyss?-1.:1.)*(drift*0.052-arrival*0.35);
    float r = length(p);
    vec3 lilac = vec3(0.63,0.49,1.0);
    vec3 frost = vec3(0.42,0.8,1.0);
    vec3 gold = vec3(1.,0.81,0.5);
    vec3 ice = vec3(0.88,0.95,1.);
    vec3 a = accent.rgb;
    vec3 hue = mix(keen?frost:lilac, a,0.83);
    vec3 warm = awake?gold:(hurt?vec3(1.,0.44,0.26):(abyss?vec3(0.94,0.32,1.):vec3(1.,0.74,0.85)));

    // Dust filaments bend around the dark core. The broad plume follows the
    // tilt of the orbital plane and fades away before reaching the viewport.
    float tilt=0.285+0.07*arrival+0.015*sin(1.25*drift);
    vec2 q=vec2(p.x,p.y+p.x*tilt);
    vec2 flow=turn(vec2(q.x*0.72,q.y),-0.9+t*0.48-r*0.003);
    vec2 field=flow*0.0038+vec2(.43,.64);
    vec3 n=texture(cloud,field).rgb;
    vec3 w=texture(cloud,field*1.68+0.067*n.rg+vec2(t*0.07,-0.12)).rgb;
    vec2 dust_uv=turn(q*vec2(1.,1.19),t+0.36)*0.00307+0.5;
    vec2 tap=vec2(0.00086,0.0007);
    vec4 stars=.25*(texture(galaxy,dust_uv+tap)+texture(galaxy,dust_uv-tap)
                   +texture(galaxy,dust_uv+vec2(tap.x,-tap.y))+texture(galaxy,dust_uv+vec2(-tap.x,tap.y)));
    vec3 tone = keen?vec3(.30,.95,1.21):(awake?vec3(1.21,.84,.62):(abyss?vec3(.71,.19,1.17):(hurt?vec3(1.18,.37,.62):vec3(.69,.61,1.18))));
    stars.rgb *= tone;
    float dust=dot(n,vec3(0.38,0.26,0.36))*0.66+dot(w,vec3(0.29,0.44,0.27))*0.34;
    // Irregular gas silhouette. One dense head, two unequal tails. Edges use
    // the same turbulent velocity field as the character's cosmic effects.
    float x=p.x;
    float y=p.y;
    float lead=strand(x);
    float crest=vane(x);
    float spark=0.68+0.32*cos(drift*3.7);
    float slope=0.20+0.0057*x+0.000042*x*x;
    float d=(y-lead)*inversesqrt(1.+slope*slope);
    float edge=(y-crest)*.82;
    float scatter=smoothstep(.24,.77,dust);
    float filaments=dot(n-w,vec3(13.,23.,14.))+7.*sin(x*.05+drift*.35);
    float broken=filaments*(0.46+.54*smoothstep(46.,125.,abs(x)));
    float back=smoothstep(-17.,11.,edge+broken*.60);
    float bottom=1.-smoothstep(3.,31.,d+broken);
    float width=1.-smoothstep(102.,155.,abs(x)+7.*(w.g-.5));
    float envelope=width*bottom*back;
    float plume=1.-smoothstep(9.,47.,abs(d+6.+broken*.53));
    float cover=clamp(envelope+plume*.44,0.,1.);
    vec3 spectral=mix(vec3(.18,.32,1.),hue,smoothstep(.23,.82,n.r+.19*w.g));
    spectral=mix(spectral,warm,.66*smoothstep(.57,.93,w.r));
    vec4 layer=vec4(0.);
    layer=over(layer,vec3(.035,.018,.12),cover*(.52+.37*scatter));
    layer=gas(layer,cover*(spectral*scatter*scatter*.73+stars.rgb*stars.a*1.48));
    // Small dark gap behind the bangs; the clouds remain brighter toward the tips.
    float quiet=1.-smoothstep(29.,79.,length(vec2(x,(y+10.)*.87)));
    layer=over(layer,vec3(.041,.032,.125),quiet*.78*envelope);
    float cut=smoothstep(4.,37.,abs(x));
    float topglow=exp(-abs(edge+.45*broken)*.093);
    layer=gas(layer,hue*(.31+.17*pulse)*topglow*cut*width);
    float split=1.-smoothstep(-123.,-35.,x);
    float tuft=sin(.052*x+1.2)*5.+.03*broken;
    // Fragments of the upper trajectory disappear into the nebula.
    float ink=line(edge,0.65,aa)*width*(.84+.1*spark);
    ink+=line(edge+4.+tuft,.45,aa)*split*width*.87;
    ink+=line(edge-8.-tuft,.43,aa)*width*smoothstep(41.,94.,x);
    layer=gas(layer,mix(ice,hue,.45)*ink*cut);
    // One extended and two shorter tapered forks break the silhouette.
    vec2 spurs=p-vec2(54.,-27.);
    float jet=comet_ray(spurs,.53,2.6,117.)+.60*comet_ray(spurs-vec2(12.,6.),.39,1.15,96.);
    jet+=.51*comet_ray(spurs-vec2(39.,1.),.23,1.5,62.);
    jet+=.34*comet_ray(-p-vec2(72.,-24.),.57,2.2,102.);
    layer=gas(layer,hue*jet*(.9+.83*scatter));
    vec2 moon=vec2(96.+3.*sin(drift)-16.*arrival,-46.+6.*cos(drift*.6)+11.*arrival);
    layer=planet(layer,p-moon,8.4,awake?gold:hue,abyss?.56:.18,aa);
    layer=gas(layer,ice*sparkle(p-vec2(-84.,-14.),6.4+2.6*spark));
    layer=gas(layer,hue*sparkle(p-vec2(118.,-36.),5.0));
    layer=gas(layer,ice*sparkle(p-vec2(-119.,28.),4.2));
    layer=gas(layer,warm*sparkle(p-vec2(75.,-64.),6.0));
    layer=gas(layer,lilac*sparkle(p-vec2(41.,67.),6.));
    layer=gas(layer,ice*sparkle(p-vec2(131.,-82.),9.+2.*spark));

    // Keep the original cel and its two horns. Only the shoulders go behind
    // the trail. Four texture taps suppress shimmer on the older flat sprites.
    vec2 uv=(p+vec2(2.,9.))/vec2(154.,148.07692)+0.5;
    vec2 h=max(vec2(0.),fwidth(uv)-TEXTURE_PIXEL_SIZE*0.7)*0.29;
    vec4 face=0.25*(texture(TEXTURE,uv+h)+texture(TEXTURE,uv-h)
                 +texture(TEXTURE,uv+vec2(h.x,-h.y))+texture(TEXTURE,uv+vec2(-h.x,h.y)));
    if(changing && age < 0.1){
        face=mix(texture(previous_face,uv),face,smoothstep(0.,0.1,age));
    }
    // Taper the last few locks into the trail and anchor the straight crop
    // of the original bust to the open lower sweep.
    float veil=clamp(0.54*w.r+0.46*n.b,0.,1.);
    float aperture=(1.-smoothstep(-12.,3.,d+(veil-.5)*7.))*(1.-smoothstep(65.,75.,abs(x))*smoothstep(12.,56.,y));
    float inside=step(0.,uv.x)*step(0.,uv.y)*step(uv.x,1.)*step(uv.y,1.);
    layer=over(layer,face.rgb,face.a*inside*aperture);
    float glints=.5+.5*cos(.042*x+4.*t);
    float tip=1.-smoothstep(100.,154.,abs(x));
    float wave=8.+.102*x+6.*sin(x*.038+drift*.6);
    float arc=line(d,0.83,aa)*1.44+line(d+2.4,.40,aa)*.60;
    float seam=line(d-4.,.47,aa)*.75+line(d-wave,.53,aa)*.7*glints;
    float tail=line(d+7.0+.084*x,.43,aa)*smoothstep(51.,98.,abs(x));
    float haze=exp(-abs(d)*.26)*(.31+.46*glints+.25*scatter);
    vec3 metal=mix(hue,awake?gold:ice,.76);
    float gauze=smoothstep(-17.,-2.,d)*(1.-smoothstep(2.,17.,d))*smoothstep(.16,.92,veil);
    layer=gas(layer,(hue*.46+stars.rgb*stars.a)*gauze*tip);
    layer=over(layer,vec3(.08,.044,.17),line(d,2.2,aa)*tip*.39);
    layer=gas(layer,(metal*arc*(.62+.38*smoothstep(22.,64.,abs(x)))+hue*haze+warm*seam+ice*tail)*tip);
    // A second strand pulls away from the primary at lower left.
    float breakaway=d-(15.+8.*sin(.029*x+.3)+1.2*sin(.067*x+.5*drift));
    float south=(1.-smoothstep(-38.,12.,x))*smoothstep(-155.,-84.,x);
    layer=gas(layer,south*(spectral*exp(-abs(breakaway)*.23)*.57+ice*line(breakaway,.5,aa)*.54));
    float sx=-89.-13.*arrival+6.*sin(drift*1.3);
    vec2 globe=vec2(sx,strand(sx)+1.6);
    vec2 local=p-globe;
    if(abyss){
        // Lensed back of the small accretion disk. Keep its silhouette local.
        vec2 lens=turn(local,0.23);
        float lens_r=length(lens);
        float halo=line(lens_r-16.0,1.18,aa);
        float limb_arc=exp(-abs(lens_r-17.)*.36)*(.7-.45*lens.y/17.);
        layer=gas(layer,vec3(.82,.31,1.)*max(0.,limb_arc)+ice*halo);
        layer=planet(layer,local,13.6,hue,1.,aa);
        float curve=lens.y-1.8-2.3*exp(-.009*lens.x*lens.x);
        float stream=exp(-abs(curve)*.71)*(1.-smoothstep(17.,30.,abs(lens.x)));
        layer=gas(layer,vec3(1.65,.88,2.6)*stream);
    }else{
        layer=planet(layer,local,16.,hue,0.,aa);
    }
    if(awake || hurt){
        float orbit=line(length(local)-17.5,0.78,aa);
        layer=gas(layer,warm*(orbit+exp(-abs(length(local)-17.)*.24)*.51));
    }
    // From a gold solar flare to a violet eclipse or a single red ripple.
    vec2 marker=p-vec2(63.,-29.);
    if(awake){
        float ray=exp(-abs(marker.x)*0.037-abs(marker.y)*0.91);
        layer=gas(layer,gold*(ray*pulse+.53*exp(-length(marker)*0.084)));
        layer=gas(layer,ice*sparkle(marker,14.+pulse*10.));
    }else if(keen){
        vec2 streak=turn(p-vec2(61.0+49.*arrival,-40.0-30.*arrival),0.55);
        float tail=exp(-abs(streak.y)*1.15-abs(streak.x)*.029)*smoothstep(-.8,3.,streak.x);
        float echo=exp(-abs(streak.y-8.)*1.5-abs(streak.x-19.)*.039)*smoothstep(16.,19.,streak.x);
        layer=gas(layer,frost*(sparkle(streak,9.0)+2.6*(tail+.55*echo)*pulse));
    }else if(hurt){
        float crack=line(d-9.-17.*progress+broken*.23,1.15,aa);
        layer=gas(layer,a*pulse*crack*(0.27+0.67*w.r)*tip);
    }
    float bead_x=mix(-56.,83.,1.-arrival)+8.*sin(1.7*drift);
    vec2 bead=p-vec2(bead_x,strand(bead_x));
    layer=gas(layer,a*(0.5+0.34*pulse)*exp(-length(bead)*0.151));
    layer=gas(layer,ice*sparkle(bead,9.0+6.*pulse));
    layer=gas(layer,ice*sparkle(local-vec2(11.,-11.),5.4+spark*2.5));
    // The outer edge of the gas has no rectangular seam.
    float fade=1.-smoothstep(.89,1.,max(abs(p.x)/160.,abs(p.y)/112.));
    COLOR=vec4(layer.rgb/max(layer.a,0.0001),layer.a*fade)*tint;
}
"""))
	_cutin_frames.append(_cutin_frame("spiral", """
shader_type canvas_item;
render_mode unshaded;

// Two projected spiral arms. The portraits, timings and anchor match the comet study.
uniform sampler2D galaxy : source_color, filter_linear, repeat_disable;
uniform sampler2D cloud : filter_linear, repeat_enable;
uniform sampler2D world : source_color, filter_linear, repeat_disable;
uniform sampler2D previous_face : source_color, filter_linear, repeat_disable;
uniform bool changing = false;
uniform float age = 0.0;
uniform float motion = 1.0;
uniform float reaction = 0.0;
uniform vec4 accent : source_color = vec4(0.8,0.7,1.0,1.);
varying vec4 tint;
void vertex(){tint = COLOR;}

vec2 turn(vec2 p, float a){
    return vec2(p.x*cos(a)-p.y*sin(a),p.y*cos(a)+p.x*sin(a));
}
float line(float d, float w, float aa){
    return 1.0 - smoothstep(w-aa,w+aa,abs(d));
}
vec4 over(vec4 under, vec3 rgb, float a){
    float m=clamp(a,0.,1.);
    return vec4(rgb*m,m)+under*(1.0-m);
}
vec4 gas(vec4 under, vec3 energy) {
    // Bounded screen blend for light, including when two orbits intersect.
    vec3 light=1.-exp(-energy);
    float brightness=max(light.r,max(light.g,light.b));
    return vec4(under.rgb+(1.-under.rgb)*light,under.a+(1.-under.a)*brightness);
}
float sparkle(vec2 p, float size){
    vec2 q=abs(p)/size;
    return 2.8*max(0.,1.0-smoothstep(0.23,1.05,q.x*1.32+q.y+13.*q.x*q.y)) + 0.65*exp(-4.*length(q));
}
vec4 planet(vec4 sky, vec2 d, float radius, vec3 light, float shadow, float aa) {
    vec2 q = d/radius;
    float x = length(q);
    vec3 atmosphere = mix(vec3(.39,.65,1.),light,0.74);
    vec3 sphere = vec3(q,sqrt(max(0.,1.-x*x)));
    float phase = dot(sphere,normalize(vec3(0.80,-0.57,0.18)));
    float lit = smoothstep(-.38,.72,phase);
    vec3 base = texture(world,clamp(.5+q*.46,vec2(.005),vec2(.995))).rgb;
    vec2 storm = vec2(.12,.23)+q*vec2(.067,.16)+sphere.z*vec2(.02,.08);
    vec3 clouds = texture(cloud,storm+vec2(.006*age*motion,.0)).rgb;
    float detail = smoothstep(.10,.77,clouds.x*.57+clouds.y*.43);
    vec3 water = mix(vec3(0.07,0.16,0.52),vec3(.58,.84,1.),detail);
    vec3 rock = mix(vec3(.035,.022,.142),water*0.71+base*.44,lit);
    rock += light*(.12+.68*pow(max(0.,phase),3.0));
    if(radius<10.)rock=mix(vec3(.114,.061,.202),vec3(1.,.87,.66)*(.72+.34*detail),lit);
    if(reaction==2. && radius>10.)rock=mix(vec3(.87,.29,.045),vec3(1.,.93,.62),detail*0.88+lit*.17);
    if(reaction==4. && radius>10.)rock=mix(rock*vec3(.76,.38,.71),vec3(1.,.34,.24),smoothstep(.65,.95,clouds.y));
    rock = mix(rock,vec3(0.021,0.008,0.053),shadow);
    float rim = line(length(d)-radius,0.71,aa);
    sky = gas(sky, atmosphere*0.43*exp(-abs(x-1.)*3.8));
    sky = over(sky,rock,1.-smoothstep(radius-aa,radius+aa,length(d)));
    return gas(sky,atmosphere*rim*(0.54+0.89*clamp(phase+shadow,0.,1.)));
}

vec2 track(float radius,float advance,float shift){
    float angle=1.5707963-(radius-61.)*.072-advance+shift;
    return turn(vec2(cos(angle)/.865,sin(angle))*radius,-.16);
}

void fragment(){
    vec2 p=(UV-0.5)*vec2(320.,224.);
    float aa = max(0.3,0.58*fwidth(p.x));
    float progress = smoothstep(0.0,0.86,age);
    float drift = motion*age;
    float pulse = motion*smoothstep(0.0,0.14,age)*(1.-smoothstep(0.24,0.85,age));
    float arrival = (1.-progress)*motion;
    bool keen = reaction==1.;
    bool awake = reaction==2.;
    bool abyss = reaction==3.;
    bool hurt = reaction==4.;
    float t = (abyss?-1.:1.)*(drift*0.052-arrival*0.35);
    vec3 lilac = vec3(0.63,0.49,1.0);
    vec3 frost = vec3(0.42,0.8,1.0);
    vec3 gold = vec3(1.,0.81,0.5);
    vec3 ice = vec3(0.88,0.95,1.);
    vec3 a = accent.rgb;
    vec3 hue = mix(keen?frost:lilac, a,0.83);
    vec3 warm = awake?gold:(hurt?vec3(1.,0.44,0.26):(abyss?vec3(0.94,0.32,1.):vec3(1.,0.74,0.85)));

    // The winding angle and cloud advection are independent. Keep stars on
    // the streamlines without revolving the portrait or its lighting.
    vec2 uvw=turn(p-vec2(0.,0.5),.16);
    uvw.x*=.865;
    float rad=length(uvw);
    float angle=atan(uvw.y,uvw.x+.0001);
    float advance=(abyss?-1.:1.)*(.15*drift-.6*arrival);
    float winding=angle-1.5707963+(rad-61.)*.072+advance;
    vec2 flow=turn(uvw,rad*.036+advance*.64);
    vec2 field=flow*.0046+vec2(.43,.64);
    vec3 n=texture(cloud,field).rgb;
    vec3 w=texture(cloud,field*1.81+.056*n.rg+vec2(t*.09,-.12)).rgb;
    float dust=dot(n,vec3(.36,.28,.36))*.55+dot(w,vec3(.5,.34,.16))*.45;
    float knot=smoothstep(.28,.76,dust);
    // Trace two open arms, each with a diffuse outer plume, a narrow edge
    // and a fragmented counterstream. Local dust warps only their edges.
    float dist=sin(winding)*13.9;
    float ripples=dot(w-n,vec3(2.35,3.2,1.55));
    float density=exp(-abs(dist+.66*ripples)*.20);
    float core=exp(-abs(dist+.32*ripples)*.65);
    float wake=pow(max(0.,1.-abs(sin(winding+.45+ripples*.045))),3.);
    float outer=1.-smoothstep(84.,111.,rad+4.*ripples);
    float spread=outer*(.53+.47*knot);
    vec2 dust_uv=turn(uvw,.62+advance*.77)*.00411+.5;
    vec2 tap=vec2(.00081,.00072);
    vec4 stars=.25*(texture(galaxy,dust_uv+tap)+texture(galaxy,dust_uv-tap)
                   +texture(galaxy,dust_uv+vec2(tap.x,-tap.y))+texture(galaxy,dust_uv+vec2(-tap.x,tap.y)));
    vec3 tone=keen?vec3(.33,1.,1.12):(awake?vec3(1.26,.89,.7):(abyss?vec3(.7,.21,1.13):(hurt?vec3(1.32,.39,.65):vec3(.72,.77,1.23))));
    stars.rgb*=tone;
    vec3 sky=mix(vec3(.16,.25,.93),hue,smoothstep(.24,.7,.31*n.b+.69*w.r));
    sky=mix(sky,warm,.59*smoothstep(.46,.84,n.g));
    vec3 nebula=sky*spread*(.21*knot+.84*density+.32*wake+.26*core);
    nebula+=stars.rgb*stars.a*(.56+.62*outer);
    vec4 layer=over(vec4(0.),vec3(.027,.013,.117),outer*(.72+.28*density));
    layer=gas(layer,nebula);
    // A broken luminous spine draws the eye around the arm, without a rim.
    float seam=line(dist,.53,aa+.12)*smoothstep(.25,.78,n.r);
    float thin=line(sin(winding-.23)*13.9,.36,aa+.12)*smoothstep(.38,.93,w.g);
    layer=gas(layer,(mix(hue,ice,.66)*seam+warm*thin)*outer*.84);
    layer=gas(layer,hue*exp(-abs(rad-54.)*.103)*(.28+.16*pulse));
    float spark=.68+.32*cos(drift*3.7);
    vec2 moon=track(93.,advance,0.);
    layer=planet(layer,p-moon,8.4,awake?gold:hue,abyss?.54:.18,aa);
    layer=gas(layer,ice*sparkle(p-track(75.,advance,3.14159),8.6+1.8*spark));
    layer=gas(layer,ice*sparkle(p-track(89.,advance,3.14159),5.));
    layer=gas(layer,warm*sparkle(p-track(100.,advance,3.14159),8.6));
    layer=gas(layer,hue*sparkle(p-track(84.,advance,0.),6.7));
    layer=gas(layer,ice*sparkle(p-vec2(-123.,-6.),4.));
    layer=gas(layer,ice*sparkle(p-vec2(118.,-24.),6.2));
    layer=gas(layer,hue*sparkle(p-vec2(-95.,-52.),8.8));
    // Keep the original cel and its two horns. Only the shoulders go behind
    // the trail. Four texture taps suppress shimmer on the older flat sprites.
    vec2 uv=(p+vec2(2.,9.))/vec2(154.,148.07692)+0.5;
    vec2 h=max(vec2(0.),fwidth(uv)-TEXTURE_PIXEL_SIZE*0.7)*0.29;
    vec4 face=0.25*(texture(TEXTURE,uv+h)+texture(TEXTURE,uv-h)
                 +texture(TEXTURE,uv+vec2(h.x,-h.y))+texture(TEXTURE,uv+vec2(-h.x,h.y)));
    if(changing && age < 0.1){
        face=mix(texture(previous_face,uv),face,smoothstep(0.,0.1,age));
    }
    float front=smoothstep(8.,37.,p.y);
    float aperture=1.-smoothstep(49.,64.,rad+1.45*ripples)*front;
    float inside=step(0.,uv.x)*step(0.,uv.y)*step(uv.x,1.)*step(uv.y,1.);
    layer=over(layer,face.rgb,face.a*inside*aperture);
    float lower=front*smoothstep(40.,62.,rad);
    float scoop=sin(angle-.5+advance*.65)*6.;
    float foam=exp(-abs(rad-59.+scoop+ripples*.76)*.29);
    layer=gas(layer,lower*(hue*(.12+.77*knot)*foam+ice*seam*outer+stars.rgb*stars.a*.62));
    float body_phase=2.45+arrival*.24+.12*sin(drift*.78);
    vec2 globe=vec2(100.*cos(body_phase),81.*sin(body_phase));
    vec2 local=p-globe;
    if(abyss){
        // Lensed back of the small accretion disk. Keep its silhouette local.
        vec2 lens=turn(local,0.23);
        float lens_r=length(lens);
        float halo=line(lens_r-16.0,1.18,aa);
        float limb_arc=exp(-abs(lens_r-17.)*.36)*(.7-.45*lens.y/17.);
        layer=gas(layer,vec3(.82,.31,1.)*max(0.,limb_arc)+ice*halo);
        layer=planet(layer,local,13.6,hue,1.,aa);
        float curve=lens.y-1.8-2.3*exp(-.009*lens.x*lens.x);
        float stream=exp(-abs(curve)*.71)*(1.-smoothstep(17.,30.,abs(lens.x)));
        layer=gas(layer,vec3(1.65,.88,2.6)*stream);
    }else{
        layer=planet(layer,local,16.,hue,0.,aa);
    }
    if(awake || hurt){
        float orbit=line(length(local)-17.5,0.78,aa);
        layer=gas(layer,warm*(orbit+exp(-abs(length(local)-17.)*.24)*.51));
    }
    // From a gold solar flare to a violet eclipse or a single red ripple.
    vec2 marker=p-vec2(63.,-29.);
    if(awake){
        float ray=exp(-abs(marker.x)*0.037-abs(marker.y)*0.91);
        layer=gas(layer,gold*(ray*pulse+.53*exp(-length(marker)*0.084)));
        layer=gas(layer,ice*sparkle(marker,14.+pulse*10.));
    }else if(keen){
        vec2 streak=turn(p-vec2(61.0+49.*arrival,-40.0-30.*arrival),0.55);
        float tail=exp(-abs(streak.y)*1.15-abs(streak.x)*.029)*smoothstep(-.8,3.,streak.x);
        float echo=exp(-abs(streak.y-8.)*1.5-abs(streak.x-19.)*.039)*smoothstep(16.,19.,streak.x);
        layer=gas(layer,frost*(sparkle(streak,9.0)+2.6*(tail+.55*echo)*pulse));
    }else if(hurt){
        float flare=exp(-abs(dist-.42*ripples)*.45)*smoothstep(60.,82.,rad);
        layer=gas(layer,a*pulse*flare*outer*1.52);
    }
    vec2 bead=p-track(71.+9.*arrival,advance,0.0);
    layer=gas(layer,a*(0.5+0.34*pulse)*exp(-length(bead)*0.151));
    layer=gas(layer,ice*sparkle(bead,9.0+6.*pulse));
    layer=gas(layer,ice*sparkle(local-vec2(11.,-11.),5.4+spark*2.5));
    // The outer edge of the gas has no rectangular seam.
    float fade=1.-smoothstep(.89,1.,max(abs(p.x)/160.,abs(p.y)/112.));
    COLOR=vec4(layer.rgb/max(layer.a,0.0001),layer.a*fade)*tint;
}
"""))
	_cutin_material = _cutin_frames[0]
	_cutin_tex.material = _cutin_material

func _choose_cutin_frame() -> void:
	# One independent choice per accepted appearance. A repeat is allowed.
	_cutin_material = _cutin_frames[_cutin_random.randi_range(0, 1)]
	_cutin_tex.material = _cutin_material

func _setup_cutin() -> void:
	_cutin_holder = Node2D.new()
	_cutin_holder.name = "AstraHeadCutin"
	# Native orbiting props can cross this position at any time.
	_cutin_holder.z_index = 2
	_cutin_holder.position = CUTIN_CENTRE
	_cutin_holder.visible = false
	_cutin_holder.modulate.a = 0.0
	get_parent().call_deferred("add_child", _cutin_holder)
	_cutin_tex = TextureRect.new()
	_cutin_tex.name = "AstraOrbit"
	_cutin_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cutin_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_cutin_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cutin_tex.position = -CUTIN_SIZE * 0.5
	_cutin_tex.size = CUTIN_SIZE
	_prepare_cutin_frames()

	_cutin_holder.add_child(_cutin_tex)

func _cutin_over_actor() -> bool:
	var actor := get_parent() as Node2D
	if actor == null:
		return false
	var hit := get_viewport().gui_get_hovered_control()
	if _party_size > 1:
		if _in_card_play.is_valid() and bool(_in_card_play.call()):
			return false
		var box := actor.get_node_or_null("../Hitbox")
		return hit != null and box != null and (hit == box or box.is_ancestor_of(hit))
	if hit != null and hit == actor.get_node_or_null("../Hitbox"):
		return true
	return Rect2(Vector2(-108, -328), Vector2(216, 328)).has_point(actor.get_local_mouse_position())

func _cutin_target() -> Vector2:
	if _party_size > 1:
		return _party_portrait()
	# Hovering the Regent opens the game's power descriptions on her right.
	# Stay on that side for cards. For her own hitbox, prefer the free left side.
	if _hovered_card_id == "" and _cutin_over_actor():
		var left := Vector2(-260.0, CUTIN_CENTRE.y)
		var to_screen := (get_parent() as Node2D).get_global_transform_with_canvas()
		if (to_screen * (left - Vector2(CUTIN_SIZE.x * 0.5, 0.0))).x > 12.0:
			return left
	return CUTIN_CENTRE

func _show_hover_cutin(exp_name: String) -> void:
	if _cutin_mode != "flash":
		_open_cutin(exp_name, -1.0)

func _flash_cutin(exp_name: String, hold_sec: float = 1.15) -> void:
	_open_cutin(exp_name, maxf(hold_sec, float(CUTIN_MIN.get(exp_name, 0.9))))

func _open_cutin(exp_name: String, hold: float) -> void:
	if not is_instance_valid(_cutin_holder) or not bool(_get_setting("enable_cutin", true)):
		return
	var tex := _load_tex("res://astra_regent/cutin/exp_" + exp_name + ".png")
	if tex == null:
		return
	var flash := hold > 0.0
	if _party_size > 1 and not _party_focus(flash):
		return
	_choose_cutin_frame()
	var target := _cutin_target()
	var resume := _cutin_holder.visible and _cutin_holder.modulate.a > 0.01 and target == _cutin_anchor
	_cutin_anchor = target
	_cutin_motion = [0.0, 0.82, 1.0][_fx_tier()] if bool(_get_setting("enable_card_vfx", true)) else 0.0
	_cutin_start_alpha = _cutin_holder.modulate.a if resume else 0.0
	_cutin_from = _cutin_holder.position if resume else _cutin_anchor + Vector2(-14.0 * signf(_cutin_anchor.x), 4.0) * _cutin_motion
	_cutin_mode = "flash" if flash else "hover"
	_cutin_shown_exp = exp_name
	_cutin_age = 0.0
	_cutin_in = 0.10 if resume else 0.16
	_cutin_hold = hold
	_cutin_fade = 0.0
	_cutin_material.set_shader_parameter("previous_face", _cutin_tex.texture if resume else tex)
	_cutin_material.set_shader_parameter("changing", resume and tex != _cutin_tex.texture)
	_cutin_material.set_shader_parameter("accent", CUTIN_ACCENT.get(exp_name, COL_GOLD))
	_cutin_material.set_shader_parameter("motion", _cutin_motion * (1.0 if flash else 0.55))
	_cutin_material.set_shader_parameter("reaction", float(CUTIN_REACTION.get(exp_name, 0)))
	_cutin_material.set_shader_parameter("age", 0.0)
	_cutin_tex.texture = tex
	_cutin_holder.position = _cutin_from
	_cutin_holder.modulate.a = _cutin_start_alpha
	_cutin_holder.visible = true

# One scene-time clock. Superseding a reaction replaces its state; no timer or
# previous tween can hide a newer portrait. No work after the exit is complete.
func _tick_cutin(delta: float) -> void:
	if _cutin_mode == "":
		return
	_cutin_age += delta
	if _cutin_age - delta < 1.0 or _cutin_motion > 0.0:
		_cutin_material.set_shader_parameter("age", _cutin_age)
	if _cutin_mode == "flash" and _cutin_age >= _cutin_in + _cutin_hold:
		var over := _cutin_age - _cutin_in - _cutin_hold
		_hide_cutin(false)
		delta = over
	if _cutin_mode == "exit":
		_cutin_fade += delta
		var f := clampf(_cutin_fade / CUTIN_OUT, 0.0, 1.0)
		_cutin_holder.modulate.a = _cutin_start_alpha * (1.0 - smoothstep(0.0, 1.0, f))
		_cutin_holder.position = _cutin_from + Vector2(-8.0 * signf(_cutin_anchor.x), 3.0) * f * f * _cutin_motion
		if f >= 1.0:
			_hide_cutin(true)
	elif _cutin_age - delta <= _cutin_in:
		var t := clampf(_cutin_age / _cutin_in, 0.0, 1.0)
		_cutin_holder.modulate.a = lerpf(_cutin_start_alpha, 1.0, smoothstep(0.0, 1.0, t))
		_cutin_holder.position = _cutin_from.lerp(_cutin_anchor, 1.0 - pow(1.0 - t, 3.0))

func _hide_cutin(instant: bool) -> void:
	if not is_instance_valid(_cutin_holder):
		return
	_cutin_shown_exp = ""
	if instant:
		_cutin_mode = ""
		_cutin_holder.visible = false
		_cutin_holder.modulate.a = 0.0
	elif _cutin_holder.visible and _cutin_mode != "exit":
		_cutin_mode = "exit"
		_cutin_fade = 0.0
		_cutin_start_alpha = _cutin_holder.modulate.a
		_cutin_from = _cutin_holder.position

func _play_theme_vfx(style: String, is_signature: bool, yield_enemy_side: bool, enemy_offset: Vector2) -> void:
	var ts := _tier_scale()
	var origin := Vector2(18, -158)

	match style:
		"sovereign_slash", "sovereign_mega":
			_spawn_ring(origin, COL_GOLD, 0.22, 1.12 * ts, 0.45)
			_spawn_slash(origin + Vector2(92, -16), COL_SILVER, 1.05 * ts, -0.22)
			if not yield_enemy_side:
				_spawn_slash(enemy_offset, COL_LAVENDER, (1.85 if is_signature else 1.25) * ts, 0.35)
				if is_signature:
					_spawn_slash(enemy_offset + Vector2(0, -35), COL_GOLD, 2.05 * ts, -0.45)
					_spawn_star_burst(enemy_offset, COL_GOLD, int(5 * ts), 0.55)
		"forge", "forge_mega":
			_spawn_ring(origin, COL_GOLD, 0.20, (1.58 if is_signature else 1.15) * ts, 0.62)
			_spawn_star_burst(origin + Vector2(30, -38), COL_GOLD, int((5 if is_signature else 3) * ts), 0.50)
			_spawn_glow(origin, COL_GOLD, (1.05 if is_signature else 0.72) * ts, 0.52)
		"astral_shield":
			_spawn_ring(origin, COL_CYAN, 0.34, 1.48 * ts, 0.62)
			_spawn_ring(origin, COL_SILVER, 0.45, 1.20 * ts, 0.50)
			_spawn_star_burst(origin, COL_SILVER, int(8 * ts), 0.85)
		"royal_decree", "pillar":
			_spawn_glow(origin + Vector2(0, -45), COL_GOLD, 1.22 * ts, 0.72)
			_spawn_ring(origin, COL_GOLD, 0.30, 1.72 * ts, 0.76)
			_spawn_feather_shower(origin + Vector2(0, -95), int(10 * ts))
		"black_hole", "void_form":
			_spawn_ring(origin, COL_VOID, 1.48 * ts, 0.22, 0.68)
			if not yield_enemy_side:
				_spawn_vortex(enemy_offset if style == "black_hole" else origin, 1.55 * ts, 1.12)
				_spawn_star_burst(enemy_offset if style == "black_hole" else origin, COL_LAVENDER, int(14 * ts), 0.88)
		"meteor_shower":
			for i in range(3):
				_spawn_slash(origin + Vector2(26 * i, -18 * i), COL_SILVER, (0.55 + i * 0.16) * ts, 0.85)
		"seven_stars":
			for i in range(7):
				var star_pos := origin + Vector2.from_angle(TAU * i / 7.0) * 38.0
				_spawn_glow(star_pos, COL_GOLD, 0.32 * ts, 0.46)
			if not yield_enemy_side:
				_spawn_star_burst(enemy_offset, COL_SILVER, 7)
		"big_bang":
			_spawn_glow(origin, COL_LAVENDER, 1.18 * ts, 0.68)
			_spawn_ring(origin, COL_GOLD, 0.26, 1.92 * ts, 0.82)
			if not yield_enemy_side:
				_spawn_glow(enemy_offset, COL_GOLD, 2.0 * ts, 0.9)
				_spawn_ring(enemy_offset, COL_LAVENDER, 0.25, 2.6 * ts, 0.9)
				_spawn_star_burst(enemy_offset, COL_GOLD, int(20 * ts))
				_spawn_feather_shower(enemy_offset + Vector2(0, -90), int(10 * ts))
		_:
			_spawn_ring(origin, COL_LAVENDER, 0.22, 1.12 * ts, 0.48)
			_spawn_star_burst(origin + Vector2(68, -32), COL_SILVER, int(8 * ts), 0.85)

func _make_additive_sprite(tex_path: String, pos: Vector2, tint: Color) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _load_tex(tex_path)
	sp.position = pos
	sp.modulate = tint
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	_fx_layer.add_child(sp)
	return sp

func _spawn_ring(pos: Vector2, tint: Color, s0: float, s1: float, dur: float) -> void:
	var sp := _make_additive_sprite("res://astra_regent/vfx/vfx_ring.png", pos, tint)
	sp.scale = Vector2(s0, s0 * 0.45)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "scale", Vector2(s1, s1 * 0.48), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(sp.queue_free)

func _spawn_slash(pos: Vector2, tint: Color, sc: float, rot: float) -> void:
	var sp := _make_additive_sprite("res://astra_regent/vfx/vfx_slash.png", pos, tint)
	sp.rotation = rot
	sp.scale = Vector2(sc * 0.45, sc * 0.35)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "scale", Vector2(sc * 1.25, sc * 0.95), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "position", pos + Vector2(65, -18), 0.28)
	tw.tween_property(sp, "modulate:a", 0.0, 0.34).set_delay(0.08)
	tw.chain().tween_callback(sp.queue_free)

func _spawn_glow(pos: Vector2, tint: Color, sc: float, dur: float) -> void:
	var sp := _make_additive_sprite("res://astra_regent/ui/star_flash_glow.png", pos, Color(tint.r, tint.g, tint.b, 0.85))
	sp.scale = Vector2(sc * 0.25, sc * 0.25)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "scale", Vector2(sc, sc), dur * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "modulate:a", 0.0, dur).set_delay(dur * 0.2)
	tw.chain().tween_callback(sp.queue_free)

func _spawn_vortex(pos: Vector2, sc: float, dur: float) -> void:
	var sp := Sprite2D.new()
	sp.texture = _load_tex("res://astra_regent/vfx/vfx_blackhole.png")
	sp.position = pos
	sp.scale = Vector2(0.1, 0.1)
	_fx_layer.add_child(sp)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "scale", Vector2(sc, sc), dur * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "rotation", TAU * 1.4, dur)
	tw.tween_property(sp, "modulate:a", 0.0, dur * 0.45).set_delay(dur * 0.55)
	tw.chain().tween_callback(sp.queue_free)

func _spawn_star_burst(pos: Vector2, tint: Color, count: int, size_multiplier: float = 1.0) -> void:
	for i in range(maxi(1, count)):
		var sp := _make_additive_sprite("res://astra_regent/vfx/vfx_star4.png", pos, tint)
		var ang := randf_range(0.0, TAU)
		var dist := randf_range(54.0, 175.0)
		var s := randf_range(0.11, 0.30) * size_multiplier
		sp.scale = Vector2(s, s)
		var dur := randf_range(0.38, 0.72)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", pos + Vector2(cos(ang), sin(ang)) * dist, dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", randf_range(-3.0, 3.0), dur)
		tw.tween_property(sp, "modulate:a", 0.0, dur)
		tw.chain().tween_callback(sp.queue_free)

func _spawn_feather_shower(pos: Vector2, count: int) -> void:
	for i in range(maxi(1, count)):
		var sp := Sprite2D.new()
		sp.texture = _load_tex("res://astra_regent/vfx/vfx_feather.png")
		sp.position = pos + Vector2(randf_range(-100, 100), randf_range(-52, 22))
		var s := randf_range(0.24, 0.46)
		sp.scale = Vector2(s, s)
		sp.rotation = randf_range(-0.8, 0.8)
		_fx_layer.add_child(sp)
		var dur := randf_range(0.85, 1.45)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", sp.position + Vector2(randf_range(-72, 95), randf_range(75, 165)), dur).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation", sp.rotation + randf_range(-2.2, 2.2), dur)
		tw.tween_property(sp, "modulate:a", 0.0, dur * 0.45).set_delay(dur * 0.55)
		tw.chain().tween_callback(sp.queue_free)

func _showing_finisher() -> bool:
	return is_instance_valid(_finisher) and _finisher.visible

var _finisher_revealing_room := false

func _resume_actor_before_reveal(show: CanvasLayer) -> void:
	if not is_inside_tree() or is_queued_for_deletion() or show != _finisher:return
	_finisher_revealing_room = true
	# Reapply only the selected rig. Input, music and FX remain with the show.
	_moon_step(0.0)

func _play_kill_show(show: CanvasLayer, show_info: Dictionary) -> void:
	if not is_inside_tree() or not bool(_get_setting("enable_kill_show", true)):
		show.queue_free()
		return
	_finisher = show
	_finisher_revealing_room = false
	show.connect(&"uncovering_room",_resume_actor_before_reveal.bind(show),CONNECT_ONE_SHOT)
	_clear_action_lock()
	_reset_combat_juice()
	_hover_dwell = 0.0
	_hover_candidate_exp = ""
	_hide_cutin(true)
	if not bool(show_info.get("forecast", false)):
		_play_spine("attack_sovereign", false, true)
	show.call("start", show_info, _tier_scale())

func _tick_death_fx(delta: float) -> void:
	if _visuals == null or not is_instance_valid(_visuals):
		_reset_death_fx()
		return
	if not _model_applied or not is_inside_tree():
		_reset_death_fx()
		return
	if _moon_falling and is_instance_valid(_moon):
		_die_t+=delta
		_moon.call("moonfall_tick",delta,_die_t,_moonfall_tier())
		return
	var enable_fx := bool(_get_setting("enable_death_show", true))
	if not enable_fx:
		if _whitened:
			_visuals.modulate = Color(1.0, 1.0, 1.0, _visuals.modulate.a)
			_whitened = false
		for node in [_death_halo_back, _death_halo_front, _death_lens_back, _death_lens_copy, _death_lens]:
			if node != null and is_instance_valid(node):
				node.visible = false
		_die_t += delta
		return

	_die_t += delta
	_die_flash = maxf(0.0, _die_flash - delta * 4.5)
	var t := _die_t
	var ts := _tier_scale()
	var gain := 0.52 if _fx_tier() == 0 else (1.30 if _fx_tier() == 2 else 1.0)

	# 1. Calibrated Descending 3D Split Celestial Halo Ring (crown -332 -> floor -6)
	if t >= 0.25 and not _die_marks.has("halo"):
		_die_marks["halo"] = true
		_death_halo_on = true
		_death_halo_t = 0.0

	for mark in [["burst", 1.36], ["p1", 1.95], ["p2", 2.22], ["p3", 2.46], ["p4", 2.62], ["into", 2.72]]:
		var mk_name: String = mark[0]
		var mk_t: float = mark[1]
		if t >= mk_t and not _die_marks.has(mk_name):
			_die_marks[mk_name] = true
			_die_flash = 1.0
			if mk_name == "burst":
				_spawn_feather_shower(Vector2(0, -182), int(8 * ts))
				_spawn_star_burst(Vector2(0, -168), COL_SILVER, int(10 * ts), 0.72)
			elif mk_name == "p4":
				_spawn_ring(Vector2(0, -132), COL_GOLD, 0.30, 1.52 * ts, 0.52)
				_spawn_feather_shower(Vector2(0, -146), int(6 * ts))

	if _death_halo_on:
		_death_halo_t += delta
	if _death_halo_front != null and _death_halo_back != null:
		var u := clampf(_death_halo_t / DEATH_HALO_TIME, 0.0, 1.0)
		if _death_halo_on and u >= 1.0:
			_death_halo_on = false
		var show_halo := _death_halo_on and _death_halo_t >= 0.0
		_death_halo_front.visible = show_halo
		_death_halo_back.visible = show_halo
		if show_halo:
			var e := u * u * (3.0 - 2.0 * u)
			var top_pos := _visuals.position + Vector2(0.0, -332.0)
			var feet_pos := _visuals.position + Vector2(0.0, -6.0)
			var hc := top_pos.lerp(feet_pos, e)
			var land := clampf((u - 0.80) / 0.20, 0.0, 1.0)
			var w := (252.0 - 25.0 * sin(PI * e) + 20.0 * e + 250.0 * land) * (1.0 + 0.08 * _die_flash)
			var sq := 0.24
			var h_alpha := smoothstep(0.0, 0.10, u) * (1.0 - land)
			for part in [_death_halo_front, _death_halo_back]:
				part.size = Vector2(w, w * sq * 1.1)
				part.position = hc - part.size * 0.5
			for m in _death_halo_mats:
				m.set_shader_parameter("show", h_alpha)
				m.set_shader_parameter("gain", gain)
				m.set_shader_parameter("turn", t * 2.2)
				m.set_shader_parameter("flare", maxf(_die_flash, land))
				m.set_shader_parameter("squash", sq)
				m.set_shader_parameter("aspect", sq * 1.1)

	# 2. Overexposure to Pure White Starlight
	var white := 1.0
	if t < 0.48:
		white = 1.0
	elif t < 1.20:
		white = lerpf(1.0, 1.92, (t - 0.48) / 0.72)
	elif t < 1.36:
		white = lerpf(1.92, 2.80, (t - 1.20) / 0.16)
	elif t < 1.70:
		white = lerpf(2.80, 2.25, (t - 1.36) / 0.34)
	elif t < 2.56:
		white = 2.25
	elif t < 2.82:
		white = lerpf(2.25, 1.0, (t - 2.56) / 0.26)
	else:
		white = 1.0
	if t > 1.50 and t < 2.75:
		white += 0.88 * _die_flash
	var wk := 1.0 + (white - 1.0) * (0.62 if _fx_tier() == 0 else 1.0)
	_visuals.modulate = Color(wk, wk, minf(wk * 1.03, 3.4), _visuals.modulate.a)
	_whitened = wk > 1.005

	# 3. Calibrated Localized Defocus / Bloom / Astral Glitch Lens (360x420, soft-feathered)
	var defocus := 0.0
	if t >= 1.05 and t < 1.36:
		defocus = clampf((t - 1.05) / 0.31, 0.0, 1.0) * 0.72
	elif t >= 1.36 and t < 2.42:
		defocus = 0.60
	elif t >= 2.42 and t < 3.00:
		defocus = lerpf(0.60, 0.0, clampf((t - 2.42) / 0.58, 0.0, 1.0))

	var bloom := 0.0
	if t >= 0.80 and t < 1.36:
		bloom = clampf((t - 0.80) / 0.56, 0.0, 1.0)
	elif t >= 1.36 and t < 2.88:
		bloom = lerpf(1.0, 0.0, clampf((t - 1.36) / 1.52, 0.0, 1.0))

	var glitch := 0.0
	for g in [[1.27, 1.45, 0.95], [1.94, 2.01, 0.50], [2.21, 2.27, 0.60], [2.45, 2.52, 0.75], [2.60, 2.80, 1.00], [2.84, 2.92, 0.35]]:
		if t >= g[0] and t <= g[1]:
			var gu: float = (t - float(g[0])) / (float(g[1]) - float(g[0]))
			glitch = maxf(glitch, float(g[2]) * sin(PI * gu) * (0.75 + 0.25 * sin(t * 90.0)))

	if _death_lens != null and _death_lens_back != null:
		var lsz := Vector2(360.0, 420.0)
		var lpos := _visuals.position + Vector2(-lsz.x * 0.5, -lsz.y * 0.86)
		var show_back := defocus > 0.01
		_death_lens_back.visible = show_back
		if show_back:
			_death_lens_back.size = lsz
			_death_lens_back.position = lpos
			_death_lens_back_mat.set_shader_parameter("defocus", defocus)
			_death_lens_back_mat.set_shader_parameter("bloom", 0.0)
			_death_lens_back_mat.set_shader_parameter("glitch", 0.0)
			_death_lens_back_mat.set_shader_parameter("t", t)
		var show_front := bloom > 0.01 or glitch > 0.01
		_death_lens.visible = show_front
		if _death_lens_copy != null and is_instance_valid(_death_lens_copy) and _death_lens_copy.visible != show_front:
			_death_lens_copy.visible = show_front
		if show_front:
			_death_lens.size = lsz
			_death_lens.position = lpos
			_death_lens_mat.set_shader_parameter("defocus", defocus * 0.18)
			_death_lens_mat.set_shader_parameter("bloom", bloom * gain)
			_death_lens_mat.set_shader_parameter("glitch", glitch)
			_death_lens_mat.set_shader_parameter("t", t)

# Called only by the confirmed damage observer for this combatant.
func _v5_reflect(point: Vector2,amount: int) -> void:
	if amount<=0 or _dying or _showing_finisher() or not is_inside_tree():return
	if _instant or not bool(_get_setting("enable_card_vfx",true)) or bool(_get_setting("regentfx_compat",false)):return
	if not is_instance_valid(_fx_layer):return
	var answer := REPERTOIRE.new()
	answer.name="AstraPassive_Lens_"+str(answer.get_instance_id())
	answer.z_index=1
	_fx_layer.add_child(answer)
	answer.call("setup","reflect",point,_fx_tier(),false,null)
	answer.call("confirm","trigger",amount)
	answer.call("finish")
	if _trace:print("ASTRA5 echo confirmed ",amount," aim=",point)

# High-density atlas. Sample a footprint around each *screen* pixel.
# Only the original normal blend pass is affected. Preserve the Spine
# vertex colours, flashes, opacity, add/multiply passes and overrides.
var _hd_prior_filter := CanvasItem.TEXTURE_FILTER_PARENT_NODE
var _hd_original: Material
var _hd_normal: ShaderMaterial
const VOID_ART := preload("res://astra_regent/scripts/astra_rp_vd_void.gd")
const _HD_FRAG := """
shader_type canvas_item;
render_mode unshaded;
""" + VOID_ART.INK + """
uniform vec2 void_home;
uniform vec4 void_basis;
varying vec4 vertex_color;
varying vec2 void_local;
void vertex(){
    vertex_color=COLOR;
    vec2 p=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy-void_home;
    void_local=vec2(dot(p,void_basis.xy),dot(p,void_basis.zw));
}
vec4 tap(sampler2D tex,vec2 uv,float level) {
    vec4 c=textureLod(tex,uv,level);
    return vec4(c.rgb*c.a,c.a);
}
void fragment(){
    vec2 dx=dFdx(UV);
    vec2 dy=dFdy(UV);
    float px=max(length(dx/TEXTURE_PIXEL_SIZE),length(dy/TEXTURE_PIXEL_SIZE));
    float level=clamp(log2(max(1.,px*.27)),0.,5.);
    vec2 h=dx*.306;
    vec2 v=dy*.306;
    vec4 m=tap(TEXTURE,UV,level);
    vec4 sides=tap(TEXTURE,UV+h,level)+tap(TEXTURE,UV-h,level)
              +tap(TEXTURE,UV+v,level)+tap(TEXTURE,UV-v,level);
    vec4 ends=tap(TEXTURE,UV+h+v,level)+tap(TEXTURE,UV-h-v,level)
             +tap(TEXTURE,UV+h-v,level)+tap(TEXTURE,UV-h+v,level);
    vec4 core=(m*1.2+sides+ends*.93)/8.92;
    vec4 rim=(tap(TEXTURE,UV+.88*dx,level)+tap(TEXTURE,UV-.88*dx,level)
             +tap(TEXTURE,UV+.88*dy,level)+tap(TEXTURE,UV-.88*dy,level))*.25;
    float a=clamp(core.a+.126*(core.a-rim.a),0.,1.);
    vec3 rgb=core.rgb/max(core.a,.001);
    vec3 near_rgb=rim.rgb/max(.001,rim.a);
    float delta=dot(rgb-near_rgb,vec3(.23,.65,.12));
    float contrast=mix(.32,.62,smoothstep(1.,4.25,px));
    rgb+=clamp(delta*contrast,-.125,.09)*smoothstep(.20,.68,min(core.a,rim.a));
    if(void_ink.x>.001 && a>.001){
        float edge=clamp(abs(delta)*1.55+max(0.,core.a-rim.a)*3.4+1.-a,0.,1.);
        rgb=vf_dye(rgb,(void_local+vec2(0.,194.))*.0092,edge,0.,.0);
    }
    COLOR=vec4(clamp(rgb,vec3(.0),vec3(1.)),a)*vertex_color;
}
"""

func _hd_begin() -> void:
	_hd_prior_filter = _visuals.texture_filter
	_visuals.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not _visuals.has_method("get_normal_material") or not _visuals.has_method("set_normal_material"):return
	_hd_original=_visuals.call("get_normal_material") as Material
	if _trace:print("ASTRA_HD prior=",_hd_original)
	if _hd_original!=null:return
	if _hd_normal==null:
		var fx := Shader.new()
		fx.code=_HD_FRAG
		_hd_normal=ShaderMaterial.new()
		_hd_normal.shader=fx
	_visuals.call("set_normal_material",_hd_normal)

func _hd_end() -> void:
	_visuals.texture_filter=_hd_prior_filter
	if _hd_normal!=null and _visuals.call("get_normal_material")==_hd_normal:
		_visuals.call("set_normal_material",_hd_original)
	_hd_original=null


func _cp_shot_ready(key: int,id: String) -> bool:
	var cast: Dictionary=_rp_casts.get(key,{})
	if cast.is_empty() or cast.id!=id or _dying or _instant or _showing_finisher():return false
	var fx: Node=cast.fx
	var expected := {"bombardment":"c2_artillery","crush_under":"c2_impact","guiding_star":"cp_course"}
	return is_instance_valid(fx) and fx.is_inside_tree() and not fx.is_queued_for_deletion() and not fx.get("_compact") and expected.has(id) and REPERTOIRE.NOVA.CASTS.get(id,{}).get("group","")==expected[id]

# The original Spine node remains the sole owner's battle animation source.
# Only load the portrait atlas when this client opts into the second look.
var _moon_failed:=false
func _moon_requested()->bool:
	return _model_applied and not _dying and (_finisher_revealing_room or not _showing_finisher()) and bool(_get_setting("enable_combat_model",true)) and int(_get_setting("combat_model_style",0))==1

func _moonfall_tier()->int:
	return _fx_tier() if bool(_get_setting("enable_death_show",true)) else -1

func _moon_step(delta:float)->void:
	if _moon_falling:return
	if not _moon_requested():
		if is_instance_valid(_moon) and (_moon.visible or _moon.get("hidden_source") or _moon.get("action")!=""):
			_moon.call("cancel")
		return
	if not is_instance_valid(_moon):
		if _moon_failed or not is_instance_valid(_fx_layer) or not _fx_layer.is_inside_tree():return
		var rig:=load(MOON_PATH) as Script
		if rig==null or not rig.can_instantiate():
			_moon_failed=true
			push_error("Astra: moon model unavailable, using Workshop model")
			return
		_moon=rig.new() as Node2D
		_moon.name="AstraMoonlight"
		_fx_layer.add_child(_moon)
		_fx_layer.move_child(_moon,0)
		_moon.call("bind",_visuals,_trace,_party_size>1)
	if not _moon.is_inside_tree():return
	_moon.call("observe_aim",_aimed_card_id if not _party_remote else "",delta)
	_moon.call("aim_decree",_aimed_card_id=="devastate" and not _party_remote,delta,_hovered_card_id=="devastate" and not _party_remote)
	_moon.call("tick",delta,bool(_get_setting("enable_card_vfx",true)))

func _north_ready()->bool:
	if not is_instance_valid(_signature):return false
	var north:=_signature.get_node_or_null("AstraNorth") as Node2D
	return is_instance_valid(north) and north.is_visible_in_tree() and north.is_processing()

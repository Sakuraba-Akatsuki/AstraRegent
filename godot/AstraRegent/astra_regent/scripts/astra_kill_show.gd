extends CanvasLayer
# AstraRegent V5 5-Act Full-Color Sovereign Heaven-Fall Judgement Finisher
# ("王权天降神罚 · 浑天锁敌·遮天巨剑贯顶 / SOVEREIGN HEAVEN-FALL JUDGEMENT")
#   Act 1 (LOCK_ASCEND, 0.62s): Clean UI-free battlefield dims into royal chiaroscuro; 3D perspective
#                               Golden Armillary Seal & 4 astral pillars lock under the real enemy's feet ->
#                               camera whip-pans vertically upward into the starry cosmos!
#   Act 2 (VID_A, ~4.67s):      1080p full-color anime sequence (a.ogv): low-angle upward throne awakening ->
#                               unblinking golden star-astrolabe eyes & downward sword decree ->
#                               steep top-down abyss view as colossal divine Sovereign Blade plunges straight down!
#   Act 3 (IMPACT, 1.68s):      2-beat real-time engine guillotine impact on the captured enemy silhouette:
#                               Beat 1 (0.07..0.42s): 3 Sakuga impact frames (white/ink, ink/white, accent/ink) +
#                                 6-frame heavy hitstop + vertical enemy squash deformation & grinding sparks!
#                               Beat 2 (0.42..1.68s): Breakthrough tectonic 3D radial crater collapse +
#                                 towering heaven-piercing starlight pillar vaporizing enemy top-to-bottom into stardust!
#   Act 4 (VID_C + HOLD, <=10s): Post-blast wind/feather clear (c.ogv) -> seamless 1080p overlook loop (loop.ogv)
#                               with distant impaled colossal sword pillar right + foreground throne Astra left,
#                               live 2.5D mouse parallax, & curved Royal Armillary Decree UI (Damage/Overkill/Turn)!
#   Act 5 (OUT, 1.05s):         Distant sword pillar dissolves into sweeping golden stardust & white dragon feathers,
#                               revealing the waiting STS2 rewards screen and releasing deferred victory audio.

const VID_A_PACKED := "res://astra_regent/show/a.ogv"
const VID_C_PACKED := "res://astra_regent/show/c.ogv"
const VID_LOOP_PACKED := "res://astra_regent/show/loop.ogv"
const FALLBACK_A_TEX := "res://astra_regent/scenes/kill_cutin_banner.png"
const FALLBACK_END_TEX := "res://astra_regent/scenes/kill_end_pose.png"
const SOVEREIGN_BLADE_TEX := "res://astra_regent/ui/sovereign_blade.png"
const FEATHER_TEX := "res://astra_regent/vfx/vfx_feather.png"
const STAR4_TEX := "res://astra_regent/vfx/vfx_star4.png"
const SFX_SCRIPT_PATH := "res://astra_regent/scripts/astra_sfx.gd"
const FONT_ZH := "res://fonts/zhs/SourceHanSerifSC-Bold.otf"
const FONT_EN := "res://fonts/kreon_bold.ttf"

const SHAPE_BIT := 1 << 18
const UI_CAPTURE_BIT := 1 << 17

const T_LOCK_ASCEND := 0.62
const T_IMPACT := 1.68
const T_HIT_CONTACT := 0.07
const T_BREAKTHROUGH := 0.42
const T_HOLD_MAX := 10.00
const T_OUT := 1.05
const AFTERMATH_SCALE := 1.045

# Core Royal Dark-Fantasy Palette
const COL_INK := Color(0.018, 0.022, 0.058, 1.0)
const COL_NIGHT := Color(0.045, 0.062, 0.165, 1.0)
const COL_GOLD := Color(1.00, 0.86, 0.46, 1.0)
const COL_GOLD_BRIGHT := Color(1.00, 0.95, 0.78, 1.0)
const COL_CREAM := Color(0.98, 0.97, 1.00, 1.0)
const COL_SILVER := Color(0.84, 0.89, 1.00, 1.0)

# Real-Time Archetype Sub-Accents (Sovereign Gold / Celestial Cyan / Void Violet)
const ACCENT_SOVEREIGN := Color(1.00, 0.84, 0.42, 1.0)
const ACCENT_CELESTIAL := Color(0.46, 0.88, 1.00, 1.0)
const ACCENT_VOID := Color(0.78, 0.38, 1.00, 1.0)

const VOID_IDS := {
	"black_hole": 1, "dying_star": 1, "void_form": 1, "orbit": 1, "pale_blue_dot": 1,
	"quasar": 1, "supermassive": 1
}
const CELESTIAL_IDS := {
	"falling_star": 1, "meteor_shower": 1, "seven_stars": 1, "astral_pulse": 1,
	"celestial_might": 1, "comet": 1, "stardust": 1, "lunar_blast": 1,
	"gamma_blast": 1, "radiate": 1, "shining_strike": 1, "solar_strike": 1,
	"guiding_star": 1, "bombardment": 1, "collision_course": 1, "crash_landing": 1,
	"crush_under": 1, "big_bang": 1, "pillar_of_creation": 1, "genesis": 1,
	"alignment": 1, "constellation": 1
}

# ---------------------------------------------------------------------------
# SHARED GLSL HELPERS (strict `in_` parameter naming, zero uniform collisions)
# ---------------------------------------------------------------------------
const GLSL_HELPERS := """
vec2 astra_hash22(vec2 in_pt) {
	vec2 proj = vec2(dot(in_pt, vec2(127.1, 311.7)), dot(in_pt, vec2(269.5, 183.3)));
	return fract(sin(proj) * 43758.5453123);
}
float astra_hash21(vec2 in_pt) {
	return fract(sin(dot(in_pt, vec2(127.1, 311.7))) * 43758.5453123);
}
vec3 astra_voronoi(vec2 in_x) {
	vec2 n = floor(in_x);
	vec2 f = fract(in_x);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + astra_hash22(n + g) - f;
			float d = dot(r, r);
			if (d < md) { md = d; mr = r; mg = g; }
		}
	}
	md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + astra_hash22(n + g) - f;
			if (dot(mr - r, mr - r) > 0.00001) {
				md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return vec3(md, n + mg);
}
vec2 astra_ground_plane(vec2 in_uv, vec2 in_anchor, float in_hz, float in_asp) {
	float z = 0.24 / max(in_uv.y - in_hz, 0.004);
	float z0 = 0.24 / max(in_anchor.y - in_hz, 0.02);
	return vec2((in_uv.x - in_anchor.x) * in_asp * z, z - z0);
}
"""

# ---------------------------------------------------------------------------
# SHADER 1: ACT 1 — 3D PERSPECTIVE ARMILLARY LOCK-ON & VERTICAL WHIP-ASCENT
# ---------------------------------------------------------------------------
const SHADER_LOCK_ASCEND := """
shader_type canvas_item;
render_mode unshaded;
uniform float u_prog = 0.0;
uniform float u_aspect = 1.7778;
uniform vec2 u_foe_feet = vec2(0.72, 0.68);
uniform vec2 u_foe_center = vec2(0.72, 0.54);
uniform float u_horizon = 0.46;
uniform float u_has_foe = 1.0;
uniform sampler2D u_battle_tex : filter_linear, repeat_disable;
uniform sampler2D u_foe_tex : filter_linear, repeat_disable;
uniform sampler2D u_sword_tex : filter_linear, repeat_disable;
uniform float u_has_sword_tex = 1.0;
uniform vec4 u_gold : source_color = vec4(1.0, 0.86, 0.46, 1.0);
uniform vec4 u_accent : source_color = vec4(1.0, 0.84, 0.42, 1.0);
//HELPERS
void fragment() {
	float lock_p = clamp(u_prog / 0.54, 0.0, 1.0);
	float asc_p = clamp((u_prog - 0.44) / 0.56, 0.0, 1.0);
	float asc_e = asc_p * asc_p * (2.2 - 1.2 * asc_p);

	// Camera shifts battlefield downward (tilting straight UP into the starry heavens!) with vertical blur
	float shift_y = asc_e * 0.92;
	vec2 base_uv = vec2(UV.x, UV.y - shift_y);

	// 4-tap vertical motion blur during whip-ascent
	float blur_span = asc_p * (1.0 - asc_p * 0.35) * 0.085;
	vec3 bg = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		float off = (float(k) / 3.0 - 0.5) * blur_span;
		vec2 suv = clamp(base_uv + vec2(0.0, off), vec2(0.002), vec2(0.998));
		bg += texture(u_battle_tex, suv).rgb * 0.25;
	}

	// Skyward exposure fade above the battlefield ceiling (100% opaque before whip-ascent begins!)
	float in_battle = mix(1.0, smoothstep(-0.16, 0.03, base_uv.y), smoothstep(0.0, 0.08, asc_p));

	// Royal dark-indigo chiaroscuro spotlight centered on the locked enemy
	float lum = dot(bg, vec3(0.299, 0.587, 0.114));
	vec2 d_spot = vec2((base_uv.x - u_foe_center.x) * u_aspect, base_uv.y - u_foe_center.y);
	float spot = exp(-dot(d_spot, d_spot) * 5.2);
	float dim_k = clamp(u_prog / 0.28, 0.0, 1.0);
	vec3 night_tint = mix(vec3(0.04, 0.055, 0.15) + vec3(lum) * vec3(0.18, 0.22, 0.42), bg * 0.82, spot * 0.72);
	vec3 col = mix(bg, night_tint, dim_k * 0.88);

	// 3D perspective Golden Armillary Seal slamming onto the floor directly beneath enemy feet!
	if (base_uv.y > u_horizon + 0.005 && base_uv.y < 1.05) {
		vec2 gp = astra_ground_plane(base_uv, u_foe_feet, u_horizon, u_aspect);
		float gd = length(gp);
		float ga = atan(gp.y, gp.x);
		float seal_scale = mix(1.85, 1.0, 1.0 - pow(1.0 - lock_p, 3.5));
		float r = gd / max(0.05, seal_scale);

		float ring_outer = exp(-abs(r - 0.58) * 52.0);
		float ring_mid = exp(-abs(r - 0.42) * 60.0) * step(0.35, fract(ga / 6.2831853 * 24.0 + u_prog * 2.5));
		float ring_inner = exp(-abs(r - 0.22) * 68.0);
		float ticks = step(abs(r - 0.50), 0.045) * step(fract(ga / 6.2831853 * 48.0 - u_prog * 1.4), 0.16);
		float cross_axes = (exp(-abs(gp.x) * 48.0) + exp(-abs(gp.y) * 48.0)) * step(r, 0.66) * 0.65;
		float shock_r = lock_p * 1.45;
		float shock = exp(-abs(gd - shock_r) * 20.0) * (1.0 - lock_p);

		float seal_v = clamp((ring_outer * 1.2 + ring_mid * 0.95 + ring_inner * 1.1 + ticks * 0.85 + cross_axes + shock * 1.1)
			* smoothstep(0.0, 0.10, u_prog) * smoothstep(u_horizon, u_horizon + 0.06, base_uv.y), 0.0, 1.8);
		vec3 seal_col = mix(u_gold.rgb, u_accent.rgb, 0.35);
		col += mix(seal_col, vec3(1.0), 0.45) * seal_v;
	}

	// 4 vertical astral seal chains/pillars pinning around the enemy
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float px = u_foe_feet.x + (fi - 1.5) * 0.058;
		float drop = clamp((u_prog - 0.04 * fi) / 0.20, 0.0, 1.0);
		float on_y = step(base_uv.y, u_foe_feet.y + 0.02) * smoothstep(-0.3, u_foe_feet.y * drop, base_uv.y + (1.0 - drop));
		float chain = exp(-abs(base_uv.x - px) * 320.0) * on_y;
		float halo = exp(-abs(base_uv.x - px) * 70.0) * on_y * 0.35;
		col += mix(u_accent.rgb, vec3(1.0), 0.6) * (chain * 1.25 + halo);
	}

	// Enemy silhouette rimmed in blazing sovereign lock light
	if (u_has_foe > 0.5 && base_uv.x >= 0.0 && base_uv.x <= 1.0 && base_uv.y >= 0.0 && base_uv.y <= 1.0) {
		float fa = texture(u_foe_tex, base_uv).a;
		float sil = smoothstep(0.25, 0.55, fa);
		float rim = sil * (1.0 - smoothstep(0.55, 0.93, fa));
		col = mix(col, mix(u_gold.rgb, u_accent.rgb, 0.45) * 1.35, rim * dim_k * 0.92);
	}

	// Vertical skyward starlight speedlines during whip-ascent
	if (asc_p > 0.01) {
		float col_id = floor(UV.x * 58.0);
		float rnd = astra_hash21(vec2(col_id, 13.0));
		float fx = fract(UV.x * 58.0) - 0.5;
		float streak_y = fract(UV.y * 0.7 - asc_e * (1.8 + rnd * 1.4) + rnd);
		float streak = step(0.70, rnd) * exp(-fx * fx * 85.0) * smoothstep(0.0, 0.35, streak_y) * (1.0 - smoothstep(0.35, 0.85, streak_y));
		col += mix(u_gold.rgb, vec3(1.0), 0.65) * streak * sin(asc_p * 3.14159) * 1.35;
	}

	float alpha = clamp(in_battle * (1.0 - smoothstep(0.76, 1.0, asc_p)), 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
"""

# ---------------------------------------------------------------------------
# SHADER 2: ACT 3 — 2-BEAT HEAVY GUILLOTINE IMPACT, SQUASH, 3D CRATER & VAPORIZE
# ---------------------------------------------------------------------------
const SHADER_GUILLOTINE_IMPACT := """
shader_type canvas_item;
render_mode unshaded;
uniform float u_aspect = 1.7778;
uniform vec2 u_foe_feet = vec2(0.72, 0.68);
uniform vec2 u_foe_center = vec2(0.72, 0.54);
uniform float u_foe_top = 0.38;
uniform float u_horizon = 0.46;
uniform float u_has_foe = 1.0;
uniform float u_zoom = 1.24;
uniform vec2 u_focus = vec2(0.62, 0.58);

uniform float u_blade_drop = 0.0;     // 0..1 sword descent to contact, >1 buried in earth
uniform float u_blade_width = 0.095;  // half-width in aspect-corrected screen space
uniform float u_impact_mode = 0.0;    // 0=normal, 1=white/ink, 2=ink/white, 3=accent/ink
uniform float u_squash = 0.0;         // 0..1 vertical enemy compression during hitstop grind
uniform float u_grind = 0.0;          // 0..1 hitstop resistance spark intensity
uniform float u_crater = 0.0;         // 0..1 3D tectonic ground collapse & fissures
uniform float u_pillar = 0.0;         // 0..1 heaven-piercing starlight pillar intensity
uniform float u_vaporize = 0.0;       // 0..1 top-to-bottom enemy stardust disintegration
uniform float u_glare_out = 0.0;      // 0..1 final handoff glare matching c.ogv right-side blast
uniform float u_time = 0.0;

uniform sampler2D u_battle_tex : filter_linear, repeat_disable;
uniform sampler2D u_foe_tex : filter_linear, repeat_disable;
uniform sampler2D u_sword_tex : filter_linear, repeat_disable;
uniform float u_has_sword_tex = 1.0;
uniform vec4 u_gold : source_color = vec4(1.0, 0.86, 0.46, 1.0);
uniform vec4 u_accent : source_color = vec4(1.0, 0.84, 0.42, 1.0);
uniform vec4 u_ink : source_color = vec4(0.018, 0.022, 0.058, 1.0);
//HELPERS

float sample_squashed_foe(sampler2D in_foe, vec2 in_wuv, vec2 in_feet, float in_top, float in_sq) {
	// Anchor feet at in_feet.y; compress height by (1 - 0.28 * in_sq) and bulge width by (1 + 0.22 * in_sq)
	float sy = 1.0 - 0.28 * in_sq;
	float sx = 1.0 + 0.22 * in_sq;
	vec2 fuv;
	fuv.x = in_feet.x + (in_wuv.x - in_feet.x) / sx;
	fuv.y = in_feet.y + (in_wuv.y - in_feet.y) / sy;
	if (fuv.x < 0.001 || fuv.x > 0.999 || fuv.y < 0.001 || fuv.y > 0.999) {
		return 0.0;
	}
	return texture(in_foe, fuv).a;
}

void fragment() {
	// Camera framing: zoom onto the locked enemy so the guillotine blow fills the stage with massive scale!
	vec2 wuv = u_foe_center + (UV - u_focus) / max(1.0, u_zoom);
	vec2 cwuv = clamp(wuv, vec2(0.002), vec2(0.998));

	// 1. Darkened dramatic battlefield background
	vec3 raw_bg = texture(u_battle_tex, cwuv).rgb;
	float bg_lum = dot(raw_bg, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(vec3(0.025, 0.035, 0.095) + vec3(bg_lum) * vec3(0.16, 0.20, 0.38), raw_bg * 0.45, 0.30);

	// 2. 3D Perspective Ground Plane: Armillary Seal -> Tectonic Crater Collapse & Molten Astral Fissures!
	if (wuv.y > u_horizon + 0.004) {
		vec2 gp = astra_ground_plane(wuv, u_foe_feet, u_horizon, u_aspect);
		float gd = length(gp);
		float ga = atan(gp.y, gp.x);
		float near_fade = smoothstep(u_horizon, u_horizon + 0.06, wuv.y);

		// Persistent locked armillary seal before breakthrough shatters it
		float seal_keep = 1.0 - smoothstep(0.0, 0.35, u_crater);
		if (seal_keep > 0.01) {
			float s_ring = exp(-abs(gd - 0.56) * 46.0) + exp(-abs(gd - 0.26) * 56.0);
			col += mix(u_gold.rgb, u_accent.rgb, 0.4) * s_ring * seal_keep * near_fade * 0.95;
		}

		// Breakthrough tectonic crater, radial shatter rays & sunken obsidian bowl!
		if (u_crater > 0.005) {
			float reach = u_crater * 2.8;
			float dist_fade = exp(-gd * 0.72);
			float active = smoothstep(reach, reach - 0.55, gd) * near_fade * dist_fade;
			vec3 vor = astra_voronoi(gp * 5.2 + vec2(0.17, 0.43));
			float crack_w = (0.035 + 0.11 * exp(-gd * 1.15)) * smoothstep(0.0, 0.22, u_crater);
			float in_fissure = (1.0 - smoothstep(0.0, crack_w, vor.x)) * active;
			// Radial impact fault lines shooting outward from sword impact center gp=(0,0)
			float rad_fissure = pow(max(0.0, cos(ga * 9.0 + sin(gd * 5.0) * 1.4)), 18.0) * exp(-gd * 1.1) * active;
			float total_crack = clamp(in_fissure + rad_fissure * 0.85, 0.0, 1.0);
			float fissure_core = clamp((1.0 - smoothstep(0.0, crack_w * 0.40, vor.x)) * active + rad_fissure * 0.55, 0.0, 1.0);

			// Sunken dark obsidian crater bowl & glowing rim right under the sword
			float crater_bowl = exp(-gd * gd * 3.8) * smoothstep(0.0, 0.20, u_crater);
			float crater_rim = exp(-abs(gd - 0.52) * 14.0) * smoothstep(0.05, 0.35, u_crater) * near_fade;
			col = mix(col, u_ink.rgb * 0.45, crater_bowl * 0.88);
			col = mix(col, u_ink.rgb, total_crack * 0.80);
			col += mix(u_accent.rgb, u_gold.rgb, 0.58) * (total_crack * 1.35 + crater_rim * 0.95);
			col += vec3(1.0, 0.97, 0.88) * fissure_core * 1.55;

			// Twin supersonic ground shockwave rings blasting outward
			float r1 = u_crater * 3.1;
			float r2 = max(0.0, u_crater - 0.12) * 2.3;
			float sw = exp(-abs(gd - r1) * 16.0) * (1.0 - u_crater * 0.75)
			         + exp(-abs(gd - r2) * 22.0) * (1.0 - u_crater * 0.85) * 0.7;
			col += mix(u_gold.rgb, vec3(1.0), 0.55) * sw * near_fade * 1.5;
		}
	}

	// 3. Real Captured Enemy Silhouette: Vertical Squash + Fracture Veins + Top-to-Bottom Stardust Vaporization!
	float foe_mask = 0.0;
	float foe_rim = 0.0;
	if (u_has_foe > 0.5 && u_vaporize < 0.999) {
		float fa = sample_squashed_foe(u_foe_tex, wuv, u_foe_feet, u_foe_top, u_squash);
		float sil = smoothstep(0.24, 0.56, fa);
		foe_rim = sil * (1.0 - smoothstep(0.56, 0.93, fa));

		// Progressive top-to-bottom vaporization plane sweeping from u_foe_top down to u_foe_feet.y
		float h_span = max(0.08, u_foe_feet.y - u_foe_top);
		float norm_y = clamp((wuv.y - u_foe_top) / h_span, 0.0, 1.05);
		vec3 vcell = astra_voronoi(vec2(wuv.x * u_aspect, wuv.y) * 36.0 + vec2(0.0, u_time * 4.0));
		float cell_rnd = astra_hash21(vcell.yz);
		float erode_front = u_vaporize * 1.32 - cell_rnd * 0.24;
		float alive = smoothstep(erode_front - 0.06, erode_front + 0.05, norm_y);
		float burn_band = sil * (1.0 - alive) * smoothstep(erode_front + 0.22, erode_front - 0.02, norm_y);

		foe_mask = sil * alive;
		if (foe_mask > 0.01) {
			vec3 foe_body = vec3(0.014, 0.018, 0.048);
			// Glowing golden/accent stress fracture cracks inside enemy body during hitstop & breakthrough!
			vec3 fvor = astra_voronoi(vec2(wuv.x * u_aspect, wuv.y / max(0.5, 1.0 - 0.25 * u_squash)) * 18.0);
			float stress = (u_squash * 0.85 + smoothstep(0.0, 0.3, u_vaporize) * 0.9);
			float body_crack = (1.0 - smoothstep(0.0, 0.045 * stress, fvor.x)) * step(0.02, stress);
			foe_body += mix(u_accent.rgb, vec3(1.0, 0.95, 0.80), 0.6) * body_crack * 1.8;
			foe_body = mix(foe_body, mix(u_gold.rgb, u_accent.rgb, 0.45) * 1.4, foe_rim * (0.75 + 0.6 * u_squash));
			// Blinding burn edge right along the downward vaporization front
			float front_glow = exp(-abs(norm_y - erode_front) * 22.0) * step(0.01, u_vaporize);
			foe_body += vec3(1.0, 0.94, 0.76) * front_glow * 2.2;
			col = mix(col, foe_body, foe_mask);
		}
		// Newly vaporized enemy fragments blooming into rising golden embers!
		col += mix(u_gold.rgb, vec3(1.0), 0.55) * burn_band * step(0.52, cell_rnd) * 1.9;
	}

	// 4. Colossal Vertical Divine Sovereign Blade & Heaven-Piercing Starlight Pillar!
	float dx = (wuv.x - u_foe_center.x) * u_aspect;
	float adx = abs(dx);

	// Tip y-position: drops onto squashed enemy crown during Beat 1, slams through u_foe_feet into earth on Beat 2!
	float contact_y = mix(u_foe_top, u_foe_feet.y, 0.28 + 0.18 * u_squash);
	float tip_y = u_blade_drop <= 1.0
		? mix(-0.18, contact_y, u_blade_drop)
		: mix(contact_y, u_foe_feet.y + 0.04, clamp(u_blade_drop - 1.0, 0.0, 1.0));

	if (u_blade_drop > 0.01) {
		// Authentic colossal Sovereign Blade (256x860 texture, tip at v=0.0163, pommel at v=0.9814) above tip_y!
		float above_tip = tip_y - wuv.y;
		if (above_tip > -0.005) {
			float tex_h = 1.12;
			float tex_w = tex_h * (256.0 / 860.0);
			float su = 0.5 + dx / tex_w;
			float sv = 0.0163 + max(0.0, above_tip) / tex_h;
			if (u_has_sword_tex > 0.5 && su >= 0.0 && su <= 1.0) {
				// Extend grip/energy beam smoothly above pommel if camera shows above top of sword
				vec2 s_uv = vec2(su, clamp(sv, 0.002, 0.998));
				vec4 sw_smp = (sv <= 0.995) ? texture(u_sword_tex, s_uv) : vec4(0.0);
				// Outer golden supersonic shock-sheath hugging the real sword silhouette
				float sheath_l = (sv <= 0.995) ? texture(u_sword_tex, vec2(clamp(su - 0.065, 0.002, 0.998), s_uv.y)).a : 0.0;
				float sheath_r = (sv <= 0.995) ? texture(u_sword_tex, vec2(clamp(su + 0.065, 0.002, 0.998), s_uv.y)).a : 0.0;
				float sheath_a = clamp((sheath_l + sheath_r) * 0.65 - sw_smp.a * 0.85, 0.0, 1.0);
				col += mix(u_accent.rgb, u_gold.rgb, 0.62) * sheath_a * (0.65 + 0.55 * u_grind + 0.75 * u_pillar);

				if (sw_smp.a > 0.02) {
					vec3 blade_col = sw_smp.rgb * (1.12 + 0.22 * u_grind);
					// Subtle edge gleam & Beat 2 white-gold ascension glow
					float edge_rim = sw_smp.a * (1.0 - smoothstep(0.55, 0.96, sw_smp.a));
					blade_col += mix(u_gold.rgb, vec3(1.0), 0.65) * (edge_rim * 0.75 + u_pillar * 0.85);
					col = mix(col, blade_col, sw_smp.a);
				}
			} else if (u_has_sword_tex <= 0.5 && above_tip > 0.0) {
				float taper = clamp(above_tip / 0.16, 0.08, 1.0);
				float hw = u_blade_width * taper * (1.0 + 0.12 * u_pillar);
				float in_blade = 1.0 - smoothstep(hw * 0.82, hw, adx);
				vec3 blade_col = mix(u_gold.rgb, vec3(1.0, 0.98, 0.92), 0.65);
				col = mix(col, blade_col, in_blade * 0.96);
			}
		}

		// Hitstop grinding horizontal shock-sparks & flare at contact point!
		if (u_grind > 0.01) {
			vec2 dp = vec2(dx, wuv.y - tip_y);
			float core_flare = exp(-length(dp) * 14.0) * u_grind;
			float h_wing = exp(-abs(dp.y) * 95.0) * exp(-abs(dp.x) * 4.2) * u_grind;
			float ang_s = atan(dp.y, dp.x);
			float ray_s = step(0.62, astra_hash21(vec2(floor(ang_s * 14.0), floor(u_time * 30.0)))) * exp(-length(dp) * 6.5) * u_grind;
			col += mix(u_gold.rgb, vec3(1.0), 0.72) * (core_flare * 1.6 + h_wing * 1.4 + ray_s * 1.1);
		}
	}

	// Towering Heaven-Piercing Starlight Pillar & Rising Stardust Column during Beat 2!
	if (u_pillar > 0.01 && wuv.y < u_foe_feet.y + 0.03) {
		float pw = (u_blade_width * 1.75) * (0.72 + 0.45 * u_pillar);
		float p_core = exp(-(adx * adx) / max(0.0002, pw * pw * 0.26)) * u_pillar;
		float p_outer = exp(-(adx * adx) / max(0.0008, pw * pw * 1.35)) * u_pillar;
		float p_halo = exp(-adx * 7.5) * u_pillar * 0.32;
		// Pure vertical plasma filaments strictly confined inside p_outer (zero background grid moire!)
		float v_filaments = 0.78 + 0.22 * sin(dx * 115.0 + sin(wuv.y * 6.0 + u_time * 16.0) * 1.8);
		col += mix(u_accent.rgb, u_gold.rgb, 0.62) * (p_outer * v_filaments * 0.95 + p_halo);
		col += vec3(1.0, 0.98, 0.92) * p_core * 1.45;

		// Rising golden stardust particles sweeping skyward around the pillar!
		vec2 dust_uv = vec2(dx * 22.0, (wuv.y + u_time * 1.55) * 22.0);
		vec2 d_cell = floor(dust_uv);
		float d_rnd = astra_hash21(d_cell + 19.0);
		if (d_rnd > 0.78) {
			vec2 df = fract(dust_uv) - 0.5 + (astra_hash22(d_cell) - 0.5) * 0.44;
			float mote = exp(-dot(df, df) * 28.0) * exp(-adx * 5.2) * u_pillar;
			col += mix(u_gold.rgb, vec3(1.0), d_rnd) * mote * 1.95;
		}
	}

	// 5. Sakuga High-Contrast Impact Frames (Modes 1, 2, 3)!
	if (u_impact_mode > 0.5) {
		// Radial anime impact spikes bursting from exact sword contact point
		vec2 ip = vec2((wuv.x - u_foe_center.x) * u_aspect, wuv.y - contact_y);
		float idist = length(ip);
		float iang = atan(ip.y, ip.x);
		float seg = floor(iang / 6.2831853 * 64.0);
		float sh = astra_hash21(vec2(seg, u_impact_mode * 7.0));
		float spike = step(0.42, sh) * step(0.06 + sh * 0.16, idist) * step(abs(fract(iang / 6.2831853 * 64.0) - 0.5), 0.24);
		float l_val = dot(col, vec3(0.299, 0.587, 0.114));
		float bright_mark = clamp(step(0.46, l_val) + spike - foe_mask * 1.5, 0.0, 1.0);

		if (u_impact_mode < 1.5) {
			// Mode 1: Blinding White-Gold Ground + Stark Ink-Black Enemy & Spikes
			col = mix(vec3(1.0, 0.97, 0.88), u_ink.rgb, clamp(foe_mask + spike * 0.85, 0.0, 1.0));
		} else if (u_impact_mode < 2.5) {
			// Mode 2: Abyssal Ink-Black Ground + Pure Stark White Blade, Rim & Lightning Spikes
			col = mix(u_ink.rgb, vec3(1.0), clamp(bright_mark + foe_rim * 2.0, 0.0, 1.0));
		} else {
			// Mode 3: High-Saturation Archetype Color + Ink-Black Silhouette + White Core
			vec3 hi = mix(u_accent.rgb, u_gold.rgb, 0.42) * 1.15;
			col = mix(u_ink.rgb, hi, bright_mark);
			col = mix(col, vec3(1.0), step(0.85, l_val) * (1.0 - foe_mask));
		}
	}

	// 6. Seamless Overexposure Glare Handoff toward c.ogv's right-side blast column!
	if (u_glare_out > 0.001) {
		float d_right = length(vec2((UV.x - 0.78) * 0.85, (UV.y - 0.54) * 0.65));
		float veil = clamp(u_glare_out * 1.35 - d_right * 0.55 * (1.0 - u_glare_out), 0.0, 1.0);
		col = mix(col, vec3(1.0, 0.96, 0.84), veil);
	}

	COLOR = vec4(col, 1.0);
}
"""

# ---------------------------------------------------------------------------
# SHADER 3: ACT 5 OUT — DISTANT SWORD PILLAR STARDUST & WIND DISSOLUTION
# ---------------------------------------------------------------------------
const SHADER_STARDUST_OUT := """
shader_type canvas_item;
render_mode unshaded;
uniform float u_out_k = 0.0;
uniform float u_aspect = 1.7778;
uniform vec4 u_gold : source_color = vec4(1.0, 0.86, 0.46, 1.0);
uniform vec4 u_accent : source_color = vec4(1.0, 0.84, 0.42, 1.0);
//HELPERS
float astra_wind_noise(vec2 in_p) {
	vec2 i = floor(in_p);
	vec2 f = fract(in_p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = astra_hash21(i);
	float b = astra_hash21(i + vec2(1.0, 0.0));
	float c = astra_hash21(i + vec2(0.0, 1.0));
	float d = astra_hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
void fragment() {
	// Silky wind-blown stardust wave sweeping right-to-left from the impaled distant sword pillar (x ~ 0.80)!
	float ribbon = astra_wind_noise(vec2(UV.x * 4.5 + u_out_k * 2.4, UV.y * 14.0 - u_out_k * 0.9)) * 0.55
	             + astra_wind_noise(vec2(UV.x * 11.0 + u_out_k * 4.8, UV.y * 32.0)) * 0.30
	             + astra_wind_noise(vec2(UV.x * 28.0 + u_out_k * 8.0, UV.y * 74.0)) * 0.15;

	float sweep_pos = (1.0 - UV.x) * 0.72 + abs(UV.y - 0.48) * 0.10 + ribbon * 0.22;
	float front = u_out_k * 1.28;
	float edge_dist = front - sweep_pos;

	// Subtle wind drift right along the dissolving golden sand frontier
	float drift = clamp(edge_dist + 0.10, 0.0, 0.25) * 0.22;
	vec2 wind_uv = UV + vec2(drift, -drift * 0.24);
	vec3 src = texture(TEXTURE, clamp(wind_uv, vec2(0.002), vec2(0.998))).rgb;

	float dissolved = smoothstep(-0.045, 0.055, edge_dist);
	float rim_band = exp(-abs(edge_dist) * 20.0) * (1.0 - smoothstep(0.86, 1.0, u_out_k));

	// Two layers of fine shimmering golden stardust motes & wind streaks trailing behind the wave!
	vec2 g1 = floor(vec2((UV.x + u_out_k * 0.32) * 380.0, (UV.y - u_out_k * 0.06) * 215.0));
	float r1 = astra_hash21(g1);
	float sparks_fine = step(0.91, r1) * exp(-max(0.0, edge_dist) * 6.0) * dissolved;

	vec2 g2 = floor(vec2((UV.x + u_out_k * 0.48) * 140.0, (UV.y - u_out_k * 0.08) * 165.0));
	vec2 f2 = fract(vec2((UV.x + u_out_k * 0.48) * 140.0, (UV.y - u_out_k * 0.08) * 165.0)) - 0.5;
	float r2 = astra_hash21(g2 + 37.0);
	float streak_mote = step(0.84, r2) * exp(-(f2.x * f2.x * 10.0 + f2.y * f2.y * 42.0)) * exp(-max(0.0, edge_dist) * 4.2) * dissolved;

	float sparks = clamp((sparks_fine + streak_mote * 1.25) * (1.0 - smoothstep(0.80, 1.0, u_out_k)), 0.0, 1.0);
	vec3 dust_col = mix(u_gold.rgb, u_accent.rgb, r1 * 0.50);
	vec3 col = src + mix(dust_col, vec3(1.0, 0.98, 0.90), 0.58) * rim_band * 1.55;
	col = mix(col, mix(dust_col, vec3(1.0), 0.48), sparks);

	float keep_alpha = (1.0 - dissolved) * (1.0 - smoothstep(0.88, 1.0, u_out_k));
	float final_alpha = clamp(max(keep_alpha, sparks * 0.95 + rim_band * 0.65), 0.0, 1.0);
	COLOR = vec4(col, final_alpha);
}
"""

# ---------------------------------------------------------------------------
# SHADER 4: CINEMA LENS POST-PROCESS (WARP PUNCH, CHROMATIC SPLIT, ANAMORPHIC BLOOM)
# ---------------------------------------------------------------------------
const SHADER_SOVEREIGN_LENS := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D u_screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 u_size = vec2(1920.0, 1080.0);
uniform float u_bloom = 0.16;
uniform float u_streak_h = 0.10;
uniform float u_split = 0.0008;
uniform float u_warp = 0.0;
uniform float u_vignette = 0.22;
uniform float u_seed = 0.0;
void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	float r2 = dot(d, d);
	vec2 uv = clamp(0.5 + d * (1.0 + u_warp * (r2 - 0.35)), vec2(0.001), vec2(0.999));
	vec2 off = d * u_split * (0.45 + r2 * 4.8);
	vec3 c = vec3(
		textureLod(u_screen, clamp(uv + off, vec2(0.001), vec2(0.999)), 0.0).r,
		textureLod(u_screen, uv, 0.0).g,
		textureLod(u_screen, clamp(uv - off, vec2(0.001), vec2(0.999)), 0.0).b
	);
	vec3 soft = textureLod(u_screen, uv, 3.0).rgb * 0.6 + textureLod(u_screen, uv, 5.0).rgb * 0.4;
	c += max(soft - 0.72, vec3(0.0)) * u_bloom * 1.5;

	vec3 h_st = (
		textureLod(u_screen, clamp(uv + vec2(0.042, 0.0), vec2(0.001), vec2(0.999)), 4.0).rgb +
		textureLod(u_screen, clamp(uv - vec2(0.042, 0.0), vec2(0.001), vec2(0.999)), 4.0).rgb
	) * 0.5;
	c += max(h_st - 0.70, vec3(0.0)) * u_streak_h;

	float n = fract(sin(dot(floor(SCREEN_UV * u_size / 2.0) + u_seed, vec2(12.9898, 78.233))) * 43758.5453);
	c += (n - 0.5) * 0.012;
	c *= 1.0 - u_vignette * r2;
	COLOR = vec4(c, 1.0);
}
"""

enum Phase { INIT, LOCK_ASCEND, VID_A, IMPACT, VID_C, HOLD, OUT, DONE }
enum SkipInput { NONE, MOUSE, KEY, GAMEPAD, TOUCH, ACTION, GAMEPAD_AXIS }

var _phase: int = Phase.INIT
var _t: float = 0.0
var _age: float = 0.0
var _tick_usec: int = 0
var _skipping: bool = false
var _skip_fade: float = 1.0

signal capture_finished
var _capturing: bool = false
var _capture_marks: Dictionary[CanvasItem, bool] = {}
var _capture_view: Viewport
var _held_skip_buttons: Dictionary = {}

var _vp: Vector2 = Vector2(1920, 1080)
var _cover_rect: Rect2 = Rect2(0, 0, 1920, 1080)
var _foe_feet_uv: Vector2 = Vector2(0.72, 0.68)
var _foe_center_uv: Vector2 = Vector2(0.72, 0.54)
var _foe_top_uv: float = 0.38
var _horizon_uv: float = 0.46

var _card_id: String = ""
var _card_title: String = "王权天降神罚"
var _accent_col: Color = ACCENT_SOVEREIGN
var _stats: Array = []
var _fx_tier_val: int = 1

var _fight_snap: Texture2D = null
var _foe_full_tex: Texture2D = null
var _has_foe: bool = false

var _sfx: Node = null
var _back: ColorRect = null
var _vid_a: VideoStreamPlayer = null
var _vid_c: VideoStreamPlayer = null
var _vid_loop: VideoStreamPlayer = null
var _fallback_a: TextureRect = null
var _fallback_end: TextureRect = null
var _has_vid_a: bool = false
var _has_vid_c: bool = false
var _has_vid_loop: bool = false
var _vid_a_started: bool = false
var _last_video_position := -1.0
var _video_stall_sec := 0.0

var _lock_rect: TextureRect = null
var _lock_mat: ShaderMaterial = null
var _lock_cues: Dictionary = {}

var _impact_rect: TextureRect = null
var _impact_mat: ShaderMaterial = null
var _impact_cues: Dictionary = {}
var _impact_pulse: float = 0.0

var _parallax_cam: Vector2 = Vector2.ZERO
var _fg_layer: Node2D = null
var _fg_motes: Array = []

var _ui_root: Node2D = null
var _ui_plate: Polygon2D = null
var _ui_plate_border: Polygon2D = null
var _ui_arc_outer: Polygon2D = null
var _ui_arc_inner: Polygon2D = null
var _ui_ticks: Array = []
var _ui_seal_ring: Polygon2D = null
var _ui_seal_star_lg: Polygon2D = null
var _ui_seal_star_sm: Polygon2D = null
var _ui_sub_lbl: Label = null
var _ui_title_lbl: Label = null
var _ui_rule_mid: Polygon2D = null
var _ui_stat_items: Array = []
var _ui_seps: Array = []
var _ui_prompt_lbl: Label = null

var _out_rect: TextureRect = null
var _out_mat: ShaderMaterial = null
var _out_feathers: Node2D = null
var _out_feather_list: Array = []

var _lens_rect: ColorRect = null
var _lens_mat: ShaderMaterial = null

func _get_setting(key: String, def_val: Variant) -> Variant:
	var root := get_tree().root if get_tree() != null else null
	if root != null and root.has_meta("astra_regent_settings"):
		var d = root.get_meta("astra_regent_settings")
		if typeof(d) == TYPE_DICTIONARY and d.has(key):
			return d[key]
	return def_val

func _resolve_accent(cid: String) -> Color:
	var lower := cid.to_lower()
	if VOID_IDS.has(lower):
		return ACCENT_VOID
	if CELESTIAL_IDS.has(lower):
		return ACCENT_CELESTIAL
	return ACCENT_SOVEREIGN

func _make_shader_mat(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code.replace("//HELPERS", GLSL_HELPERS)
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is Texture2D:
			return r
	return null

func _resolve_video(filename: String, packed_path: String) -> String:
	var exe_dir := OS.get_executable_path().get_base_dir()
	var ext_path := exe_dir.path_join("mods/AstraRegent/show").path_join(filename)
	if FileAccess.file_exists(ext_path):
		return ext_path
	if FileAccess.file_exists(packed_path):
		return packed_path
	return ""

func _apply_cover_16_9(ctrl: Control, overscan: float = 1.0) -> void:
	ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var sz := _cover_rect.size * overscan
	ctrl.position = (_vp - sz) * 0.5
	ctrl.size = sz
	ctrl.pivot_offset = sz * 0.5

func _make_video(path: String, do_loop: bool, overscan: float = 1.0) -> VideoStreamPlayer:
	if path == "":
		return null
	var st := VideoStreamTheora.new()
	st.file = path
	var v := VideoStreamPlayer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.expand = true
	v.loop = do_loop
	if "bus" in v:
		v.bus = &"SFX" if AudioServer.get_bus_index("SFX") >= 0 else &"Master"
	v.volume_db = -80.0
	v.stream = st
	v.visible = false
	_apply_cover_16_9(v, overscan)
	return v

func _sync_audio_volumes() -> void:
	var en := bool(_get_setting("enable_sfx", true))
	var vol_lin := clampf(float(_get_setting("sfx_volume", 85)) / 100.0, 0.05, 1.5)
	var fade := clampf(_skip_fade, 0.0, 1.0)
	if _phase == Phase.OUT:
		fade = minf(fade, clampf(1.0 - _t / 0.42, 0.0, 1.0))

	var active := en and fade > 0.01
	var base_db := linear_to_db(vol_lin * maxf(0.001, fade)) - 2.0 if active else -80.0

	if _vid_a != null:
		if _phase == Phase.LOCK_ASCEND:
			var swell := clampf((_t - 0.25) / 0.37, 0.01, 1.0)
			_vid_a.volume_db = (base_db + linear_to_db(swell)) if active else -80.0
		elif _phase == Phase.VID_A:
			_vid_a.volume_db = base_db if active else -80.0
		else:
			_vid_a.volume_db = -80.0

	if _vid_c != null:
		_vid_c.volume_db = (base_db - 2.5) if (_phase == Phase.VID_C and active) else -80.0

	if _vid_loop != null:
		_vid_loop.volume_db = (base_db - 3.5) if (_phase == Phase.HOLD and active) else -80.0

	if _sfx != null and _skipping and "_players" in _sfx:
		for pl in _sfx._players:
			if pl is AudioStreamPlayer and pl.playing and fade <= 0.02:
				pl.stop()

func _play_sfx(sfx_name: String, db_off: float = -2.5, jitter: float = 0.02) -> void:
	if _sfx != null and not _skipping and _sfx.has_method("play"):
		_sfx.call("play", sfx_name, db_off, jitter)

func _make_poly(parent: Node, col: Color) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.color = col
	poly.antialiased = true
	poly.visible = false
	parent.add_child(poly)
	return poly

func _slab(poly: Polygon2D, a: Vector2, b: Vector2, wa: float, wb: float) -> void:
	var diff := b - a
	if diff.length_squared() < 0.01:
		return
	var n := diff.normalized().orthogonal()
	poly.polygon = PackedVector2Array([a - n * wa, b - n * wb, b + n * wb, a + n * wa])

func _spark4(poly: Polygon2D, at: Vector2, r: float, turn: float = 0.0, thin: float = 0.15) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(at + Vector2.from_angle(TAU * float(i) / 8.0 + turn) * (r if i % 2 == 0 else r * thin))
	poly.polygon = pts

func _arc_band_poly(poly: Polygon2D, center: Vector2, r_in: float, r_out: float, a0: float, a1: float, segs: int = 28) -> void:
	var pts := PackedVector2Array()
	for i in segs + 1:
		var ang := lerpf(a0, a1, float(i) / float(segs))
		pts.append(center + Vector2.from_angle(ang) * r_out)
	for i in range(segs, -1, -1):
		var ang := lerpf(a0, a1, float(i) / float(segs))
		pts.append(center + Vector2.from_angle(ang) * r_in)
	poly.polygon = pts

func _diamond_poly(poly: Polygon2D, at: Vector2, rx: float, ry: float) -> void:
	poly.polygon = PackedVector2Array([
		at + Vector2(0, -ry), at + Vector2(rx, 0), at + Vector2(0, ry), at + Vector2(-rx, 0)
	])

func _exit_tree() -> void:
	_restore_capture_state()

func _ready() -> void:
	hide()
	set_process_input(false)
	set_process(false)
	get_window().focus_exited.connect(_on_focus_exited)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	get_viewport().size_changed.connect(_update_layout)

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		return
	for button: Vector3i in _held_skip_buttons.keys():
		if button.x in [SkipInput.GAMEPAD, SkipInput.GAMEPAD_AXIS] and button.y == device:
			_held_skip_buttons.erase(button)
	if _phase == Phase.DONE and _held_skip_buttons.is_empty():
		queue_free()

func _on_focus_exited() -> void:
	_held_skip_buttons.clear()
	if _phase == Phase.DONE:
		queue_free()

func _finish() -> void:
	_phase = Phase.DONE
	hide()
	set_process(false)
	for v in [_vid_a, _vid_c, _vid_loop]:
		if v != null and v.is_playing():
			v.stop()
	if _sfx != null:
		for player in _sfx._players:
			player.stop()
	if _held_skip_buttons.is_empty():
		queue_free()

func cancel_forecast() -> void:
	_restore_capture_state()
	_finish()

func _restore_capture_state() -> void:
	for item in _capture_marks.keys():
		if is_instance_valid(item):
			RenderingServer.canvas_item_set_visibility_layer(item.get_canvas_item(), item.visibility_layer)
	_capture_marks.clear()
	if is_instance_valid(_capture_view):
		_capture_view.canvas_cull_mask &= ~UI_CAPTURE_BIT
	_capture_view = null

func _update_layout() -> void:
	_vp = get_viewport().get_visible_rect().size
	if _vp.x < 100.0 or _vp.y < 100.0:
		_vp = Vector2(1920.0, 1080.0)
	var target_aspect := 16.0 / 9.0
	var vp_aspect := _vp.x / maxf(1.0, _vp.y)
	var csz := Vector2(_vp.x, _vp.x / target_aspect) if vp_aspect > target_aspect else Vector2(_vp.y * target_aspect, _vp.y)
	_cover_rect = Rect2((_vp - csz) * 0.5, csz)
	if _lens_rect == null:
		return
	for control in [_back, _lock_rect, _out_rect, _lens_rect]:
		control.size = _vp
	_impact_rect.position = -_vp * 0.06
	_impact_rect.size = _vp * 1.12
	for material in [_lock_mat, _impact_mat, _out_mat]:
		material.set_shader_parameter("u_aspect", vp_aspect)
	for video in [_vid_a, _fallback_a]:
		if video != null:
			_apply_cover_16_9(video)
	for video in [_vid_c, _vid_loop, _fallback_end]:
		if video != null:
			_apply_cover_16_9(video, AFTERMATH_SCALE)

func prepare(show_info: Dictionary, bodies: Array, ui_hide: Array = []) -> void:
	_update_layout()
	var actor_feet: Vector2 = show_info.get("actor_feet", Vector2(_vp.x * 0.28, _vp.y * 0.68))
	var foe_feet: Vector2 = show_info.get("foe_feet", Vector2(_vp.x * 0.72, _vp.y * 0.68))
	var foe_center: Vector2 = show_info.get("foe_center", foe_feet - Vector2(0.0, 140.0))
	var foe_height: float = maxf(60.0, float(show_info.get("foe_height", 260.0)))

	_foe_feet_uv = Vector2(clampf(foe_feet.x / _vp.x, 0.25, 0.90), clampf(foe_feet.y / _vp.y, 0.36, 0.88))
	_foe_center_uv = Vector2(clampf(foe_center.x / _vp.x, 0.25, 0.90), clampf(foe_center.y / _vp.y, 0.24, 0.80))
	_foe_top_uv = clampf(_foe_feet_uv.y - (foe_height / maxf(1.0, _vp.y)), 0.12, _foe_feet_uv.y - 0.08)
	_horizon_uv = clampf(minf(actor_feet.y, foe_feet.y) / _vp.y - 0.19, 0.28, 0.56)

	if DisplayServer.get_name() == "headless":
		return

	_capturing = true
	await _capture_clean_battle_and_enemy(bodies, ui_hide)
	_capturing = false
	capture_finished.emit()

func _capture_viewport(top: Viewport, mask: int, transparent: bool) -> SubViewport:
	var capture := SubViewport.new()
	capture.size = Vector2i(_vp)
	capture.disable_3d = true
	capture.transparent_bg = transparent
	capture.canvas_cull_mask = mask
	capture.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(capture)
	capture.world_2d = top.find_world_2d()
	capture.canvas_transform = top.canvas_transform
	capture.global_canvas_transform = top.global_canvas_transform
	return capture

func _attach_capture_layer(capture: SubViewport, canvas_layer: CanvasLayer) -> void:
	var viewport_rid := capture.get_viewport_rid()
	var canvas := canvas_layer.get_canvas()
	RenderingServer.viewport_attach_canvas(viewport_rid, canvas)
	RenderingServer.viewport_set_canvas_transform(viewport_rid, canvas, canvas_layer.get_final_transform())
	RenderingServer.viewport_set_canvas_stacking(viewport_rid, canvas, canvas_layer.layer, canvas_layer.get_index())

func _capture_clean_battle_and_enemy(bodies: Array, ui_hide: Array) -> void:
	var top := get_viewport()
	if top == null:
		return

	# Render separate one-frame views so the on-screen HUD keeps its real visibility and focus.
	var visible_mask := top.canvas_cull_mask
	for b in bodies:
		if not is_instance_valid(b) or not b is CanvasItem or b.get_viewport() != top:
			continue
		var branch: Array[Node] = b.find_children("*", "CanvasItem", true, false)
		var ancestor: Node = b
		while ancestor != null and not (ancestor is CanvasLayer or ancestor is Viewport):
			if ancestor is CanvasItem:
				branch.append(ancestor)
			ancestor = ancestor.get_parent()
		for item: CanvasItem in branch:
			if item.get_viewport() == top and (item.visibility_layer & visible_mask) != 0:
				RenderingServer.canvas_item_set_visibility_layer(item.get_canvas_item(), item.visibility_layer | SHAPE_BIT)
				_capture_marks[item] = true

	if (visible_mask & UI_CAPTURE_BIT) == 0 and not ui_hide.is_empty():
		_capture_view = top
		top.canvas_cull_mask |= UI_CAPTURE_BIT
	for branch_root in ui_hide:
		if not is_instance_valid(branch_root) or not branch_root is Node:
			continue
		var branch: Array[Node] = branch_root.find_children("*", "CanvasItem", true, false)
		if branch_root is CanvasItem:
			branch.append(branch_root)
		for item: CanvasItem in branch:
			if item.get_viewport() == top and (item.visibility_layer & visible_mask) != 0:
				RenderingServer.canvas_item_set_visibility_layer(item.get_canvas_item(), UI_CAPTURE_BIT)
				_capture_marks[item] = true

	var battle := _capture_viewport(top, visible_mask & ~UI_CAPTURE_BIT & ~SHAPE_BIT, top.transparent_bg)
	var foe := _capture_viewport(top, SHAPE_BIT, true) if not bodies.is_empty() else null
	for node in top.find_children("*", "CanvasLayer", true, false):
		var overlay := node as CanvasLayer
		if overlay == self or not overlay.visible:
			continue
		var host := overlay.custom_viewport if overlay.custom_viewport != null else overlay.get_viewport()
		if host == top:
			_attach_capture_layer(battle, overlay)
			if foe != null:
				_attach_capture_layer(foe, overlay)
	await RenderingServer.frame_post_draw

	if _phase != Phase.DONE and is_inside_tree() and not is_queued_for_deletion():
		var backdrop := battle.get_texture().get_image()
		if backdrop != null and not backdrop.is_empty():
			_fight_snap = ImageTexture.create_from_image(backdrop)
		if foe != null:
			var silhouette := foe.get_texture().get_image()
			if silhouette != null and not silhouette.is_empty():
				_ingest_enemy_silhouette(silhouette)
	_restore_capture_state()
	battle.queue_free()
	if foe != null:
		foe.queue_free()

func _ingest_enemy_silhouette(img: Image) -> void:
	var small := img.duplicate()
	small.resize(96, 54, Image.INTERPOLATE_BILINEAR)
	var count := 0
	for y in 54:
		for x in 96:
			if small.get_pixel(x, y).a > 0.24:
				count += 1
	if count < 5 or count > 96 * 54 * 6 / 10:
		return

	var bounds := img.get_used_rect()
	if bounds.size.x <= 4 or bounds.size.y <= 4:
		return
	var iw := float(maxi(1, img.get_width()))
	var ih := float(maxi(1, img.get_height()))
	_foe_center_uv = Vector2(
		clampf((float(bounds.position.x) + float(bounds.size.x) * 0.5) / iw, 0.20, 0.90),
		clampf((float(bounds.position.y) + float(bounds.size.y) * 0.5) / ih, 0.20, 0.80)
	)
	_foe_feet_uv = Vector2(
		_foe_center_uv.x,
		clampf(float(bounds.end.y) / ih, 0.34, 0.90)
	)
	_foe_top_uv = clampf(float(bounds.position.y) / ih, 0.10, _foe_feet_uv.y - 0.08)
	_foe_full_tex = ImageTexture.create_from_image(img)
	_has_foe = true

func start(show_info: Dictionary, _tier_mul: float) -> void:
	if _phase == Phase.DONE or is_queued_for_deletion():
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	show()
	set_process_input(true)
	_fx_tier_val = clampi(int(_get_setting("fx_tier", 1)), 0, 2)
	_card_id = str(show_info.get("card_id", ""))
	_accent_col = _resolve_accent(_card_id)
	_card_title = str(show_info.get("card_title", ""))
	if _card_title == "":
		_card_title = "王权天降神罚"

	if _stats.is_empty():
		update_settled_stats(show_info)
	if _capturing:
		await capture_finished
	if _phase == Phase.DONE or is_queued_for_deletion():
		return

	set_process(true)
	_build_scene()
	_warm_shaders()
	_tick_usec = Time.get_ticks_usec()
	_go(Phase.LOCK_ASCEND)

func update_settled_stats(show_info: Dictionary) -> void:
	var dmg := maxi(0, int(show_info.get("damage", 0)))
	var overkill := maxi(0, int(show_info.get("overkill", 0)))
	var hits := maxi(1, int(show_info.get("hits", 1)))
	var turn_num := maxi(1, int(show_info.get("round", 1)))
	var dmg_en := "DAMAGE" if hits <= 1 else ("DAMAGE · %d HITS" % hits)

	_stats = [
		["致死伤害", dmg_en, dmg],
		["溢出神罚", "OVERKILL", overkill],
		["征战回合", "TURN", turn_num],
	]

	if not _ui_stat_items.is_empty():
		_ui_stat_items[0]["en"].text = dmg_en
		if _phase == Phase.HOLD:
			_apply_armillary_ui(_t)

func _warm_shaders() -> void:
	# Touch shader materials before frame 1 so D3D12/Vulkan/OpenGL compiles zero pipelines mid-impact!
	var mats: Array[ShaderMaterial] = [_lock_mat, _impact_mat, _out_mat, _lens_mat]
	for m in mats:
		if m != null and m.shader != null:
			var _rid: RID = m.shader.get_rid()

func _build_scene() -> void:
	var sfx_script = load(SFX_SCRIPT_PATH)
	if sfx_script != null:
		_sfx = sfx_script.new()
		add_child(_sfx)

	# 0. Royal midnight-indigo backstop (blocks any mouse clicks from leaking onto combat/rewards beneath)
	_back = ColorRect.new()
	_back.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_back.size = _vp
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.color = COL_INK
	add_child(_back)

	# 1. 1080p Full-Color Video Layers (a.ogv, loop.ogv with 1.045x overscan for 2.5D parallax, c.ogv)
	_vid_a = _make_video(_resolve_video("a.ogv", VID_A_PACKED), false, 1.0)
	if _vid_a != null:
		_has_vid_a = true
		add_child(_vid_a)
	else:
		_fallback_a = TextureRect.new()
		_fallback_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fallback_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fallback_a.stretch_mode = TextureRect.STRETCH_SCALE
		_fallback_a.texture = _load_tex(FALLBACK_A_TEX)
		_fallback_a.visible = false
		_apply_cover_16_9(_fallback_a, 1.0)
		add_child(_fallback_a)

	# The bridge ends on loop frame zero. Both clips must share the same framing.
	_vid_loop = _make_video(_resolve_video("loop.ogv", VID_LOOP_PACKED), true, AFTERMATH_SCALE)
	if _vid_loop != null:
		_has_vid_loop = true
		add_child(_vid_loop)

	_fallback_end = TextureRect.new()
	_fallback_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback_end.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fallback_end.stretch_mode = TextureRect.STRETCH_SCALE
	_fallback_end.texture = _load_tex(FALLBACK_END_TEX)
	_fallback_end.visible = false
	_apply_cover_16_9(_fallback_end, AFTERMATH_SCALE)
	add_child(_fallback_end)

	_vid_c = _make_video(_resolve_video("c.ogv", VID_C_PACKED), false, AFTERMATH_SCALE)
	if _vid_c != null:
		_has_vid_c = true
		add_child(_vid_c)

	# 2. Foreground 2.5D Parallax Embers & Feathers Layer (active during HOLD)
	_build_foreground_parallax_motes()

	# 3. Act 1 Overlay: 3D Perspective Armillary Lock-On & Skyward Whip-Ascent
	var dummy_im := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	dummy_im.fill(Color(0, 0, 0, 0))
	var dummy_tex := ImageTexture.create_from_image(dummy_im)
	var battle_tex: Texture2D = _fight_snap if _fight_snap != null else _load_tex(FALLBACK_END_TEX)
	var foe_tex: Texture2D = _foe_full_tex if _has_foe else dummy_tex

	_lock_mat = _make_shader_mat(SHADER_LOCK_ASCEND)
	_lock_mat.set_shader_parameter("u_prog", 0.0)
	_lock_mat.set_shader_parameter("u_aspect", _vp.x / maxf(1.0, _vp.y))
	_lock_mat.set_shader_parameter("u_foe_feet", _foe_feet_uv)
	_lock_mat.set_shader_parameter("u_foe_center", _foe_center_uv)
	_lock_mat.set_shader_parameter("u_horizon", _horizon_uv)
	_lock_mat.set_shader_parameter("u_has_foe", 1.0 if _has_foe else 0.0)
	_lock_mat.set_shader_parameter("u_battle_tex", battle_tex)
	_lock_mat.set_shader_parameter("u_foe_tex", foe_tex)
	_lock_mat.set_shader_parameter("u_gold", COL_GOLD)
	_lock_mat.set_shader_parameter("u_accent", _accent_col)

	_lock_rect = TextureRect.new()
	_lock_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_lock_rect.size = _vp
	_lock_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lock_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_lock_rect.texture = battle_tex
	_lock_rect.material = _lock_mat
	_lock_rect.visible = false
	add_child(_lock_rect)

	# 4. Act 3 Overlay: 2-Beat Heavy Guillotine Impact, Squash, 3D Crater & Stardust Vaporization
	var sword_tex: Texture2D = _load_tex(SOVEREIGN_BLADE_TEX)
	_impact_mat = _make_shader_mat(SHADER_GUILLOTINE_IMPACT)
	_impact_mat.set_shader_parameter("u_aspect", _vp.x / maxf(1.0, _vp.y))
	_impact_mat.set_shader_parameter("u_foe_feet", _foe_feet_uv)
	_impact_mat.set_shader_parameter("u_foe_center", _foe_center_uv)
	_impact_mat.set_shader_parameter("u_foe_top", _foe_top_uv)
	_impact_mat.set_shader_parameter("u_horizon", _horizon_uv)
	_impact_mat.set_shader_parameter("u_has_foe", 1.0 if _has_foe else 0.0)
	_impact_mat.set_shader_parameter("u_battle_tex", battle_tex)
	_impact_mat.set_shader_parameter("u_foe_tex", foe_tex)
	_impact_mat.set_shader_parameter("u_sword_tex", sword_tex if sword_tex != null else dummy_tex)
	_impact_mat.set_shader_parameter("u_has_sword_tex", 1.0 if sword_tex != null else 0.0)
	_impact_mat.set_shader_parameter("u_gold", COL_GOLD)
	_impact_mat.set_shader_parameter("u_accent", _accent_col)
	_impact_mat.set_shader_parameter("u_ink", COL_INK)

	_impact_rect = TextureRect.new()
	_impact_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_impact_rect.position = -_vp * 0.06
	_impact_rect.size = _vp * 1.12
	_impact_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_impact_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_impact_rect.texture = battle_tex
	_impact_rect.material = _impact_mat
	_impact_rect.visible = false
	add_child(_impact_rect)

	# 5. Act 5 Overlay: Distant Sword Pillar Stardust & Sweeping Feather Dissolution
	_out_mat = _make_shader_mat(SHADER_STARDUST_OUT)
	_out_mat.set_shader_parameter("u_aspect", _vp.x / maxf(1.0, _vp.y))
	_out_mat.set_shader_parameter("u_gold", COL_GOLD)
	_out_mat.set_shader_parameter("u_accent", _accent_col)
	_out_rect = TextureRect.new()
	_out_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_out_rect.size = _vp
	_out_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_out_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_out_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_out_rect.material = _out_mat
	_out_rect.visible = false
	add_child(_out_rect)

	_build_out_feathers()

	# 6. Sovereign Cinema Lens Post-Process (sits under the Armillary Decree UI so typography stays razor-sharp!)
	_lens_mat = _make_shader_mat(SHADER_SOVEREIGN_LENS)
	_lens_mat.set_shader_parameter("u_size", _vp)
	_lens_rect = ColorRect.new()
	_lens_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_lens_rect.size = _vp
	_lens_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens_rect.material = _lens_mat
	add_child(_lens_rect)

	# 7. Act 4 Asymmetric Curved "皇家浑天星轨圣诏" Decree UI
	_build_armillary_decree_ui()

func _build_foreground_parallax_motes() -> void:
	_fg_layer = Node2D.new()
	_fg_layer.visible = false
	add_child(_fg_layer)

	var f_tex := _load_tex(FEATHER_TEX)
	var s_tex := _load_tex(STAR4_TEX)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	for i in 14:
		var sp := Sprite2D.new()
		var is_feather := (i % 3 == 0) and f_tex != null
		sp.texture = f_tex if is_feather else s_tex
		if not is_feather:
			sp.material = add_mat
		var seed_a := fposmod(float(i) * 0.6180339 + 0.17, 1.0)
		var seed_b := fposmod(float(i) * 0.3819660 + 0.41, 1.0)
		sp.modulate = COL_CREAM if is_feather else (COL_GOLD if i % 2 == 0 else _accent_col)
		_fg_layer.add_child(sp)
		_fg_motes.append({
			"sp": sp,
			"feather": is_feather,
			"x0": 0.12 + 0.82 * seed_a,
			"y0": 0.14 + 0.80 * seed_b,
			"depth": 18.0 + 26.0 * seed_a,
			"speed": 0.025 + 0.035 * seed_b,
			"scale": (0.22 + 0.20 * seed_b) if is_feather else (0.10 + 0.14 * seed_a),
			"phase": float(i) * 1.37
		})

func _build_out_feathers() -> void:
	_out_feathers = Node2D.new()
	_out_feathers.visible = false
	add_child(_out_feathers)

	var f_tex := _load_tex(FEATHER_TEX)
	var s_tex := _load_tex(STAR4_TEX)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	for i in 18:
		var sp := Sprite2D.new()
		var is_f := (i % 2 == 0) and f_tex != null
		sp.texture = f_tex if is_f else s_tex
		if not is_f:
			sp.material = add_mat
		var r1 := fposmod(float(i) * 0.6180339 + 0.11, 1.0)
		var r2 := fposmod(float(i) * 0.4142135 + 0.29, 1.0)
		sp.modulate = COL_CREAM if is_f else (COL_GOLD if i % 3 != 0 else _accent_col)
		_out_feathers.add_child(sp)
		_out_feather_list.append({
			"sp": sp,
			"r1": r1,
			"r2": r2,
			"sc": (0.28 + 0.28 * r2) if is_f else (0.14 + 0.20 * r1)
		})

func _make_label(font, px: int, col: Color, outline: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", COL_INK)
		l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = align
	l.visible = false
	_ui_root.add_child(l)
	return l

func _build_armillary_decree_ui() -> void:
	_ui_root = Node2D.new()
	_ui_root.visible = false
	add_child(_ui_root)

	var f_zh = load(FONT_ZH) if ResourceLoader.exists(FONT_ZH) else null
	var f_en = load(FONT_EN) if ResourceLoader.exists(FONT_EN) else null

	_ui_plate = _make_poly(_ui_root, Color(0.016, 0.024, 0.078, 0.84))
	_ui_plate_border = _make_poly(_ui_root, COL_GOLD)
	_ui_arc_outer = _make_poly(_ui_root, COL_GOLD)
	_ui_arc_inner = _make_poly(_ui_root, _accent_col)
	_ui_rule_mid = _make_poly(_ui_root, COL_GOLD)

	for i in 9:
		_ui_ticks.append(_make_poly(_ui_root, COL_GOLD if i % 2 == 0 else _accent_col))

	_ui_seal_ring = _make_poly(_ui_root, _accent_col)
	_ui_seal_star_lg = _make_poly(_ui_root, COL_GOLD)
	_ui_seal_star_sm = _make_poly(_ui_root, COL_CREAM)

	_ui_sub_lbl = _make_label(f_en, 16, _accent_col.lerp(COL_GOLD, 0.5), 4, HORIZONTAL_ALIGNMENT_LEFT)
	_ui_sub_lbl.text = "SOVEREIGN JUDGEMENT  //  王权神罚圣诏"

	_ui_title_lbl = _make_label(f_zh, 52, COL_CREAM, 10, HORIZONTAL_ALIGNMENT_LEFT)
	_ui_title_lbl.text = _card_title

	for i in 3:
		var lbl := _make_label(f_zh, 21, COL_SILVER, 4, HORIZONTAL_ALIGNMENT_LEFT)
		var en := _make_label(f_en, 13, _accent_col.lerp(COL_GOLD, 0.45), 3, HORIZONTAL_ALIGNMENT_LEFT)
		var num := _make_label(f_en, 42, COL_GOLD_BRIGHT if i == 0 else COL_GOLD, 7, HORIZONTAL_ALIGNMENT_LEFT)
		if i < _stats.size():
			lbl.text = str(_stats[i][0])
			en.text = str(_stats[i][1])
		_ui_stat_items.append({"lbl": lbl, "en": en, "num": num})

	for _i in 2:
		_ui_seps.append(_make_poly(_ui_root, _accent_col.lerp(COL_GOLD, 0.55)))

	_ui_prompt_lbl = _make_label(f_zh, 18, Color(0.95, 0.93, 1.0, 0.88), 4, HORIZONTAL_ALIGNMENT_RIGHT)
	_ui_prompt_lbl.text = "点击继续 · 空格 / Enter / 手柄 A  ·  CONTINUE"

func _hide_all_stages() -> void:
	for n in [_vid_a, _vid_c, _vid_loop, _fallback_a, _fallback_end, _lock_rect, _impact_rect, _out_rect, _out_feathers, _fg_layer, _ui_root]:
		if n != null:
			n.visible = false

func _go(next_phase: int) -> void:
	if _phase == Phase.DONE:
		return

	var out_snap: Texture2D = null
	if next_phase == Phase.OUT:
		var vt := get_viewport().get_texture()
		if DisplayServer.get_name() != "headless" and vt != null:
			var im := vt.get_image()
			if im != null and not im.is_empty():
				out_snap = ImageTexture.create_from_image(im)
		if out_snap == null and _has_vid_loop and _vid_loop != null and _vid_loop.get_video_texture() != null:
			out_snap = _vid_loop.get_video_texture()
		if out_snap == null:
			out_snap = _load_tex(FALLBACK_END_TEX)

	if next_phase != Phase.LOCK_ASCEND and next_phase != Phase.VID_A:
		if _vid_a != null and _vid_a.is_playing():
			_vid_a.stop()
	if next_phase != Phase.VID_C:
		if _vid_c != null and _vid_c.is_playing():
			_vid_c.stop()
	if next_phase != Phase.VID_C and next_phase != Phase.HOLD:
		if _vid_loop != null and _vid_loop.is_playing():
			_vid_loop.stop()

	_phase = next_phase
	_t = 0.0
	_last_video_position = -1.0
	_video_stall_sec = 0.0

	match next_phase:
		Phase.LOCK_ASCEND:
			_hide_all_stages()
			_back.visible = true
			_back.color = COL_INK
			_lock_cues.clear()
			# Pre-start a.ogv underneath so vertical whip-ascent reveals Astra high on her throne with zero black gap!
			if _has_vid_a and _vid_a != null:
				_vid_a.visible = true
				_vid_a.play()
				_vid_a_started = true
			elif _fallback_a != null:
				_fallback_a.visible = true

			if _fight_snap != null and _lock_rect != null:
				_lock_rect.visible = true
				_lock_mat.set_shader_parameter("u_prog", 0.0)
				_play_sfx("show_v5_lock", -1.5, 0.02)
			else:
				_go(Phase.VID_A)

		Phase.VID_A:
			if _lock_rect != null:
				_lock_rect.visible = false
			_back.visible = true
			_back.color = COL_INK
			if _has_vid_a and _vid_a != null:
				_vid_a.visible = true
				if not _vid_a_started:
					_vid_a.play()
					_vid_a_started = true
			elif _fallback_a != null:
				_fallback_a.visible = true

		Phase.IMPACT:
			_hide_all_stages()
			_back.visible = true
			_back.color = COL_INK
			_impact_cues.clear()
			_impact_pulse = 0.0
			_impact_rect.visible = true
			_apply_guillotine_impact(0.0)

		Phase.VID_C:
			_hide_all_stages()
			_back.visible = true
			_back.color = COL_INK
			# Keep the matching still underneath the bridge, without advancing the loop.
			if _fallback_end != null:
				_fallback_end.visible = true

			if _has_vid_c and _vid_c != null:
				_vid_c.visible = true
				_vid_c.play()
			else:
				_go(Phase.HOLD)
				return

		Phase.HOLD:
			_impact_rect.visible = false
			if _vid_c != null:
				_vid_c.visible = false
			_back.visible = true
			_back.color = COL_INK
			if _has_vid_loop and _vid_loop != null:
				_vid_loop.visible = true
				_vid_loop.play()
			elif _fallback_end != null:
				_fallback_end.visible = true
			_fg_layer.visible = _fx_tier_val > 0
			_ui_root.visible = true
			_ui_root.modulate = Color(1, 1, 1, 1)
			_apply_hold_parallax(0.0, 0.016)
			_apply_armillary_ui(0.0)
			_play_sfx("show_v5_stamp", -2.0, 0.01)

		Phase.OUT:
			_hide_all_stages()
			# Hide solid backstop so the real STS2 rewards screen shines straight through the dissolving stardust!
			_back.visible = false
			if out_snap != null and _out_rect != null:
				_out_rect.texture = out_snap
				_out_rect.visible = true
				_out_mat.set_shader_parameter("u_out_k", 0.0)
				_out_feathers.visible = true
				_apply_out_feathers(0.0)
				_play_sfx("show_v5_out", -2.0, 0.02)
			else:
				_finish()

		Phase.DONE:
			_finish()

	_sync_audio_volumes()

func _clip_finished(player: VideoStreamPlayer, dt: float, startup_sec: float) -> bool:
	var position := player.stream_position
	var length := player.get_stream_length()
	if length > 0.3 and position >= length - 0.06:
		return true
	if _t > startup_sec and not player.is_playing():
		return true
	# A longer external clip can keep playing. Only abandon a decoder that stopped advancing.
	if position > _last_video_position:
		_last_video_position = position
		_video_stall_sec = 0.0
	else:
		_video_stall_sec += dt
	return _video_stall_sec >= 2.0

func _process(_delta: float) -> void:
	if _phase == Phase.INIT or _phase == Phase.DONE:
		return

	var now := Time.get_ticks_usec()
	var dt := clampf(float(now - _tick_usec) / 1000000.0, 0.0, 0.08) if _tick_usec > 0 else 0.016
	_tick_usec = now
	_t += dt
	_age += dt

	if _skipping:
		_skip_fade = maxf(0.0, _skip_fade - dt * 4.5)

	var even := 1.0 / maxf(Engine.time_scale, 0.05)
	for v in [_vid_a, _vid_c, _vid_loop]:
		if v != null and "speed_scale" in v:
			v.speed_scale = even

	match _phase:
		Phase.LOCK_ASCEND:
			if _t >= 0.22 and not _lock_cues.has("ascend"):
				_lock_cues["ascend"] = true
				_play_sfx("show_v5_ascend", -2.0, 0.02)
			var lp := clampf(_t / T_LOCK_ASCEND, 0.0, 1.0)
			if _lock_mat != null:
				_lock_mat.set_shader_parameter("u_prog", lp)
			if lp >= 1.0:
				_go(Phase.VID_A)

		Phase.VID_A:
			if _has_vid_a and _vid_a != null:
				if _clip_finished(_vid_a, dt, 0.35):
					_go(Phase.IMPACT)
			else:
				if _t >= 1.10:
					_go(Phase.IMPACT)

		Phase.IMPACT:
			_apply_guillotine_impact(_t)
			if _t >= T_IMPACT:
				_go(Phase.VID_C if _has_vid_c else Phase.HOLD)

		Phase.VID_C:
			if _has_vid_c and _vid_c != null:
				if _clip_finished(_vid_c, dt, 0.25):
					_go(Phase.HOLD)
			else:
				_go(Phase.HOLD)

		Phase.HOLD:
			_apply_hold_parallax(_t, dt)
			_apply_armillary_ui(_t)
			if _t >= T_HOLD_MAX:
				_go(Phase.OUT)

		Phase.OUT:
			var ok := clampf(_t / T_OUT, 0.0, 1.0)
			_out_mat.set_shader_parameter("u_out_k", ok)
			_apply_out_feathers(ok)
			if ok >= 1.0:
				_go(Phase.DONE)

	_sync_audio_volumes()
	_apply_lens()

func _apply_guillotine_impact(sec: float) -> void:
	# Frame-accurate audio triggers synchronized with exact visual collision & tectonic breakthrough!
	if sec >= T_HIT_CONTACT and not _impact_cues.has("slam"):
		_impact_cues["slam"] = true
		_play_sfx("show_v5_slam_hit", 0.0, 0.01)
	if sec >= T_BREAKTHROUGH and not _impact_cues.has("shatter"):
		_impact_cues["shatter"] = true
		_play_sfx("show_v5_earth_shatter", 0.0, 0.01)

	var blade_drop := 0.0
	var impact_mode := 0.0
	var squash := 0.0
	var grind := 0.0
	var crater := 0.0
	var pillar := 0.0
	var vaporize := 0.0
	var glare_out := 0.0
	var zoom := 1.22

	if sec < T_HIT_CONTACT:
		# Supersonic vertical plunge onto enemy crown
		blade_drop = clampf(sec / T_HIT_CONTACT, 0.0, 1.0)
		zoom = lerpf(1.14, 1.24, blade_drop)
	elif sec < T_BREAKTHROUGH:
		# BEAT 1 (0.07..0.42s): Connection! 3 Sakuga Impact Frames + 6-frame Hitstop + Vertical Enemy Squash!
		blade_drop = 1.0
		var b1 := (sec - T_HIT_CONTACT) / (T_BREAKTHROUGH - T_HIT_CONTACT)
		squash = 0.85 + 0.15 * sin(b1 * PI * 0.5)
		grind = 1.0
		zoom = 1.30 - 0.03 * b1

		# 3 crisp Sakuga Impact Frames (0.070..0.104, 0.104..0.138, 0.138..0.172); Soft tier uses non-white Mode 3
		if sec < T_HIT_CONTACT + 0.034:
			impact_mode = 3.0 if _fx_tier_val == 0 else 1.0
		elif sec < T_HIT_CONTACT + 0.068:
			impact_mode = 3.0 if _fx_tier_val == 0 else 2.0
		elif sec < T_HIT_CONTACT + 0.102:
			impact_mode = 3.0
	else:
		# BEAT 2 (0.42..1.68s): Breakthrough! Blade slams into earth, 3D crater collapses, towering pillar vaporizes enemy!
		var b2 := clampf((sec - T_BREAKTHROUGH) / (T_IMPACT - T_BREAKTHROUGH), 0.0, 1.0)
		blade_drop = 1.0 + clampf(b2 / 0.08, 0.0, 1.0)
		squash = 1.0
		grind = maxf(0.0, 1.0 - b2 * 5.0)

		# 1-frame breakthrough flash snap at 0.42..0.455s
		if sec < T_BREAKTHROUGH + 0.035 and _fx_tier_val > 0:
			impact_mode = 1.0

		crater = 1.0 - pow(1.0 - clampf(b2 / 0.72, 0.0, 1.0), 2.4)
		pillar = sin(clampf(b2 / 0.92, 0.0, 1.0) * PI * 0.82)
		pillar = clampf(pillar * 1.15, 0.0, 1.0)
		vaporize = clampf((b2 - 0.04) / 0.68, 0.0, 1.0)
		glare_out = smoothstep(0.76, 1.0, b2)
		zoom = lerpf(1.34, 1.16, 1.0 - pow(1.0 - b2, 2.2))

	_impact_pulse = maxf(
		clampf(1.0 - (sec - T_HIT_CONTACT) / 0.24, 0.0, 1.0) if sec >= T_HIT_CONTACT else 0.0,
		clampf(1.0 - (sec - T_BREAKTHROUGH) / 0.34, 0.0, 1.0) if sec >= T_BREAKTHROUGH else 0.0
	)

	_impact_mat.set_shader_parameter("u_blade_drop", blade_drop)
	_impact_mat.set_shader_parameter("u_impact_mode", impact_mode)
	_impact_mat.set_shader_parameter("u_squash", squash)
	_impact_mat.set_shader_parameter("u_grind", grind)
	_impact_mat.set_shader_parameter("u_crater", crater)
	_impact_mat.set_shader_parameter("u_pillar", pillar)
	_impact_mat.set_shader_parameter("u_vaporize", vaporize)
	_impact_mat.set_shader_parameter("u_glare_out", glare_out)
	_impact_mat.set_shader_parameter("u_zoom", zoom)
	_impact_mat.set_shader_parameter("u_time", sec)

	# Heavy Directional Vertical Damped-Spring Camera Shake + High-Freq Resistance Shudder!
	var amp := (0.38 if _fx_tier_val == 0 else (1.20 if _fx_tier_val == 2 else 1.0)) * (_vp.y / 1080.0)
	var shake := Vector2.ZERO
	if sec >= T_HIT_CONTACT and sec < T_BREAKTHROUGH:
		var dt1 := sec - T_HIT_CONTACT
		var slam_y := exp(-dt1 * 14.0) * cos(dt1 * 58.0) * 38.0
		# High-frequency physical grinding resistance vibration during hitstop!
		var grind_vib := Vector2(sin(sec * 190.0) * 4.5, cos(sec * 230.0) * 5.5) * smoothstep(0.08, 0.22, dt1)
		shake = (Vector2(sin(dt1 * 44.0) * 10.0 * exp(-dt1 * 12.0), slam_y) + grind_vib) * amp
	elif sec >= T_BREAKTHROUGH:
		var dt2 := sec - T_BREAKTHROUGH
		var quake_y := exp(-dt2 * 5.8) * cos(dt2 * 46.0) * 52.0
		var quake_x := exp(-dt2 * 6.5) * sin(dt2 * 62.0) * 20.0
		shake = Vector2(quake_x, quake_y) * amp

	_impact_rect.position = -_vp * 0.06 + shake

func _apply_hold_parallax(sec: float, dt: float) -> void:
	var u1 := _vp.y / 1080.0
	var drift := Vector2(sin(_age * 0.78) * 0.45, cos(_age * 0.63 + 0.6) * 0.35)
	var mouse_norm := Vector2.ZERO
	var vp_node := get_viewport()
	if vp_node != null:
		var mp := vp_node.get_mouse_position()
		mouse_norm = ((mp / Vector2(maxf(1.0, _vp.x), maxf(1.0, _vp.y)) - Vector2(0.5, 0.5)) * 2.0).clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0))
	var target_cam := (drift + mouse_norm * 0.85) * smoothstep(0.0, 0.35, sec)
	_parallax_cam = _parallax_cam.lerp(target_cam, clampf(dt * 6.5, 0.02, 0.35))

	# Shift background overscanned loop.ogv slightly opposite foreground motes for rich 2.5D diorama depth!
	var bg_shift := -_parallax_cam * 14.0 * u1
	var base_pos := (_vp - _cover_rect.size * AFTERMATH_SCALE) * 0.5
	if _vid_loop != null and _vid_loop.visible:
		# The still covers decoder startup, never a blink or the next loop seam.
		if _fallback_end != null and _fallback_end.visible and _vid_loop.stream_position > 0.0:
			_fallback_end.visible = false
		_vid_loop.position = base_pos + bg_shift
		_vid_loop.rotation = _parallax_cam.x * 0.0022
	if _fallback_end != null and _fallback_end.visible:
		_fallback_end.position = base_pos + bg_shift

	if _fg_layer != null and _fg_layer.visible:
		for m in _fg_motes:
			var sp: Sprite2D = m["sp"]
			var ph: float = float(m["phase"])
			var ny := fposmod(float(m["y0"]) - sec * float(m["speed"]), 1.12) - 0.06
			var nx := float(m["x0"]) + sin(sec * 0.9 + ph) * 0.022
			var p_off := _parallax_cam * float(m["depth"]) * u1
			sp.position = Vector2(nx * _vp.x, ny * _vp.y) + p_off
			var sc := float(m["scale"]) * u1 * (0.85 + 0.20 * sin(sec * 2.4 + ph))
			sp.scale = Vector2.ONE * sc
			sp.rotation = sin(sec * 1.1 + ph) * 0.45 if bool(m["feather"]) else (sec * 0.5 + ph)
			var edge_a := smoothstep(-0.05, 0.10, ny) * (1.0 - smoothstep(0.88, 1.05, ny))
			sp.modulate.a = edge_a * (0.72 if bool(m["feather"]) else 0.82)

func _apply_armillary_ui(sec: float) -> void:
	# Asymmetric Royal Armillary Decree UI positioned in the lower-right / lower-center dark-indigo zone
	# so Astra on her left throne AND the impaled distant sword pillar on the upper-right remain 100% unobstructed!
	var u1 := _vp.y / 1080.0
	_ui_root.scale = Vector2.ONE * u1
	var vw := _vp.x / maxf(0.01, u1)
	var par_ui := _parallax_cam * 7.5
	_ui_root.position = par_ui * u1

	var enter := clampf(sec / 0.38, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - enter, 3.0)
	var back_pop := 1.0 + 2.2 * pow(enter - 1.0, 3.0) + 1.2 * pow(enter - 1.0, 2.0)

	var left_x := vw - 1030.0 + (1.0 - ease) * 110.0
	var right_x := vw - 56.0
	var top_y := 834.0
	var bot_y := 1044.0
	var seal_c := Vector2(left_x + 26.0, (top_y + bot_y) * 0.5)

	_ui_plate.visible = enter > 0.02
	_ui_plate.polygon = PackedVector2Array([
		Vector2(left_x + 34.0, top_y),
		Vector2(right_x, top_y),
		Vector2(right_x - 22.0, bot_y),
		Vector2(left_x, bot_y),
	])
	_ui_plate.modulate = Color(1, 1, 1, ease)

	_ui_plate_border.visible = enter > 0.04
	_slab(_ui_plate_border, Vector2(left_x + 34.0, top_y), Vector2(left_x + 34.0 + (right_x - left_x - 34.0) * ease, top_y), 1.8, 1.8)

	_ui_rule_mid.visible = enter > 0.12
	_slab(_ui_rule_mid, Vector2(left_x + 98.0, 936.0), Vector2(left_x + 98.0 + 820.0 * ease, 936.0), 0.9, 0.9)
	_ui_rule_mid.modulate = Color(1, 1, 1, 0.55 * ease)

	# Rotating Curved Armillary Arcs & Degree Ticks framing the OUTER LEFT side of the crest (zero text overlap!)
	_ui_arc_outer.visible = enter > 0.04
	_ui_arc_inner.visible = enter > 0.06
	if _ui_arc_outer.visible:
		var span := 1.08 * ease
		var rot_a := sin(sec * 0.65) * 0.06
		_arc_band_poly(_ui_arc_outer, seal_c, 92.0, 96.0, PI - span + rot_a, PI + span + rot_a, 28)
		_arc_band_poly(_ui_arc_inner, seal_c, 76.0, 78.5, PI - span * 0.82 - rot_a, PI + span * 0.82 - rot_a, 24)

	for i in _ui_ticks.size():
		var tk: Polygon2D = _ui_ticks[i]
		tk.visible = enter > 0.20
		if tk.visible:
			var ta := PI + lerpf(-0.92, 0.92, float(i) / float(maxi(1, _ui_ticks.size() - 1))) + sin(sec * 0.65) * 0.06
			var dir_t := Vector2.from_angle(ta)
			var len_t := 11.0 if i % 2 == 0 else 6.5
			_slab(tk, seal_c + dir_t * 98.0, seal_c + dir_t * (98.0 + len_t), 1.4, 1.4)
			tk.modulate = Color(1, 1, 1, 0.82 * ease)

	# Rotating Armillary Star Seal on left pivot
	_ui_seal_ring.visible = enter > 0.05
	_ui_seal_star_lg.visible = enter > 0.05
	_ui_seal_star_sm.visible = enter > 0.08
	if _ui_seal_ring.visible:
		_arc_band_poly(_ui_seal_ring, seal_c, 34.0 * back_pop, 37.5 * back_pop, 0.0, TAU, 32)
		_spark4(_ui_seal_star_lg, seal_c, 50.0 * back_pop, sec * 0.28, 0.18)
		_spark4(_ui_seal_star_sm, seal_c, 22.0 * back_pop, -sec * 0.45 + 0.7854, 0.20)

	var text_a := clampf((sec - 0.08) / 0.28, 0.0, 1.0)
	var content_x := left_x + 104.0
	_ui_sub_lbl.visible = text_a > 0.02
	_ui_sub_lbl.position = Vector2(content_x, top_y + 14.0)
	_ui_sub_lbl.size = Vector2(760.0, 24.0)
	_ui_sub_lbl.modulate = Color(1, 1, 1, text_a)

	_ui_title_lbl.visible = text_a > 0.02
	_ui_title_lbl.position = Vector2(content_x, top_y + 36.0)
	_ui_title_lbl.size = Vector2(820.0, 64.0)
	_ui_title_lbl.modulate = Color(1, 1, 1, text_a)

	# 3 Staggered Animated Stat Counters (Damage+Hits / Overkill / Turn)
	for i in _ui_stat_items.size():
		var st: Dictionary = _ui_stat_items[i]
		var sp := clampf((sec - (0.14 + 0.08 * float(i))) / 0.48, 0.0, 1.0)
		var se := 1.0 - pow(1.0 - sp, 2.4)
		var on := i < _stats.size() and sp > 0.02
		for key in st:
			st[key].visible = on
		if not on:
			continue
		var col_x := content_x + float(i) * 282.0
		st["lbl"].position = Vector2(col_x, 948.0)
		st["lbl"].size = Vector2(130.0, 28.0)
		st["en"].position = Vector2(col_x, 976.0)
		st["en"].size = Vector2(140.0, 20.0)
		var num_val := int(round(float(_stats[i][2]) * se))
		st["num"].text = ("+%d" % num_val) if (i == 1 and num_val > 0) else str(num_val)
		st["num"].position = Vector2(col_x + 112.0, 942.0)
		st["num"].size = Vector2(145.0, 54.0)
		var sa := clampf(sp * 1.7, 0.0, 1.0)
		for key in st:
			st[key].modulate = Color(1, 1, 1, sa)

	for i in _ui_seps.size():
		var sep: Polygon2D = _ui_seps[i]
		sep.visible = sec > 0.24
		if sep.visible:
			_diamond_poly(sep, Vector2(content_x + 264.0 + float(i) * 282.0, 972.0), 6.5, 9.5)
			sep.modulate = Color(1, 1, 1, clampf((sec - 0.24) * 3.0, 0.0, 0.85))

	_ui_prompt_lbl.visible = sec >= 0.42
	if _ui_prompt_lbl.visible:
		_ui_prompt_lbl.position = Vector2(right_x - 540.0, bot_y - 34.0)
		_ui_prompt_lbl.size = Vector2(510.0, 26.0)
		_ui_prompt_lbl.modulate = Color(1, 1, 1, 0.76 + 0.22 * sin(sec * 3.2))

func _apply_out_feathers(ok: float) -> void:
	if _out_feathers == null or not _out_feathers.visible:
		return
	var u1 := _vp.y / 1080.0
	for item in _out_feather_list:
		var sp: Sprite2D = item["sp"]
		var r1: float = float(item["r1"])
		var r2: float = float(item["r2"])
		var local_t := clampf((ok - r1 * 0.28) / 0.72, 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - local_t, 2.0)
		# Burst from right-side distant sword pillar (x ~ 0.80) sweeping across to the left!
		var sx := lerpf(0.84 + (r1 - 0.5) * 0.16, -0.18 - r2 * 0.25, ease_t)
		var sy := (0.14 + 0.74 * r2) - sin(local_t * PI) * (0.06 + 0.08 * r1)
		sp.position = Vector2(sx * _vp.x, sy * _vp.y)
		sp.scale = Vector2.ONE * float(item["sc"]) * u1 * (0.7 + 0.5 * sin(local_t * PI))
		sp.rotation = -0.35 - local_t * (2.2 + 2.4 * r1)
		sp.modulate.a = sin(local_t * PI) * (1.0 - smoothstep(0.82, 1.0, ok))

func _apply_lens() -> void:
	if _lens_mat == null:
		return
	var soft_mul := 0.55 if _fx_tier_val == 0 else (1.20 if _fx_tier_val == 2 else 1.0)
	var bloom := 0.16 * soft_mul
	var streak_h := 0.10 * soft_mul
	var split := 0.0008 * soft_mul
	var warp := 0.0
	var vignette := 0.22

	match _phase:
		Phase.LOCK_ASCEND:
			var lp := clampf(_t / T_LOCK_ASCEND, 0.0, 1.0)
			bloom = (0.20 + 0.18 * lp) * soft_mul
			streak_h = (0.14 + 0.22 * lp) * soft_mul
			split = (0.0010 + 0.0022 * lp) * soft_mul
			warp = 0.06 * lp * soft_mul
		Phase.VID_A:
			bloom = 0.18 * soft_mul
			streak_h = 0.12 * soft_mul
			split = 0.0009 * soft_mul
		Phase.IMPACT:
			bloom = (0.24 + 0.42 * _impact_pulse) * soft_mul
			streak_h = (0.22 + 0.45 * _impact_pulse) * soft_mul
			split = (0.0014 + 0.0075 * _impact_pulse) * soft_mul
			warp = (0.03 + 0.16 * _impact_pulse) * soft_mul
			vignette = 0.26
		Phase.VID_C:
			var cp := clampf(1.0 - _t / 1.5, 0.0, 1.0)
			bloom = (0.16 + 0.22 * cp) * soft_mul
			streak_h = (0.10 + 0.18 * cp) * soft_mul
			split = (0.0007 + 0.0015 * cp) * soft_mul
		Phase.HOLD:
			bloom = 0.15 * soft_mul
			streak_h = 0.08 * soft_mul
			split = 0.0006 * soft_mul
			vignette = 0.20
		Phase.OUT:
			var keep := clampf(1.0 - _t / T_OUT, 0.0, 1.0)
			bloom = 0.26 * keep * soft_mul
			streak_h = 0.24 * keep * soft_mul
			split = 0.0018 * keep * soft_mul
			vignette = 0.20 * keep

	_lens_mat.set_shader_parameter("u_bloom", bloom)
	_lens_mat.set_shader_parameter("u_streak_h", streak_h)
	_lens_mat.set_shader_parameter("u_split", split)
	_lens_mat.set_shader_parameter("u_warp", warp)
	_lens_mat.set_shader_parameter("u_vignette", vignette)
	_lens_mat.set_shader_parameter("u_seed", float(Engine.get_frames_drawn() % 97))
	_lens_mat.set_shader_parameter("u_size", _vp)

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

	# The parallax reads the viewport cursor position directly.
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
	# - First 0.35s of HOLD (prevents accidental skip right as the aftermath decree stamps in!)
	if _age < 0.40 or (_phase == Phase.HOLD and _t < 0.35):
		return
	if _skipping or _phase >= Phase.OUT or _phase == Phase.INIT:
		return

	_skipping = (_phase != Phase.HOLD)
	_go(Phase.OUT)

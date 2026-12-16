shader_type canvas_item;
render_mode unshaded, blend_add;

// Both native glow rectangles use 512 x 256 and a nominal 0.5 scale.
// Preserve their actual tween alpha, independent of the old outline mask.
varying float cue;
void vertex() {
	cue = COLOR.a;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(256.0, 128.0) + vec2(0.0, 1.0);
	vec2 q = abs(p);
	// A thin rim with space for the violet crest and the bottom star.
	float edge = max(q.y - 26.1, (q.x + q.y - 107.2) * 0.707107);
	float cut = smoothstep(2.0, p.y < 0.0 ? 27.0 : 12.0, q.x);
	float rim = exp2(-abs(edge) * 0.67) * cut;
	float bloom = exp2(-abs(edge) * 0.122) * smoothstep(-8.0, 2.5, edge);
	vec2 s = vec2(q.x - 83.3, p.y);
	float flare = exp2(-length(s) * 0.34);
	float gem = exp2(-length((p + vec2(0.0, 41.0)) * vec2(1.0, 0.78)) * 0.17);
	float fade = 1.0 - smoothstep(0.86, 1.0, max(q.x / 128.0, q.y / 63.0));
	vec3 gold = vec3(1.0, 0.69, 0.24) * (1.26 * rim + 1.32 * flare);
	vec3 halo = vec3(0.30, 0.57, 1.0) * (1.28 * bloom + 0.45 * flare);
	COLOR = vec4(gold + halo + vec3(0.80, 0.39, 1.0) * gem, cue * fade);
}

shader_type canvas_item;
render_mode unshaded;
// A beveled, resolution-independent hexagon. Geometry follows the original
// bar or its label. The shader does not infer health or damage.
uniform vec2 extent = vec2(230., 20.);
uniform int kind = 0; // 0 track, 1 value, 2 stack
uniform bool protected_bar = false;
uniform bool warning = false;
varying vec2 pos;
void vertex() {
	pos = VERTEX - extent * .5;
}
void fragment(){
	vec2 p = abs(pos);
	vec2 half_box = extent*.5 - vec2(1.3);
	float k = kind==0 ? 1.0 : (kind==1 ? .73 : .36);
	float d = max(p.y-half_box.y, (p.x-half_box.x+k*p.y)*inversesqrt(1.+k*k));
	float aa = clamp(fwidth(d)*.62,.23,1.08);
	float opacity = 1.0-smoothstep(.75-aa,.75+aa,d);
	float thickness = kind==2 ? .92 : 1.75;
	float t = pos.y/extent.y+.5;
	vec3 rim = mix(vec3(1.,.92,.66),vec3(.65,.36,.17),smoothstep(.05,.55,t));
	rim = mix(rim,vec3(1.,.83,.55),smoothstep(.54,.91,t));
	if(protected_bar){
		rim = mix(vec3(.86,.99,1.),vec3(.31,.58,.98),t);
		rim += vec3(.17,.17,.21)*smoothstep(.7,.94,t);
	}
	vec3 edge = mix(rim,vec3(.07,.035,.12),smoothstep(-aa,aa,d));
	float inside = 1.-smoothstep(-thickness-aa,-thickness+aa,d);
	vec3 enamel = mix(vec3(.235,.175,.255),vec3(.064,.056,.13),t);
	if(kind==0){enamel=mix(vec3(.065,.035,.094),vec3(.16,.07,.14),t);}
	if(kind==2){enamel=vec3(.074,.052,.135);}
	float lens = 1.;
	if(kind==1){
		// A tinted window keeps the native warning and trailing damage
		// strips visible when they pass directly under a centered number.
		lens = mix(1.,warning ? .26 : .75,1.-smoothstep(4.6,7.,p.y));
	}
	COLOR *= vec4(mix(edge,enamel,inside),opacity*mix(1.,lens,inside));
}

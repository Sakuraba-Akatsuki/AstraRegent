shader_type canvas_item;
render_mode unshaded;
// NHealthBar controls the width, clipping and tint. Only shade the ordinary
// red and guarded blue states. Other game-defined colors pass through.
varying float level;
varying vec4 tint;
void vertex(){
	level = clamp((VERTEX.y-4.)/10.,0.,1.);
	tint = COLOR;
}
void fragment(){
	vec4 pixel=texture(TEXTURE,UV);
	vec3 shade=tint.rgb*pixel.rgb;
	bool red = distance(tint.rgb,vec3(.9451,.2157,.2431))<.04;
	bool blue = distance(tint.rgb,vec3(.2314,.4353,.6392))<.04;
	if(red||blue){
		vec3 light = blue ? vec3(.66,.97,1.) : vec3(1.,.64,.53);
		vec3 center = blue ? vec3(.25,.61,.98) : vec3(.98,.17,.32);
		vec3 shadow = blue ? vec3(.20,.18,.61) : vec3(.58,.035,.20);
		shade = mix(light,center,smoothstep(.03,.48,level));
		shade = mix(shade,shadow,smoothstep(.47,.99,level));
	}
	COLOR=vec4(shade,pixel.a*tint.a);
}

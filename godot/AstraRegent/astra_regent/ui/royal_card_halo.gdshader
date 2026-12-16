shader_type canvas_item;
render_mode unshaded;

// The game's highlight node still owns visibility, tint, flash and width.
// The 20-unit apron lets the outside glow follow actual transparent edges.
uniform sampler2D silhouette : filter_linear_mipmap, repeat_disable;
uniform float width = 0.0;
uniform vec2 extent = vec2(300.,422.);
uniform vec4 window = vec4(0.);
float alpha_at(vec2 uv, float level){
	vec2 border=min(uv,1.-uv);
	float inside=step(0.,min(border.x,border.y));
	vec2 r=(uv-window.xy)/max(window.zw,vec2(.0001));
	float image=step(0.,min(min(r.x,r.y),min(1.-r.x,1.-r.y)))*step(.01,window.w);
	return max(image,textureLod(silhouette,uv,level).a) * inside;
}
void fragment(){
	vec2 size=extent;
	vec2 uv=(UV*(size+40.)-20.)/size;
	float opacity=0.;
	if(width>.0001){
		float r=clamp(width*64.,.2,11.);
		vec2 step_uv=vec2(r)/size;
		float nearby=0.;
		float haze=0.;
		float lod=clamp(log2(r*float(textureSize(silhouette,0).x)/300.),.5,6.);
		for(int i=0;i<8;i++){
			float a=float(i)*.78539816;
			vec2 offset=vec2(cos(a),sin(a))*step_uv;
			nearby=max(nearby,alpha_at(uv+offset,lod));
			haze+=alpha_at(uv+offset*2.15,lod+1.);
		}
		opacity=(nearby*.88+haze*.061)*(1.-alpha_at(uv,.5))*smoothstep(0.,.044,width);
	}
	COLOR=vec4(COLOR.rgb,clamp(opacity,0.,1.)*COLOR.a);
}

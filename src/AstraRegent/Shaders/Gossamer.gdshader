shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float seconds;
uniform bool quiet=false;
varying vec4 tone;
void vertex(){tone=COLOR;}
void fragment(){
 // The source remains the original six emission plates. Apply the room's
 // colour to the faint gas, keep brighter threads and the star cores white.
 vec3 raw=texture(TEXTURE,UV,-.43).rgb;
 float v=max(raw.r,max(raw.g,raw.b));
 float fog=smoothstep(.009,.060,v);
 float light=quiet?1.0:.986+.014*cos(seconds*.82+(UV.x+UV.y)*2.36);
 float energy=pow(max(v,0.),.78)*mix(1.83,1.16,smoothstep(.24,.92,v));
 vec3 nebula=mix(tone.rgb,tone.rgb*vec3(.77,.92,1.0)+vec3(.088,.052,.02),.5+.5*cos(23.0*UV.y+7.0*UV.x));
 vec3 glint=mix(nebula,vec3(1.),smoothstep(.26,.96,v)*.83);
 vec3 radiance=glint*energy+max(raw-vec3(v*.69),vec3(0.))*.22;
 float alpha=fog*tone.a;
 COLOR=vec4(radiance*alpha*light,clamp(v*.94*alpha,0.,1.));
}

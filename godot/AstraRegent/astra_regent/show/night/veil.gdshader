shader_type canvas_item;
render_mode unshaded,blend_premul_alpha;
uniform float aspect=1.77778;
uniform float slope=1.;
uniform float elapsed=0.;
uniform float handoff=0.;
uniform vec2 caster_uv=vec2(.244,.423);
float bell2(vec2 d,vec2 sz){vec2 z=d/sz;return exp(-dot(z,z));}
void fragment(){
 vec2 q=(UV-caster_uv)*vec2(aspect,1.);
 vec2 p=(UV-.5)*vec2(aspect,1.);
 float rise=(1.-exp(-5.0*elapsed))*slope;
 float hold=1.-smoothstep(.0,1.,handoff);
 float a=(1.-.72*smoothstep(.04,.35,elapsed))*hold;
 float shade=1.-rise*(.10+.69*smoothstep(.18,.87,length(p)));
 float v=bell2(q,vec2(.023,.0013))+.83*bell2(q,vec2(.0014,.043))+bell2(q,vec2(.005));
 float orbit=exp(-abs(length(q)-(.01+.058*rise))*635.);
 vec3 glow=vec3(1.,.81,.39)*(v+.3*orbit)+vec3(.31,.47,.71)*.54*bell2(q,vec2(.085));
 COLOR=vec4(texture(TEXTURE,UV).rgb*shade*a+glow*rise*hold,a);
}
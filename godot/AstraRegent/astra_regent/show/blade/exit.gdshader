shader_type canvas_item;
render_mode unshaded;
uniform sampler2D poster:filter_linear, repeat_disable;
uniform float progress=0.;
uniform float aspect=1.7778;
uniform bool mild=false;
void fragment(){
 float t=progress*progress*(3.-2.*progress);
 vec2 p=(UV-.5)*vec2(aspect,1.);
 float angle=.323;
 vec2 axis=vec2(cos(angle),-sin(angle));
 vec2 normal=vec2(-axis.y,axis.x);
 float x=dot(axis,p);
 float y=dot(normal,p);
 float radius=.56+.20*aspect;
 float d=abs(y)-t*radius;
 float s=sign(y);
 vec2 uv=UV-s*(axis*.125+normal*.067)*t/vec2(aspect,1.);
 vec3 c=texture(poster,uv).rgb;
 float a=smoothstep(-.034,.036,d+.043*(1.-t));
 float f=smoothstep(0.,.16,progress)*(1.-smoothstep(.62,1.,progress));
 float edge=1.-smoothstep(0.,.006,abs(d));
 float glow=exp(-abs(d)*41.)*.68+edge;
 c+=f*glow*vec3(.95,.70,.41)*(mild?.41:1.);
 a=max(a,glow*.74*f);
 COLOR=vec4(c,clamp(a*(1.-smoothstep(.83,1.,progress)),0.,1.));
}

shader_type canvas_item;
render_mode unshaded;
uniform float elapsed=0.;
uniform float mild=1.;
void fragment(){
 vec4 art=texture(TEXTURE,UV);
 // Open from the central gem to the tips. The sheen is confined to the illuminated metal.
 float t=clamp((elapsed-.02)/.39,0.,1.);
 float rad=1.-pow(max(0.,1.-t),2.6);
 float x=abs(UV.x-.5)*2.;
 float mask=1.-smoothstep(rad-.035,rad+.07,x);
 float passing=exp(-pow(abs((UV.x+.071*UV.y+.21-1.4*elapsed)/.062),2.));
 float gilded=smoothstep(.14,.50,art.g)*smoothstep(-.02,.18,art.r-art.b);
 float facet=smoothstep(.38,.91,max(art.r,art.b));
 vec3 c=art.rgb*(1.+.13*gilded);
 c+=vec3(.45,.31,.12)*gilded*mild*passing;
 c+=vec3(.33,.29,.53)*facet*passing*mild*.45;
 float violet=exp(-length((UV-vec2(.499,.175))*vec2(50.,13.)));
 c+=violet*vec3(.46,.26,.87)*(.38+.32*sin(elapsed*3.14159));
 COLOR=vec4(c,art.a*mask*smoothstep(0.,.14,elapsed));
}

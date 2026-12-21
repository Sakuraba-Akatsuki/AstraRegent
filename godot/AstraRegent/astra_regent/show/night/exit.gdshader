shader_type canvas_item;
render_mode unshaded;
uniform sampler2D poster : filter_linear, repeat_disable;
uniform float progress=0.;
uniform float aspect=1.77778;
uniform bool mild=false;
void fragment(){
 vec2 v=(UV-.5)*vec2(aspect,1.);
 vec3 raw=texture(poster,UV).rgb;
 float t=smoothstep(.0,1.,progress);
 float r=length(v);
 float dist=r-mix(-.15,length(vec2(aspect,1.))*.5+.23,t);
 float gate=smoothstep(-.078,.108,dist);
 float lum=exp(-abs(dist)*112.);
 vec3 c=raw*(.84+.16*gate)+vec3(1.,.68,.3)*lum*(mild?.34:1.);
 float q=exp(-abs(v.x*v.y)*940.-dot(v,v)*12.)*sin(clamp(progress*3.,0.,1.)*3.14159);
 c+=vec3(.98,.82,1.)*q;
 COLOR=vec4(c,max(gate,lum*.64));
}
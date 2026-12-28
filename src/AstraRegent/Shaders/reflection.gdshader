shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float phase;
uniform vec3 tone : source_color;
uniform float strength;
void fragment(){
 vec2 p=(UV-.5)*vec2(510.,580.);
 vec2 d=abs(p)-vec2(122.,175.);
 float dist=length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-22.;
 float side=exp(-pow(max(0.,dist)/44.,2.));
 float band=(p.y+phase*522.-235.)/133.;
 float lift=exp(-band*band);
 float alpha=strength*side*(.225+.13*lift)*smoothstep(-5.,5.,dist);
 vec3 col=mix(tone,vec3(1.,.81,.62),.19*lift);
 COLOR=vec4(col,alpha);
}

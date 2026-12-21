shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform sampler2D steel : filter_linear, repeat_disable;
uniform vec2 extent = vec2(1920.,1080.);
uniform vec2 from_guard;
uniform vec2 from_axis;
uniform vec2 guard;
uniform vec2 axis;
uniform float blade_length;
uniform float from_length;
uniform float phase;
uniform float reveal;
uniform float has_blade;
uniform float soft=1.;

float gaussian(vec2 x, vec2 scale){
 vec2 s=x/scale;
 return exp(-dot(s,s));
}
vec2 local(vec2 v,vec2 along){
 return vec2(dot(v,along),dot(v,vec2(-along.y,along.x)));
}
void fragment(){
 vec2 px=(UV-.5)*extent+vec2(960.,540.);
 vec3 prev=texture(TEXTURE,UV).rgb;
 float t=phase;
 float release=smoothstep(0.,.98,t);
 vec2 d=local(px-guard,axis);
 vec2 old=local(px-from_guard,from_axis);
 float h=max(135.,from_length);
 vec2 path_start=old-vec2(.176*h,0.);
 float clear=gaussian(path_start,vec2(.65*h,.135*h));
 float remnant=has_blade*smoothstep(.025,.155,t)*(1.-smoothstep(.16,.58,t));
 float distance_to_light=length((px-from_guard)/vec2(1950.,1230.));
 // The actual card and HUD are present on the opening exposure. Withdraw them behind
 // the travelling light; the live arena remains perfectly registered underneath.
 float edge=abs(UV.y-.5)*2.;
 float fade=1.-smoothstep(.045,.62,t+.105*smoothstep(.48,.92,edge)*smoothstep(.0,.3,t)+.035*distance_to_light);
 fade*=1.-has_blade*smoothstep(.015,.17,t)*smoothstep(.045,.71,clear);
 float metal=1.-reveal;
 float pulse=sin(3.14159265*clamp(t,0.,1.));
 float kick=.3+.7*smoothstep(.02,.36,t)*(1.-smoothstep(.40,.85,t));
 vec3 light_color=mix(vec3(1.,.67,.26),vec3(.65,.42,1.),smoothstep(.08,.91,t));
 float a=blade_length;
 vec2 blade_uv=vec2(.5+d.y/(a*.29768),.684-d.x/a);
 vec4 blade=texture(steel,clamp(blade_uv,.0005,.9995));
 float inside=step(.0001,blade_uv.x)*step(blade_uv.x,.9999)*step(.0001,blade_uv.y)*step(blade_uv.y,.9999);
 float opacity=blade.a*inside*has_blade*metal;
 float shade=smoothstep(.06,.60,distance_to_light);
 float rim=smoothstep(.63,1.,edge);
 vec3 lighting=mix(vec3(1.03,.99,.96),vec3(.66,.65,.79),max(rim,shade));
 vec3 rgb=prev*lighting*(1.-.21*release)*fade;
 float cover=fade;
 // The original weapon turns as a rigid object. Retain the silver edge during the turn.
 // Let the original gold rays decay in place as the weapon leaves its socket.
 rgb+=vec3(.34,.184,.067)*remnant*(clear+.38*gaussian(path_start,vec2(.72*h,.29*h)));
 rgb=mix(rgb,blade.rgb*(1.+pulse*.10),opacity);
 cover=opacity+cover*(1.-opacity);
 vec2 trail=local(px-guard,normalize(mix(vec2(.94,-.34),vec2(.76,.65),t)));
 float air=gaussian(trail+vec2(86.,0.),vec2(354.,153.));
 float glint=gaussian(d-vec2(a*.28,0.),vec2(a*.44,21.));
 float crown=gaussian(d,vec2(98.,90.));
 float light=gaussian(d,vec2(21.,20.))+.67*gaussian(d,vec2(43.,34.));
 vec2 cut=local(px-guard,vec2(.96126,-.27564));
 float rays=gaussian(cut,vec2(91.+112.*(1.-pulse),1.9+1.65*pulse))+.46*gaussian(cut,vec2(2.4,64.+93.*pulse));
 float sheen=gaussian(cut,vec2(133.+162.*(1.-pulse),12.5));
 float luminous=(.77-.48*pulse+.19*smoothstep(.7,.98,t))*soft;
 rgb+=metal*light_color*(.22*crown+.46*air*kick+.22*glint*has_blade+.25*sheen)*luminous;
 rgb+=metal*(.86*light+.92*rays)*vec3(1.,.96,.87)*luminous;
 COLOR=vec4(rgb,cover);
}

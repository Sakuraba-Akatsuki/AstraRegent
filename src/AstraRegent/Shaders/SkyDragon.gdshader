shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float seconds;
varying vec3 coordinates;
varying vec3 surface_n;
varying vec3 pigment;
varying vec3 parts;
// WORLD_MATH
void vertex(){
 vec3 p=VERTEX;
 vec3 n=NORMAL;
 float kind=floor(UV2.y*.5);
 float along=UV2.y-kind*2.;
 float flex=COLOR.a;
 swim(p,n,vec3(UV,UV2.x),along,kind,flex,seconds);
 VERTEX=p;
 coordinates=p;
 surface_n=n;
 pigment=COLOR.rgb;
 parts=vec3(along,kind,flex);
}
void fragment(){
 vec3 c=lustre(coordinates,normalize(surface_n),pigment,parts.x,parts.y,parts.z,seconds);
 ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(0.)),vec3(2.2));
}

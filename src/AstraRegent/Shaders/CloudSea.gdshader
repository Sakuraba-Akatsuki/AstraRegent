shader_type canvas_item;
render_mode unshaded;
uniform int chapter;
uniform float seconds;
uniform float detail_level;
uniform sampler2D turbulence:filter_linear,repeat_enable;
uniform sampler2D body:filter_linear,repeat_disable;
varying vec4 plate_tint;
void vertex(){plate_tint=COLOR;}
// WORLD_MATH
void fragment(){
 COLOR=vec4(scene(UV,seconds),1.)*plate_tint;
}

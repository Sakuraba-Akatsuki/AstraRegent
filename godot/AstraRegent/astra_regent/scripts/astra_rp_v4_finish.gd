extends Sprite2D
# The physically rendered surface stays intact. A travelling studio reflection
# catches its existing bevels and polished faces as the prop changes angle.
static var enamel: Shader
var coat: ShaderMaterial
const SHEEN := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 sweep;
uniform vec3 light_color;
uniform float cradle;
void fragment(){
 vec3 rgb=texture(TEXTURE,UV).rgb;
 float l=dot(rgb,vec3(.251,.637,.112));
 float edge=length(vec2(dFdx(l),dFdy(l)));
 float x=UV.x+sweep.w*(UV.y-.5)+.024*sin(UV.y*9.17+sweep.x*7.)-sweep.x;
 float narrow=exp(-x*x*1579.);
 float soft=exp(-x*x*49.);
 float reflection=(.69*narrow+.345*soft)*(.071+.967*l+.713*min(edge,.83));
 vec3 polished=rgb*(.91+.122*rgb)+light_color*reflection*sweep.y;
 polished+=vec3(.25,.47,.77)*max(0.,rgb.b-rgb.r)*sweep.z*(.34+.66*edge);
 float opacity=COLOR.a;
 if(cradle>.5){
  // The glass occludes the rear half of the socket. Keep the near lip.
  vec2 d=(UV-.5)*vec2(334.,199.28)+vec2(.0,126.);
  float depth=length(d)/127.;
  float x0=(UV.x-.5)/.31;
  float lip=.375+.094*sqrt(max(.0,1.-x0*x0));
  float inside=(1.-smoothstep(.979,1.001,depth))*(1.-smoothstep(lip-.006,lip+.004,UV.y));
  opacity*=1.-inside;
  polished*=.89+.09*smoothstep(.41,.56,UV.y);
 }
 COLOR=vec4(polished,opacity);
}
"""
func install(host: Node2D,behind: bool=true) -> void:
	if enamel==null:
		enamel=Shader.new()
		enamel.code=SHEEN
	coat=ShaderMaterial.new()
	coat.shader=enamel
	material=coat
	show_behind_parent=behind
	visible=false
	host.add_child(self)
func pose(tex: Texture2D,p: Vector2,half: Vector2,a: float,opacity: float,k: float,strength: float=.71,flash: float=.0,shade: Color=Color.WHITE,slope: float=.31) -> void:
	visible=opacity>.008 and minf(absf(half.x),absf(half.y))>.8
	if not visible:return
	texture=tex
	position=p
	scale=half*2./tex.get_size()
	rotation=a
	modulate.a=clampf(opacity,0.,1.)
	coat.set_shader_parameter("sweep",Vector4(k,strength,flash,slope))
	coat.set_shader_parameter("light_color",Vector3(shade.r,shade.g,shade.b))

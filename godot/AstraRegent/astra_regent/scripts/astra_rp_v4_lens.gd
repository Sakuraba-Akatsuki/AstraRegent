extends Sprite2D
# A transparent analytic surface for the tidal mirror, the natal star, the
# neutron core and the oracle. No viewport lookup or capture.
const FLOW := preload("res://astra_regent/vfx/rp_v2_flow.png")
const FIELD := preload("res://astra_regent/vfx/rp_v2_stars.png")
const SUN := preload("res://astra_regent/vfx/rp_v2_sun.png")
static var glass: Shader
var layer: ShaderMaterial
const SURFACE := """
shader_type canvas_item;
render_mode blend_mix,unshaded;
uniform sampler2D dust : source_color,filter_linear,repeat_disable;
uniform sampler2D plasma : source_color,filter_linear,repeat_disable;
uniform sampler2D stars : source_color,filter_linear,repeat_disable;
uniform sampler2D wind : filter_linear,repeat_enable;
uniform vec4 clock_data;
uniform int variant;
mat2 rot(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float gauss(float a){return exp(-a*a);}
float shape(vec2 q,vec2 center,vec2 dims,float roll){
 vec2 offset=(rot(roll)*(q-center))/dims;
 return exp(-dot(offset,offset));
}
void fragment(){
 vec2 xy=UV*2.-1.;
 float t=clock_data.x;
 float pulse=clock_data.y;
 float strength=clock_data.z;
 float r=length(xy);
 float z=sqrt(max(.0001,1.-r*r));
 vec3 normal=vec3(xy,z);
 vec2 stir=texture(wind,xy*.631+vec2(-.057,.092)*t).rg-.5;
 vec2 sphere=xy/(1.+z);
 vec2 puff=rot(t*.216)*sphere;
 vec4 cloud=texture(TEXTURE,clamp(.5+.474*puff+.044*stir,vec2(.002),vec2(.998)));
 float rim=pow(1.-z,2.32);
 float an=atan(xy.y,xy.x+.00001);
 vec3 c=vec3(.0);
 float cutoff=1.-smoothstep(.978,1.,r);
 if(variant==0){
  // Liquid mirror. A damped travelling front displaces the distant polar sky.
  float crest=gauss((r-fract(.34+t*1.19))*7.)*(.34+pulse);
  float echo=sin(r*48.-t*15.)*crest;
  vec2 uv=vec2(.491,.47)+vec2(-.418,.395)*xy*(.791+.208*z)+vec2(.031*sin(t*5.),-.063*t+.028*echo)+.031*stir;
  vec3 sky=texture(dust,clamp(uv,vec2(.003),vec2(.996))).rgb;
  vec4 speck=texture(stars,uv*.88+.04);
  c=vec3(.009,.117,.213)+sky*vec3(.47,.991,1.26)+speck.rgb*speck.a;
  c+=vec3(.26,.754,.984)*(.109*echo+.214*crest+.67*rim);
  c+=vec3(.94,.994,1.)*shape(xy,vec2(-.45+.389*sin(t*4.16),-.15),vec2(.098,1.),-.383)*.53;
  c+=vec3(.679,.921,1.)*shape(xy,vec2(-.57+.389*sin(t*4.16),-.15),vec2(.018,.85),-.383)*.668;
  c*=.77+.31*z;
 }else if(variant==1||variant==2){
  vec2 uv=.5+.424*rot(.33*t)*xy+stir*.045;
  vec3 gas=texture(plasma,uv).rgb;
  float glare=gauss((r-.928)*9.);
  float grain=clamp(.18+.61*gas.g+.46*cloud.g+.27*stir.x,.02,1.);
  float sparkle=gauss((sin(23.*an+t*.749)+cloud.r*.618)*4.);
  if(variant==1){
    c=mix(vec3(.679,.066,.027),vec3(1.,.827,.315),grain);
    c+=vec3(.46,.42,.487)*(gas.g*.56+glare*.54+rim*.417);
    c+=vec3(.77,.47,.29)*max(0.,z-.37)*.718;
    c+=vec3(.95,.653,.32)*sparkle*.116;
  }else{
    c=mix(vec3(.017,.16,.389),vec3(.379,.841,1.),grain);
    c+=vec3(.327,.46,.579)*(.864*z+.67*glare+.517*rim);
    c+=vec3(.93,.93,.98)*gauss((xy.y+xy.x*.287)*18.)*.37;
  }
 }else if(variant==3){
  // Each sample traverses a different depth of the ball. The oblique
  // specular bands remain attached to its surface, outside the star field.
  vec3 eye=vec3(.0,.0,-1.);
  vec3 ray=refract(eye,normal,.679);
  vec3 dirs=reflect(eye,normal);
  vec2 p=sphere*vec2(.933,1.104);
  float transmission=1.;
  c=vec3(.018,.009,.091);
  for(int i=0;i<7;i++){
    float height=float(i)*.291;
    vec3 loc=normal+ray*height*z;
    vec2 q=rot(.19*t+.522*loc.z)*(loc.xy+vec2(.17*loc.z,.036*loc.z));
    vec2 field=vec2(.521,.413)+q*vec2(.406,.527)+.027*stir;
    vec3 nebula=texture(TEXTURE,clamp(field,vec2(.001),vec2(.999))).rgb;
    float matter=clamp(.49*nebula.r+.84*nebula.g+.51*nebula.b-.337,.0,.841);
    float stream=gauss((q.y+.318*q.x+.127*sin(q.x*5.+loc.z*.679+t*.473)+.206*(nebula.r-.32))*9.);
    float opacity=(.112+.723*stream)*matter;
    vec3 emission=mix(vec3(.426,.078,.741),vec3(.091,.57,.909),smoothstep(-.52,.41,loc.x+.22*loc.z));
    emission+=vec3(.35,.138,.14)*pow(stream,3.);
    c+=transmission*opacity*emission;
    transmission*=1.-.673*opacity;
  }
  vec2 skyuv=clamp(vec2(.347,.363)+.861*(rot(.41*t)*(vec2(.794,.96)*p)),vec2(.002),vec2(.998));
  vec3 cosmos=texture(dust,skyuv).rgb;
  vec4 speck=texture(stars,clamp(.49+.66*p+vec2(.022,-.042)*t,vec2(.0),vec2(1.)));
  c+=cosmos*vec3(.643,.428,.659)+speck.rgb*speck.a;
  c*=.403+.504*z+.117*pulse;
  c+=vec3(.016,.017,.067)*z;
  c*=.823-.301*smoothstep(.54,.933,r);
  c+=vec3(.24,.089,.418)*gauss((r-.962)*25.);
  float fresnel=.118+.882*pow(1.-z,2.53);
  c+=fresnel*vec3(.628,.763,.982);
  c+=vec3(.146,.704,.981)*gauss((r-.912)*27.)*(.38+.328*xy.y);
  c+=vec3(.878,.68,.91)*shape(xy,vec2(.42,.707),vec2(.433,.045),.424)*.79;
  c+=vec3(.134,.516,.663)*gauss((dirs.z+.329)*22.)*max(0.,dirs.x)*.81;
  c+=vec3(.97,.989,1.)*shape(xy,vec2(-.397,-.675),vec2(.317,.054),.566)*1.23;
  c+=vec3(.862,.949,1.)*shape(xy,vec2(-.569,-.44),vec2(.121,.241),-.579)*.74;
  c+=vec3(1.,.989,.977)*shape(xy,vec2(-.461,-.523),vec2(.049,.112),-.54)*1.68;
  c+=vec3(.443,.649,1.)*shape(xy,vec2(.612,-.566),vec2(.082,.24),-.812)*.632;
  c+=vec3(1.,.351,.49)*gauss((r-.948)*53.)*max(0.,-xy.x);
 }
 COLOR=vec4(c,cutoff*strength*COLOR.a);
}
"""
func install(host: Node2D,mode: int,map: Texture2D,sky: Texture2D,behind: bool=true) -> void:
	if glass==null:
		glass=Shader.new()
		glass.code=SURFACE
	texture=map
	layer=ShaderMaterial.new()
	layer.shader=glass
	layer.set_shader_parameter("variant",mode)
	layer.set_shader_parameter("plasma",SUN)
	layer.set_shader_parameter("dust",sky)
	layer.set_shader_parameter("wind",FLOW)
	layer.set_shader_parameter("stars",FIELD)
	material=layer
	show_behind_parent=behind
	visible=false
	host.add_child(self)
func pose(at: Vector2,radii: Vector2,a: float,time: float,power: float,alpha: float) -> void:
	visible=minf(radii.x,radii.y)>.88 and alpha>.005
	if not visible:return
	position=at
	scale=2.*radii/texture.get_size()
	rotation=a
	layer.set_shader_parameter("clock_data",Vector4(time,power,alpha,.0))

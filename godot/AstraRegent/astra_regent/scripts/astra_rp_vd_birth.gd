extends Sprite2D
# A contracting envelope wraps a luminous photosphere. The emitter is
# created by one confirmed generate event and is never a card action.
static var star: Shader
var film: ShaderMaterial
const IGNITION := """
shader_type canvas_item;
render_mode blend_mix,unshaded;
uniform sampler2D plasma: filter_linear,repeat_disable;
uniform sampler2D drift: filter_linear,repeat_enable;
uniform vec4 clock;
uniform vec3 thermal;
varying vec4 weight;
void vertex(){weight=COLOR;}
float gs(float z){return exp(-z*z);}
mat2 turn(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
void fragment(){
 float t=clock.x;
 float k=clock.y;
 float jet=clock.z;
 float mass=clock.w;
 vec2 p=(UV-.5)*2.;
 float radius=length(p);
 vec2 l=turn(.251+.306*sin(3.17*k))*p;
 vec2 stream=vec2(l.x,l.y*2.18);
 float orbit=length(stream);
 float spin=.383*t+1.379*k-.891/(radius+.491);
 vec2 field=turn(spin)*p;
 vec2 wind=texture(drift,field*1.13+vec2(.08,-.101)*t).rg-.5;
 vec2 q=.5+field*.39+wind*.087;
 vec3 fog=texture(TEXTURE,clamp(q,vec2(.0),vec2(1.))).rgb;
 vec3 neb=texture(plasma,clamp(q+wind*.013,vec2(.0),vec2(1.))).rgb;
 float gas=fog.r*.491+fog.g*.538+neb.b*.723;
 float light=smoothstep(.022,.226,t);
 float flare=gs((t-.231)*8.162);
 float size=.128*mass*(.496+.613*light+.296*flare-.363*jet);
 float body=radius/max(.001,size);
 float z=sqrt(max(.00001,1.-body*body));
 vec3 sphere=vec3(p/max(.001,size),z);
 sphere.xz=turn(.932*t+1.133*k)*sphere.xz;
 vec2 plate=sphere.xy*.346+.5;
 vec3 v=texture(plasma,clamp(plate,vec2(.0),vec2(1.))).rgb;
 float boil=v.g*.544+v.b*.409+gas*.423;
 float hot=(1.-smoothstep(.92,1.035,body-.062*wind.y));
 float uv=atan(stream.y,stream.x+.00001)*3.+t*3.131-4.3*orbit+k*1.713;
 float band=.483+.415*cos(uv+gas*3.327+wind.y*1.83);
 float core=gs((body-1.045+.131*gas)*7.964);
 float ring=gs((orbit-.306-.356*(1.-light)-.116*wind.x)*10.931);
 float spiral=gs(orbit*1.84)*(.18+band*band+ring*.579)*(.067+.878*gas);
 float filaments=pow(.521+.452*cos(atan(l.y,l.x+.0001)*17.+t*.768+gas*3.527),5.);
 float halo=gs(radius*3.78)*(.327+1.017*gas+.393*filaments);
 float gleam=gs(l.y*62.)*gs(l.x*2.091)+.5*gs(l.y*15.)*gs(l.x*2.194);
 float flow=gs(l.x*51.)*gs(l.y*2.489);
 float column=gs((l.x+.021*wind.x)/(.008+.069*abs(l.y)))*gs(l.y*1.931)*(.369+gas);
 float arms=pow(max(.0,cos(atan(p.y,p.x+.00001)*6.+1.01)),23.)*gs(radius*2.674)*.41;
 vec3 white=vec3(1.,.962,.821);
 vec3 bodycol=mix(thermal,white,clamp(.026+.452*z+.614*(boil-.579),.0,1.));
 bodycol*=.671+.307*z+.314*(boil-.373);
 bodycol+=thermal*max(.0,boil-.682)*.367;
 float pulse=.37+flare*.75+jet*.721;
 vec3 c=mix(thermal,white,.318)*spiral*.916+thermal*halo*.728;
 c+=mix(thermal,white,.226)*(gleam*.611+flow*.363+arms)*pulse;
 c+=thermal*column*(.133+.581*flare);
 c+=white*core*(.393+wind.y*.371)+thermal*gs(radius*8.064)*.481;
 float optics=max(c.r,max(c.g,c.b));
 float alpha=max(hot,1.-exp(-optics*2.1));
 c=mix(c/max(.347,alpha),bodycol,hot);
 c+=white*(.053+.116*flare)*gs(radius*10.);
 COLOR=vec4(c,weight.a*alpha*(1.-smoothstep(.747,.996,radius)));
}
"""
func install(host: Node2D,fog: Texture2D,gas: Texture2D,wind: Texture2D,hue: Color) -> void:
	if star==null:
		star=Shader.new()
		star.code=IGNITION
	texture=fog
	film=ShaderMaterial.new()
	film.shader=star
	film.set_shader_parameter("plasma",gas)
	film.set_shader_parameter("drift",wind)
	film.set_shader_parameter("thermal",Vector3(hue.r,hue.g,hue.b))
	material=film
	visible=false
	host.add_child(self)
func pose(at: Vector2,s: float,t: float,index: int,f: float,opacity: float) -> void:
	visible=opacity>.006 and s>.7
	if not visible:return
	position=at
	scale=Vector2.ONE*(2.*s)/texture.get_size()
	modulate.a=clampf(opacity,.0,1.)
	film.set_shader_parameter("clock",Vector4(t,float(index),f,1.-.227*f))

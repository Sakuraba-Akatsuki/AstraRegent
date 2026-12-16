extends Sprite2D
# Pixel footprint matches the measured waist and the two glass bulbs
# of the orthographic render. The rim stays clear of the moving fill.
static var program: Shader
var fill: ShaderMaterial
const SAND := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 phase;
float grain(vec2 p){
 vec3 q=fract(vec3(p.x,p.y,p.x)*.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float bell(float v){return exp(-v*v);}
float line(float v,float w){return 1.-smoothstep(w-.004,w+.004,abs(v));}
void fragment(){
 vec2 p=UV-.5;
 float t=phase.x;
 float f=phase.y;
 vec3 a=texture(TEXTURE,UV).rgb;
 float h=abs(p.y);
 float x=abs(p.x);
 float w=.043+.169*smoothstep(.052,.197,h);
 float fill=line(x,w)*(1.-smoothstep(.272,.289,h))*(1.-smoothstep(.181,.211,x));
 float wall=x/max(w,.015);
 float k=grain(floor(vec2(UV.x*164.,(UV.y-.023*t)*233.)));
 float d=grain(floor(vec2(UV.x*93.,UV.y*129.-t*171.)));
 float top=-.203-.102*f-.039*wall*wall+.004*sin(41.*p.x+6.*t);
 float lower=.278-.147*pow(f,.7)+.037*wall+.004*sin(34.*p.x+t*2.89);
 float bulk=smoothstep(top-.004,top+.004,p.y)*(1.-smoothstep(-.108,-.059,p.y))*smoothstep(.782,1.,1.0-.236*f*f*f);
 float foot=smoothstep(lower-.005,lower+.006,p.y);
 float fall=bell((p.x-.005*sin(43.*p.y+t*3.))*(89.-34.*d))*(1.-smoothstep(.776,.965,f));
 float pile=fill*clamp(bulk+foot+.91*fall,.0,1.);
 vec3 warm=mix(vec3(.79,.273,.027),vec3(1.,.781,.126),.381+.413*k+.284*d-.392*wall);
 warm+=vec3(1.,.736,.352)*(bell((p.y-lower)*177.)+bell((p.y-top)*191.)+fall*.562);
 a=mix(a,warm,pile*.889);
 a+=vec3(.556,.823,1.)*fill*(.286*bell((p.x+.107)*69.)+.374*bell((p.x-.174)*91.));
 a+=vec3(1.,.683,.138)*bell(p.x*16.)*fill*(.193+phase.z*.287);
 a+=vec3(1.,.795,.486)*bell((p.x-.26*p.y-phase.w)*23.)*(.22+.409*a.r);
 COLOR=vec4(a,COLOR.a);
}
"""
func install(host: Node2D) -> void:
	if program==null:
		program=Shader.new()
		program.code=SAND
	fill=ShaderMaterial.new()
	fill.shader=program
	material=fill
	show_behind_parent=true
	host.add_child(self)
	visible=false
func set_time(tex: Texture2D,p: Vector2,height: float,angle: float,opacity: float,time: float,fraction: float,flash: float) -> void:
	visible=opacity>.004 and height>.74
	if not visible:return
	texture=tex
	position=p
	scale=Vector2.ONE*height/tex.get_height()
	rotation=angle
	modulate.a=opacity
	fill.set_shader_parameter("phase",Vector4(time,clampf(fraction,.0,1.),flash,fposmod(1.76*time,1.881)-.991))

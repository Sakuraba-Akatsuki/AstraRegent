extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
# All meshes are shaded in the actor's local space. Only the far field lives
# behind the combatants. The inherited sync owns time, contacts and opacity.
const SUN := Color("ffd582")
const INDIGO := Color("8884ff")
const COPPER := Color("ff753b")
const PRISM := preload("res://astra_regent/vfx/rp_v2_glass.png")
const CP := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform sampler2D mineral : filter_linear,repeat_enable;
uniform sampler2D smoke : source_color,filter_linear,repeat_disable;
uniform sampler2D dust : source_color,filter_linear,repeat_disable;
uniform sampler2D prism : source_color,filter_linear,repeat_disable;
uniform sampler2D caustics : source_color,filter_linear,repeat_disable;
uniform vec4 state;
uniform float quality;
varying float intensity;
void vertex(){intensity=COLOR.a;}
float sat(float x){return clamp(x,0.,1.);}
float gaussian(float x){return exp(-x*x);}
float glow(float x,float sharp){return exp(-abs(x)*sharp);}
mat2 rot(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float rim(float d,float w,float px){return 1.-smoothstep(w,w+px,abs(d));}
vec3 cloud(vec2 uv){return texture(smoke,clamp(uv,vec2(.001),vec2(.999))).rgb;}
vec3 space(vec2 uv){
 vec4 sp=texture(dust,clamp(uv,vec2(.001),vec2(.999)));
 return sp.rgb*sp.a;
}
float burst(vec2 p){
 vec2 q=abs(p);
 return .94*glow(length(p),5.)+.72*glow(q.x+q.y*39.,3.)+.74*glow(q.y+q.x*27.,2.);
}
// Read the interior and one moving bevel from Particle Wall's actual atlas.
// Each face has its own orientation. None of the outer hexagon is stamped
// over a different silhouette.
vec3 crystal(vec2 st,float turn,float tick){
 vec2 inside=.5+clamp(rot(turn)*st,vec2(-.283),vec2(.283));
 vec3 body=texture(prism,inside).rgb;
 vec4 pool=texture(caustics,.5+.41*rot(.26*turn+tick*.12)*st);
 return body*vec3(.9,1.08,1.13)+vec3(.16,.69,.87)*pool.a*.68;
}
vec3 facetGlint(float f,float u){
 vec2 d=vec2(.5+.196*sin(u),.5-.39);
 return texture(prism,d+vec2(.0,.008*f)).rgb;
}
"""

func field(tag: String,code: String,behind: bool=false,source: Texture2D=FLOW) -> Sprite2D:
	var view := Sprite2D.new()
	view.texture=source
	view.name="Astral_"+tag
	var mat := ShaderMaterial.new()
	mat.shader=program("cosmic01_"+tag,code)
	mat.set_shader_parameter("quality",float(tier))
	mat.set_shader_parameter("mineral",bank.v5_turbine)
	mat.set_shader_parameter("smoke",bank.v5_brine)
	mat.set_shader_parameter("dust",STARS)
	mat.set_shader_parameter("prism",PRISM)
	mat.set_shader_parameter("caustics",CAUSTIC)
	view.material=mat
	view.hide()
	if behind and is_instance_valid(rear):
		rear.add_child(view)
	else:
		view.show_behind_parent=behind
		add_child(view)
	return view

func place(view: Sprite2D,center: Vector2,extent: Vector2,rot: float,opacity: float,params: Vector4) -> void:
	view.visible=opacity>.004 and minf(extent.x,extent.y)>1.
	if not view.visible:return
	view.position=center
	view.scale=extent/view.texture.get_size()
	view.rotation=rot
	view.modulate.a=clampf(opacity,0.,1.)
	view.material.set_shader_parameter("state",params)

# Never hand a forging flash to another Regent, or to a second possible target.
var _blade_ref: WeakRef
var _scan_at := .0
var _blade_tip := HAND
var _blade_xf := Transform2D.IDENTITY
func blade_anchor() -> bool:
	if _blade_ref==null or not is_instance_valid(_blade_ref.get_ref()):
		if t<_scan_at:return false
		_scan_at=t+.108
		var owned := _owned_blades()
		if owned.size()!=1:return false
		_blade_ref=weakref(owned[0])
	var blade: Sprite2D=_blade_ref.get_ref()
	if not is_instance_valid(blade) or not blade.is_visible_in_tree() or blade.texture!=BLADE:return false
	_blade_xf=inverse*blade.get_global_transform_with_canvas()
	var center := _blade_xf*blade.get_rect().get_center()
	var axis := _blade_xf.y*BLADE.get_height()
	if absf(center.x)>670. or center.y< -747. or center.y>72. or axis.length()<65. or axis.length()>605.:return false
	_blade_tip=center-axis*.22
	return true

# Render charged sparks along a shallow ellipse in world space. The depth
# factor changes their size, so the back of the orbit stays readable.
func corona(p: Vector2,radii: Vector2,rot: float,spin: float,a: float,hue: Color,num: int=38) -> void:
	if a<.012:return
	for i in range((num*(2+tier))/4):
		var u := G*i+spin*(.52+.4*sin(i*7.8))
		var n := Vector2.from_angle(u)
		var size := .56+.42*n.y
		var pt := p+(n*radii*(1.+.14*sin(i*93.3+t*2.1))).rotated(rot)
		var dir := Vector2(-n.y*radii.x,n.x*radii.y).angle()+rot
		light(pt,Vector2(8.+11.*size,1.65+2.1*size),hue,a*(.36+.58*size),dir)
		if i%9==0:glint(pt,3.+5.*size,IVORY,a*.79,u)

func cast_point(u: float,v: float) -> Vector2:
	return wall(clampf(u,.1,.9),clampf(v,.15,.58))

func screen_uv(local: Vector2) -> Vector2:
	return get_global_transform_with_canvas()*local/viewport_size

func arrival(event: String,span: float=.28) -> float:
	return smoothstep(0.,span,ready_at(event))

func quench(p: Vector2,age: float,hue: Color,radius: float=140.) -> void:
	if age<0. or age>.67:return
	var s := 1.-pow(1.-age/.67,3.)
	var a := 1.-smoothstep(.09,.62,age)
	light(p,Vector2(1.8,.71)*radius,hue,.65*a)
	glint(p,(.42+.37*s)*radius,IVORY,a,.03)
	for j in range(6+6*tier):
		var n := Vector2.from_angle(G*j)
		var d := radius*(.37+.37*absf(cos(j*56.))+.18*float(j%2))
		var pos := p+n*d*s+Vector2.DOWN*age*age*72.
		light(pos,Vector2(23.-20.*s,2.+float(j%3)),hue,a,n.angle())
		draw_circle(pos,1.+float(j%3)*.6,Color(IVORY,a))

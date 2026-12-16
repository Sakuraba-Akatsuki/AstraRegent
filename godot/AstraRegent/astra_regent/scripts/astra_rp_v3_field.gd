extends Node2D
# One transient per confirmed card instance. All positions below are local to
# the Regent's board layer. Never sample the screen, change timing or allocate
# an effect for an enemy that has not been reported by the game.
const CLOUDS := preload("res://astra_regent/vfx/rp_v2_clouds.png")
const STARS := preload("res://astra_regent/vfx/rp_v2_stars.png")
const FLOW := preload("res://astra_regent/vfx/rp_v2_flow.png")
const ROCK := preload("res://astra_regent/vfx/rp_v2_basalt.png")
const FAULT := preload("res://astra_regent/vfx/rp_v2_fissure.png")
const CAUSTIC := preload("res://astra_regent/vfx/rp_v2_caustics.png")
const BLADE := preload("res://astra_regent/ui/sovereign_blade.png")
const HAND := Vector2(66.,-186.)
const HEART := Vector2(0.,-175.)
const CROWN := Vector2(0.,-321.)
const IVORY := Color("fff5d2")
const GOLD := Color("ffc24c")
const ICE := Color("83e4ff")
const HOT := Color("ff5e26")
const BLUE := Color("5376ff")
const ROSE := Color("fc6ddf")
const MINT := Color("72ffd8")
const WHITE := Color.WHITE
const G := 2.39996323
const CACHE_LIMIT := 46137344
static var _textures: Dictionary={}
static var _memory := 0
static var _programs: Dictionary={}
var bank := {}
var kind := ""
var t := 0.
var since := -1.
var last := -1.
var target := Vector2.ZERO
var ht := Vector2.ZERO
var ft := Vector2.ZERO
var tier := 0
var size_k := 1.
var done := false
var steps := 0
var life := 0.
var left := 0.
var tail := 0.
var surge := 0.
var finish := 0.
var sig: Dictionary
var moment: Dictionary
var hits: Array
var last_main := {}
var is_trigger := false
var is_deferred := false
var tint := WHITE
var gradient: Texture2D
var rear: Node2D
var host: Control
var sky: Sprite2D
var sm: ShaderMaterial
var aspect := 1.77778
var inverse: Transform2D
var viewport_size := Vector2.ZERO
var pole := Vector2(.72,.265)
var power := 0.
var pulse := 0.

static func warm(names: Array) -> void:
	for key in names:
		var texture: Texture2D=_textures.get(key)
		if texture:
			_textures.erase(key)
			_textures[key]=texture
			continue
		var path := "res://astra_regent/vfx/rp_v3_"+str(key)+".png"
		texture=load(path)
		if texture==null:
			continue
		_textures[key]=texture
		_memory+=texture.get_width()*texture.get_height()*4
		while _memory>CACHE_LIMIT and _textures.size()>1:
			var oldest: String=_textures.keys()[0]
			var item: Texture2D=_textures[oldest]
			_memory-=item.get_width()*item.get_height()*4
			_textures.erase(oldest)

static func program(id: String,code: String) -> Shader:
	if not _programs.has(id):
		var sh := Shader.new()
		sh.code=code
		_programs[id]=sh
	return _programs[id]

func start(id: String,quality: int,radial: Texture2D,back_layer: Control,info: Dictionary,observed: Dictionary) -> void:
	name="AstraNova_"+id+"_"+str(get_instance_id())
	kind=id
	tier=quality
	size_k=[.71,.9,1.][tier]
	gradient=radial
	tint=Color(info.tint)
	tail=float(info.tail)
	is_trigger=observed.has("trigger")
	is_deferred=observed.has("deferred")
	warm(info.art)
	for image in info.art:
		bank[image]=_textures[image]
	if not is_trigger and not is_deferred and tier>0 and is_instance_valid(back_layer):
		host=back_layer
		rear=Node2D.new()
		rear.name="AstraRepertoireSky_"+id+"_"+str(get_instance_id())
		rear.hide()
		host.add_child(rear)
		rear.draw.connect(_distant)
	_build()

func _build() -> void:
	pass
func _distant() -> void:
	pass
func _tick() -> void:
	pass
func _night(code: String,main: Texture2D=CLOUDS) -> void:
	if not is_instance_valid(rear):
		return
	sky=Sprite2D.new()
	sky.texture=main
	sky.show_behind_parent=true
	sm=ShaderMaterial.new()
	sm.shader=program("sky_"+kind,SHARED+code+CLOSE)
	sm.set_shader_parameter("sparkles",STARS)
	sm.set_shader_parameter("flow",FLOW)
	sm.set_shader_parameter("clouds",CLOUDS)
	sky.material=sm
	rear.add_child(sky)

func clear() -> void:
	hide()
	if is_instance_valid(rear):
		rear.hide()
		rear.queue_free()
	rear=null
	host=null
	sky=null
	sm=null
	bank.clear()

func _exit_tree() -> void:
	clear()

func wall(u: float,v: float) -> Vector2:
	return inverse*(viewport_size*Vector2(u,v))
func ready_at(event: String) -> float:
	return t-float(moment.get(event,t+10.))
func age_of(hit: Dictionary) -> float:
	return t-float(hit.at)
func sync(age: float,land: float,aim: Vector2,events: Dictionary,times: Dictionary,contacts: Array,batches: int,recent: float,opacity: float,limit: float,ended: bool) -> void:
	t=age
	since=t-land if land>=0. else -1.
	last=t-recent if recent>=0. else -1.
	sig=events
	moment=times
	hits=contacts
	steps=batches
	target=aim
	done=ended
	life=opacity
	left=limit-t
	surge=1.-smoothstep(.012,.26,last) if last>=0. else 0.
	finish=1.-smoothstep(.0,minf(tail*.58,.89),left)
	if not hits.is_empty():
		last_main=hits.back()
		for i in range(hits.size()-1,-1,-1):
			if hits[i].main:
				last_main=hits[i]
				break
	if not last_main.is_empty():
		ht=last_main.p
		ft=last_main.foot
	else:
		ht=aim
		ft=aim+Vector2.DOWN*74.
	var xf := get_global_transform_with_canvas()
	viewport_size=get_viewport_rect().size
	inverse=xf.affine_inverse()
	aspect=viewport_size.aspect()
	pole=Vector2(clampf((xf*ht).x/viewport_size.x,.644,.785),.264)
	pulse=clampf(float(steps),.0,32.)
	power=surge
	_tick()
	if is_instance_valid(rear) and is_instance_valid(host) and host.is_inside_tree():
		rear.transform=host.get_global_transform_with_canvas().affine_inverse()*xf
		rear.modulate.a=life
		rear.visible=life>.002
		if is_instance_valid(sky):
			var scale_to_local := Vector2(1./xf.x.length(),1./xf.y.length())
			sky.position=wall(.5,.406)
			sky.scale=viewport_size*Vector2(1.1,.868)*scale_to_local/sky.texture.get_size()
			sm.set_shader_parameter("layout_uv",Vector4(pole.x,pole.y,aspect,float(tier)))
			sm.set_shader_parameter("phase",Vector4(t,power,pulse,finish))
			sm.set_shader_parameter("strength",opacity*(.86 if tier==1 else 1.))
		rear.queue_redraw()
	queue_redraw()

# Drawing primitives. Texture dimensions in world units are half extents.
func picture(n: Node2D,art: Texture2D,p: Vector2,r: Vector2,angle: float=0.,a: float=1.,c: Color=WHITE) -> void:
	if a<.005 or absf(r.x)<.35 or absf(r.y)<.35:
		return
	n.draw_set_transform(p,angle,Vector2(signf(r.x),signf(r.y)))
	n.draw_texture_rect(art,Rect2(-r.abs(),r.abs()*2.),false,Color(c,clampf(a,0.,1.)))
	n.draw_set_transform(Vector2.ZERO)
func icon(key: String,p: Vector2,r: float,angle: float=.0,a: float=1.,col: Color=WHITE) -> void:
	var tex: Texture2D=bank[key]
	picture(self,tex,p,Vector2(r,r*tex.get_height()/tex.get_width()),angle,a,col)
func light(p: Vector2,r: Vector2,col: Color,a: float,angle: float=.0) -> void:
	picture(self,gradient,p,r,angle,a,col)
func glint(p: Vector2,r: float,col: Color=IVORY,a: float=1.,rot: float=.0) -> void:
	if r<.75 or a<.01:
		return
	light(p,Vector2.ONE*r*2.1,col,.53*a)
	light(p,Vector2(r*1.57,r*.111),WHITE,a,rot)
	light(p,Vector2(r*.119,r*.94),WHITE,a,rot)
	if r>21.:
		draw_circle(p,.084*r,Color(WHITE,a))
func shard(i: int,p: Vector2,r: float,angle: float,a: float,col: Color=WHITE) -> void:
	if r<.73 or a<.006:
		return
	var q := Vector2((i%4)*256.,floorf((i%8)/4.)*256.)
	draw_set_transform(p,angle)
	draw_texture_rect_region(ROCK,Rect2(-r,-r,2.*r,2.*r),Rect2(q,Vector2(256.,256.)),Color(col,clampf(a,0.,1.)))
	draw_set_transform(Vector2.ZERO)

func sparks(p: Vector2,dt: float,col: Color,reach: float,angle: float=-1.571,strength: float=1.,seed_id: int=0,span: float=2.88) -> void:
	if dt<0. or dt>.84 or strength<.01:
		return
	for i in range(6+tier*9):
		var h := i+17*seed_id
		var f := dt/(.23+fposmod(13.131*h,.61))
		if f>=1.:
			continue
		var scale_amt := reach*(.44+.7*fposmod(h*.876,1.))
		var velocity := Vector2.from_angle(angle+span*(fposmod(G*h,1.)-.5))*scale_amt
		var q := p+velocity*(1.-pow(1.-f,2.2))+Vector2.DOWN*(.61*scale_amt*f*f)
		var alpha := strength*(1.-smoothstep(.09,1.,f))
		var n := (velocity*(1.-f)+Vector2.DOWN*.53*scale_amt*f).normalized()
		var l := (7.+float(i%7)*4.)*size_k*(1.-f*.87)
		light(q,Vector2(l*1.96,6.9),col,alpha*.89,n.angle())
		draw_line(q,q+n*l,Color(IVORY,alpha),1.34*size_k,true)
func trail(a: Vector2,b: Vector2,c: Vector2,d: Vector2,u: float,col: Color,width: float,opacity: float,span: float=.43) -> void:
	if u<=.0 or u>1.35 or opacity<.005:
		return
	var points := PackedVector2Array()
	var shades := PackedColorArray()
	var prev := a
	var count := 10+5*tier
	for i in range(count+1):
		var f := float(i)/count
		var k := clampf(u-(1.-f)*span,.0,1.)
		var pt := a.bezier_interpolate(b,c,d,k)
		var alpha := minf(1.,opacity)*f
		var v := pt-prev
		if v.length_squared()>.31 and i>0:
			light((pt+prev)*.5,Vector2(v.length()+width*1.4,width*(.25+f)),col,.62*alpha,v.angle())
			points.append(pt)
			shades.append(Color(col.lerp(WHITE,.41),alpha))
		prev=pt
	if points.size()>1:
		draw_polyline_colors(points,shades,maxf(width*.126,1.1),true)
	glint(prev,width*1.36,col,opacity,age_turn(u))
func age_turn(u: float) -> float:
	return .7*u
func paint_plane(p: Vector2,r: Vector2,dir: float,tex: Texture2D,alpha: float,col: Color=WHITE) -> void:
	picture(self,tex,p,r,dir,alpha,col)

const SHARED := """
shader_type canvas_item;
render_mode blend_mix,unshaded;
uniform sampler2D sparkles : source_color,filter_linear,repeat_disable;
uniform sampler2D clouds : filter_linear,repeat_disable;
uniform sampler2D flow : filter_linear,repeat_enable;
uniform sampler2D extra : source_color,filter_linear,repeat_disable;
uniform vec4 phase;
uniform vec4 layout_uv;
uniform float strength;
uniform vec3 pigment;
mat2 turn(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float gs(float d){return exp(-d*d);}
float haze(float d,float k){return exp(-abs(d)*k);}
float fade(float a,float b,float v){return 1.-smoothstep(a,b,v);}
vec3 glitter(vec2 uv,float t){
 vec4 lit=texture(sparkles,clamp(uv,vec2(.001),vec2(.999)));
 return lit.rgb*lit.a*(.75+.22*sin(t*4.+uv.x*512.+uv.y*21.));
}
void fragment(){
 vec2 uv=vec2(.5,.406)+(UV-.5)*vec2(1.1,.868);
 float t=phase.x;
 float strike=phase.y;
 float phase_id=phase.z;
 float cool=phase.w;
 float aspect=layout_uv.z;
 float quality=layout_uv.w;
 vec2 pos=(uv-layout_uv.xy)*vec2(aspect,1.);
 float r=length(pos);
 float a=atan(pos.y,pos.x+.000001);
 vec2 gust=texture(flow,UV*1.7+vec2(.016,-.052)*t).rg-.5;
 vec3 gas=texture(clouds,clamp(UV*.87+.05+.036*gust+vec2(.011,-.005)*t,vec2(.0),vec2(1.))).rgb;
 vec3 col=vec3(0.);
 float alpha=1.;
"""
const CLOSE := """
 float falloff=smoothstep(.012,.063,uv.y)*fade(.38,.689,uv.y);
 COLOR=vec4(col,alpha*falloff*strength);
}
"""

# AstraNova is a child of the cast, itself attached to the caster's FxLayer.
# Only tagged blade sprites from this viewport can be used for a hand-off.
func _caster_layer() -> Node:
	return get_parent().get_parent()

func _owned_blades() -> Array[Node]:
	var seat: String = _caster_layer().get_meta("astra_seat", "")
	var found: Array[Node] = []
	for blade in get_tree().get_nodes_in_group(&"astra_party_blades"):
		if blade.get_viewport() != get_viewport() or blade.is_queued_for_deletion():
			continue
		if blade.get_meta("astra_seat", "") == seat:
			found.append(blade)
	return found

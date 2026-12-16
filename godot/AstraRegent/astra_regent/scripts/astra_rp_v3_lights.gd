extends "res://astra_regent/scripts/astra_rp_v3_field.gd"
# Reusable lighting for shorter plays. World-bound planes only. Geometry,
# timing and events for the actual prop are implemented by each scene.
const VEIL := """
 vec3 hue=pigment;
 float f=gs(r*2.71);
 float w=gs(pos.y*11.);
 float opening=smoothstep(.0,.19,t);
 float beams=pow(.51+.48*cos(23.*a+1.49*gas.g-.42*t),5.);
 vec2 u=UV*.891+.041+gust*.036+pos*(.059*strike+.087*cool)*exp(-r*1.76);
 vec3 grit=texture(clouds,u+vec2(-.021,.03)*t).rgb;
 float medium=pow(.62*grit.g+.41*gas.b+.159*grit.r,2.2);
 col=vec3(.019,.022,.089)+hue*(.34*medium+.31*f);
 col+=glitter(u,t)*(.52+f*.42);
 col+=hue*(.26*beams+.49*strike)*f;
 col+=vec3(.38,.32,.26)*w*strike*f;
 alpha=(.486+.437*f)*opening*(1.-.54*cool);
"""
func environment(color: Color,code: String=VEIL,main: Texture2D=CLOUDS,extra: Texture2D=STARS) -> void:
	_night(code,main)
	if is_instance_valid(sm):
		sm.set_shader_parameter("pigment",Vector3(color.r,color.g,color.b))
		sm.set_shader_parameter("extra",extra)
func emitter(local: Vector2) -> void:
	pole=(get_global_transform_with_canvas()*local)/viewport_size
func beats(event: String,duration: float=1.) -> float:
	var d := ready_at(event)
	if d<0.:
		return .0
	return 1.-smoothstep(duration*.117,duration,d)
func fade_at(age: float,duration: float,delay: float=.0) -> float:
	return 0. if age<delay else 1.-smoothstep(delay+.096,duration+delay,age)
func disc(n: Node2D,tex: Texture2D,p: Vector2,r: Vector2,tumble: float,axis: float,alpha: float,tone: Color=WHITE) -> void:
	if minf(r.x,r.y)<.36 or alpha<.006:
		return
	var xf := Transform2D(axis,p).scaled_local(r)
	n.draw_set_transform_matrix(xf.rotated_local(tumble))
	n.draw_texture_rect(tex,Rect2(-1.,-1.,2.,2.),false,Color(tone,clampf(alpha,0.,1.)))
	n.draw_set_transform(Vector2.ZERO)
func streak(p: Vector2,q: Vector2,width: float,col: Color,a: float) -> void:
	var axis := q-p
	if a<.01 or axis.length()<.9:
		return
	light((p+q)*.5,Vector2(.79*axis.length(),width),col,a,axis.angle())
	light((p+q)*.5,Vector2(.64*axis.length(),width*.194),IVORY,a*.94,axis.angle())
func motes(center: Vector2,r: Vector2,hue: Color,a: float,spin: float=1.,count: int=23) -> void:
	if a<.01:return
	for j in range(count*(2+tier)/4):
		var u := fposmod(.622*j+t*.523,1.)
		var d := Vector2.from_angle(G*j+t*spin)
		var p := center+d*r*(.42+.62*u)
		var fade := a*sin(PI*u)
		if j%3==0: glint(p,9.+j%8,hue,fade,d.angle())
		else: light(p,Vector2(7.,3.),hue,fade,d.angle())
func afterimage(event: String,target_pos: Vector2,c: Color,origin: Vector2,duration: float=.72) -> void:
	var dt := ready_at(event)
	if dt<0. or dt>duration:
		return
	var f := dt/duration
	trail(origin,origin+Vector2(-44.,-214.),target_pos+Vector2(141.,-161.),target_pos,1.22*f,c,18.*size_k,1.-smoothstep(.57,1.,f))
	if f>.53:
		glint(target_pos,41.*size_k,c,sin(PI*f)*.94,.32)
func at_side() -> float:
	return 1. if (get_global_transform_with_canvas()*ht).x>viewport_size.x*.75 else -1.
func flash_ray(p: Vector2,q: Vector2,col: Color,width: float,a: float,tex: Texture2D) -> void:
	var v := q-p
	if v.length()<1. or a<.01:return
	picture(self,tex,(p+q)*.5,Vector2(v.length()*.54,width),v.angle(),a,col)
func crest(p: Vector2,alpha: float,scale_factor: float=1.) -> void:
	if alpha<.01:return
	var r := scale_factor*size_k
	glint(p,63.*r,tint,alpha,-.2)
	light(p,Vector2(138.,83.)*r,tint,.57*alpha)
func hero() -> Vector2:
	return HEART+Vector2(195.,-42.)

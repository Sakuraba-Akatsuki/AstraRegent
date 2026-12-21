extends Node2D
# Actor-local orrery, with two draw passes joined at the ascending and
# descending nodes. The game owns every spending counter and the refund.
const LIGHT := Color("fff5dd")
const BLUE := Color("62ddff")
const VIOLET := Color("a089ff")
const SUN := Color("ffbd59")
const LAVA := Color("ff7232")
const G := 2.39996323
const FLOW := preload("res://astra_regent/vfx/rp_v2_flow.png")
const SHELL := """
shader_type canvas_item;
render_mode blend_mix,unshaded;
uniform sampler2D detail : filter_linear,repeat_enable;
uniform sampler2D jets : filter_linear,repeat_enable;
uniform vec4 state;
uniform vec4 optic;
varying float strength;
void vertex(){strength=COLOR.a;}
float g(float x){return exp(-x*x);}
float fog(float x,float f){return exp(-abs(x)*f);}
float sat(float a){return clamp(a,.0,1.);}
mat2 axis(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
void fragment(){
 vec2 p=(UV-.5)*4.69;
 float t=state.x;
 float charge=state.y;
 float flash=state.z;
 float spin=state.w;
 float id=optic.x;
 float angle=optic.y;
 float aperture=optic.z;
 float large=optic.w;
 float pixel=max(.001,fwidth(p.x));
 vec2 q=axis(angle)*p;
 float len=length(q);
 float z=sqrt(max(.0,1.-len*len));
 vec3 normal=vec3(p,z);
 vec3 sun=normalize(vec3(cos(spin)*.61-.63,-.667,.313+.366*sin(spin)));
 float incidence=dot(normal,sun);
 float day=pow(sat(incidence*.916+.134),.57);
 float longitude=atan(q.x,z+.0001);
 vec2 ga=vec2(.45+.153*longitude+.237*id-t*.068,.5+.31*asin(clamp(q.y,-1.,1.)));
 vec3 swirls=texture(jets,ga).rgb;
 vec3 storms=texture(detail,ga*vec2(1.33,2.25)+swirls.rb*.072).rgb;
 float wind=sin(5.*longitude+6.7*q.y+t*.773)+.52*cos(7.53*q.y-3.2*longitude);
 float y=ga.y+.006*wind+.004*(storms.g-.5);
 vec3 gas=texture(jets,vec2(ga.x+.014*t,y)).rgb;
 // Broad bands survive the 30-pixel satellites' footprint. Reserve the
 // fine filaments for the large body, otherwise they shimmer under motion.
 float band=.56+.21*sin(48.*y+.18*wind)+.102*cos(81.*y+.186*wind)+.057*(gas.r-.48);
 if(id<4.&&mod(id,2.)>.5)band=.166+.49*smoothstep(-.16,1.,wind+.38*q.x)+.103*storms.r;
 float steam=.32*smoothstep(.27,.79,band);
 // Vary rotational bands and breakup by latitude and storm system.
 float vortexX=.274*cos(t*.887+id*1.739);
 vec2 low=vec2((q.x-vortexX)*.784,(q.y+.224-.12*sin(id*4.))*1.87);
 float curl=length(low);
 float eye=fog(curl-.187,28.);
 if(id<4.){
  float wisp=sin(48.*y+wind*.353+sin(14.*y+id*2.)*.539);
  float flow=.5+.39*wisp+.11*cos(84.*y);
  float detailMask=smoothstep(.26,.54,z);
  band=mix(band,.83*flow+.227*storms.b,.26*detailMask);
  steam+=.244*eye+.13*smoothstep(.51,.83,gas.b)*detailMask;
 }
 float isGold=max(charge,flash);
 vec3 rim=mix(vec3(.224,.629,1.),vec3(1.,.598,.124),isGold);
 vec3 deep=mix(vec3(.038,.048,.19),vec3(.428,.063,.014),isGold);
 vec3 high=mix(vec3(.314,.753,.995),vec3(1.,.831,.427),isGold);
 if(large>.5){
   deep=vec3(.016,.012,.136);
   high=mix(vec3(.45,.633,.976),vec3(.988,.771,.347),charge);
   rim=mix(vec3(.118,.615,1.),vec3(1.,.608,.186),charge);
   float vortex=length((q-vec2(.32-.174*t,-.176))*vec2(.87,1.88));
   band+=.083*sin(238.*y+.63*gas.r)+.047*cos(413.*y+1.57*gas.b)+.145*(swirls.r-.38);
   vec2 advection=vec2(longitude*.132+.511-t*.024,y);
  float jet=texture(jets,advection+storms.gb*.013).g;
  float ridge=sin(383.*y+5.7*jet+2.71*swirls.r);
  float silk=.56+ridge*.138+.19*cos(211.*y-wind+jet)+.182*storms.b;
  float polar=smoothstep(.566,.94,abs(q.y));
  band=mix(band,silk,.39)+.064*sin(76.*y-jet*1.61)*polar;
  steam+=.135*smoothstep(.47,.83,storms.b)+.26*fog(vortex-.146,47.);
  steam+=.121*fog(vortex-.204,47.)+.183*polar*jet;
  high=mix(high,vec3(.943,.742,.431),.48*eye+.191*smoothstep(.47,.66,jet));
 }
 vec3 rock=mix(deep,high,sat(band+.21*steam));
 rock=mix(rock,vec3(1.,.972,.882),steam*.488);
 if(large>.5)rock*=vec3(.88,.901,.959);
 float ringShade=abs(length(vec2(q.x,(q.y+z*aperture)*3.4))-1.531);
 float rings=smoothstep(.07,.13,aperture);
 float shadow=1.-rings*.47*(1.-smoothstep(.101,.207,ringShade));
 vec3 c=rock*(.143+1.08*day)*shadow+.074*deep;
 float fresnel=fog(len-1.,12.)*(.392+.74*day);
 c+=rim*(.33*fresnel+isGold*(.282+.117*day));
 c+=vec3(.776,.955,1.)*(.316+.478*day)*fog(len-.96,22.);
 float spec=pow(sat(dot(normal,normalize(sun+vec3(.0,.0,1.)))),15.);
 c+=high*spec*(.37+.47*isGold);
 float mask=1.-smoothstep(1.-pixel,1.+pixel,len);
 if(id<9.){
  float edgeWeather=pow(sat(1.-z),2.13);
  c+=vec3(.16,.42,.64)*edgeWeather*(.17+.597*day);
  c+=rim*(.116+.156*day)*fog(len-.856,15.);
  c+=vec3(.87,.449,.155)*fog(incidence+.12,21.)*steam*.23;
  c+=vec3(1.,.784,.434)*pow(sat(eye),1.81)*day*.163;
 }
 c=mix(rim*(.45+.53*fresnel+.412*flash),c,mask);
 float alpha=max(mask,fog(len-1.,5.)*(.67+.19*flash));
 if(id>9.){
  vec3 hue=vec3(.765,.394,1.);
  if(id>10.5)hue=vec3(.211,1.,.796);
  if(id>11.5)hue=vec3(1.,.389,.275);
  if(id>12.5)hue=vec3(1.,.838,.298);
  if(id>13.5)hue=vec3(.349,.552,1.);
  if(id>14.5)hue=vec3(1.,.275,.613);
  float edge=fog(len-.83,6.);
  c=hue*(.22+.46*day+.81*edge+charge*(.62+.33*day));
  c+=vec3(.95,.92,1.)*(spec*.91+.23*edge+charge*day*.67+flash*.532);
  alpha=max(mask,fog(len-1.,2.72)*(.46+.28*charge));
 }
 vec2 projected=vec2(q.x,q.y/max(.036,aperture));
 float radius=length(projected);
 float haze=smoothstep(1.166,1.44,radius)*(1.-smoothstep(1.56,1.99,radius));
 float rift=1.-.83*g((radius-1.617)*48.);
 float dust=.63+.124*cos(radius*109.)+.074*sin(radius*161.)+.13*cos(radius*31.);
 float edge=fog(radius-1.33,57.)+fog(radius-1.842,81.)+.45*fog(radius-2.052,126.);
 float arc=(haze*dust*rift+.58*edge)*rings;
 if(large>.5){
  float phi=atan(projected.y,projected.x+.00001);
  float bands=.65+.26*cos(154.*radius+.7*sin(5.5*phi))+.09*sin(radius*329.);
  float mist=fog(radius-1.56,6.8);
  float division=1.-.87*g((radius-1.706)*82.);
  float night=1.-.72*smoothstep(.37,1.4,projected.x)*g(projected.y*1.31);
  arc=(arc*(.59+.57*bands)+.19*mist+.14*fog(radius-1.954,79.))*division*night;
 }
 float ringLight=arc*mix(1.-mask,1.,smoothstep(-.03,.01,q.y));
 vec3 ring=mix(rim,vec3(1.,.908,.734),.61)*(.79+.39*dust+.29*edge);
 c=mix(c,ring,sat(ringLight*1.27));
 alpha=max(alpha,ringLight);
 float beam=flash*(.58*fog(p.y,16.)*fog(p.x,.58)+.61*fog(len,1.89));
 c+=vec3(1.,.818,.42)*beam;
 COLOR=vec4(c,strength*sat(alpha+beam)*(1.-smoothstep(2.08,2.329,len)));
}
"""

var _front: Node2D
var _fx: Node2D
var _halo: Texture2D
var _rock: Texture2D
var _air: Texture2D
var _shader: Shader
var _world: Sprite2D
var _near: Array[Sprite2D]=[]
var _far: Array[Sprite2D]=[]
var _clock := .0
var _tier := 1
var _counter := 4
var _more := PackedInt32Array()
var _phase := .0
var _tilt := .0
var _opened := .0
var _zoom := .0
var _radius := 1.
var _height := 1.
var _strength := .0
var _origin := Vector2.ZERO
var _glare := .0
var _scale := 1.
var _crowded := false
var _remote := false
var _solo := true
var _meter: Control
var _credits := {}
var _birth: Array[float]=[]
var _changed: Array[float]=[]
var _positions: Array[Vector2]=[]
var _radii: Array[float]=[]
var _moon_near: Array[Sprite2D]=[]
var _moon_far: Array[Sprite2D]=[]
const SHADES := [Color("ce8dff"),Color("59ffd2"),Color("ff855d"),Color("ffdf64"),Color("8aa4ff"),Color("ff7cba")]
var _trace := OS.get_environment("ASTRA_PREVIEW_TRACE")=="1"

func _sphere(layer: Node2D,number: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.name="OrbitalBody"+str(number)
	s.texture=FLOW
	s.hide()
	var m := ShaderMaterial.new()
	m.shader=_shader
	m.set_shader_parameter("detail",_rock)
	m.set_shader_parameter("jets",_air)
	s.material=m
	layer.add_child(s)
	return s

func bind_actor(actor: Node2D,light: Texture2D) -> void:
	_fx=actor
	_halo=light
	_remote=bool(actor.get_meta("astra_remote",false))
	_solo=int(actor.get_meta("astra_cp_party",1))<=1
	_rock=load("res://astra_regent/vfx/rp_v3_v5_turbine.png")
	_air=load("res://astra_regent/vfx/rp_v3_v5_geoid.png")
	_shader=Shader.new()
	_shader.code=SHELL
	_world=_sphere(self,8)
	_world.show_behind_parent=true
	_front=Node2D.new()
	_front.name="AstraOrbitalForeground"
	_front.draw.connect(_near_pass)
	actor.add_child(_front)
	for i in range(4):
		_far.append(_sphere(self,i))
		_near.append(_sphere(_front,i))
		_positions.append(Vector2.ZERO)
		_radii.append(1.)
	sleep_now()

func sleep_now() -> void:
	hide()
	if is_instance_valid(_front):_front.hide()
	if is_instance_valid(_fx):_fx.set_meta("astra_cp_orbit",false)
	_credits.clear()
	_birth.clear()
	_changed.clear()
	_more=PackedInt32Array()
	for body in _moon_far:body.hide()
	for body in _moon_near:body.hide()

func _exit_tree() -> void:
	sleep_now()
	if is_instance_valid(_front):_front.queue_free()

func _orbit(a: float,radial: float=1.,alt: float=.0) -> Vector3:
	# Camera is above the ecliptic. Positive Z is the half which passes
	# in front of the throne. Project, then rotate the orbital plane.
	var x := cos(a)
	var z := sin(a)
	var eccentric := 1.-.079*x
	var magnify := 1./(1.-.203*z)
	var xy := Vector2(_radius*x*eccentric,_height*z+alt).rotated(_tilt)
	var p := _origin+xy*radial*magnify
	return Vector3(p.x,p.y,z)

func _point(a: float,radial: float=1.,alt: float=.0) -> Vector2:
	var q := _orbit(a,radial,alt)
	return Vector2(q.x,q.y)

func _paint(body: Sprite2D,point: Vector2,radius: float,alpha: float,state: Vector4,optic: Vector4) -> void:
	body.visible=alpha>.008 and radius>.7
	if not body.visible:return
	body.position=point
	body.scale=Vector2.ONE*radius*4.69/FLOW.get_size()
	body.self_modulate.a=clampf(alpha,.0,1.)
	body.material.set_shader_parameter("state",state)
	body.material.set_shader_parameter("optic",optic)

func sync(clock: float,tier: int,slots: int,extra: PackedInt32Array,born: float,paid: float,credit: float,strength: float,surge: float,overlap: float) -> Vector2:
	var dt := clampf(clock-_clock,.0,.082)
	_clock=clock
	_tier=tier
	_counter=slots
	for key in _credits.keys():
		if clock-float(_credits[key].at)>.916 or key>extra.size():_credits.erase(key)
	_sync_moons(extra)
	_more=extra
	_crowded=bool(_fx.get_meta("astra_cp_crowned",false))
	if not visible:
		_phase=-.634
		show()
		_front.show()
		_fx.set_meta("astra_cp_orbit",true)
	var fresh := smoothstep(.0,.29,born)*(1.-smoothstep(.59,1.54,born))
	var primary := clock-float(_credits[0].at) if _credits.has(0) else 8.
	var returned := smoothstep(.0,.101,credit)*(1.-smoothstep(.379,1.05,credit))
	var advancing := 1.-smoothstep(.023,.391,paid)
	_glare=smoothstep(.0,.082,primary)*(1.-smoothstep(.258,.73,primary))
	_zoom=maxf(fresh,returned*.48)
	_opened=smoothstep(.0,.412,born) if extra.is_empty() else 1.
	_phase=fposmod(_phase+dt*(.646+fresh*3.21+advancing*1.55+returned*3.23),TAU)
	_tilt=-.199+.054*sin(clock*.68)-fresh*.111+returned*.086
	_scale=(1. if _solo else .794)*(.852 if _remote else 1.)
	_strength=strength*(.69+.147*tier)*(.763 if _remote else 1.)*(1.-.21*overlap)
	_origin=Vector2(13.,-207.-56.*fresh-14.*returned)
	var reach := (.48+.52*_opened)*_scale
	_radius=(249.+99.*_zoom)*reach
	_height=(79.+37.*_zoom)*reach
	var focus := _point(PI*1.751)
	var world_size := (94.+58.*tier)*fresh*_scale*(1. if _more.is_empty() else .726)
	var pos := Vector2(241.+178.*smoothstep(.0,1.42,born),-389.+84.*fresh)
	var visible_sky := fresh*(.92 if _solo else .43)
	if _remote or tier==0:visible_sky=.0
	_paint(_world,pos,world_size,visible_sky,Vector4(born,.34,.0,_phase),Vector4(1.,.321+.197*fresh,.224+.117*fresh,1.))
	for i in range(4):
		var a := _phase+PI*.5*i
		var point := _orbit(a)
		var p := Vector2(point.x,point.y)
		var near := point.z>=.0
		var live := slots>0 and i<4-slots
		var lit := 1. if live else .0
		var burst := maxf(_glare,advancing if i==3-slots else .0)
		var r := (16.8+12.*fresh+4.4*burst+1.77*lit)*_scale/(1.-.265*point.z)
		var alpha := _strength*(.821+.179*point.z)*(.56+.44*_opened)
		var tilt := (.34 if i%2==0 else -.24)+.18*sin(a)
		var light := Vector4(clock+i*8.19,maxf(lit,1.-smoothstep(.175,.486,primary)),burst,a)
		var phase := Vector4(float(i),tilt,.255 if i%2==0 and _more.is_empty() else .0,.0)
		if not near and _crowded and absf(p.x)>108.:
			near=true
			alpha*=smoothstep(108.,162.,absf(p.x))*.82
		_positions[i]=p
		_radii[i]=r
		_far[i].visible=false
		_near[i].visible=false
		var globe := _near[i] if near else _far[i]
		_paint(globe,p,r,alpha,light,phase)
		if globe.visible:_move_moons(i,globe,near,alpha)
	queue_redraw()
	_front.queue_redraw()
	return focus

func _sync_moons(extra: PackedInt32Array) -> void:
	if extra==_more:return
	var layers := mini(SHADES.size(),extra.size())
	# Keep a bounded pool for resolved moons, four on each pass. With more
	# than six extra powers the outer satellites use compact coloured sparks.
	while _moon_far.size()<4*layers:
		var ix := _moon_far.size()
		var far := _sphere(_far[ix%4],ix+10)
		var near := _sphere(_near[ix%4],ix+10)
		near.material=far.material
		_moon_far.append(far)
		_moon_near.append(near)
	for i in range(layers*4,_moon_far.size()):
		_moon_far[i].hide()
		_moon_near[i].hide()
	while _birth.size()<extra.size():
		_birth.append(_clock)
		_changed.append(-8.)
	_birth.resize(extra.size())
	_changed.resize(extra.size())
	for j in range(mini(extra.size(),_more.size())):
		if extra[j]!=_more[j]:_changed[j]=_clock
	if _trace:print("ASTRA_ORBIT moons=",extra.size()*4," extra=",extra)

func _moon_offset(i: int,j: int) -> Vector3:
	var row := floori(float(j)/6.)
	var n := mini(6,_more.size()-row*6)
	var a := _clock*(2.58-.068*i)*(-1. if row%2==1 else 1.)+i*G+TAU*(j%6)/float(n)
	var tilt := -.417+.212*sin(.671*_clock+i)+.08*i+.354*row
	var dist := _radii[i]*(1.88+.66*row)+3.8
	var z := sin(a)
	var p := Vector2(cos(a),z*.651).rotated(tilt)*dist/(1.-z*.135)
	return Vector3(p.x,p.y,z)

func _move_moons(i: int,globe: Sprite2D,near: bool,alpha: float) -> void:
	for j in range(mini(_more.size(),SHADES.size())):
		var ix := 4*j+i
		var moon := _moon_near[ix] if near else _moon_far[ix]
		var delta := _moon_offset(i,j)
		var born := smoothstep(.0,.41,_clock-_birth[j])
		var unlock := _clock-float(_credits[j+1].at) if _credits.has(j+1) else 8.
		var lit := 1. if i<4-_more[j] else .0
		var pulse := 1.-smoothstep(.114,.562,unlock)
		if i==3-_more[j]:pulse=maxf(pulse,1.-smoothstep(.0,.379,_clock-_changed[j]))
		var radius := _radii[i]*(.389+.038*delta.z+.042*pulse)*(1.-.033*j)*born
		var p := Vector2(delta.x,delta.y)*(1.+.84*(1.-born))
		# The planet is the satellite's real parent, so both use the same
		# transform. A moon changes depth at the nodes of its small orbit.
		moon.show_behind_parent=delta.z<.0
		_paint(moon,p/globe.scale,radius/globe.scale.x,alpha*born*(.88+.12*delta.z),
			Vector4(_clock,maxf(lit,1.-smoothstep(.17,.41,unlock)),pulse,_phase+delta.z),
			Vector4(10.+j,.4,.0,.0))

func credit(instance: int,amount: int) -> void:
	if amount<=0 or not visible or instance<0 or instance>_more.size():return
	var start := _positions[3]
	if instance>0:
		var offset := _moon_offset(3,instance-1)
		start+=Vector2(offset.x,offset.y)
	_credits[instance]={"at":_clock,"start":start,"amount":amount}
	_meter=null
	if not _remote:
		for face in get_tree().get_nodes_in_group(&"astra_cp_energy"):
			if face is Control and face.get_viewport()==get_viewport() and face.is_visible_in_tree():
				_meter=face
				break
	if _trace:print("ASTRA_ORBIT credit seat=",_fx.get_meta("astra_seat","")," HUD=",is_instance_valid(_meter)," index=",instance," amount=",amount)

func _flare(layer: Node2D,p: Vector2,extent: Vector2,angle: float,c: Color,alpha: float) -> void:
	if alpha<.014:return
	layer.draw_set_transform(p,angle)
	layer.draw_texture_rect(_halo,Rect2(-extent,extent*2.),false,Color(c,clampf(alpha,.0,1.)))
	layer.draw_set_transform(Vector2.ZERO)

func _arc(layer: Node2D,near: bool) -> void:
	var offset := .0 if near else PI
	var gain := _strength*(.58+.39*_zoom)
	var count := 30+12*_tier
	for j in range(3 if _tier>0 else 2):
		var pts := PackedVector2Array()
		var inks := PackedColorArray()
		for i in range(count+1):
			var a := offset+PI*i/count
			var v := 1.-.58*absf(sin(2.*a-_phase*.75))
			var shade := BLUE.lerp(SUN,.24+.22*sin(3.*a+_clock*.26))
			if j==2:shade=VIOLET
			pts.append(_point(a,1.+.037*j,j*3.4*sin(a+.48*_clock)))
			inks.append(Color(shade,gain*v*(.93 if j==0 else .46)))
		layer.draw_polyline_colors(pts,inks,1.42 if j==0 else .94,true)
	for i in range(4):
		var theta := _phase+PI*.5*i
		var lit := i<4-_counter and _counter>0
		var tint := SUN if lit or _glare>.46 else BLUE
		var tail := .676+.47*_zoom+.17*_glare
		for j in range(9+4*_tier):
			var f := float(j)/(9.+4.*_tier)
			var a := theta-f*tail
			if (sin(a)>=.0)!=near:continue
			var pt := _point(a)
			var v := (_point(a+.018)-pt).angle()
			var w := 1.-f
			_flare(layer,pt,Vector2(25.+18.*_zoom,3.6+8.*w)*_scale,v,tint,w*w*_strength*(.58+.31*_zoom))
		if _tier>0:
			# These grains follow the primary in both depth passes. Their
			# individual lifetimes do not depend on frame rate.
			for j in range(8+7*_tier):
				var u := fposmod(.617*j+_clock*(.79+.17*sin(i+j)),1.)
				var a := theta-u*tail*.81
				if (sin(a)>=.0)!=near:continue
				var scatter := (1.7+9.*u)*_scale
				var p := _point(a,1.+.029*u*sin(j*G),scatter*sin(j*2.38+_clock*1.47))
				var gain_k := _strength*(1.-u)*(.43+.61*_zoom)
				var axis := (_point(a+.02)-_point(a)).angle()
				if j%5==0:_flare(layer,p,Vector2(9.,2.)*_scale,axis,tint,gain_k)
				else:layer.draw_circle(p,(.86+1.04*(1.-u))*_scale,Color(tint.lerp(LIGHT,.42),gain_k))
		if (sin(theta)>=.0)==near:
			_flare(layer,_point(theta),Vector2.ONE*(46.+26.*_zoom)*_scale,.0,tint,_strength*(.43+.26*_zoom))
		if _near[i].visible==near and not _more.is_empty():
			var p := _positions[i]
			var angle := -.417+.212*sin(.671*_clock+i)+.08*i
			var r := _radii[i]*1.88+3.8
			var visibility := _strength*(.39 if _tier>0 else .23)*smoothstep(.0,.4,_clock-_birth[0])
			layer.draw_set_transform(p,angle,Vector2(1.,.651))
			layer.draw_arc(Vector2.ZERO,r,.0,TAU,28,Color(VIOLET,visibility),1.14,true)
			layer.draw_set_transform(Vector2.ZERO)
			for j in range(SHADES.size(),_more.size()):
				var shift := _moon_offset(i,j)
				var q := p+Vector2(shift.x,shift.y)
				var lit2 := i<4-_more[j] or _credits.has(j+1)
				var ink: Color=SHADES[j%SHADES.size()]
				layer.draw_circle(q,3.08*_scale,Color(ink,_strength))
				if lit2:layer.draw_circle(q,1.93*_scale,Color(LIGHT,_strength))
	var grains := (23+17*_tier) if _zoom<.05 else (48+31*_tier)
	for i in range(grains):
		var a := _phase*.67+G*i+sin(i*1.341)*_clock*.053
		if (sin(a)>=.0)!=near:continue
		var h := sin(i*5.17+_clock)*(.086+.141*_zoom)
		var p := _point(a,1.+h,11.*sin(i*3.72+_clock*.47))
		var bright := .21+.32*absf(sin(i*17.13+_clock*2.97))
		layer.draw_circle(p,(.67+float(i%3)*.44+.51*_zoom)*_scale,Color(SUN if i%3 else LIGHT,bright*_strength))

func _draw() -> void:
	_arc(self,false)

func _near_pass() -> void:
	_arc(_front,true)
	if _credits.is_empty():return
	var end := Vector2(63.,-177.)
	if is_instance_valid(_meter) and _meter.is_visible_in_tree() and not _remote:
		var center := _meter.get_global_transform_with_canvas()*(_meter.size*.5)
		if get_viewport_rect().has_point(center):
			end=_front.get_global_transform_with_canvas().affine_inverse()*center
	for index in _credits:
		_return_flow(index,end)

func _return_flow(index: int,end: Vector2) -> void:
	var e: Dictionary=_credits[index]
	var launch: Vector2=e.start
	var age := _clock-float(e.at)
	var head := smoothstep(.015,.632,age)
	var tail := smoothstep(.217,.841,age)
	var gain := 1.-smoothstep(.641,.896,age)
	var pt := launch
	var color: Color=SUN if index==0 else SHADES[(index-1)%SHADES.size()]
	var deviation := 73.*sin(index*G)
	for i in range(22):
		var f := float(i)/21.
		var u := lerpf(tail,head,f)
		var p := launch.bezier_interpolate(launch+Vector2(-143.+deviation,-146.),end+Vector2(-22.+deviation,-223.),end,u)
		var v := p-pt
		if v.length_squared()>.22:
			_front.draw_line(pt,p,Color(LIGHT,gain*f),2.51,true)
			_flare(_front,p,Vector2(v.length()+22.,11.),v.angle(),color,f*gain*.86)
		pt=p
	_flare(_front,pt,Vector2.ONE*(53.+10.*minf(2.,float(e.amount)-1.)),.0,color,.74*gain)
	_flare(_front,pt,Vector2(91.,8.),.12,LIGHT,gain)
	_flare(_front,pt,Vector2(8.,55.),.12,LIGHT,gain)

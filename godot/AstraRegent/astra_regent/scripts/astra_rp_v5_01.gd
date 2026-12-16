extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const PLASMA := preload("res://astra_regent/scripts/astra_rp_v5_plasma.gd")
const FLARE := Color("ff7934")
const FROST := Color("7ad8ff")
var smith := false
var short := false
var age := -1.
var fade := .0
var s := 1.
var body: Sprite2D
var thread: Sprite2D
var sword: Sprite2D
var blade: Vector2
var tip: Vector2
var pommel: Vector2
var angle := .0
var span := .0
var core: Vector2
var radius := .0
var shock := .0
var freeze := .0
var release := .0
var reveal := .0
var shell := .0
var steam: Array[Sprite2D]=[]
var originals: Array[WeakRef]=[]
var rest_at := HAND
var rest_dir := 1.57
var rest_len := 272.
var live_art: WeakRef
var start_alpha := 1.
var rescanned := false
var logged := false
func _restore() -> void:
	if live_art==null:return
	var item: Node2D=live_art.get_ref()
	live_art=null
	if not is_instance_valid(item) or item.get_meta("astra_v5",0)!=get_instance_id():return
	item.modulate.a=start_alpha
	item.remove_meta("astra_v5")
func clear() -> void:
	_restore()
	super.clear()
func _handover() -> void:
	if age<.0 or originals.size()!=1:return
	if release>=.997 or get_parent().get("_retired")>=.0:
		_restore()
		return
	var sprite: Sprite2D=originals[0].get_ref()
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():return
	var item := sprite.get_parent() as Node2D
	if item==null or item.name!="AstraBladeRoot":return
	if live_art==null:
		var prev_id: int=item.get_meta("astra_v5",0)
		if prev_id:
			var prev := instance_from_id(prev_id)
			if is_instance_valid(prev) and prev.has_method("_restore"):prev.call("_restore")
		if item.has_meta("astra_v5"):return
		live_art=weakref(item)
		start_alpha=item.modulate.a
		item.set_meta("astra_v5",get_instance_id())
	if item.get_meta("astra_v5",0)!=get_instance_id():return
	var cover := smoothstep(.0,.126,age)*(1.-smoothstep(.732,.967,release))
	item.modulate.a=start_alpha*(1.-cover)
	if not logged and cover>.9:
		logged=true
		if OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":print("ASTRA5 handover ",kind)
func _sprite(id: String,n: Node2D,tex: Texture2D,src: String,low: bool) -> Sprite2D:
	var p := Sprite2D.new()
	p.name="AstraFifth_"+id
	p.texture=tex
	p.show_behind_parent=low
	var m := ShaderMaterial.new()
	m.shader=program("fifth_"+id,src)
	m.set_shader_parameter("grain",bank.v5_turbine)
	if id=="plume" or id=="sun":m.set_shader_parameter("curl",FLOW)
	if id=="mist":m.set_shader_parameter("curls",FLOW)
	p.material=m
	p.visible=false
	n.add_child(p)
	return p
func _pose(sp: Sprite2D,where: Vector2,r: Vector2,a: float,weight: float) -> void:
	sp.visible=weight>.004 and r.x>1. and r.y>1.
	if not sp.visible:return
	sp.position=where
	sp.rotation=a
	sp.scale=2.*r/sp.texture.get_size()
	sp.modulate.a=clampf(weight,.0,1.)
func _build() -> void:
	smith=kind=="the_smith"
	short=is_trigger or is_deferred
	if short:return
	for node in _owned_blades():
		originals.append(weakref(node))
	if smith:
		environment(HOT,PLASMA.FURNACE,bank.v5_brine)
		body=_sprite("sun",rear if is_instance_valid(rear) else self,bank.v5_turbine,PLASMA.SUN,not is_instance_valid(rear))
		thread=_sprite("plume",self,bank.v5_turbine,PLASMA.SIPHON,true)
	else:
		environment(FROST,PLASMA.RIME,bank.v5_brine)
		for i in range(3):
			var plane: Node2D=rear if i<2 and is_instance_valid(rear) else self
			steam.append(_sprite("mist",plane,bank.v5_brine,PLASMA.MIST,i<2))
	sword=_sprite("blade",self,BLADE,PLASMA.TEMPER,true)
	sword.material.set_shader_parameter("cold",.0 if smith else 1.)
func _read_live() -> void:
	if originals.is_empty() and age>.05 and not rescanned:
		rescanned=true
		for node in _owned_blades():originals.append(weakref(node))
	for ref in originals:
		var sprite: Sprite2D=ref.get_ref()
		if not is_instance_valid(sprite) or sprite.texture==null or not sprite.is_visible_in_tree():continue
		var xf := inverse*sprite.get_global_transform_with_canvas()
		var center := xf*sprite.get_rect().get_center()
		if absf(center.x)>625. or center.y< -770. or center.y>96.:continue
		rest_at=center
		rest_dir=(-xf.y).angle()+PI*.5
		rest_len=clampf(xf.y.length()*sprite.get_rect().size.y,140.,561.)
		return
func _tick() -> void:
	s=size_k
	if short:return
	age=ready_at("forge")
	var dt := maxf(.0,age)
	fade=1.-smoothstep(.0,.58,finish)
	release=smoothstep(1.413,2.041,dt) if smith else smoothstep(1.124,1.739,dt)
	_read_live()
	_handover()
	if smith:_ignition(dt)
	else:_coolant(dt)
	var surface := .92*smoothstep(.79,1.65,dt) if smith else .94*smoothstep(.613,1.45,dt)
	sword.material.set_shader_parameter("reaction",Vector4(t,reveal,freeze,surface))
	_pose(sword,blade,Vector2(.5*BLADE.get_width()/BLADE.get_height(),.5)*span,angle,(1.-smoothstep(.69,1.,release))*smoothstep(.005,.12,reveal))
	tip=blade+Vector2.UP.rotated(angle)*span*.477
	pommel=blade+Vector2.DOWN.rotated(angle)*span*.459
func _ignition(dt: float) -> void:
	var full := smoothstep(.0,.31,t)
	var pull := smoothstep(.064,.679,dt)*(1.-smoothstep(.626,1.363,dt))
	var recoil := smoothstep(.336,1.591,dt)
	shell=smoothstep(.737,1.823,dt)
	shock=sin(PI*smoothstep(1.03,1.641,dt))
	power=shock
	pulse=dt
	core=wall(.712,.316) if tier>0 else Vector2(365.,-305.)
	core+=Vector2(56.*recoil-23.*pull,-21.*recoil)
	radius=(.472+.528*full)*(.99-.466*recoil)*s*(223. if tier>0 else 114.)
	var opening := smoothstep(.0,.225,t)
	var out := 1.-smoothstep(1.469,2.049,dt)
	var h := (593.+54.*shock)*s
	var start := wall(.277,.236) if tier>0 else Vector2(13.,-401.)
	if tier==0:h*=.802
	start+=Vector2(17.*pull,27.*(1.-full)-23.*shock)
	blade=start.bezier_interpolate(start+Vector2(-145.,-105.),rest_at+Vector2(-112.,-134.),rest_at,release)
	angle=lerp_angle(1.318+.073*smoothstep(.13,1.16,dt)+.015*sin(t*7.2),rest_dir,release)
	span=lerpf(h,rest_len,release)
	reveal=-.123+1.293*smoothstep(.234,1.061,dt)
	freeze=-.193+1.463*smoothstep(.941,1.476,dt)
	var focus := blade+Vector2.UP.rotated(angle)*span*(.476-.882*clampf(reveal,.0,1.))
	var axis := (core-focus).normalized()
	var from := core-axis*radius*.474
	var to := focus-axis*42.*s
	var v := to-from
	body.material.set_shader_parameter("stage",Vector4(t,pull,shock,shell))
	_pose(body,core,Vector2.ONE*radius*1.872,axis.angle(),opening*out)
	var reach := smoothstep(.054,.381,dt)
	var sweep := smoothstep(.893,1.29,dt)
	thread.material.set_shader_parameter("stage",Vector4(t,1.081*reach,pull,1.134*sweep))
	_pose(thread,(from+to)*.5,Vector2(v.length()*.5,(122.+65.*pull)*s),v.angle(),reach*(1.-smoothstep(.944,1.314,dt)))
	emitter(core.lerp(blade,.81*shock))
func _coolant(dt: float) -> void:
	var enter := smoothstep(.0,.33,t)
	var fall := smoothstep(.072,.489,dt)
	shock=sin(PI*smoothstep(.291,.783,dt))
	power=shock
	pulse=smoothstep(.337,1.041,dt)
	var spot := Vector2(279.,-180.) if tier>0 else Vector2(222.,-184.)
	core=spot+Vector2(0.,2.38*sin(t*4.018))
	radius=215.*s
	var h := (491.+12.*shock)*s
	var start := core+Vector2(-43.-39.*(1.-enter),-238.+116.*fall+77.*(1.-enter))
	blade=start.bezier_interpolate(start+Vector2(92.,-248.),rest_at+Vector2(135.,-137.),rest_at,release)
	span=lerpf(h*(.336+.664*enter),rest_len,release)
	angle=lerp_angle(2.556+.281*fall+.046*sin(t*3.6),rest_dir,release)
	reveal=-.1+1.314*smoothstep(.0,.279,t)
	freeze=-.195+1.43*smoothstep(.229,1.162,dt)
	shell=smoothstep(.24,1.244,dt)
	emitter(core+Vector2.UP*69.)
	for i in range(3):
		var front := 1. if i==2 else .0
		var k := -1. if i==0 else 1.
		var pos := core+Vector2(k*(66.+65.*shell)*(1.-front)+42.*front,53.*front-22.*i-43.*shell*(1.-front))*s
		var r := Vector2(228.+86.*shock,100.+74.*shock)*s
		if i==2:r*=Vector2(.678,.817)
		var a := k*(.14+.17*shell-.09*i)
		steam[i].material.set_shader_parameter("wind",Vector3(t*(.786+.336*i)+i*4.436,shell,front))
		_pose(steam[i],pos,r,a,enter*(1.-release)*(.777 if i==2 else .941))
func _distant() -> void:
	if short:return
	if smith:
		var pull := smoothstep(.148,.767,t)*(1.-smoothstep(1.074,1.479,t))
		for j in range(11+8*tier):
			var k := fposmod(t*.941+.613*j,1.)
			var pos := core.lerp(tip,k)+Vector2(61.*sin(G*j),74.*sin(PI*k)*cos(G*j))*s
			var a := (tip-core).angle()
			picture(rear,gradient,pos,Vector2(33.+j%7*3.,2.+j%3)*s,a,pull*sin(PI*k)*.783,IVORY)
	else:
		for j in range(14+tier*8):
			var k := fposmod(t*.561+.618*j,1.)
			var p := core+Vector2(378.*sin(G*j),-436.*k)*s
			picture(rear,gradient,p,Vector2(4.,14.)*s,-.119,sin(k*PI)*fade*.869,ICE)
func _draw() -> void:
	if short:
		afterimage("deferred",HAND,FROST,Vector2(-181.,-221.),.551)
		motes(HAND,Vector2(59.,69.)*s,FROST,fade_at(t,.519),1.43,9)
		return
	if not is_instance_valid(sword):return
	if smith:_shedding()
	else:_spray()
	if age<.0:return
	var guard := blade+Vector2.DOWN.rotated(angle)*span*.197
	var shine := smoothstep(.494,1.,freeze)*(1.-release)
	glint(guard,43.*s,IVORY,shine*.831,.311)
	light(guard,Vector2.ONE*52.*s,Color("ad7dff"),shine*.75)
	if release>.06 and release<.97:
		var q := sin(PI*release)
		light(blade,Vector2(69.,span*.9),GOLD if smith else ICE,.246*q,angle)
		glint(tip,39.*s,IVORY,q,.353)
func _shedding() -> void:
	if age<.0:return
	var tracing := smoothstep(.032,.224,reveal)*(1.-smoothstep(.856,1.14,reveal))
	var point := tip.lerp(pommel,clampf(reveal,.0,1.))
	var r := (41.+18.*sin(12.44*t))*s
	light(point,Vector2.ONE*103.*s,FLARE,tracing*.815)
	glint(point,r,GOLD,tracing,.184)
	var k := (1.-release)*smoothstep(.0,.146,reveal)
	light(blade,Vector2(74.,span*.81),FLARE,k*(.174+.387*shock),angle)
	streak(pommel,tip,34.*s,IVORY,.397*shock)
	var dz := age-1.091
	if dz>.0 and dz<.791:
		var size := smoothstep(.0,.681,dz)
		var power_k := 1.-smoothstep(.0,.756,dz)
		var q := blade+Vector2.DOWN.rotated(angle)*span*.047
		picture(self,CAUSTIC,q,Vector2(315.,218.)*size*s,.0,power_k*.132,FLARE)
		light(q,Vector2(371.+392.*size,27.-15.*size)*s,IVORY,power_k*.719,angle-PI*.5)
		for i in range(22+tier*19):
			var source := tip.lerp(pommel,fposmod(.618*i,1.))
			var side := -1. if i%2==0 else 1.
			var drift := Vector2(sin(G*i)*.47,side*(.34+fposmod(G*i,1.)))
			var p := source+drift*size*171.*s+Vector2.DOWN*63.*size*size
			var radius_m := s*(6.+i%11)*(1.-.642*size)
			if tier>0 and i%3==0:
				draw_set_transform(p,dz*4.49+G*i)
				draw_texture_rect_region(bank.vd_spall,Rect2(-Vector2.ONE*radius_m,Vector2.ONE*radius_m*2.),Rect2((i%4)*240.,(i%3)*240.,240.,240.),Color(WHITE,power_k))
				draw_set_transform(Vector2.ZERO)
			light(p,Vector2(radius_m*2.2,radius_m*.81),GOLD,power_k*.748,drift.angle())
	if age>.96:sparks(pommel,age-1.047,GOLD,182.*s,-.451,.863,9,4.884)
func _spray() -> void:
	if age<.173:return
	var age_k := age-.332
	var p := tip.lerp(pommel,clampf(freeze,.0,1.))
	var ring := smoothstep(.0,.743,age_k)
	var alpha := 1.-smoothstep(.318,.944,age_k)
	if freeze>.0 and freeze<1.:
		var w := 82.*s
		light(p,Vector2(w,w*.817),ICE,.921)
		glint(p,w*.673,IVORY,.897,.22)
		streak(p-Vector2(w*.831,.0),p+Vector2(w*.831,.0),15.*s,ICE,.918)
	if ring<=.0:return
	for i in range(12+tier*10):
		var side := -1. if i%2==0 else 1.
		var axis := Vector2(side*(.846+.423*sin(i*G)),-.312-fposmod(i*.783,1.))
		var u := clampf(age_k/(.48+fposmod(i*G,.48)),.0,1.)
		var q := core+axis*Vector2(191.,224.)*s*(1.-pow(1.-u,2.19))+Vector2.DOWN*188.*u*u*s
		var size := (14.+i%17)*s*(1.-u*.58)
		var a := alpha*(1.-smoothstep(.437,1.,u))*smoothstep(101.,172.,q.distance_to(Vector2(-2.,-222.)))
		if i%2==0:
			draw_set_transform(q,G*i+t*3.821,Vector2(.591+sin(.82*i+t)*.362,1.41))
			draw_texture_rect_region(bank.v5_ice,Rect2(-Vector2.ONE*size,Vector2.ONE*size*2.),Rect2((i%4)*192.,(floori(i/4.)%2)*192.,192.,192.),Color(WHITE,a))
			draw_set_transform(Vector2.ZERO)
		glint(q,size*.846,ICE,a,.368)
	for i in range(5+3*tier):
		var u := clampf((age_k-.053*i)*1.84,.0,1.)
		if u<.0 or u>=1.:continue
		var theta := G*i+u*3.7
		var axis := Vector2(81.*cos(theta),26.*sin(theta))
		var q := tip.lerp(pommel,clampf(freeze-.17,.0,1.))
		var cloud := q+axis*s*(.481+u)+Vector2.UP*u*98.*s
		light(cloud,Vector2(45.,21.)*s,FROST,sin(u*PI)*.313,theta)
	streak(core-Vector2(238.,.0)*ring*s,core+Vector2(238.,.0)*ring*s,18.*s,ICE,.978*shock)
	sparks(core,age_k,FROST,157.*s,-1.58,.74,6)

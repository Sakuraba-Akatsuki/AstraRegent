extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const REG := preload("res://astra_regent/scripts/astra_rp_v5b_regalia_sky.gd")
const AMBER := Color("ffad47")
const INDIGO := Color("aa83ff")
const RIME := Color("acefff")
const FLAME := Color("ff6a36")
const PEARL := Color("fff0da")
var iris: Sprite2D
var basin: Sprite2D
var focus := Vector2.ZERO
var pupil := Vector2.ZERO
var destination := Vector2.ZERO
var s := 1.
var glow := .0
var travel := .0
var rise := .0
var fade := .0
var unlock := .0
var first_stamp := -1.
var second_stamp := -1.
var paid_at := -1.
var paths: Array[Vector2]=[]
var local_counter := false
func _make(code: String,id: String,back: bool) -> Sprite2D:
	var node := Sprite2D.new()
	var mat := ShaderMaterial.new()
	node.name="AstraB_"+id
	node.texture=bank.v5_turbine
	mat.shader=program("regalia5b_"+id,code)
	if id=="gaze":
		mat.set_shader_parameter("nebula",bank.v5_galaxy)
		mat.set_shader_parameter("cells",bank.v5_turbine)
	else:
		mat.set_shader_parameter("gas",bank.v5_turbine)
	node.material=mat
	node.visible=false
	if back and is_instance_valid(rear):
		rear.add_child(node)
	else:
		add_child(node)
		node.show_behind_parent=true
	return node

func _put(node: Sprite2D,p: Vector2,r: Vector2,roll: float,k: float) -> void:
	node.visible=k>.007 and r.x>1. and r.y>1.
	if not node.visible:return
	node.scale=r*2./node.texture.get_size()
	node.position=p
	node.rotation=roll
	node.modulate.a=clampf(k,.0,1.)

func _build() -> void:
	match kind:
		"know_thy_place":
			environment(AMBER,REG.DUSK,bank.v5_galaxy)
			iris=_make(REG.WATCH,"gaze",true)
			basin=_make(REG.WELL,"gravity",false)
		"royal_gamble":
			environment(GOLD,REG.SPINDLE,bank.v5_galaxy)
			basin=_make(REG.WELL,"gravity",false)
			local_counter=not bool(_caster_layer().get_meta("astra_remote", false))
		"largesse":
			environment(INDIGO,REG.RIVER,bank.v5_galaxy)

func _tick() -> void:
	s=size_k
	fade=1.-smoothstep(.12,.992,finish)
	match kind:
		"know_thy_place": _watch()
		"royal_gamble": _orbit()
		"largesse": _carry()
	emitter(focus)

func _watch() -> void:
	if sig.has("power"):
		var stamp := float(moment.power)
		if first_stamp<.0:first_stamp=stamp
		elif stamp>first_stamp and second_stamp<.0:second_stamp=stamp
	var dt := t-first_stamp if first_stamp>=.0 else -1.
	var gap := smoothstep(.043,.402,t)*(1.-smoothstep(1.19,1.764,t))
	unlock=smoothstep(.174,.54,t)
	glow=sin(PI*smoothstep(.0,.674,dt))
	power=glow
	pulse=gap
	var aim_x := clampf((get_global_transform_with_canvas()*ht).x/viewport_size.x,.28,.87)
	focus=wall(clampf(.353+.482*aim_x,.651,.738),.265)
	if tier==0:focus=ht+Vector2(-58.,-224.)
	var span := (432. if tier>0 else 264.)*s*(.82+.18*unlock)
	var heading := focus.direction_to(ht)
	var roll := clampf(heading.x*.108,-.12,.12)
	var orbit := Vector2(-.204,-.063).lerp(heading.rotated(-roll)*Vector2(.168,.056),unlock)
	pupil=focus+orbit.rotated(roll)*span
	_put(iris,focus,Vector2(1.24,.665)*span,roll,smoothstep(.0,.141,t)*fade)
	var mat := iris.material as ShaderMaterial
	mat.set_shader_parameter("gaze",Vector4(t,gap,glow,unlock))
	mat.set_shader_parameter("shift",orbit)
	rise=smoothstep(.012,.463,dt)
	_put(basin,ft+Vector2.UP*4.,Vector2(234.,46.)*s*rise,-.029,.827*fade*rise)
	(basin.material as ShaderMaterial).set_shader_parameter("tide",Vector4(t,rise,.0,.0))

func _counter() -> Vector2:
	if local_counter:
		for icon_node in get_tree().get_nodes_in_group(&"astra_regent_star_counters"):
			if icon_node is Control and icon_node.get_viewport()==get_viewport() and icon_node.is_visible_in_tree():
				var ui := icon_node as Control
				var screen := ui.get_global_transform_with_canvas()*(ui.size*.5)
				if screen.is_finite() and get_viewport_rect().has_point(screen):
					return inverse*screen
	return HAND

func _orbit() -> void:
	if paid_at<.0 and sig.has("stars"):paid_at=maxf(.514,float(moment.stars))
	var dt := t-paid_at if paid_at>=.0 else -1.
	power=sin(PI*smoothstep(.0,.567,dt))
	pulse=smoothstep(.0,.834,dt)
	rise=smoothstep(.0,.489,t)
	glow=1.-smoothstep(.064,.386,dt)
	focus=HAND+Vector2(71.,-66.)*s
	destination=_counter()
	var r := (121.+34.*power)*s*rise
	_put(basin,focus,Vector2(r,r*.78),-.31-.71*t,glow*fade*rise)
	(basin.material as ShaderMaterial).set_shader_parameter("tide",Vector4(t,pulse,1.,.0))
	paths.clear()
	var count := clampi(int(sig.get("stars",0)),0,28)
	for j in range(count):
		var f := (j+.5)/count
		var a := -.547-2.3*f
		var orbit_r := (245.+124.*fposmod(G*j+.72,1.))*s
		var knot := focus+Vector2(cos(a)*.827,sin(a)*.816)*orbit_r
		knot.x=minf(wall(.409,.5).x,knot.x)
		knot.y=maxf(wall(.5,.108).y,knot.y)
		paths.append(knot)

func _carry() -> void:
	rise=smoothstep(.0,.34,t)
	travel=smoothstep(.237,1.419,t)
	unlock=smoothstep(1.123,1.617,t)
	var start := HAND+Vector2(51.,-52.)*s
	destination=target+Vector2.UP*102.*s
	var arc := Vector2.UP*151.*s
	focus=start.bezier_interpolate(start+arc,destination+arc,destination,travel)
	focus+=Vector2(21.,-36.)*s*sin(t*2.77)*(1.-travel)
	# Leave space above the wrist for the highest tips when the wing closes.
	focus.y=maxf(wall(.5,.089).y+245.*s,focus.y)
	power=beats("generate",.524)
	pulse=travel
	glow=sin(PI*smoothstep(1.05,1.719,t))

func _draw() -> void:
	match kind:
		"know_thy_place":_judgement()
		"royal_gamble":_fortune()
		"largesse":_gift()

func _brand(id: int,stamp: float) -> void:
	if stamp<.0:return
	var dt := t-stamp
	var f := smoothstep(.0,.185,dt)
	var side := -1. if id==0 else 1.
	var tone := FLAME if id==0 else INDIGO
	var p := ht+Vector2(side*85.,-41.-19.*sin(f*PI))*s
	var a := f*fade
	var w := (1.52-.52*f)*s
	var u := smoothstep(.0,.141,dt)
	var arc := Vector2(side*87.,-46.)
	if u<1.:trail(pupil,pupil+arc,p+arc,p,u,tone,19.*s,fade)
	light(p,Vector2.ONE*78.*s,tone,a*.91)
	sparks(p,dt-.093,tone,119.*s,-1.47,.79,id,4.74)
	for k in [-1,1]:
		var v := float(k)
		var line := PackedVector2Array()
		for loc in [Vector2(0.,-39.),Vector2(20.,-6.),Vector2(6.,14.),Vector2(0.,35.)]:
			var pos: Vector2=loc
			if id==1:pos.y=-pos.y
			line.append(p+pos*Vector2(v,1.)*w)
		draw_polyline(line,Color(tone,.77*a),5.*s,true)
		draw_polyline(line,Color(IVORY,a),1.4*s,true)
		var cut := p+Vector2(v*8.,-14.*side)*w
		streak(cut,p+Vector2(v*27.,21.*side)*w,5.4*s,tone,a)
	glint(p,17.*s,tone,a,.524*id)

func _judgement() -> void:
	if first_stamp<.0:return
	var dt := t-first_stamp
	var close := pupil.lerp(ht,.89)
	streak(pupil,close,14.*s,AMBER,glow*.49)
	glint(pupil,61.*s,AMBER,glow*.39,.013)
	light(ht,Vector2(162.,216.)*s,FLAME,.21*glow)
	_brand(0,first_stamp)
	_brand(1,second_stamp)
	for i in range(13+tier*9):
		var f := fposmod(dt*1.577+.618*i,1.)
		var a := G*i+1.16*f*f
		var d := Vector2(cos(a),.19*sin(a))
		var x := ft+d*s*(212.-176.*f)+Vector2.UP*(1.-f)*(32.+i%5*16.)*s
		shard(i,x,(6.+i%8)*s,a+f*4.,fade*rise*sin(f*PI),Color("b39ec7"))

func _star(p: Vector2,r: float,shade: Color,k: float,angle: float) -> void:
	if r<.7 or k<.006:return
	light(p,Vector2.ONE*5.3*r,shade,k*.45)
	light(p,Vector2(5.42,.212)*r,shade,k*.81,angle)
	light(p,Vector2(.222,3.488)*r,shade,k*.77,angle)
	draw_circle(p,r,Color(shade,.94*k),true,-1.,true)
	draw_circle(p,r*.796,Color(PEARL,.87*k),true,-1.,true)
	glint(p,2.63*r,shade,k,angle)
	glint(p,1.054*r,IVORY,k*.9,angle+PI*.25)

func _fortune() -> void:
	var dt := t-paid_at if paid_at>=.0 else -1.
	for i in range(5):
		var v := smoothstep(.013*i,.416+.016*i,t)
		if v>=1.:continue
		var a := TAU*i/5.-.79
		var from := focus+Vector2.from_angle(a)*Vector2(201.,131.)*s
		var c := focus+Vector2.from_angle(a+.94)*157.*s
		var b := focus+Vector2.from_angle(a+2.16)*72.*s
		var p := from.bezier_interpolate(c,b,focus,v)
		var k := smoothstep(.0,.102,t)*(1.-smoothstep(.762,1.,v))
		trail(from,c,b,focus,v,AMBER,13.*s,k,.54)
		_star(p,14.*s,AMBER,k,a+.931*t)
	if paid_at<.0 or dt<.0:return
	glint(focus,141.*s,AMBER,power,.093)
	light(focus,Vector2(253.,116.)*s,IVORY,power*.357)
	motes(focus,Vector2(327.,231.)*s,IVORY,power,.67,38)
	for i in range(paths.size()):
		var j := fposmod(float(i)*.618,1.)
		var age := dt-j*.122
		if age<.0:continue
		var hue := RIME if i%3==0 else GOLD
		var f := smoothstep(.0,.382,age)
		var k := (1.-smoothstep(.816,1.,f)) if f<1. else .0
		var q := paths[i]
		var mid := (q-focus).orthogonal()*.238
		var b := focus.lerp(q,.382)+mid
		var c := focus.lerp(q,.763)+mid*.71
		var p := focus.bezier_interpolate(b,c,q,f)
		var v := smoothstep(.433+j*.168,1.021+j*.233,age)
		var radius := (11.+6.*j+5.*power)*s
		if f<1.:trail(focus,b,c,q,f,hue,16.*s,k,.63)
		if v>.0:
			b=q+Vector2(53.-231.*j,-44.+44.*j)*s
			c=destination+Vector2(65.-117.*j,-287.+72.*j)*s
			p=q.bezier_interpolate(b,c,destination,v)
			trail(q,b,c,destination,v,hue,13.*s,fade*(1.-smoothstep(.86,1.,v)),.293)
		_star(p,radius*(1.-.46*v),hue,fade*smoothstep(.0,.133,age)*(1.-smoothstep(.869,1.,v)),.613*j+t*.392)
		if v>.922:glint(destination,37.*s,hue,fade*fade_at(age,.174,1.+j*.208),t*.2)

# Five fingertips radiate from a shared carpal joint. The ribs sweep back
# in depth as the membrane folds; the rear edge is scalloped between bones.
const TIPS := [Vector3(1.13,-.638,.035),Vector3(1.052,-.041,.037),Vector3(.809,.212,.131),Vector3(.488,.341,.157),Vector3(.105,.198,.13)]
const WRIST := Vector3(.419,-.472,.101)
func _project(v: Vector3,side: float,flap: float,spread: float,w: float) -> Vector2:
	var bend := v
	var lever := maxf(.0,v.x-.115)
	bend.z+=sin(PI*lever*.908)*.173*flap+.143*lever*lever
	bend.y-=lever*flap*.211
	var turn := (1.-spread)*1.357-.143*flap
	var dx := bend.x*cos(turn)-bend.z*sin(turn)
	var dz := bend.x*sin(turn)+bend.z*cos(turn)
	var point := Vector2(dx*side,bend.y-.066*dz)
	var perspective := 3.2/maxf(2.,3.7-dz)
	var roll := -.11*sin(PI*travel)+.062*sin(5.01*t)
	return focus+point.rotated(roll)*w*perspective

func _membrane(finger: int,u: float,v: float) -> Vector3:
	var start: Vector3=TIPS[finger]
	var stop: Vector3=TIPS[finger+1]
	var tip := start.lerp(stop,u)
	var curve := sin(u*PI)
	var rib := tip.lerp(WRIST,.296*curve)
	var w := WRIST.lerp(rib,v)
	w.y-=sin(PI*v)*(.189-.039*(finger+u))
	w.x+=sin(PI*v)*.122
	w.z-=sin(PI*v)*curve*.179
	return w

func _silk_triangle(a: Vector2,b: Vector2,c: Vector2,hue: Color,alpha: float) -> void:
	if absf((b-a).cross(c-a))<.56:return
	var pts := PackedVector2Array([a,b,c])
	var uv := PackedVector2Array()
	for p in pts:uv.append(Vector2(.527-.079*t,.413+.071*t)+(p-focus)*Vector2(.00128,.00132))
	draw_colored_polygon(pts,Color(hue,alpha),uv,bank.v5_brine)

func _wing(side: float,flap: float,spread: float,w: float,k: float) -> void:
	if k<.01 or w<2.:return
	var wrist := _project(WRIST,side,flap,spread,w)
	var elbow := _project(Vector3(.314,-.082,-.14),side,flap,spread,w)
	var root := _project(Vector3(.075,.162,.086),side,flap,spread,w)
	var feather := _project(Vector3(.533,-.742,.127),side,flap,spread,w)
	var rows := 4+tier
	var cols := 3+tier
	for n in range(4):
		var prev := PackedVector2Array()
		var bone := PackedVector2Array()
		var last_bone := PackedVector2Array()
		for j in range(rows+1):
			var v := float(j)/rows
			var line := PackedVector2Array()
			for i in range(cols+1):
				var u := float(i)/cols
				var point := _project(_membrane(n,u,v),side,flap,spread,w)
				line.append(point)
				if i==0:bone.append(point)
				if i==cols:last_bone.append(point)
				if i==0 or j==0:continue
				var normal := (line[i]-line[i-1]).normalized()
				var tint_amt := .5+.5*sin(normal.angle()*3.+v*4.+t*2.66+side)
				var hue := Color("bb95ff").lerp(Color("9eefff"),tint_amt)
				var alpha := k*(.473+.214*tint_amt)
				_silk_triangle(prev[i-1],line[i-1],line[i],hue,alpha)
				_silk_triangle(prev[i-1],prev[i],line[i],hue,alpha)
				if j==rows and i==cols:glint(point,17.*s,RIME,k,t*.4)
			prev=line
		if n==3:draw_polyline(last_bone,Color(RIME,.71*k),1.61*s,true)
		draw_polyline(bone,Color(INDIGO,.91*k),4.34*s,true)
		draw_polyline(bone,Color(PEARL,.93*k),1.66*s,true)
		draw_polyline(prev,Color(RIME,.85*k),1.56*s,true)
		streak(bone[0],bone[2],11.*s,INDIGO,k*.63)
		for j in range(3+tier*4):
			var u := fposmod(.617*j+.152*n,1.)
			var v := fposmod(.732*j+.183*n+.38*t,1.)
			var pos := _project(_membrane(n,u,v),side,flap,spread,w)
			glint(pos,(3.+4.*u)*s,RIME,sin(v*PI)*k,.41*j)
	var spars := PackedVector2Array([root,elbow,wrist,feather])
	draw_polyline(spars,Color(INDIGO,k),7.*s,true)
	draw_polyline(spars,Color(PEARL,k),3.*s,true)
	glint(wrist,25.*s,AMBER,k,.17)
	glint(feather,18.*s,IVORY,k,.084)
	streak(elbow,wrist,14.*s,INDIGO,k*.95)
	streak(wrist,feather,12.*s,AMBER,k*.81)

func _gift() -> void:
	var k := rise*fade
	if k<.007:return
	var wingbeat := sin(9.69*t-.538)
	var spread := .872-.631*smoothstep(.186,.624,t)+.759*unlock
	var w := (157.+74.*rise+24.*glow)*s
	var lit := 1.-smoothstep(.41,.93,unlock)
	var hue := RIME.lerp(PEARL,travel)
	var p := HAND+Vector2(51.,-52.)*s
	var v := Vector2.UP*151.*s
	trail(p,p+v,destination+v,destination,travel,INDIGO,27.*s,k*(1.-unlock),.288)
	light(focus,Vector2(229.,171.)*s,hue,.47*k)
	for i in range(2):
		_wing(-1. if i==0 else 1.,wingbeat,spread,w,k)
	_star(focus,43.*s,AMBER,k*lit,.092+t*.156)
	motes(focus,Vector2(152.,134.)*s,RIME,k*.76,-.721,28)
	var reveal := smoothstep(.129,.981,unlock)
	if reveal>.0:
		var r := Vector2(63.*(.082+.918*reveal),98.)*s
		picture(self,bank.prismcard,focus,r,.16-.25*reveal,k*reveal,Color("edf6ff"))
		glint(focus+Vector2(44.,-72.)*s,39.*s,IVORY,k*reveal,.14)
	glint(focus,136.*s,GOLD,glow*.716,.18*t)
	sparks(focus,t-1.326,AMBER,186.*s,-1.46,.83,4,4.911)
	if sig.has("generate"):glint(target,49.*s,RIME,power,.27)

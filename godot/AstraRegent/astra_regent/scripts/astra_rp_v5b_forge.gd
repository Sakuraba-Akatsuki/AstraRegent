extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const FIRE := preload("res://astra_regent/scripts/astra_rp_v5b_forge_fire.gd")
const AMBER := Color("ff9236")
const CINDER := Color("e74d34")
const SKY_BLUE := Color("8adeff")
var brief := false
var compact := false
var s := 1.
var fade := 1.
var hub := Vector2.ZERO
var lobe := Vector2.ZERO
var bead := Vector2.ZERO
var fire_age := -1.
var flash := 0.
var lock := 0.
var decay := 0.
var ring := 0.
var entry := HAND
var arc_start := Vector2.ZERO
var arc_end := Vector2.ZERO
var visual: WeakRef
var scan_at := .0
var on_blade := false
var primary: Sprite2D
var secondary: Sprite2D
var feed: Sprite2D
var sweep: Sprite2D
var mark: Sprite2D
func _layer(id: String,code: String,back: bool=false,tex: Texture2D=FLOW) -> Sprite2D:
	var item := Sprite2D.new()
	var shader_pass := ShaderMaterial.new()
	shader_pass.shader=program("v5b_forge_"+id,code)
	shader_pass.set_shader_parameter("grain",bank.v5_turbine)
	shader_pass.set_shader_parameter("curl",FLOW)
	item.material=shader_pass
	item.name="Corona_"+id
	item.texture=tex
	item.visible=false
	if back and is_instance_valid(rear):
		rear.add_child(item)
	else:
		item.show_behind_parent=back
		add_child(item)
	return item
func _build() -> void:
	brief=is_trigger or is_deferred
	compact=brief or tier==0
	mark=_layer("mark",FIRE.MARK,false,BLADE)
	feed=_layer("plasma",FIRE.ARC,true)
	match kind:
		"beat_into_shape":
			environment(GOLD,FIRE.TIDAL,bank.v5_brine)
			primary=_layer("iron",FIRE.ORE,true)
		"wrought_in_war":
			environment(HOT,FIRE.LIMB,bank.v5_turbine)
			sweep=_layer("ribbon",FIRE.ARC,true)
		"furnace":
			environment(HOT,FIRE.AURORA,bank.v5_brine)
			primary=_layer("nucleus",FIRE.STAR,true)
		"hammer_time":
			environment(ICE,FIRE.AURORA,bank.v5_brine)
			primary=_layer("nucleus",FIRE.STAR,true)
			secondary=_layer("dwarf",FIRE.STAR,true)
			sweep=_layer("channel",FIRE.ARC,true)
func _place(node: Sprite2D,p: Vector2,extent: Vector2,axis: float,opacity: float,uniforms: Vector4) -> void:
	node.visible=opacity>.004 and extent.x>1. and extent.y>1.
	if not node.visible:return
	node.material.set_shader_parameter("state",uniforms)
	node.modulate.a=clampf(opacity,.0,1.)
	node.position=p
	node.scale=extent/node.texture.get_size()
	node.rotation=axis
func _ribbon(node: Sprite2D,a: Vector2,b: Vector2,h: float,w: float,rise: float,curl: float,head: float,cut: float,alpha: float,time_k: float,ice: float=.0) -> void:
	var dir := b-a
	if alpha<=.005 or dir.length()<6.:
		node.hide()
		return
	var bend := rise if dir.x>=0. else -rise
	_place(node,(a+b)*.5,Vector2(dir.length(),h),dir.angle(),alpha,Vector4(time_k,bend,head,cut))
	node.material.set_shader_parameter("spice",Vector4(curl,.184*time_k,w/maxf(1.,h),ice))
func _observe() -> void:
	mark.hide()
	on_blade=false
	entry=HAND+Vector2(194.,-33.)
	if visual==null or not is_instance_valid(visual.get_ref()):
		if t<scan_at:return
		scan_at=t+.117
		var all := _owned_blades()
		if all.size()!=1:return
		visual=weakref(all[0])
	var blade: Sprite2D=visual.get_ref()
	if not is_instance_valid(blade) or not blade.is_visible_in_tree() or blade.texture!=BLADE:return
	if blade.get_parent().modulate.a<.94 or blade.modulate.a<.9:return
	var xf := inverse*blade.get_global_transform_with_canvas()
	var p := xf*blade.get_rect().get_center()
	var axis := xf.y*BLADE.get_height()
	if absf(p.x)>640. or p.y< -747. or p.y>72. or axis.length()<85. or axis.length()>580.:return
	on_blade=true
	mark.transform=xf
	entry=p-axis*.29
func _etch(dt: float,duration: float,amount: float) -> void:
	if dt<.0 or dt>=duration or not on_blade:return
	mark.visible=true
	var u := smoothstep(.0,duration,dt)
	mark.modulate.a=amount*smoothstep(.0,.084,dt)*(1.-smoothstep(.51,.984,u))
	mark.material.set_shader_parameter("state",Vector4(.95-1.04*u,t,.0,.0))
func _tick() -> void:
	_observe()
	s=size_k
	fade=(1.-smoothstep(.0,.793,finish))*smoothstep(.0,.127,t)
	fire_age=ready_at("trigger") if brief else ready_at("forge")
	match kind:
		"beat_into_shape":_collapse()
		"wrought_in_war":_eruption()
		"furnace":_section()
		"hammer_time":_binary()
func _collapse() -> void:
	var u := maxf(.0,since)
	lock=smoothstep(.0,.332,u)
	decay=smoothstep(.384,1.191,u)
	flash=sin(PI*smoothstep(.031,.437,u))
	power=maxf(surge,flash)
	pulse=lock*(1.-decay)
	# Keep the compressed edge above the rising damage number.
	var pos := ht+Vector2.UP*(379.-16.*lock)*s
	hub=pos+Vector2(-21.,-4.)*s
	emitter(hub)
	var axes := Vector2(277.+148.*lock,318.-219.*lock)*s
	var tilt := -.127+.32*(1.-lock)
	_place(primary,hub,axes,tilt,fade*(1.-decay),Vector4(t,lock,flash,decay))
	if fire_age<.0:return
	var stream := smoothstep(.106,.617,fire_age)
	var trail_end := smoothstep(.506,.923,fire_age)
	_ribbon(feed,hub,entry,179.*s,19.*s,-.163,.061,stream*1.091,trail_end,fade*(1.-trail_end),t)
	_etch(fire_age-.514,.963,.98)
func _eruption() -> void:
	# The off-centre stellar horizon in the shader intersects this footpoint.
	var u := maxf(.0,since)
	var swell := smoothstep(.0,.358,t)
	hub=wall(.326,.247) if not compact else ht+Vector2(-319.,-274.)*s
	emitter(ht+Vector2.UP*161.)
	arc_start=hub
	arc_end=ht
	flash=sin(PI*smoothstep(.0,.564,u))
	decay=smoothstep(.463,1.214,u)
	var reach := 1.136*smoothstep(.0,.168,t) if hits.is_empty() else 1.14
	var h := minf(819.,414.+.433*arc_start.distance_to(ht))*s
	if compact:h*=.721
	var w := (53.+44.*flash+29.*swell)*s
	_ribbon(sweep,arc_start,arc_end,h,w,-.238,.041,reach,1.07*decay,fade*(1.-.65*decay),.81*t)
	if fire_age<.0:return
	var front := smoothstep(.0,.567,fire_age)
	var cut := smoothstep(.449,1.139,fire_age)
	_ribbon(feed,ht,entry,347.*s,51.*s,-.193,.07,1.081*front,1.11*cut,(1.-cut)*fade,t*1.34)
	_etch(fire_age-.391,1.071,.91)
	power=maxf(surge,flash)
func _section() -> void:
	var age := ready_at("power")
	if brief:
		hub=entry+Vector2(17.,-48.)*s
		lock=1.
		flash=sin(PI*smoothstep(.0,.456,t))
		ring=(31.+21.*flash)*s
		fade=smoothstep(.0,.06,t)*(1.-smoothstep(.249,.69,t))
		_etch(t,.643,.79)
	else:
		hub=wall(.638,.332) if not compact else Vector2(393.,-298.)
		hub+=Vector2(14.*sin(t*1.751),29.*(1.-smoothstep(.0,.38,t)))
		lock=smoothstep(.0,.717,age)
		flash=sin(PI*smoothstep(.259,1.251,age))
		ring=(224. if not compact else 174.)*s*(.594+.406*smoothstep(.0,.417,t))
		if on_blade:_etch(age-.695,.982,.73)
	emitter(hub)
	power=flash
	_place(primary,hub,Vector2.ONE*3.42*ring,.0,fade,Vector4(t,lock,.0,flash))
	var to := entry if on_blade else HAND
	var w := (19. if brief else 46.)*s
	var reach := 1.11*smoothstep(.185,.903,age) if not brief else 1.11*smoothstep(.0,.184,t)
	var depart := smoothstep(1.18,1.89,age) if not brief else smoothstep(.26,.521,t)
	_ribbon(feed,hub+Vector2.LEFT*.121*ring,to,(111. if brief else 471.)*s,w,-.201,.063,reach,depart,fade*(1.-depart),t*.871)
func _binary() -> void:
	# Project a mildly eccentric orbit at inclination 55 degrees. The mass
	# ratio and barycentre stay constant even as the perspective changes.
	hub=wall(.507,.318) if not compact else Vector2(296.,-287.)
	if brief:hub=entry+Vector2.UP*69.
	emitter(hub)
	var orbit := t*(4.851 if brief else 3.737)+.234
	var ecc := .118
	var anomaly := orbit
	for j in range(3):
		anomaly-=(anomaly-ecc*sin(anomaly)-orbit)/(1.-ecc*cos(anomaly))
	var arm := Vector2(cos(anomaly)-ecc,.57358*sqrt(1.-ecc*ecc)*sin(anomaly)).rotated(-.178)
	var depth := sin(anomaly)*.81915
	var opening := smoothstep(.0,.314,t)
	var distance := (544. if not compact else 361.)*s*(.742+.258*opening)
	if brief:distance=159.*s
	lobe=hub-arm*distance*.398
	bead=hub+arm*distance*.602
	primary.z_index=0 if depth>0. else 1
	secondary.z_index=1 if depth>0. else 0
	var kick := ready_at("power") if not brief else fire_age
	flash=sin(PI*smoothstep(.0,.511,kick))
	power=flash
	ring=distance*.251*(1.-.121*depth)
	var dwarf := distance*.142*(1.+.185*depth)
	if brief:fade=smoothstep(.0,.069,t)*(1.-smoothstep(.374,.708,t))
	_place(primary,lobe,Vector2.ONE*3.42*ring,-.13,fade,Vector4(t,.0,.0,flash))
	_place(secondary,bead,Vector2.ONE*3.42*dwarf,.184,fade,Vector4(6.19+t,.0,1.,flash))
	var v := (bead-lobe).normalized()
	var a := lobe+v*ring*.659
	var b := bead-v*dwarf*.149
	_ribbon(sweep,a,b,distance*.521,distance*.069,.0,.168,1.11,-.1,fade,t*1.28,.925)
	_ribbon(feed,a,b,distance*.603,distance*.031,.0,.108,1.11,-.1,fade*.96,t*1.48,1.)
	if brief:_etch(fire_age,.608,.8)
func _distant() -> void:
	if brief:return
	match kind:
		"beat_into_shape":
			for j in range(12+tier*11):
				var side := -1. if j%2 else 1.
				var k := fposmod(t*1.58+j*.618,1.)
				var v := Vector2(side*(651.-563.*k),sin(j*G)*(376.-343.*k)).rotated(-.127)
				picture(rear,gradient,hub+v*s,Vector2(87.,2.+j%5)*s,v.angle(),sin(k*PI)*fade*(1.-decay),ICE if j%3 else GOLD)
		"wrought_in_war":
			for j in range(19+tier*8):
				var k := fposmod(.519*j+t*.71,1.)
				var p := hub.lerp(ht,k)+Vector2(111.*sin(j*G),-239.*sin(k*PI))*s
				picture(rear,gradient,p,Vector2(27.,5.)*s,.659,fade*sin(k*PI)*.61,AMBER)
		"furnace","hammer_time":
			for j in range(16+tier*13):
				var k := fposmod(.883*j+t*.36,1.)
				var a := G*j+.268*t
				var p := hub+Vector2.from_angle(a)*Vector2(850.,371.)*s*(.24+k)
				picture(rear,gradient,p,Vector2(9.+j%14,2.+j%4)*s,a,fade*sin(k*PI)*.884,ICE if j%5==2 else AMBER)
func _draw() -> void:
	if not is_instance_valid(primary) and kind!="wrought_in_war":return
	match kind:
		"beat_into_shape":_pressure()
		"wrought_in_war":_rain()
		"furnace":_magnetism()
		"hammer_time":_flux()
func _contact() -> void:
	for item in hits:
		var dt := age_of(item)
		var impact: Vector2=item.p
		var feet: Vector2=item.foot
		var burn := fade_at(dt,.652)
		if burn<=.0:continue
		light(feet,Vector2(196.,29.)*s,HOT,burn*.784)
		picture(self,FAULT,feet+Vector2.UP*16.,Vector2(187.,31.)*s,.0,burn*.628)
		glint(impact,106.*s,IVORY,burn,.047)
		sparks(impact,dt,AMBER,218.*s,-1.51,1.,3,4.162)
func _pressure() -> void:
	_contact()
	var impact := sin(PI*smoothstep(.0,.437,since))
	var beam := fade_at(since,.591)
	if beam>.0:
		streak(hub,ht,66.*s,GOLD,.864*beam)
		streak(hub-Vector2.RIGHT*291.*s,hub+Vector2.RIGHT*291.*s,24.*s,IVORY,.551*impact)
	var u := smoothstep(.0,.952,since)
	for i in range(13+12*tier):
		var dx := cos(G*i)
		var dy := sin(G*i)
		var d := Vector2(dx,dy)
		var radius_k := 1.+.246*sin(i*12.197)+.141*cos(i*8.11)
		var q := hub+d*Vector2(356.-227.*lock,231.-198.*lock)*s*radius_k
		q+=d*Vector2(248.,209.)*s*u*u+Vector2.DOWN*129.*u*u*s
		var stone := (6.+i%17)*s*(1.-.548*u)
		var alpha := fade*(1.-smoothstep(.564,1.,u))
		shard(i,q,stone,G*i+t*(3.+i%4),alpha,Color("ffd0a9"))
		light(q-d*stone*.72,Vector2(stone*1.714,stone*.597),AMBER,alpha*.822,d.angle())
	if fire_age<.0:return
	var bite := fire_age-.197
	sparks(hub,bite,HOT,208.*s,-1.511,1.,6,5.64)
	var cut := smoothstep(.109,.629,fire_age)
	glint(hub.lerp(entry,cut),61.*s,GOLD,sin(cut*PI),.131)
	glint(entry,51.*s,IVORY,fade_at(fire_age-.543,.521),.04)
func _rain() -> void:
	_contact()
	var dir := arc_end-arc_start
	var n := Vector2(-dir.y,dir.x).normalized()
	var motion := 1.-smoothstep(.571,1.18,since)
	var burn := fade*motion
	glint(hub,115.*s,IVORY,burn,.139)
	var h := minf(819.,414.+.433*dir.length())*s
	if compact:h*=.721
	for i in range(9+tier*16):
		var u := fposmod(.699*i+t*(.661+.119*(i%4)),1.)
		var p := arc_start.lerp(arc_end,u)+n*h*(-.241+.134*sin(i*G))*sin(PI*u)
		var fall := fposmod(i*.621+1.571*t,1.)
		p+=Vector2.DOWN*136.*s*fall*fall
		var alpha := burn*sin(u*PI)*sin(fall*PI)
		light(p,Vector2(4.,19.)*s,AMBER,alpha,-.382)
		if i%3==1:glint(p,12.*s,WHITE,alpha,-.25)
	if fire_age<.0:return
	for i in range(2+tier):
		var k := (fire_age-.048*i)*1.757
		var y := 107.+i*33.
		trail(ht,ht+Vector2(-171.,-y),entry+Vector2(214.,-y),entry,k,AMBER if i%2 else CINDER,14.*s,fade*.87,.238)
	glint(entry,71.*s,IVORY,fade_at(fire_age-.436,.596),.142)
func _magnetism() -> void:
	var d := hub.distance_to(entry)
	var amount := 2 if brief else 5+2*tier
	for i in range(amount):
		var angle := -.612+G*i+.177*t
		var start := hub+Vector2.from_angle(angle)*ring*.883
		var end := hub+Vector2.from_angle(angle+.816)*ring*.839
		var radius := ring*(1.236+.426*sin(i*2.413+t*1.64))
		var c1 := hub+Vector2.from_angle(angle-.196)*radius*1.21
		var c2 := hub+Vector2.from_angle(angle+.891)*radius*1.12
		var u := fposmod(t*(.791+.103*(i%4))+.638*i,1.)
		trail(start,c1,c2,end,u,AMBER,ring*.054,fade*sin(PI*u)*.851,.633)
	if brief:
		var k := smoothstep(.0,.362,t)
		streak(hub,entry,13.*s,AMBER,fade*flash)
		sparks(entry,t-.062,GOLD,103.*s,-1.341,fade,3,3.491)
		glint(entry,39.*s,IVORY,sin(k*PI),.11)
	else:
		light(hub,Vector2(341.,11.)*s,IVORY,flash*.591,-.157)
		var age := ready_at("power")
		if age<.0 or d<85.:return
		for j in range(3+tier*2):
			var u := (age-.07*j)*1.064
			var bend := 119.+39.*sin(j*G)
			trail(hub,hub+Vector2(-208.,-bend),entry+Vector2(163.,-bend),entry,u,AMBER,14.*s,.751*fade,.36)
		glint(entry,44.*s,GOLD,fade_at(age-.769,.706),.13)
func _flux() -> void:
	var dir := (bead-lobe).angle()
	var strength := fade*(.731+.216*flash)
	for j in range(4+tier*4):
		var u := fposmod(1.321*t+j*.693,1.)
		var a := u*TAU
		var p := bead+Vector2(cos(a)*1.62,sin(a)*.519).rotated(dir-.12)*ring*.571
		light(p,Vector2(31.,6.)*s,SKY_BLUE,strength*sin(PI*u),dir)
		if j%3==0:glint(p,12.*s,WHITE,strength*sin(PI*u),dir)
	for side in [-1.,1.]:
		var v := Vector2.from_angle(dir+PI*.41)*float(side)
		streak(bead,bead+v*ring*1.481,16.*s,SKY_BLUE,strength*.728)
	var echo := maxf(ready_at("trigger"),ready_at("forge"))
	if echo<.0:return
	var k := smoothstep(.0,.419,echo)
	var pulse_alpha := fade*sin(PI*k)
	for j in range(2):
		var p := lobe if j==0 else bead
		var q := p.lerp(entry,k)
		glint(q,31.*s,GOLD if j==0 else ICE,pulse_alpha,.199)
		streak(p,q,15.*s,AMBER if j==0 else SKY_BLUE,pulse_alpha)


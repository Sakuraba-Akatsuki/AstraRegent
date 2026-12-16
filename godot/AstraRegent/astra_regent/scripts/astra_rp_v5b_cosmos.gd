extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const SPECTRA := preload("res://astra_regent/scripts/astra_rp_v5b_cosmos_light.gd")
const AURORA := Color("63ffc9")
const LIGHTNING := Color("bb99ff")
const MORNING := Color("ff9841")
const AXIS := Vector2(.83077,.55662)
const KNOTS := [
	Vector3(-.563,-.132,.721),Vector3(-.181,.252,.89),
	Vector3(.14,-.311,.947),Vector3(-.093,-.171,1.27),
	Vector3(.492,.154,.871),Vector3(.163,.314,1.19),
	Vector3(.347,-.13,.617),Vector3(.043,.033,1.42)
]
var centre := Vector2.ZERO
var source := Vector2.ZERO
var envelope: Sprite2D
var nucleus: Sprite2D
var quick := false
var phase_age := -.1
var intensity := .0
var damp := .0
var expand := .0
var radii := Vector2.ZERO
var twist := .0
var opening := .0
var light_age := .0
var star_angle := .0
var hand_star := Vector2.ZERO

func _layer(key: String,tex: Texture2D,code: String,far_side: bool) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.texture=tex
	piece.name="AstraCosmos_"+key
	var mat := ShaderMaterial.new()
	mat.shader=program("v5b_"+key,code)
	mat.set_shader_parameter("data_map",tex)
	mat.set_shader_parameter("turbulence",FLOW)
	piece.material=mat
	piece.visible=false
	if far_side and is_instance_valid(rear):
		rear.add_child(piece)
	else:
		add_child(piece)
		piece.show_behind_parent=true
	return piece

func _place(piece: Sprite2D,p: Vector2,r: Vector2,rotation_angle: float,opacity: float,stage: Vector4) -> void:
	piece.visible=minf(r.x,r.y)>.689 and opacity>.005
	if not piece.visible:return
	piece.position=p
	piece.rotation=rotation_angle
	piece.scale=2.*r/piece.texture.get_size()
	piece.modulate.a=clampf(opacity,.0,1.)
	(piece.material as ShaderMaterial).set_shader_parameter("stage",stage)

func _build() -> void:
	quick=is_trigger or is_deferred
	match kind:
		"neutron_aegis":
			environment(ICE,SPECTRA.POLES,bank.v5_brine)
			nucleus=_layer("pulsar",bank.v5_turbine,SPECTRA.PULSAR,true)
			envelope=_layer("auroral",FLOW,SPECTRA.MAGNETOSPHERE,false)
		"photon_cut":
			environment(ICE,SPECTRA.SPLIT,bank.v5_galaxy)
		"glow":
			environment(GOLD,SPECTRA.MORNING,bank.v5_geoid,bank.v5_vapour)
			if not is_instance_valid(sky):nucleus=_layer("sunrise",FLOW,SPECTRA.FIRST_LIGHT,false)
		"patter":
			environment(LIGHTNING,SPECTRA.NURSERY,bank.v5b_cosmos_cluster)
			envelope=_layer("open_cluster",bank.v5b_cosmos_cluster,SPECTRA.EMBERS,true)

func _tick() -> void:
	damp=1.-smoothstep(.0,.91,finish)
	opening=smoothstep(.0,.137,t)
	match kind:
		"neutron_aegis":_magnetar()
		"photon_cut":_shift()
		"glow":_day()
		"patter":_cluster()

func _magnetar() -> void:
	phase_age=ready_at("trigger") if quick else ready_at("power")
	expand=smoothstep(.0,.19 if quick else .448,phase_age)
	var scale_factor := size_k*(.414 if quick else 1.)
	var k := smoothstep(.0,.317,t) if not quick else opening
	centre=HEART+Vector2(5.,-17.) if not quick else Vector2(128.,-201.)
	var gap := 255. if tier>0 else 303.
	source=centre+Vector2(-12.+sin(t*3.016)*17.,-gap+21.*(1.-k))*scale_factor
	var rotation_phase := t*9.841
	twist=.359+.476*sin(rotation_phase)
	intensity=pow(maxf(.0,.5+.499*cos(rotation_phase)),3.)
	power=beats("power",.452)*.371+.694*intensity
	pulse=expand
	emitter(source)
	var entry := k*(1.-smoothstep(.41,.922,finish))
	var halo_size := 478.*scale_factor*(.43+.57*k+.062*intensity)
	_place(nucleus,source,Vector2.ONE*halo_size,.0,entry,Vector4(t,twist,intensity,beats("power",.44)))
	radii=Vector2(222.,208.)*scale_factor*(.237+.739*expand+.042*intensity)
	if tier==0 and not quick:radii*=1.287
	var wash := smoothstep(.018,.42,expand)*(.611 if tier==0 else .872)
	_place(envelope,centre,radii*1.35,.0,wash*entry,Vector4(t,expand,intensity,fposmod(phase_age*1.31,1.)))

func _shift() -> void:
	phase_age=since
	# Wait for the real impact. One moving discontinuity aligns both sides of
	# the new star field with the same measured enemy position as the beam.
	centre=ht
	emitter(centre)
	var span := maxf(.0,since)
	power=smoothstep(.0,.082,span)*(1.-smoothstep(.29,.879,span))
	pulse=.232-1.729*smoothstep(.0,.203,span)
	intensity=(1.-smoothstep(.0,.428,span)) if since>=.0 else .0
	expand=smoothstep(.0,.162,span)

func _day() -> void:
	phase_age=ready_at("deferred") if quick else ready_at("stars")
	light_age=ready_at("draw")
	var age := maxf(.0,phase_age)
	expand=smoothstep(.024,.437 if quick else 1.058,age)
	intensity=sin(PI*smoothstep(.0,.496 if quick else .759,age))
	power=intensity
	pulse=expand
	if is_instance_valid(sky):
		centre=wall(.649,.373)
		source=wall(.649,.47-expand*.184)
		hand_star=source.lerp(centre,1.-smoothstep(.04,.36,expand))
	else:
		centre=Vector2(-149.,-237.) if quick else Vector2(212.,-304.)
		source=centre+Vector2(.0,33.-87.*expand)*size_k
		hand_star=source
		var rad := (136. if quick else 224.)*size_k
		_place(nucleus,centre,Vector2.ONE*rad*smoothstep(.0,.163,t),.0,damp,Vector4(t,expand,.0,.0))
	emitter(source)

func _cluster() -> void:
	phase_age=ready_at("block")
	light_age=ready_at("power")
	expand=smoothstep(.0,.641,t)
	var warmth := smoothstep(.0,.427,light_age)
	power=maxf(beats("block",.57),beats("power",.57))
	pulse=1.-warmth
	var factor := size_k*(.31+.69*expand)
	centre=Vector2(88.,-372.) if tier>0 else Vector2(152.,-322.)
	centre+=Vector2(31.*sin(t*2.413),38.*cos(t*2.941)+41.*(1.-expand))
	radii=Vector2(482.,323.)*factor
	if tier==0:radii*=.717
	twist=-.334+.119*expand
	star_angle=.296*t+.228*(1.-expand)
	intensity=sin(PI*warmth)
	emitter(centre)
	_place(envelope,centre,radii,twist,opening*(1.-smoothstep(.4,1.,finish)),Vector4(t,expand,beats("block",.781),warmth))

func _draw() -> void:
	match kind:
		"neutron_aegis":_magnetic_edges()
		"photon_cut":_split()
		"glow":_golden_hour()
		"patter":_new_stars()

func _magnetic_edges() -> void:
	if expand<.02:return
	var n := (3+2*tier) if not quick else 2
	var amount := expand*damp*(.63+.32*intensity)
	var focus := centre+Vector2(0.,radii.y*.784)
	for j in range(n):
		var theta := t*1.413+TAU*float(j)/float(n)
		var axis := sin(theta)
		var edge := radii.x*(1.39+.283*sin(t*2.127+theta*.81))
		var bend := centre+Vector2(axis*edge,-radii.y*1.563)
		var spread := centre+Vector2(axis*edge*1.12,radii.y*.906)
		var f := fposmod(.618*j+1.16*t,1.)
		var k := amount*(.448+.51*absf(axis))*sin(PI*f)
		trail(source,bend,spread,focus,f,ICE if j%2==0 else AURORA,8.4*size_k,k,.59)
		var tip := source.bezier_interpolate(bend,spread,focus,f)
		glint(tip,12.*size_k,AURORA,k,theta)
	for j in range(3+tier*4):
		var a := G*j+t*1.041
		var spot := centre+radii*Vector2.from_angle(a)
		var flash := maxf(.0,sin(t*6.193+j*3.354))
		light(spot,Vector2(38.,7.)*size_k,AURORA if j%2 else ICE,amount*flash,a+PI*.5)
	if not quick:
		var hub := source+Vector2.UP.rotated(-twist)*36.*size_k
		glint(hub,27.*size_k,IVORY,amount,-twist)
		light(HEART+Vector2.DOWN*175.,Vector2(243.,41.)*size_k,ICE,.439*amount)

func _split() -> void:
	if since<.0:
		glint(HAND,42.*opening,ICE,.936,1.12*t)
		return
	var s := size_k
	var bend := AXIS.orthogonal()
	var length_k := 1. if tier>0 else .51
	var gate := 1.-smoothstep(.127,.756,since)
	var far := minf(1147.,(centre.y-wall(.0,.068).y)/AXIS.y)*length_k
	var near := minf(211.,(wall(.0,.686).y-centre.y)/AXIS.y)*length_k
	var edge := centre-AXIS*far*expand
	var back := centre+AXIS*maxf(.0,near)
	var factor := (1.-smoothstep(.389,.828,since))
	if factor>.001:
		streak(back,edge,(12.+21.*intensity)*s,ICE,gate)
		glint(edge,66.*s,IVORY,factor,AXIS.angle())
		for j in range(7):
			var loc := float(j)-3.
			var drift := bend*loc*(1.91+1.48*s)*power
			var p := edge.lerp(back,.14+.04*loc)+drift
			var q := back+drift*.47
			var c := Color.from_hsv((loc+3.)*.126,.794,1.)
			light((p+q)*.5,Vector2(.594*p.distance_to(q),5.17*s),c,power*.421,AXIS.angle())
			draw_line(p,q,Color(c,.527*power),1.26*s,true)
		draw_line(back,edge,Color(WHITE,factor),maxf(1.38,3.13*s*gate),true)
	# Each splash belongs to a reported contact, including extra targets.
	for h in hits:
		var elapsed := age_of(h)
		if elapsed<.0 or elapsed>.77:continue
		var p: Vector2=h.p
		var a := 1.-smoothstep(.041,.538,elapsed)
		glint(p,82.*s,IVORY,a,AXIS.angle())
		for k in range(7+tier*5):
			var u := fposmod(k*.618,1.)
			var l := 1. if k%2 else -1.
			var color := Color.from_hsv(u*.837,.671,1.)
			var gap := (43.+128.*u)*l*s
			var m := p+bend*gap*(1.-exp(-elapsed*8.31))+AXIS*s*(127.*cos(k*G)-151.*elapsed)
			var offset := AXIS*(43.+128.*u)*s*a
			streak(m,m-offset,9.*s,color,a)
	var current := ready_at("draw")
	if current>=.0:
		var u := smoothstep(.0,.482,current)
		var end := wall(.463,.803)
		trail(centre,centre+Vector2(-181.,-124.),end+Vector2(121.,-172.),end,u,ICE,12.*s,fade_at(current,.527),.338)

func _golden_hour() -> void:
	var s := size_k
	var local := not is_instance_valid(sky)
	var scale_f := (.354 if local else 1.)*s
	var age := maxf(.0,phase_age)
	var open := opening*damp
	var emerging := smoothstep(.0,.36,expand)*open
	var diamond := centre+Vector2(264.*(.47-expand),.0)*scale_f
	glint(diamond,(36.+87.*intensity)*scale_f,IVORY,intensity*open,.0)
	light(centre,Vector2(647.,14.)*scale_f,MORNING,intensity*.671*open)
	light(centre,Vector2(573.,4.)*scale_f,IVORY,intensity*.972*open)
	if not quick:
		var shoulder := HEART+Vector2(82.,-18.)
		light(shoulder,Vector2(84.,187.)*s,GOLD,.264*emerging,-.29)
		light(HEART+Vector2.DOWN*171.,Vector2(271.,35.)*s,MORNING,emerging*.483)
		for j in range(13+8*tier):
			var u := fposmod(t*.463+.618*j,1.)
			var p := HAND+Vector2((431.*sin(G*j)+137.)*s,101.-u*307.)
			var c := IVORY if j%3 else GOLD
			light(p,Vector2(3.,13.)*s,c,sin(PI*u)*emerging,-.387)
	if quick:
		afterimage("deferred",HAND,IVORY,source,.527)
		return
	if phase_age>=.0:
		var n := mini(4,int(sig.get("stars",0)))
		for j in range(n):
			var u := smoothstep(.246,.939,age-.076*j)
			var p := wall(.072,.819)
			var b := centre+Vector2(-139.,-196.+112.*j)*s
			var c := p+Vector2(38.+131.*j,-137.)*s
			if u>.0 and u<1.:trail(centre,b,c,p,u,GOLD,19.*s,fade_at(age-.076*j,1.069))
	if light_age>=.0:
		var u := smoothstep(.249,1.118,light_age)
		if u>.0 and u<1.:
			var p := wall(.46,.799)
			trail(hand_star,hand_star+Vector2(118.,-176.)*s,p+Vector2(334.,-184.)*s,p,u,IVORY,15.*s,fade_at(light_age,1.236))

func _new_stars() -> void:
	var amp := opening*(1.-smoothstep(.373,.942,finish))
	if amp<.003:return
	var s := size_k
	# A tilted ellipsoid, with near and far populations rotating separately.
	for j in range(31+39*tier):
		var m := fposmod(j*.619,1.)
		var theta := G*j+t*(.457+.472*m)
		var k := .11+.797*sqrt(m)
		var depth := sin(theta)*k
		var scale_f := .91+depth*.483
		var offset := Vector2(k*cos(theta),sin(theta)*k*.613+.285*sin(j*5.813))*radii
		var p := centre+offset.rotated(twist)*scale_f
		var spark := amp*(.53+.41*sin(t*6.39+G*j))
		var c := ICE if j%3 else GOLD
		if j%4:light(p,Vector2.ONE*scale_f*(5.+3.*m)*s,c,spark)
		else:glint(p,10.*scale_f*s,c,spark,.117)
	for j in range(KNOTS.size()):
		var seed: Vector3=KNOTS[j]
		var cold := j<4
		var dt := (phase_age if cold else light_age)-.082*(j%4)
		if dt<.0:continue
		var birth := smoothstep(.0,.176,dt)
		var pulse_k := sin(PI*smoothstep(.022,.428,dt))
		var point := Vector2(seed.x,seed.y).rotated(star_angle*.671)
		var shift := centre+(point*radii).rotated(twist)
		var c := ICE if cold else Color("ffac67")
		var a := amp*birth
		var r := (26.+33.*pulse_k+2.6*sin(j+t*4.)) *s*seed.z
		light(shift,Vector2.ONE*2.84*r,c,a*.612)
		light(shift,Vector2.ONE*.742*r,c,a)
		light(shift,Vector2.ONE*.314*r,WHITE,a)
		glint(shift,r,c,a,.156)
		glint(shift,r*.392,IVORY,a*.812,.925)
		if pulse_k>.68 and j%2==0:
			sparks(shift,dt,c,74.*s,-1.32,.53*pulse_k,j,5.922)
		if j==3 or j==7:
			var end := HEART+Vector2(-34.,72.) if cold else HAND
			var u := smoothstep(.193,.702,dt)
			if u>.0 and u<1.:
				trail(shift,shift+Vector2(136.,-48.)*s,end+Vector2(186.,-58.)*s,end,u,c,18.*s,a)
			if u>.817:glint(end,34.*s,c,a*fade_at(dt,.271,.547),.174)


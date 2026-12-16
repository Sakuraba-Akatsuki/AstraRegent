extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const ORB := preload("res://astra_regent/scripts/astra_rp_v5_spheres.gd")
const REGALIA := preload("res://astra_regent/scripts/astra_rp_v5_regalia.gd")
const DAWN := Color("ffc577")
const SILK := Color("b7afff")
const JADE := Color("7affd7")
var principal: Sprite2D
var pass_mat: ShaderMaterial
var center := Vector2.ZERO
var radius := .0
var s := 1.
var lift := .0
var fire := .0
var fade := .0
var shine := .0
var elapsed := -1.
var ratio := .0
var small := false
var pillar := false
var stars: Array[Vector2]=[]
var veil_k := .0
func _install(key: String,texture: Texture2D,code: String,behind: bool) -> void:
	principal=Sprite2D.new()
	principal.name="AstraFifth_"+key
	principal.texture=texture
	pass_mat=ShaderMaterial.new()
	pass_mat.shader=program("v5_"+key,code)
	principal.material=pass_mat
	principal.visible=false
	if behind and is_instance_valid(rear):
		rear.add_child(principal)
	else:
		add_child(principal)
		principal.show_behind_parent=true
func _build() -> void:
	small=is_trigger or is_deferred
	match kind:
		"reflect":
			environment(SILK,ORB.DEEP,bank.v5_galaxy)
			_install("lens",bank.v5_galaxy,ORB.LENS,false)
			pass_mat.set_shader_parameter("dust",bank.v5_brine)
			pass_mat.set_shader_parameter("galaxy",bank.v5_galaxy)
			pass_mat.set_shader_parameter("glints",STARS)
		"terraforming":
			environment(JADE,ORB.EPOCH,bank.v5_galaxy)
			_install("planet",bank.v5_geoid,ORB.WORLD,true)
			pass_mat.set_shader_parameter("vapour",bank.v5_vapour)
			pass_mat.set_shader_parameter("heights",bank.v5_geoid)
		"manifest_authority":
			var actor := get_parent().get_parent()
			pillar=is_instance_valid(actor) and actor.has_node("AstraEmblem_pillar_of_creation")
			if not pillar:environment(DAWN,REGALIA.DRAPE,bank.v5_galaxy)
			else:
				if is_instance_valid(rear):
					rear.visible=false
			_install("mantle",bank.v5_crown,REGALIA.FILIGREE,false)
			pass_mat.set_shader_parameter("nebula",bank.v5_galaxy)
			pass_mat.set_shader_parameter("cells",bank.v5_turbine)
func _pose(p: Vector2,r: Vector2,angle: float,alpha: float) -> void:
	principal.visible=alpha>.007 and r.x>1. and r.y>1.
	if not principal.visible:return
	principal.position=p
	principal.scale=2.*r/principal.texture.get_size()
	principal.rotation=angle
	principal.modulate.a=clampf(alpha,.0,1.)
func _tick() -> void:
	s=size_k
	fade=1.-smoothstep(.0,.846,finish)
	match kind:
		"reflect":_refraction()
		"terraforming":_formation()
		"manifest_authority":_crown()
func _refraction() -> void:
	elapsed=ready_at("trigger") if small else ready_at("block")
	lift=smoothstep(.0,.156 if small else .312,t)
	ratio=smoothstep(.0,.457 if small else 1.214,t)
	shine=sin(PI*smoothstep(.013,.456 if small else .816,elapsed))
	var fall := smoothstep(.817 if not small else .281,1.566 if not small else .651,t)
	pulse=lift*(1.-fall)
	power=shine
	var p := Vector2(237.,-305.+14.*sin(t*3.428))
	if tier==0:p=Vector2(217.,-231.)
	if small:p=Vector2(156.,-182.)
	center=p.lerp(Vector2(132.,-181.),fall*.68)
	emitter(center)
	radius=(109. if small else 228.)*s*lift*(1.-fall*.491)
	var width := .519+.187*lift+.077*sin(t*4.126)
	_pose(center,Vector2(width,1.)*radius*1.67,.348-.237*ratio,(1.-fall)*lift)
	pass_mat.set_shader_parameter("phase",Vector4(t,lift,shine,smoothstep(.063,.739,elapsed)))
func _formation() -> void:
	elapsed=ready_at("power")
	var age := maxf(.0,elapsed)
	lift=smoothstep(.0,.468,t)
	var flood := -.289+1.641*smoothstep(.224,1.195,age)
	var bloom := -.242+1.71*smoothstep(.732,1.757,age)
	var day := smoothstep(.188,1.391,age)
	var sink := smoothstep(1.923,2.47,age)
	ratio=day
	pulse=day+.296*maxf(.0,bloom)
	power=sin(PI*smoothstep(.231,1.127,age))
	shine=sin(PI*smoothstep(.727,1.947,age))
	center=wall(.677,.337) if tier>0 else Vector2(251.,-273.)
	center+=Vector2(51.*(1.-lift),127.*(1.-lift)+29.*sink)*s
	radius=(254. if tier>0 else 191.)*s*(.636+.364*lift-.067*sink)
	emitter(center)
	_pose(center,Vector2.ONE*radius*1.4065,.0,smoothstep(.0,.189,t)*(1.-sink))
	pass_mat.set_shader_parameter("climate",Vector4(t,flood,bloom,day))
func _crown() -> void:
	elapsed=ready_at("generate")
	lift=smoothstep(.0,.52,t)
	ratio=smoothstep(.162,.891,t)
	var rest := smoothstep(.814,1.497,t)
	var shrink := smoothstep(1.481,1.911,t)
	shine=sin(PI*smoothstep(.209,.958,ready_at("block")))
	veil_k=1.-shrink
	var compact := pillar or tier==0
	var perch := -337. if compact else -461.
	center=Vector2(.0,perch+29.*(1.-lift)-28.*sin(PI*ratio)+67.*rest)
	if compact:center.y-=22.+47.*rest
	var high := clampf((center.y-wall(.21,.087).y)/.557,122.,367.)
	radius=minf(high,lerpf(144. if compact else 314.,94. if compact else 124.,rest)*s)*(.617+.383*lift)
	power=shine
	pulse=ratio
	emitter(center)
	_pose(center,Vector2(1.,.557)*radius,.051*sin(t*2.88)*(1.-rest),smoothstep(.0,.18,t)*veil_k)
	pass_mat.set_shader_parameter("fall",Vector4(t,lift*1.162,smoothstep(.201,.657,t),shine))
	stars.clear()
	for j in range(-3,4):
		var a := float(absi(j))
		var d := 1. if j>0 else -1. if j<0 else .0
		var x: float=[.0,.339,.634,.84][absi(j)]
		var y: float=[-.446,-.18,-.24,-.103][absi(j)]
		stars.append(center+Vector2(d*x,y)*radius)
func _distant() -> void:
	if kind!="manifest_authority" or pillar:return
	var k := smoothstep(.041,.319,t)*veil_k
	for j in range(42+32*tier):
		var v := fposmod(.618*j+t*.569,1.)
		var side := -1. if j%2==0 else 1.
		var x := side*(117.+143.*v+146.*v*v+29.*sin(G*j+8.31*v))
		var p := center+Vector2(x,401.*v-71.*sin(G*j*.713))*s
		var r := (4.+j%6)*s
		var c := DAWN if j%5==0 else SILK
		var a := sin(PI*v)*k
		picture(rear,gradient,p,Vector2(r*.691,r*2.417),-.41*side,a,c)
		if j%3==0:picture(rear,gradient,p,Vector2(r*.213,r*4.),-.581*side,a,IVORY)
func _draw() -> void:
	match kind:
		"reflect":_light_paths()
		"terraforming":_sunrise()
		"manifest_authority":_coronation()
func _light_paths() -> void:
	if small:
		if elapsed<.0:return
		var dir := (target-center).normalized()
		var normal := dir.orthogonal()
		var a := center+normal*71.*s
		var k := smoothstep(.0,.177,t)
		var v := smoothstep(.131,.476,t)
		trail(center+dir*196.*s,center+dir*112.*s,a,center,k,DAWN,16.*s,1.-v)
		for j in range(3):
			var shift := float(j-1)
			var edge := normal*shift*36.*s
			var c: Color=[ICE,IVORY,SILK][j]
			trail(center,center+dir*132.*s+edge*3.,target-dir*125.+edge,target,v,c,17.*s,(1.-smoothstep(.351,.542,t)),.541)
		glint(center,51.*s,ICE,1.-smoothstep(.177,.399,t),.16)
		if v>.688:
			var q := 1.-smoothstep(.367,.672,t)
			glint(target,66.*s,IVORY,q,.37)
			sparks(target,t-.363,ICE,105.*s,-1.37,.74,2,4.69)
		return
	var k := lift*(1.-smoothstep(.913,1.477,t))
	for i in range(2):
		var side := 2.*i-1.
		var a := 1.131*t-.379+PI*i
		var p := center+Vector2(.716*cos(a),sin(a)).rotated(principal.rotation)*radius*.811
		glint(p,(24.+21.*shine)*s,ICE if i==0 else DAWN,k,.18+.12*sin(a))
		var v := smoothstep(.0,.581,t)
		var edge := center+Vector2(-136.,38.*side)*s
		trail(HAND,HAND+Vector2(52.,-69.*side),edge+Vector2(-146.,-183.*side),p,v,SILK,14.*s,k*(1.-smoothstep(.418,.649,t)))
	motes(center,Vector2(radius*.911,radius*1.089),ICE,k*.771,.697,28)
	if elapsed>=.0:
		var pulse := sin(PI*smoothstep(.016,.758,elapsed))
		light(HAND,Vector2(127.,146.)*s,ICE,pulse*.26)
func _sunrise() -> void:
	var k := lift*(1.-smoothstep(.0,1.,finish))
	if k<.01:return
	var axis := Vector2(-.681,-.731)
	var p := center+axis*radius
	light(p,Vector2(218.,11.)*s,IVORY,k*(.442+.411*power),-.096)
	glint(p,(28.+46.*power)*s,DAWN,.81*k,-.13)
	if elapsed<.0:return
	var age := elapsed
	var v := smoothstep(.082,.634,age)
	var road := center+Vector2.LEFT*.941*radius
	var from := HAND+Vector2(32.,-16.)*s
	if v<.999:trail(from,from+Vector2(231.,-238.)*s,road+Vector2(-86.,-143.)*s,road,v,DAWN,19.*s,1.-smoothstep(.481,.739,age))
	if age>=.421:
		var a := 1.-smoothstep(1.941,2.264,age)
		var outer := center+Vector2.LEFT*.869*radius
		for i in range(3):
			var dt := (age-.681-.092*i)/1.216
			if dt<.0 or dt>=1.:continue
			var x := outer+Vector2(82.*i,23.*sin(G*i))*s
			var c := JADE if i%2 else ICE
			trail(x,x+Vector2(-84.,-211.)*s,HAND+Vector2(217.,-156.+i*89.)*s,HAND,dt,c,(8.+i*2.)*s,a*sin(PI*dt),.319)
		motes(HAND,Vector2(136.,134.)*s,JADE,shine*.761,-.851,24)
		light(HAND,Vector2(108.,76.)*s,JADE,shine*.29)
func _coronation() -> void:
	if stars.size()!=7:return
	for j in range(stars.size()):
		var spot := stars[j]
		var glow := .653+.317*sin(t*6.41+G*j)
		var k := lift*veil_k*(.571+.372*shine)
		glint(spot,(.073 if j==3 else .053)*radius,IVORY,k*glow,.0)
		if j>0 and ratio<.791:
			var q := sin(PI*smoothstep(.06,.739,t))
			streak(stars[j-1],spot,6.*s,DAWN,q*.77)
	for j in range((17 if pillar else 35)+19*tier):
		var i := j%7
		var u := smoothstep(.0,.371+.183*fposmod(j*G,1.),t)
		var head := stars[i]
		var start := head+Vector2.from_angle(j*G)*radius*(.413+fposmod(.318*j,1.))
		var p := start.lerp(head,u)+Vector2(11.*sin(9.*t+j),-47.*sin(u*PI))
		var a := sin(PI*u)*veil_k
		glint(p,(6.+j%11)*s,DAWN if j%3==0 else IVORY,a,1.06*t+.38*j)
	if elapsed<.0:return
	var v := smoothstep(.291,1.221,elapsed)
	var end := wall(.431,.805)
	var a := stars[3]
	var b := a+Vector2(263.,-88.)*s
	var c := end+Vector2(143.,-244.)*s
	var k := 1.-smoothstep(.804,1.,v)
	if elapsed>.29 and v<1.:
		var loc := a.bezier_interpolate(b,c,end,v)
		trail(a,b,c,end,v,DAWN,23.*s,k,.43)
		glint(loc,(26.+16.*sin(PI*v))*s,IVORY,k,.17+1.762*t)
		sparks(loc,elapsed-.361,DAWN,65.*s,-1.726,.641,2,4.237)
	if v>.796:glint(end,46.*s,DAWN,fade_at(elapsed,.355,1.017),.314)

extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const LENS := preload("res://astra_regent/scripts/astra_rp_v4_lens.gd")
const LILAC := Color("c09bff")
const FEN := """
 vec2 q=uv*.732+vec2(.071+.059*t,.077)+.029*gust;
 vec3 mist=texture(TEXTURE,q).rgb;
 vec3 dawn=texture(extra,UV*.739+.136+vec2(.0,.026)*t).bgr;
 float v=gs((pos.y+.25*pos.x+.144)*7.7);
 float filament=pow(.519+.477*sin(42.7*(pos.x+.33*pos.y)+mist.b*5.+.412*t),5.);
 float moor=pow(.64*mist.g+.469*mist.r,1.62);
 col=vec3(.017,.032,.078)+dawn*vec3(.083,.246,.194)+vec3(.029,.421,.281)*moor;
 col+=vec3(.077,.344,.261)*gs(r*3.9)*(.34+.76*strike);
 col+=vec3(.151,.457,.379)*filament*v*mist.g;
 col+=glitter(UV*.843+.061,t)*vec3(.749,.976,.786);
 alpha=.871-.32*cool;
"""
const FIREFLIES := """
 vec2 q=(uv-layout_uv.xy)*vec2(aspect,1.);
 vec2 dv=q*(.017+.083*strike)*gs(r*1.611);
 vec3 cloud=texture(TEXTURE,clamp(UV*.791+.093+.052*gust+dv,vec2(.0),vec2(1.))).rgb;
 float amber=pow(.643*cloud.r+.677*cloud.g,2.);
 float g=gs(r*3.619);
 float gleam=pow(.518+.47*cos(a*31.+cloud.g*4.+t*.71),6.);
 col=vec3(.027,.018,.062)+vec3(.561,.158,.033)*amber;
 col+=vec3(.961,.574,.146)*g*(.192+.411*strike+.24*gleam);
 col+=glitter(UV*.821+.062+dv,t)*vec3(1.,.691,.236);
 alpha=.897-.29*cool;
"""
const DIVINATION := """
 vec2 q=turn(.394+.133*t)*pos;
 vec3 fog=texture(TEXTURE,UV*.746+.12+gust*.031+vec2(-.011,.013)*t).rgb;
 vec3 spiral=texture(extra,clamp(vec2(.319,.33)+q*vec2(.693,1.21),vec2(.001),vec2(.999))).rgb;
 float eventide=pow(.491+.48*cos(57.*a+t*.481+fog.b*6.),9.);
 float rays=gs((pos.x+.489*pos.y+.141)*8.);
 col=vec3(.024,.017,.082)+vec3(.257,.117,.398)*fog.b*fog.r;
 col+=spiral.brg*vec3(.287,.169,.46)*gs(r*1.14);
 col+=vec3(.319,.132,.549)*gs(r*3.1)*(.38+.58*strike+.493*eventide);
 col+=vec3(.093,.111,.226)*rays*fog.g+glitter(UV*.914+.021,t)*.917;
 alpha=.933-.29*cool;
"""
var prop: Sprite2D
var glass: Sprite2D
var leaves: Array[Sprite2D]=[]
var times: Array[float]=[]
var p := Vector2.ZERO
var s := 1.
var fade := .0
var open := .0
var turn := .0
var core := .0
var trace_count := 0
var fan_slots := 5.
func _build() -> void:
	match kind:
		"glimmer":environment(MINT,FEN,bank.iv_cirrus,bank.iv_aurora)
		"gather_light":environment(GOLD,FIREFLIES,bank.iv_cirrus)
		"prophesize":
			environment(LILAC,DIVINATION,bank.iv_cirrus,bank.iv_confluence)
			glass=LENS.new()
			glass.install(self,3,bank.iv_cirrus,bank.iv_confluence)
	prop=POLISH.new()
	prop.install(self)
	if kind=="prophesize":prop.coat.set_shader_parameter("cradle",1.)
func _tick() -> void:
	var n := mini(10,int(sig.get("draw",0)))
	while times.size()<n:
		times.append(t)
		if kind=="prophesize":
			var leaf := POLISH.new()
			leaf.install(self)
			move_child(leaf,0)
			leaves.append(leaf)
	if n!=trace_count and OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":
		print("ASTRA_IV observed ",kind," draw=",n," faces=",leaves.size()," clock=",t," instance=",get_instance_id())
	trace_count=n
	# Expand only when another card is actually drawn. The first five
	# keep their familiar spacing. A sixth or seventh gets a new slot.
	fan_slots=5.
	for j in range(5,n):
		fan_slots+=smoothstep(.0,.241,t-times[j])
	fade=1.-finish
	open=smoothstep(.0,.183,t)
	s=size_k*open
	power=maxf(beats("draw",.347),maxf(beats("block",.583),beats("stars",.592)))
	var phase := fposmod(t*1.71,1.8)-.361
	match kind:
		"glimmer":
			var f := smoothstep(.026,.33,t)
			var flutter := .5-.497*cos((t-.071)*19.81)
			var idx := clampi(roundi(flutter*7.),0,7)
			turn=-.211+.221*sin(7.77*t)
			p=HAND.lerp(Vector2(217.,-321.),f)+Vector2(21.*cos(t*6.72),-27.*sin(t*9.15))
			p.y+=42.*smoothstep(.05,.472,ready_at("move"))
			prop.pose(bank["iv_wing%02d"%idx],p,Vector2(133.,97.56)*s,turn,fade,phase,.81,power,MINT)
		"gather_light":
			turn=.206*sin(t*6.81)*exp(-t*1.16)
			var b := smoothstep(.0,.245,ready_at("block"))
			p=Vector2(226.,-466.)+Vector2.DOWN.rotated(turn)*(181.-68.*(1.-b))
			core=smoothstep(.0,.35,ready_at("stars"))
			prop.pose(bank.iv_lantern,p,Vector2(127.,199.63)*s,turn,fade,phase,1.073,core,IVORY)
		"prophesize":
			p=Vector2(220.,-263.)+Vector2(0.,-7.*sin(3.179*t))
			var r := 127.*s
			var center := p+Vector2(0.,-34.*s)
			glass.pose(center,Vector2.ONE*r,.0,t,power,fade)
			prop.pose(bank.iv_oraculum,center+Vector2.DOWN*126.*s,Vector2(167.,99.64)*s,.0,fade,phase,1.036,power,LILAC)
			for j in range(leaves.size()):
				var age := t-times[j]
				var u := smoothstep(.0,.328,age)
				var slot := j%7
				var theta := _angle(j)
				var depth := 5./fan_slots
				var pos := _card_at(j)
				var exposure := maxf(.047,absf(cos(PI*(1.-u)*.5)))
				var size := (47.+6.*sin(u*PI))*s*depth
				var angle := theta*.71+.274*(1.-u)
				var symbol := "iv_tarot"+str(slot)
				leaves[j].pose(bank[symbol],pos,Vector2(size*exposure,size*1.626),angle,fade*smoothstep(.0,.136,age),u*2.-.431,.84,power,IVORY)
	emitter(p)
func _angle(j: int) -> float:
	var arc := 1.796+minf(2.,fan_slots-5.)*.148
	return (float(j)/(fan_slots-1.)-.5)*arc-.15
func _card_at(j: int) -> Vector2:
	var u := smoothstep(.0,.328,t-times[j])
	var theta := _angle(j)
	var axis := Vector2.from_angle(theta-PI*.5)
	var final := p+Vector2(-41.,-54.)*s+axis*Vector2(256.+9.*(fan_slots-5.),211.)*s
	final+=Vector2(.0,7.*sin(t*3.61+1.54*j))
	return (p+Vector2.UP*69.*s).lerp(final,u)+axis.orthogonal()*sin(PI*u)*46.*s
func _distant() -> void:
	if kind=="prophesize":
		var base := p+Vector2.UP*34.
		picture(rear,gradient,base,Vector2.ONE*293.*s,.0,.744*fade,LILAC)
	else:
		var amber := kind=="gather_light"
		for j in range(19+17*tier):
			var u := fposmod(.71413*j+t*(.196+.042*sin(j*4.62)),1.)
			var q := wall(fposmod(.172+j*.63821,.954)+.022*sin(5.*t+j*1.64),.593-.523*u)
			var r := (1.6+j%6)*size_k
			var intensity := sin(PI*u)*(.567+.266*sin(5.118*t+j))
			var hue := GOLD if amber else MINT
			picture(rear,gradient,q,Vector2.ONE*5.21*r,.0,intensity*.38,hue)
			picture(rear,gradient,q,Vector2.ONE*r,.0,intensity,IVORY)
func _draw() -> void:
	match kind:
		"glimmer":_moth()
		"gather_light":_lamp()
		"prophesize":_oracle()
func _moth() -> void:
	var tail := p+Vector2(0.,36.*s).rotated(turn)
	glint(tail,36.*s,MINT,fade,.319)
	light(tail,Vector2.ONE*73.*s,Color("d6ff63"),.51*fade)
	for j in range(times.size()):
		var u := smoothstep(.0,.387,t-times[j])
		var a := -2.773+j*1.207+t*.613
		var q := tail.lerp(p+Vector2.from_angle(a)*Vector2(148.,111.)*s,u)
		if j==0 and sig.has("move"):
			var f := smoothstep(.0,.56,ready_at("move"))
			var finish_at := wall(.04,.836)
			var b := q+Vector2(-129.,-146.)
			var c := finish_at+Vector2(44.,-207.)
			trail(q,b,c,finish_at,f,MINT,21.*size_k,fade)
			q=q.bezier_interpolate(b,c,finish_at,f)
		light(q,Vector2.ONE*48.*s,MINT,fade*.81)
		glint(q,(15.+7.*u)*s,IVORY,fade,.27)
	if times.is_empty() and sig.has("move"):
		afterimage("move",wall(.04,.836),MINT,tail,.58)
	motes(p,Vector2(171.,122.)*s,Color("dcff85"),fade,.712,21)
func _lamp() -> void:
	var point := p+Vector2.DOWN.rotated(turn)*4.*s
	var warm := Color("ffab34")
	var seal := ready_at("stars")
	for j in range(10+4*tier):
		var f := clampf((t-.014*j)/(.391+.072*(j%4)),.0,1.)
		var a := j*G-.918*f
		var at := point+Vector2.from_angle(a)*Vector2(301.,227.)*(1.-f*f)*size_k
		var alpha := sin(PI*f)*fade
		streak(at,at.lerp(point,.226*f),8.*s,warm,alpha)
		glint(at,(8.+j%10)*s,GOLD,alpha,.412+t)
	light(point,Vector2(86.,115.)*s,warm,(.142+.551*core)*fade,turn)
	glint(point,(17.+31.*core)*s,IVORY,(.291+.497*core)*fade,-.193)
	var lat := Vector2(p.x,-26.)
	light(lat,Vector2(236.,41.)*s,warm,.67*fade*core)
	if sig.has("block"):
		light(HAND,Vector2(129.,84.)*s,GOLD,fade*.38)
	if seal>=.0:afterimage("stars",HAND,IVORY,point,.772)
func _oracle() -> void:
	var q := p+Vector2.UP*34.*s
	light(q+Vector2.DOWN*174.*s,Vector2(198.,29.)*s,LILAC,.72*fade)
	glint(q+Vector2(-63.,-77.)*s,31.*s,IVORY,.922*fade,.252)
	glint(q+Vector2.DOWN*126.*s,31.*s,LILAC,fade,.65)
	motes(q,Vector2(165.,147.)*s,LILAC,fade,.78,17)
	for j in range(times.size()):
		var dt := t-times[j]
		if dt>.623:continue
		var dest := _card_at(j)
		var diff := dest-q
		var a := sin(PI*clampf(dt/.55,.0,1.))
		if diff.length()>138.*s:
			var from := q+diff.normalized()*128.*s
			streak(from,dest,9.*s,ICE,fade*.514*a)
		glint(dest-Vector2(22.,49.)*s,34.*s,IVORY,fade*a,.39)

extends Node2D
# One transient display per real play. Local coordinates use the Regent's
# battle canvas. Recover the sky location after canvas or viewport changes.
const SKY := preload("res://astra_regent/scripts/astra_rp_v2_atmosphere.gd")
const CLOUDS := preload("res://astra_regent/vfx/rp_v2_clouds.png")
const STARS := preload("res://astra_regent/vfx/rp_v2_stars.png")
const FLOW := preload("res://astra_regent/vfx/rp_v2_flow.png")
const SUN := preload("res://astra_regent/vfx/rp_v2_sun.png")
const CORONA := preload("res://astra_regent/vfx/rp_v2_corona.png")
const TORRENT := preload("res://astra_regent/vfx/rp_v2_torrent.png")
const BASALT := preload("res://astra_regent/vfx/rp_v2_basalt.png")
const FAULT := preload("res://astra_regent/vfx/rp_v2_fissure.png")
const MOON := preload("res://astra_regent/vfx/rp_v2_moon.png")
const LANCE := preload("res://astra_regent/vfx/rp_v2_lance.png")
const GLASS := preload("res://astra_regent/vfx/rp_v2_glass.png")
const CAUSTIC := preload("res://astra_regent/vfx/rp_v2_caustics.png")
const MANTLE := preload("res://astra_regent/vfx/rp_v2_mantle.png")
const AURORA := preload("res://astra_regent/vfx/rp_v2_aurora.png")
const JEWEL := preload("res://astra_regent/vfx/rp_v2_brooch.png")
const PILLARS := preload("res://astra_regent/vfx/rp_v2_pillars.png")
var cloth: ArrayMesh
var stitches := PackedInt32Array()
var embroidery := PackedVector2Array()
const COLS := 32
const ROWS := 10
const HAND := Vector2(68.,-182.)
const HEART := Vector2(0.,-165.)
const AMBER := Color("ff9c39")
const ORANGE := Color("ff4b10")
const HOT := Color("ffebab")
const ICE := Color("9deaff")
const WHITE := Color.WHITE
const TAU_G := 2.39996323
var kind := ""
var tier := 0
var glow: Texture2D
var sky: TextureRect
var material_sky: ShaderMaterial
var age := 0.
var since := -1.
var aim := Vector2.ZERO
var focus := Vector2.ZERO
var hit := Vector2.ZERO
var ground := Vector2.ZERO
var signals_in: Dictionary
var power := 0.
var size_factor := 1.
var remaining := 0.
var extent := .211

static func supports(id: String) -> bool:
	return id in ["supermassive","crescent_spear","particle_wall","cloak_of_stars","pillar_of_creation"]

func start(id: String, quality: int, radial: Texture2D, back: Control) -> void:
	name="AstraVista_"+str(get_instance_id())
	kind=id
	tier=quality
	size_factor=[.68,.9,1.][tier]
	glow=radial
	if tier==0 or not is_instance_valid(back):
		return
	sky=TextureRect.new()
	sky.name="AstraRepertoireSky_"+str(get_instance_id())
	sky.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sky.texture=CLOUDS
	material_sky=ShaderMaterial.new()
	material_sky.shader=SKY.program(kind)
	material_sky.set_shader_parameter("flow",FLOW)
	material_sky.set_shader_parameter("grains",STARS)
	material_sky.set_shader_parameter("principal",MOON if kind=="crescent_spear" else SUN)
	if kind=="particle_wall":
		material_sky.set_shader_parameter("principal",CAUSTIC)
	if kind=="cloak_of_stars":
		material_sky.set_shader_parameter("principal",AURORA)
	if kind=="pillar_of_creation":
		material_sky.set_shader_parameter("principal",PILLARS)
	material_sky.set_shader_parameter("detail_tex",CORONA)
	sky.material=material_sky
	sky.hide()
	back.add_child(sky)

func clear() -> void:
	hide()
	if is_instance_valid(sky):
		sky.hide()
		sky.queue_free()
	sky=null
	material_sky=null

func _exit_tree() -> void:
	clear()

func step(t: float,land: float,target: Vector2,confirmed: Dictionary,events: Array,live: float,limit: float) -> void:
	age=t
	remaining=limit-age
	since=age-land if land>=0. else -1.
	signals_in=confirmed
	aim=target
	hit=target
	if not events.is_empty():
		hit=events[0].p
		ground=events[0].foot
	var xf := get_global_transform_with_canvas()
	var vp := get_viewport_rect().size
	var x := clampf((xf*hit).x/vp.x,.689,.771)
	var pole := Vector2(x,.307)
	extent=.211*size_factor
	if kind=="crescent_spear":
		pole=Vector2(.296,.232)
		extent=.134*size_factor
	elif kind=="particle_wall":
		pole=xf*(HEART+Vector2(212.,-51.))/vp
	elif kind=="cloak_of_stars":
		pole=xf*HEART/vp
	elif kind=="pillar_of_creation":
		pole=Vector2(.514,.237)
	power=clampf(float(confirmed.get("mass",0))/50.,0.,1.)
	focus=xf.affine_inverse()*(vp*pole)
	if is_instance_valid(sky):
		var host := sky.get_parent() as Control
		if is_instance_valid(host) and host.size.x>1. and host.size.y>1.:
			sky.position=host.size*Vector2(-.044,-.026)
			sky.size=host.size*Vector2(1.088,.866)
			var center := (sky.get_global_transform_with_canvas().affine_inverse()*(xf*focus))/sky.size
			material_sky.set_shader_parameter("layout_uv",Vector4(center.x,center.y,sky.size.aspect(),extent))
			material_sky.set_shader_parameter("phase",Vector4(age,since,power,float(tier)))
			material_sky.set_shader_parameter("opacity",live*(.87 if tier==1 else 1.))
			sky.visible=live>.003
	queue_redraw()

func dot_light(p: Vector2, r: Vector2, color: Color, a: float, angle: float=0.) -> void:
	if a<.004 or minf(r.x,r.y)<.35:
		return
	place(glow,p,r,angle,a,color)

func place(tex: Texture2D,p: Vector2,r: Vector2,angle: float,a: float,col: Color=WHITE) -> void:
	if a<.004 or minf(r.x,r.y)<.35:
		return
	draw_set_transform(p,angle)
	draw_texture_rect(tex,Rect2(-r,2.*r),false,Color(col,clampf(a,0.,1.)))
	draw_set_transform(Vector2.ZERO)

func gleam(p: Vector2,r: float,col: Color,opacity: float,tilt: float=.0) -> void:
	if r<1. or opacity<.01:
		return
	dot_light(p,Vector2.ONE*r*2.1,col,.44*opacity)
	dot_light(p,Vector2(r*1.12,r*.113),WHITE,opacity,tilt)
	dot_light(p,Vector2(r*.09,r*.91),WHITE,opacity,tilt)
	draw_circle(p,maxf(1.,r*.083),Color(WHITE,opacity))

func stone(index: int,p: Vector2,r: float,angle: float,a: float) -> void:
	if r<.8 or a<.006:
		return
	var src := Vector2((index%4)*256.,floorf((index%8)/4.)*256.)
	draw_set_transform(p,angle)
	draw_texture_rect_region(BASALT,Rect2(-r,-r,2.*r,2.*r),Rect2(src,Vector2(256.,256.)),Color(WHITE,a))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	match kind:
		"supermassive": _collapse()
		"crescent_spear": _lunar()
		"particle_wall": _wall()
		"cloak_of_stars": _veil()
		"pillar_of_creation": _nursery()

func _collapse() -> void:
	var zoom := size_factor
	var d := maxf(0.,since)
	var sink := smoothstep(.16,.745,d)
	var cool := smoothstep(.71,1.63,d)
	var heat := 1.-cool
	var strength := (.91+.23*power)*zoom
	if not is_instance_valid(sky):
		var radius := (126.-81.*sink-13.*cool)*zoom
		dot_light(focus,Vector2.ONE*radius*2.52,ORANGE,.8)
		place(SUN,focus,Vector2.ONE*radius*1.065,-.11*age,.97,WHITE.lerp(ICE,sink))
		place(CORONA,focus,Vector2.ONE*radius*1.644,.31*age,1.-cool)
	var lift := smoothstep(.0,.16,age)
	dot_light(HAND,Vector2.ONE*113.*zoom,ORANGE,.74*heat)
	gleam(HAND,42.*zoom,AMBER,heat*.85,age*.5)
	for i in range(7+4*tier):
		var f := fposmod(float(i)*.618+.89*age,1.)
		var start_pos := Vector2(84.+79.*cos(8.38*i),-24.+22.*sin(3.96*i))
		var end_pos := HAND+Vector2(22.*sin(i+2.*age),-19.)
		var loc := start_pos.lerp(end_pos,f)+Vector2(13.*sin(PI*f),-18.*sin(PI*f))
		stone(i,loc,zoom*(5.+float(i%7)),i+1.8*age,sin(PI*f)*heat)
	if since<0.:
		return
	var flash := 1.-smoothstep(.017,.198,d)
	var front := smoothstep(.0,.083,d)
	var torrent := 1.-smoothstep(.19,.668,d)
	var axis := hit-focus
	var length := axis.length()
	var center := (focus+hit)*.5
	var direction := axis.angle()
	var root := ground+Vector2.UP*26.
	var ring := 1.-smoothstep(.31,1.66,d)
	place(FAULT,root,Vector2(248.,51.)*strength*(.38+.62*front),-.05,ring*.96)
	dot_light(root,Vector2(326.,64.)*zoom,ORANGE,.77*ring)
	if torrent>.01:
		# Flowing material breaks into ribbons. The real victim determines the axis.
		var normal := axis.normalized().orthogonal()
		for j in range(1+tier):
			var off := normal*(j-1.)*18.*sin(d*10.+j)
			var wide := strength*(.48+.52*torrent)*(84.+23.*cos(23.*d+2.4*j))
			place(TORRENT,center+off,Vector2(length*.64,wide),direction+.096*sin(j*3.31+d*14.),torrent*(.86 if j==0 else .49))
		dot_light(center,Vector2(length*.64,74.*zoom),AMBER,.68*torrent,direction)
		dot_light(hit,Vector2(227.,163.)*strength,ORANGE,torrent)
		gleam(hit,(44.+flash*147.)*zoom,HOT,.88*torrent,-.09)
	# A slanted spray of sparks and chunks is confined to this contact.
	for i in range(15+tier*16):
		var span := .48+.048*(i%12)
		var f := d/span
		if f>=1.:
			continue
		var speed := cos(14.381*i)*.68+.32*sin(4.613*i)
		var height := 74.+109.*absf(sin(3.54*i))
		var drift := Vector2(speed*(93.+14.*(i%12))*f,-4.*height*f*(1.-f))*strength
		var pos := hit.lerp(root,f)+drift+Vector2(59.*sin(i*2.4),9.*cos(i))*(1.-f)
		var a := (1.-smoothstep(.34,1.,f))*lift
		if i%3==0:
			stone(i,pos,(6.+float(i%17))*zoom,2.23*i+5.4*d,a)
		else:
			var tail := Vector2(146.*speed,-4.*height*(1.-2.*f)).normalized()
			dot_light(pos,Vector2(21.,5.)*zoom,ORANGE,a,tail.angle())
			draw_line(pos,pos-tail*(7.+i%14)*a,Color(HOT,a),1.7*zoom,true)
	# Rockfall peels back into the collapsing core after the initial impact.
	if d>.21 and d<1.48:
		for j in range(6+7*tier):
			var f := clampf((d-.21-.042*(j%10))/.85,0.,1.)
			var u := f*f
			var s := root+Vector2(214.*sin(j*13.8),-21.)
			var pos := s.lerp(focus,u)+Vector2(89.*sin(j*2.69)*sin(PI*f),-55.*sin(PI*f))
			var fade := sin(PI*f)
			stone(j,pos,(11.+float(j%14))*zoom*(1.-.42*f),j*1.61+d*6.,fade)
			dot_light(pos+Vector2(2.,-3.),Vector2.ONE*25.,AMBER,fade*.35)

func _lunar() -> void:
	var d := maxf(0.,since)
	var zoom := (.92+power*.16)*size_factor
	var source := HAND+Vector2(37.,-72.)
	var axis := (hit-source).normalized()
	var norm := axis.orthogonal()
	var a := axis.angle()
	var growth := smoothstep(.0,.102,age)
	var release := smoothstep(.056,.173,age)
	var projection := smoothstep(.0,.18,d)
	var fade := 1.-smoothstep(.21,.49,d)
	if not is_instance_valid(sky):
		place(MOON,focus,Vector2.ONE*86.,.04*age,.78)
	# The lance is already forged during startup. Until the real attack arrives,
	# keep its tip short of the victim even if the card takes longer to resolve.
	var tip := source.lerp(hit,release*.87)+axis*(240.*(1.-release))-norm*(43.*sin(release*PI))
	var turn := a-.54*(1.-release)
	if since>=0.:
		tip=hit+axis*(58.+138.*projection*zoom)+Vector2.UP*(9.+22.*projection)
		turn=a-.078*sin(d*9.)
	var dir := Vector2.from_angle(turn)
	var r := Vector2(324.,107.)*zoom*(.59+.41*growth)
	var center := tip-dir*r.x*.96
	var jewel := center+dir*r.x*.253
	# Moon dust runs into the grip, then leaves with the projectile.
	if tier>0:
		var p := focus+Vector2(51.,41.)
		for j in range(16+tier*8):
			var u := fposmod(j*.618+age*1.68,1.)
			var t := p.lerp(source,u)+Vector2(sin(2.*PI*u+j*.33)*45.,23.*sin(j*1.7))
			var alpha := fade*sin(PI*u)
			gleam(t,5.+float(j%7),ICE,alpha,age*.8)
	dot_light(jewel,Vector2(241.,132.)*zoom,Color("718afa"),.93*fade,turn)
	dot_light(HAND,Vector2(113.,72.)*zoom,ICE,.63*fade)
	if fade>.0:
		# One silvery wake with a refractive blue edge. No second puncture.
		var neck := tip-dir*r.x*.37
		for i in range(9+6*tier):
			var f := float(i)*TAU_G
			var l := (226.+float(i%7)*57.)*zoom
			var tail := neck-dir*l+norm*sin(f+age*11.)*68.*zoom
			var q := tail.lerp(neck,.26+.48*sin(f+age*10.))
			draw_line(q,neck,Color(ICE,fade*.22),.7+float(i%4)*.6,true)
			if i%3==1:
				gleam(q,10.+i%5*2.,ICE,fade*.81,turn)
		dot_light(center-dir*188.,Vector2(528.,72.)*zoom,Color("7ba4ff"),.64*fade,turn)
		place(LANCE,center,r,turn,fade)
		gleam(jewel,73.*zoom,ICE,fade*.91,turn)
	if since<0.:
		return
	var punch := 1.-smoothstep(.035,.27,d)
	var moonlight := 1.-smoothstep(.12,.88,d)
	dot_light(ground-Vector2(0.,19.),Vector2(217.,52.)*zoom,ICE,.65*moonlight)
	gleam(hit,108.*zoom,ICE,punch,a-.53)
	dot_light(hit,Vector2(337.,34.)*zoom,WHITE,punch,a)
	for i in range(12+11*tier):
		var f := d/(.34+.037*(i%13))
		if f>=1.:
			continue
		var k := 1.-pow(1.-f,2.)
		var trail := axis*(42.+float(i%7)*31.)+norm*(sin(i*3.49)*108.)
		var end := hit+trail*k*zoom+Vector2(0.,f*f*88.)
		var alpha := 1.-smoothstep(.36,1.,f)
		var tint := HOT if i%4==0 else ICE
		var vec := trail.normalized()*(7.+i%19)*alpha
		# At world x > 1000 a fading sliver loses area at float precision.
		if vec.length_squared()<2.25:
			continue
		draw_colored_polygon(PackedVector2Array([end+vec,end+vec.orthogonal()*.154,end-vec*.68]),Color(tint,alpha))
		if i%3==1:
			gleam(end,19.*alpha,tint,alpha,a)
	# Curving wake traced at the far edge of the contact, then a rain of silver.
	if d>.17 and d<.89:
		var u := (d-.17)/.72
		var q := hit+axis*(67.+51.*u)-Vector2(0.,11.+36.*u)
		var col := Color("fbf3d2")
		for i in range(51):
			var f := i/50.
			var v := Vector2.from_angle(a+(f-.5)*3.61)
			var pos := q+v*zoom*(86.+42.*u)+Vector2(9.*sin(4.98*i),73.*u*u)*smoothstep(.25,.98,u)
			var bright := sin(PI*f)*sin(PI*u)
			dot_light(pos,Vector2(46.,13.)*bright,col,bright*.89,v.angle()+PI*.5)
			if i%5==0:
				gleam(pos,13.,WHITE,bright,a)

func _curve(x: float,y: float) -> Vector2:
	return Vector2(36.9*x-1.46*x*x-2.45*y*y,41.8*y+3.*x+.58*y*x)

func _wall() -> void:
	var locked := signals_in.has("block")
	var restore := signals_in.has("move")
	var return_time := maxf(.586,float(signals_in.get("return_time",0.)))
	var w := size_factor
	var center := HAND+Vector2(161.,-21.)
	var pulse := exp(-pow((age-.36)/.146,2.)) if locked else 0.
	var width := (1.+.06*pulse)*w
	var glow_at := Vector2(center.x,-25.)
	place(CAUSTIC,glow_at,Vector2(278.,64.)*w,-.095+.06*age,.72+.26*pulse)
	dot_light(glow_at,Vector2(212.,62.)*w,ICE,.45+.37*pulse)
	dot_light(center,Vector2(254.,339.)*w,Color("087bff"),.54+.27*pulse)
	dot_light(HAND,Vector2.ONE*104.*w,ICE,.44+pulse*.34)
	# A projected lenticular plate. Different depths place the near and far
	# bevels on opposite sides of each tile. Assemble from the centre outward.
	for col in range(2,-3,-1):
		var rows := 5-absi(col)
		for row in range(rows):
			var j := (col+2)*5+row
			var dx := col*1.5
			var dy := (row-(rows-1.)*.5)*1.73205
			var dist := Vector2(dx,dy).length()
			var rise := smoothstep(.0,.229,age-.034*dist)
			var disband := smoothstep(.69,.978,age-.023*dist)
			if restore:
				disband=smoothstep(return_time,return_time+.295,age-.024*(col+2))
			var source := Vector2(149.*sin(4.21*j),143.*cos(6.927*j))
			var q := center+_curve(dx,dy)*width
			q+=Vector2(23.,.0)*pulse*exp(-dist*.64)
			q+=source*(1.-rise)
			if restore:
				var start_pos := q
				q=q.lerp(HAND,disband)+Vector2(23.,-46.+8.*dy)*sin(PI*disband)
				if disband>.0 and disband<1.:
					var path := (q-start_pos).normalized()
					var a := sin(PI*disband)
					dot_light(q-path*19.,Vector2(56.,7.)*a,ICE,a*.79,path.angle())
					gleam(q,18.*a,WHITE,a,-.2)
			else:
				q+=Vector2(dx*31.,-53.+dy*11.)*disband
			var rad := 43.2*width*(.16+.84*rise)*(1.-.67*disband)
			var turn := .91*sin(j*7.17)*(1.-rise)+disband*cos(j*1.725)
			var plane := .35+.65*rise
			var intensity := exp(-pow((age-.173-.067*dist)/.088,2.)) if locked else 0.
			var opacity := (.922 if locked else .36)*(1.-.89*disband)
			var reflect := sin(13.*age-dx*.79-dy*.47)
			var mult := Color(1.+.28*reflect,.96+.21*reflect,.98+.07*reflect,opacity)
			var depth := Vector2(10.+2.*col,5.+dy)*(.83+.21*reflect)*width
			var plate := PackedVector2Array()
			var uv := PackedVector2Array()
			for l in range(6):
				var e := Vector2.from_angle(l*PI/3.)
				var bend := _curve(dx+plane*e.x,dy+e.y)-_curve(dx,dy)
				plate.append(q+rad*bend.rotated(turn)/43.37)
				uv.append(Vector2.ONE*.5+e.rotated((j%3-1)*PI/3.)*.5)
			for l in range(6):
				var prev := plate[l]
				var next := plate[(l+1)%6]
				if (next-prev).cross(depth)<=.6:
					continue
				var face := PackedVector2Array([prev,next,next+depth,prev+depth])
				draw_colored_polygon(face,Color(.013,.21+.045*l,.52+.033*l,opacity))
				draw_line(prev+depth,next+depth,Color(ICE,opacity*.77),1.6,true)
			draw_polygon(plate,PackedColorArray([mult]),uv,GLASS)
			var sweep := exp(-pow((dx+.42*dy+4.3-(age-.33)*20.)*.67,2.))
			if sweep>.045:
				draw_colored_polygon(plate,Color(.83,1.,1.,sweep*.42))
			if intensity>.01:
				draw_colored_polygon(plate,Color(.61,.98,1.,intensity*.47))
				gleam(plate[1],rad*(.57+.73*intensity),ICE,intensity,.08)
			if tier>0 and reflect>.55:
				gleam(plate[5],(reflect-.55)*rad*1.46,WHITE,opacity*.81,-.24)
	# A few cut shards keep drifting in front of the stationary shield.
	for j in range(11+tier*7):
		var f := fposmod(.84*age+.631*j,1.)
		var x := 141.*sin(8.61*j)+48.*sin(3.8*age+j*1.52)
		var y := (f-.5)*-368.
		var p := center+Vector2(x,y)*w
		var v := Vector2.from_angle(j+age*2.6)*(6.+j%8)*sin(f*PI)
		var z := v.orthogonal()*.38
		if v.length()<.72:
			continue
		draw_colored_polygon(PackedVector2Array([p+v,p+z,p-v,p-z]),Color(ICE,.84))
		draw_colored_polygon(PackedVector2Array([p+v,p+z,p-v]),Color("5678cd"))
		if j%3==0:
			gleam(p+v,v.length()*1.62,WHITE,.71,.32)

func _drape(u: float,v: float,unfold: float,settle: float) -> Vector2:
	# A collar line pinned under the chin, progressively longer free edges.
	# The hem trails the shoulder movement; perspective narrows the far edge.
	var follow := age-.132*u-.088*v
	var furl := smoothstep(.0,.23,follow+.096)*(1.-smoothstep(.60,.88,follow+.13))
	var spread := .21+.79*unfold
	var wind := sin(7.82*u-11.6*age-.44*v)
	var fold := sin(24.*u-6.54*age+v*2.6)
	var drape := u*u
	var x := -67.+u*(160.+159.*spread)+v*(-114.+146.*u)*spread
	var collar := 1.-smoothstep(.14,.4,u)
	var y := -220.+21.*sin(PI*minf(u/.38,1.))-28.*drape+6.*wind
	y+=v*(137.+85.*u-47.*drape)+sin(v*PI)*16.
	y+=u*(31.*wind+14.*fold)*(.45+.55*v)+10.*fold*v
	y+=22.*sin(PI*u)*v-18.*v*v*collar
	x+=sin(PI*v)*(-13.*collar+22.*drape)+52.*drape*sin(PI*v)*wind
	x+=u*wind*20.+v*fold*7.
	x*=1.-settle*.35
	var source := Vector2(-26.+57.*u,-186.+32.*v)
	var fabric := Vector2(x,y)
	fabric.y=minf(fabric.y,-28.-6.*sin(4.*u))
	return source.lerp(fabric,clampf(.38*spread+.62*furl-.27*settle,.0,1.))*lerpf(.89,1.,size_factor)

func _veil() -> void:
	var swell := smoothstep(.0,.229,age)
	var close := smoothstep(.625,.95,age)
	var catch := smoothstep(.0,.138,age) if signals_in.has("block") else .49
	var present := swell*(1.-close)
	var tide := Color("65ffe2")
	var trail := Vector2(-72.,-21.)
	dot_light(HEART,Vector2(316.,236.),Color("2e80c6"),present*.41)
	dot_light(trail,Vector2(259.,44.),tide,.46*present)
	if cloth==null:
		cloth=ArrayMesh.new()
		for j in range(ROWS+1):
			for i in range(COLS+1):
				var k := j*(COLS+1)+i
				embroidery.append(Vector2(float(i)/COLS,float(j)/ROWS))
				if j<ROWS and i<COLS:
					stitches.append_array(PackedInt32Array([k,k+1,k+COLS+1,k+1,k+COLS+2,k+COLS+1]))
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for cell in embroidery:
		var u := cell.x
		var v := cell.y
		var p := _drape(u,v,swell,close)
		points.append(p)
		var l := .91+.166*cos(u*24.-age*6.54+v*2.6)+.113*sin(u*8.13-age*7.)
		var gleaming := exp(-pow(7.*(u+v*.19-age*1.74+.072),2.))*catch
		colors.append(Color(l+.23*gleaming,l+.37*gleaming,l+.49*gleaming,catch*(.94-.12*v)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=embroidery
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=stitches
	cloth.clear_surfaces()
	cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	draw_mesh(cloth,MANTLE)
	var clasp := _drape(.215,.089,swell,close)
	place(JEWEL,clasp,Vector2.ONE*(15.+13.*present),-.16,catch)
	gleam(clasp-Vector2(1.,3.),29.,ICE,catch*(.68+.28*sin(14.*age)))
	for j in range(18):
		var u := j/17.
		var loc := _drape(u,.866,swell,close)
		var alpha := exp(-pow((age-.136-u*.41)*14.,2.))*catch
		gleam(loc,18.+14.*alpha,HOT,alpha,.12)
	for j in range(13+13*tier):
		var u := fposmod(j*.617+age*.49,1.)
		var ph := fposmod(j*.817+age*.86,1.)
		var p := _drape(u,1.,swell,close)+Vector2(sin(j*4.4)*59.,19.-212.*ph)
		if (p-Vector2(0.,-249.)).length()<55.:
			continue
		var alpha := sin(PI*ph)*catch*.92
		gleam(p,(8.+float(j%9))*size_factor,tide if j%3 else HOT,alpha,age*.24)
	gleam(_drape(.54,.44,swell,close),49.*present,HOT,catch*.89,age*.31)

func _nursery() -> void:
	var w := size_factor
	var on := smoothstep(.0,.21,age)
	var sink := smoothstep(1.04,1.73,age)
	var birth := smoothstep(.32,.73,age)
	var light := 1.-sink
	var fist := HAND+Vector2(48.,-49.-42.*on+49.*sink)
	dot_light(fist,Vector2(147.,137.)*w,AMBER,light*.52)
	dot_light(Vector2(0.,-23.),Vector2(228.,58.)*w,HOT,light*.4)
	if not is_instance_valid(sky):
		for j in range(3):
			var height := (317.-42.*j)*on
			if height<1.:
				continue
			var pos := HEART+Vector2(137.+j*94.,82.-height)
			draw_texture_rect_region(PILLARS,Rect2(pos,Vector2(height*.56,height)),Rect2(j*480.,0.,480.,864.),Color(WHITE,light*.78))
	for j in range(8+8*tier):
		var f := fposmod(age*.77+.618*j,1.)
		var p := fist+Vector2(cos(j*6.85+f*3.3)*153.,147.-243.*f)*(1.-.84*f)
		gleam(p,(9.+float(j%11))*w,ICE if j%3==0 else HOT,light*sin(f*PI),.27)
	# Condense only on installation of the power. No fabricated block.
	if signals_in.has("power"):
		var finish := smoothstep(.79,1.41,age)
		var star := fist.lerp(HAND,finish)
		var f := sin(PI*finish)
		gleam(star,w*(39.+58.*f),HOT,birth*light,age*.56)
		for i in range(5+6*tier):
			var arm := Vector2.from_angle(i*TAU_G-age*(1.3+i%3))*Vector2(117.,66.)*(1.-finish)
			var pos := star+arm.rotated(-.46)
			dot_light(pos,Vector2(19.,5.)*w,HOT,light*birth*.88,arm.angle()+.9)

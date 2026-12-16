extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const NIGHT := """
 vec2 v=turn(-.326)*pos;
 vec2 orbit=v*vec2(.73,2.71);
 float disc=length(orbit);
 float twist=atan(orbit.y,orbit.x+.001)-t*1.43;
 vec2 k=turn(-t*.62-r*.62)*pos;
 vec3 fog=texture(clouds,vec2(.5)+.381*k+gust*.041).rgb;
 vec3 surf=vec3(.02,.027,.117)+vec3(.243,.119,.42)*fog.g*fog.b;
 float jet=gs((v.x+gust.x*.03)*42.)*gs(v.y*1.76);
 col=surf+glitter(UV+pos*gs(r*5.)*.26,t);
 float gasdisc=gs((disc-.184+.029*fog.r)*31.);
 col+=vec3(.95,.49,.088)*gasdisc*(.62+.34*sin(9.*twist+23.*disc+gas.g*5.));
 col+=vec3(.18,.54,.87)*jet*(.73+strike);
 col+=vec3(.167,.197,.68)*gs(r*3.8);
 col+=vec3(.35,.62,1.)*pow(.46+.45*sin(19.*a+gas.r),7.)*gs((r-.266)*6.);
 alpha=.89-.41*cool;
"""
const STREAMS := """
 vec3 sea=vec3(.015,.066,.121)+vec3(.083,.382,.398)*gas.g*gas.b;
 vec4 wall=texture(TEXTURE,UV*.83+vec2(.063,.076));
 col=mix(sea,wall.rgb*vec3(.52,.94,.97),wall.a*.92);
 col+=vec3(.21,.61,.66)*gs((uv.y-.38)*5.)*gas.b;
 col+=glitter(UV*.845+vec2(.0,.047)*t,t)*.75;
 alpha=.814-.29*cool;
"""
const CACHE := """
 vec2 v=UV*.91+.017+vec2(.032*t,.026);
 vec3 scene=texture(TEXTURE,v).rgb;
 float halo=gs(r*3.);
 float glint=.69+.24*sin(t*12.+.31*sin(t*31.));
 col=scene*1.25+vec3(.094,.014,.027);
 col+=vec3(.74,.279,.048)*(glint+.29*strike)*halo*(.73+.63*gas.r);
 col+=glitter(UV*.72+vec2(.021,.074)*t,t)*vec3(1.,.62,.14);
 alpha=.954-.43*cool;
"""
const ATRIUM := """
 vec4 leaf=texture(extra,clamp(UV+vec2(.007*sin(4.*t),.021)*gas.b,vec2(.0),vec2(1.)));
 vec3 roof=texture(TEXTURE,UV*.91+.06).rgb;
 col=mix(roof,leaf.rgb,.81*leaf.a);
 col+=vec3(.821,.643,.218)*gs(r*3.1);
 float rays=pow(.53+.461*cos(45.*a+gas.g*4.+.24*t),5.);
 col+=vec3(.434,.321,.16)*rays*gs(r*2.34);
 col+=glitter(UV*.867+.067,t)*vec3(1.,.69,.373);
 alpha=.77-.39*cool;
"""
const CANOPY := """
 vec4 arch=texture(TEXTURE,UV*.929+.034+.034*gust);
 vec3 mist=vec3(.009,.056,.086)+gas.g*vec3(.063,.358,.269)+vec3(.091,.441,.378)*gs(r*3.64);
 float fog=pow(.5+.5*cos(57.*(uv.x+uv.y*.36)+gas.r*5.),7.);
 col=mix(mist,arch.rgb*.71,arch.a)+vec3(.13,.229,.136)*fog;
 col+=glitter(UV*.851+vec2(.0,.091)*t,t)*vec3(.97,1.,.44)*1.279;
 alpha=.83-.24*cool;
"""
var site := Vector2.ZERO
var rise := 0.
var fade := 0.
var time_k := .0
var ribbons: Array[ArrayMesh]=[]
func _build() -> void:
	match kind:
		"quasar": environment(ICE,NIGHT)
		"convergence": environment(MINT,STREAMS,bank.ruins)
		"hidden_cache": environment(GOLD,CACHE,bank.shelves)
		"glow": environment(GOLD,ATRIUM,bank.atrium,bank.bower)
		"glitterstream": environment(MINT,CANOPY,bank.bower)

func _tick() -> void:
	time_k=t
	site=wall(.27,.241)
	if kind=="hidden_cache":
		site=hero()+Vector2(11.,28.)
	elif kind=="glow":
		site=wall(.352,.237)
	elif kind=="glitterstream" or kind=="convergence":
		site=HEART
	rise=smoothstep(.0,.23,t)
	fade=1.-finish
	emitter(site)
	power=maxf(beats("generate"),beats("power"))
func _distant() -> void:
	if kind in ["convergence","glitterstream"]:
		for i in range(3):
			var water: Color=[Color("75dfff"),Color("afffa4"),Color("ff93fe")][i]
			if kind=="glitterstream":water=Color("83d5fa")
			var top := wall(.122+.18*i,.153)
			for k in range(2):
				var shift := fposmod(.94*t+.48*k+.14*i,1.)
				var q := top+Vector2(11.*sin(t*3.1+i),168.+75.*shift)
				picture(rear,bank.falls,q,Vector2(115.,231.)*size_k,.13*(i-1),sin(PI*shift)*.937,water)
			picture(rear,gradient,top+Vector2.DOWN*361.,Vector2(212.,71.),.0,.62,water)
func _draw() -> void:
	if is_deferred or is_trigger:
		var p := hero()
		if kind=="hidden_cache":
			icon("vault",p,75.*size_k,.0,fade)
			glint(p+Vector2.UP*27.,51.,GOLD,fade)
		if kind=="glow": icon("gyre",p,67.*size_k,t,fade)
		if kind=="glitterstream": _weft(.591)
		afterimage("deferred",HAND,tint,p,.61)
		return
	match kind:
		"quasar": _quasar()
		"convergence": _stream()
		"hidden_cache": _open()
		"glow": _lantern()
		"glitterstream": _weft(1.)
func _quasar() -> void:
	var d := ready_at("generate")
	var size := size_k*rise*(.89+.21*power)
	var angle := .326+.115*sin(t*4.)
	light(site,Vector2.ONE*294.*size,BLUE,.77*fade)
	icon("quasar",site,199.*size,angle,.98*fade)
	glint(site,91.*size,IVORY,fade,angle)
	for j in range(3):
		var f := (j-1.)*.727
		var end := site+Vector2(238.*sin(f),94.*cos(f))
		var pos := site.lerp(end,rise)
		var take := smoothstep(.37,.89,d)
		if j==1 and d>=.0:
			pos=pos.lerp(HAND,take)+Vector2(83.*sin(take*PI),.0)
		streak(site,pos,14.*size_k,ICE,fade*.64)
		icon("crystal",pos,(38.+sin(4.*t+j)*5.)*size,2.1*t+.53*j,fade)
		glint(pos+Vector2(11.,-17.),25.*size,WHITE,fade,t*.36)
func _stream() -> void:
	var pool := Vector2(0.,-22.)
	picture(self,CAUSTIC,pool,Vector2(347.,67.)*size_k,.0,.91*rise)
	for j in range(3):
		var c: Color=[ICE,MINT,ROSE][j]
		var begin := wall(.122+.18*j,.187)
		var target_pos := Vector2(0.,-29.)
		var a := begin+Vector2(157.*(j-1),261.)
		var b := HAND+Vector2(223.*(j-1)+127.*(1.-absf(j-1.)),92.)
		var f := clampf((t-.05*j)*1.66,.0,1.)
		for i in range(3+tier):
			var offset := Vector2(25.*sin(6.41*t+i*1.21),4.*i)
			trail(begin+offset,a+offset,b-offset,target_pos,f,c,(19.-i*2.)*size_k,fade*.54,.67)
		glint(begin,49.*size_k,c,fade,.01)
	if sig.has("power"):
		glint(pool,81.*size_k,IVORY,fade)
		afterimage("power",HAND,MINT,pool)
func _open() -> void:
	var n := mini(int(sig.get("stars",0)),5)
	var d := ready_at("stars")
	var k := smoothstep(.0,.295,d)*(1.-smoothstep(.65,1.07,d))
	var r := 159.*size_k*rise
	var base := site+Vector2(.0,36.*sin(t*3.01))
	var hinge := base+Vector2.UP*64.*size_k
	picture(self,bank.lid,hinge+Vector2.UP*(61.*k),Vector2(r,r*(.13+.41*k)),.0,fade)
	icon("vault",base,r,.0,fade)
	light(hinge,Vector2(229.,99.)*size_k,GOLD,k)
	light(base+Vector2.DOWN*19.,Vector2(114.,15.)*size_k,GOLD,.49*fade)
	for i in range(n):
		var p := hinge+Vector2((i-.5*(n-1))*57.,-118.*k)
		glint(p,71.*size_k,IVORY,k,-.116)
		trail(p,p+Vector2(-7.,-146.),HAND+Vector2(-97.,-23.),HAND,(d-.233-.042*i)*1.72,GOLD,18.*size_k,fade)
	motes(hinge,Vector2(133.,149.)*size_k,GOLD,k)
func _lantern() -> void:
	var diameter := 114.*rise*size_k
	var spin := t*1.217
	icon("gyre",site,diameter,spin,fade)
	glint(site,81.*size_k,GOLD,fade,spin)
	for j in range(5):
		var n := Vector2.from_angle(TAU*j/5.+spin)
		var q := site+(n*Vector2(201.,71.)*size_k).rotated(-.201)
		icon("crystal",q,(17.+3.*n.y)*size_k,spin*2.76+j,fade)
	if sig.has("draw"):
		var q := HAND+Vector2(124.,79.)
		trail(site,site+Vector2(261.,-44.),q+Vector2(39.,-132.),q,ready_at("draw")*1.41,ICE,19.*size_k,fade,.58)
	afterimage("stars",HAND,GOLD,site)
func _weft(scale1: float) -> void:
	var r := size_k*scale1
	var anchor := HEART+Vector2(0.,8.)
	for lane in range(3):
		var col: Color=[Color("a0fff0"),Color("ffde7e"),Color("ba8aff")][lane]
		var theta := lane*.34-.391
		var span := Vector2(264.-lane*14.,82.+4.*lane)*r
		var swish := 3.16*t+.43*lane
		if ribbons.size()<=lane:ribbons.append(ArrayMesh.new())
		var corners := PackedVector2Array()
		var uv := PackedVector2Array()
		var pigment := PackedColorArray()
		var points := PackedVector2Array()
		var tints := PackedColorArray()
		for j in range(47):
			var u := float(j)/46.
			var a := PI*(u*1.71-.36)+swish
			var v := Vector2.from_angle(a)
			var pt := anchor+(v*span).rotated(theta)+Vector2(.0,sin(a*3.+t*2.+lane)*13.*r)
			var k := sin(u*PI)*rise*fade
			var thin := 1. if sin(a)>.0 else .58
			if (pt-Vector2(0.,-236.)).length()<78.:thin*=.09
			var norm := Vector2(v.x*span.y,v.y*span.x).rotated(theta).normalized()
			var side := norm*(16.+6.*sin(7.*u+swish))*r
			corners.append(pt+side)
			corners.append(pt-side)
			uv.append(Vector2(u,.0))
			uv.append(Vector2(u,1.))
			pigment.append(Color(col,k*thin))
			pigment.append(Color(col,k*thin))
			points.append(pt+side*.46)
			tints.append(Color(col.lerp(WHITE,.39),k*thin*.86))
			if j%4==0:glint(pt+side*1.2,(19.+lane*6.)*r,col,k*thin,theta)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=corners
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_COLOR]=pigment
		ribbons[lane].clear_surfaces()
		ribbons[lane].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,arrays)
		draw_mesh(ribbons[lane],bank.silk)
		draw_polyline_colors(points,tints,2.3*r,true)
	motes(anchor,Vector2(251.,146.)*r,IVORY,fade,.94,47)
	if sig.has("block"):
		glint(HAND,46.*r,IVORY,fade)
		light(Vector2(0.,-18.),Vector2(313.,49.)*r,MINT,fade*.62)

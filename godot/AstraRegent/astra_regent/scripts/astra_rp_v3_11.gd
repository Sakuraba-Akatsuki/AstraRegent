extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const JUDGMENT := """
 float iris=gs(r*4.);
 vec2 q=UV*.94+.03+.018*gust;
 vec4 window=texture(TEXTURE,q);
 vec3 plasma=vec3(.217,.094,.467)*gas.r*gas.b+.33*window.rgb*vec3(.48,.31,.97)*window.a;
 col=vec3(.032,.012,.097)+plasma+glitter(q,t);
 float rays=pow(.51+.47*sin(61.*a+gas.g*6.-t*3.),9.);
 col+=vec3(.921,.137,.029)*iris*(.74+.47*rays+.22*strike);
 col+=vec3(.772,.214,.105)*gs(pos.y*28.)*gs(pos.x*1.646)*(.54+.39*strike);
 alpha=.89-.41*cool;
"""
const LOCK := """
 vec4 stones=texture(TEXTURE,UV*.93+.052+vec2(.012*t,.0));
 vec4 forest=texture(extra,UV*.93+.03+.027*gust);
 col=vec3(.019,.079,.096)+vec3(.122,.286,.27)*gas.b;
 col=mix(col,stones.rgb*vec3(.53,.78,.57),stones.a*.72);
 col=mix(col,forest.rgb*.69,forest.a*.85);
 float ray=gs((pos.x+.71*pos.y)*3.13);
 col+=vec3(.689,.736,.396)*ray*(.472+.27*sin(91.*(pos.x+pos.y*.72)+gust.r*4.));
 col+=glitter(UV*.75+vec2(.0,.06)*t,t)*vec3(1.,.788,.46);
 alpha=.938-.36*cool;
"""
const RIFT := """
 float sink=sin(.5+3.*t)*.053;
 vec2 q=turn(1.01*t+3.4*r)*pos;
 vec4 glow=texture(TEXTURE,clamp(q*1.16+gust*.04+.5,vec2(.001),vec2(.999)));
 vec2 zone=UV*.84+.079+turn(.56)*pos*(.19+sink)*gs(r*3.);
 vec3 ashes=texture(clouds,zone).rbg;
 vec3 blaze=vec3(.683,.039,.16)*gs(r*2.89)*(.71+gas.r);
 col=vec3(.045,.009,.109)+vec3(.29,.043,.491)*ashes.b*gas.g+blaze;
 col+=vec3(.957,.487,.178)*glitter(zone,t);
 col+=vec3(.76,.245,.676)*glow.rgb*glow.a;
 float inner=length(vec2(pos.x,pos.y*1.07));
 float line=gs((inner-.093+.021*gust.r)*52.);
 float hot=gs((inner-.113+.028*gust.g)*16.);
 float curd=pow(.5+.49*cos(13.*a-62.*inner+4.*t+5.*ashes.g),4.);
 col*=.23+.77*smoothstep(.037,.135,inner+.014*gust.r);
 col+=vec3(.839,.32,.091)*line*(.62+.43*curd);
 col+=vec3(.916,.149,.088)*hot*curd;
 col+=vec3(.54,.173,.019)*gs(inner*17.)*gas.g;
 alpha=.97-.46*cool;
"""
const STAGE := """
 float x=uv.x-.27;
 vec2 center=vec2(x,uv.y-.49);
 float u=uv.y+.071;
 float cone=gs(x/(u*.341+.004));
 float beam=pow(.516+.483*sin(48.*x/u+gas.r),9.);
 float lamp=.563+.238*sin(3.16*t);
 float sheen=lamp+beam*.23+.16*strike;
 vec4 cloth=texture(TEXTURE,vec2(clamp(abs(uv.x-.5)*-2.291+1.164+.092*t,.0,1.),clamp(uv.y*1.18,.0,1.)));
 vec3 base=vec3(.096,.029,.069)+vec3(.371,.117,.068)*gas.r*gas.b;
 col=mix(base,cloth.rgb,cloth.a);
 col+=vec3(1.,.832,.47)*cone*sheen;
 col+=vec3(1.,.761,.257)*glitter(UV*.84+.07,t)*.92;
 alpha=.935-.31*cool;
"""
var center := Vector2.ZERO
var s := 1.
var phase_time := 0.
var fade := 1.
var unfold := .0
var small := false
func _build() -> void:
	match kind:
		"monarchs_gaze": environment(GOLD,JUDGMENT,bank.chapel)
		"the_sealed_throne": environment(MINT,LOCK,bank.ruins,bank.bower)
		"tyranny": environment(ROSE,RIFT,bank.spiral)
		"monologue": environment(GOLD,STAGE,bank.curtain)
func _tick() -> void:
	small=is_deferred or is_trigger
	s=size_k*(.48 if small else 1.)
	phase_time=t*(1.78 if small else 1.)
	unfold=smoothstep(.0,.241,phase_time)
	fade=1.-finish
	power=maxf(beats("power"),beats("trigger"))
	center=wall(.354,.223)
	if kind=="tyranny": center=wall(.368,.302)
	if small:center=Vector2(66.,-379.)
	emitter(center)
func _distant() -> void:
	if kind=="the_sealed_throne":
		picture(rear,bank.throne,HEART+Vector2(0.,-103.+39.*(1.-unfold)),Vector2(253.,268.)*s,.0,unfold)
	elif kind=="monologue":
		for j in range(4):
			var q := wall(.127+.242*j,.164+.028*sin(j*G))
			var r := 96.*s
			picture(rear,bank.chandelier,q,Vector2(r,r*.73),.12*sin(t+j),fade)
			picture(rear,gradient,q+Vector2(0.,31.),Vector2.ONE*r*1.59,.0,.66*fade,GOLD)
func _draw() -> void:
	match kind:
		"monarchs_gaze":_eye()
		"the_sealed_throne":_chains()
		"tyranny":_edict()
		"monologue":_voice()
func _eye() -> void:
	var openness := unfold*(1.-smoothstep(.79,1.29,phase_time))
	var p := center+Vector2(0.,29.*sin(1.1*phase_time))
	light(p,Vector2(336.,181.)*s,Color("bd3afb"),fade)
	picture(self,bank.lids,p,Vector2(247.,104.*openness)*s,.0,fade)
	var iris := p+Vector2(49.*s*smoothstep(.176,.627,phase_time),.0)
	picture(self,bank.pupil,iris,Vector2(71.,73.*openness)*s,.0,fade)
	glint(iris+Vector2(21.,-24.)*s,33.*s,IVORY,openness,.27)
	if phase_time>.263:
		var a := sin(PI*smoothstep(.263,1.03,phase_time))
		var end := iris+Vector2(313.,79.)*s
		streak(iris,end,11.*s,GOLD,.46*a)
	for j in range(5+tier*7):
		var n := Vector2.from_angle(j*G)
		var u := fposmod(j*.618+t*.922,1.)
		var q := p+n*Vector2(287.,88.)*s+Vector2.UP*(61.*u*s)
		light(q,Vector2(13.,36.)*s,ROSE,sin(u*PI)*.63,.09)
func _chains() -> void:
	if small:
		var q := CROWN+Vector2(57.,-46.)
		for j in range(-3,4):
			var p := q+Vector2(j*28.,35.*unfold+17.*sin(j*G))
			picture(self,bank.chain,p,Vector2(17.,8.)*size_k,t*j,.78*fade)
		afterimage("trigger",HAND,GOLD,q,.654)
		return
	if tier==0:icon("throne",HEART+Vector2(0.,-44.),193.*s,.0,.47*fade)
	var unlock := smoothstep(.371,1.,t)
	var a := 1.-smoothstep(.37,.92,t)
	for j in [-1.,1.]:
		var edge: float=j
		for i in range(15):
			var f := float(i)/14.
			var off := Vector2((f-.5)*423.*edge,-348.+292.*f)
			if absf(off.x)<72. and off.y< -187.:
				continue
			off.x+=edge*(1.-unfold)*131.
			off.y+=unlock*(131.+51.*sin(i*G))
			picture(self,bank.chain,off,Vector2(28.,16.-7.*(i%2))*s,edge*.616+unlock*sin(i),a)
	motes(HEART,Vector2(247.,149.)*s,GOLD,fade,.71)
	if sig.has("power"):
		glint(CROWN+Vector2(0.,-74.),121.*s,IVORY,unfold*fade)
		sparks(HAND,t-.262,GOLD,123.*s)
func _edict() -> void:
	var p := center
	if not is_instance_valid(rear):icon("spiral",p,168.*s,-2.491*t,fade,ROSE)
	var count := 2 if small else 5
	for j in range(count):
		var f := clampf((phase_time-.069*j)/.892,.0,1.)
		var a := TAU*j/count+f*2.411
		var loc := p+(Vector2.from_angle(a)*Vector2(204.,127.)).rotated(-.257)*s*(1.-f)
		var r := 51.*s*(1.-f*.94)
		icon("scroll",loc,r,a+.39,unfold*fade)
		if f>.391 and f<1.:
			picture(self,bank.furnace,loc,Vector2(96.,98.)*s*(1.-f),a,unfold)
			glint(loc,33.*s,HOT,1.-f)
	glint(p,64.*s,HOT,exp(-pow((phase_time-.86)*6.,2.)))
func _voice() -> void:
	var p := HEART
	if small:
		glint(HAND,57.*s,IVORY,fade)
		p=HAND
	var f := sin(PI*clampf(phase_time/1.48,0.,1.))
	light(Vector2(0.,-29.),Vector2(311.,49.)*s,GOLD,.86*f)
	for j in range(3):
		var k := fposmod(.67*phase_time+.333*j,1.)
		var r := (72.+249.*k)*s
		disc(self,bank.wave,p+Vector2(0.,109.-167.*k)*s,Vector2(r,r*.271),.37*t,-.09,sin(PI*k)*.74*fade,GOLD)
	motes(p,Vector2(223.,184.)*s,IVORY,unfold*fade,2.31,26)
	if not small:
		for j in range(9):
			var pos := p+Vector2((j-4)*71.,166.-87.*sin(t*4.7+j*.84))
			var y := 61.+66.*sin(t*8.27+j*1.71)
			light(pos,Vector2(11.,absf(y)),IVORY,f*.81)

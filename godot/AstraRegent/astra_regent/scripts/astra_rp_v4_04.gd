extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const LENS := preload("res://astra_regent/scripts/astra_rp_v4_lens.gd")
const VIOLET := Color("bca5ff")
const ECLIPSE := """
 vec3 ash=texture(TEXTURE,UV*.876+.049+gust*.051+vec2(.019,-.018)*t).rgb;
 float d=length(pos*vec2(.9,1.));
 float orbit=gs((d-.251)*72.);
 float glory=gs((d-.245)*13.);
 float corona=pow(.512+.479*sin(19.*a+t*1.267+ash.r*5.8),5.);
 col=vec3(.013,.017,.064)+vec3(.29,.094,.473)*pow(ash.b*ash.r+.261*ash.g,1.3);
 col+=glitter(UV*.87+.04,t)*.87;
 col+=vec3(1.,.483,.168)*(glory*(.381+.373*corona)+orbit*.64)*(.79+.391*strike);
 col+=vec3(.329,.128,.56)*gs(pos.y*29.)*(.136+ash.g);
 col=mix(col,vec3(.023,.016,.066)+.064*ash.b,fade(.222,.252,d)*.91);
 alpha=.927-.31*cool;
"""
const CRADLE := """
 vec2 q=turn(.21)*pos;
 vec2 rotq=turn(t*.31)*vec2(q.x,q.y*1.62);
 float u=length(rotq);
 vec3 bright=texture(extra,clamp(vec2(.317,.331)+rotq*vec2(.761,1.36),vec2(.002),vec2(.998))).rgb;
 vec3 nebula=texture(TEXTURE,UV*.689+.088+vec2(.012,-.022)*t+gust*.031).rgb;
 float d=dot(nebula,vec3(.46,.36,.18));
 float nur=gs((u-.214+.056*nebula.g)*12.);
 col=vec3(.019,.016,.064)+nebula.g*vec3(.14,.049,.271);
 col+=glitter(UV*.733+.051,t)*.943;
 col+=bright.brg*vec3(.76,.324,.36)*gs(u*1.33)+vec3(.178,.073,.42)*d;
 col+=vec3(.887,.399,.108)*nur*d*(1.12+.42*strike);
 col+=vec3(.959,.511,.234)*gs(r*6.)*(.793+.29*strike);
 alpha=.928-.262*cool;
"""
const TIDAL := """
 vec3 nebula=texture(TEXTURE,UV*.694+.063+.019*gust+vec2(.0,.015)*t).rgb;
 vec2 plane=vec2(pos.x,pos.y*2.71+.431);
 float d=length(plane);
 float caustic=pow(.501+.488*sin(47.*d-t*7.7+nebula.g*5.1),6.);
 vec3 sea=texture(extra,clamp(vec2(UV.x,.39+pos.y*.713)+.048*gust,vec2(.001),vec2(.999))).rgb;
 float waves=caustic*gs(d*1.67);
 float shaft=pow(.534+.451*cos((pos.x+.32*pos.y)*45.+nebula.r*3.21+t*.541),4.);
 col=vec3(.01,.032,.113)+sea*vec3(.202,.563,.732)+vec3(.027,.197,.369)*nebula.g;
 col+=vec3(.093,.634,.94)*gs(r*2.91)*(.18+.386*shaft+.24*strike);
 col+=vec3(.093,.464,.83)*waves+glitter(UV*.754+.116,t)*.931;
 alpha=.908-.28*cool;
"""
const PRISMATIC := """
 vec3 ash=texture(TEXTURE,UV*.769+.09+gust*.057+vec2(-.016,.021)*t).rgb;
 float x=pos.x;
 float y=pos.y+x*.042;
 float height=y/max(.045,x);
 float delta=fade(.223,.369,abs(height));
 float hue=.759*clamp((height+.279)/.558,.0,1.);
 vec3 dye=clamp(abs(fract(hue+vec3(0.,.6666667,.3333333))*6.-3.)-1.,.0,1.);
 dye=dye*dye*(3.-2.*dye)*.869+.079;
 float pulse1=pow(.522+.457*sin(137.*height+ash.g*4.47+t*.86),4.);
 float start=smoothstep(.054,.155,x)*smoothstep(.106,.533,t);
 col=vec3(.012,.017,.077)+vec3(.124,.177,.28)*(ash.g+.37*ash.r);
 col+=dye*delta*start*(.482+.45*ash.g+.255*pulse1);
 col+=glitter(UV*.821+.062,t)*.749;
 col+=vec3(.662,.81,.948)*gs(r*6.)*(.634+.21*strike);
 alpha=.939-.33*cool;
"""
var plate: Sprite2D
var lens: Sprite2D
var quick := false
var focus := Vector2.ZERO
var clock := .0
var rise := .0
var rest := .0
var s := 1.
var turn := .0
var wide := .0
var unlink := .0
func _build() -> void:
	match kind:
		"the_sealed_throne":environment(VIOLET,ECLIPSE,bank.iv_cirrus)
		"child_of_the_stars":environment(GOLD,CRADLE,bank.iv_cirrus,bank.iv_confluence)
		"reflect":environment(ICE,TIDAL,bank.iv_cirrus,bank.iv_aurora)
		"spectrum_shift":environment(ICE,PRISMATIC,bank.iv_cirrus)
	quick=is_trigger or is_deferred
	if kind=="child_of_the_stars" or kind=="reflect":
		lens=LENS.new()
		if kind=="reflect":lens.install(self,0,bank.iv_cirrus,bank.iv_aurora)
		else:lens.install(self,1,bank.iv_cirrus,bank.iv_confluence)
	if kind!="child_of_the_stars":
		plate=POLISH.new()
		plate.install(self,kind!="spectrum_shift")
func _tick() -> void:
	clock=t*(1.923 if quick else 1.)
	rise=smoothstep(.0,.252,clock)
	rest=1.-finish
	s=size_k*(.495 if quick else 1.)
	power=maxf(beats("trigger",.451),maxf(beats("power",.73),beats("block",.628)))
	var phase := fposmod(.012+1.4*clock,1.949)-.433
	match kind:
		"the_sealed_throne":
			focus=Vector2(0.,-299.)
			if tier==0:focus=hero()+Vector2(67.,-24.)
			if quick:focus=Vector2(-162.,-328.)
			unlink=smoothstep(.27,.928,clock)
			var p := focus+Vector2.DOWN*((111.+59.*(1.-rise)+56.*unlink)*s if not quick else .0)
			if quick:p+=Vector2(0.,-27.*rise)
			var amount := 68.*s*rise*(1.-.46*unlink)
			plate.pose(bank.iv_lock,p,Vector2.ONE*amount,-.401*(1.-rise)+1.257*unlink,rest*(1.-smoothstep(.43,1.04,clock)),phase,1.06,power,GOLD)
			emitter(focus+Vector2.UP*101.*s)
		"child_of_the_stars":
			focus=wall(.362,.27)+Vector2(0.,-16.*sin(clock*2.541))
			if quick:focus=Vector2(-163.,-185.)
			var r := (91.+3.91*sin(6.31*clock))*rise*s
			lens.pose(focus,Vector2.ONE*r,.0,clock,power,rest)
			emitter(focus)
		"reflect":
			focus=Vector2(219.,-261.)+Vector2(7.*sin(4.73*clock),17.*cos(clock*4.07))
			if quick:focus=Vector2(184.,-264.)
			turn=.147*cos(clock*4.653)
			var swivel := -.69+1.047*smoothstep(.018,.57,clock)-.592*smoothstep(.718,1.128,clock)
			var gate := smoothstep(.0,.15,ready_at("block")) if not quick else rise
			wide=162.*cos(swivel)*s*rise
			var frame := Vector2(wide,189.*s*rise)
			lens.pose(focus,frame*Vector2(.657,.691),turn,clock,power,gate*rest)
			plate.pose(bank.iv_speculum,focus,frame,turn,rest*gate,phase,.872,power,ICE)
			emitter(focus)
		"spectrum_shift":
			focus=wall(.338,.249)+Vector2(0.,16.*sin(clock*3.79))
			if quick:focus=Vector2(164.,-242.)
			var tilt := smoothstep(.079,1.322,clock)
			var i := clampi(roundi(8.*tilt),0,8)
			turn=-.116+.152*sin(4.151*clock)
			plate.pose(bank["iv_flint%02d"%i],focus,Vector2(165.,153.5)*s*rise,turn,rest*rise,phase,.917,power,WHITE,-.61)
			emitter(focus+Vector2.DOWN*21.*s)
func _distant() -> void:
	if kind=="the_sealed_throne":
		var p := focus+Vector2.DOWN*(1.-rise)*75.
		picture(rear,bank.iv_cathedra,p,Vector2(295.,310.)*s,.0,rise*rest)
		picture(rear,gradient,p-Vector2(0.,147.)*s,Vector2.ONE*131.*s,.0,.54*rest,VIOLET)
	elif kind=="child_of_the_stars":
		for j in range(24+tier*21):
			var a := t*.723+j*G
			var p := focus+(Vector2.from_angle(a)*Vector2(274.,117.)*(.54+.53*fposmod(j*.421,1.))).rotated(-.22)*s
			picture(rear,gradient,p,Vector2.ONE*(5.+j%9)*s,.0,.39+.32*sin(j+t),GOLD if j%3 else VIOLET)
func _draw() -> void:
	match kind:
		"the_sealed_throne":_throne()
		"child_of_the_stars":_star()
		"reflect":_mirror()
		"spectrum_shift":_split()
func _throne() -> void:
	if quick:
		afterimage("trigger",HAND,GOLD,focus,.538)
		glint(focus+Vector2.UP*28.,45.*s,VIOLET,rest*rise)
		return
	if tier==0:picture(self,bank.iv_cathedra,focus,Vector2(217.,228.)*s,.0,.926*rise*rest)
	var lock := focus+Vector2.DOWN*(111.+59.*(1.-rise)+56.*unlink)*s
	for j in range(4):
		var side := -1. if j%2==0 else 1.
		var high := j<2
		var anchor := focus+Vector2((187.+(1.-rise)*116.)*side,-131. if high else 213.)*s
		var d := lock-anchor
		var n := 12 if high else 8
		for i in range(n):
			var f := float(i)/n
			var bend := 42.*sin(PI*f)+(.0 if high else 10.*sin(f*6.28))
			var fly := smoothstep(.0,1.,unlink*1.56-.428*(1.-f))
			var off := Vector2(side*(171.+55.*sin(i*G)),190.*fly-116.*cos(i*G))
			var a := d.angle()+fly*(2.14*i)*side
			var q := anchor+d*f+Vector2.DOWN*bend*s+off*fly*s
			if tier>0 and (q-Vector2(0.,-248.)).length()<91.:continue
			picture(self,bank["iv_link"+str(i%2)],q,Vector2(21.,13.53)*s,a,rise*(1.-fly))
	if sig.has("power"):
		var energy := sin(PI*unlink)
		glint(lock,84.*s,GOLD,energy,.24)
		sparks(lock,clock-.428,VIOLET,154.*s,-1.52,.84,13,4.9)
		glint(focus+Vector2.UP*144.*s,(38.+49.*energy)*s,VIOLET,rise*rest,.382)
	motes(focus,Vector2(239.,186.)*s,GOLD,rest*.81)
func _star() -> void:
	if quick:
		for i in range(mini(6,int(sig.get("trigger",1)))):
			var end := Vector2(-76.,-91.+i*14.)
			trail(focus,focus+Vector2(-71.+i*13.,48.),end+Vector2(-127.,79.),end,(t-i*.027)*1.97,GOLD,12.,rest)
		light(HEART,Vector2(167.,139.),ICE,.308*rest)
		return
	var a := -.24
	var r := 217.*s*rise
	# Near dust crosses the luminous limb while the rear star field stays
	# behind the globe. Individual knots orbit at different angular speeds.
	for j in range(48+tier*23):
		var phi := 1.617*t+j*G+.31*sin(j*2.174)
		if sin(phi)<.0:continue
		var k := .657+.437*fposmod(.751*j,1.)
		var q := focus+(Vector2.from_angle(phi)*Vector2(r,r*.393)*k).rotated(a)
		var opacity := (.52+.461*sin(phi))*rise*rest
		var color := GOLD if j%4 else VIOLET
		light(q,Vector2(11.+j%8,3.)*s,color,opacity,a)
		if j%8==0:glint(q,19.*s,IVORY,opacity,.31)
	for i in range(4):
		var v := clock*1.43+1.571*i
		var p := focus+(Vector2.from_angle(v)*Vector2(r,r*.482)).rotated(a)
		if (p-focus).length()<88.*s and sin(v)<.0:continue
		glint(p,39.*s,IVORY,rest*rise,.491)
	glint(focus+Vector2(-62.,-61.)*s,56.*s,IVORY,rest*rise,-.322)
func _mirror() -> void:
	var k := smoothstep(.0,.17,ready_at("block")) if not quick else rise
	var glint_pos := focus+Vector2(-.24*wide,148.*s*sin(clock*4.76)).rotated(turn)
	glint(glint_pos,54.*s,ICE,k*rest,.117)
	if quick:
		flash_ray(focus,focus+Vector2(284.,-117.),WHITE,75.*s,sin(PI*clampf(t/.722,.0,1.)),bank.prismbeam)
		return
	picture(self,CAUSTIC,Vector2(focus.x,-26.),Vector2(211.,36.)*s,.0,rest)
	motes(focus,Vector2(179.,221.)*s,ICE,k*rest,.817)
func _split() -> void:
	var heart := focus+Vector2(16.,26.)*s
	var white := focus+Vector2(-86.,17.)*s
	var spread := smoothstep(.112,.471,clock)
	var from := HAND if quick else wall(.021,.181)
	streak(from,white,22.*s,WHITE,rest*rise)
	glint(white,46.*s,IVORY,rest*rise,.342)
	for j in range(17):
		var f := j/16.
		var angle := -.042+.538*(f-.5)+turn*.082
		var hue := Color.from_hsv(f*.76,.688,1.)
		var axis := Vector2.from_angle(angle)
		var reach := (231. if quick else 708.)*(.931+.076*sin(f*6.28+clock*3.2))
		var tip := heart+axis*reach*spread*s
		streak(heart,tip,(20.+11.*sin(PI*f))*s,hue,.396*spread*rest)
		if j%4==0:glint(tip,18.*s,hue,.726*spread*rest,angle)
	if quick:afterimage("trigger",HAND,ICE,focus,.58)
	else:motes(focus,Vector2(191.,142.)*s,WHITE,rise*rest,-.8,28)

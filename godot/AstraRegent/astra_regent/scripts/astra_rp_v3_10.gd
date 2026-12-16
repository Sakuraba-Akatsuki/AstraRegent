extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const MOON := preload("res://astra_regent/vfx/rp_v2_moon.png")
const NIGHT := """
 vec4 city=texture(TEXTURE,UV*.821+.057+vec2(.023*t,.0));
 vec3 tint=mix(vec3(.021,.044,.113),vec3(.103,.479,.79),gs(r*2.9));
 float halo=gs((r-.157)*17.);
 col=tint+vec3(.13,.168,.336)*gas.g*gas.b+glitter(UV*.89+.036,t);
 col+=vec3(.344,.516,.679)*halo;
 col=mix(col,city.rgb*vec3(.126,.427,.611),.91*city.a);
 col+=vec3(.51,.76,.92)*strike*gs(pos.y*12.)*gs(pos.x*4.);
 alpha=.91-.33*cool;
"""
const TRANSCEND := """
 vec4 land=texture(TEXTURE,UV*.873+vec2(.037,.046));
 float tide=gs(r*3.6);
 float flute=pow(.48+.46*cos(31.*a+gas.g*2.-t*.43),6.);
 col=vec3(.063,.036,.168)+vec3(.432,.207,.44)*gas.b+.74*glitter(UV,t);
 col+=vec3(.963,.611,.266)*tide*(.714+.674*flute);
 col=mix(col,land.rgb*vec3(.756,.579,.924),land.a*.81);
 col+=vec3(1.,.617,.084)*glitter(UV*.617+vec2(.073,.23*t),t)*2.21;
 alpha=.97-.39*cool;
"""
const FOUNDRY := """
 vec2 k=UV*.881+.091+vec2(.013*t,-.074*t);
 float smoke=pow(.67*gas.b+.41*gas.g,2.);
 col=vec3(.069,.031,.046)+vec3(.248,.048,.036)*smoke;
 vec4 vol=texture(TEXTURE,clamp(vec2(.5)+pos*vec2(.67,1.21)+gust*.059+vec2(.0,.076*t),vec2(.0),vec2(1.)));
 col=mix(col,vol.rgb,vol.a*.81);
 col+=vec3(.68,.22,.056)*gs(r*3.43)*(.66+.59*strike);
 col+=vec3(1.,.571,.167)*glitter(UV*.74+vec2(.0,.143*t),t)*1.86;
 alpha=.96-.36*cool;
"""
const HALL := """
 vec4 room=texture(TEXTURE,UV*.771+.142+vec2(.0,.04*t));
 float sun=gs(length(pos*vec2(.6,1.))*2.92);
 float shine=pow(.51+.47*cos(67.*(pos.x+.45*pos.y)+gas.r*7.21),6.);
 col=mix(vec3(.056,.017,.084)+.13*gas.r,room.rgb*vec3(.913,.673,.494),room.a*.691);
 col+=vec3(.714,.436,.186)*(sun+.28*shine)+glitter(UV*.87+.064,t)*.61;
 alpha=.924-.31*cool;
"""
var scale_amt := 1.
var open := 0.
var fade := 0.
var point := Vector2.ZERO
var tick := 0.
func _build() -> void:
	match kind:
		"parry": environment(ICE,NIGHT,bank.citadel)
		"sword_sage": environment(GOLD,TRANSCEND,bank.peaks)
		"furnace": environment(HOT,FOUNDRY,bank.furnace)
		"arsenal": environment(GOLD,HALL,bank.chapel)
func _tick() -> void:
	var quick := is_trigger or is_deferred
	scale_amt=size_k*(.61 if quick else 1.)
	open=smoothstep(.0,.133 if quick else .281,t)
	fade=1.-finish
	point=wall(.251,.242)
	if kind=="furnace":point=wall(.354,.271)
	elif kind=="sword_sage":point=wall(.345,.247)
	tick=t*(1.76 if quick else 1.)
	power=maxf(beats("power",.67),beats("trigger",.53))
	emitter(point)
func _distant() -> void:
	match kind:
		"parry":
			picture(rear,MOON,point,Vector2.ONE*141.*scale_amt,-.16+.096*t,fade)
		"sword_sage":
			for j in range(8+6*tier):
				var u := fposmod(j*.633+t*(.218+.054*sin(j)),1.)
				var loc := wall(fposmod(j*.377+.014*t,1.),.51-u*.49)
				var r := (9.+j%5*4.)*size_k
				picture(rear,gradient,loc,Vector2.ONE*4.7*r,.0,.494*sin(PI*u),GOLD)
				picture(rear,bank.lantern,loc,Vector2(r,r*1.55),.11*sin(4.*t+j),sin(PI*u))
		"furnace":
			for i in [-1.,1.]:
				var side: float=i
				for j in range(8):
					var pos := point+Vector2(76.*side,-85.-j*34.)
					rear.draw_set_transform(pos,.073*side,Vector2(.31+.34*(j%2),1.))
					rear.draw_arc(Vector2.ZERO,21.,.0,TAU,20,Color("733d21"),7.,true)
					rear.draw_arc(Vector2.ZERO,22.,.14,2.81,13,GOLD,2.,true)
					rear.draw_set_transform(Vector2.ZERO)
		"arsenal":
			for i in [-1.,1.]:
				var side: float=i
				var p := HEART+Vector2(side*(312.-62.*open),-53.)
				picture(rear,bank.rack,p,Vector2(139.,221.)*scale_amt,.096*side,open)
func _draw() -> void:
	match kind:
		"parry": _cross()
		"sword_sage": _echo()
		"furnace": _kiln()
		"arsenal": _rack()
func _cross() -> void:
	var q := hero()+Vector2(32.,-31.)
	var f := smoothstep(.0,.284,tick)
	for i in [-1.,1.]:
		var side: float=i
		var angle := side*(.18+.65*f+.11*power)
		var center := q+Vector2(side*(1.-f)*152.,0.)
		var size := Vector2(51.,175.)*scale_amt
		light(center,Vector2(104.,201.)*scale_amt,ICE,.58*open,angle)
		picture(self,BLADE,center,size,angle,open,IVORY if i>0. else ICE)
		glint(center+Vector2.UP.rotated(angle)*154.*scale_amt,37.*scale_amt,IVORY,open)
	var age := tick-.191
	var reach := (112.+137.*smoothstep(.0,.49,age))*scale_amt
	picture(self,bank.wave,q,Vector2(reach,reach*.69),.13,fade_at(age,.64),ICE)
	crest(q,open*fade,1.26)
	sparks(q,age,ICE,168.*scale_amt,-1.314,.94,8,5.)
func _echo() -> void:
	if is_trigger or is_deferred:
		for i in range(3):
			var u := smoothstep(.0,.69,t-.056*i)
			var q := hero()+Vector2(-79.+84.*i,35.-161.*u)
			icon("swordfire",q,26.*size_k,.39*(i-1),sin(PI*u))
		glint(hero(),57.*size_k,GOLD,sin(PI*open)*fade)
		return
	var take := smoothstep(.52,1.08,t)
	for j in range(-3,4):
		var a := .319*j*open*(1.-take)
		var q := HEART+Vector2((67.+22.*open)*j,-191.+16.*j*j)
		var p := q.lerp(point,take)+Vector2(0.,33.*(1.-open))
		picture(self,gradient,p,Vector2(78.,206.)*scale_amt,a,.681*fade,IVORY)
		icon("swordfire",p,47.*scale_amt,a,open*(1.-.91*take))
		glint(p+Vector2.UP.rotated(a)*139.*scale_amt,29.*scale_amt,GOLD,open*fade)
	var center := point+Vector2.DOWN*17.
	picture(self,BLADE,center,Vector2(48.,161.)*scale_amt,.14*(1.-take),take*fade)
	glint(center,117.*scale_amt,IVORY,sin(PI*take),.23)
func _kiln() -> void:
	var k := smoothstep(.0,.24,tick)
	var pos := point-Vector2(0.,5.)
	var basin := HAND+Vector2(143.,99.)
	if is_trigger or is_deferred:
		pos=Vector2(-191.,-198.)
		basin=Vector2(-191.,-39.)
	var r := 131.*scale_amt*open
	var tap := (1.-smoothstep(.711,1.29,tick))*smoothstep(.13,.351,tick)
	light(pos,Vector2(233.,244.)*scale_amt,HOT,.734*open)
	icon("kiln",pos,r,.0,1.-.734*finish)
	icon("furnace",pos-Vector2(0.,17.),r*.51,-.29,.92)
	glint(pos,46.*scale_amt,GOLD,(.71+.29*sin(t*12.))*fade)
	var start := pos+Vector2.DOWN*r*.52
	var end := start.lerp(basin,tap)
	if tap>.0:
		flash_ray(start,end,WHITE,39.*scale_amt,tap,bank.torrent)
		streak(start,end,21.*scale_amt,HOT,tap)
	if tap>.61:
		sparks(basin,tick-.286,GOLD,127.*scale_amt,-1.54,.79)
		picture(self,FAULT,basin,Vector2(124.,31.)*scale_amt,.0,tap)
		glint(basin,57.*scale_amt,IVORY,tap,.19)
func _rack() -> void:
	for j in [-1.,1.]:
		if is_trigger and j<0.:
			continue
		var side: float=j
		var x := 241.-(21. if is_trigger else 0.)
		var p := HEART+Vector2(side*x,-36.-22.*open)
		if is_trigger:p.y-=134.
		if not is_instance_valid(rear):
			icon("rack",p,127.*scale_amt,.127*side,open)
		for i in range(3):
			var show := smoothstep(.0,.39,tick-.076*i)*(1.-finish)
			var q := p+Vector2(side*(i-1)*54.,41.-92.*show)*scale_amt
			var a := side*(.081+.164*i)
			icon("swordfire",q,(37.+i*3.)*scale_amt,a,show)
			glint(q+Vector2.UP.rotated(a)*121.*scale_amt,41.*scale_amt,GOLD,show,.04)
		light(p,Vector2(134.,189.)*scale_amt,GOLD,.31*fade)
	if is_trigger:afterimage("trigger",HAND,GOLD,Vector2(218.,-356.),.565)

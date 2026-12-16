extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const SPACE := """
 vec2 drift=turn(.215*t)*pos*vec2(.791,1.94);
 vec2 k=turn(-.426*t)*drift;
 vec4 nebula=texture(TEXTURE,clamp(.5+k*.684,vec2(.0),vec2(1.)));
 float depth=length(drift);
 float spiral=cos(.623*atan(drift.y,drift.x+.001)+7.2*r-1.4*t+gas.b);
 col=vec3(.018,.035,.102)+vec3(.08,.317,.34)*gas.b*gas.g;
 col+=nebula.rgb*nebula.a*vec3(.63,.936,.987);
 col+=vec3(.038,.174,.337)*spiral*spiral*gs((depth-.24)*5.);
 col+=vec3(.067,.73,.793)*gs((r-.142)*21.);
 col+=glitter(UV*.82+.093+pos*gs(r*3.)*.16,t);
 alpha=.94-.266*cool;
"""
const CRIB := """
 vec2 k=UV*.851+.077+gust*.071;
 vec3 horizon=texture(clouds,k+vec2(.023,-.061)*t).rbg;
 vec3 blue=vec3(.044,.121,.297)+vec3(.112,.237,.463)*gas.r;
 vec3 lilac=vec3(.38,.184,.473);
 col=mix(blue,lilac,smoothstep(.13,.49,uv.y));
 col+=vec3(.427,.22,.347)*pow(max(.01,horizon.g+.36*gas.g),2.1);
 col+=glitter(UV*.89+.04,t)*1.43;
 col+=vec3(.997,.51,.189)*gs(r*4.1)*.91;
 alpha=.837-.33*cool;
"""
const GLASS := """
 vec2 q=pos*vec2(1.21,.79);
 float radial=length(q);
 float wave=pow(.5+.49*sin(61.*radial-11.*t+gas.g*2.),4.);
 col=vec3(.016,.046,.136)+vec3(.07,.343,.57)*gas.g*gas.b;
 col+=vec3(.239,.573,.627)*wave*gs(r*2.13)*(.54+.34*strike);
 col+=vec3(.36,.78,.91)*gs(radial*6.41)+glitter(UV,t)*.652;
 alpha=.812-.23*cool;
"""
const CHROMA := """
 vec4 panels=texture(TEXTURE,UV*.93+.04);
 col=mix(vec3(.121,.151,.253),panels.rgb*vec3(.388,.347,.536),panels.a);
 vec2 dir=vec2(pos.x,pos.y+pos.x*.08);
 float gate=smoothstep(-.02,.119,dir.x);
 float hz=dir.y/max(.09,dir.x);
 vec3 hue=vec3(.55)+.46*cos(7.4*hz+vec3(.62,2.71,4.81));
 float rays=pow(.51+.45*sin(114.*hz+gas.g*4.+t),3.);
 col+=hue*gs(hz*2.85)*gate*(.46+.35*rays);
 col+=glitter(UV*.893+.042,t)*.87+vec3(.41,.507,.71)*gs(r*3.73);
 alpha=.873-.35*cool;
"""
var site := Vector2.ZERO
var s := 1.
var age := 0.
var fade := 0.
var growth := .0
var quick := false
func _build() -> void:
	match kind:
		"genesis": environment(MINT,SPACE,bank.spiral)
		"child_of_the_stars": environment(IVORY,CRIB)
		"reflect": environment(ICE,GLASS)
		"spectrum_shift": environment(WHITE,CHROMA,bank.chapel)
func _tick() -> void:
	quick=is_trigger or is_deferred
	s=size_k*(.47 if quick else 1.)
	fade=1.-finish
	age=t*(1.731 if quick else 1.)
	growth=smoothstep(.0,.274,age)
	site=wall(.343,.242)
	if kind=="reflect":site=hero()+Vector2(17.,14.)
	if kind=="spectrum_shift":site=wall(.338,.269)
	if quick:site=Vector2(-168.,-254.) if kind=="child_of_the_stars" else HAND+Vector2(83.,-96.)
	if quick and kind=="genesis":site=Vector2(-181.,-371.)
	emitter(site)
	power=maxf(beats("trigger"),beats("power"))
func _distant() -> void:
	if kind=="child_of_the_stars":
		for j in range(5+tier*4):
			var f := fposmod(j*.618+.161*t,1.)
			var at := wall(fposmod(j*.463+.013*t,1.),.512-.46*f)
			var r := 8.+3.*(j%6)
			picture(rear,gradient,at,Vector2.ONE*r*5.,.0,.61*sin(PI*f),GOLD)
			picture(rear,bank.lantern,at,Vector2(r,r*1.54),.1*sin(j+t),sin(PI*f))
func _draw() -> void:
	match kind:
		"genesis": _world()
		"child_of_the_stars": _child()
		"reflect": _mirror()
		"spectrum_shift": _spectrum()
func _world() -> void:
	var r := 146.*s*(.59+.41*growth)
	var p := site+Vector2.UP*(21.*sin(age*2.711))*s
	var rotation := -.22+.076*sin(age*2.174)
	light(p,Vector2.ONE*r*2.21,MINT,.74*fade)
	if not is_instance_valid(rear):disc(self,bank.spiral,p,Vector2(221.,94.)*s,age*.97,rotation,fade)
	for i in range(2):
		var angle := 3.37*age+i*PI
		var moon := p+(Vector2.from_angle(angle)*Vector2(r*1.51,r*.42)).rotated(rotation)
		if sin(angle)<0.:glint(moon,31.*s,IVORY,fade)
	icon("ocean",p,r,-.216*age,growth)
	for j in range(29):
		var a := .024+PI*j/28.
		var loc := p+(Vector2.from_angle(a)*Vector2(r*1.51,r*.42)).rotated(rotation)
		light(loc,Vector2(27.,6.)*s,MINT,fade*.644,rotation)
	for i in range(2):
		var angle := 3.37*age+i*PI
		var moon := p+(Vector2.from_angle(angle)*Vector2(r*1.51,r*.42)).rotated(rotation)
		if sin(angle)>=0.:glint(moon,41.*s,IVORY,fade)
	glint(p+Vector2(.64,-.73)*r,61.*s,IVORY,fade,.13)
	if quick:
		var v := smoothstep(.0,.61,t)
		trail(p,p+Vector2(-91.,48.),Vector2(-269.,-83.),Vector2(-51.,-56.),v,IVORY,15.,fade)
	else:motes(p,Vector2(221.,137.)*s,ICE,fade,1.23,25)
func _child() -> void:
	var r := 141.*s*growth
	var p := site+Vector2(0.,13.*sin(age*3.82))
	var star := p+Vector2(9.,-21.+18.*sin(5.*age))*s
	light(p,Vector2.ONE*r*2.51,GOLD,fade*.47)
	icon("crescent",p,r,-.268+.113*sin(3.*age),fade)
	icon("flare",star,r*.71,age*.346,fade)
	glint(star,61.*s,IVORY,fade,.246)
	if quick:
		var n := mini(5,int(sig.get("trigger",1)))
		for i in range(n):
			var end := Vector2(-76.,-97.+i*14.)
			trail(star,star+Vector2(-111.+i*16.,53.),end+Vector2(-127.,93.),end,(t-i*.032)*1.928,GOLD,15.,fade)
		light(HEART,Vector2(246.,194.),ICE,.37*fade)
	else:
		motes(star,Vector2(176.,127.)*s,IVORY,fade,.831,31)
func _mirror() -> void:
	var swivel := sin(age*4.031)
	var p := site+Vector2(11.*sin(4.8*age),.0)
	var width := (97.+38.*swivel)*s*growth
	var gate := smoothstep(.0,.16,ready_at("block")) if not quick else growth
	light(p,Vector2(217.,336.)*s,ICE,.46*fade)
	picture(self,bank.mirror,p,Vector2(width,198.*s),.144*swivel,gate)
	for i in range(3):
		var f := fposmod(.31*i+age*.73,1.)
		disc(self,bank.wave,p,Vector2(width*.71,158.*s)*f,.0,.144*swivel,sin(f*PI)*.91*gate,ICE)
	var shimmer := p+Vector2(width*(.14+.4*cos(age*5.)),175.*s*sin(age*5.23))
	glint(shimmer,43.*s,WHITE,gate)
	if quick:
		flash_ray(p,p+Vector2(273.,-137.),WHITE,88.*s,sin(PI*clampf(t/.731,.0,1.)),bank.prismbeam)
	else:
		picture(self,CAUSTIC,Vector2(p.x,-28.),Vector2(226.,47.)*s,.0,fade)
func _spectrum() -> void:
	var q := site+Vector2(0.,17.*sin(age*4.37))
	var r := 119.*s*growth
	var theta := -.29+.31*sin(4.226*age)
	var f := smoothstep(.126,.46,age)
	for i in range(7):
		var a := theta*.34+(i-3.)*.118
		var hue := Color.from_hsv(i*.114,.711,1.)
		var dir := Vector2.from_angle(a)
		var target_pos := q+dir*(423.+66.*sin(age*5.+i))*s
		streak(q, target_pos, 36.*s,hue,f*fade*.791)
		glint(target_pos,29.*s,hue,f*fade,a)
	flash_ray(q,q+Vector2.RIGHT*492.*s,WHITE,186.*s,.711*f,bank.prismbeam)
	streak(HAND,q,22.*s,WHITE,fade)
	icon("prism",q,r,theta,fade)
	glint(q+Vector2(46.,-27.)*s,51.*s,WHITE,fade,.719)
	if quick:afterimage("trigger",HAND,ICE,q,.583)

extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
# The receiver is a visual aim point. No card face, player list, or choice is
# read here. An arrival requires the corresponding event from the game.
const WORKS := """
 vec2 q=clamp(.5+pos*vec2(.73,1.26)+vec2(.0,.08*t)+.027*gust,vec2(0.),vec2(1.));
 vec4 fire=texture(TEXTURE,q);
 col=vec3(.054,.027,.068)+vec3(.208,.067,.018)*gas.b*gas.r;
 col=mix(col,fire.rgb*vec3(.836,.539,.417),fire.a*.74);
 col+=glitter(UV*.71+vec2(.12,.21*t),t)*vec3(1.,.64,.22);
 col+=vec3(.959,.439,.143)*gs(r*3.63)*(.61+.77*strike);
 alpha=.946-.37*cool;
"""
const HEAVEN := """
 vec2 center=vec2(.5)+turn(.24-.21*t)*pos*vec2(.641,1.026)+.013*gust;
 vec4 dust=texture(TEXTURE,clamp(center,vec2(.001),vec2(.999)));
 col=vec3(.018,.027,.106)+vec3(.16,.253,.46)*gas.b*gas.g;
 col+=dust.rgb*vec3(.71,.615,.98)*dust.a+glitter(UV*.91+.046,t);
 col+=vec3(.112,.498,.998)*gs((r-.177)*12.)*(.68+.48*strike);
 alpha=.976-.371*cool;
"""
const FESTIVAL := """
 vec4 terrace=texture(TEXTURE,UV*.84+.054+vec2(.032*t,.0));
 vec3 sky=vec3(.144,.037,.103)+gas.r*vec3(.351,.123,.173);
 col=mix(sky,terrace.rgb*vec3(.96,.741,.851),.634*terrace.a);
 col+=vec3(1.,.476,.173)*gs(r*2.7)*(.394+.38*strike);
 col+=glitter(UV*.86+vec2(.11,.066*t),t)*vec3(1.,.736,.389);
 alpha=.91-.36*cool;
"""
const CONSERVATORY := """
 vec4 leaves=texture(TEXTURE,UV*.84+vec2(.072,.05)+gust*.019);
 float rods=pow(.51+.473*cos(66.*(pos.x+pos.y*.55)+4.3*gas.g-t*1.61),6.);
 vec3 light=vec3(.736,.618,.271)*gs(r*2.73)*(.52+rods);
 col=mix(vec3(.018,.067,.071)+gas.g*vec3(.119,.362,.261)+light,leaves.rgb,leaves.a*.76);
 col+=glitter(UV*.832+vec2(.073,.14*t),t)*vec3(.976,.924,.529);
 alpha=.842-.34*cool;
"""
const HALL := """
 vec4 glass=texture(TEXTURE,UV*.762+vec2(.096,.107-.033*t));
 col=mix(vec3(.043,.019,.079)+gas.b*vec3(.142,.074,.144),glass.rgb*vec3(.421,.316,.541),.91*glass.a);
 col+=vec3(.839,.526,.183)*gs(r*3.31)*(.449+.19*strike);
 col+=glitter(UV*.85+.052,t)*vec3(.96,.611,.31);
 alpha=.927-.35*cool;
"""
var center := Vector2.ZERO
var receiver := Vector2.ZERO
var quick := false
var play_time := .0
var fade := 1.
var size := .0
func _build() -> void:
	match kind:
		"hammer_time": environment(HOT,WORKS,bank.furnace)
		"constellation": environment(ICE,HEAVEN,bank.web)
		"largesse": environment(ROSE,FESTIVAL,bank.terrace)
		"tutor": environment(MINT,CONSERVATORY,bank.bower)
		"plot": environment(GOLD,HALL,bank.chapel)
func _tick() -> void:
	quick=is_trigger or is_deferred
	play_time=t*(1.77 if quick else 1.)
	size=size_k*(.48 if quick else 1.)*smoothstep(.0,.194,play_time)
	fade=1.-finish
	receiver=target
	power=maxf(beats("trigger",.44),beats("deferred",.41))
	center=HAND+Vector2(142.,-92.)
	match kind:
		"hammer_time":
			center=HAND+Vector2(204.,-172.)
			power=maxf(power,fade_at(play_time,.342,.331))
		"constellation":
			center=HAND.lerp(receiver,.476)+Vector2.UP*213.
			center.y=clampf(center.y,-411.,-284.)
			power=maxf(beats("energy",.36),maxf(beats("draw",.47),beats("block",.41)))
		"largesse":
			center=HAND.lerp(receiver,.56)+Vector2.UP*149.
			power=beats("generate",.537)
		"tutor":
			center=hero()+Vector2(31.,-23.)
			power=beats("draw",.42)
		"plot":center=hero()+Vector2(44.,-11.)
	if quick:center=HAND+Vector2(108.,-31.)
	emitter(center)
func _distant() -> void:
	match kind:
		"hammer_time":
			for j in range(5):
				var q := wall(.031+.235*j,.117+.121*(j%2)+.051*cos(j*4.64))
				var r := (179.+69.*sin(1.59*j+1.44))*size_k
				var a := t*(.413 if j%2==0 else -.536)
				picture(rear,bank.rotor,q,Vector2.ONE*r,a,.29*fade,Color("b37042"))
		"constellation":
			for x in [.088,.914]:
				picture(rear,bank.window,wall(x,.314),Vector2(214.,317.),.0,.39*fade,Color("94b5fe"))
		"largesse":
			for j in range(10):
				var u := (j+.41)/10.
				var h := .114+.107*absf(sin(6.28*u))
				var end := wall(u,h)+Vector2(5.*sin(t*5.+j),0.)
				var r := (23.+j%4*6.)*size_k
				rear.draw_line(wall(u,.04),end,Color(GOLD,.44),1.54,true)
				picture(rear,gradient,end,Vector2.ONE*r*4.,.0,.64,GOLD)
				picture(rear,bank.lamp,end,Vector2(r,r*1.44),.098*sin(t*5.+j),.947)
		"plot":
			for j in range(3):
				var q := wall(.074+.413*j,.131)
				picture(rear,gradient,q,Vector2(196.,138.),.0,.73,GOLD)
				picture(rear,bank.chandelier,q,Vector2(133.,91.),.051*sin(t*3.+j),fade*.843)
func _draw() -> void:
	if size<.015:return
	match kind:
		"hammer_time": _forge()
		"constellation": _star_chart()
		"largesse": _gift()
		"tutor": _lesson()
		"plot": _council()
func _forge() -> void:
	var hit_time := play_time-.331
	var strike := smoothstep(.045,.331,play_time)-.421*smoothstep(.01,.277,hit_time)+.154*smoothstep(.28,.623,hit_time)
	var p := center+Vector2.DOWN*47.*size
	var ring := 186.*size
	icon("rotor",p+Vector2.UP*54.*size,ring,play_time*1.14,fade*.62)
	light(p,Vector2(259.,156.)*size,HOT,.634*fade)
	icon("anvil",p+Vector2.DOWN*52.*size,132.*size,.0,fade)
	for j in range(2):
		var side := -1. if j==0 else 1.
		var a := side*(.213+.568*strike)
		var q := p+Vector2(side*(116.-49.*strike),-157.+92.*strike)*size
		var head := q+(Vector2.UP*57.*size).rotated(a)
		icon("hammer",head,69.*size,a,fade,IVORY if j==0 else Color("96dcff"))
		if hit_time>.0:sparks(p+Vector2(side*43.,-6.)*size,hit_time,HOT,191.*size,-1.571+side*.83,fade,j,1.96)
	streak(p-Vector2(214.,0.)*size,p+Vector2(214.,0.)*size,47.*size,GOLD,power*.97)
	glint(p,(31.+62.*power)*size,GOLD,power,-.076)
	if quick:afterimage("trigger",HAND,GOLD,p,.56)
func _star_chart() -> void:
	var r := 174.*size
	var tilt := -.14+.213*t
	light(center,Vector2.ONE*r*1.63,BLUE,fade*.88)
	icon("skymap",center,r,tilt,fade)
	icon("wyvern",center,r*.79,-.091+.052*sin(t*6.),fade)
	var points := [Vector2(-.61,.63),Vector2(-.35,.06),Vector2(-.29,-.34),Vector2(-.67,-.64),Vector2(.19,-.946),Vector2(.643,-.592),Vector2(.937,-.099),Vector2(.531,.594),Vector2(.06,.81)]
	var prev := center
	for j in range(points.size()):
		var v: Vector2=points[j]
		var pos := center+v.rotated(tilt)*r
		var u := smoothstep(.0,.152,t-j*.052)
		if j>0:streak(prev,prev.lerp(pos,u),size*5.6,ICE,fade*.617)
		glint(pos,(21.+5.*sin(j+t*6.3))*size,GOLD if j%3==0 else ICE,u*fade,.36*t)
		prev=pos
	motes(center,Vector2.ONE*r*1.454,ICE,fade,.42,28)
	for i in range(3):
		var key: String=["energy","draw","block"][i]
		var hue: Color=[GOLD,Color("c6a5ff"),ICE][i]
		if not sig.has(key):continue
		var dt := ready_at(key)
		var arc := Vector2(81.-79.*i,-95.-63.*i)
		trail(center,center+arc,receiver+arc,receiver,dt*2.18,hue,19.*size,fade_at(dt,.604))
func _gift() -> void:
	var u := smoothstep(.033,1.029,t)
	var to := HAND.lerp(receiver,.875)
	var rise := Vector2.UP*228.
	var q := HAND.bezier_interpolate(HAND+rise,to+rise,to,u)
	var a := .216*sin(5.72*t)-.12
	var w := 129.*size
	var opened := smoothstep(.004,.382,ready_at("generate"))
	for j in range(2):
		var side := -1. if j==0 else 1.
		var c := q+Vector2(side*w*.56,-w*.16)
		var d := HAND+Vector2(side*63.,-132.)
		trail(HAND,d,c+Vector2(-93.,76.*side),c,.979,ROSE if j==0 else GOLD,12.*size,.78*fade*u,.84)
	light(q,Vector2.ONE*w*1.762,ROSE,fade*.79)
	icon("present",q,w,a,fade)
	if opened>.0:
		var prize := q+Vector2.UP*w*.65*opened
		icon("prismcard",prize,42.*size,.138,fade*opened)
		glint(prize,51.*size,GOLD,power,.42)
	var lid := q+(Vector2(.426,-.927)*w*opened).rotated(a)
	icon("bowknot",lid,w,a+opened*.53,fade)
	glint(lid+Vector2.UP*.431*w,32.*size,IVORY,fade,.473)
	motes(q,Vector2.ONE*w*1.426,GOLD,fade,1.41)
func _lesson() -> void:
	var k := smoothstep(.12,.651,t)
	var a := -.095+.097*sin(3.45*t)
	var q := center+Vector2(0.,27.)
	var pos := q+Vector2(19.+57.*k,-16.+8.2*sin(t*32.))*size
	var guide := q+Vector2(107.,28.)*size
	var mark := guide.lerp(receiver+Vector2.UP*64.,.841*smoothstep(.43,.812,t))
	light(q,Vector2(241.,124.)*size,GOLD,fade*.73)
	icon("ledger",q,148.*size,a,fade)
	icon("astrolabe",q+Vector2(-67.,-12.)*size,54.*size,a-t,fade*.883)
	icon("quill",pos+Vector2(58.,-93.)*size,71.*size,-.04+.09*sin(t*19.),fade)
	streak(q+Vector2(13.,-14.)*size,pos,15.*size,GOLD,fade)
	glint(pos,29.*size,IVORY,fade,.32)
	icon("bookmark",mark,28.*size,.092+.17*sin(t*4.),fade)
	if sig.has("draw"):
		glint(mark,76.*size,MINT,power,.338)
		afterimage("draw",receiver,GOLD,mark,.43)
func _council() -> void:
	var r := 219.*size
	var p := center+Vector2.DOWN*36.*size
	var board := p-Vector2(0.,19.)*size
	icon("council",p,r,.0,fade)
	disc(self,bank.skymap,board,Vector2(.693,.238)*r,play_time*.327,.0,.89*fade)
	disc(self,bank.spiral,board,Vector2(.62,.189)*r,-play_time*.961,.0,.803*fade,ICE)
	for j in range(2):
		var side := -1. if j==0 else 1.
		var dt := play_time-.392-.157*j
		var f := smoothstep(-.312,.0,dt)
		var foot := board+Vector2(.449*side,.083*side)*r
		var top := foot-Vector2(0.,.147+.457*(1.-f))*r
		light(foot,Vector2(.233,.074)*r,GOLD,fade*f)
		icon("pawn",top,.151*r,side*.231*(1.-f),fade,IVORY if j==0 else ICE)
		glint(foot,.177*r,tint,fade_at(dt,.339),-.11)
	var beam := 138.*size*smoothstep(.076,.529,play_time)
	light(board+Vector2.UP*(.48*beam),Vector2(44.*size,beam),GOLD,.48*fade)
	for j in range(5):
		var phi := j*G+t*1.53
		var loc := board+Vector2(44.*size*cos(phi),beam*(-.79+.169*sin(phi)))
		glint(loc,28.*size,ICE if j%2==0 else GOLD,fade,phi)
	if is_deferred:afterimage("deferred",HAND,GOLD,board,.57)

extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
# The local actor draws an invitation. Only confirmed effects may light
# the other end of the link. No hand, deck or player list is inspected.
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const ALLOY := """
 vec3 v=texture(TEXTURE,UV*.843+.056+gust*.034+vec2(.0,t*.011)).rgb;
 vec2 p=turn(-.084*sin(t*2.017))*pos;
 float thin=gs((p.y-.172+abs(p.x)*.131-.023*gust.x)*32.);
 float edge=gs((length(vec2(p.x,p.y-.091)*vec2(.83,1.416))-.214-.041*gust.x)*46.);
 float shoulder=gs((abs(p.x)+.371*p.y-.114)*9.15);
 float dust=pow(.672*v.g+.44*v.b+.319*gas.g,1.614);
 vec3 l=mix(vec3(.943,.213,.038),vec3(.029,.492,.929),smoothstep(-.08,.083,p.x+.047*gust.x));
 col=vec3(.029,.013,.066)+l*(.371*dust+shoulder*dust+.401*edge+.421*thin);
 col+=glitter(UV*.872+.041,t)*.768;
 col+=vec3(.926,.731,.442)*strike*(.438*shoulder+.566*thin+gs(r*4.711));
 alpha=.876-.387*cool;
"""
const CODEX := """
 vec2 p=turn(.13*sin(t*1.361))*pos;
 vec2 q=clamp(.5+p*.536+gust*.033,vec2(.0),vec2(1.));
 vec3 v=texture(TEXTURE,q).rgb;
 float light=gs((p.y+.173*sin(2.791*p.x+1.34*t)-.096*v.r)*6.134);
 float fold=gs((abs(p.x)+.493*p.y-.108-.061*gust.y)*19.);
 float fleck=pow(.491+.46*cos(a*12.+t*.83),7.)*gs(r*2.71);
 float dust=pow(.617*v.g+.264*v.b+.381*gas.g,1.34);
 col=vec3(.017,.019,.113)+vec3(.048,.25,.45)*gas.b;
 col+=mix(vec3(.073,.491,.462),vec3(.392,.077,.799),smoothstep(-.396,.391,p.x))*dust*(1.276*light+.518);
 col+=vec3(.89,.67,.263)*(.418*fold+.418*fleck+.64*gs(r*5.177))*dust;
 col+=glitter(q,t)*1.185;
 alpha=.841-.419*cool;
"""
var hub := Vector2.ZERO
var page := Vector2.ZERO
var pen := Vector2.ZERO
var crest_pos := Vector2.ZERO
var props: Array[Sprite2D]=[]
var quick := false
var fade := 1.
var w := .0
var time_k := .0
var lift := .0
var hammer := false
var first := -1.
func _build() -> void:
	hammer=kind=="hammer_time"
	quick=is_trigger or is_deferred
	environment(HOT if hammer else MINT,ALLOY if hammer else CODEX,bank.iv_cirrus)
	for j in range(3):
		var q := POLISH.new()
		q.install(self,true if hammer else j==0)
		props.append(q)
func _tick() -> void:
	time_k=t*(1.741 if quick else 1.)
	w=size_k*(.543 if quick else 1.)*smoothstep(.0,.177,time_k)
	fade=1.-finish
	power=maxf(beats("deferred",.538),beats("trigger",.556))
	if hammer:
		hub=Vector2(307.,-216.) if not quick else Vector2(203.,-126.)
		emitter(hub+Vector2.UP*104.*w)
		first=time_k-.377
		var impact := fade_at(first,.384)
		power=maxf(power,impact*.826)
		var bounce := .036*sin(first*32.)*impact
		props[0].pose(bank.vd_anvil,hub,Vector2(179.,123.291)*w,bounce,fade,1.471*time_k-.4,.852,power,IVORY)
		for j in range(2):
			var side := 2.*j-1.
			var drop := smoothstep(.065+j*.064,.377+j*.079,time_k)
			var recoil := smoothstep(.394+.081*j,.767+.081*j,time_k)
			var off := 1.-drop+.677*recoil
			var a := side*(.291+off*.784)
			var at := hub+Vector2(side*(71.+67.*off),-81.-off*187.)*w
			var p := at+Vector2.UP.rotated(a)*102.*w
			var shade := Color("84deff") if j else Color("ffb567")
			props[1+j].pose(bank.vd_mallet,p,Vector2(-side*86.,116.391)*w,a,fade,time_k*1.813-.29-j*.176,1.033,power,shade)
	else:
		hub=Vector2(306.,-192.) if not quick else Vector2(167.,-124.)
		hub+=Vector2.UP*11.*sin(4.865*t)
		emitter(hub+Vector2.UP*179.*w)
		power=maxf(power,beats("draw",.468))
		lift=smoothstep(.053,.476,time_k)
		var index := clampi(roundi(lift*6.),0,6)
		var spin := -.154*(1.-lift)-.037*sin(time_k*6.421)
		props[0].pose(bank["vd_atlas%02d"%index],hub,Vector2(221.,185.175)*w,spin,fade,time_k*1.063-.062,.817,power,IVORY)
		page=hub+Vector2(-89.,-6.)*w
		var write := smoothstep(.285,.939,time_k)
		pen=hub+Vector2(42.+86.*write+6.*cos(36.*t),19.+39.*write+11.*sin(26.*t))*w
		var tilt := .433+.091*sin(17.114*time_k)
		var height := 127.*lift*w
		var center := pen+Vector2.UP.rotated(tilt)*height*.914
		props[1].pose(bank.vd_stylus,center,Vector2(height*.407,height),tilt,fade,1.58*time_k-.453,.897,power,MINT)
		var mark := hub+Vector2(163.,93.)*w
		var suggest := smoothstep(.419,.976,time_k)
		crest_pos=mark.lerp(target+Vector2.UP*75.,suggest*.742)+Vector2.UP*136.*w*sin(suggest*PI)
		props[2].pose(bank.vd_ribbon,crest_pos,Vector2(37.,75.897)*w*lift,-.084-.126*sin(6.361*t),fade,time_k*1.481-.413,.962,power,GOLD)
func _draw() -> void:
	if hammer:_alloy()
	else:_lesson()
func _alloy() -> void:
	var p := hub+Vector2.UP*75.*w
	for j in range(2):
		var side := 2.*j-1.
		var d := first-.079*j
		var c := ICE if j else GOLD
		var q := p+Vector2(67.*side,.0)*w
		sparks(q,d,c,192.*w,-1.571+side*.417,fade,4+j,2.462)
		var hit := fade_at(d,.371)
		glint(q,68.*w,c,hit,.048)
		streak(q,q+Vector2(side*192.,-7.)*w,22.*w,c,hit)
	if first>.062:
		var k := smoothstep(.076,.416,first)
		var spot := p+Vector2.UP*153.*k*w
		var r := (1.-smoothstep(.517,.991,first))*fade
		light(spot,Vector2(104.,92.)*w,IVORY,r*.58)
		glint(spot,48.*w,GOLD,k*r,first*.39)
		motes(spot,Vector2(91.,106.)*w,MINT,r,1.15,14)
	afterimage("trigger",target,ICE,p,.512)
	afterimage("forge",target,GOLD,p,.591)
	afterimage("deferred",target,GOLD,p,.515)
func _lesson() -> void:
	if lift<.05:return
	var glow := lift*fade
	light(page,Vector2(108.,88.)*w,ICE,glow*.364)
	glint(pen,27.*w,IVORY,glow,.31)
	# Project the same 15 engraved points that are visible on the left leaf.
	var height := smoothstep(.151,.518,time_k)
	var sky := page+Vector2(19.,-246.)*w*height
	var points := [Vector2(-78.,111.),Vector2(-44.,125.),Vector2(-7.,79.),Vector2(-27.,22.),Vector2(6.,-31.),Vector2(61.,-39.),Vector2(103.,-93.),Vector2(38.,-82.),Vector2(36.,-119.),Vector2(5.,-72.),Vector2(-33.,-81.),Vector2(-76.,-57.),Vector2(-108.,-11.),Vector2(-46.,-22.),Vector2(-27.,22.)]
	var prev := sky
	light(sky,Vector2(141.,140.)*w*height,Color("1a1b72"),.624*glow)
	for j in range(points.size()):
		var q: Vector2=sky+points[j]*w*height
		var k := smoothstep(.151+j*.023,.298+j*.023,time_k)*glow
		var c := GOLD if j%2 else MINT
		if j and k>.008:
			streak(prev,q,9.*w,c,k)
			draw_line(prev,q,Color(IVORY,.864*k),2.254*size_k,true)
		glint(q,(21.+7.*sin(6.86*time_k+j))*w,c,k,.121)
		if j%4==0:streak(page,q,21.*w,c,k*.514)
		prev=q
	motes(sky,Vector2(144.,85.)*w,ICE,glow*.763,-.673,18)
	if sig.has("draw"):
		afterimage("draw",target,GOLD,crest_pos,.498)
		glint(crest_pos,59.*w,MINT,power,.32)

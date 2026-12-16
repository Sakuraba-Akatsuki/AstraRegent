extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
# The working blade is 256 x 860. Keep the original Sprite2D ratios and
# relative roots from astra_blade_vfx, even when the plane is tilted.
const CREST := preload("res://astra_regent/ui/sovereign_halo.png")
const AURA := preload("res://astra_regent/ui/star_flash_glow.png")
const SMITH := preload("res://astra_regent/scripts/astra_rp_v3_05.gd")
const COURT := preload("res://astra_regent/scripts/astra_rp_v3_10.gd")
const OPAL := Color("c89bff")
var fade := 1.
var open := .0
var small := false
var s := 1.
var hub := Vector2.ZERO
func _build() -> void:
	match kind:
		"wrought_in_war":environment(HOT,SMITH.WAR,bank.citadel)
		"seeking_edge":environment(OPAL,SMITH.ORCHID,bank.ruins)
		"sword_sage":environment(GOLD,COURT.TRANSCEND,bank.peaks)
		"arsenal":environment(GOLD,COURT.HALL,bank.chapel)
func _tick() -> void:
	small=is_trigger or is_deferred
	s=size_k*(.64 if small else 1.)
	fade=1.-finish
	open=smoothstep(.0,.228 if not small else .108,t)
	hub=wall(.265,.212)
	power=maxf(surge,maxf(beats("power",.52),maxf(beats("forge",.653),beats("trigger",.472))))
	if kind=="wrought_in_war":emitter(ht+Vector2.UP*134.)
	elif kind=="sword_sage":emitter(wall(.48,.296))
	else:emitter(hub)
func _blade(n: Node2D,p: Vector2,length_px: float,a: float,opacity: float,shine: float,shade: Color,rot: float=1.) -> void:
	if length_px<5. or opacity<.012:return
	var m := length_px/(BLADE.get_height()*1.58)
	var blade := BLADE.get_size()*.79*m*Vector2(rot,1.)
	var glow := Vector2(0.,-10.*m).rotated(a)
	var crystal := Vector2(0.,275.*m).rotated(a)
	var edge := p+crystal
	var dim := opacity*(.43+.33*shine)
	picture(n,gradient,p,Vector2(blade.x*1.91,blade.y*1.18),a,.57*opacity,Color("161332"))
	picture(n,AURA,p+glow,AURA.get_size()*Vector2(.3,1.)*m,a,(.12+.23*shine)*opacity,OPAL)
	picture(n,CREST,edge,CREST.get_size()*.32*m*Vector2(rot,1.),a,.65*opacity,Color("fff7e6"))
	picture(n,BLADE,p,blade,a,opacity,WHITE)
	var gleam := p+Vector2(.043*blade.x,-blade.y*(.15+.64*sin(6.8*t+.012*p.x))).rotated(a)
	picture(n,gradient,gleam,Vector2(blade.x*.73,blade.y*.048),a-.26,dim,shade)
	picture(n,gradient,edge,Vector2.ONE*blade.x*.56,a,opacity*(.192+.48*shine),OPAL)
	picture(n,gradient,edge,Vector2(blade.x*.55,2.4),a-.14,opacity*shine,WHITE)
func _distant() -> void:
	if kind=="sword_sage":
		for j in range(4+tier*4):
			var u := fposmod(j*.633+t*(.218+.054*sin(j)),1.)
			var at := wall(fposmod(j*.377+.014*t,1.),.51-u*.49)
			var r := (6.+j%5*3.)*size_k
			picture(rear,gradient,at,Vector2.ONE*4.7*r,.0,.52*sin(PI*u),GOLD)
			picture(rear,bank.lantern,at,Vector2(r,r*1.55),.11*sin(4.*t+j),sin(PI*u))
	if kind=="arsenal":
		for j in range(2):
			var side := 2.*j-1.
			var p := HEART+Vector2(side*(323.-60.*open),-52.)
			picture(rear,bank.rack,p,Vector2(147.,216.)*s,side*.08,open*fade*.826)
	if kind in ["seeking_edge","sword_sage"]:
		_wings(rear)
func _draw() -> void:
	if small:
		_response()
		return
	match kind:
		"wrought_in_war":_battle()
		"seeking_edge","sword_sage":
			if not is_instance_valid(rear):_wings(self)
			if kind=="seeking_edge":_track()
			else:_union()
		"arsenal":_gallery()
func _battle() -> void:
	var hearth := Vector2(136.,-42.)
	var origin := ft+Vector2.UP*28.
	if since<.0:
		crest(HAND,open)
		return
	var u := clampf(since/.941,.0,1.)
	var k := 1.-smoothstep(.48,1.,u)
	var tip := hearth.lerp(origin,smoothstep(-.18,.114,since))
	flash_ray(hearth,tip,WHITE,91.*s,k,bank.torrent)
	streak(hearth,tip,20.*s,GOLD,.8*k)
	picture(self,FAULT,origin,Vector2(198.,44.)*s,.0,k)
	# A perspective row. Sword points stay planted on the fire line.
	for j in range(5):
		var depth := float(j)/4.
		var age := since-.044*(4.-j)
		var h := smoothstep(.0,.132,age)
		var y := (168.+73.*depth+38.*sin(depth*PI))*s
		var angle := PI-.27-.11*depth
		var foot := hearth.lerp(origin,.061+depth*.855)
		var loc := foot+Vector2.DOWN.rotated(angle)*y*(.496+.35*(1.-h))
		_blade(self,loc,y,angle,h*k,power,GOLD,.98-.14*depth)
		light(foot,Vector2(76.,39.)*s,HOT,h*k)
		glint(foot,38.*s,GOLD,h*k,.064)
	sparks(ht,since,HOT,182.*s,-1.59,.93,18,4.1)
	if sig.has("forge"):
		var f := ready_at("forge")
		for j in range(3):
			var v := (f-.03*j)*1.24
			trail(ht,ht+Vector2(-276.,-274.+59.*j),HAND+Vector2(238.,-67.),HAND,v,GOLD if j else HOT,17.*s,fade*.86)
		var at := HAND+Vector2(128.,-56.)
		var merge := smoothstep(.443,.812,f)
		_blade(self,at,314.*s,.47-.35*merge,merge*fade,fade,IVORY)
		glint(at+Vector2.DOWN.rotated(.12)*63.*s,44.*s,OPAL,sin(PI*merge),.15)
func _wings(n: Node2D) -> void:
	var tracking := kind=="seeking_edge"
	var count := 2 if tracking else 3
	var collapse := .0 if tracking else smoothstep(.549,1.023,t)
	var escape := smoothstep(.57,1.31,t) if tracking else 0.
	for j in range(-count,count+1):
		var angle := j*(.481 if tracking else .335)*open
		var axis := Vector2.UP.rotated(angle)
		var h := (289.-13.*absf(j))*s
		var middle := Vector2(0.,-151.)+axis*(211.+77.*open+11.*cos(4.*t+j))*s
		if tracking:middle+=axis*escape*36.*s
		var pos := middle.lerp(wall(.48,.296),collapse)
		var vis := open*(1.-collapse)*fade
		picture(n,gradient,pos,Vector2(87.,191.)*s,angle,.63*vis,OPAL if tracking else GOLD)
		_blade(n,pos,h,angle*(1.-collapse),vis,power,IVORY,.96)
		var end := pos+axis*h*.485
		picture(n,gradient,end,Vector2(38.,6.)*s,angle,vis,WHITE)
func _track() -> void:
	if not sig.has("power"):return
	for j in range(-2,3):
		var a := j*.481
		var axis := Vector2.UP.rotated(a)
		var p := Vector2(0.,-151.)+axis*(421.-7.*absf(j))*s
		var q := wall(.69+.066*j,.234+absf(j)*.064)
		var u := (ready_at("power")-.229-.061*absf(j))*1.626
		trail(p,p+Vector2(144.,-62.),q+Vector2(-204.,147.),q,u,IVORY if j%2 else OPAL,13.*s,fade*.92,.36)
func _union() -> void:
	var k := smoothstep(.531,1.037,t)
	var at := wall(.48,.296)
	var bright := sin(PI*k)
	var a := .14*(1.-k)
	light(at,Vector2(129.,212.)*s,GOLD,k*fade*.63)
	_blade(self,at,397.*s,a,smoothstep(.11,.89,k)*fade,1.,IVORY)
	glint(at,115.*s,IVORY,bright,.23)
	streak(at+Vector2.UP*164.*s,at+Vector2.DOWN*91.*s,17.*s,OPAL,.43*bright)
	glint(at+Vector2.DOWN*81.*s,54.*s,OPAL,k*fade,.33)
func _gallery() -> void:
	for j in range(2):
		var side := 2.*j-1.
		var p := HEART+Vector2(side*(323.-60.*open),-52.)
		if not is_instance_valid(rear):
			picture(self,bank.rack,p,Vector2(147.,216.)*s,side*.08,open*fade*.826)
		for i in range(3):
			var reach := smoothstep(.0,.344,t-.07*i)
			var q := p+Vector2(side*(i-1)*76.,11.-71.*reach)*s
			var a := side*(.049+.071*i)
			var h := (271.+26.*i)*s
			_blade(self,q,h,a,reach*fade,power,IVORY)
			glint(q+Vector2.UP.rotated(a)*h*.478,37.*s,GOLD,reach*fade,.074)
func _response() -> void:
	var p := Vector2(205.,-323.) if kind=="arsenal" else Vector2(-189.,-251.)
	for j in range(3):
		var u := smoothstep(.0,.69,t-.036*j)
		var q := p+Vector2((j-1)*71.,53.-118.*u)*s
		_blade(self,q,232.*s,.371*(j-1),sin(PI*u),power,IVORY)
	afterimage("trigger",HAND,GOLD,p,.568)

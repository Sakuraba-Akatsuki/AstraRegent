extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const HOUR := preload("res://astra_regent/scripts/astra_rp_vd_sand.gd")
const ROYAL := """
 vec2 q=UV*.884+.047+gust*.025;
 vec3 high=texture(TEXTURE,q).rgb;
 float ash=.73*high.r+.46*gas.b+.113*high.g;
 float solar=gs((r-.224-.024*gust.y)*44.);
 float edge=gs((r-.209-.069*gust.y)*11.);
 float chamber=pow(.53+.441*cos((pos.x/(1.+.37*pos.y))*44.+.067*gust.y),6.);
 float down=gs((pos.x-.113*gust.y)*4.801);
 float impact=gs((pos.y-.159+.021*gust.x)*17.);
 float tide=gs((r-.174-.234*(1.-strike))*31.);
 vec3 crimson=vec3(.682,.039,.061);
 col=vec3(.049,.008,.066)+crimson*(.164+.761*ash);
 col+=mix(vec3(1.,.501,.231),vec3(.849,.146,.062),ash)*(.721*solar+.41*edge+.425*down*ash);
 col+=vec3(1.,.601,.272)*(.332*chamber*down+.516*impact+.36*tide)*strike;
 col+=glitter(UV*.84+.03,t)*.621;
 alpha=.921-.38*cool;
"""
const EPOCH := """
 vec3 v=texture(TEXTURE,UV*.876+.047+.019*gust).rgb;
 vec2 swirl=turn(.32*gs(r*2.371)+.067*t)*pos;
 vec2 grain=clamp(.5+swirl*vec2(.38,.76)+gust*.016,vec2(.0),vec2(1.));
 float sand=texture(clouds,grain).r*.68+gas.g*.341;
 float ribbon=gs((swirl.y-.164*sin(6.*swirl.x+.077*t)-.096*gust.y)*12.);
 float beam=gs((pos.x-.193*pos.y-.055*gust.y)*8.9);
 float rim=gs((r-.222-.012*gust.y)*166.);
 float ticks=pow(.499+.49*cos(48.*a-1.73*t),4.);
 col=vec3(.014,.027,.118)+vec3(.053,.119,.446)*v.b+.326*vec3(.214,.654,.722)*sand;
 col+=vec3(1.,.629,.189)*(ribbon*(sand+.397*v.g)+.791*beam*sand+.133*strike);
 col+=vec3(1.,.812,.41)*(rim*.67+ticks*gs((r-.204)*53.)*.74);
 col+=glitter(grain,t)*1.126;
 alpha=.897-.333*cool;
"""
const BIRTH := preload("res://astra_regent/scripts/astra_rp_vd_birth.gd")
const DAWN := [Color("78d8ff"),Color("ffab45"),Color("ff90ac")]
const NURSERY := """
 vec2 q=UV*vec2(.921,.854)+vec2(.038,-.023);
 vec2 stream=gust*.012+vec2(.014,-.008)*t;
 vec3 v=texture(TEXTURE,clamp(q+stream,vec2(.0),vec2(1.))).rgb;
 vec3 dust=texture(TEXTURE,clamp(q*1.281-.134-gust*.036-vec2(t*.023,-.014*t),vec2(.0),vec2(1.))).rgb;
 float edge=smoothstep(.139,.881,v.r);
 float depth=gs((uv.y-.329+.143*cos(uv.x*7.742)) * 6.012);
 float sweep=gs((uv.x-.103-.543*smoothstep(.0,.847,t)) * 8.97);
 col=vec3(.012,.013,.052)+v*vec3(.821,.821,.922);
 col+=vec3(.818,.412,.209)*dust.g*edge*(.44+depth*.421);
 col+=vec3(.123,.248,.451)*gas.b*gas.b;
 col+=vec3(1.,.637,.368)*sweep*depth*strike*(.149+.224*dust.r);
 col+=glitter(UV*.879+.045+.003*gust,t)*.514;
 col*=1.-smoothstep(.438,.907,uv.x)*.341;
 alpha=(.96-.37*cool)*smoothstep(.0,.161,t);
"""
var prop: Sprite2D
var clockwork: Sprite2D
var hub := Vector2.ZERO
var seat := Vector2.ZERO
var small := false
var pillar := false
var w := .0
var fade := 1.
var mark := .0
var born: Array[float]=[]
var lights: Array[Sprite2D]=[]
var origin: Array[Vector2]=[]
var points: Array[Vector2]=[]
var release := .0
func _build() -> void:
	small=is_trigger or is_deferred
	if kind=="foregone_conclusion":
		environment(GOLD,EPOCH,bank.iv_cirrus)
		clockwork=HOUR.new()
		clockwork.install(self)
		return
	if kind=="bundle_of_joy":
		var actor := get_parent().get_parent()
		pillar=is_instance_valid(actor) and actor.has_node("AstraEmblem_pillar_of_creation")
		if not pillar:environment(ROSE,NURSERY,bank.vd_dawn)
		return
	environment(HOT,ROYAL,bank.iv_cirrus)
	prop=POLISH.new()
	prop.install(self,false)
func _tick() -> void:
	fade=1.-finish
	power=maxf(surge,maxf(beats("generate",.502),maxf(beats("power",.431),beats("deferred",.371))))
	w=size_k*(.484 if small else 1.)*smoothstep(.0,.12 if small or kind=="hegemony" else .263,t)
	mark=ready_at("deferred") if small else ready_at("power")
	match kind:
		"hegemony":
			if small:
				hub=Vector2(-208.,-251.-31.*sin(PI*t))
				prop.pose(bank.vd_signet,hub,Vector2(154.,196.923)*w,.12*sin(5.*t),fade,t*2.4-.24,.946,power,GOLD)
			else:
				seat=ft+Vector2.UP*29.
				release=smoothstep(.111,.623,since)
				var height := 178.*w
				var lift := 176.*(1.-smoothstep(.0,.126,t))+224.*release
				hub=seat+Vector2(71.*release,-height*.788-lift)
				var angle := -.223*(1.-smoothstep(.0,.187,t))+.242*release
				var body := fade*(1.-smoothstep(.596,.991,since))
				prop.pose(bank.vd_signet,hub,Vector2(height*.782,height),angle,body,1.441*t-.184,1.012,power,GOLD)
			emitter(hub if small else ht+Vector2.UP*177.)
		"foregone_conclusion":
			hub=Vector2(-193.,-249.) if small else Vector2(259.,-307.)
			hub+=Vector2(.0,9.*sin(4.371*t))
			emitter(hub)
			var rotation_k := PI*(1.-smoothstep(.0,.316 if small else .449,t))-.098*sin(5.314*t)
			var sand := smoothstep(.108,.633,t) if small else smoothstep(.283,1.153,t)
			clockwork.set_time(bank.vd_hour,hub,w*417.,rotation_k,fade,t,sand,power)
		"bundle_of_joy":_ignite()
func _distant() -> void:
	if kind=="hegemony":
		var p := ht+Vector2.UP*71.
		for j in range(17+tier*13):
			var p0 := Vector2(618.*sin(G*j),-386.+585.*fposmod(j*.731+t*.761,1.))
			picture(rear,gradient,p+p0,Vector2(4.+j%5,21.+j%11),.071,.52*fade,GOLD)
	elif kind=="foregone_conclusion":
		for j in range(15+tier*8):
			var u := fposmod(t*.512+.786*j,1.)
			var q := hub+Vector2(144.*sin(j*G)*(.38+absf(2.*u-1.)),376.*(.5-u))
			picture(rear,gradient,q,Vector2(3.5,14.),.0,sin(PI*u)*.841,IVORY)
func _draw() -> void:
	if small:
		afterimage("deferred",HAND,GOLD,hub,.606)
		glint(hub,37.*size_k,IVORY,power*.816,-.367)
		motes(hub,Vector2(82.,104.)*size_k,GOLD,fade,.739,16)
		return
	match kind:
		"hegemony":_seal()
		"foregone_conclusion":_glass()
		"bundle_of_joy":_nursery()
func _seal() -> void:
	if since<.0:return
	var imprint := smoothstep(.0,.124,since)*size_k
	light(seat,Vector2(216.,83.)*imprint,HOT,fade*.741)
	picture(self,bank.vd_impress,seat,Vector2(244.,89.)*imprint,.0,fade)
	glint(seat+Vector2.UP*14.,71.*w,IVORY,surge+.384*fade,.14)
	sparks(seat,since,GOLD,194.*size_k,-1.57,.911,3,3.084)
	for j in range(2):
		var side := 2.*j-1.
		streak(seat,seat+Vector2(side*317.,7.)*imprint,17.*imprint,HOT,surge)
	if mark>=.0:
		var p := hub+Vector2.UP*139.*w
		var u := (mark-.183)*1.377
		if u>=.0 and u<1.181:
			trail(p,p+Vector2(-162.,-141.),CROWN+Vector2(157.,-133.),HAND,u,GOLD,17.*w,fade*(1.-smoothstep(.826,1.182,u)))
func _glass() -> void:
	glint(hub,24.*w,IVORY,.826*fade,t*.478)
	motes(hub,Vector2(166.,215.)*w,GOLD,fade,-.521,28)
	if mark<.0:return
	var u := smoothstep(.022,.944,mark)
	for j in range(2):
		var side := 2.*j-1.
		var a := TAU*u*.836+PI*j
		var p := hub+Vector2(149.*cos(a),171.*sin(a))*w
		glint(p,21.*w,GOLD,.813*fade*sin(PI*u),a)
		var q := hub+Vector2(156.*cos(a-.51),171.*sin(a-.51))*w
		streak(q,p,7.*w,GOLD,fade*sin(PI*u))
		if u>.544:
			trail(p,p+Vector2(67.*side,-113.),HAND+Vector2(-81.*side,-118.),HAND,(u-.544)*2.477,GOLD,13.*w,fade*sin(PI*u))
func _curve(j: int,start: Vector2,end: Vector2) -> PackedVector2Array:
	# Swing outside the actor silhouette. The blue path crosses below
	# the life bar and the other two skirt the far side of the crown.
	if j%3==0 and tier>0 and not small:
		return PackedVector2Array([start+Vector2(-137.,229.),Vector2(maxf(wall(.064,.798).x,-361.),wall(.87,.841).y)])
	if j%3==1:
		return PackedVector2Array([start+Vector2(177.,72.),end+Vector2(-165.,-193.)])
	return PackedVector2Array([start+Vector2(64.,198.),end+Vector2(-57.,-161.)])
func _ignite() -> void:
	hub=Vector2(106.,-332.)
	emitter(hub)
	var count := mini(8,int(sig.get("generate",0)))
	while born.size()<count:
		var j := born.size()
		var onset := t if j==0 else maxf(t,born[j-1]+.124)
		born.append(onset)
		var seed := BIRTH.new()
		seed.name="AstraDawn_"+str(j+1)
		seed.install(self,bank.vd_dawn,CLOUDS,FLOW,DAWN[j%3])
		lights.append(seed)
		var pos: Vector2=[Vector2(-232.,-388.),Vector2(45.,-476.),Vector2(251.,-351.)][j%3]
		if pillar:
			pos=[Vector2(-181.,-281.),Vector2(198.,-387.),Vector2(252.,-181.)][j%3]
		if tier==0 or small:
			pos=Vector2(198.,-196.)+Vector2(-71.+76.*(j%3),-42.*(j%2))
		if j>=3:pos+=Vector2(48.,71.)
		var lo := wall(.084,.148)
		var hi := wall(.916,.637)
		origin.append(pos.clamp(lo,hi))
		points.append(pos)
	for j in range(count):
		var dt := t-born[j]
		if dt<.0:continue
		var u := smoothstep(.468,.989,dt)
		var rad: float=[185.,278.,211.][j%3]
		var reach := rad*size_k*(.666 if pillar else 1.)*(.646 if tier==0 or small else 1.)
		var at := origin[j]+Vector2(41.*sin(2.798*dt),48.*(1.-smoothstep(.0,.441,dt)))-Vector2.DOWN*11.*dt
		var end := wall(.363+.061*(j%3),.824)
		var curve := _curve(j,at,end)
		var p := at.bezier_interpolate(curve[0],curve[1],end,u)
		points[j]=p
		var scale_now := (.431+.741*smoothstep(.0,.192,dt))*(1.-.892*u)
		var alpha := smoothstep(.0,.118,dt)*(1.-smoothstep(.82,1.,u))
		lights[j].pose(p,reach*scale_now,dt,j,u,alpha)
func _nursery() -> void:
	for j in range(born.size()):
		var dt := t-born[j]
		if dt<.0 or dt>1.07:continue
		var c: Color=DAWN[j%3]
		var u := smoothstep(.468,.989,dt)
		var fade_k := smoothstep(.0,.122,dt)*(1.-smoothstep(.82,1.,u))
		var radius := 121.*size_k*(.65 if pillar else 1.)*(.53 if tier==0 else 1.)
		var p := points[j]
		for k in range(9+tier*6):
			var f := clampf(.179*(k%4)+2.322*dt,.0,1.)
			var a := k*G+f*1.051+.627*j
			var v := Vector2.from_angle(a)*Vector2(1.218,.641)
			var rim := p+v*radius*(1.453-f)
			var tone := fade_k*(1.-u)*(.47+.457*sin(k*1.14+t*11.69))
			glint(rim,(4.+4.*(k%3))*size_k,c,.721*tone,a)
		if dt>.173 and dt<.548:
			var arc := sin(PI*(dt-.173)/.375)
			var tilt := -.271+.164*j
			light(p,Vector2(223.,6.)*size_k,c,arc*.813,tilt)
		if u>.0 and u<1.:
			var start := origin[j]+Vector2(41.*sin(2.798*dt),-11.*dt)
			var end := wall(.363+.061*(j%3),.824)
			var curve := _curve(j,start,end)
			trail(start,curve[0],curve[1],end,u,c,19.*size_k,fade_k,.337)
			trail(start,curve[0]+Vector2(14.,-36.),curve[1]+Vector2(46.,-11.),end,u,IVORY,8.*size_k,.643*fade_k,.257)
		if u>.879:glint(wall(.363+.061*(j%3),.824),39.*size_k,c,fade_at(dt,.241,.875),.26)

extends "res://astra_regent/scripts/astra_cp_base.gd"
# All three strikes use the observed target. Time of impact is never advanced
# by the path renderer. Consequences use separate confirm() timestamps.
const POLAR := """
 vec2 map=turn(.37)*pos;
 float sweep=smoothstep(.0,.41,t);
 vec2 d=vec2(.521,.455)+map*vec2(.61,.791)+gust*.024;
 vec3 deep=texture(TEXTURE,clamp(d,vec2(.001),vec2(.999))).rgb;
 float rings=sin(r*145.+.52*gust.r+2.3*t);
 float traces=pow(clamp(.41+.54*rings,.0,1.),22.)*gs((r-.338)*4.1);
 float polar=pow(.51+.47*cos(a*4.+.38*sin(t)),4.)*gs(r*2.4);
 col=vec3(.009,.014,.065)+deep*.358+glitter(uv,t)*.86+vec3(.06,.28,.48)*gas.r;
 col+=vec3(.061,.36,.78)*(traces*.36+polar*.93)*sweep;
 col+=vec3(.76,.946,1.)*(haze(r,34.)*.43+.275*gs(pos.y*401.)*gs(pos.x*4.28));
 col=col/(vec3(1.)+.59*col);
 alpha=.867*smoothstep(.0,.172,t)*(1.-.76*cool);
"""
const RETURN := """
 vec2 p=turn(.512)*pos;
 float wave=p.y-.78*p.x*p.x;
 vec3 mist=texture(TEXTURE,clamp(uv*.887+gust*.063,vec2(.001),vec2(.999))).rgb;
 float streak=gs((wave+.27+.025*gust.x)*14.);
 float slip=gs((wave+.217)*176.)+.66*gs((wave+.189)*212.);
 col=vec3(.029,.008,.072)+mist.bgr*vec3(.92,.37,.58)+glitter(uv,t);
 col+=vec3(.64,.087,.29)*streak+vec3(1.,.392,.133)*slip;
 col+=vec3(.524,.161,.102)*gs(r*3.92)*strike;
 alpha=.821*smoothstep(.0,.078,t)*(1.-.71*cool);
"""
const OCCULT := """
 vec2 q=turn(-.21)*pos;
 vec3 g=texture(TEXTURE,clamp(uv*.906+.057*gust,vec2(.001),vec2(.999))).rgb;
 float shadow=r-.186-.017*phase_id;
 float pulsate=sin(3.14*clamp(t/.72,.0,1.));
 float spouts=texture(extra,vec2(.5+.51*sin(a+t*.27),.41+shadow+.074*gust.x)).b;
 float flare=haze(shadow-.022*(spouts-.41),26.)*(.5+1.4*spouts);
 col=vec3(.029,.01,.048)+g.bgr*vec3(.941,.383,.3)+glitter(uv,t);
 col+=vec3(1.,.231,.021)*flare*(.69+.493*pulsate);
 col+=vec3(1.,.725,.367)*haze(shadow,292.);
 col+=vec3(.89,.31,.018)*gs(q.y*32.)*gs(q.x*2.03);
 col=mix(col,vec3(.036,.003,.047)+.24*g.bgr+vec3(.36,.079,.116)*haze(shadow,23.),fade(-.006,.0,shadow));
 col+=vec3(1.,.65,.337)*haze(length(q-vec2(.182,.0)),17.);
 alpha=.969*smoothstep(.0,.14,t)*(1.-cool*.734);
"""
const WAKE := CP+"""
void fragment(){
 float x=UV.x;
 float y=2.*UV.y-1.;
 float age=state.x;
 float tip=state.y;
 float curve=state.z;
 float gold=state.w;
 float axis=y-curve*sin(x*3.14159);
 vec3 fiber=texture(mineral,vec2(.57*x-1.13*age,.21*y+.43)).rgb;
 float width=.055+.149*sin(3.14*x);
 float d=abs(axis+.083*(fiber.r-.51));
 float plume=glow(d/width,1.13)*(.28+.71*fiber.g);
 float laser=glow(axis,109.)+.4*glow(axis,31.);
 float spin=glow(d-.1-.118*sin(2.41*x+.67*age),117.);
 float front=gaussian((x-tip)*17.)*glow(axis,6.);
 float tail=smoothstep(.0,.093,x)*(1.-smoothstep(tip,tip+.061,x));
 float spaceFade=1.-smoothstep(.81,1.,abs(y));
 vec3 ink=mix(vec3(.039,.49,1.),vec3(.996,.231,.024),gold);
 vec3 c=ink*(.54+plume)+vec3(.789,.93,1.)*(laser+.28*spin+front*.522);
 COLOR=vec4(c,intensity*tail*spaceFade*sat(plume+laser+front+.407*spin));
}
"""
var pathRay: Sprite2D
var apex := Vector2.ZERO
var glow_k := .0
var past := .0
var arrive := .0
var settle := .0
func _build() -> void:
	pathRay=field("Trajectory",WAKE,true)
	match kind:
		"guiding_star":environment(ICE,POLAR,bank.v5_galaxy)
		"make_it_so":environment(COPPER,RETURN,bank.v5_brine)
		"hegemony":environment(GOLD,OCCULT,bank.v5_brine,bank.v5_geoid)
func _tick() -> void:
	past=maxf(since,.0)
	arrive=smoothstep(.0,.149,t)
	glow_k=arrive*(1.-finish)
	settle=smoothstep(.0,.383,past)
	var aim := screen_uv(ht)
	var start := HAND
	var end := ht
	var gain := .0
	var head := .0
	var bend := -.39
	var gold := .0
	match kind:
		"guiding_star":
			apex=cast_point(.438,.213)
			start=apex
			bend=-.58
			gain=.752*fade_at(past,.636)*smoothstep(.072,.261,t)
			head=1.08 if since>=0. else smoothstep(.125,.471,t)
		"make_it_so":
			apex=ht
			start=HAND+Vector2(3.,-57.)
			gain=smoothstep(.0,.081,t)*fade_at(past,.47)
			head=1.13 if since>=0. else smoothstep(.0,.143,t)
			bend=-.583
			gold=.78
		"hegemony":
			apex=cast_point(aim.x-.089,.29)
			start=apex+Vector2(151.,-23.)
			gain=fade_at(past,.682)*smoothstep(.0,.093,t)
			head=1.13 if since>=0. else smoothstep(.0,.136,t)
			bend=.44
			gold=1.
			pulse=settle
	emitter(apex)
	var dir := end-start
	place(pathRay,start.lerp(end,.5),Vector2(dir.length(),423.*size_k),dir.angle(),gain,Vector4(t,head,bend,gold))
func _distant() -> void:
	if kind=="guiding_star":
		var prev := Vector2.ZERO
		for i in range(7):
			var u := float(i)/6.
			var k := t-.053*i
			var p := HAND.lerp(apex,u)+Vector2(36.*cos(i*G),-123.*sin(u*PI))
			var a := smoothstep(.0,.091,k)*glow_k
			if i>0:rear.draw_line(prev,p,Color(ICE,.79*a),1.91,true)
			picture(rear,gradient,p,Vector2.ONE*27.,.0,a,ICE)
			rear.draw_circle(p,3.+2.4*sin(u*PI),Color(WHITE,a))
			prev=p
	if kind=="make_it_so":return
	picture(rear,gradient,apex,Vector2(513.,36.)*size_k,-.147,(.217 if kind=="guiding_star" else .67)*glow_k,IVORY)

func _draw() -> void:
	if kind=="guiding_star":
		var r := (67.+29.*surge+9.*cos(5.*t))*size_k
		glint(apex,r*.86,ICE,glow_k*.48,-.166)
		glint(apex,r*.47,IVORY,glow_k*.51,t*.74)
		corona(apex,Vector2(213.,79.)*size_k,-.31,2.4*t,glow_k,ICE)
		var charge := ready_at("power")
		if charge>=.0:
			for i in range(mini(3,int(sig.power))):
				var q := CROWN+Vector2(134.+43.*i,-142.-11.*i)
				var f := smoothstep(.0,.56,charge-.078*i)
				trail(apex,apex+Vector2(-146.,-153.),q+Vector2(-74.,-36.),q,f*1.22,SUN,22.*size_k,glow_k,.49)
				glint(q,24.*size_k,IVORY,glow_k*f,-.12)
	elif kind=="hegemony":
		corona(apex,Vector2(287.,95.)*size_k,-.49,2.4*t,glow_k,SUN,47)
		if sig.has("power"):
			for i in range(mini(4,int(sig.power))):
				var end := HEART+Vector2(63.+i*27.,-77.)
				var u := smoothstep(.0,.768,ready_at("power")-.091*i)
				trail(ht,apex+Vector2(188.,-278.),CROWN+Vector2(211.,-234.+103.*i),end,1.218*u,SUN,(31.+5.*i)*size_k,1.-finish,.392)
				glint(end,45.*size_k,COPPER,(1.-finish)*u,t*.69)
	elif since>=.0:
		var u := smoothstep(.0,.68,since)
		for j in range(3):
			var v := float(j)
			var p := ht+Vector2(69.,137.)*size_k
			var q := ht+Vector2(-187.,-173.)*size_k
			trail(p,p+Vector2(97.+41.*v,-225.),q+Vector2(193.,-147.-41.*v),q,1.32*u-.057*v,ROSE if j else GOLD,(35.-6.*j)*size_k,1.-finish,.61)
	if since>=.0:
		var color := ICE if kind=="guiding_star" else COPPER
		quench(ht,past,color,139.*size_k)
		sparks(ft,past,color,131.*size_k,-2.18,1.-finish,3,2.78)

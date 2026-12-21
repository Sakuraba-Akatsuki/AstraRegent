extends "res://astra_regent/scripts/astra_c5_court.gd"
# A low flyby, an echelon of swords and a throne rising out of an eclipse.
# Retain the owner's event clock, familiar and throne atlas sampler.
const STRATOS := """
 vec2 uvw=uv*vec2(.847,.863)+.044+gust*.009;
 vec2 d=turn(.382)*pos;
 float lane=gs((d.y+.095*sin(2.7*d.x+.44*t))*5.87);
 vec3 stars=texture(TEXTURE,uvw).rgb;
 col=vec3(.029,.012,.088)+stars*vec3(.63,.401,.79)+glitter(uv,t);
 col+=vec3(.594,.121,.294)*lane*smoothstep(.07,.74,gas.g)*(.854+.462*strike);
 col+=vec3(.242,.259,.913)*gs(r*3.)*(.27+gas.g)+vec3(.966,.468,.181)*haze(r,7.3)*strike;
 alpha=.921*smoothstep(.0,.156,t)*(1.-.778*cool);
"""
const FALLING := CP+"""
void fragment(){
 float t=state.x;
 vec2 p=vec2(UV.x,(UV.y-.5)*2.);
 float u=p.x;
 float y=p.y-.146*sin(u*5.2+t*5.)*u+.27*u*u;
 vec3 n=texture(mineral,vec2(u*.46-1.02*t,y*.533)).rgb;
 vec3 fur=texture(mineral,vec2(u*1.33-1.87*t,y*1.54)+n.rb*.088).rgb;
 float broad=.09+.68*sqrt(u);
 float ray=glow(y+.13*(fur.g-.42)*broad,7.9/broad);
 float fringe=glow(abs(y+.15*(n.r-.47))-.402*broad,17.)*fur.g;
 float wing=glow(y,1.83/broad)*pow(sat(.45*n.b+.91*fur.g),3.);
 float heart=glow(u,7.)*glow(y,4.8);
 vec3 c=mix(vec3(1.,.219,.069),vec3(.335,.159,.934),smoothstep(.06,.651,u));
 c*=wing*2.05+fringe*.96+ray*1.28+heart;
 c+=vec3(1.,.731,.293)*(ray+heart*1.33+wing*1.74)*(.94-.78*u);
 c+=vec3(1.,.912,.753)*ray*ray*(1.+state.y);
 float mask=smoothstep(.0,.036,u)*(1.-smoothstep(.792,.981,abs(p.y)));
 COLOR=vec4(c,sat(heart+ray*1.64+wing*2.1+fringe)*intensity*(1.-smoothstep(.21,1.,u))*mask);
}
"""
const FLEET := """
 vec2 p=vec2((uv.x-.116)*aspect,uv.y+.353);
 float edge=length(p)-.713;
 float h=(turn(.171)*p).y+.022*gas.r+.021*gust.g;
 vec3 neb=texture(TEXTURE,clamp(uv*.931+.024+.01*gust,vec2(.0),vec2(1.))).rgb;
 vec3 night=vec3(.013,.014,.063)+neb*.528+glitter(uv,t);
 vec3 planet=vec3(.023,.019,.053)+vec3(.372,.106,.094)*neb.r;
 float river=pow(.5+.5*sin(77.*h+1.863*gas.r),3.);
 planet+=vec3(.151,.057,.115)*river*gs((edge+.037)*9.);
 col=mix(planet,night,smoothstep(-.002,.001,edge));
 col+=vec3(1.,.196,.032)*haze(edge,26.)*(.67+.433*strike);
 col+=vec3(1.,.721,.273)*haze(edge,165.);
 col+=vec3(.54,.24,.118)*gs((uv.y+.4*uv.x-.616)*7.)*(.34+gas.g);
 col+=vec3(.94,.754,.49)*gs((uv.y+.193*uv.x-.486)*84.)*strike*gs(pos.x*1.663);
 alpha=.97*smoothstep(.0,.19,t)*(1.-.838*cool);
"""
const UMBRA := """
 vec2 v=pos+vec2(.0,.006);
 float d=length(v);
 float rim=d-.274-.026*phase_id;
 float phi=atan(v.y,v.x+.001);
 vec2 heat=vec2(phi*.7958,d*.419-.173*t);
 vec3 n=texture(flow,heat+.032*gust).rgb;
 vec3 plume=texture(flow,heat*vec2(4.66,3.)+.122*n.gb).rgb;
 vec3 neb=texture(TEXTURE,clamp(uv*.944+.023+.015*gust,vec2(.0),vec2(1.))).rgb;
 vec3 night=vec3(.038,.013,.058)+neb.bgr*vec3(.658,.287,.367)+glitter(uv,t);
 vec3 ember=vec3(1.,.183,.023);
 vec3 gold=vec3(1.,.694,.233);
 float ray=pow(clamp(plume.g+.08,.0,1.),4.);
 float fire=haze(rim-.023*(n.g-.5),21.)+haze(rim,74.);
 float rim_light=haze(rim,314.);
 float spray=haze(rim-.086*n.b,7.)*(ray+n.r*n.g);
 col=night+ember*(.4+strike*.31)*haze(rim,4.52)+ember*spray;
 col=mix(vec3(.028,.009,.038)+neb.r*.061,col,smoothstep(-.01,.002,rim));
 col+=ember*fire+gold*(.729*fire+rim_light)+vec3(.9,.773,.596)*rim_light;
 col+=vec3(.971,.367,.131)*haze(v.y-.28,59.)*gs(v.x*1.9)*strike;
 alpha=.975*smoothstep(.0,.23,t)*(1.-.651*cool);
"""
const FORMATION := [
	Vector4(-316.,-424.,186.,-.45),Vector4(-257.,-244.,212.,-.34),
	Vector4(-86.,-486.,235.,-.304),Vector4(141.,-522.,251.,-.213),
	Vector4(76.,-374.,193.,-.421),Vector4(276.,-419.,318.,-.29),
	Vector4(315.,-282.,403.,-.293),Vector4(366.,-136.,476.,-.218)
]
var prelude := Vector2.ZERO
var burst := .0

func _build() -> void:
	match kind:
		"begone":
			environment(SUN,STRATOS,bank.v5_galaxy)
			layer=field("CometScarf",FALLING,true)
			familiar=SPIRIT.new()
			familiar.name="AstraD_Min_I"
			add_child(familiar)
			familiar.bind("pounce",tier)
			familiar.hide()
		"arsenal":
			environment(SUN,FLEET,bank.v5_galaxy)
			for item in _owned_blades():blades.append(weakref(item))
		"the_sealed_throne":
			environment(COPPER,UMBRA,bank.v5_brine)
			layer=field("SunsetCourt",THRONE,true,bank.c5_throne)
			layer.show_behind_parent=true

func _summon() -> void:
	hub=Vector2(238.,-317.)
	var turn := smoothstep(.0,.401,t)
	var flight := smoothstep(.0,.228,clock)
	free_k=smoothstep(.365,.927,clock)
	prelude=wall(.379,.231)
	route=wall(.815,.092).bezier_interpolate(wall(.636,.064),wall(.493,.105),prelude,turn)
	if clock>=.0:
		if not familiar.has_meta("called"):
			familiar.set_meta("called",true)
			if OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":print("ASTRA_D actual MINION_STRIKE -> hand")
		var rest := hub+Vector2(-30.*sin(clock*5.),-16.*sin(clock*9.))
		route=prelude.bezier_interpolate(prelude+Vector2(-111.,63.),rest+Vector2(-44.,78.),rest,flight)
		route=route.bezier_interpolate(hub+Vector2(156.,-87.),wall(.527,.537),wall(.42,.812),free_k)
		familiar.pose(route,-.54*(1.-flight)+.21*sin(clock*10.)+.41*free_k,s*(.21+1.12*flight)*(1.-.976*free_k),clock,1.-free_k,.0)
	emitter(route)
	burst=sin(PI*smoothstep(.0,.349,clock))
	var dir := Vector2.from_angle(-.218-.412*turn-.483*flight)
	var span := (237.+736.*turn)*(1.-.68*flight)*s
	var alpha := smoothstep(.044,.169,t)*(1.-smoothstep(.03,.279,clock))
	place(layer,route+dir*span*.464,Vector2(span,334.*s),dir.angle(),alpha,Vector4(t,burst,.0,.0))

func _rack() -> void:
	hub=Vector2(0.,-263.)
	emitter(hub)
	free_k=smoothstep(.065,.858,clock)
	burst=sin(PI*free_k)
	_read_segments()

func _seat() -> void:
	var small := not is_instance_valid(rear)
	s=1. if tier==2 else (.915 if tier==1 else .632)
	hub=Vector2(-21.,-278.) if not small else Vector2(-193.,-237.)
	emitter(hub+Vector2.UP*105.)
	free_k=smoothstep(.0,.823,clock)
	pulse=free_k
	var pose := 15.*smoothstep(.112,1.13,t)
	var birth := smoothstep(.0,.533,t)
	var leave := 1.-smoothstep(.068,.683,left)
	var center := hub+Vector2.DOWN*(97.*(1.-birth)+27.*leave)
	edge=center+Vector2(-.063,-.248)*761.*s
	burst=sin(PI*free_k)
	place(layer,center,Vector2.ONE*761.*s,.0,.68 if small else .998,Vector4(pose,birth,leave,free_k))

func _distant() -> void:
	match kind:
		"begone":picture(rear,gradient,route,Vector2(146.,132.)*s,.0,.644*show_k,SUN)
		"arsenal":_armory(rear,false)
		"the_sealed_throne":
			picture(rear,gradient,edge,Vector2.ONE*183.*s,.0,.264*show_k,COPPER)
			picture(rear,gradient,hub+Vector2.DOWN*266.*s,Vector2(442.,28.)*s,.0,show_k,SUN)

func _read_segments() -> void:
	busy.clear()
	for ref in blades:
		var sword: Sprite2D=ref.get_ref()
		if not is_instance_valid(sword) or not sword.is_visible_in_tree() or sword.texture==null:continue
		var xf := inverse*sword.get_global_transform_with_canvas()
		var center := xf*sword.get_rect().get_center()
		var h := xf.y*sword.get_rect().size.y*.47
		if h.length()>20.:
			busy.append(center-h)
			busy.append(center+h)

func _spirit_trail() -> void:
	if clock<.0:
		var gain := smoothstep(.04,.21,t)
		glint(route,(13.+57.*arrive)*s,SUN,gain,-.523)
		light(route,Vector2(137.,49.)*s,COPPER,gain,-.525)
		return
	sparks(prelude,clock,SUN,224.*s,1.04,.93,7,4.15)
	glint(prelude,69.*s,IVORY,burst,.04)
	light(route,Vector2.ONE*144.*s,SUN,.381*(1.-free_k))
	for j in range(3):
		var start := prelude+Vector2(-68.*j,49.-19.*j)
		var u := smoothstep(.018*j,.469+.02*j,clock)
		var mid := hub+Vector2(-257.+j*41.,.0)
		trail(start,mid,hub+Vector2(-79.,167.+24.*j),hub,u*1.33,IVORY if j==1 else SUN,16.*s,1.-u*.87,.512)
	if free_k>.0:
		trail(hub,hub+Vector2(156.,-87.),wall(.527,.537),wall(.42,.812),free_k*1.12,SUN,28.*s,show_k,.348)

func _armory(n: Node2D,near: bool) -> void:
	for j in range(FORMATION.size()):
		if (j>=6)!=near:continue
		if tier==0 and j in [0,2,4]:continue
		var slot: Vector4=FORMATION[j]
		var age := t-.067*j
		var u := smoothstep(.0,.584,age)
		var a := smoothstep(.0,.272,age)*smoothstep(.044+.026*j,.414+.027*j,left)
		if a<.01:continue
		var deploy := 1.-pow(1.-u,2.17)
		var head := slot.w-.39*(1.-deploy)+.038*sin(3.61*t+.417*j)
		var dir := Vector2.from_angle(head)
		var side := Vector2(-dir.y,dir.x)
		var speed := (1.-deploy)*(.627+.37*deploy)
		var unit := s*lerpf(.42,1.,deploy)
		var extent := slot.z*unit
		var anchor := Vector2(slot.x,slot.y)*s+Vector2(-35.,-12.)*(1.-free_k)
		anchor+=dir*(73.*free_k+7.*sin(3.4*t+G*j))
		var q := anchor-dir*(214.+j*17.)*speed+side*11.*cos(t*3.6+j*1.07)
		q.y=minf(q.y,-119.*s)
		if tier==0 and absf(q.x)<161. and q.y> -351.:continue
		var tip := q+dir*extent*.45
		var guard := q-dir*extent*.241
		var base := q-dir*extent*.443
		for i in range(0,busy.size(),2):
			var pts := Geometry2D.get_closest_points_between_segments(base,tip,busy[i],busy[i+1])
			a*=smoothstep(24.,62.,pts[0].distance_to(pts[1]))
		var roll := .62+.38*absf(sin(t*1.73+j*5.26))
		var span := Vector2(extent*.148*roll,extent*.5)
		var hue := SUN if j%3 else COPPER
		var tilt := head+PI*.5
		var fade := .74+.26*deploy
		picture(n,gradient,q,Vector2(span.x*1.69,span.y*1.23),tilt,.61*a,hue)
		for v in range(3):
			var p := base+side*(v-1)*11.*s
			var tail_len := (63.+87.*v+437.*speed)*unit
			picture(n,gradient,p-dir*tail_len*.534,Vector2(tail_len,4.71+6.*speed),head,a*(.61+speed)*fade,hue)
		picture(n,BLADE,q,span,tilt,a,Color("9da0d7").lerp(IVORY,.07+.126*j))
		picture(n,gradient,guard,Vector2(62.,7.)*s,head,a*.923,SUN)
		picture(n,gradient,q+dir*extent*.11,Vector2(.403*extent,11.*unit),head,.67*a,SUN)
		for i in range(5+tier*3):
			var w := fposmod(i*.633+t*.976+.318*j,1.)
			var spark := guard-dir*unit*(54.+231.*w)+side*unit*(41.+w*17.)*sin(3.132*t+i*G)
			picture(n,gradient,spark,Vector2(17.+23.*speed,2.3)*unit,head,a*sin(PI*w),IVORY)
		picture(n,gradient,tip,Vector2.ONE*(28.+45.*speed)*s,.0,a,IVORY)
		picture(n,gradient,tip,Vector2(42.+58.*burst,3.56)*s,head,a,IVORY)
		var glimmer := sin(PI*smoothstep(.244,.908,age))
		picture(n,gradient,guard.lerp(tip,smoothstep(.244,.908,age)),Vector2(9.,71.)*unit,head-.326,a*glimmer,IVORY)
	if near:
		motes(hub,Vector2(428.,223.)*s,SUN,.79*show_k,.413,25)
		light(Vector2(18.,-24.),Vector2(296.,31.)*s,SUN,show_k*.54)

func _release() -> void:
	var pin := hub+Vector2(24.,217.)*s
	for j in range(3):
		var unlock := smoothstep(.024+j*.082,.499+j*.091,clock)
		var gain := show_k*smoothstep(.083,.343,t)*(1.-unlock)
		if gain<.01:continue
		var radius := Vector2(268.+j*25.+148.*unlock,61.+j*11.)*s
		var center := pin-Vector2.UP*(62.*unlock)+Vector2.UP*(58.+94.*j)*s
		for i in range(21+12*tier):
			var f := float(i)/float(21+12*tier)
			var theta := PI*f+t*1.63+2.31*j
			var p := center+(Vector2.from_angle(theta)*radius).rotated(-.26+.26*j)
			var angle := Vector2(-sin(theta)*radius.x,cos(theta)*radius.y).angle()-.26+.26*j
			if absf(p.x)<89. and p.y< -145.:continue
			light(p,Vector2(38.,6.)*s,COPPER,gain*.91,angle)
			light(p,Vector2(23.,1.9)*s,IVORY,gain*.941,angle)
	for j in range(21+tier*21):
		var u := fposmod(j*.713+t*.617,1.)
		var p := pin+Vector2((1. if j%2 else -1.)*(136.+201.*absf(sin(G*j))),-u*488.)*s
		p+=Vector2(49.*sin(7.*u+G*j),49.*cos(j*.746))*s
		var gain := sin(PI*u)*show_k
		light(p,Vector2(3.+j%4,13.+j%13)*s,COPPER,gain,.43*sin(j))
		draw_circle(p,(.86+float(j%3))*.86*s,Color(SUN,gain))
	glint(edge,62.*s,COPPER,show_k,.012)
	sparks(pin,clock-.096,COPPER,294.*s,-1.418,.923,7,3.71)

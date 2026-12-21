extends "res://astra_regent/scripts/astra_cp_base.gd"
# The three casts share a sky, not a physical gate. The original CUES
# still handle the short vault echoes and passive seal releases.
const SPIRIT := preload("res://astra_regent/scripts/astra_rp_v4_spirit.gd")
const LILAC := Color("d3b5ff")
const TIDE := Color("67fff1")
const SKY := """
 vec2 d=turn(.28)*pos;
 vec2 q=uv*.916+vec2(.031,.017)+gust*.009;
 float mist=gs((d.y-.273*d.x*d.x+.137*sin(5.*d.x+t*.57))*5.13);
 vec3 cloud=texture(TEXTURE,clamp(q,vec2(.001),vec2(.999))).rgb;
 vec3 hues=mix(pigment,vec3(.86,.65,1.),gas.g);
 col=vec3(.009,.017,.063)+cloud*.54+glitter(uv,t)*1.21;
 col+=hues*(.51*mist*gas.b+.146*haze(r,1.89)+.26*strike*haze(r,3.6));
 col+=vec3(.12,.29,.66)*gs((uv.y-.561)*6.3)*gs((uv.x-.284)*3.7);
 alpha=smoothstep(.0,.166,t)*.935*(1.-.764*cool);
"""
const DAWN := """
 vec2 off=pos+vec2(.0,.078);
 float dist=length(off);
 vec2 q=vec2(.46,.56)+turn(.16)*pos*.75+gust*.012;
 vec3 n=texture(TEXTURE,clamp(q,vec2(.002),vec2(.998))).rgb;
 float angle=atan(off.y,off.x+.0001);
 float rays=texture(flow,vec2(angle*1.56,dist*.51-.19*t)).r;
 float rise=gs((dist-.321-.147*phase_id)*8.);
 col=vec3(.019,.014,.074)+glitter(uv,t)+n*vec3(.586,.389,.839);
 col+=vec3(.208,.124,.502)*haze(dist,2.21)*(.53+rays*rays*1.95);
 col+=vec3(.924,.484,.235)*gs(dist*4.36)*(.56+1.11*rays);
 col+=vec3(.162,.495,.894)*rise*(.153+gas.b)*strike;
 col=col/(vec3(1.)+.46*col);
 alpha=.961*smoothstep(.0,.224,t)*(1.-.721*cool);
"""

# A foreshortened tidal pool. The near bank runs over the base of the
# spirit, while the far bank and the rising current stay behind it.
const WELL := CP+"""
void fragment(){
 vec2 p=(UV-.5)*vec2(3.12,2.14);
 float t=state.x;
 float gate=state.y;
 float hot=state.z;
 float front=state.w;
 vec2 q=p*vec2(1.,2.32);
 float r=length(q);
 float a=atan(q.y,q.x+.00001);
 vec2 pos=rot(.89*r+.493*t)*q;
 vec2 flow=vec2(r*1.17+.184*t,a*.63662-.36*t+1.38*r);
 vec3 gas=texture(mineral,flow).rgb;
 vec3 flake=texture(mineral,flow*vec2(2.,3.)+gas.rg*.113).rgb;
 float depth=pow(sat(.616*gas.b+.531*flake.g),2.);
 float thread=.5+.5*sin(a*3.+r*9.21-3.44*t+.71*gas.g);
 float lane=.612+.276*thread+.084*gas.r;
 float d=r-lane;
 float border=glow(d,18.)+glow(d-.047*flake.b,79.)*.96;
 float tide=glow(r-.778,6.9)*(.21+1.39*depth);
 float star=glow(r-.492,27.)*(.46+gas.g);
 float swirl=glow(r-.874,4.1)*pow(sat(flake.b+.081),4.)*1.63;
 vec3 fog=cloud(.5+.27*pos);
 vec3 col=vec3(.018,.024,.125)+fog*vec3(.42,.16,.82)*smoothstep(.21,.71,r);
 col+=vec3(.124,.387,1.)*(tide+swirl);
 col+=mix(vec3(.127,.957,.954),vec3(.929,.458,.982),thread)*border*(.362+.77*depth);
 col+=vec3(.941,.877,.526)*star*(.46+.59*hot);
 col+=vec3(.318,.942,1.)*pow(sat(border*gas.g),3.);
 float pool=1.-smoothstep(.48,.941,r);
 float rise=sat(-p.y*1.24);
 float stream=texture(mineral,vec2((p.x-.11*sin(3.7*p.y))*2.28,p.y*.53+.79*t)).r;
 float silk=pow(sat(stream+.182),3.)*glow(p.x-.074*sin(5.*p.y),4.18)*hot;
 float column=silk*smoothstep(.0,.163,rise)*(1.-smoothstep(.22,.99,rise))*(1.-front);
 col+=vec3(.541,.819,1.)*column*2.11;
 float opacity=sat(pool+tide+swirl+border+column)*(1.-smoothstep(1.06,1.49,r));
 opacity+=column*.81;
 if(front>.5)opacity*=smoothstep(-.026,.117,p.y)*smoothstep(.37,.741,r);
 COLOR=vec4(col,intensity*gate*sat(opacity));
}
"""

# The forge is a stream of stars in deep space. Its bright current
# sweeps from the distant blades towards the closest one.
const FORGE := CP+"""
void fragment(){
 vec2 p=(UV-.5)*2.;
 float t=state.x;
 float ready=state.y;
 float ignition=state.z;
 float u=p.x;
 float bend=.352-.817*u*u-.066*sin(5.73*u+.39*t);
 float y=p.y-bend;
 vec3 dust_a=texture(mineral,vec2(.667*u-t*.22,y*.82+.035*t)).rgb;
 vec3 dust_b=texture(mineral,vec2(1.91*u-t*.443,y*2.52)+dust_a.rg*.096).rgb;
 float warp=.108*(dust_a.r-.53)+.039*(dust_b.b-.57);
 float line=y+warp;
 float fire=glow(line+.018,13.)*(.16+.88*dust_b.r);
 float frost=glow(line,4.8)*pow(sat(dust_a.g+.33*dust_b.b),2.);
 float sweep=gaussian((u+.88-1.58*ready)*4.53);
 float edge=glow(line,48.)+.513*glow(line+.066-.056*dust_a.g,115.);
 vec3 c=vec3(.108,.157,.624)*frost*2.13+vec3(.137,.468,1.)*edge;
 c+=vec3(.784,.54,.217)*sweep*(fire+.78*edge+1.4*frost);
 c+=vec3(.578,.89,1.)*(.76*fire+pow(sat(edge),3.)*.61);
 vec2 channel=vec2(u*(1.+.39*y)*3.6,y*.264+t*.2);
 float flow=texture(mineral,channel+.027*dust_b.gr).g;
 float silk=pow(sat(flow+.142),4.)*glow(y+.32,2.17)*smoothstep(.0,.27,-y);
 c+=vec3(.253,.566,1.)*silk*1.514;
 float alpha=sat(frost*1.87+edge+fire+silk)*(.763+.237*ignition);
 alpha*=1.-smoothstep(.751,.993,abs(u));
 alpha*=1.-smoothstep(.741,.992,abs(p.y));
 COLOR=vec4(c,alpha*intensity);
}
"""

# Each tile is an independently rendered 3D pose. The dissolve follows
# mineral grain instead of changing the silhouette of the mesh.
const THRONE := CP+"""
vec2 tile(vec2 p,float i){
 vec2 index=vec2(mod(i,4.),floor(i*.25));
 return (index+clamp(p,vec2(.001),vec2(.999)))*.25;
}
void fragment(){
 float pose=state.x;
 float gate=state.y;
 float leave=state.z;
 float release=state.w;
 vec4 src=mix(texture(TEXTURE,tile(UV,floor(pose))),texture(TEXTURE,tile(UV,min(15.,floor(pose)+1.))),fract(pose));
 vec3 n=texture(mineral,UV*1.354).rgb;
 float z=1.-UV.y;
 float cut=z+.281*(n.g-.5);
 float edge=gate*1.44-.181-cut;
 float flow=glow(edge,28.)+glow(cut-leave*1.45+.237,36.);
 float keep=smoothstep(-.042,.082,edge)*(1.-smoothstep(cut+.134,cut+.331,leave*1.48));
 float band=glow(UV.y+.367*UV.x-.11-1.16*release,13.);
 vec3 c=src.rgb+vec3(.265,.742,1.)*flow;
 c+=vec3(.487,.544,.831)*band*(.21+src.g)*smoothstep(.01,.141,release);
 c+=vec3(.118,.074,.226)*z*n.g;
 COLOR=vec4(c,src.a*keep*intensity);
}
"""

var layer: Sprite2D
var near_bank: Sprite2D
var familiar: Node2D
var hub := Vector2.ZERO
var route := Vector2.ZERO
var edge := Vector2.ZERO
var s := 1.
var clock := .0
var arrive := .0
var free_k := .0
var sink := .0
var show_k := .0
var light_k := .0
var blades: Array[WeakRef]=[]
var busy := PackedVector2Array()

func _build() -> void:
	match kind:
		"begone":
			environment(TIDE,SKY,bank.v5_galaxy)
			layer=field("SeaOfStars",WELL,true)
			familiar=SPIRIT.new()
			familiar.name="AstraD_Min_I"
			add_child(familiar)
			familiar.bind("pounce",tier)
			familiar.hide()
			near_bank=field("SeaOfStars",WELL)
		"arsenal":
			environment(ICE,SKY,bank.v5_galaxy)
			layer=field("SwordRiver",FORGE,true)
			layer.show_behind_parent=true
			for item in _owned_blades():blades.append(weakref(item))
		"the_sealed_throne":
			environment(LILAC,DAWN,bank.v5_brine)
			layer=field("CrystalDais",THRONE,true,bank.c5_throne)
			layer.show_behind_parent=true

func _tick() -> void:
	s=lerpf(.37,1.,size_k)
	clock=ready_at("transform" if kind=="begone" else "power")
	power=beats("transform" if kind=="begone" else "power",.597)
	arrive=smoothstep(.0,.283,t)
	sink=1.-smoothstep(.079,.68,left)
	show_k=arrive*(1.-sink)
	match kind:
		"begone":_summon()
		"arsenal":_rack()
		"the_sealed_throne":_seat()

func _summon() -> void:
	hub=Vector2(249.,-119.)
	emitter(hub+Vector2.UP*117.)
	var up := smoothstep(.0,.231,clock)
	free_k=smoothstep(.39,.943,clock)
	var ebb := 1.-smoothstep(.308,.816,clock)
	var gate := show_k*ebb
	var size := Vector2(591.,373.)*s*(.547+.453*arrive)*(.69+.31*ebb)
	var angle := -.18+.042*sin(4.24*t)
	var water := Vector4(t,gate,power,.0)
	place(layer,hub,size,angle,1.,water)
	water.w=1.
	place(near_bank,hub,size,angle,.96 if clock>=.0 else .0,water)
	if clock<.0:return
	var arc := hub+Vector2(-43.*sin(4.53*clock),-186.*up-17.*sin(6.*clock))*s
	var dest := wall(.42,.809)
	route=arc.bezier_interpolate(arc+Vector2(-4.,-163.),dest+Vector2(132.,-131.),dest,free_k)
	if not familiar.has_meta("called"):
		familiar.set_meta("called",true)
		if OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":print("ASTRA_D actual MINION_STRIKE -> hand")
	familiar.pose(route,-.187*cos(6.51*clock)+.498*free_k,1.202*s*up*(1.-.92*free_k),clock,1.-free_k,.0)

func _rack() -> void:
	hub=Vector2(26.,-264.)
	emitter(hub)
	free_k=smoothstep(.256,.985,t)
	var view_room := maxf(.72,minf(1.,-wall(.012,.35).x/480.))
	s*=view_room
	var pulse_k := sin(PI*smoothstep(.0,.923,clock))
	var stage := Vector2(94.,-238.)+Vector2.UP*47.*free_k
	place(layer,stage,Vector2(1324.,633.)*s,-.097,show_k*(.37 if tier==0 else 1.),Vector4(t,free_k,pulse_k,.0))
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

func _seat() -> void:
	var quick := not is_instance_valid(rear)
	s=1. if tier==2 else (.916 if tier==1 else .666)
	hub=Vector2(-27.,-291.) if not quick else Vector2(-173.,-288.)
	emitter(hub)
	free_k=smoothstep(.026,.795,clock)
	pulse=free_k
	var pose := 15.*smoothstep(-.249,.678,clock)
	var birth := smoothstep(.012,.437,t)
	var leave := 1.-smoothstep(.158,.693,left)
	var center := hub+Vector2.DOWN*(63.*(1.-birth)+18.*leave)
	var size := 724.*s
	edge=center+Vector2(-.034,-.261)*size
	light_k=sin(PI*free_k)
	place(layer,center,Vector2.ONE*size,.0,.72 if quick else .986,Vector4(pose,birth,leave,free_k))

func _distant() -> void:
	match kind:
		"begone":
			picture(rear,gradient,hub,Vector2(288.,77.)*s,-.18,show_k*.64,TIDE)
		"arsenal":
			_armory(rear,false)
		"the_sealed_throne":
			picture(rear,gradient,edge,Vector2(173.,162.)*s,.0,.49*show_k,INDIGO)
			picture(rear,gradient,edge,Vector2(325.,15.)*s,-.04,light_k*.78,IVORY)
			picture(rear,gradient,hub+Vector2(0.,265.)*s,Vector2(357.,39.)*s,.0,.71*show_k,ICE)

func _draw() -> void:
	match kind:
		"begone":_spirit_trail()
		"arsenal":
			if not is_instance_valid(rear):_armory(self,false)
			_armory(self,true)
		"the_sealed_throne":_release()

func _spirit_trail() -> void:
	var ebb := 1.-smoothstep(.319,.776,clock)
	for i in range(16+19*tier):
		var a := i*G+2.39*t
		var level := fposmod(.7123*i+1.17*t,1.)
		var rad := (159.+47.*sin(3.741*i))*s*(1.-.58*level)
		var flare := sin(PI*level)*show_k*ebb
		var x := Vector2(cos(a),.377*sin(a)).rotated(-.18)*rad
		var p := hub+x-Vector2(0.,level*level*(47.+139.*power)*s)
		light(p,Vector2(8.+float(i%7),2.7)*s,TIDE if i%2 else LILAC,flare,a+PI*.5)
		if i%7==0:glint(p,6.*s,IVORY,flare)
	if clock<.0:return
	light(route,Vector2(127.,79.)*s,IVORY,power*.64)
	sparks(hub,clock,TIDE,147.*s,-1.51,.76,3,2.79)
	var from := hub+Vector2(-39.,-197.)*s
	var dest := wall(.42,.809)
	if clock>.392:
		trail(from,from+Vector2(-4.,-163.),dest+Vector2(132.,-131.),dest,free_k*1.164,GOLD,17.*s,show_k)

# A pair of banks seen in perspective, advancing from different depths.
# Reproject the player's own existing sword so the procession never stacks
# another blade over that card's actual prop.
func _armory(n: Node2D,near: bool) -> void:
	var count := 4 if tier>0 else 3
	for hand in [-1,1]:
		var side := float(hand)
		for j in range(count):
			var u := float(j)/float(count-1)
			if near!=(j==count-1):continue
			var phase := t-.097*j-(.068 if hand>0 else .0)
			var enter := smoothstep(.026,.539,phase)
			if enter<.014:continue
			var depart := 1.-smoothstep(.15+.062*j,.516+.057*j,left)
			var active := (1.-depart)*smoothstep(.06,.43,phase)
			if active<.008:continue
			var z := lerpf(-.71,.24,u)+.04*cos(2.91*t+2.84*u)
			var perspective := 1./(1.-z*.412)
			var length_px := (302.+73.*u)*s*perspective
			var spread := .087+.97*enter
			var tilt := side*(.098+.71*u)*spread+.133+.11*(1.-enter)+.072*sin(2.41*t+side*u*1.23)
			var dir := Vector2(sin(tilt),-cos(tilt))
			var shoulder := Vector2(side*(93.+114.*u)*spread,-21.+151.*u)
			var hand_at := hub+shoulder*s+Vector2(20.,-24.)*enter
			hand_at+=Vector2(.0,11.*sin(3.*phase+u*4.9))*s
			hand_at+=dir*(52.*free_k-33.*depart)*s
			var pos := hand_at+dir*length_px*(.237*enter-.297*(1.-enter))
			var tip := pos+.465*length_px*dir
			var clearance := 1.
			for i in range(0,busy.size(),2):
				var pair := Geometry2D.get_closest_points_between_segments(pos-dir*.39*length_px,tip,busy[i],busy[i+1])
				clearance=minf(clearance,smoothstep(24.,66.,pair[0].distance_to(pair[1])))
			if near and hand<0:
				clearance*=smoothstep(.007,.068,screen_uv(tip).x)
			var alpha := active*clearance
			var roll := .58+.41*absf(cos(.4+u*2.53+t*1.91))
			var size := Vector2(length_px*.149*roll,length_px*.5)
			var warm := sin(PI*smoothstep(.097,1.164,phase))
			var light_col := ICE if j%2==0 else LILAC
			var tone := Color("a4b6e9").lerp(WHITE,.26+.74*u)
			var pommel := pos-dir*length_px*.432
			var hilt := pos-dir*length_px*.236
			var back := pommel-dir*length_px*.137
			picture(n,gradient,back,Vector2(128.,38.)*s,.23*side,alpha*.624,light_col)
			picture(n,gradient,pommel,Vector2(48.,9.)*s,tilt,alpha,IVORY)
			picture(n,gradient,hilt,Vector2.ONE*73.*s,.0,alpha*.712,light_col)
			picture(n,gradient,pos,Vector2(size.x*2.1,size.y*1.35),tilt,alpha*.66,light_col)
			picture(n,BLADE,pos,size,tilt,alpha,tone)
			var sweep := smoothstep(.184,1.138,phase)
			var line := pos+dir*(sweep-.48)*length_px
			picture(n,gradient,line,Vector2(51.,6.)*s,tilt,warm*alpha,IVORY)
			picture(n,gradient,pos+dir*.136*length_px,Vector2(11.*s,.386*length_px),tilt,(.261+.537*warm)*alpha,ICE)
			picture(n,gradient,hilt,Vector2(57.,3.)*s,tilt-.08,alpha*.627,IVORY)
			for i in range(4+tier*2):
				var ratio := fposmod(.317*i+.784*t+.29*j,1.)
				var local := pommel+dir*(ratio-.21)*length_px*.67+Vector2(cos(tilt),sin(tilt))*sin(G*i+3.07*t)*28.*s
				picture(n,gradient,local,Vector2(2.3,10.+3.*(i%3))*s,tilt,alpha*sin(PI*ratio),IVORY)
			picture(n,gradient,tip,Vector2(61.,7.)*s,tilt-.37,alpha*(.34+.62*warm),SUN)
			picture(n,gradient,tip,Vector2.ONE*38.*s,.0,alpha*(.26+.74*warm),IVORY)
			if near and alpha>.05:
				sparks(hand_at,phase-.302,light_col,176.*s,dir.angle(),alpha*.76,2,1.2)
	if near:
		var shine := sin(PI*smoothstep(.16,.97,clock))
		light(Vector2(0.,-18.),Vector2(371.,29.)*s,ICE,show_k*.672)
		motes(hub,Vector2(391.,279.)*s,IVORY,show_k*.78,.614,28)
		glint(hub+Vector2(15.,-204.)*s,71.*s,ICE,shine,.0)

func _release() -> void:
	var pin := hub+Vector2(19.,219.)*s
	var crack := smoothstep(.058,.42,clock)
	var pulse_k := sin(PI*crack)
	# The bindings hug the arm rests and part in the middle. No solid
	# ornamental lock over the face or the sprite's centre.
	for flank in [-1,1]:
		var side := float(flank)
		var root := hub+Vector2(233.*side,-132.)*s
		for j in range(14):
			var f := float(j)/13.
			var curve := root.lerp(pin,f)+Vector2(side*37.,47.)*sin(f*PI)*s
			var w := smoothstep(.055+.071*(1.-f),.716-.268*f,clock)
			var q := curve+Vector2(side*(58.+96.*f),-121.+179.*f+63.*w)*w*s
			var a := show_k*(1.-smoothstep(.162,.97,w))*smoothstep(.194,.383,t)
			if a<.01:continue
			var tangent := pin-root+Vector2(side*37.,47.)*PI*cos(f*PI)*s
			var turn := tangent.angle()+side*w*(1.8+j*.47)
			var span := Vector2(tangent.length()/21.3,3.6+4.7*(j%2))*s
			var loop := PackedVector2Array()
			for k in range(17):
				loop.append(q+(Vector2.from_angle(k*TAU/16.)*span).rotated(turn))
			draw_polyline(loop,Color(Color("322565"),a*.97),5.1*s,true)
			draw_polyline(loop,Color(ICE if j%2 else IVORY,a),2.46*s,true)
			light(q,Vector2(23.,8.)*s,ICE,.38*a,turn)
			if j%3==0:glint(q,7.*s,IVORY,a,turn)
	if clock>=.0:
		glint(pin,(28.+71.*pulse_k)*s,SUN,1.-crack,.0)
		sparks(pin,clock-.108,ICE,224.*s,-1.71,.93,11,3.66)
	glint(edge,(19.+43.*light_k)*s,TIDE,show_k,.1)
	motes(hub,Vector2(351.,275.)*s,LILAC,show_k*.88,.79,31)

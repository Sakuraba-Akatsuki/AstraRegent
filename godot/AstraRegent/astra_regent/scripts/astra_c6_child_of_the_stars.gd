extends "res://astra_regent/scripts/astra_cp_base.gd"
const ALT := false
const BIRTH := """
 vec2 q=turn(.253)*pos;
 vec2 z=q*vec2(1.,1.82);
 float d=length(z);
 float spin=.243/(.154+d)+.297*t;
 vec2 arm=turn(spin)*z;
 vec2 coord=clamp(.47+arm*.626+gust*.021,vec2(.001),vec2(.999));
 vec3 deep=texture(TEXTURE,uv*.924+.023).rgb;
 vec3 haze1=texture(TEXTURE,coord).rgb;
 vec3 grit=texture(flow,arm*1.481+.103*gust).rgb;
 float disc=gs(d*1.69);
 float density=gs((arm.y+.032*grit.r)*11.14);
 float ray=pow(clamp(grit.b+.218*gas.r,.0,1.),3.);
 float wave=haze(d-phase_id*.671+.037*gust.r,19.7)*strike;
 col=vec3(.021,.009,.091)+deep*vec3(.551,.234,.528)+glitter(uv,t);
 col+=haze1*vec3(.267,.386,.712)*disc;
 col+=vec3(.462,.151,.624)*disc*(.176+density*(.33+grit.r)+ray*.79);
 col+=vec3(1.,.579,.211)*haze(d,6.1)*(.497+.43*strike+.86*ray);
 col+=vec3(.97,.779,.353)*haze(arm.y,51.)*disc*(.31+.73*grit.b);
 col+=vec3(.184,.662,1.)*wave*(.413+ray);
 col*=1.-smoothstep(.183,.483,t)*.83*gs(d*3.47);
 col=col/(vec3(1.)+.394*col);
 alpha=smoothstep(.0,.18,t)*(.946-.562*cool);
"""
const HATCH := CP+"""
vec2 tile(vec2 p,float i){
 return (vec2(mod(i,5.),floor(i*.2))+clamp(p,vec2(.001),vec2(.999)))*.2;
}
void fragment(){
 float f=state.x;
 vec4 first=texture(TEXTURE,tile(UV,floor(f)));
 vec4 last=texture(TEXTURE,tile(UV,min(24.,1.+floor(f))));
 vec4 src=mix(first,last,fract(f));
 float t=state.y;
 vec2 p=UV-.5;
 vec3 n=texture(mineral,UV*1.368+vec2(.021*t,.127*t)).rgb;
 float d=length(p)+.07*(n.g-.5);
 float wake=state.z*.886-d;
 float fade=state.w*.97+d-.937;
 float edge=glow(wake,41.)+glow(fade,33.);
 vec3 c=src.rgb+vec3(.316,.896,1.)*edge;
 c+=vec3(.246,.312,.714)*pow(sat(n.b+.123),5.)*smoothstep(.12,.427,d);
 COLOR=vec4(c,src.a*intensity*smoothstep(-.086,.037,wake)*(1.-smoothstep(-.153,.114,fade)));
}
"""
const BINARY := CP+"""
void fragment(){
 vec2 p=(UV-.5)*3.26;
 float t=state.x;
 float hot=state.y;
 float companion=state.z;
 float d=length(p);
 float z=sqrt(max(.0,1.-dot(p,p)));
 vec2 uv=vec2(atan(p.x,z+.001)*.396+.12*t,asin(clamp(p.y,-1.,1.))*.396);
 vec3 gas=texture(mineral,uv*.91).rgb;
 vec3 hotgas=texture(mineral,uv*3.46+gas.rb*.11+vec2(.0,.191*t)).rgb;
 vec3 bubbles=texture(mineral,uv*7.11+hotgas.rg*.028).rgb;
 float cell=gas.b*.36+hotgas.g*.42+bubbles.g*.22;
 float a=atan(p.y,p.x+.001);
 float noisy=texture(mineral,vec2(a*.7958,d*.627-t*.36)).g;
 float border=d-.978+.186*(noisy-.54);
 float edge=glow(border,32.)+.21*glow(border+.011,9.);
 vec3 cool=mix(vec3(.93,.105,.017),vec3(.061,.296,.887),companion);
 vec3 bright=mix(vec3(1.,.708,.213),vec3(.31,.923,.994),companion);
 float corona=glow(d-.91,4.6)*(.547+hot*.357);
 vec3 c=cool*(.352+.975*cell+.517*edge)+bright*(.12+.579*edge+hot*.09);
 c+=vec3(.814,.931,.996)*pow(sat(cell*1.187+.046*hot),5.)*(.384+.88*z);
 c+=bright*pow(sat(cell),2.)*1.073;
 c*=.51+.67*z;
 c+=bright*glow(d-.971,55.)*(.67+.33*noisy);
 float solid=1.-smoothstep(.95,.996,d);
 float spout=glow(border-.384*pow(noisy,2.),21.1)*(.286+.63*noisy);
 float alpha=sat(solid+corona+edge+spout)*(1.-smoothstep(1.36,1.608,d));
 COLOR=vec4(c+bright*spout,alpha*intensity);
}
"""
var infant: Sprite2D
var primary: Sprite2D
var sibling: Sprite2D
var hub := Vector2.ZERO
var warmth := .0
var active := .0
var release := .0
var sun_pos := Vector2.ZERO
var ice_pos := Vector2.ZERO
var phase_k := .0
var stage := .0
var s := 1.

func _build() -> void:
	environment(ICE,BIRTH,bank.v5_brine)
	if ALT:
		primary=field("BinaryLight",BINARY,true)
		sibling=field("BinaryLight",BINARY,true)
	else:
		infant=field("DragonWakes",HATCH,true,bank.c6_hatchling)

func _tick() -> void:
	var h := ready_at("power")
	warmth=beats("power",.791)
	phase_k=smoothstep(.021,.713,h)
	stage=smoothstep(.063,.517,t)
	release=1.-smoothstep(.061,.526,left)
	active=smoothstep(.019,.204,t)*(1.-release)
	s=lerpf(.32,1.,size_k)
	hub=Vector2(265.,-389.-49.*phase_k) if not ALT else Vector2(274.,-426.)
	if tier==0:hub+=Vector2(17.,64.)
	emitter(hub)
	power=warmth
	pulse=phase_k
	if not ALT:
		var f := clampf((t-.176)/1.216,.0,1.)
		var size := (209.+269.*stage+79.*phase_k)*s
		var p := hub+Vector2(-36.+sin(4.*t)*42.,91.*(1.-stage)+16.*cos(5.4*t))*s
		place(infant,p,Vector2.ONE*size,-.192+.233*f,active,Vector4(f*24.,t,stage,release))
		return
	var v := -1.384+t*4.766
	var orbit := Vector2.from_angle(v)
	var d := Vector2(326.,127.)*orbit
	var dist := d.rotated(-.277)*stage*s
	sun_pos=hub-dist*.38
	ice_pos=hub+dist*.67
	var r := s*stage*(1.-.174*release)
	primary.z_index=1 if orbit.y<.0 else 0
	sibling.z_index=0 if orbit.y<.0 else 1
	place(primary,sun_pos,Vector2.ONE*327.*r*(1.-.156*orbit.y),-.34,active,Vector4(t,warmth,.0,.0))
	place(sibling,ice_pos,Vector2.ONE*211.*r*(1.+.212*orbit.y),.31,active,Vector4(t,warmth,1.,.0))

func _distant() -> void:
	if ALT:
		picture(rear,gradient,sun_pos,Vector2.ONE*214.*s,.0,active*.79,SUN)
		picture(rear,gradient,ice_pos,Vector2.ONE*184.*s,.0,active*.82,ICE)
	else:
		picture(rear,gradient,hub,Vector2(348.,133.)*s,-.08,active*.513,INDIGO)
		picture(rear,gradient,hub,Vector2(379.,16.)*s,-.09,active*warmth*.43,IVORY)

func _draw() -> void:
	var h := ready_at("power")
	if ALT:
		var delta := ice_pos-sun_pos
		for j in range(3):
			var a := fposmod(j*.317+t*1.62,1.)
			var side := delta.orthogonal()*(.24+.182*sin(3.*t+j))
			var p := sun_pos+.207*delta
			var q := ice_pos-.137*delta
			trail(p,p+side,q-side,q,a*1.26,IVORY if j==0 else ICE,18.*s,active*sin(PI*a),.747)
		corona(hub,Vector2(349.,142.)*s,-.277,1.91*t,.823*active,ICE,51)
		for i in range(27+12*tier):
			var u := fposmod(i*.75488+t*.939,1.)
			var side := delta.orthogonal()*(.24+.079*sin(t*3.1+i*G))
			var p := sun_pos.bezier_interpolate(sun_pos+side,ice_pos-side,ice_pos,u)
			var hue := SUN.lerp(ICE,u)
			glint(p,(4.+float(i%8))*s,hue,sin(u*PI)*active,.21*t)
	else:
		corona(hub+Vector2.DOWN*91.*s,Vector2(181.,61.)*s,-.11,t*2.9,.89*active,SUN,46)
		for j in range(19+tier*14):
			var v := fposmod(j*.651+t*.728,1.)
			var axis := Vector2.from_angle(j*G+t*.317)
			var p := hub+axis*Vector2(311.,227.)*s*(.863+v*.34)
			glint(p,(4.+13.*absf(cos(2.7*j)))*s,ICE if j%3 else SUN,active*sin(PI*v),-.141+t)
	if h<.0:return
	sparks(hub,h-.023,ICE,278.*s,-1.615,active,7,6.28)
	var u := smoothstep(.165,.921,h)
	var start := hub+Vector2(-52.,79.)*s
	var c := start+Vector2(-197.,-11.)
	var d := HEART+Vector2(-154.,44.)
	trail(start,c,d,HEART,u*1.211,IVORY,19.*s,active,.439)
	glint(start.bezier_interpolate(c,d,HEART,u),33.*s,ICE,active,.312)

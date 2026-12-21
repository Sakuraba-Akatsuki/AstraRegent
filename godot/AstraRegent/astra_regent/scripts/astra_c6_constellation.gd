extends "res://astra_regent/scripts/astra_cp_base.gd"
const ALT := true
# The recipient is an ally, not a second emitter. The cold and warm
# strands share the same course from the caster to that ally.
const DEEP := """
 vec2 p=turn(-.119)*pos;
 vec2 z=p*vec2(.943,1.79);
 float d=length(z);
 float swirl=.58/(d+.221)+.344*t;
 vec2 q=turn(swirl)*z;
 float u=atan(q.y,q.x+.0001);
 vec3 band=texture(TEXTURE,clamp(.496+.51*q+.032*gust,vec2(.001),vec2(.999))).rgb;
 vec3 grains=texture(flow,q*vec2(1.26,1.71)+.047*gust).rgb;
 float shell=gs((d-.281+.095*gas.r)*4.1);
 float lane=pow(clamp(.49+.51*cos(2.*u+1.34*grains.g),.0,1.),2.)*shell;
 vec3 tint=mix(vec3(.84,.285,.167),vec3(.138,.676,.871),smoothstep(-.71,.714,sin(u)));
 col=vec3(.009,.022,.096)+band*.412+glitter(uv,t);
 col+=tint*lane*(.337+1.07*grains.r)+vec3(.688,.447,.273)*haze(d,3.)*(.34+strike);
 col+=vec3(.74,.88,1.)*haze(d,26.)*(.44+strike);
 col=col/(vec3(1.)+.27*col);
 alpha=smoothstep(.0,.157,t)*(.967-.644*cool);
"""
const STREAM := CP+"""
void fragment(){
 float tick=state.x;
 float head=state.y;
 float s=state.z;
 float x=UV.x;
 float wave=sin(x*3.141593);
 float y=UV.y-.806+wave*.546;
 float dx=head-x;
 vec3 n=texture(mineral,vec2(x*1.93-1.67*tick,y*1.347+tick*.394)).rgb;
 vec3 eddy=texture(mineral,vec2(x*.736-.83*tick,y*5.45)+.082*n.gr).rgb;
 float blur=y+.064*wave*(n.b-.49);
 float bank=.043*wave*sin(10.91*x-6.14*tick);
 float gold=glow(blur-bank,56.)+.34*glow(blur-bank,16.);
 float blue=glow(blur+bank+.022*wave,31.)+.42*glow(blur+bank,13.);
 float core=glow(blur,127.);
 float mist=glow(blur,10.)*pow(sat(.777*n.g+.61*eddy.r),2.);
 float comet=glow(dx,13.)*glow(blur,14.);
 float gain=smoothstep(-.012,.04,dx)*(1.-smoothstep(.36,.96,dx));
 gain*=smoothstep(.0,.053,x)*(1.-smoothstep(.937,.999,x));
 vec3 c=vec3(.133,.519,1.)*(blue+.953*mist)+vec3(1.,.633,.183)*gold;
 c+=vec3(.922,.888,.784)*(.473*core+.53*comet);
 float a=sat(gold+blue+mist+core)*gain;
 COLOR=vec4(c,a*intensity);
}
"""
var river: Sprite2D
var launch := Vector2.ZERO
var land := Vector2.ZERO
var apex := Vector2.ZERO
var normal := Vector2.UP
var height := .0
var u := .0
var scale_k := 1.
var awake := .0
var arrival_k := .0
var stamp := -1.

func _build() -> void:
	environment(ICE,DEEP,bank.v5_galaxy)
	river=field("ConvergingRiver",STREAM,true)

func _at(f: float) -> Vector2:
	return launch.lerp(land,f)+normal*height*sin(f*PI)

func _tick() -> void:
	scale_k=lerpf(.358,1.,size_k)
	awake=smoothstep(.0,.114,t)*(1.-smoothstep(.149,.964,finish))
	var side := 1. if target.x>=.0 else -1.
	launch=Vector2(79.*side,-194.)
	land=target+Vector2(0.,-32.)
	var delta := land-launch
	var tilt := Vector2(absf(delta.x),side*delta.y).angle()
	normal=Vector2.UP.rotated(tilt)
	height=clampf(absf(delta.x)*.383+186.,214.,313.)*scale_k
	apex=_at(.5)
	emitter(apex)
	for key in ["energy","draw","block"]:
		if moment.has(key) and stamp<.0:stamp=float(moment[key])
	u=smoothstep(.063,.751,t)
	var transit := t-stamp if stamp>=.0 else -1.
	if transit>=.0:u=maxf(u,lerpf(smoothstep(.063,.751,stamp),1.,smoothstep(.0,.133,transit)))
	arrival_k=fade_at(transit,.743)
	power=arrival_k
	var extent := height/.546
	place(river,launch.lerp(land,.5)+normal*extent*.306,Vector2(maxf(1.,delta.length()),extent),tilt,awake*(.673 if tier==0 else .947),Vector4(t,u,scale_k,.0))
	river.flip_h=side<.0

func _distant() -> void:
	for i in range(26+22*tier):
		var v := fposmod(i*.413+.556*t,1.)
		var off := Vector2.from_angle(G*i+.23*t)*Vector2(304.,223.)*scale_k
		var p := launch+off*(1.-v*v)+normal*96.*sin(PI*v)
		var a := sin(PI*v)*awake*(1.-u)
		picture(rear,gradient,p,Vector2(13.+(i%6),3.)*scale_k,off.angle(),a,ICE if i%3 else SUN)

func _draw() -> void:
	var a := (1.-smoothstep(.667,1.138,t))*awake
	var head := _at(u)
	light(launch,Vector2(117.,72.)*scale_k,ICE,(1.-u)*awake*.681)
	for i in range(22+16*tier):
		var f := fposmod(.616*i+.941*t,1.)
		var k := clampf(u-.62*f,.0,1.)
		var arc := sin(k*PI)
		if arc<.015:continue
		var p := _at(k)+normal*(13.+53.*f)*sin(4.15*i+11.*k-5.*t)*arc*scale_k
		var q := _at(maxf(.0,k-.036))-_at(k)
		var hue := ICE if i%3 else SUN
		light(p,Vector2(16.+i%13,2.6)*scale_k,hue,a*(1.-f),q.angle())
		if i%4==0:glint(p,(7.+6.*arc)*scale_k,hue,a*(1.-f),.23*t)
	# A single travelling star makes it clear which player is giving.
	# Keep the tail behind it, including on the other client's mirrored view.
	var radius := (22.+23.*sin(PI*u))*scale_k
	var axis := .288*t+.174
	light(head,Vector2.ONE*radius*2.21,SUN,a*.86)
	for j in range(2):
		var body := PackedVector2Array()
		for n in range(8):
			var r := radius*(.312 if n%2 else (.759 if n%4 else 1.))
			body.append(head+Vector2.from_angle(PI*.25*n+axis)*r*(1. if j==0 else .584))
		draw_colored_polygon(body,Color(SUN if j==0 else WHITE,a*.957))
	glint(head,1.21*radius,IVORY,a,axis)
	if stamp<.0:return
	# A separate landing for each confirmed benefit. No fake confirmations
	# for director-only samples or interrupted casts.
	for i in range(3):
		var key: String=["draw","energy","block"][i]
		if not sig.has(key):continue
		var age := ready_at(key)
		var f := smoothstep(.0,.406,age)
		var hue: Color=[Color("c6a5ff"),SUN,ICE][i]
		var v := Vector2.from_angle(-2.396+.807*i)
		var outer := land+v*(146.-67.*f)*scale_k
		var glow := fade_at(age,.593)*awake
		trail(land,outer+v.orthogonal()*33.,outer-v.orthogonal()*22.,target,f*1.27,hue,19.*scale_k,glow,.63)
		glint(outer,(18.+14.*sin(PI*f))*scale_k,hue,glow,.216)
	if sig.has("block"):
		var dt := ready_at("block")
		var guard := fade_at(dt,.715)
		var center := target+Vector2.DOWN*111.
		var phase := smoothstep(.0,.42,dt)
		for j in range(19):
			var angle := j*TAU/19.+phase*.96
			var radii := Vector2(94.+53.*phase,19.+17.*phase)*scale_k
			var p := center+Vector2.from_angle(angle)*radii
			light(p,Vector2(41.,4.)*scale_k,ICE,guard*.72,-.183*cos(angle))
		for j in range(2):
			var flip := 1. if j else -1.
			var source := target+Vector2.UP*146.*scale_k
			var c := target+Vector2(174.*flip,-159.)*scale_k
			var d := center+Vector2(flip*168.,13.)*scale_k
			var run := smoothstep(.036,.42,dt)
			trail(source,c,d,center,run*1.14,ICE,23.*scale_k,guard,.731)
			glint(source.bezier_interpolate(c,d,center,run),24.*scale_k,ICE,guard,axis)
	light(land,Vector2(107.,156.)*scale_k,GOLD,.42*arrival_k)

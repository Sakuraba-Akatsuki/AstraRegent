extends Node2D
# Each real Pillar of Creation flash contributes one strand to this canopy.
# Both planes follow the actor, including when another card owns the sky.
const CLOUD := preload("res://astra_regent/vfx/rp_v2_clouds.png")
const DUST := preload("res://astra_regent/vfx/rp_v2_pillars.png")
const FLOW := preload("res://astra_regent/vfx/rp_v2_flow.png")
const STARS := preload("res://astra_regent/vfx/rp_v2_stars.png")
const DISC := preload("res://astra_regent/vfx/rp_v2_cradle.png")
const SHELL := preload("res://astra_regent/vfx/rp_v2_canopy.png")
const CAUSTIC := preload("res://astra_regent/vfx/rp_v2_caustics.png")
const FORGE := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform sampler2D stars : source_color,filter_linear,repeat_disable;
uniform sampler2D columns : source_color,filter_linear,repeat_disable;
uniform sampler2D silk : filter_linear,repeat_enable;
uniform vec4 tempo;
uniform float opacity;
float g(float a){return exp(-a*a);}
void fragment(){
 float age=tempo.x;
 float beat=tempo.y;
 float boost=tempo.z;
 float dt=tempo.w;
 vec2 p=UV-.5;
 vec2 d=(UV-vec2(.5,.289))*vec2(1.26,1.);
 float r=length(d);
 float theta=atan(d.y,d.x+.00001);
 float launch=smoothstep(0.,.23,age);
 float star=g((beat-.183)*6.)*(1.-.28*boost);
 float rest=smoothstep(.61,1.18,beat);
 vec2 n=texture(silk,UV*1.65+vec2(.083,-.046)*age).rg-.5;
 vec2 spiral=vec2(-d.y,d.x)*(.136+.15*boost)*g(r*3.);
 vec2 uv=(p*.83+.5)+.032*n+spiral+vec2(.0,.026*age);
 vec3 gas=texture(TEXTURE,uv).rgb;
 float ripples=pow(max(0.,gas.g*.63+gas.r*.59-.127),1.5);
 vec3 color=vec3(.018,.041,.119)+vec3(.03,.32,.36)*ripples;
 color+=vec3(.069,.2,.36)*gas.b*g(r*3.);
 color+=vec3(.375,.204,.064)*ripples*star;
 float shine=g(r*5.);
 color+=vec3(.72,.303,.067)*shine*(.58+.62*star);
 vec4 snow=texture(stars,clamp(uv+.04*n,vec2(.0),vec2(1.)));
 color+=snow.rgb*snow.a*(.56+.32*gas.b+star*.26);
 // Forked pillars rise from each side. The near, cooler dust is in front.
 for(int j=0;j<3;j++){
    float i=float(j);
    float dir=i<.5?1.:-1.;
    if(j==2){dir=1.;}
    float height=.71-.097*i;
    vec2 origin=vec2(j==2?.498:.5-.179*dir,.193+.041*i+.176*(1.-launch)+.128*rest);
    vec2 q=(UV-origin)/vec2(.32-.037*i,height);
    q.x=q.x*dir+.5+.32*q.y+.048*sin(age*3.+q.y*3.+i);
    q+=n*.038;
    vec2 fetch=clamp(q,vec2(.003),vec2(.997));
    vec4 pillar=texture(columns,vec2((fetch.x+i)/3.,fetch.y));
    float nearStar=g(r*4.31);
    vec3 plasma=pillar.rgb*vec3(1.,.925,.859)+vec3(.075,.12,.18)*gas.g;
    plasma+=vec3(.25,.164,.039)*nearStar*star;
    color=mix(color,plasma,pillar.a*launch*(j==2?.68:.94));
 }
 float mantle=pow(.5+.5*cos(theta*11.+3.3*gas.g+age*1.08),6.);
 color+=vec3(.23,.42,.44)*mantle*g((r-.184)*5.)*(.19+.41*star);
 float radius=length(p*vec2(1.77,1.69))-.05*n.r-.096*gas.g;
 float mask=(1.-smoothstep(.53,.938,radius))*smoothstep(.0,.128,UV.y)*(1.-smoothstep(.78,.977,UV.y));
 mask*=smoothstep(.0,.104,UV.x)*(1.-smoothstep(.889,1.,UV.x));
 COLOR=vec4(color,opacity*mask*(1.-.66*rest));
}
"""
const GLASS := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform sampler2D silk : filter_linear,repeat_enable;
uniform vec4 tempo;
uniform float opacity;
float g(float a){return exp(-a*a);}
void fragment(){
 vec2 v=UV-.5;
 float t=tempo.x;
 float dt=tempo.y;
 float p=tempo.z;
 float q=tempo.w;
 float a=atan(v.y,v.x+.00001);
 float r=length(v);
 float front=smoothstep(.235,.731,t);
 float s=clamp(UV.y*.917+.063*abs(v.x),0.,1.);
 float alpha=smoothstep(s-.1,s+.064,front*1.12-.073);
 float wave=g((s-smoothstep(.134,.734,dt)) * 12.);
 vec2 shift=texture(silk,UV*1.91+vec2(.03,-.23)*t).rg-.5;
 vec4 pane=texture(TEXTURE,UV+.005*shift);
 vec3 tint=mix(vec3(.103,.596,.918),vec3(1.,.744,.286),p);
 float rim=g((r-.411+.013*shift.x)*29.);
 float shimmer=pow(.5+.5*sin(13.*a-7.3*t+7.*shift.y),4.);
 vec3 color=pane.rgb+tint*(.61*wave+.28*shimmer)*rim;
 float density=pane.a+.27*rim*shimmer+.43*wave*rim;
 float release=smoothstep(.74,1.21,dt);
 float erosion=smoothstep(.0,.34,1.23-release-.126*shift.y-.23*s);
 COLOR=vec4(color,min(1.,density)*alpha*opacity*erosion*smoothstep(.21,.352,r));
}
"""
const IVORY := Color("fff8d5")
const OCEAN := Color("63eaff")
const FIRE := Color("ffab45")
const GOLD := Color("ffd369")
const AXIS := Vector2(0.,-176.)
static var nebula_code: Shader
static var plate_code: Shader
var tier := 0
var sky: Node2D
var cloud: Sprite2D
var shield: Sprite2D
var glow: Texture2D
var times: Array[float]=[]
var n := 1
var age := 0.
var latest := 0.
var zoom := 1.
var seed := Vector2.ZERO
var surge := 0.
var charge := 0.

func start(quality: int, radial: Texture2D, back: Control) -> void:
	tier=quality
	glow=radial
	zoom=[.68,.87,1.][tier]
	if tier==0:
		return
	if nebula_code==null:
		nebula_code=Shader.new()
		nebula_code.code=FORGE
		plate_code=Shader.new()
		plate_code.code=GLASS
	if is_instance_valid(back):
		sky=Node2D.new()
		sky.name="AstraBirthSky_"+str(get_instance_id())
		sky.hide()
		back.add_child(sky)
		cloud=Sprite2D.new()
		cloud.texture=CLOUD
		var shader := ShaderMaterial.new()
		shader.shader=nebula_code
		shader.set_shader_parameter("silk",FLOW)
		shader.set_shader_parameter("stars",STARS)
		shader.set_shader_parameter("columns",DUST)
		cloud.material=shader
		sky.add_child(cloud)
	shield=Sprite2D.new()
	shield.texture=SHELL
	var coating := ShaderMaterial.new()
	coating.shader=plate_code
	coating.set_shader_parameter("silk",FLOW)
	shield.material=coating
	add_child(shield)

func clear() -> void:
	hide()
	if is_instance_valid(sky):
		sky.hide()
		sky.queue_free()
	sky=null
	cloud=null

func _exit_tree() -> void:
	clear()

func step(t: float,live: float,markers: Array[float],count: int) -> void:
	age=t
	times=markers
	latest=t-times.back()
	n=count
	charge=clampf((n-1.)/3.,.0,1.)
	surge=exp(-pow((latest-.172)*6.,2.))*(1.-.3*charge)
	var scale_up := 1.+.03*surge+.029*charge
	var anchor := AXIS+Vector2(0.,-134.*zoom)
	seed=anchor+Vector2(0.,-139.*zoom+13.*cos(t*4.)-9.*surge)
	if is_instance_valid(sky):
		var layer := sky.get_parent() as Control
		if is_instance_valid(layer):
			sky.transform=layer.get_global_transform_with_canvas().affine_inverse()*get_global_transform_with_canvas()
			sky.visible=live>.003
			cloud.position=anchor
			cloud.scale=Vector2(914.,659.)*zoom*scale_up/cloud.texture.get_size()
			var ms := cloud.material as ShaderMaterial
			ms.set_shader_parameter("tempo",Vector4(t,latest,charge,float(tier)))
			ms.set_shader_parameter("opacity",live*(.78 if tier==1 else .971))
	if is_instance_valid(shield):
		shield.position=AXIS+Vector2(0.,-13.)
		shield.scale=Vector2(452.,382.)*lerpf(.94,1.,zoom)*scale_up/SHELL.get_size()
		var sm := shield.material as ShaderMaterial
		sm.set_shader_parameter("tempo",Vector4(t,latest,charge,float(tier)))
		sm.set_shader_parameter("opacity",live*(.76 if tier==1 else .935))
	queue_redraw()

func tex(source: Texture2D,p: Vector2,r: Vector2,rot: float,a: float,c: Color=Color.WHITE) -> void:
	if a<.004 or minf(r.x,r.y)<.31:
		return
	draw_set_transform(p,rot)
	draw_texture_rect(source,Rect2(-r,r*2.),false,Color(c,clampf(a,0.,1.)))
	draw_set_transform(Vector2.ZERO)

func shine(p: Vector2,r: float,c: Color,a: float,ang: float=.0) -> void:
	if a<.007 or r<1.:
		return
	tex(glow,p,Vector2.ONE*r*1.79,ang,.58*a,c)
	tex(glow,p,Vector2(r*1.6,r*.129),ang,a,IVORY)
	tex(glow,p,Vector2(r*.097,r*1.16),ang,a,Color.WHITE)
	if r>18.:
		draw_circle(p,maxf(1.,r*.089),Color(Color.WHITE,a))

func _draw() -> void:
	if times.is_empty():
		return
	var birth := smoothstep(.0,.192,age)
	var sink := smoothstep(.39,1.13,latest)
	var lit := 1.-sink
	var orbit := age*2.5+.43*charge
	var r := zoom*birth*(.95+.14*charge+.18*surge-.74*sink)
	var angle := -.27+.088*sin(orbit)
	if not is_instance_valid(sky):
		for i in range(3):
			var h := (145.-26.*i)*birth
			var rect := Rect2(seed+Vector2((i-1.)*71.-h*.29,12.*i-8.),Vector2(.58*h,h))
			if h>.51:
				draw_texture_rect_region(DUST,rect,Rect2(i*480.,0.,480.,864.),Color(1.,1.,1.,lit*.71))
	# Differential rotation of the two accretion planes. The central source is
	# outside the player's face and the stock feedback on the right.
	tex(glow,seed,Vector2(227.,139.)*zoom,angle,.52*lit,FIRE)
	tex(DISC,seed,Vector2(147.,93.)*r,angle,.91*lit)
	tex(DISC,seed,Vector2(106.,81.)*r,-.18-age*.52,.57*lit,Color("fff3c5"))
	shine(seed,(29.+45.*surge)*r,IVORY,lit*.87,angle+.15)
	for i in range(11+tier*9):
		var f := fposmod(i*.618+.81*age,1.)
		var loc := Vector2.from_angle(i*2.39996+orbit+f*2.)*Vector2(185.,79.)*(1.-f)*r
		var pos := seed+loc.rotated(angle)
		shine(pos,6.+(i%7)*1.07,IVORY,lit*sin(f*PI),angle)
	# Each flash has a finite wake. Only one cloud, one canopy and one sound
	# survive a burst. Flow alternates sides, echoing the card generation order.
	for j in range(times.size()):
		var elapsed := age-times[j]
		if elapsed>=.895:
			continue
		var ordinal := n-times.size()+j
		for side in [-1.,1.]:
			_strand(elapsed,side,ordinal)
	var latch := smoothstep(.29,.62,age)
	var release := smoothstep(.72,1.24,latest)
	var guard := latch*(1.-release)
	if tier==0:
		tex(SHELL,AXIS+Vector2.UP*12.,Vector2(196.,173.),.0,guard*.71)
	var light := GOLD if n>1 else OCEAN
	var edge := AXIS+Vector2.UP*176.
	shine(edge,51.*zoom,IVORY,guard,.16)
	tex(CAUSTIC,Vector2(0.,-29.),Vector2(257.,43.)*zoom,.03,guard*.78)
	tex(glow,Vector2(0.,-33.),Vector2(304.,47.)*zoom,.0,.49*guard,light)
	# Material glints run down the sides of the dome and settle at the base.
	for side in [-1.,1.]:
		for j in range(7):
			var f := j/6.
			var reach := f*PI
			var v := Vector2(sin(reach)*side*204.,-cos(reach)*167.-13.)
			var u := latest-.224-.41*f
			var wave := exp(-pow(u*8.,2.))
			shine(AXIS+v,(24.+19.*wave)*zoom,light,wave*.94,side*.24)
		for i in range(4+5*tier):
			var f := fposmod(i*.381-age*.764,1.)
			var p := AXIS+Vector2(side*(172.+52.*sin(7.21*i+age*2.)),171.-346.*f)
			shine(p,zoom*(9.+i%8),IVORY,sin(f*PI)*guard*.77,.19)

func _strand(t: float,side: float,j: int) -> void:
	var progress := clampf((t-.069)/.611,0.,1.)
	if progress<=.0:
		return
	var alpha := smoothstep(.0,.115,t)*(1.-smoothstep(.53,.873,t))
	var warm := (j%2==0 and side<0.) or (j%2==1 and side>0.)
	var color := GOLD if warm else OCEAN
	var count := 11+7*tier
	var tip := seed
	var start := seed+Vector2(19.*side,5.)
	var spread := (220.+18.*sin(j*3.86))*lerpf(.93,1.,zoom)
	var a := seed+Vector2(side*spread,-57.+39.*sin(j*1.887))
	var b := AXIS+Vector2(side*(spread+92.),71.-32.*cos(j*1.732))
	var end := AXIS+Vector2(side*49.,145.)
	var prev := start
	var curve := PackedVector2Array()
	var tints := PackedColorArray()
	for i in range(count+1):
		var f := float(i)/count
		var u := clampf(progress-(1.-f)*.54,0.,1.)
		var pos := start.bezier_interpolate(a,b,end,u)
		pos+=Vector2(sin(17.*u+j*2.4+age*5.),cos(14.*u+age*5.))*(10.*sin(u*PI))
		if u>0. and i>0:
			var vec := pos-prev
			var w := f*zoom*alpha
			tex(glow,(prev+pos)*.5,Vector2(vec.length()+19.,22.*w),vec.angle(),.65*w,color)
			curve.append(pos)
			tints.append(Color(color,.9*w))
			var drift := Vector2(sin(2.41*i+j),cos(4.3*i-j))*25.*(1.-f)
			if i%3==0:
				shine(pos+drift,4.+8.*w,color,w*.84,.12)
		prev=pos
		tip=pos
	if curve.size()>1:
		draw_polyline_colors(curve,tints,2.47*zoom,true)
	shine(tip,42.*zoom,color,alpha,.04*side)

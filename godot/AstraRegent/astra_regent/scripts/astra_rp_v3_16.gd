extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const SALON := """
 vec4 windows=texture(TEXTURE,UV*.84+.031);
 vec3 cloth=vec3(.031,.073,.039)+vec3(.083,.387,.247)*gas.b;
 col=mix(cloth,windows.rgb*.69,windows.a*smoothstep(.26,.571,abs(uv.x-.31)));
 col+=glitter(UV*.866+.047,t)*vec3(1.,.76,.23);
 col+=vec3(.83,.416,.062)*gs(r*3.27);
 alpha=.762-.38*cool;
"""
# The two entries in the same group keep the original props and clocks.
const CALM_SKY := """
 vec2 polar=uv*vec2(aspect,1.)-vec2(.74*aspect,1.041);
 float planetR=length(polar);
 float air=planetR-.713;
 float dusk=gs((uv.y+.24*uv.x-.53+.134*gas.g)*6.5);
 vec3 base=vec3(.009,.022,.089)+gas*vec3(.11,.25,.27)*(.52+dusk);
 base+=glitter(uv*.942+vec2(.019*t,.031),t)*vec3(.71,.857,1.);
 base+=vec3(.035,.247,.265)*dusk*(.26+gas.b);
 vec2 tangent=vec2(atan(polar.y,polar.x)*.171+.077*t,.62+.26*log(.012+abs(air)));
 vec3 land=texture(clouds,fract(tangent*.67+.04*gust)).rgb;
 vec3 planet=vec3(.008,.026,.076)+land*vec3(.11,.26,.32)*(.32+.32*gas.r);
 col=mix(planet,base,smoothstep(-.0009,.0017,air));
 col+=vec3(.08,.621,.63)*haze(air,22.)*(.33+.77*land.g);
 col+=vec3(.47,.96,1.)*haze(air,214.)*(.45+.32*gas.r);
 col+=vec3(.039,.328,.36)*gs(r*3.)*strike;
 alpha=.94*smoothstep(.0,.139,t)*(1.-.76*cool);
"""
const SHELL := """
shader_type canvas_item;
render_mode unshaded,blend_premul_alpha;
uniform vec4 impact;
float thin(float d,float w){return exp(-d*d/(w*w));}

void fragment(){
 float age0=impact.x;
 vec2 point=(UV-.5)*2.44;
 
 float border=.0;
 float wave=.0;
 float heat=.0;
 float halo=.0;
 float warm=.0;
 float a=atan(point.y,point.x+.0001);
 float r=length(point);
 float inside=sqrt(max(.0,1.-r*r));
 // Travel along geodesics. A glancing rock never crosses the membrane.
 for(int i=0;i<3;i++){
   float s=age0-(i==0?.244:(i==1?.427:.607));
   vec2 axis=i==0?vec2(.767,-.642):(i==1?vec2(-.804,-.595):vec2(.985,-.173));
   float h=step(.0,s);
   float u=max(s,.0);
   float d=acos(clamp(dot(point/max(1.,r),axis),-.99997,.99997));
   float speed=.076+4.79*u;
   float w=thin(d-speed,.049)+.40*thin(d-speed+.136,.028);
   wave+=h*w*exp(-4.1*u);
   float impulse=h*exp(-14.*u);
   float shell_dist=length(point-axis);
   float overlap=thin(shell_dist,.28);
   border+=h*.042*w*exp(-6.7*u)-impulse*.102*overlap;
   heat+=thin(shell_dist,.074)*impulse;
   halo+=overlap*impulse;
   warm+=thin(shell_dist,.43)*exp(-abs(s)*9.);
 }
 float ripple=sin(6.0*a+age0*2.67)*.0013+sin(a*3.-age0*3.48)*.003;
 float sd=r-1.-border-ripple;
 float face=1.-smoothstep(-.006,.008,sd);
 float profile=pow(1.-inside,2.)*face;
 vec2 surf=vec2(atan(point.x,.07+inside),asin(clamp(point.y,-1.,1.)))*.36;
 vec3 cloud=texture(TEXTURE,fract(surf*.77+vec2(.004,-.06)*age0+.34)).rgb;
 float ease=.18+.82*clamp(-point.y*.48-point.x*.46+.56,.0,1.);
 float ray=thin(sd,.0068)+.52*thin(sd+.023,.013);
 float gleam=thin(sd,.055);
 float edge=thin(sd-.021,.158);
 float sheen=thin(sd+.11+.031*cloud.r,.014)*smoothstep(.11,.87,sin(3.9*a+.21*age0));
 float curve=thin(sd+.044+.017*cloud.r,.024)*smoothstep(.21,.98,cos(6.*a+age0*1.52));
 float spec=thin(sd+.075,.034)*thin(a+2.26,.255)+thin(sd+.141,.024)*thin(a+2.67,.053);
 spec+=.72*thin(sd+.081,.028)*thin(a-.544,.153);
 float gleam2=thin(sd+.127,.11)*thin(a-1.22,.43);
 float stroke=thin(point.y+.204*point.x-.42+.12*cloud.y,.084)*face;
 vec3 teal=vec3(.065,.911,.752);
 vec3 silver=vec3(.668,1.,1.);
 vec3 sapphire=vec3(.088,.308,.754);
 vec3 glow=mix(teal,sapphire,smoothstep(-.43,.77,point.y));
 float motion=cos(3.46*a+age0*3.77);
 float sector=.526+.341*motion+.138*sin(a*7.618-age0*1.8);
 float veil=.69+.26*cos(a*2.7+.7);
 vec3 c=glow*(.15*edge+.32*gleam+.49*profile+.21*gleam2)*veil;
 c+=teal*.184*thin(sd+.108,.146)*face*(1.-smoothstep(-.13,.83,point.y));
 c+=vec3(.52,1.,.976)*thin(sd+.114,.031)*thin(a+2.33-.16*age0,.25);
 c+=vec3(.42,.81,.95)*thin(sd+.169,.023)*thin(a+2.61-.19*age0,.06);
 c+=silver*(ray*(.38+.53*sector)+spec*1.41+.62*curve+.37*sheen)*ease;
 c+=teal*face*(.022+.03*cloud.g+.041*stroke);
 c+=vec3(.21,.74,.98)*face*wave*(.155+.60*profile+.21*ease);
 c+=vec3(1.,.416,.079)*(heat*1.36+.194*halo+.63*warm*gleam);
 c+=vec3(.74,.94,1.)*thin(sd,.019)*(.12+.91*impact.w)*(.73+.22*motion);
 float opacity=face*(.024+.049*max(.0,point.y))+.182*profile+.52*ray+.30*spec;
 float alpha=impact.y*(1.-smoothstep(1.149,1.219,r));
 COLOR=vec4(c*alpha,clamp(opacity,.0,.77)*alpha);
}

"""
var shell:Sprite2D
var center0:=Vector2(0.,-188.)
var lens_size:=Vector2(253.,234.)
var active_seconds:=0.
var bulge:=0.
var sheen:=0.
const DIRECTIONS:=[Vector2(.767,-.642),Vector2(-.804,-.595),Vector2(.985,-.173)]
const IMPULSES:=[.244,.427,.607]
func _make_glass()->void:
	environment(Color("77f1dc"),CALM_SKY)
	shell=Sprite2D.new()
	shell.name="Stillwater"
	shell.texture=FLOW
	var mat:=ShaderMaterial.new()
	mat.shader=program("astra_calm_lens_v1",SHELL)
	shell.material=mat
	add_child(shell)
func _update_glass()->void:
	active_seconds=ready_at("block")
	var now:=active_seconds
	var rise:=1.-exp(-maxf(.0,now)*27.)
	var surface:=rise*(1.+.073*exp(-absf(now-.13)*27.)-.17*finish)
	var quiet:=smoothstep(.0,.038,now)*(1.-smoothstep(.384,.994,finish))
	center0=Vector2(0.,-187.-27.*surface)
	var deform:=0.
	sheen=.0
	for i in range(3):
		var lag:float=now-float(IMPULSES[i])
		if lag>=.0:
			deform+=sin(42.*lag)*exp(-12.*lag)*.026
			sheen=maxf(sheen,exp(-12.*lag))
	bulge=surface*lerpf(.948,1.,size_k)
	lens_size=Vector2(248.*(1.+deform),211.*(1.-deform))*bulge
	power=.22*rise+.78*sheen
	shell.visible=quiet>.012 and bulge>.015
	if shell.visible:
		shell.position=center0
		shell.scale=lens_size*2.44/shell.texture.get_size()
		shell.material.set_shader_parameter("impact",Vector4(now,quiet,float(tier),sheen))
func _glass_back()->void:
	if bulge<.025:return
	picture(rear,gradient,center0,lens_size*1.22,.0,fade*.73,Color("1669af"))
	picture(rear,CAUSTIC,Vector2(.0,-27.),Vector2(271.,48.)*bulge,.0,fade*.83,Color("70eed9"))
	picture(rear,gradient,center0+Vector2(0.,67.),Vector2(228.,169.)*bulge,.0,.65*fade,Color("0a2862"))
func _glass_front()->void:
	if not is_instance_valid(shell) or not shell.visible:return
	if sig.has("move"):afterimage("move",HAND,tint,center0+Vector2(142.,-9.),.612)

	if active_seconds<0. or bulge<.01:return
	for i in range(3):
		var lag:float=active_seconds-float(IMPULSES[i])
		if lag<-.245 or lag>.411:continue
		var normal0:Vector2=DIRECTIONS[i]
		var turn_sign:=1. if normal0.x>.0 else -1.
		var along:=Vector2(-normal0.y,normal0.x)*turn_sign
		var radius:=Vector2(248.,211.)*lerpf(.948,1.,size_k)
		var hit:=center0+normal0*radius
		var direction:Vector2=(-normal0+along*(.39 if i==0 else .12)).normalized()
		var flame:=Color("ff6e21")
		var mid:=Color("ffba59")
		var cold:=Color("69f9eb")
		var gain:float=(1.-finish)*smoothstep(-.243,-.105,lag)*(1.-smoothstep(.052,.275,lag))
		var dt:=maxf(lag,.0)
		var start:=hit+direction*minf(.0,lag)*(2740. if i==0 else 2260.)
		# A taper along the curved tangent after real contact, never through the face.
		var head:Vector2=start
		var sweep:=minf(1.,dt*5.62)
		if lag>.0:
			var angle:float=1.412*turn_sign*sweep
			head=center0+normal0.rotated(angle)*radius*(1.095+1.37*dt)
			direction=(along.rotated(angle)+normal0.rotated(angle)*.46).normalized()
		var size0:=lerpf(.82,1.,size_k)*(.91 if i==1 else 1.)
		var r:float=24.*size0*(1.-.74*sweep)
		var prior:Vector2=head-direction*(242.+28.*sin(5.33*t+i))*size0
		if lag>.0:prior=head.lerp(hit,.59)
		if gain>.02:
			var axis:=prior.direction_to(head)
			var side:=axis.orthogonal()
			light(head,Vector2.ONE*r*3.41,flame,gain)
			light(head.lerp(prior,.43),Vector2(head.distance_to(prior)*.72,r*1.41),flame,gain*.83,axis.angle())
			if head.distance_to(prior)>1.:
				draw_colored_polygon(PackedVector2Array([prior,head+side*r,head-side*r]),Color(flame,gain*.91))
				draw_colored_polygon(PackedVector2Array([prior.lerp(head,.21),head+side*r*.59,head-side*r*.59]),Color(IVORY,gain*.9))
			draw_circle(head,r,Color(mid,gain))
			draw_circle(head+axis*2.,r*.80,Color("84342a",gain))
			var outline:=PackedVector2Array()
			for k0 in range(8):
				var rotation0:=.7854*k0+lag*4.3
				outline.append(head+Vector2.from_angle(rotation0)*r*(.658+.113*cos(6.3*k0+float(i)*7.2)))
			draw_colored_polygon(outline,Color("42213a",gain))
			draw_colored_polygon(PackedVector2Array([outline[0],outline[1],head,outline[7]]),Color("c95834",gain))
			draw_line(outline[3],head+axis*.27*r,Color("ffdf85",gain),1.46,true)
			draw_line(head+axis*.27*r,outline[6],Color("ff9851",gain),1.7,true)
			draw_arc(head,r*.89,axis.angle()-1.72,axis.angle()+1.72,19,Color(IVORY,gain),2.7,true)
			for j in range(4+tier*2):
				var q:=float(j)*2.41+float(i)*3.55
				var frac:=fposmod(t*4.31+q,1.)
				var fleck:=head.lerp(prior,frac)+side*(r*sin(q*25.)*(.86+frac))
				draw_line(fleck,fleck-axis*size0*(6.6+13.*frac),Color(mid,gain*(1.-frac*.78)),1.85,true)
		if lag<0.:continue
		var kick:=exp(-dt*12.)
		var glow:=fade*(1.-smoothstep(.068,.285,dt))
		glint(hit,(45.+67.*kick)*size0,IVORY,glow,.13+float(i)*1.73)
		light(hit,Vector2.ONE*91.*size0,cold,glow)
		for j in range(5+tier*3):
			var theta:=sin(4.19*j+i)*1.41
			var v:=normal0.rotated(theta)*(198.+435.*absf(sin(65.8*j+i)))
			var tip:=hit+v*dt+Vector2.DOWN*421.*dt*dt
			var color:=mid if j%3!=1 else IVORY
			draw_line(tip-v*.032,tip,Color(color,glow),1.1+float(j%3),true)
			if j%3==0:light(tip,Vector2(11.,10.),color,glow*.89)

var p := Vector2.ZERO
var size := 0.
var fade := 0.
func _build() -> void:
	match kind:
		"cosmic_indifference": _make_glass()
		"prophesize": environment(Color("a684ed"))
		"royal_gamble": environment(GOLD,SALON,bank.shelves)
func _tick() -> void:
	p=hero()
	if kind=="cosmic_indifference":p=HEART
	if kind=="royal_gamble":p=HAND+Vector2(158.,69.)
	size=size_k*smoothstep(.0,.143,t)
	fade=1.-finish
	power=maxf(beats("block",.41),beats("stars",.497))
	emitter(p)
	if kind=="cosmic_indifference":_update_glass()
func _distant() -> void:
	if kind=="cosmic_indifference":_glass_back()
func _draw() -> void:
	match kind:
		"cosmic_indifference": _glass_front()
		"prophesize": _oracle()
		"royal_gamble": _fortune()
func _oracle() -> void:
	var q := p+Vector2(0.,32.)
	var r := 122.*size
	var tilt := -.241+.13*sin(3.71*t)
	icon("fan",q,218.*size,tilt,fade)
	light(q,Vector2.ONE*r*1.78,tint,.79)
	icon("ocean",q,r*.823,.68*t,.74*fade,Color("cba3fd"))
	icon("orb",q,r,tilt,.93)
	icon("stand",q+Vector2.DOWN*103.*size,118.*size,.0,fade)
	for j in range(mini(8,int(sig.get("draw",0)))):
		var phi := j*.74+t*2.11
		var at := q+(Vector2.from_angle(phi)*Vector2(138.,39.)).rotated(-.32)*size
		var angle := cos(phi)*.32
		icon("prismcard",at,21.*size,angle,.95*fade)
		glint(at+Vector2.UP*21.*size,16.*size,IVORY,fade)
	glint(q+Vector2(-39.,-58.)*size,59.*size,IVORY,fade,-.138)
func _fortune() -> void:
	var settle := smoothstep(.053,.556,ready_at("stars"))
	var k := 1.-settle
	var height := 137.+143.*sin(PI*clampf(t/.566,0.,1.))
	var at := p+Vector2(19.*sin(6.*t),-height+81.*settle)
	var spin := Basis.from_euler(Vector3(-.26+5.27*k,-.37+7.181*k,-.16+2.762*k))
	var radius := 79.*size
	light(at,Vector2.ONE*radius*2.54,GOLD,.69)
	if radius<3.:return
	var normals := [Vector3.BACK,Vector3.RIGHT,Vector3.UP,Vector3.FORWARD,Vector3.LEFT,Vector3.DOWN]
	for j in range(6):
		var normal: Vector3=normals[j]
		var world := spin*normal
		# Cull faces against the virtual eye before projecting. A visible face
		# has a finite area even when the die is briefly close to edge-on.
		if world.z<.219:continue
		var axis := Vector3.RIGHT if absf(normal.z)>.5 else Vector3.BACK
		var bottom := normal.cross(axis)
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for side in [Vector2(0.,0.),Vector2(1.,0.),Vector2(1.,1.),Vector2(0.,1.)]:
			var unit: Vector2=side
			var v := spin*(normal+axis*(unit.x*2.-1.)+bottom*(unit.y*2.-1.))
			points.append(at+Vector2(v.x,v.y)*radius*5./(5.-v.z))
			uv.append((Vector2(j%3,floorf(j/3.))+unit*.99+Vector2.ONE*.005)/Vector2(3.,2.))
		var shade := .793+.26*world.dot(Vector3(-.441,-.587,.68))
		draw_polygon(points,PackedColorArray([Color(shade,shade,shade,.98)]),uv,bank.dice)
	if sig.has("stars"):
		var total := mini(int(sig.stars),10)
		for i in range(total):
			var u := clampf((ready_at("stars")-i*.021)*1.71,.0,1.)
			var to := Vector2(117.*sin(i*G),-121.*absf(cos(i*G)))*sin(PI*u)
			glint(at.lerp(HAND,u)+to,(21.+i%8)*size_k,IVORY,sin(u*PI),t)
		light(p+Vector2.DOWN*62.,Vector2(147.,24.)*size,GOLD,settle)
		glint(at+Vector2(53.,-61.)*size,58.*size,GOLD,settle,.221)

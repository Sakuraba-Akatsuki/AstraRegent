extends "res://astra_regent/scripts/astra_rp_v3_field.gd"
const EVENING := """
 vec2 k=clamp(UV*.924+vec2(.057,.039)+gust*.026-vec2(.031*t,.01*t),vec2(.0),vec2(1.));
 vec3 fog=texture(clouds,k).rgb;
 float front=pow(.59*fog.g+.55*gas.b,2.);
 vec2 c=(uv-vec2(.263,.315))*vec2(aspect,1.);
 float h=length(c);
 float sun=gs(h*3.1);
 float rim=fade(.125,.131,h);
 float beams=pow(.5+.49*cos(27.*atan(c.y,c.x+.001)+.41*gas.b),7.);
 col=mix(vec3(.143,.084,.264),vec3(.982,.401,.173),smoothstep(.0,.47,uv.y));
 col+=vec3(.479,.21,.138)*front;
 col+=vec3(.951,.471,.132)*sun*(.75+.34*beams)+vec3(.29,.61,.43)*rim;
 vec4 city=texture(TEXTURE,UV*vec2(.958,.898)+vec2(.029-.016*t,.032*cool));
 col=mix(col,city.rgb,city.a*.937);
 col+=vec3(.936,.431,.136)*gs((uv.y-.46)*9.)*(.39+.54*fog.r);
 col+=vec3(.63,.226,.057)*glitter(UV+vec2(.0,.077*t),t);
 alpha=.926-.22*cool;
"""
const KILN := """
 vec2 tex=vec2(UV.x*.81+.096,UV.y*.83+.123+.087*gust.y);
 tex+=vec2(.012*t,-.014*t);
 vec3 gas2=texture(clouds,tex).gbr;
 vec2 vec=(uv-vec2(.253,.344))*vec2(aspect,.901);
 float k=length(vec);
 vec2 drift=vec2(.0,.061*t);
 vec2 base=vec2(.5)+vec*vec2(1.1,1.63)+drift+.066*gust;
 vec4 flame=texture(TEXTURE,clamp(base,vec2(.0),vec2(1.)));
 vec4 upper=texture(TEXTURE,clamp(vec2(1.,1.02)-UV+gust*.097-drift,vec2(.0),vec2(1.)));
 float spark=texture(flow,UV*2.+vec2(.044*t,.183*t)).g;
 col=vec3(.046,.023,.067)+gas*vec3(.22,.069,.091)*gas2.g;
 col+=flame.rgb*flame.a*(.84+.5*strike)+upper.rgb*upper.a*.59;
 col+=vec3(.42,.085,.012)*gs(k*2.57)*(1.+strike);
 col+=vec3(1.,.44,.056)*glitter(UV*.773+vec2(.037,.096)*t,t)*(1.2+.61*spark);
 col+=vec3(.31,.154,.112)*gs(vec.y*24.)*gs(vec.x*3.87)*strike;
 alpha=.963-.34*cool;
"""
const RUIN := """
 vec3 storm=texture(TEXTURE,UV*.853+vec2(.045,.094)+gust*.073+vec2(.026*t,-.041*t)).rgb;
 vec3 fire=vec3(.869,.082,.064);
 float burst=gs((phase_id-.231)*5.21);
 float vein=pow(.5+.47*sin(a*22.+gas.b*4.86),4.);
 float hand=gs((pos.y+.427*pos.x)*21.);
 col=vec3(.022,.006,.032)+storm.rgb*vec3(.774,.27,.46);
 col+=fire*gs(r*2.41)*(.45+.55*vein)*(.66+.47*burst);
 col+=vec3(.55,.063,.03)*gs((uv.y-.451)*8.)*gas.g;
 vec4 mask=texture(extra,UV+vec2(.0,.14)-vec2(.0,.056*cool));
 col=mix(col,mask.rgb*vec3(.35,.105,.27),mask.a*.65);
 col*=1.-.56*gs(r*3.);
 col+=glitter(UV*.812+vec2(.006,.094)*t,t)*vec3(.95,.361,.146);
 col+=vec3(.874,.07,.156)*hand*(.67*burst+.097);
 alpha=.986-.175*cool;
"""
const SANCTUM := """
 vec2 skyuv=UV*.877+.07+vec2(-.031,.008)*t+.027*gust;
 col=texture(TEXTURE,skyuv).rgb;
 vec4 range_color=texture(extra,UV*.96+vec2(.01,.011*t));
 col=mix(col,range_color.rgb*.916,range_color.a*.81);
 vec2 sun=(uv-vec2(.285,.11))*vec2(aspect,1.);
 float glare=gs(length(sun)*3.4);
 float beam=pow(.5+.5*cos(62.*atan(sun.y,sun.x+.00001)+gas.r*6.+t*.8),4.);
 col+=vec3(.93,.587,.179)*glare*(.483+.41*beam);
 col+=vec3(.86,.688,.41)*gs(length(sun)*17.);
 col+=glitter(UV,t)*.77;
 alpha=.91-.19*cool;
"""
const FLAG := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 state;
void fragment(){
 float t=state.x;
 vec2 q=UV;
 float f=q.y;
 float m=sin(12.*f-7.2*t+state.y+.73*cos(q.x*4.3));
 float d=sin(q.x*16.+q.y*6.-t*5.);
 q.x=(q.x-.5)*1.39+.5+.161*f*m+.028*f*d;
 q.y=q.y*1.13-.029+f*.059*sin(t*5.61+q.x*7.4);
 vec4 cloth=texture(TEXTURE,clamp(q,vec2(.0),vec2(1.)));
 float light=.92+.149*m+.134*d+.081*sin(q.x*36.+q.y*9.+t);
 float edge=smoothstep(.01,.027,q.x)*(1.-smoothstep(.973,.987,q.x));
 float unfold=1.-smoothstep(state.z-.11,state.z,q.y);
 COLOR=vec4(cloth.rgb*light,cloth.a*state.w*edge*unfold);
}
"""
const SPLIT := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 state;
uniform sampler2D neb : filter_linear,repeat_enable;
void fragment(){
 vec2 p=(UV-.5)*vec2(1.86,1.42)+.5;
 float t=state.x;
 float f=state.y;
 float upper=state.z;
 float strength=state.w;
 vec2 s=p-.5;
 if(upper>.5){
    s-=vec2(.31,-.171)*f;
    float a=-.218*f;
    s=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*s;
 }else{
    s+=vec2(.037,-.113)*f;
 }
 vec2 q=s+.5;
 vec4 raw=texture(TEXTURE,clamp(q,vec2(.0),vec2(1.)));
 float noise=texture(neb,q*2.).g;
 float edge=q.y-.39-.295*(q.x-.5)+.029*(noise-.5);
 float mask=upper>.5?1.-smoothstep(-.002,.001,edge):smoothstep(-.001,.002,edge);
 float fire=exp(-abs(edge)*53.)*smoothstep(.0,.086,t);
 float holes=smoothstep(.06,.53,noise+1.-1.38*f);
 vec3 col=raw.rgb+vec3(1.,.235,.087)*fire*1.74;
 COLOR=vec4(col,raw.a*mask*strength*holes);
}
"""
const DOME := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 state;
void fragment(){
 float t=state.x;
 float born=state.y;
 float pulse=state.z;
 vec2 q=(UV-.5)*2.154;
 float r=length(q);
 float a=atan(q.y,q.x+.00001);
 float z=sqrt(max(.0,1.-r*r));
 vec3 n=vec3(q,z);
 vec3 ref=reflect(vec3(.0,.0,-1.),n);
 vec2 uv=.5+ref.xy*.434;
 vec3 c=texture(TEXTURE,uv+vec2(.035*sin(t*2.),.0)).rgb;
 float pearl=pow(max(.0,dot(n,vec3(-.429,-.662,.606))),67.);
 float rim=exp(-abs(r-.973)*94.)+.24*exp(-abs(r-.95)*21.);
 float k=.5+.5*cos(a*12.-.4*t);
 float inner=pow(k,36.)*exp(-abs(r-.96)*9.);
 float facet=pow(.5+.498*sin(a*45.+z*14.-t),11.);
 float arc=exp(-abs((q.y+.22*q.x)-(.69-1.61*born))*15.);
 float opacity=(.22+.49*c.b)*smoothstep(.53,1.,r)+.79*pearl+.7*rim+.29*arc+.34*inner;
 vec3 lit=vec3(.99,.781,.281);
 float outer=exp(-abs(r-.821-.029*sin(3.*a+t))*158.)*smoothstep(.15,.77,cos(a*3.-t*1.23));
 vec3 col=mix(c,lit,.43)+vec3(.331,.27,.41)*(rim+pearl+inner+outer);
 col-=vec3(.13,.11,.18)*smoothstep(.01,.81,sin(a*2.+t*.3))*smoothstep(.56,.97,r);
 opacity+=.42*outer;
 col+=vec3(.21,.145,.039)*(inner+.71*facet)*r*r;
 col+=vec3(.54,.317,.101)*(arc+rim*pulse);
 float gate=1.-smoothstep(1.,1.041,r);
 COLOR=vec4(col,gate*min(1.,opacity)*state.w*smoothstep(.287,.647,r));
}
"""
var flags: Array[Sprite2D]=[]
var towers: Array[Sprite2D]=[]
var dome: Sprite2D
var site := Vector2.ZERO
var build := 0.
var heat := 0.
var split := 0.
var hold := 0.

func _layer(parent: Node,tex: Texture2D,id: String,code: String) -> Sprite2D:
	var sp := Sprite2D.new()
	var material_fx := ShaderMaterial.new()
	material_fx.shader=program(id,code)
	sp.material=material_fx
	sp.texture=tex
	parent.add_child(sp)
	return sp
func _build() -> void:
	var canvas: Node=rear if is_instance_valid(rear) else self
	match kind:
		"conqueror":
			_night(EVENING,bank.citadel)
			for i in range(2):
				flags.append(_layer(canvas,bank.ensign,"banner",FLAG))
		"the_smith":
			_night(KILN,bank.furnace)
		"devastate":
			_night(RUIN,bank.squall)
			if sm!=null:
				sm.set_shader_parameter("extra",bank.citadel)
			for i in range(2):
				var sp := _layer(canvas,bank.spire,"citadel",SPLIT)
				sp.material.set_shader_parameter("neb",FLOW)
				towers.append(sp)
		"i_am_invincible":
			_night(SANCTUM,bank.daylight)
			if sm!=null:
				sm.set_shader_parameter("extra",bank.peaks)
			dome=_layer(self,bank.daylight,"glass",DOME)

func _tick() -> void:
	build=smoothstep(.0,.277,t)
	hold=1.-smoothstep(.65,1.67,t)
	if kind=="conqueror":
		for j in range(2):
			var side := j*2.-1.
			var node := flags[j]
			node.position=Vector2(side*(228.+18.*build),-346.+79.*finish)
			node.scale=Vector2(324.*side,441.)*size_k/node.texture.get_size()
			node.rotation=side*.13
			node.material.set_shader_parameter("state",Vector4(t,side,1.11*smoothstep(.0,.389,t),life))
		heat=1.-smoothstep(.13,.99,ready_at("forge")) if sig.has("forge") else 0.
	elif kind=="the_smith":
		var dt := ready_at("forge")
		heat=1.-smoothstep(.123,.938,dt) if dt>=0. else 0.
		power=heat
	elif kind=="devastate":
		pulse=since
		split=smoothstep(.067,.94,since)
		site=ht+Vector2(0.,-193.)
		pole=(get_global_transform_with_canvas()*(site+Vector2.UP*51.))/viewport_size
		for i in range(2):
			var sp := towers[i]
			sp.position=site+Vector2(0.,82.*(1.-build)+66.*finish)
			sp.scale=Vector2(644.,802.)*size_k/sp.texture.get_size()
			sp.material.set_shader_parameter("state",Vector4(maxf(0.,since),split,float(i),life))
	elif kind=="i_am_invincible":
		var dt := ready_at("block")
		var birth := smoothstep(.0,.36,dt)
		var strength := float(sig.get("block",0))
		heat=1.-smoothstep(.41,1.38,dt) if dt>=.0 else 0.
		var radius := (239.+minf(27.,strength*.76)+9.*sin(9.*t))*lerpf(.896,1.,size_k)
		dome.position=Vector2(0.,-199.+133.*(1.-birth))
		dome.scale=Vector2(radius*2.17,417.)*(.31+.69*birth)/dome.texture.get_size()
		dome.material.set_shader_parameter("state",Vector4(t,birth,heat,life*birth))
		power=heat
func _distant() -> void:
	if kind=="conqueror":
		for j in [-1.,1.]:
			var side: float=j
			var point := Vector2(269.*side,-346.-181.*size_k+79.*finish)
			var end := point+Vector2(-71.*side,463.)
			rear.draw_line(point,end,Color("93432e"),8.,true)
			rear.draw_line(point+Vector2(3.,0.),end+Vector2(3.,0.),GOLD,3.,true)
			var beam := Vector2(121.*size_k,0.).rotated(.13*side)
			rear.draw_line(point-beam,point+beam,GOLD,6.,true)
			picture(rear,gradient,point,Vector2(123.,63.),.0,.59,GOLD)
	elif kind=="the_smith":
		for j in range(7+3*tier):
			var q := wall(.054+j*.084,.24)
			for i in range(9):
				var pt := q+Vector2(6.*sin(t*2.+j)*i,-276.+i*31.)
				rear.draw_set_transform(pt,-.18*sin(t*2.+j),Vector2(.29+.344*(i%2),1.))
				rear.draw_arc(Vector2.ZERO,19.,.0,TAU,17,Color(.12,.054,.09,.61),6.,true)
				rear.draw_arc(Vector2.ZERO,21.,.56,2.61,11,Color(.96,.58,.28,.57),2.77,true)
				rear.draw_set_transform(Vector2.ZERO)
	elif kind=="devastate":
		for i in [-1.,1.]:
			var side: float=i
			var loc := site+Vector2(side*211.,-165.)
			picture(rear,bank.bolt,loc,Vector2(152.,257.),side*-.46,.31+.44*surge,Color("ff3f70"))

func _draw() -> void:
	match kind:
		"conqueror": _reign()
		"the_smith": _temper()
		"devastate": _ruin()
		"i_am_invincible": _opal()
func _reign() -> void:
	var q := HAND+Vector2(101.,-97.+53.*(1.-build))
	var rise := smoothstep(.0,.39,ready_at("forge"))
	var sword := q+Vector2(0.,55.-117.*rise-27.*finish)
	var width := 54.*size_k*(.68+.32*build)
	light(sword,Vector2(166.,357.)*size_k,GOLD,heat*.79,-.19)
	picture(self,BLADE,sword,Vector2(width,width*3.33),.17-.17*rise,build*hold)
	if sig.has("forge"):
		var edge := sword+Vector2(0.,(1.-2.*rise)*width*2.9)
		glint(edge,84.*size_k,IVORY,heat,.17)
		sparks(edge,ready_at("forge"),GOLD,128.*size_k)
	if sig.has("power"):
		light(sword,Vector2(48.,191.)*size_k,IVORY,.67*hold)
	for i in range(12+tier*10):
		var f := fposmod(i*.677+.481*t,1.)
		var pos := Vector2(351.*sin(i*1.84)+63.*f,-39.-f*473.)
		glint(pos,(5.+i%11)*size_k,GOLD,sin(f*PI)*.76,t*.6)

func _temper() -> void:
	var dt := ready_at("forge")
	var ready := smoothstep(.0,.24,dt)
	var seat := CROWN+Vector2(0.,-143.)
	var r := size_k*(.91+.09*build)
	var take := smoothstep(.59,1.32,dt)
	var base := seat+Vector2(19.,-50.+31.*ready-38.*finish)
	picture(self,bank.furnace,base-Vector2(0.,68.),Vector2(308.,187.)*r,.0,.84*build)
	icon("anvil",base+Vector2(0.,69.),177.*r,.0,.96*build*(1.-take))
	var pos := base+Vector2(9.,-26.-69.*take)
	var turn := 1.486-.334*take
	var axis := Vector2(sin(turn),-cos(turn))
	var extent := (189.+29.*ready-84.*take)*r
	light(pos,Vector2(338.,92.)*r,HOT,heat,turn-1.57)
	picture(self,BLADE,pos,Vector2(.304*extent,extent),turn,build*(1.-take),Color("ff7432").lerp(WHITE,take))
	for i in [-1.,1.]:
		var side: float=i
		var x := side*(351.-178.*ready+171.*take)
		var palm := base+Vector2(x,-59.+35.*ready)
		picture(self,bank.furnace,palm+Vector2(65.*side,.0),Vector2(154.,107.)*r,.6*side,.942*build*(1.-take))
		picture(self,bank.fist,palm,Vector2(-side*133.,98.)*r,-side*(.343+.244*ready),build*(1.-take))
		light(palm+Vector2(-58.*side,43.),Vector2(175.,89.)*r,HOT,.76*(1.-take))
		if dt>=0.:
			var point := base+Vector2(side*96.,-19.)
			sparks(point,dt,IVORY,207.*r,-1.57,1.,int(i+1.))
			glint(point,103.*r,ICE,heat,.244*i)
	if dt>=0.:
		var flash := pos+axis*(smoothstep(.12,.76,dt)-.5)*extent*1.81
		light(flash,Vector2(91.,53.)*r,IVORY,heat)
		glint(flash,76.*r,IVORY,heat,turn)
		sparks(HAND,dt-.73,ICE,98.*r,-1.75,.77)
		if take>.0:
			trail(base,base+Vector2(297.,-129.),HAND+Vector2(297.,-108.),HAND,(dt-.573)*1.37,IVORY,24.*r,1.-finish)
func _ruin() -> void:
	if since<.0:
		light(site,Vector2(197.,346.),HOT,build*.58)
		return
	var dt := since
	var a := 1.-smoothstep(.22,.88,dt)
	var cut := site+Vector2(0.,-63.)
	var along := Vector2(1.,.465).normalized()
	var edge := cut+along*338.*(smoothstep(.0,.212,dt)-.5)*2.
	light(cut,Vector2(428.,73.)*size_k,Color("ff1651"),.89*a,along.angle())
	light(cut,Vector2(396.,17.)*size_k,IVORY,.97*a,along.angle())
	glint(edge,97.*size_k,HOT,a,along.angle())
	light(cut+Vector2(37.,-43.)*split,Vector2(236.,84.)*size_k,HOT,.72*split*hold,.377)
	var blade := ht+Vector2(-31.,-162.)
	var span := .77+.23*build
	var radius := Vector2(373.,87.)*span*size_k
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	var prev := blade
	for i in range(62):
		var u := i/61.
		var angle := -2.61+4.892*u+dt*.48
		var q := blade+(Vector2.from_angle(angle)*radius).rotated(.59)
		var alpha := sin(u*PI)*a
		if i>0:
			light((prev+q)*.5,Vector2(37.,38.*alpha)*size_k,Color("ff134b"),alpha*.72,(q-prev).angle())
		pts.append(q)
		colors.append(Color(IVORY,alpha))
		prev=q
	draw_polyline_colors(pts,colors,9.*size_k,true)
	for j in range(9+tier*8):
		var f := dt/(.54+.067*(j%11))
		if f>=1.:
			continue
		var v := Vector2.from_angle(j*G)
		var pos := cut+Vector2(v.x*(38.+278.*f),-127.*absf(v.y)*sin(f*PI)+213.*f*f)
		shard(j,pos,(7.+float(j%18))*size_k,j+dt*6.,1.-f*.74)
	picture(self,FAULT,ft+Vector2.UP*33.,Vector2(258.,46.)*size_k,.0,1.-finish,Color("ff6663"))
	glint(ht,117.*size_k,HOT,surge,.6)
	sparks(ht,dt,HOT,211.*size_k,-1.39)
func _opal() -> void:
	var dt := ready_at("block")
	if dt<.0:
		glint(HAND,57.,GOLD,build)
		return
	var opening := smoothstep(.0,.36,dt)
	var mid := Vector2(.0,-199.+133.*(1.-opening))
	var width := (239.+minf(27.,float(sig.get("block",0))*.76)+9.*sin(t*9.))*lerpf(.896,1.,size_k)
	var r := Vector2(width,192.)*(.31+.69*opening)
	picture(self,CAUSTIC,Vector2(0.,-19.),Vector2(259.,56.),.0,heat,IVORY)
	light(Vector2(0.,-24.),Vector2(266.,54.),GOLD,heat*.71)
	glint(mid+r*Vector2(-.54,-.695),61.*opening*size_k,IVORY,heat*.85,-.37)
	for j in range(5+2*tier):
		var angle := PI+PI*(.046+.894*fposmod(.618*j+.07,1.))
		var n := Vector2.from_angle(angle)
		var pos := mid+r*n
		var u := dt-.194-.082*j
		if u<.0 or u>.61:
			continue
		var f := smoothstep(.0,.227,u)
		var bright := 1.-smoothstep(.172,.579,u)
		var point := pos+n*212.*(1.-f)
		light(point,Vector2(134.,9.)*size_k,HOT,bright,angle)
		glint(point,48.*size_k,GOLD,bright,angle)
		if f>.88:
			sparks(pos,u-.18,GOLD,97.*size_k,angle,.76,j,2.37)
	for j in range(6):
		var a := PI*(.13*t+.34*j)
		var v := Vector2.from_angle(a)
		glint(mid+v*r,(16.+9.*sin(a*3.))*size_k,IVORY,heat,.21)

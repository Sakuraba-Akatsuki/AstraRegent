extends "res://astra_regent/scripts/astra_rp_v4_01.gd"
const POLISH := preload("res://astra_regent/scripts/astra_rp_v4_finish.gd")
const GLOBE := preload("res://astra_regent/scripts/astra_rp_v4_lens.gd")
const FOUNDRY := """
 vec3 grit=texture(TEXTURE,clamp(UV*.841+.047+.023*gust+vec2(.0,.046)*t,vec2(.002),vec2(.998))).rgb;
 vec2 q=vec2(.5)+pos*vec2(.91,1.29)+gust*.061+vec2(.0,.073*t);
 vec4 fire=texture(extra,clamp(q,vec2(.002),vec2(.998)));
 float belt=gs((pos.y-.15*pos.x+.024*gust.r)*8.);
 float cinder=pow(max(.0,.461*grit.g+.493*grit.r+.218*gas.b),1.679);
 float glow=gs(r*3.176);
 col=vec3(.052,.013,.046)+vec3(.692,.18,.047)*cinder+vec3(.331,.07,.016)*belt;
 col=mix(col,fire.rgb*vec3(1.161,.733,.371),.79*fire.a*glow);
 col+=vec3(1.,.625,.236)*glitter(UV*.747+vec2(.073,.122)*t,t)*1.218;
 col+=vec3(.86,.279,.056)*glow*(.336+.531*strike);
 alpha=.944-.32*cool;
"""
const GOLDEN := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D motion:filter_linear,repeat_enable;
uniform vec2 pulse;
void fragment(){
 float t=pulse.x;
 vec2 off=texture(motion,UV*vec2(.93,.81)-vec2(.11,1.87)*t).rg-.5;
 float x=UV.x-.5+.016*sin(t*10.6+UV.y*6.7)+.067*off.x;
 float w=.113+.153*pow(1.-UV.y,3.)+.194*pow(UV.y,7.)+.056*off.y;
 float r=abs(x)/(w+.0001);
 float thread=pow(.495+.49*cos(117.*x+2.*off.y+4.*t),2.);
 float edge=1.-smoothstep(.774,1.32,r);
 vec3 c=mix(vec3(.974,.101,.009),vec3(1.,.768,.225),1.-smoothstep(.0,.936,r));
 c+=vec3(.356,.365,.29)*thread;
 c*=.91+.146*sin(t*25.+off.x*11.-UV.y*17.);
 float burn=(edge+.361*exp(-5.8*abs(x)))*smoothstep(.0,.063,UV.y);
 COLOR=vec4(c,clamp(burn,0.,1.)*pulse.y*COLOR.a);
}
"""
var frame: Sprite2D
var hands: Array[Sprite2D]=[]
var sun: Sprite2D
var molten: Sprite2D
var material_flow: ShaderMaterial
var dt := .0
var heat := .0
var lift := .0
var arc := .0
var stream := .0
var anvil := Vector2.ZERO
var contact := Vector2.ZERO
func _build() -> void:
	match kind:
		"beat_into_shape":environment(GOLD,SMITH.FOUND,CLOUDS,bank.furnace)
		"the_smith":
			environment(HOT,FOUNDRY,bank.iv_cirrus,bank.furnace)
			for j in range(2):
				var iron := POLISH.new()
				iron.install(self,false)
				hands.append(iron)
		"furnace":
			environment(HOT,FOUNDRY,bank.iv_cirrus,bank.furnace)
			sun=GLOBE.new()
			sun.install(self,1,bank.iv_cirrus,bank.furnace)
			molten=Sprite2D.new()
			molten.texture=FLOW
			molten.show_behind_parent=true
			material_flow=ShaderMaterial.new()
			material_flow.shader=program("vd_lava",GOLDEN)
			material_flow.set_shader_parameter("motion",FLOW)
			molten.material=material_flow
			add_child(molten)
	frame=POLISH.new()
	frame.install(self)
func _tick() -> void:
	small=is_trigger or is_deferred
	s=size_k*(.518 if small else 1.)
	dt=ready_at("forge") if kind!="furnace" else (t if small else ready_at("power"))
	heat=fade_at(dt,.717)
	power=maxf(surge,heat)
	open=smoothstep(.0,.126 if small else .21,t)
	fade=1.-finish
	var phase := fposmod(1.386*t,1.95)-.396
	match kind:
		"beat_into_shape":
			hub=ht-Vector2(0.,179.)
			anvil=ht+Vector2.UP*14.
			contact=anvil-Vector2.DOWN*59.*s
			var approach := 1.-smoothstep(.0,.116,t) if since<.0 else .0
			var spring := sin(PI*smoothstep(.0,.481,maxf(.0,since)))
			var angle := .358+.749*approach+.39*spring
			var hammer := contact+Vector2.UP*(182.*approach+72.*spring)*s
			var pos := hammer+Vector2.UP.rotated(angle)*147.*s
			frame.pose(bank.vd_mallet,pos,Vector2(133.,180.)*s,angle,1.-smoothstep(.421,.961,since),phase,.841,power,GOLD)
		"the_smith":
			hub=wall(.279,.217)
			anvil=hub+Vector2.DOWN*77.*s
			lift=smoothstep(.0,.281,dt)
			arc=smoothstep(.689,1.344,dt)
			var index := clampi(roundi(6.*lift*(1.-arc)),0,6)
			for j in range(2):
				var side := 2.*j-1.
				var q := hub+Vector2(side*(337.-113.*lift+102.*arc),-41.+35.*lift-61.*arc)*s
				var angle := side*(.279+.171*lift-.224*arc)
				hands[j].pose(bank["vd_titan%02d"%index],q,Vector2(-side*158.,119.86)*s*open,angle,open*(1.-arc),phase-.176*j,1.011,heat,GOLD)
			frame.pose(bank.vd_anvil,anvil,Vector2(162.,111.6)*s*open,.0,open*(1.-arc),phase,.846,heat,IVORY)
		"furnace":
			hub=wall(.391,.259) if not small else Vector2(-188.,-254.)
			var r := 194.*s*open
			anvil=Vector2(hub.x,-42.) if not small else hub+Vector2.DOWN*161.
			sun.pose(hub,Vector2.ONE*r*.462,.0,t*1.497,heat,fade)
			frame.pose(bank.vd_solarium,hub,Vector2(r,r*.961),.0,fade,phase,.96,heat,GOLD)
			var start := hub+Vector2.DOWN*r*.663
			var k := smoothstep(.009,.18 if small else .311,dt)
			stream=k*fade
			var h := maxf(1.,(anvil.y-start.y)*k)
			molten.position=start+Vector2.DOWN*.5*h
			molten.scale=Vector2(158.*s,h)/FLOW.get_size()
			molten.visible=k>.014
			material_flow.set_shader_parameter("pulse",Vector2(t,stream))
	emitter(hub)
func _distant() -> void:
	if kind=="beat_into_shape":
		picture(rear,bank.furnace,hub,Vector2(347.,251.)*s,.0,.851*fade)
	else:
		for j in range(9+tier*8):
			var u := fposmod(.61*j+t*(.377+.23*sin(1.31*j)),1.)
			var q := hub+Vector2(469.*sin(G*j)+51.*u,276.-443.*u)*s
			picture(rear,gradient,q,Vector2(3.+j%6,18.+j%8)*s,.29,sin(PI*u)*.871,GOLD)
func _draw() -> void:
	match kind:
		"beat_into_shape":_impact()
		"the_smith":_temper()
		"furnace":_smelt()
func _impact() -> void:
	var k := 1.-smoothstep(.349,.912,since)
	icon("vd_anvil",anvil,136.*s,.0,.91*k)
	if since<.0:return
	picture(self,FAULT,ft-Vector2.DOWN*21.,Vector2(204.,37.)*s,.0,k)
	streak(contact-Vector2(158.,.0)*s,contact+Vector2(158.,.0)*s,27.*s,HOT,surge)
	glint(contact,114.*s,GOLD,surge,.013)
	sparks(contact,since,HOT,231.*s,-1.57,1.,4,3.89)
	if dt>.0:afterimage("forge",HAND,GOLD,contact,.701)
func _temper() -> void:
	var r := open*fade
	var angle := 1.57+.211*(1.-lift)-1.048*arc
	var curve := hub.bezier_interpolate(hub+Vector2(-36.,-81.),HAND+Vector2(293.,-194.),HAND+Vector2(174.,-49.),arc)
	var span := (411.+38.*lift-126.*arc)*s
	_blade(self,curve,span,angle,r,.776,IVORY)
	light(curve,Vector2(62.,214.)*s,HOT,.683*(1.-arc)*open,angle)
	if dt<.0:return
	for j in range(2):
		var point := hub+Vector2((j*2.-1.)*102.,19.)*s
		sparks(point,dt-.069*j,GOLD,191.*s,-1.54,.854,j)
		glint(point,75.*s,GOLD,heat,-.28)
	var step := smoothstep(.0,.696,dt)
	var spot := curve+Vector2.UP.rotated(angle)*(step-.5)*span
	glint(spot,61.*s,IVORY,(1.-arc),.17)
	glint(curve+Vector2.DOWN.rotated(angle)*span*.201,49.*s,ICE,arc*r,.37)
func _smelt() -> void:
	var c := Color("ff7022")
	var r := 194.*s*open
	light(hub,Vector2.ONE*r*.617,c,.4*fade)
	glint(hub,38.*s,IVORY,heat*.69,.184)
	if stream>.47:
		var u := smoothstep(.47,1.,stream)
		for j in range(5+tier*4):
			var v := fposmod(1.837*t+j*.537,1.)
			var pos := (hub+Vector2.DOWN*r*.716).lerp(anvil,v)
			pos.x+=s*(32.*sin(j*G)+9.*sin(v*8.+j))
			light(pos,Vector2(8.,22.)*s,GOLD,sin(PI*v)*u*.641)
		picture(self,FAULT,anvil,Vector2(179.,36.)*s,.0,u)
		light(anvil,Vector2(262.,41.)*s,HOT,u)
		streak(anvil-Vector2.RIGHT*137.*s,anvil+Vector2.RIGHT*137.*s,12.*s,IVORY,u)
		sparks(anvil,dt-(.103 if small else .289),GOLD,144.*s,-1.511,u,7)
	if small:afterimage("trigger",HAND,HOT,anvil,.629)

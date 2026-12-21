extends "res://astra_regent/scripts/astra_rp_v3_lights.gd"
const ALT := false
const HIGHLANDS := """
 vec2 p=uv;
 vec2 wind=vec2(.037*t,.0)+gust*.037;
 vec3 gas1=texture(TEXTURE,clamp(p*.824+.05+wind,vec2(.0),vec2(1.))).rgb;
 vec3 stars=glitter(uv,t);
 float energy=gs((pos.y-.41*pos.x)*5.31)*strike;
 float ground=gs((p.y-.469)*4.);
 bool dusk=pigment.b>.57;
 vec3 amber=dusk?vec3(.427,.238,.587):vec3(.943,.198,.043);
 vec3 red=dusk?vec3(.044,.114,.291):vec3(.406,.021,.057);
 vec3 deep=vec3(.061,.017,.157);
 col=deep*.67+mix(red,pigment,gas.r)*gas1.r*.686+stars*.861;
 col+=amber*ground*(.416+.46*gas.b)+pigment*energy*.63;
 col+=vec3(.181,.087,.273)*gas.b*gs(p.y*3.);
 for(int j=0;j<4;j++){
   float k=float(j);
   float x=p.x*aspect*(.817+k*.317)+k*2.12;
   float h=.417+k*.053+.064*sin(7.*x)+.048*cos(2.36*x)-.073*abs(sin(14.7*x));
   float rough=texture(flow,vec2(x,p.y)*2.11).g;
   h+=.085*(rough-.41);
   vec3 mountain=mix(deep,vec3(.037,.021,.058),k*.293);
   mountain+=(dusk?vec3(.24,.26,.547):vec3(.517,.13,.123))*rough*(.96-.219*k);
   float fill=smoothstep(-.003,.002,p.y-h);
   col=mix(col,mountain,.761*fill);
   col+=mix(red,pigment,.69)*haze(h-p.y,26.)*.369;
 }
 col+=vec3(.72,.258,.113)*gs(pos.x*3.63)*gs((p.y-.551)*9.84)*(.47+strike*.38);
 col*=1.-.297*gs(pos.x*3.36)*gs(pos.y*3.1);
 alpha=.963*smoothstep(.0,.138,t)*(1.-cool*.543);
"""
const STONE := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform vec4 state;
uniform sampler2D grain : filter_linear,repeat_enable;
varying float gain;
void vertex(){gain=COLOR.a;}
vec2 tile(vec2 uv,float n){
 return (vec2(mod(n,5.),floor(n*.2))+clamp(uv,vec2(.001),vec2(.999)))*.2;
}
void fragment(){
 float f=state.x;
 float t=state.y;
 float cut=state.z;
 float dir=state.w;
 vec4 src=mix(texture(TEXTURE,tile(UV,floor(f))),texture(TEXTURE,tile(UV,min(floor(f)+1.,24.))),fract(f));
 vec2 q=vec2((UV.x-.5)*.85714+.048918*sign(dir),UV.y-.505);
 float d=q.y-dir*q.x;
 vec3 n=texture(grain,UV*1.144+vec2(.0,.081*t)).rgb;
 vec3 c=src.rgb;
 float veil=smoothstep(.458,.933,UV.y+.124*(n.g-.5));
 vec3 fog=dir<.0?vec3(.078,.146,.278):vec3(.195,.026,.061);
 c=mix(c,fog,.392*veil);
 c+=vec3(.203,.051,.022)*n.r*veil;
 float crack=exp(-abs(d+.021*(n.g-.51))*81.);
 float eruption=exp(-abs(d)*12.)*smoothstep(-.32,.26,q.x+.17);
 float flash=(1.-smoothstep(.247,.759,cut))*smoothstep(.0,.084,cut);
 c+=mix(vec3(1.,.087,.024),vec3(1.,.779,.276),crack)*flash*(crack+.371*eruption);
 float drift=n.g*.254+.243*UV.y;
 float exit=1.-smoothstep(.871,1.31,cut+.243-drift);
 float a=src.a*(1.-smoothstep(.794,.964,UV.y+.121*(n.g-.5)));
 COLOR=vec4(c,a*gain*exit);
}
"""
const SMOKE := """
shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform vec4 state;
uniform sampler2D grain : filter_linear,repeat_enable;
varying float gain;
void vertex(){gain=COLOR.a;}
void fragment(){
 vec2 p=(UV-.5)*vec2(2.,2.);
 float h=state.x;
 float t=state.y;
 float brand=state.z;
 vec3 n=texture(grain,p*vec2(.641,.82)+vec2(-.135*sign(p.x),.364)*t).rgb;
 vec3 fog=texture(grain,p*1.547+n.rg*.179+vec2(.0,t*.479)).rgb;
 float ash=.61*n.r+.39*fog.g;
 float d=p.y+.164*sin(p.x*4.157-t*2.)-.396*(.6-ash);
 float band=exp(-abs(d)*(6.-h*3.));
 float fire=exp(-abs(d+.118*(n.r-.5))*18.)*(.27+.893*ash)*brand;
 vec3 c=mix(vec3(.097,.028,.083),vec3(.626,.332,.316),ash*1.19);
 c+=vec3(1.,.216,.036)*fire;
 float mask=(1.-smoothstep(.472,.961,abs(p.x)))*(1.-smoothstep(.67,.969,abs(p.y)));
 COLOR=vec4(c,clamp(band*1.317+fire,.0,1.)*mask*gain);
}
"""
var keep: Sprite2D
var mist: Sprite2D
var split_cloud: Sprite2D
var base := Vector2.ZERO
var cut := Vector2.ZERO
var blade := Vector2.ZERO
var span := .0
var h := .0
var opacity := .0
var reveal := .0
var ink := Color("ff3a4f")

func _layer(label: String,source: Texture2D,shader_code: String) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.name=label
	piece.texture=source
	var mat := ShaderMaterial.new()
	mat.shader=program("c7_"+label,shader_code)
	mat.set_shader_parameter("grain",bank.v5_turbine)
	piece.material=mat
	piece.hide()
	if is_instance_valid(rear):rear.add_child(piece)
	else:
		add_child(piece)
		piece.show_behind_parent=true
	return piece

func _set_pose(image: Sprite2D,p: Vector2,size: Vector2,angle: float,gain: float,state: Vector4) -> void:
	image.visible=gain>.004
	if not image.visible:return
	image.position=p
	image.scale=size/image.texture.get_size()
	image.rotation=angle
	image.modulate.a=gain
	image.material.set_shader_parameter("state",state)

func _build() -> void:
	ink=Color("ff864c") if ALT else Color("fc214e")
	environment(Color("5768c9") if ALT else Color("bc204f"),HIGHLANDS,CLOUDS)
	keep=_layer("SplitTower",bank.c7_pagoda if ALT else bank.c7_keep,STONE)
	mist=_layer("StormDust",FLOW,SMOKE)
	split_cloud=_layer("StormDust",FLOW,SMOKE)

func _tick() -> void:
	h=maxf(.0,since)
	reveal=smoothstep(.0,.163,t)
	var end := 1.-smoothstep(.213,.986,finish)
	opacity=reveal*end
	span=(816. if not ALT else 796.)*lerpf(.38,1.,size_k)
	var pan := -.048918 if ALT else .048918
	var slope := -.457 if ALT else .394
	blade=Vector2(1.,slope).normalized()
	base=ft
	cut=base+Vector2.UP*.386*span
	emitter(cut)
	power=surge
	var center := cut+Vector2(pan,-.005)*span
	var pose := minf(24.,maxf(.0,h-.161)*24.7)
	var gain := opacity*(.583 if tier==0 else .994)
	var progress := smoothstep(.135,1.117,h)
	_set_pose(keep,center,Vector2(.8571429,1.)*span,.0,gain,Vector4(pose,t,h,slope))
	var dust_gain := smoothstep(.0,.382,t)*end
	_set_pose(mist,base+Vector2.UP*66.,Vector2(.97,.394)*span,.0,dust_gain*.92,Vector4(progress,t,.17+.46*surge,.0))
	var breakup := smoothstep(.129,.341,h)*(1.-smoothstep(.673,1.234,h))
	var seam := cut+Vector2((-1. if ALT else 1.)*77.*progress,147.*progress*progress)
	_set_pose(split_cloud,seam,Vector2(.598+.318*progress,.148+.447*progress)*span,blade.angle()*.93,.81*breakup,Vector4(progress,t,1.-progress,.0))

func _distant() -> void:
	for j in range(23+18*tier):
		var r := fposmod(.813*j+t*.471,1.)
		var p := base+Vector2(363.*sin(j*6.99)+82.*sin(2.1*t+G*j),-581.*r)*size_k
		picture(rear,gradient,p,Vector2(8.+float(j%5),2.3),-1.16,.711*opacity*sin(PI*r),GOLD)
	picture(rear,gradient,base,Vector2(392.,61.)*size_k,.0,.853*opacity,ink)

func _draw() -> void:
	var entry := cut-blade*span*.373
	var exit := cut+blade*span*.373
	if since<.0:return
	if h<.115:_from_hand(cut)
	if h<.079:return
	var f:=smoothstep(.079,.179,h)
	var head := entry.lerp(exit,f)
	var tail := entry.lerp(exit,smoothstep(.115,.39,h))
	var a := fade_at(h,.514)
	streak(tail,head,68.*size_k,ink,a)
	streak(tail,head,11.*size_k,IVORY,a)
	if h>=.118 and h<.487:
		var glow := sin(PI*smoothstep(.118,.487,h))
		light(cut,Vector2(span*.36,9.)*size_k,IVORY,glow,blade.angle())
		light(cut,Vector2(span*.41,45.)*size_k,ink,glow*.64,blade.angle())
	glint(head,99.*size_k,IVORY,a,blade.angle())
	for j in range(11+15*tier):
		var age := h-.161-.122*fposmod(j*.619,1.)
		var g := age/(.627+.317*fposmod(.714*j,1.))
		if g<=.0 or g>=1.:continue
		var origin := cut+blade*(sin(j*G)*142.*size_k)
		var q := origin+Vector2((197.*cos(2.312*j)+87.)*g,363.*g*g-(64.+j%7*22.)*sin(PI*g))*size_k
		var fade := 1.-smoothstep(.61,1.,g)
		if j%3==1:shard(j,q,(7.+j%13)*size_k,g*6.7+G*j,fade,Color("f7b28d"))
		else:light(q,Vector2(2.+j%4,13.+j%7)*size_k,GOLD,fade,-.29*cos(j))
	picture(self,FAULT,base+Vector2.UP*17.,Vector2(181.,41.)*size_k,.0,opacity,ink)
	glint(ht,98.*size_k,HOT,surge,.59)
	sparks(ht,h,HOT,178.*size_k,-1.47)

# The moving crescent separates at the current caster's fingers. Capture
# the launch only once. The target and local time still come from AAAC.
var released := false
var origin_cut := Vector2.ZERO

func _flash_edge(center: Vector2,axis: Vector2,rearward: Vector2,reach: float,gain: float) -> void:
	if gain<=.012:return
	var previous:=center-axis*reach+rearward*(reach*.29)
	for k in range(1,19):
		var u:=float(k)/9.-1.
		var q:=center+axis*(reach*u)+rearward*(reach*.29*u*u)
		var width:=maxf(.02,1.-absf(u-.055)*.94)
		draw_line(previous,q,Color(ink,.163*gain),31.*width,true)
		draw_line(previous,q,Color("ffb14c",gain*.86),10.*width,true)
		draw_line(previous,q,Color(IVORY,gain),4.3*width,true)
		previous=q

func _from_hand(contact: Vector2) -> void:
	if not released:
		origin_cut=HAND
		var layer:=_caster_layer()
		var model:=layer.get_node_or_null("AstraMoonlight") if is_instance_valid(layer) else null
		if is_instance_valid(model) and model.visible and model.get("action")=="devastate" and model.has_method("cut_tip_world"):
			var tip:Vector2=model.call("cut_tip_world")
			origin_cut=get_global_transform_with_canvas().affine_inverse()*tip
			if model.get("tracing"):print("MOON cast edge ",origin_cut," age=",t," contact=",contact)
		released=true
	var u:=clampf((h-.022)/.094,.0,1.)
	var c:=origin_cut.lerp(contact,u)
	var axis:=Vector2.from_angle(lerpf(.78,blade.angle(),u))
	var amount:=1.-smoothstep(.076,.113,h)
	_flash_edge(c,axis,Vector2.LEFT,lerpf(88.,.238*span,u),amount)
	light(c,Vector2(78.,29.),ink,.74*amount,axis.angle())


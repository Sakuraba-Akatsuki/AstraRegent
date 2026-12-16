extends "res://astra_regent/scripts/astra_rp_v4_01.gd"
# One main presentation plus a small, re-entrant response to actual flashes.
# _blade() is inherited from the existing Sovereign Blade renderer.
const BRASS := Color("ffb85f")
const LAVENDER := Color("cba2ff")
const HALL_SKY := """
 vec2 p=pos;
 float bend=.074*sin(phase_id*2.6)+.018*t;
 vec2 radial=turn(bend)*p;
 float theta=atan(radial.y,radial.x+.000001);
 float r0=max(.0004,length(radial));
 float x=log(.034+r0);
 vec2 horizon=vec2(.301,.447)+p*vec2(.491,.921);
 vec3 spiral=texture(TEXTURE,clamp(horizon+.014*gust-.026*p*phase_id,vec2(.001),vec2(.999))).rgb;
 float dust=texture(clouds,UV*.761+.07+.054*gust+vec2(-.031,.021)*t).g;
 float lace=texture(TEXTURE,.5+turn(.391*t)*p*min(.83,.418/r0)+gust*.049).r;
 float move1=phase_id+.041*sin(.94*t);
 float helix=sin(5.*theta+6.57*x+2.31*move1+.691*gust.r);
 float arc=pow(.511+.47*helix,4.);
 float radialBeam=pow(.515+.463*cos(54.*theta+2.1*dust+gust.x*1.27-.841*t),7.);
 float race=gs((r0-.24-.687*phase_id)*22.);
 float halo=gs((r0-.254)*12.);
 float broad=gs((p.y+.123*p.x+gust.y*.032)*9.7);
 float belt=gs((p.y+.16*p.x+gust.x*.046)*21.);
 vec2 whorl=vec2(.5)+turn(.493*t-1.035*x)*p*min(1.271,.421/r0);
 vec3 deep=texture(TEXTURE,clamp(whorl+gust*.04,vec2(.002),vec2(.998))).rgb;
 vec3 sky=vec3(.008,.012,.051)+vec3(.067,.059,.124)*gas.b*gas.r+vec3(.043,.088,.222)*dust;
 sky+=spiral*vec3(.81,.78,.965)+glitter(UV*.899+.047,t)*.95;
 sky+=vec3(.419,.183,.359)*broad*(.12+.403*dust);
 sky+=vec3(.914,.452,.131)*belt*dust*.82;
 sky+=vec3(.441,.239,.606)*radialBeam*(.179+.49*strike)*gs(r0*1.326);
 sky+=halo*vec3(.916,.427,.111)*(.231+.919*dust+.156*radialBeam+.33*strike);
 sky+=vec3(.719,.452,.234)*race*(.11+.473*lace);
 float center=fade(.128-.036*phase_id,.195-.036*phase_id,r0);
 vec3 eye=vec3(.041,.023,.162)+vec3(.27,.044,.446)*deep.b*deep.r;
 eye+=vec3(.31,.124,.734)*arc*(.109+.81*deep.g)+deep*vec3(.41,.32,.52);
 eye+=glitter(whorl,t)*vec3(.799,.887,1.);
 eye+=vec3(.587,.38,.829)*gs((r0-.103-.019*lace)*61.)*(.27+deep.b);
 eye+=vec3(.791,.547,.247)*gs((r0-.135+.026*phase_id)*107.)*(.46+lace);
 eye+=vec3(.499,.587,1.)*gs(r0*16.)+vec3(.99,.879,.782)*gs(r0*49.);
 col=mix(sky,eye,center);
 col+=vec3(1.,.711,.371)*gs(p.y*146.)*gs(p.x*1.984)*(.13+.49*strike);
 alpha=.942*smoothstep(.0,.13,t)*(1.-.329*cool);
"""
const PETALS := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 motion;
varying vec4 tint;
mat2 twist(float angle){return mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));}
void vertex(){tint=COLOR;}
void fragment(){
 vec2 p=2.*UV-1.;
 float r=length(p);
 float a=atan(p.y,p.x+.00001);
 // Inverse-project the same hinge positions as forge/iris.py. Every
 // intermediate opening angle is available, including a fast interruption.
 vec2 local=1.9835*p;
 vec3 c=vec3(0.);
 float alpha=0.;
 float shift=motion.z;
 mat2 rotate_step=twist(-.62831853072);
 mat2 pivot=twist(1.131*shift);
 for(int i=0;i<10;i++){
  vec2 uv0=pivot*(local+vec2(0.,1.86+.746*shift));
  uv0/=vec2(cos(.221*shift),cos(.126*shift));
  uv0=.5+(uv0-vec2(.064,.579))/vec2(2.52,2.94);
  if(uv0.x>.0&&uv0.y>.0&&uv0.x<1.&&uv0.y<1.){
    vec4 leaf=texture(TEXTURE,uv0);
    c=mix(c,leaf.rgb,leaf.a);
    alpha+=leaf.a*(1.-alpha);
  }
  local=rotate_step*local;
 }
 float arc=pow(.502+.493*cos(a*2.-motion.z*5.44-r*1.8),9.);
 float edge=1.-smoothstep(.93,.981,r);
 float shine=exp(-abs(r-.212-motion.z*.87)*19.);
 c+=vec3(.982,.757,.438)*(arc*.28+shine*.704)*(vec3(.07)+c);
 c+=vec3(.178,.213,.571)*pow(max(c.b-c.r,.0),.8)*motion.y;
 COLOR=vec4(c,edge*alpha*motion.w*tint.a);
}
"""
var panels: Sprite2D
var driver: ShaderMaterial
var ready_k := 0.
var retract := .0
var deploy := .0
var time_gate := .0
var gate_scale := 1.
var ring_turn := .0
var echo_age := -1.
var echo_index := 0
var tone := .0
var originals: Array[WeakRef]=[]
var native_segments: Array[Vector2]=[]
var logged_clearance := false
func _build() -> void:
	small=is_trigger or is_deferred
	if small:return
	# Read the real blade once per cast. Never hide it, move it or change
	# its z-order. Project it again each frame because the actor animates.
	for item in _owned_blades():
		originals.append(weakref(item))
	environment(LAVENDER,HALL_SKY,bank.iv_arm_sky)
	if not is_instance_valid(rear):return
	panels=Sprite2D.new()
	panels.name="AstraVaultPetals"
	panels.show_behind_parent=true
	panels.texture=bank.iv_arm_leaf
	driver=ShaderMaterial.new()
	driver.shader=program("arsenal_iris_c",PETALS)
	panels.material=driver
	rear.add_child(panels)
func _read_blades() -> void:
	native_segments.clear()
	for ref in originals:
		var sprite: Sprite2D=ref.get_ref()
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree() or sprite.texture==null:continue
		var xf := inverse*sprite.get_global_transform_with_canvas()
		var bounds := sprite.get_rect()
		var center := xf*bounds.get_center()
		if absf(center.x)>639. or center.y>87. or center.y< -784.:continue
		var extent := xf.y*bounds.size.y*.469
		if extent.length()<21.:continue
		native_segments.append(center-extent)
		native_segments.append(center+extent)
func _clearance(pivot: Vector2,dir: Vector2,h: float) -> float:
	var clear := 1.
	for i in range(0,native_segments.size(),2):
		var pair := Geometry2D.get_closest_points_between_segments(pivot-dir*h,pivot+dir*h,native_segments[i],native_segments[i+1])
		var space := pair[0].distance_to(pair[1])
		clear=minf(clear,smoothstep(25.,53.,space))
	return clear
func _existing_slot(side: float) -> float:
	# A floating blade at the flank occupies one visual bay. Give the bays
	# immediately above and below it their own room instead of dimming both.
	for i in range(0,native_segments.size(),2):
		var a := native_segments[i]
		var b := native_segments[i+1]
		var center := .5*(a+b)
		if center.x*side>142. and center.y< -78. and center.y> -272. and absf(b.y-a.y)<52.:
			return center.y
	return 0.
func _tick() -> void:
	s=size_k
	fade=1.-finish
	if small:
		echo_age=ready_at("trigger") if is_trigger else ready_at("deferred")
		echo_index=int(sig.get("vault_count",1))
		tone=fade_at(echo_age,.49)
		return
	# Stay clear of the combat HUD and the bottom of the player portrait.
	var dt := ready_at("power")
	var release := smoothstep(.16,.742,dt)
	hub=Vector2(10.,-307.-38.*release)
	var room := minf(1.,maxf(.563,-wall(.029,.337).x/446.))
	s*=room
	_read_blades()
	emitter(hub)
	var latch := smoothstep(.12,.337,t)
	retract=1.-smoothstep(.085,.622,left)
	ready_k=smoothstep(.0,.231,t)
	open=smoothstep(.145,.736,t)*(1.-.674*retract)
	gate_scale=s*(.44+.56*ready_k+.024*sin(PI*open))*(1.-.278*release)*(1.-.36*retract)
	time_gate=dt
	deploy=smoothstep(.0,.312,dt)
	power=fade_at(dt,.516)
	pulse=smoothstep(.0,.668,dt)
	ring_turn=-.347*(1.-latch)+.152*open+.077*t-.44*retract+.298*release
	if is_instance_valid(panels):
		driver.set_shader_parameter("motion",Vector4(t,power,open,ready_k))
		panels.position=hub
		panels.scale=Vector2.ONE*384.*gate_scale/panels.texture.get_size()
		panels.rotation=-.126*open-.089*t
func _distant() -> void:
	if small:return
	var k := gate_scale
	var p := hub
	var gloss := 1.-smoothstep(.43,.94,retract)
	picture(rear,gradient,p,Vector2.ONE*306.*k,.0,.224*power,OPAL)
	# The vaulted frame turns against the independently animated iris.
	picture(rear,bank.iv_arm_frame,p,Vector2.ONE*293.*k,ring_turn,ready_k)
	var seal := 1.-smoothstep(.033,.46,open)
	picture(rear,bank.iv_arm_key,p,Vector2.ONE*99.*k*(.54+.46*seal),-ring_turn*2.7,seal*ready_k)
	for i in range(12):
		var a := i*PI/6.+ring_turn
		var pt := p+Vector2.UP.rotated(a)*226.*k
		var lit := .43+.47*cos(11.*t+i*1.34)
		picture(rear,gradient,pt,Vector2.ONE*33.*k,.0,lit*gloss,OPAL)
		if lit>.51:picture(rear,gradient,pt,Vector2(24.,3.)*k,a-.097,lit*gloss,IVORY)
	if tier==2:
		for j in range(39):
			var f := fposmod(.416*j+t*.542,1.)
			var axis := Vector2.from_angle(G*j-.17*t)
			var at := p+axis*Vector2(826.,411.)*(.39+.631*f)
			var r := (6.+j%5*3.)*s
			var color := BRASS if j%3 else LAVENDER
			picture(rear,gradient,at,Vector2(r+15.*power,2.3)*s,axis.angle(),.932*sin(f*PI)*gloss,color)
	blade_bank(rear,false)
func blade_bank(layer: Node2D,near: bool) -> void:
	var count := 5 if tier==2 else (4 if tier==1 else 3)
	# A pair of curved vault walls. Far bays open first. Hilt, socket,
	# projected length and foreshortening share the same three-dimensional pose.
	for row in range(count):
		var u := float(row)/float(count-1)
		if (row==count-2)!=near:continue
		var delay := .161+.352*u
		var unfold := smoothstep(delay,delay+.351,t)
		var hold := 1.-smoothstep(.0,.938,retract)
		var advance := unfold*hold
		if advance<.009:continue
		for j in range(2):
			var sign_x := -1. if j==0 else 1.
			var slot := _existing_slot(sign_x)
			if slot<.0 and row==count-2:
				if not logged_clearance and OS.get_environment("ASTRA_PREVIEW_TRACE")=="1":
					logged_clearance=true
					print("ASTRA_VAULT reserved moving blade slot, row=",row," side=",sign_x)
				continue
			var theta := .494+1.769*u+.157*(1.-advance)+.098*sin(.413+2.87*t+.642*u)
			var radial := Vector2(sign_x*sin(theta),-cos(theta))
			var bank_tilt := -.051+.137*sin(2.812*t-.41)
			var dir := (radial*Vector2(1.,.806)).normalized().rotated(bank_tilt*(.33+.66*u))
			var parallax := sin(theta-.991)*.499+.5
			var z := .693+.306*parallax
			var launch := pulse*.046+power*.031
			var v := (53.+(98.+27.*parallax)*advance+launch*102.)*s
			var shoulder := hub+(radial*Vector2(v,v*.791)).rotated(.37*bank_tilt)
			var length_px := (213.+66.*sin(PI*u)+18.*sin(3.87*t+row*.692))*s*(.91+.176*parallax)
			# Limit the projected tip, not just the position of its hilt.
			var safe_x := wall(.021,.38).x if dir.x<.0 else wall(.963,.38).x
			var safe_y := wall(.098,.093).y if dir.y<.0 else wall(.433,.654).y
			var span_x := absf(shoulder.x-safe_x)/maxf(.001,absf(dir.x))
			var span_y := absf(shoulder.y-safe_y)/maxf(.001,absf(dir.y))
			length_px=minf(length_px,.94*minf(span_x,span_y))
			var depth := (.34+.66*advance)*length_px
			var pivot := shoulder+dir*depth*(.38+.164*advance)
			# On actual activation the near blades roll away from their
			# moorings while the iris recedes. Phase is staggered by depth.
			var release := smoothstep(.116+.143*u,.639+.137*u,time_gate)
			var yaw := .058*sin(t*4.03+row*.689+sign_x*.237)
			var arc := .45+1.934*u
			var spread := 265.+36.*u+13.*sin(t*4.+u)
			var dest := Vector2(sign_x*(spread*sin(arc)+16.+34.*pow(u,5.)),-304.-222.*cos(arc)+26.*u)
			dest+=Vector2(sign_x*11.*cos(3.6*t+u*2.31),9.*sin(2.75*t+u*4.31))
			var destination := Vector2(10.,-299.)+(dest-Vector2(0.,-299.))*s
			var pitch := sign_x*(.613+.477*u+.288*u*u+yaw)
			var vector := Vector2.UP.rotated(pitch)
			dir=dir.lerp(vector,release).normalized()
			var angle := dir.angle()+PI*.5
			var heritage := (183.+151.*sin(1.918*u)+11.*cos(t*3.2+u))*s
			var camera_depth := .825+.203*u
			depth=lerpf(depth,heritage*camera_depth*hold,release)
			pivot=pivot.lerp(hub.lerp(destination,hold),release)
			if slot<.0:
				if row==count-1:
					var tilt := clampf(dir.y,-.073,.117)
					dir=Vector2(sign_x,tilt).normalized()
					angle=dir.angle()+PI*.5
					depth*=.914
					pivot.y=maxf(pivot.y,slot+61.*s+absf(dir.y)*depth*.5)
				elif row<count-2:
					pivot.y=minf(pivot.y,slot-64.*s-absf(dir.y)*depth*.486)
			# Clamp in canvas space after the two three-dimensional banks unfurl.
			var extent := .499*depth
			var dx := absf(extent*dir.x)+.072*depth
			var dy := absf(extent*dir.y)+.068*depth
			pivot.x=clampf(pivot.x,wall(.016,.3).x+dx,wall(.956,.3).x-dx)
			pivot.y=clampf(pivot.y,wall(.5,.086).y+dy,wall(.5,.653).y-dy)
			var pos := pivot-dir*depth*.214
			var scale0 := (.601+.401*advance)*s
			var hit := sin(PI*unfold)
			var radius := 47.*scale0*(1.-.257*release)
			var projection := .818+.122*z+.08*sin(4.81*t+row*.619)-.251*sin(release*PI)
			var alpha := minf(1.,advance*2.97)*hold
			if not native_segments.is_empty():
				var free := _clearance(pivot,dir,depth*.487)
				alpha*=free
				if alpha<.008:continue
			var col := GOLD if row%2 else OPAL
			picture(layer,gradient,pos,Vector2.ONE*104.*scale0,.0,.69*alpha,col)
			var anchor := pos.lerp(pivot-dir*depth*.419,release)
			disc(layer,bank.iv_arm_dock,anchor,Vector2(radius*.992,radius*.481),t*sign_x*.726,angle,.981*alpha)
			var trail_k := sin(release*PI)
			if trail_k>.01:
				var from := hub+radial*132.*s
				var mid := (from+anchor)*.5
				picture(layer,gradient,mid,Vector2(.713*from.distance_to(anchor),11.*scale0),(anchor-from).angle(),trail_k*.96,GOLD)
			var tip := pivot+dir*.481*depth
			picture(layer,gradient,pivot,Vector2(49.*scale0,depth*.64),angle,(.33*power+.24)*alpha,col)
			picture(layer,gradient,tip,Vector2(19.,131.)*scale0,angle,hit*alpha,GOLD)
			_blade(layer,pivot,depth,angle,alpha,.381+.35*hit+.19*power+.39*trail_k,IVORY,projection)
			picture(layer,gradient,tip,Vector2(24.,3.)*scale0,angle-.34,alpha*(.61+.277*cos(t*7.+row)),IVORY)
			if tier>0:
				picture(layer,gradient,tip,Vector2.ONE*38.*scale0,.0,.34*alpha,IVORY)
func _draw() -> void:
	if small:
		_pulse_vault()
		return
	if not is_instance_valid(rear):
		# Local-only presentation on the gentle setting.
		blade_bank(self,false)
	blade_bank(self,true)
	var a := ready_k*(1.-retract)
	var apex := hub+Vector2.UP*101.*s
	var foot := Vector2(0.,-38.)
	if tier>0:
		disc(self,bank.iv_arm_frame,foot,Vector2(265.,24.)*s,.216*t,.0,.31*a)
	light(foot,Vector2(286.,28.)*s,BRASS,deploy*.587*a)
	glint(apex,43.*s,LAVENDER,.71*a*open,-.183)
	if time_gate<.0:return
	streak(apex+Vector2.LEFT*366.*s,apex+Vector2.RIGHT*366.*s,19.*s,BRASS,power*.691)
	glint(apex,(54.+48.*power)*s,IVORY,power*.94,.013)
	if tier>0:
		sparks(apex,time_gate-.037,BRASS,171.*s,-1.556,.86*a,19,3.22)
	motes(hub,Vector2(347.,249.)*s,IVORY,a*.91,.441,28)
func _pulse_vault() -> void:
	if echo_age<.0:return
	var entering := smoothstep(.0,.118,t)
	var draw_out := smoothstep(.0,.217,t)
	var leave := 1.-smoothstep(.041,.428,left)
	var exposure := entering*(1.-leave)
	var pin := Vector2(-281.,-152.)
	# Single emblem-sized opening on the left. No sky or screen flash.
	var k := s*(.748+.252*draw_out)
	var blade_turn := -.55+.223*draw_out-.173*tone+.081*sin(t*6.88)
	var dir := Vector2.UP.rotated(blade_turn)
	var emitter_pos := pin+Vector2(44.,26.)*s
	var r := (60.+9.*tone)*k
	light(emitter_pos,Vector2(112.,57.)*k,GOLD,.712*exposure,blade_turn)
	disc(self,bank.iv_arm_dock,emitter_pos,Vector2(r,r*.473),t*.922,blade_turn,.94*exposure)
	var length_px := (181.+57.*tone)*k*(.457+.543*draw_out)*(1.-leave*.633)
	var middle := emitter_pos+dir*(length_px*.347)
	_blade(self,middle,length_px,blade_turn,exposure,.69+.31*tone,IVORY,.938)
	var point := middle+dir*length_px*.477
	glint(point,(19.+22.*tone)*k,IVORY,exposure,-.14)
	var f := echo_age/.521
	if f<1.:
		var lift := 19.*float((echo_index-1)%3)
		var meet := Vector2(-106.,-252.)
		trail(point,point+Vector2(73.,-146.+lift),meet+Vector2(37.,-108.),meet,1.17*f,BRASS,13.*s,exposure*(1.-smoothstep(.676,.977,f)))
	sparks(emitter_pos,echo_age,BRASS,66.*s,-1.772,.7*exposure,echo_index,2.12)

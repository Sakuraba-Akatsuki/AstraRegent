extends "res://astra_regent/scripts/astra_moon.gd"

# The scene still has exactly one rig. Restrict all overrides to the derived
# rest-site node. The base script, merchant and combat instances stay untouched.
# The torso turns independently. The hip, heels, wrist and fingers stay put.
# Set once per room. The existing scene controller continues to own tick and cancel.
# Zero preserves the ordinary Moon Throne pose for other seats and when
# the lake theme is off. This script is a static resource of the main PCK.
var shore_mode:=0
var shore_quiet:=false
var shore_hover:=-1.
var shore_healed:=-1.
var shore_flame:=Vector2(808.,-218.)
var shore_tip:=Vector2.ZERO
var shore_wrap:=.0
var shore_wind:=.0
var shore_moth:=Vector2.ZERO
var shore_alpha:=.0

func astra_set_camp_pose(pose:int) -> void:
	shore_mode=pose if pose==2 or pose==3 else 0
	if shore_mode==0:
		shore_hover=-1.
		shore_healed=-1.
		shore_quiet=false

func _shore_lap(target:Vector2,twist:float) -> void:
	var socket:=Vector2(-44.,-112.).rotated(lean)
	var humerus:=Vector2(-36.,80.)
	var radius:=Vector2(112.,-8.)
	var d:=target-socket
	var phi:=acos(clampf((d.length_squared()+humerus.length_squared()-radius.length_squared())/(2.*d.length()*humerus.length()),-.999,.999))
	var alpha:=d.angle()+phi-humerus.angle()
	var beta:=(d-humerus.rotated(alpha)).angle()-radius.angle()
	shoulder_shift=alpha-lean+.052
	elbow_shift=beta-.494
	hand_shift=twist-.299-elbow_shift
	hem_shift=shoulder_shift*.47+.013*sin(clock*1.46-.45)
	channel_u=1.

func _room_idle() -> void:
	if shore_mode==0:
		super._room_idle()
		return
	var h:=shore_hover
	var r:=shore_healed
	var breathing:=sin(clock*1.64-.25)
	var phase:=fmod(clock,7.5)
	var blink:=maxf(_window(phase,.72,.82,.875,1.05),_window(phase,4.42,4.51,4.57,4.72))
	var finish:=smoothstep(4.62,6.64,h)
	var attention:=smoothstep(.04,1.18,h)*(1.-finish)
	var close:=maxf(smoothstep(.05,.65,r),smoothstep(4.42,5.09,h))
	var after:=smoothstep(.38,2.4,r)
	# Anchor the seat in the same bind coordinates used by UI 48.
	belly.y+=1.85*sin(clock*2.25)
	shore_alpha=.0
	shore_wrap=.0
	shore_wind=.0
	wing_angle=.166+.029*breathing
	feathers=.145+.021*breathing
	length_k=.455
	eyelid=blink
	var near_wrist:=Vector2(28.,12.)
	var near_angle:=.30
	var far_angle:=.175
	if shore_mode==2:
		# B. The eyes notice the visitor first. The far palm turns,
		# receives it and holds it level while Astra follows the lift.
		var notice:=smoothstep(.02,.59,h)
		var offer:=smoothstep(.28,1.77,h)
		var nest:=smoothstep(1.64,2.57,h)
		var send:=(smoothstep(2.67,3.68,h)*.52+.48*close)
		var ret:=maxf(smoothstep(.28,2.23,r),finish)
		var active:=1.-ret
		lean=.065+.012*breathing+(.101*notice-.058*nest-.072*send)*active
		neck=.048+.009*sin(clock*1.21-.5)+(.13*notice-.102*offer+.074*nest-.249*send)*active+.059*after
		eyelid=maxf(blink*(1.-attention),maxf(_window(h,1.95,2.033,2.075,2.211),_window(r,1.23,1.59,2.41,3.1)))
		reach=1.336-(1.021*offer+.121*nest+.315*send)*active+.022*breathing
		far_angle=.128-(.339*offer+.082*send)*active+.03*sin(clock*1.91)
		wing_angle+=(-.185*offer+.362*send)*active
		feathers+=.27*offer*active
		shore_wrap=.20*nest*active+.13*after
		shore_wind=.024*sin(clock*1.94-.76)-.018*send*active
	else:
		# C. Lift the chin first, a quiet two-hinge wing stretch follows.
		# The long tail responds a beat after the wing tips.
		var look:=smoothstep(.16,1.72,h)
		var stretch:=smoothstep(.48,2.49,h)
		var settle:=smoothstep(2.29,3.56,h)
		var home:=smoothstep(.08,2.24,r)
		var k:=(1.-home)*(1.-finish)
		var sky:=_window(phase,2.17,3.91,4.62,6.42)*(1.-attention)*(1.-home)
		lean=.031+.018*breathing-.121*look*k+.073*home-.042*sky
		neck=.044+.012*sin(clock*1.23)-.309*look*k+.143*home-.134*sky
		eyelid=maxf(blink*(1.-look*k),maxf(_window(h,.24,.37,.44,.64),_window(r,.31,.69,2.7,3.2)))
		reach=1.302-.188*stretch*k+.05*sin(clock*1.39)
		far_angle=.205+.017*stretch*k
		wing_angle+=(.838*stretch-.173*settle)*k-.18*home+.17*sky
		feathers+=(-.695*stretch+.13*settle)*k+.317*home
		shore_wrap=(-.55*smoothstep(1.04,2.89,h)+.16*settle)*k+.46*after
		shore_wind=(-.044*look+.064*stretch-.022*settle)*k+.027*sin(clock*1.68-1.09)
		near_angle=.30-.031*look*k
	_shore_lap(near_wrist,near_angle)
	wrist=far_angle-lean-reach
	cloth_drag=shore_wind
	_set_local_basis()
	var light:=.92 if shore_quiet else .92+.06*sin(clock*5.1)+.043*sin(clock*8.63+.35)+.021*sin(clock*13.8)
	material.set_shader_parameter("hearth",light*(1.-.66*after))

func _shore_tail(hip:Vector2,t:float) -> Vector2:
	var lag:=clock-.66*t
	var x:=17.*sin(lag*1.41-.32)
	var y:=11.*cos(lag*1.68-1.6)
	var tip:=Vector2(-70.+x-41.*shore_wrap,156.+y-57.*shore_wrap)
	var first:=Vector2(-207.-24.*shore_wrap,-7.)
	var middle:=Vector2(-267.-14.*shore_wrap,224.+15.*shore_wrap)
	shore_tip=hip+tip
	return hip+Vector2.ZERO.bezier_interpolate(first,middle,tip,t)

func _camp_ember() -> void:
	if shore_mode==0:
		super._camp_ember()
		return
	if shore_mode!=2 or shore_hover<.04:return
	var h:=shore_hover
	var cupped:=resting*Vector2(43.,-26.)
	var approach:=smoothstep(.0,1.81,h)
	var takeoff:=smoothstep(2.97,5.27,h)
	var land:=cupped+Vector2(2.,-15.+sin(clock*5.4)*3.)
	var start:=shore_flame+Vector2(-38.,-62.)
	var v:=start.bezier_interpolate(start+Vector2(-159.,-397.),land+Vector2(244.,-139.),land,approach)
	v+=Vector2(sin(h*13.)*19.,sin(h*7.)*25.)*sin(PI*approach)
	var destination:=v+Vector2(125.,-183.)
	shore_moth=v.bezier_interpolate(v+Vector2(6.,-78.),v+Vector2(-38.,-116.),destination,takeoff)
	var power:=smoothstep(.05,.47,h)*(1.-smoothstep(3.67,4.96,h))
	power*=1.-smoothstep(.07,.68,shore_healed)
	if power<.001:return
	var seated:=approach*(1.-takeoff)
	var at:=shore_moth
	shore_alpha=power
	var jade:=Color("65ffe7")
	var intensity:=power*(.48 if shore_quiet else 1.)
	_glow(cupped,Vector2(92.,55.),jade,.25*seated*intensity)
	_glow(at,Vector2.ONE*69.,jade,.36*intensity)
	_glow(at,Vector2.ONE*24.,Color("d1fff3"),.83*intensity)
	var wingbeat:=.5+.5*sin(h*27.3+sin(h*3.2)*.88)
	var bend:=lerpf(.9,.35,seated)
	var dir:=.24*sin(h*4.9)-.12
	# Four translucent, hinged membranes. Keep the tips separate when
	# the insect settles; pale yellow centre and two short antennae.
	for side in [-1.,1.]:
		var span:float=side*(18.+(wingbeat-.5)*bend*27.)
		for upper_wing in [true,false]:
			var edge:=PackedVector2Array()
			var tip:=Vector2(span,-13.-6.*wingbeat) if upper_wing else Vector2(span*.66,6.5-2.*wingbeat)
			var n:=tip.normalized().orthogonal()*(5.8 if upper_wing else 4.1)
			var ctrl1:=tip*.39+n*.8
			var ctrl2:=tip*.99+n*1.4
			var ctrl3:=tip*.92-n*1.62
			var ctrl4:=tip*.26-n*.64
			for k in 9:edge.append(at+Vector2.ZERO.bezier_interpolate(ctrl1,ctrl2,tip,float(k)/8.).rotated(dir))
			for k in range(1,8):edge.append(at+tip.bezier_interpolate(ctrl3,ctrl4,Vector2.ZERO,float(k)/8.).rotated(dir))
			draw_colored_polygon(edge,Color(.56,.96,.9,power*(.64 if upper_wing else .53)))
			draw_line(at,at+tip.rotated(dir)*.9,Color(.94,1.,.92,power*.77),1.24,true)
			draw_circle(at+tip.rotated(dir)*.83,1.6,Color(1.,1.,.86,power*.86),true,-1,true)
		draw_line(at+Vector2(0,-3.),at+Vector2(side*4.,-10.).rotated(dir),Color(1.,1.,.87,.55*power),.85,true)
	draw_line(at+Vector2.UP.rotated(dir)*4.,at+Vector2.DOWN.rotated(dir)*5.,Color(1.,.94,.64,power),3.2,true)

func _seated_joints() -> void:
	super._seated_joints()
	if shore_mode==3:
		var cuff:=belly+Vector2(109.,-19.)*size_k
		var span:=cuff-rear.origin
		rear=Transform2D(span.angle(),Vector2(span.length()/127.,size_k),.0,rear.origin)
		resting.origin=cuff

func _seat_back(rim:Color) -> void:
	if shore_mode==3:
		_part("restSleeve",rear,rim)
	else:
		super._seat_back(rim)

func _seat_front(rim:Color) -> void:
	if shore_mode==3:
		_glow(resting*Vector2(41.,13.),Vector2(77.,25.),Color("4f315b"),.31)
		_part("restHand",resting,rim)
	super._seat_front(rim)

# Draped, skinned tail along the same 97-station guide as the HD rig.
func _tail() -> void:
	if shore_mode==0:
		super._tail()
		return
	var hip:=belly+Vector2(-53.,30.)*size_k
	var joints:=PackedVector2Array()
	var normals:=PackedVector2Array()
	for j in range(97):
		joints.append(_shore_tail(hip,j/96.))
	for j in range(97):
		var d:=joints[mini(j+1,96)]-joints[maxi(0,j-1)]
		normals.append(Vector2(d.y,-d.x).normalized())
	var template:PackedVector2Array=meshes.tail[0]
	var out:=PackedVector2Array()
	for index_ in range(template.size()):
		var j:=96-index_%97
		var row:Array=TAIL_GUIDE[j]
		var width:float=(template[index_].y-float(row[2]))*float(row[3])
		out.append(joints[j]+normals[j]*width)
	tail_path=joints
	_submit("tail",out,Color(.941,.917,1.))

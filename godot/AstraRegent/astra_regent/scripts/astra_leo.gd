extends Node2D
# Each atlas region is registered to a common coordinates-at-contact frame.
# Native resolution is 2x. All pose values are driven externally by Zodiac.
var BODY: Texture2D = load("res://astra_regent/vfx/sig_leo_body.png") as Texture2D
var FAR: Texture2D = load("res://astra_regent/vfx/sig_leo_far.png") as Texture2D
var FLAMES: Texture2D = load("res://astra_regent/vfx/sig_leo_flames.png") as Texture2D
var MANE: Texture2D = load("res://astra_regent/vfx/sig_leo_mane.png") as Texture2D
var JAW: Texture2D = load("res://astra_regent/vfx/sig_leo_jaw.png") as Texture2D
var FACE: Texture2D = load("res://astra_regent/vfx/sig_leo_face.png") as Texture2D
var SHOULDER: Texture2D = load("res://astra_regent/vfx/sig_leo_shoulder.png") as Texture2D
var ARM: Texture2D = load("res://astra_regent/vfx/sig_leo_arm.png") as Texture2D
var PAW: Texture2D = load("res://astra_regent/vfx/sig_leo_paw.png") as Texture2D

const WRIST := Vector2(190.,72.)
const ELBOW := Vector2(48.,95.)
const JOINT := Vector2(-44.,35.)
const NECK := Vector2(8.,-38.)
const FANG := Vector2(40.,-34.)
const CLAW := Vector2(314.6,90.4)
var _flame := Transform2D.IDENTITY
var _mane := Transform2D.IDENTITY
var _skull := Transform2D.IDENTITY
var _jaw := Transform2D.IDENTITY
var _rear := Transform2D.IDENTITY
var _shoulder := Transform2D.IDENTITY
var _arm := Transform2D.IDENTITY
var _paw := Transform2D.IDENTITY
var _shine := 0.0

func _joint(p: Vector2, angle: float, stretch: float = 1.) -> Transform2D:
	var axis := Vector2.from_angle(angle)
	var basis := Transform2D(axis*stretch,Vector2(-axis.y,axis.x),Vector2.ZERO)
	basis.origin = p - basis*p
	return basis

func pose(t: float, power: float) -> void:
	var weight := clampf(power,0.,1.)
	var u := clampf(t,0.,1.)
	var closing := 1.-smoothstep(.065,.36,u)
	var returning := smoothstep(.5,.97,u)
	var follow := sin(PI*clampf((u-.36)/.34,0.,1.))
	var bow := closing+returning*.72
	var drive := .92+.08*weight
	# Shoulder, elbow and wrist each inherit the preceding rotation. The
	# forearm extends as the shoulder uncoils, then the toes swipe down.
	_shoulder = _joint(JOINT,drive*(.315*bow-.065*follow))
	_arm = _shoulder*_joint(ELBOW,drive*(-.34*closing-.185*returning+.096*follow),1.-.115*bow)
	_paw = _arm*_joint(WRIST,.185*closing+.132*follow+.029*returning)
	_rear = _joint(Vector2(40.,65.),.18-.082*closing+.02*follow-.048*returning,.84+.052*closing+.074*returning)
	# The mane lags the head; the jaw opens around a point behind the muzzle.
	var wind := sin((u-.36)*15.)
	_flame = _joint(NECK,.049*wind+.024*bow,1.-.18*bow)
	_mane = _joint(NECK,.038*sin((u-.36)*11.)-.035*closing,1.-.06*bow)
	_skull = _joint(NECK,.129*closing-.088*follow-.096*returning)
	_jaw = _skull*_joint(FANG,-.318*closing-.29*returning+.038*follow)
	_shine = smoothstep(.15,.36,u)*(1.-smoothstep(.37,.66,u))*(.76+.24*weight)
	queue_redraw()

func anchors() -> PackedVector2Array:
	return PackedVector2Array([_shoulder*Vector2(-34,26),_mane*Vector2(-45,-51),_mane*Vector2(-66,-107),_mane*Vector2(-29,-153),_mane*Vector2(12,-181),_mane*Vector2(55,-160)])

func tip() -> Vector2:
	return _paw*CLAW

func _piece(tex: Texture2D, box: Rect2, bone: Transform2D) -> void:
	draw_set_transform_matrix(bone)
	draw_texture_rect(tex,box,false)

func _spark(p: Vector2, r: float, col: Color) -> void:
	var x := Vector2.RIGHT*r
	var y := Vector2.DOWN*r*.68
	var a := (x+y)*.115
	var b := (x-y)*.115
	draw_colored_polygon(PackedVector2Array([p+x,p+a,p+y,p-b,p-x,p-a,p-y,p+b]),col)

func _draw() -> void:
	_piece(BODY,Rect2(-356,-157,442,318),Transform2D.IDENTITY)
	_piece(FAR,Rect2(-12,12,270,168),_rear)
	_piece(FLAMES,Rect2(-354,-224,482,382),_flame)
	_piece(MANE,Rect2(-235,-220,368,382),_mane)
	_piece(JAW,Rect2(-4,-84,166,160),_jaw)
	_piece(FACE,Rect2(-60,-236,251,284),_skull)
	if _shine>.06:
		var glint := Color(1.,.96,.72,_shine*.92)
		draw_line(Vector2(80.,-87.),Vector2(80.-105.*_shine,-99.),Color(glint,.55*_shine),1.6,true)
		_spark(Vector2(80.,-87.),10.+_shine*13.,glint)
	_piece(SHOULDER,Rect2(-158,-54,272,220),_shoulder)
	_piece(ARM,Rect2(-23,17,256,144),_arm)
	_piece(PAW,Rect2(159,-15,176,160),_paw)
	if _shine>.06:
		_spark(Vector2(275.,46.),6.+9.*_shine,Color(1.,.96,.63,_shine*.91))
	draw_set_transform_matrix(Transform2D.IDENTITY)


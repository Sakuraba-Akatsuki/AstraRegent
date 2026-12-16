extends Node2D
# Original two-tier flight feathers and a three-link kicking leg.
# pose() changes only local joints, leaving travel and fade to the director.
const IMAGES := [
	preload("res://astra_regent/vfx/sig_pegasus_tail.png"),
	preload("res://astra_regent/vfx/sig_pegasus_farwing.png"),
	preload("res://astra_regent/vfx/sig_pegasus_rear.png"),
	preload("res://astra_regent/vfx/sig_pegasus_haunch.png"),
	preload("res://astra_regent/vfx/sig_pegasus_folded.png"),
	preload("res://astra_regent/vfx/sig_pegasus_neck.png"),
	preload("res://astra_regent/vfx/sig_pegasus_mane.png"),
	preload("res://astra_regent/vfx/sig_pegasus_head.png"),
	preload("res://astra_regent/vfx/sig_pegasus_body.png"),
	preload("res://astra_regent/vfx/sig_pegasus_arm.png"),
	preload("res://astra_regent/vfx/sig_pegasus_cannon.png"),
	preload("res://astra_regent/vfx/sig_pegasus_hoof.png"),
	preload("res://astra_regent/vfx/sig_pegasus_flight.png"),
	preload("res://astra_regent/vfx/sig_pegasus_wing.png")
]
const CORNERS := [
	Vector2(-363,-20), Vector2(-228,-361), Vector2(-344,-14), Vector2(-322,-6),
	Vector2(-7,-40), Vector2(-72,-190), Vector2(-162,-214), Vector2(43,-215),
	Vector2(-185,-73), Vector2(-28,-35), Vector2(108,-32), Vector2(213,-39),
	Vector2(-357,-310), Vector2(-241,-214)
]
const PIVOTS := [
	Vector2(-164,24), Vector2(-8,-30), Vector2(-142,30), Vector2(-133,32),
	Vector2(12,1), Vector2(0,-17), Vector2(75,-154), Vector2(87,-126),
	Vector2.ZERO, Vector2(1,9), Vector2(139,-2), Vector2(232,-2),
	Vector2(-113,-107), Vector2(-21,-16)
]
var _parts: Array[Sprite2D] = []
var _toe := Vector2(292,-2)

func _init() -> void:
	for i in range(IMAGES.size()):
		var piece := Sprite2D.new()
		piece.texture = IMAGES[i]
		piece.centered = false
		piece.offset = CORNERS[i] * 2.0
		piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_parts.append(piece)
		add_child(piece)
	pose(0.0,1.0)

func _joint(i:int, roll:float, upstream:Transform2D=Transform2D.IDENTITY) -> Transform2D:
	var pivot:Vector2 = PIVOTS[i]
	var xform := upstream * Transform2D(roll,pivot-pivot.rotated(roll))
	_parts[i].transform = xform * Transform2D(Vector2(.5,0),Vector2(0,.5),Vector2.ZERO)
	return xform

func pose(t:float,power:float=1.) -> void:
	var lift := 1.0-smoothstep(.035,.345,t)
	var recover := smoothstep(.43,.90,t)
	var coil := lift+.70*recover
	var flap := sin((t-.36)*PI*2.1)*(.82+.18*clampf(power,0.,1.))
	_joint(0,.14+.13*flap)
	_joint(1,.19*flap)
	_joint(2,-.36-.09*flap)
	_joint(3,.15*flap)
	_joint(4,-.14*flap)
	var neck := _joint(5,-.085*flap)
	_joint(6,-.12*flap,neck)
	_joint(7,.11*flap,neck)
	_joint(8,0.)
	var shoulder := _joint(9,-.18*coil)
	var knee := _joint(10,1.52*coil,shoulder)
	var hoof := _joint(11,.41*coil,knee)
	_toe = hoof * Vector2(292,-2)
	var wing := _joint(13,.24*flap)
	_joint(12,.07*flap,wing)

# The constellation opens behind the near wing. Its four stars are fixed
# to the passage through which the forequarters emerge.
func anchors() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-300,-123),Vector2(-83,-190),Vector2(-38,103),Vector2(-254,163)])

func tip() -> Vector2:
	return _toe

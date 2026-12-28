extends Node2D

# Shoulders, elbow and wrist share a two-link chain. The arm closes into
# the shoulder first, then the bracer turns down as the gauntlet follows.
var CAPE: Texture2D = load("res://astra_regent/vfx/sig_orion_cape.png") as Texture2D
var CREST: Texture2D = load("res://astra_regent/vfx/sig_orion_plume.png") as Texture2D
var BODY: Texture2D = load("res://astra_regent/vfx/sig_orion_torso.png") as Texture2D
var HELM: Texture2D = load("res://astra_regent/vfx/sig_orion_helm.png") as Texture2D
var UPPER: Texture2D = load("res://astra_regent/vfx/sig_orion_upper.png") as Texture2D
var SHOULDER: Texture2D = load("res://astra_regent/vfx/sig_orion_shoulder.png") as Texture2D
var BRACER: Texture2D = load("res://astra_regent/vfx/sig_orion_bracer.png") as Texture2D
var FIST: Texture2D = load("res://astra_regent/vfx/sig_orion_fist.png") as Texture2D
var _f := Transform2D.IDENTITY
var _u := Transform2D.IDENTITY
var _b := Transform2D.IDENTITY
var _chest := Transform2D.IDENTITY
var _head := Transform2D.IDENTITY
var _crest := Transform2D.IDENTITY
var _cape := Transform2D.IDENTITY
var _guard := Transform2D.IDENTITY

func _joint(p: Vector2, theta: float) -> Transform2D:
	return Transform2D(theta,p-p.rotated(theta))

func pose(t: float, power: float) -> void:
	var lift := 1.-smoothstep(.045,.357,t)
	var recover := smoothstep(.47,.94,t)
	var follow := sin(clampf(t-.36,0.,.26)*PI/.26)
	var weight := .76+.24*power
	var curl := lift+.48*recover
	_chest = _joint(Vector2(-6.,111.),-.24*lift+.054*follow-.14*recover)
	_head = _chest*_joint(Vector2(19.,-58.),.024+.128*follow-.14*lift+.05*recover)
	_cape = _chest*_joint(Vector2(-43.,-43.),.14*sin(9.*t)-.11*follow)
	_crest = _head*_joint(Vector2(9.,-181.),.20*sin(9.4*t-.62))
	var shoulder := Transform2D(0.,Vector2(105.,-45.))
	_guard = _chest*shoulder*_joint(Vector2.ZERO,.05-.43*curl)
	_u = _chest*shoulder*Transform2D(.71-1.19*curl+.08*follow,Vector2.ZERO)
	_b = _u*Transform2D(.65-1.20*curl+.14*recover-.14*follow*weight,Vector2(129.,0.))
	_f = _b*Transform2D(.09+.29*lift-.32*recover,Vector2(122.,0.))
	queue_redraw()

func anchors() -> PackedVector2Array:
	return PackedVector2Array([_chest*Vector2(-57,145),_chest*Vector2(-4,132),_chest*Vector2(49,119),_guard*Vector2(17,-30)])

func tip() -> Vector2:
	return _f*Vector2(98.,-12.)

func _part(tex: Texture2D, origin: Vector2, joint: Transform2D) -> void:
	draw_set_transform_matrix(joint)
	draw_texture_rect(tex,Rect2(origin,tex.get_size()*.5),false)

func _draw() -> void:
	_part(CAPE,Vector2(-380,-140),_cape)
	_part(CREST,Vector2(-280,-290),_crest)
	_part(BODY,Vector2(-280,-130),_chest)
	_part(UPPER,Vector2(-60,-90),_u)
	_part(SHOULDER,Vector2(-100,-100),_guard)
	_part(HELM,Vector2(-110,-230),_head)
	_part(BRACER,Vector2(-80,-100),_b)
	_part(FIST,Vector2(-60,-100),_f)
	draw_set_transform_matrix(Transform2D.IDENTITY)

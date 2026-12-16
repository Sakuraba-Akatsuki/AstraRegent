extends "res://astra_regent/scripts/astra_minion.gd"
# Share the actual scarf, face, halo and dive hat. A transformation is not
# a play of the resulting card. No pounce, plunge damage, shield or audio.
var visible_alpha := .0
var look := .0
func bind(variant: String,quality: int) -> void:
	setup(variant,Vector2.ZERO,Vector2.RIGHT,quality,false)
	set_process(false)
func pose(at: Vector2,a: float,r: float,time: float,opacity: float,blink: float) -> void:
	position=at
	rotation=a
	scale=Vector2.ONE*maxf(.002,r)
	_age=time
	visible_alpha=opacity
	look=blink
	visible=opacity>.013 and r>.02
	queue_redraw()
func _draw() -> void:
	_spirit(Vector2.ZERO,.0,Vector2.ONE,visible_alpha,look)

extends Node2D
class_name MeleeSlash

var direction := Vector2.RIGHT
var radius := 78.0
var arc_radians := deg_to_rad(105.0)
var color := Color("#f0bd63")
var life := 0.18
var total_life := 0.18

func setup(origin: Vector2, aim: Vector2, reach: float, arc_degrees: float, tint: Color) -> void:
	global_position = origin
	direction = aim.normalized()
	radius = reach
	arc_radians = deg_to_rad(arc_degrees)
	color = tint

func _process(delta: float) -> void:
	life -= delta
	queue_redraw()
	if life <= 0:
		queue_free()

func _draw() -> void:
	var progress := 1.0 - life / total_life
	var alpha := clampf(life / total_life, 0.0, 1.0)
	var start_angle := direction.angle() - arc_radians * 0.5 + progress * 0.28
	var end_angle := direction.angle() + arc_radians * 0.5 + progress * 0.28
	draw_arc(Vector2.ZERO, radius, start_angle, end_angle, 18, Color(color, alpha), 7.0)
	draw_arc(Vector2.ZERO, radius - 10.0, start_angle, end_angle, 18, Color(1, 1, 1, alpha * 0.65), 2.0)
	var tip := Vector2.RIGHT.rotated(end_angle) * radius
	draw_rect(Rect2(tip - Vector2(3, 3), Vector2(6, 6)), Color(color, alpha))

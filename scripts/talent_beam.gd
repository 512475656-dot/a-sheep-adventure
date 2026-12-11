extends Node2D

var phase := 0.0
var duration := 1.05
var tint := Color("#ffcf5a")
var follow_target: Node2D

func setup(world_pos: Vector2, color: Color, follow: Node2D = null) -> void:
	global_position = world_pos
	tint = color
	follow_target = follow

func _ready() -> void:
	z_index = 26
	queue_redraw()

func _process(delta: float) -> void:
	phase += delta
	if is_instance_valid(follow_target):
		global_position = follow_target.global_position
	if phase >= duration:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var t := clampf(phase / duration, 0.0, 1.0)
	var fade := 1.0 - t
	var width := 16.0 + 20.0 * sin(t * PI)
	var height := 330.0 * (0.30 + 0.70 * minf(1.0, t * 3.0))
	for i in 6:
		var w := width * (1.0 - float(i) * 0.12)
		var a := fade * (0.12 - float(i) * 0.014)
		draw_rect(Rect2(Vector2(-w * 0.5, -height), Vector2(w, height)), Color(tint.r, tint.g, tint.b, a))
	draw_circle(Vector2.ZERO, 30.0 + 42.0 * t, Color(tint.r, tint.g, tint.b, fade * 0.16))
	draw_arc(Vector2.ZERO, 20.0 + 48.0 * t, 0, TAU, 36, Color(tint.r, tint.g, tint.b, fade * 0.8), 3.0)
	draw_arc(Vector2.ZERO, 10.0 + 26.0 * t, -phase * 3.0, -phase * 3.0 + PI * 1.4, 24, Color(1.0, 0.94, 0.68, fade * 0.9), 2.0)
	for i in 10:
		var a := TAU * float(i) / 10.0 + phase * 1.8
		var p := Vector2.RIGHT.rotated(a) * (36.0 + 44.0 * t)
		draw_line(p, p + Vector2.RIGHT.rotated(a) * 18.0 * fade, Color(tint.r, tint.g, tint.b, fade * 0.7), 2.0)

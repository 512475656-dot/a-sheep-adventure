extends Node2D

var radius := 92.0
var phase := 0.0
var blades: Array[float] = []

func setup(world_pos: Vector2, patch_radius := 92.0) -> void:
	global_position = world_pos
	radius = patch_radius
	z_index = 0
	phase = randf() * TAU
	for i in 18:
		blades.append(randf() * TAU)

func _process(delta: float) -> void:
	phase += delta
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(0.10, 0.34, 0.16, 0.34))
	draw_circle(Vector2.ZERO, radius * 0.72, Color(0.16, 0.48, 0.22, 0.26))
	for i in blades.size():
		var a := blades[i] + sin(phase * 1.5 + i) * 0.08
		var r := radius * (0.24 + 0.64 * float(i % 5) / 4.0)
		var p := Vector2.RIGHT.rotated(a) * r
		var h := 18.0 + float(i % 4) * 7.0
		draw_line(p, p + Vector2(sin(phase * 2.0 + i) * 4.0, -h), Color(0.30, 0.72, 0.32, 0.62), 2.0)
		draw_circle(p + Vector2(0, -h), 3.0, Color(0.44, 0.86, 0.42, 0.55))

func contains(world_pos: Vector2) -> bool:
	return world_pos.distance_to(global_position) <= radius * 0.88

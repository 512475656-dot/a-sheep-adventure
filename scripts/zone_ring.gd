extends Node2D

var game: Node
var phase := 0.0

func setup(owner_game: Node) -> void:
	game = owner_game
	z_index = 2

func _process(delta: float) -> void:
	phase += delta
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(game):
		return
	var center: Vector2 = game.spawn_origin
	var radius: float = game.competitive_zone_radius
	var local_center := center - global_position
	draw_arc(local_center, radius, 0, TAU, 128, Color(1.0, 0.28, 0.18, 0.62), 4.0)
	draw_arc(local_center, radius + 7.0, 0, TAU, 128, Color(1.0, 0.55, 0.20, 0.22), 8.0)
	draw_arc(local_center, radius + 16.0, phase * 0.5, phase * 0.5 + PI * 1.45, 64, Color(0.35, 1.0, 0.42, 0.30), 3.0)
	draw_arc(local_center, radius + 30.0, -phase * 0.8, -phase * 0.8 + PI * 1.2, 48, Color(0.55, 1.0, 0.45, 0.16), 2.0)
	for i in 16:
		var a := phase * 0.35 + TAU * float(i) / 16.0
		var p := local_center + Vector2.RIGHT.rotated(a) * radius
		draw_circle(p, 4.0, Color(1.0, 0.40, 0.20, 0.55))
	for i in 28:
		var a := phase * 0.45 + TAU * float(i) / 28.0
		var d := radius + 45.0 + fmod(float(i) * 97.0 + phase * 40.0, 420.0)
		var bubble := local_center + Vector2.RIGHT.rotated(a) * d
		var size := 5.0 + 3.0 * sin(phase * 3.0 + i)
		draw_circle(bubble, size, Color(0.28, 0.92, 0.35, 0.16))
		draw_circle(bubble + Vector2(0, -8), size * 0.45, Color(0.45, 1.0, 0.50, 0.28))

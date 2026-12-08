extends Node2D

var font: Font
var tint := Color("#8fe8ff")
var phase := 0.0

func setup(pos: Vector2, label_font: Font) -> void:
	global_position = pos
	font = label_font

func _ready() -> void:
	z_index = 60

func _process(delta: float) -> void:
	phase += delta
	queue_redraw()

func _draw() -> void:
	var r := 46.0 + sin(phase * 2.2) * 4.0
	for i in 4:
		draw_circle(Vector2.ZERO, r + 12.0 + i * 9.0, Color(tint.r, tint.g, tint.b, 0.05))
	draw_circle(Vector2.ZERO, r, Color(0.015, 0.05, 0.08, 0.88))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, tint, 3.0)
	draw_arc(Vector2.ZERO, r * 0.76, phase, phase + PI * 1.2, 40, Color(1, 1, 1, 0.52), 2.0)
	draw_arc(Vector2.ZERO, r * 0.52, -phase * 1.5, -phase * 1.5 + PI * 1.1, 32, tint.lightened(0.35), 2.0)
	draw_circle(Vector2.ZERO, 9.0 + 2.5 * sin(phase * 3.0), tint.lightened(0.45))
	draw_circle(Vector2.ZERO, 5.0, Color(1, 1, 1, 0.85))
	if font:
		draw_string(font, Vector2(-80, -r - 26.0), "传送门", HORIZONTAL_ALIGNMENT_CENTER, 160, 17, Color("#cfefff"))

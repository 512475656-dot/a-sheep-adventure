@tool
extends Control

## Pulsing rune diamond used by the charge-skill slot.

var phase := 0.0


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	phase += delta
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var pulse := 1.0 + sin(phase * 4.0) * 0.06
	draw_circle(center, 22.0 * pulse, Color(1.0, 0.16, 0.04, 0.10))
	draw_circle(center, 14.0 * pulse, Color(1.0, 0.42, 0.06, 0.16))
	var outer := PackedVector2Array([
		center + Vector2(0, -18) * pulse,
		center + Vector2(11, 0) * pulse,
		center + Vector2(0, 18) * pulse,
		center + Vector2(-11, 0) * pulse,
	])
	draw_colored_polygon(outer, Color(1.0, 0.16, 0.02, 0.95))
	var inner := PackedVector2Array([
		center + Vector2(0, -10) * pulse,
		center + Vector2(6, 0) * pulse,
		center + Vector2(0, 10) * pulse,
		center + Vector2(-6, 0) * pulse,
	])
	draw_colored_polygon(inner, Color(1.0, 0.72, 0.18, 0.98))
	draw_circle(center, 3.0 * pulse, Color(1.0, 0.98, 0.82, 0.95))

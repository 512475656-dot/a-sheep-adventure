@tool
extends Control

## Scabbard fill meter: one cell per stored blade.

var stored := 0
var capacity := 10
@export var cell_color := Color(0.98, 0.94, 0.80, 0.96)
@export var empty_color := Color(0.62, 0.58, 0.46, 0.22)
@export var empty_border := Color(0.95, 0.91, 0.76, 0.45)
@export var track_color := Color(0.10, 0.085, 0.055, 0.72)


func _draw() -> void:
	if capacity <= 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), track_color)
	var gap := clampf(size.x / float(capacity) * 0.12, 0.8, 3.0)
	var cell_width := (size.x - gap * float(capacity - 1)) / float(capacity)
	for i in capacity:
		var rect := Rect2(Vector2(float(i) * (cell_width + gap), 1.0), Vector2(cell_width, size.y - 2.0))
		if i < stored:
			draw_rect(rect, cell_color)
		else:
			draw_rect(rect, empty_color)
			draw_rect(rect, empty_border, false, 1.0)

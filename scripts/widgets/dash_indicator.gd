@tool
extends Control

## Dash charge meter: a refill bar on the left and charge pips on their own strip
## to the right, so the dots never sit on top of the bar.

var ratio := 1.0
var charges := 1
var charge_max := 1
@export var energy_color := Color(0.44, 0.78, 1.0, 1.0)
@export var track_color := Color(0.05, 0.09, 0.13, 0.92)
@export var outward_color := Color(0.62, 0.82, 1.0, 0.38)


func _draw() -> void:
	var ready := ratio >= 0.999
	var energy := energy_color
	var dim := Color(0.26, 0.33, 0.40, 0.9)
	var step := 13.0
	var dot_r := 4.0
	var gap := 12.0
	var slot_width := step * 5.0 + dot_r * 2.0
	var bar := Rect2(0.0, 3.5, maxf(48.0, size.x - slot_width - gap), 7.0)
	draw_rect(bar, track_color)
	if ratio > 0.001:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color(energy, 0.95 if ready else 0.62))
	draw_rect(bar, outward_color, false, 1.0)
	var count := clampi(charge_max, 1, 6)
	var dots_x := bar.size.x + gap + dot_r
	for i in count:
		var dot_pos := Vector2(dots_x + float(i) * step, 7.0)
		var lit := i < charges
		draw_circle(dot_pos, 5.2, Color(0.04, 0.07, 0.10, 0.96))
		draw_circle(dot_pos, dot_r, energy if lit else dim)
		draw_circle(dot_pos, 1.7, Color(0.88, 0.96, 1.0, 1.0) if lit else Color(0.42, 0.50, 0.56, 0.9))
		if lit:
			draw_arc(dot_pos, 7.0, 0.0, TAU, 18, Color(energy, 0.26), 1.0)

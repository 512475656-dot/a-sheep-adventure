@tool
extends ProgressBar
class_name BarMeter

## Progress bar whose look is fully described by exported colours, so it can be
## tuned in the 2D editor (Inspector → Bar Meter) and stays identical in game.

@export var fill_color := Color(0.95, 0.96, 0.97, 0.98):
	set(value):
		fill_color = value
		_apply_styles()
@export var base_color := Color(0.30, 0.32, 0.34, 0.82):
	set(value):
		base_color = value
		_apply_styles()
@export var edge_color := Color(0.86, 0.90, 0.92, 0.30):
	set(value):
		edge_color = value
		_apply_styles()
@export var corner_radius := 4:
	set(value):
		corner_radius = value
		_apply_styles()


func _ready() -> void:
	show_percentage = false
	_apply_styles()


func _apply_styles() -> void:
	if not is_inside_tree():
		return
	add_theme_stylebox_override("background", _make_box(base_color, corner_radius, edge_color))
	add_theme_stylebox_override("fill", _make_box(fill_color, corner_radius, Color(0, 0, 0, 0)))
	queue_redraw()


func _make_box(color: Color, radius: int, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = 0.0
	s.content_margin_right = 0.0
	s.content_margin_top = 0.0
	s.content_margin_bottom = 0.0
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(1)
	return s

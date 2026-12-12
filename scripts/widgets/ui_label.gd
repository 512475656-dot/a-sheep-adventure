@tool
extends Label
class_name UiLabel

## HUD text with everything exposed in the Inspector, so size and outline can be
## tuned in the 2D editor with a live preview.

@export_range(6, 120, 1) var font_px := 14:
	set(value):
		font_px = value
		_apply()

@export_range(0, 16, 1) var outline_px := 3:
	set(value):
		outline_px = value
		_apply()

@export var outline_tint := Color(0.02, 0.02, 0.02, 0.92):
	set(value):
		outline_tint = value
		_apply()

@export var shadow_tint := Color(0, 0, 0, 0.75):
	set(value):
		shadow_tint = value
		_apply()

## When on, the font follows the node height (drag the node to stretch the text).
@export var auto_fit_height := false:
	set(value):
		auto_fit_height = value
		_apply()


func _ready() -> void:
	if has_theme_font_size_override("font_size"):
		font_px = get_theme_font_size("font_size")
	if has_theme_constant_override("outline_size"):
		outline_px = get_theme_constant("outline_size")
	if has_theme_color_override("font_outline_color"):
		outline_tint = get_theme_color("font_outline_color")
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and auto_fit_height:
		_apply()


func _apply() -> void:
	var size_to_use := font_px
	if auto_fit_height:
		size_to_use = maxi(6, int(round(size.y * 0.62)))
	add_theme_font_size_override("font_size", size_to_use)
	add_theme_constant_override("outline_size", outline_px)
	add_theme_color_override("font_outline_color", outline_tint)
	add_theme_color_override("font_shadow_color", shadow_tint)
	queue_redraw()

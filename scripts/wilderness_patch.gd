extends Node2D

var patch_color := Color.WHITE
var patch_radius := 600.0

func setup(world_pos: Vector2, tint: Color, radius: float) -> void:
	global_position = world_pos
	patch_color = tint
	patch_radius = radius
	z_index = 0

func _draw() -> void:
	for i in 6:
		var ring_radius := patch_radius * (1.0 - float(i) * 0.13)
		var alpha := 0.075 * (1.0 - float(i) * 0.10)
		draw_circle(Vector2.ZERO, ring_radius, Color(patch_color.r, patch_color.g, patch_color.b, alpha))

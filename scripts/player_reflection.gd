extends Node2D

## Simple player reflection: a vertically flipped copy of the player's body
## sprite, mirrored around an anchor at the player's feet. Drawn after the
## world/puddles/walls but before enemies and the player.

var game
var player
const TINT := Color(0.62, 0.84, 1.0, 0.34)
const FEET_ANCHOR_Y := 16.0


func setup(owner_game, owner_player) -> void:
	game = owner_game
	player = owner_player


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(player) or not is_instance_valid(game):
		return
	var rw = game.get("rain_weather")
	if rw == null or not rw.visible:
		return
	var bs: Sprite2D = player.get("body_sprite")
	if not is_instance_valid(bs) or bs.texture == null:
		return
	var anchor := Vector2(player.global_position.x, player.global_position.y + FEET_ANCHOR_Y)
	# Mirror across the horizontal line through the anchor.
	var mirror := Transform2D(Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, anchor.y * 2.0))
	var m: Transform2D = mirror * bs.global_transform
	if bs.flip_h:
		m = m * Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
	draw_set_transform_matrix(m)
	var tex: Texture2D = bs.texture
	var size := tex.get_size()
	var tint := TINT
	tint.a *= bs.modulate.a
	draw_texture_rect(tex, Rect2(-size * 0.5, size), false, tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)

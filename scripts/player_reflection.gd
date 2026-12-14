extends Node2D

## Simple water reflection: vertically flipped copies of the player's body,
## the orbiting blades and the homing spirit swords, mirrored around an anchor
## at the player's feet. Drawn after world/puddles/walls, before actors.

var game
var player
const REFLECT_TINT := Color(0.62, 0.84, 1.0, 0.34)
const SWORD_TINT := Color(0.62, 0.84, 1.0, 0.30)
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
	var anchor := Vector2(player.global_position.x, player.global_position.y + FEET_ANCHOR_Y)
	var mirror := Transform2D(Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, anchor.y * 2.0))

	# Player body.
	var bs: Sprite2D = player.get("body_sprite")
	if is_instance_valid(bs) and bs.texture != null:
		_draw_mirror_sprite(bs, mirror, REFLECT_TINT)
	# Orbiting blades (same data the player uses for rendering).
	var blades: Array = player.get("blade_sprites")
	if blades != null:
		for blade in blades:
			if is_instance_valid(blade) and blade.visible and blade.texture != null:
				_draw_mirror_sprite(blade, mirror, SWORD_TINT)
	# Homing spirit swords live in the effects container.
	var effects = game.get("effects")
	if is_instance_valid(effects):
		for node in effects.get_children():
			if node is SpiritSword:
				var sword_sprite = node.get("sprite")
				if is_instance_valid(sword_sprite) and sword_sprite.texture != null:
					_draw_mirror_sprite(sword_sprite, mirror, SWORD_TINT)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_mirror_sprite(sprite: Sprite2D, mirror: Transform2D, tint: Color) -> void:
	var m: Transform2D = mirror * sprite.global_transform
	if sprite.flip_h:
		m = m * Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
	draw_set_transform_matrix(m)
	var tex: Texture2D = sprite.texture
	var size := tex.get_size()
	var mod := sprite.modulate
	var colors := Color(
		tint.r * mod.r,
		tint.g * mod.g,
		tint.b * mod.b,
		tint.a * mod.a
	)
	draw_texture_rect(tex, Rect2(-size * 0.5, size), false, colors)

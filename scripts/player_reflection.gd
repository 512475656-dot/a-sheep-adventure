extends Node2D

## Water reflection gated by an actual puddle under the player's feet.
## - player body: vertically flipped around the feet anchor
## - orbiting blades / homing spirit swords: position mirrored below the anchor,
##   rotation kept the same direction as the real sword (no reversed spinning)
## Drawn after world/puddles/walls, before actors.
## Temporarily disabled; set REFLECTION_ENABLED to true after the planned refactor.

const REFLECTION_ENABLED := false

var game
var player
const REFLECT_TINT := Color(0.62, 0.84, 1.0, 0.34)
const SWORD_TINT := Color(0.62, 0.84, 1.0, 0.30)
const FEET_ANCHOR_Y := 16.0
const PUDDLE_THRESHOLD := 0.55

var wet := 0.0


func setup(owner_game, owner_player) -> void:
	game = owner_game
	player = owner_player
	if not REFLECTION_ENABLED:
		visible = false
		set_process(false)
		set_physics_process(false)


func _process(delta: float) -> void:
	if not REFLECTION_ENABLED:
		return
	if is_instance_valid(player) and is_instance_valid(game):
		var rw = game.get("rain_weather")
		var target := 0.0
		if rw != null and rw.visible:
			target = _puddle_coverage(player.global_position + Vector2(0.0, 6.0))
		# Smooth so crossing a puddle edge fades instead of popping.
		wet = move_toward(wet, target, delta * 5.0)
	queue_redraw()


func _draw() -> void:
	if not REFLECTION_ENABLED:
		return
	if wet < 0.03 or not is_instance_valid(player) or not is_instance_valid(game):
		return
	var rw = game.get("rain_weather")
	if rw == null or not rw.visible:
		return
	var anchor := Vector2(player.global_position.x, player.global_position.y + FEET_ANCHOR_Y)
	var mirror := Transform2D(Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, anchor.y * 2.0))
	var fade := clampf(wet, 0.0, 1.0)

	# Player body: full vertical flip.
	var bs: Sprite2D = player.get("body_sprite")
	if is_instance_valid(bs) and bs.texture != null:
		var m: Transform2D = mirror * bs.global_transform
		if bs.flip_h:
			m = m * Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
		draw_set_transform_matrix(m)
		_draw_tex(bs, REFLECT_TINT, fade)

	# Orbiting blades: same rotation direction, mirrored position.
	var blades: Array = player.get("blade_sprites")
	if blades != null:
		for blade in blades:
			if is_instance_valid(blade) and blade.visible and blade.texture != null:
				_draw_sword_position_mirror(blade, anchor.y, SWORD_TINT, fade)
	# Homing spirit swords.
	var effects = game.get("effects")
	if is_instance_valid(effects):
		for node in effects.get_children():
			if node is SpiritSword:
				var sword_sprite = node.get("sprite")
				if is_instance_valid(sword_sprite) and sword_sprite.texture != null:
					_draw_sword_position_mirror(sword_sprite, anchor.y, SWORD_TINT, fade)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_tex(sprite: Sprite2D, tint: Color, fade: float) -> void:
	var tex: Texture2D = sprite.texture
	var size := tex.get_size()
	var mod := sprite.modulate
	draw_texture_rect(tex, Rect2(-size * 0.5, size), false, Color(
		tint.r * mod.r, tint.g * mod.g, tint.b * mod.b,
		tint.a * mod.a * fade
	))


func _draw_sword_position_mirror(sprite: Sprite2D, anchor_y: float, tint: Color, fade: float) -> void:
	var src := sprite.global_transform
	var mirrored_pos := Vector2(src.origin.x, anchor_y * 2.0 - src.origin.y)
	var rot := src.get_rotation()
	var sc := src.get_scale()
	if sprite.flip_h:
		sc.x = -sc.x
	var m := Transform2D(rot, sc, 0.0, mirrored_pos)
	draw_set_transform_matrix(m)
	_draw_tex(sprite, tint, fade)


# ---------------- CPU port of the puddle field (for gating) ----------------

func _hash21(x: float, y: float) -> float:
	var qx := fposmod(x * 123.34, 1.0)
	var qy := fposmod(y * 456.21, 1.0)
	var d := qx * (qx + 45.32) + qy * (qy + 45.32)
	qx += d
	qy += d
	return fposmod(qx * qy, 1.0)


func _cell_density(c: Vector2, local: Vector2, shape_var: float, size_rnd: float, wetness: float) -> float:
	var seed := _hash21(c.x, c.y)
	if seed < 0.56 - wetness * 0.08:
		return 0.0
	var off1 := Vector2(_hash21(c.x + 3.1, c.y + 7.4), _hash21(c.x + 9.2, c.y + 1.3)) - Vector2(0.5, 0.5)
	off1 *= 0.10
	var off2 := Vector2(_hash21(c.x + 1.7, c.y + 5.3), _hash21(c.x + 6.4, c.y + 8.8)) - Vector2(0.5, 0.5)
	off2 *= 0.14
	var off3 := Vector2(_hash21(c.x + 4.4, c.y + 2.8), _hash21(c.x + 8.1, c.y + 6.2)) - Vector2(0.5, 0.5)
	off3 *= 0.17
	var base := 0.15 + _hash21(c.x + 5.7, c.y + 2.2) * 0.19
	var r1 := base * (1.0 + (_hash21(c.x + 2.9, c.y + 4.1) - 0.5) * size_rnd * 4.0)
	var r2 := base * (0.38 + _hash21(c.x + 7.1, c.y + 1.9) * 0.50) * (1.0 + (_hash21(c.x + 6.3, c.y + 8.7) - 0.5) * size_rnd * 3.2)
	var r3 := base * (0.28 + _hash21(c.x + 4.8, c.y + 9.4) * 0.40) * (1.0 + (_hash21(c.x + 2.2, c.y + 6.7) - 0.5) * size_rnd * 2.6)
	r1 = minf(r1, 0.80 - off1.length())
	r2 = minf(r2, 0.80 - off2.length())
	r3 = minf(r3, 0.80 - off3.length())
	var d1 := (local - off1).length() / maxf(0.04, r1)
	var d2 := (local - off2).length() / maxf(0.04, r2)
	var d3 := (local - off3).length() / maxf(0.04, r3)
	var wob := sin(local.x * 5.5 + c.y * 1.7) + cos(local.y * 4.5 + c.x * 2.1) + 0.6 * sin((local.x + local.y) * 8.0 + c.x * 3.7)
	var amp := 0.12 * (0.2 + shape_var)
	d1 += wob * amp
	d2 += wob * amp * 0.83
	d3 += wob * amp * 0.67
	var k := maxf(0.0, 1.0 - d1) + maxf(0.0, 1.0 - d2) * 0.82 + maxf(0.0, 1.0 - d3) * 0.64
	return maxf(0.0, k)


func _puddle_coverage(pos: Vector2) -> float:
	var rw = game.get("rain_weather")
	if rw == null:
		return 0.0
	var scale: float = maxf(1.0, float(rw.get("puddle_scale")))
	var shape_var: float = float(rw.get("shape_variation"))
	var size_rnd: float = float(rw.get("size_random"))
	var wet_value = rw.get("wetness")
	var wetness: float = 0.70 if wet_value == null else float(wet_value)
	var warp := Vector2(
		sin(pos.x * 0.0081 + pos.y * 0.0027),
		cos(pos.y * 0.0073 - pos.x * 0.0019)
	) * shape_var * 3.5
	var field := pos + warp
	var cell := Vector2(floorf(field.x / scale), floorf(field.y / scale))
	var local := field / scale - cell - Vector2(0.5, 0.5)
	var density := 0.0
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var nc := cell + Vector2(float(ox), float(oy))
			var nlocal := local - Vector2(float(ox), float(oy))
			density += _cell_density(nc, nlocal, shape_var, size_rnd, wetness)
	var t := clampf((density - 0.30) / 0.42, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

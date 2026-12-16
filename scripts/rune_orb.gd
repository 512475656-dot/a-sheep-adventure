extends Node2D

var game: Node
var direction := Vector2.RIGHT
var speed := 1240.0
var damage := 40.0
var max_distance := 960.0
var travelled := 0.0
var phase := 0.0
var trail: Array[Vector2] = []
var hit_ids: Dictionary = {}
var knocked_ids: Dictionary = {}

func setup(owner_game: Node, dir: Vector2, amount: float) -> void:
	game = owner_game
	direction = dir.normalized()
	damage = amount

func _ready() -> void:
	z_index = 7
	queue_redraw()

func _physics_process(delta: float) -> void:
	phase += delta
	var step := speed * delta
	global_position += direction * step
	travelled += step
	trail.append(global_position)
	if trail.size() > 16:
		trail.pop_front()
	for enemy_node in game.enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.hp <= 0.0:
			continue
		var enemy_id := enemy.get_instance_id()
		var enemy_distance := enemy.global_position.distance_to(global_position)
		if is_instance_valid(game.player) and game.player.rune_shock and enemy_distance <= 132.0 and not knocked_ids.has(enemy_id):
			knocked_ids[enemy_id] = true
			var push := enemy.global_position - global_position
			if push.length_squared() < 1.0:
				push = direction.orthogonal()
			enemy.apply_knockback(push.normalized() * 190.0)
		var hit_radius := 48.0 if enemy.boss else (32.0 if enemy.elite else 26.0)
		if enemy_distance <= hit_radius + 24.0 and not hit_ids.has(enemy_id):
			hit_ids[enemy_id] = true
			enemy.take_damage(damage)
			if is_instance_valid(game.player):
				if game.player.rune_mark_enabled:
					enemy.rune_mark_time = 5.0
				if game.player.rune_thunder:
					game.spawn_rune_thunder_barrage(enemy.global_position, damage * 0.55)
			game.spawn_burst(global_position, Color("#ff4a18"), 22)
			game.spawn_burst(global_position, Color("#ffd070"), 10)
			game.shake_camera(1.5)
			if not is_instance_valid(game.player) or not game.player.rune_pierce:
				queue_free()
				return
	if travelled >= max_distance:
		game.spawn_burst(global_position, Color("#ff5a20"), 10)
		queue_free()
	queue_redraw()

func _draw() -> void:
	var flicker := 0.5 + 0.5 * sin(phase * 18.0)
	for i in trail.size():
		var fade := float(i + 1) / float(trail.size())
		var p := trail[i] - global_position
		draw_circle(p, 4.0 + 8.0 * fade, Color(1.0, 0.18 + 0.20 * fade, 0.04, 0.10 * fade))
		draw_circle(p, 2.0 + 4.0 * fade, Color(1.0, 0.62, 0.12, 0.18 * fade))
	draw_circle(Vector2.ZERO, 34.0 + flicker * 4.0, Color(1.0, 0.18, 0.03, 0.12))
	draw_circle(Vector2.ZERO, 20.0, Color(1.0, 0.42, 0.08, 0.20))
	var back := -direction
	var side := direction.orthogonal()
	for k in 3:
		var center := back * (14.0 + k * 12.0) + side * sin(phase * 14.0 + k * 1.7) * (4.0 + k * 2.0)
		var length := 22.0 + k * 9.0
		var width := 8.0 + k * 2.0
		var flame := PackedVector2Array([
			center + direction * (4.0 - k * 2.0),
			center + side * width - direction * length * 0.35,
			center - direction * length,
			center - side * width - direction * length * 0.35,
		])
		draw_colored_polygon(flame, Color(1.0, 0.16 + k * 0.12, 0.03, 0.28 - k * 0.05))
	var aim_angle := direction.angle() + PI * 0.5 + sin(phase * 6.0) * 0.05
	var diamond := PackedVector2Array([
		Vector2(0, -30).rotated(aim_angle),
		Vector2(14, 2).rotated(aim_angle),
		Vector2(0, 16).rotated(aim_angle),
		Vector2(-14, 2).rotated(aim_angle),
	])
	draw_colored_polygon(diamond, Color(1.0, 0.16, 0.02, 0.94))
	var inner := PackedVector2Array([
		Vector2(0, -18).rotated(aim_angle),
		Vector2(8, 1).rotated(aim_angle),
		Vector2(0, 9).rotated(aim_angle),
		Vector2(-8, 1).rotated(aim_angle),
	])
	draw_colored_polygon(inner, Color(1.0, 0.72, 0.18, 0.96))
	draw_circle(Vector2.ZERO, 4.0 + flicker * 2.0, Color(1.0, 0.98, 0.82, 0.95))

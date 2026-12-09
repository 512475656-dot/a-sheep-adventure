extends Node2D

var game: Node
var radius := 118.0
var duration := 5.0
var damage_per_second := 8.0
var timer := 0.0
var tick := 0.0
var phase := 0.0
var hostile := false

func setup(owner_game: Node, world_pos: Vector2, life := 5.0, is_hostile := false) -> void:
	game = owner_game
	global_position = world_pos
	duration = life
	hostile = is_hostile

func _ready() -> void:
	z_index = 5
	queue_redraw()

func _process(delta: float) -> void:
	timer += delta
	tick -= delta
	phase += delta
	if tick <= 0.0:
		tick = 0.4
		if hostile:
			if is_instance_valid(game.player) and game.player.alive:
				if game.player.global_position.distance_to(global_position) <= radius:
					game.player.take_damage(3.0, global_position)
					game.spawn_burst(game.player.global_position, Color("#63e06e"), 3)
		else:
			for enemy_node in game.enemies.get_children():
				if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
					continue
				var enemy := enemy_node as EmberEnemy
				if enemy.hp <= 0.0:
					continue
				if enemy.global_position.distance_to(global_position) <= radius:
					enemy.apply_poison(damage_per_second, 1.2)
	if timer >= duration:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var remain := clampf(1.0 - timer / duration, 0.0, 1.0)
	if remain <= 0.0:
		return
	draw_circle(Vector2.ZERO, radius, Color(0.12, 0.55, 0.18, 0.13 * remain))
	draw_circle(Vector2.ZERO, radius * 0.78, Color(0.18, 0.72, 0.24, 0.11 * remain))
	for i in 16:
		var a := phase * 0.7 + TAU * float(i) / 16.0
		var dist := radius * (0.20 + 0.62 * fmod(float(i) * 0.37 + phase * 0.08, 1.0))
		var p := Vector2.RIGHT.rotated(a) * dist
		var puff := 16.0 + sin(phase * 4.0 + i * 1.7) * 6.0
		draw_circle(p, puff, Color(0.20, 0.78, 0.28, 0.10 * remain))
		draw_circle(p + Vector2(0, -8), puff * 0.60, Color(0.36, 0.98, 0.42, 0.15 * remain))
	draw_circle(Vector2.ZERO, radius * 0.65, Color(0.18, 0.62, 0.24, 0.09 * remain))
	draw_arc(Vector2.ZERO, radius * 0.92, 0, TAU, 40, Color(0.35, 0.88, 0.40, 0.22 * remain), 2.0)
	for ring in 3:
		var ring_radius := radius * (0.34 + ring * 0.22)
		var start_angle := phase * (0.8 + ring * 0.35) + ring * 1.7
		draw_arc(Vector2.ZERO, ring_radius, start_angle, start_angle + PI * 1.35, 28, Color(0.42, 0.98, 0.45, (0.24 - ring * 0.05) * remain), 2.5)
	for i in 10:
		var a := -phase * 0.9 + TAU * float(i) / 10.0
		var p := Vector2.RIGHT.rotated(a) * radius * (0.28 + 0.52 * fmod(i * 0.31, 1.0))
		p.y -= fmod(phase * 22.0 + i * 7.0, 22.0)
		draw_circle(p, 4.0 + 2.0 * sin(phase * 3.0 + i), Color(0.52, 1.0, 0.52, 0.30 * remain))
		draw_circle(p + Vector2(0, -4), 1.5, Color(0.85, 1.0, 0.78, 0.40 * remain))

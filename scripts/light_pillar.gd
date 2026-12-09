extends Node2D

var game: Node
var radius := 88.0
var warning_time := 2.0
var damage := 10.0
var timer := 0.0
var struck := false
var leave_poison := false

func setup(owner_game: Node, world_pos: Vector2, amount := 10.0) -> void:
	game = owner_game
	global_position = world_pos
	damage = amount

func _ready() -> void:
	z_index = 8
	queue_redraw()

func _process(delta: float) -> void:
	timer += delta
	if not struck and timer >= warning_time:
		_strike()
	if timer >= warning_time + 0.85:
		queue_free()
	queue_redraw()

func _strike() -> void:
	struck = true
	if not is_instance_valid(game):
		return
	game.spawn_burst(global_position, Color("#ffb347"), 46)
	game.spawn_burst(global_position, Color("#ffe9a8"), 22)
	game.spawn_boss_explosion(global_position, radius)
	game.damage_orbit_blades_in_radius(global_position, radius, 22.0)
	if leave_poison:
		game.spawn_boss_poison_cloud(global_position)
	if is_instance_valid(game.player) and game.player.alive:
		if game.player.global_position.distance_to(global_position) <= radius:
			game.player.take_damage(damage, global_position)
	game.shake_camera(5.0)

func _draw() -> void:
	if not struck:
		var pulse := 0.5 + 0.5 * sin(timer * 7.0)
		var gather := clampf(timer / warning_time, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.72, 0.22, 0.10 + pulse * 0.06))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(1.0, 0.82, 0.35, 0.75), 3.0)
		draw_arc(Vector2.ZERO, radius * 0.55, 0, TAU, 32, Color(1.0, 0.88, 0.55, 0.42), 2.0)
		draw_line(Vector2(-radius * 0.6, 0), Vector2(radius * 0.6, 0), Color(1.0, 0.85, 0.45, 0.35), 2.0)
		draw_line(Vector2(0, -radius * 0.6), Vector2(0, radius * 0.6), Color(1.0, 0.85, 0.45, 0.35), 2.0)
		draw_circle(Vector2.ZERO, radius * (0.10 + gather * 0.16), Color(1.0, 0.78, 0.30, 0.28 + gather * 0.34))
		for i in 16:
			var a := TAU * float(i) / 16.0 + timer * 1.6
			var dist := radius * (1.0 - gather * 0.78) * (0.55 + 0.35 * sin(timer * 4.0 + i))
			var p := Vector2.RIGHT.rotated(a) * dist
			draw_line(p, p + Vector2.RIGHT.rotated(a + PI) * (10.0 + 18.0 * gather), Color(1.0, 0.58, 0.14, 0.30 + gather * 0.45), 2.0)
			draw_circle(p, 2.5 + 3.0 * gather, Color(1.0, 0.84, 0.38, 0.45 + gather * 0.40))
		draw_arc(Vector2.ZERO, radius * (0.9 - gather * 0.35), timer * 2.0, timer * 2.0 + PI * 1.4, 32, Color(1.0, 0.92, 0.72, 0.55), 3.0)
	else:
		var blast := clampf(1.0 - (timer - warning_time) / 0.85, 0.0, 1.0)
		var blast_radius := radius * (0.55 + blast * 0.43)
		draw_circle(Vector2.ZERO, blast_radius * 0.75, Color(1.0, 0.48, 0.08, 0.30 * blast))
		draw_circle(Vector2.ZERO, blast_radius * 0.45, Color(1.0, 0.90, 0.55, 0.55 * blast))
		draw_arc(Vector2.ZERO, blast_radius, 0, TAU, 46, Color(1.0, 0.62, 0.18, 0.90 * blast), 6.0)
		draw_arc(Vector2.ZERO, blast_radius * 0.62, 0, TAU, 36, Color(1.0, 0.95, 0.72, 0.85 * blast), 3.0)
		for i in 8:
			var a := TAU * float(i) / 8.0 + timer * 2.0
			var p := Vector2.RIGHT.rotated(a) * blast_radius * 0.72
			draw_circle(p, 6.0 * blast, Color(1.0, 0.55, 0.12, 0.7 * blast))

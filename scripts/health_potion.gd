extends Node2D

var game: Node
var target: EmberPlayer
var sprite: Sprite2D
var phase := 0.0
var collected := false

func setup(owner_game: Node, player: EmberPlayer) -> void:
	game = owner_game
	target = player

func _ready() -> void:
	sprite = Sprite2D.new()
	var texture = load("res://tiles/potion_red_01.png")
	if texture:
		sprite.texture = texture
	sprite.scale = Vector2(1.1, 1.1)
	sprite.z_index = 6
	add_child(sprite)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not visible or collected or not is_instance_valid(target) or not target.alive:
		return
	phase += delta
	sprite.position.y = sin(phase * 3.2) * 4.0
	var collector: Node2D = null
	var best_distance := 190.0
	var magnet_all := false
	if is_instance_valid(game):
		magnet_all = float(game.get("loot_magnet_timer")) > 0.0
	if magnet_all:
		best_distance = 1.0e12
	if target.alive:
		var target_distance := target.global_position.distance_to(global_position)
		if target_distance < best_distance:
			best_distance = target_distance
			collector = target
	if is_instance_valid(game) and game.competitive_mode and not magnet_all:
		for enemy_node in game.enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			var rival := enemy_node as EmberEnemy
			if rival.kind != "rival" or rival.hp <= 0.0:
				continue
			var rival_distance := rival.global_position.distance_to(global_position)
			if rival_distance < best_distance:
				best_distance = rival_distance
				collector = rival
	if is_instance_valid(collector):
		var distance := collector.global_position.distance_to(global_position)
		var pull_speed := 240.0 + (190.0 - distance) * 2.0
		if magnet_all:
			pull_speed = maxf(800.0, distance * 2.2)
		global_position = global_position.move_toward(collector.global_position, pull_speed * delta)
		if distance < 28.0:
			if collector is EmberPlayer:
				(collector as EmberPlayer).heal(10.0)
			elif collector is EmberEnemy:
				var rival := collector as EmberEnemy
				rival.hp = minf(rival.max_hp, rival.hp + 10.0)
			collected = true
			if is_instance_valid(game):
				game.spawn_burst(global_position, Color("#ff8a8a"), 16)
			queue_free()
	queue_redraw()

func _draw() -> void:
	var pulse := 1.0 + sin(phase * 4.0) * 0.08
	draw_circle(Vector2.ZERO, 20.0 * pulse, Color(1.0, 0.35, 0.35, 0.10))
	draw_arc(Vector2.ZERO, 16.0 * pulse, 0, TAU, 20, Color(1.0, 0.45, 0.45, 0.7), 2.0)

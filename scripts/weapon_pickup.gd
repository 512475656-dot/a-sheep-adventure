extends Area2D
class_name WeaponPickup

var game: Node
var target: EmberPlayer
var sprite: Sprite2D
var phase := 0.0
var tint := Color("#ffd478")
var collected := false
var pickup_delay := 0.0
var toss_velocity := Vector2.ZERO
var toss_time := 0.0
var spin_speed := 1.6
var spin_dir := 1.0
var life := 45.0

func setup(owner_game: Node, player: EmberPlayer, color: Color, delay := 0.0, toss := Vector2.ZERO) -> void:
	game = owner_game
	target = player
	tint = color
	pickup_delay = maxf(1.0, delay)
	toss_velocity = toss
	toss_time = 0.60 if toss.length() > 0.0 else 0.0
	spin_speed = 1.6 + toss.length() / 40.0
	spin_dir = -1.0 if randf() < 0.5 else 1.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 28.0
	shape.shape = circle
	add_child(shape)
	sprite = Sprite2D.new()
	var texture = load("res://tiles/short_sword_01.png")
	if texture:
		sprite.texture = texture
	sprite.scale = Vector2(0.55, 0.55)
	sprite.z_index = 5
	add_child(sprite)
	body_entered.connect(_on_body_entered)
	z_index = 5
	queue_redraw()

func _physics_process(delta: float) -> void:
	if collected:
		return
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if not visible:
		return
	phase += delta
	if is_instance_valid(sprite):
		spin_speed = move_toward(spin_speed, 1.6, delta * 18.0)
		sprite.rotation += spin_speed * spin_dir * delta
		sprite.position.y = sin(phase * 3.0) * 5.0
	if toss_time > 0.0:
		toss_time -= delta
		global_position += toss_velocity * delta
		toss_velocity = toss_velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	if pickup_delay > 0.0:
		pickup_delay = maxf(0.0, pickup_delay - delta)
		queue_redraw()
		return
	if is_instance_valid(game):
		var player_range: float = game.magnet_radius()
		var enemy_range: float = game.enemy_pickup_radius()
		var chosen_range := player_range
		var collector: Node2D = null
		var best_distance := 1.0e20
		if is_instance_valid(target) and target.alive:
			var player_distance := target.global_position.distance_to(global_position)
			if player_distance < player_range:
				collector = target
				best_distance = player_distance
				chosen_range = player_range
		var rival_scan: Array = game.competitive_rivals if game.competitive_mode else game.enemies.get_children()
		for enemy_node in rival_scan:
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			var enemy := enemy_node as EmberEnemy
			if enemy.kind != "rival" and not enemy.boss:
				continue
			var enemy_distance: float = enemy.global_position.distance_to(global_position)
			if enemy_distance < enemy_range and enemy_distance < best_distance:
				collector = enemy
				best_distance = enemy_distance
				chosen_range = enemy_range
		if is_instance_valid(collector):
			if best_distance < 30.0:
				_collect_for(collector)
			else:
				global_position = global_position.move_toward(collector.global_position, (chosen_range + (chosen_range - best_distance)) * delta)
	queue_redraw()

func _collect_for(collector: Node2D) -> void:
	if collector is EmberPlayer:
		_collect()
	elif collector is EmberEnemy:
		var enemy := collector as EmberEnemy
		enemy.add_rival_blade()
		if is_instance_valid(game):
			game.spawn_burst(global_position, Color("#ff9a8a"), 12)
		queue_free()

func is_protected() -> bool:
	return pickup_delay > 0.0

func _on_body_entered(body: Node) -> void:
	if pickup_delay > 0.0:
		return
	if body is EmberPlayer:
		_collect()

func _collect() -> void:
	if collected:
		return
	collected = true
	if is_instance_valid(target):
		target.add_blade()
	if is_instance_valid(game):
		game.spawn_burst(global_position, tint, 16)
	queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(phase * 4.0) * 0.12
	draw_circle(Vector2.ZERO, 26.0 * pulse, Color(tint, 0.10))
	draw_arc(Vector2.ZERO, 20.0 * pulse, 0, TAU, 24, Color(tint, 0.55), 2.0)
	draw_arc(Vector2.ZERO, 14.0 * pulse, phase, phase + PI * 1.2, 16, Color(tint, 0.8), 1.5)

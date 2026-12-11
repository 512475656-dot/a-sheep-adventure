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
var blade_count := 1
var count_label: Label
var locked_collector: Node2D
var flight_velocity := Vector2.ZERO
var curve_side := 1.0
var attract_time := 0.0

func setup(owner_game: Node, player: EmberPlayer, color: Color, delay := 0.0, toss := Vector2.ZERO) -> void:
	game = owner_game
	target = player
	tint = color
	pickup_delay = maxf(1.0, delay)
	toss_velocity = toss
	toss_time = 0.60 if toss.length() > 0.0 else 0.0
	spin_speed = 1.6 + toss.length() / 40.0
	spin_dir = -1.0 if randf() < 0.5 else 1.0
	curve_side = -1.0 if randf() < 0.5 else 1.0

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
	count_label = Label.new()
	count_label.position = Vector2(-20, -40)
	count_label.size = Vector2(40, 20)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.add_theme_font_size_override("font_size", 13)
	count_label.add_theme_color_override("font_color", Color("#ffe6a8"))
	count_label.add_theme_color_override("font_outline_color", Color("#1b0f08"))
	count_label.add_theme_constant_override("outline_size", 4)
	count_label.z_index = 7
	count_label.visible = blade_count > 1
	count_label.text = "×%d" % blade_count
	add_child(count_label)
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
		if is_instance_valid(locked_collector):
			var locked_alive := true
			if locked_collector is EmberPlayer:
				locked_alive = (locked_collector as EmberPlayer).alive
			elif locked_collector is EmberEnemy:
				locked_alive = (locked_collector as EmberEnemy).hp > 0.0
			if locked_alive:
				collector = locked_collector
				best_distance = collector.global_position.distance_to(global_position)
			chosen_range = player_range if collector is EmberPlayer else enemy_range
		if not is_instance_valid(collector):
			locked_collector = null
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
			locked_collector = collector
			if best_distance < 40.0:
				_collect_for(collector)
			else:
				attract_time += delta
				var to_target := collector.global_position - global_position
				var dir := to_target.normalized()
				var speed := lerpf(820.0, 1280.0, clampf(attract_time / 0.45, 0.0, 1.0))
				var curve_fade := clampf(1.0 - attract_time / 0.55, 0.0, 1.0)
				var near_fade := clampf((best_distance - 50.0) / 160.0, 0.0, 1.0)
				var curve := clampf(best_distance / maxf(1.0, chosen_range), 0.0, 1.0) * curve_fade * near_fade * 0.55 * curve_side
				var desired := (dir + dir.orthogonal() * curve).normalized() * speed
				if flight_velocity == Vector2.ZERO:
					flight_velocity = desired
				else:
					flight_velocity = flight_velocity.move_toward(desired, 6200.0 * delta)
				global_position += flight_velocity * delta
		else:
			attract_time = 0.0
			flight_velocity = Vector2.ZERO
	queue_redraw()

func _collect_for(collector: Node2D) -> void:
	if collector is EmberPlayer:
		_collect()
	elif collector is EmberEnemy:
		var enemy := collector as EmberEnemy
		for i in blade_count:
			enemy.add_rival_blade()
		if is_instance_valid(game):
			game.spawn_burst(global_position, Color("#ff9a8a"), 12)
		queue_free()

func is_protected() -> bool:
	return pickup_delay > 0.0

func add_stack(amount := 1) -> void:
	blade_count += maxi(1, amount)
	if is_instance_valid(count_label):
		count_label.text = "×%d" % blade_count
		count_label.visible = blade_count > 1
	queue_redraw()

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
		for i in blade_count:
			target.add_blade()
	if is_instance_valid(game):
		game.spawn_burst(global_position, tint, 16)
	queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(phase * 4.0) * 0.12
	draw_circle(Vector2.ZERO, 26.0 * pulse, Color(tint, 0.10))
	draw_arc(Vector2.ZERO, 20.0 * pulse, 0, TAU, 24, Color(tint, 0.55), 2.0)
	draw_arc(Vector2.ZERO, 14.0 * pulse, phase, phase + PI * 1.2, 16, Color(tint, 0.8), 1.5)

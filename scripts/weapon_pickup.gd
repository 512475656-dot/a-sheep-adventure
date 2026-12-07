extends Area2D
class_name WeaponPickup

var game: Node
var target: EmberPlayer
var sprite: Sprite2D
var phase := 0.0
var tint := Color("#ffd478")
var collected := false
var pickup_delay := 0.0

func setup(owner_game: Node, player: EmberPlayer, color: Color, delay := 0.0) -> void:
	game = owner_game
	target = player
	tint = color
	pickup_delay = delay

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
	phase += delta
	if is_instance_valid(sprite):
		sprite.rotation += delta * 1.6
		sprite.position.y = sin(phase * 3.0) * 5.0
	if pickup_delay > 0.0:
		pickup_delay = maxf(0.0, pickup_delay - delta)
		queue_redraw()
		return
	if is_instance_valid(game):
		for enemy_node in game.enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			if enemy_node.kind != "rival":
				continue
			if enemy_node.global_position.distance_to(global_position) < 32.0:
				enemy_node.add_rival_blade()
				game.spawn_burst(global_position, Color("#ff9a8a"), 8)
				queue_free()
				return
	if is_instance_valid(target) and target.alive:
		var distance := target.global_position.distance_to(global_position)
		if distance < 300.0:
			global_position = global_position.move_toward(target.global_position, (300.0 + (300.0 - distance)) * delta)
		if distance < 30.0:
			_collect()
	queue_redraw()

func _on_body_entered(body: Node) -> void:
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

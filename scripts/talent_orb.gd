extends Area2D
class_name TalentOrb

var game: Node
var target: EmberPlayer
var sprite: Sprite2D
var phase := 0.0
var collected := false
var life := 45.0

func setup(owner_game: Node, player: EmberPlayer) -> void:
	game = owner_game
	target = player

func _ready() -> void:
	collision_layer = 0
	collision_mask = 5
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 26.0
	shape.shape = circle
	add_child(shape)
	sprite = Sprite2D.new()
	var texture = load("res://tiles/crystal_01.png")
	if texture:
		sprite.texture = texture
	sprite.scale = Vector2(0.62, 0.62)
	sprite.modulate = Color("#ffd478")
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
		sprite.rotation += delta * 1.2
		sprite.position.y = sin(phase * 2.6) * 6.0
	if is_instance_valid(target) and target.alive:
		var distance := target.global_position.distance_to(global_position)
		if distance < 320.0:
			global_position = global_position.move_toward(target.global_position, (320.0 + (320.0 - distance)) * delta)
		if distance < 30.0:
			_collect()
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if collected:
		return
	if body is EmberPlayer:
		_collect()
	elif body is EmberEnemy and body.kind == "rival":
		collected = true
		body.grant_rival_talent()
		if is_instance_valid(game):
			game.spawn_burst(global_position, Color("#ffd478"), 22)
		queue_free()

func _collect() -> void:
	if collected:
		return
	collected = true
	if is_instance_valid(game):
		game.grant_random_talent()
		game.spawn_burst(global_position, Color("#ffd478"), 22)
	queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(phase * 3.4) * 0.14
	draw_circle(Vector2.ZERO, 24.0 * pulse, Color(1.0, 0.83, 0.45, 0.12))
	draw_arc(Vector2.ZERO, 19.0 * pulse, 0, TAU, 24, Color(1.0, 0.85, 0.5, 0.6), 2.0)
	draw_arc(Vector2.ZERO, 13.0 * pulse, phase, phase + PI * 1.3, 16, Color(1.0, 0.9, 0.65, 0.8), 1.5)

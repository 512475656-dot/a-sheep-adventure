extends Area2D
class_name OrbitWeaponPickup

var game: Node
var target: EmberPlayer
var weapon_id := "flame"
var weapon_name := "灼焰剑"
var tint := Color("#ff7048")
var texture_path := "res://tiles/long_sword_01.png"
var sprite: Sprite2D
var phase := 0.0
var collected := false

func setup(owner_game: Node, player: EmberPlayer, id: String) -> void:
	game = owner_game
	target = player
	weapon_id = id
	match id:
		"wind":
			weapon_name = "风卷剑"
			tint = Color("#7fe6b0")
			texture_path = "res://tiles/naginata_01.png"
		"thunder":
			weapon_name = "雷鸣剑"
			tint = Color("#7fc8ff")
			texture_path = "res://tiles/tanto_01.png"
		_:
			weapon_name = "灼焰剑"
			tint = Color("#ff7048")
			texture_path = "res://tiles/long_sword_01.png"

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	add_child(shape)
	sprite = Sprite2D.new()
	var texture = load(texture_path)
	if texture:
		sprite.texture = texture
	sprite.scale = Vector2(0.7, 0.7)
	sprite.modulate = tint
	sprite.z_index = 7
	add_child(sprite)
	body_entered.connect(_on_body_entered)
	z_index = 6
	queue_redraw()

func _physics_process(delta: float) -> void:
	if collected:
		return
	phase += delta
	if is_instance_valid(sprite):
		sprite.rotation += delta * 2.4
		sprite.position.y = sin(phase * 3.2) * 7.0
	if not is_instance_valid(game) or not is_instance_valid(target) or not target.alive:
		return
	var distance := target.global_position.distance_to(global_position)
	if distance < game.magnet_radius():
		global_position = global_position.move_toward(target.global_position, (game.magnet_radius() + (game.magnet_radius() - distance)) * delta)
	if distance < 32.0:
		_collect()
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if body is EmberPlayer:
		_collect()

func _collect() -> void:
	if collected or not is_instance_valid(target):
		return
	collected = true
	target.set_orbit_weapon(weapon_id)
	if is_instance_valid(game):
		game.spawn_burst(global_position, tint, 24)
		game.shake_camera(2.0)
		game.hud.show_toast("获得 " + weapon_name, tint)
	queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(phase * 4.0) * 0.1
	draw_circle(Vector2.ZERO, 30.0 * pulse, Color(tint, 0.12))
	draw_arc(Vector2.ZERO, 24.0 * pulse, 0, TAU, 32, Color(tint, 0.65), 2.0)
	draw_arc(Vector2.ZERO, 16.0 * pulse, phase, phase + PI * 1.4, 20, Color(tint, 0.9), 1.5)

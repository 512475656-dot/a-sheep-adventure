extends Node2D
class_name TreasureChest

var game: Node
var hp := 48.0
var max_hp := 48.0
var sprite: Sprite2D
var shake_time := 0.0
var phase := 0.0

func setup(owner_game: Node) -> void:
	game = owner_game

func _ready() -> void:
	sprite = Sprite2D.new()
	var texture = load("res://tiles/chest_closed_01.png")
	if texture:
		sprite.texture = texture
	sprite.scale = Vector2(0.95, 0.95)
	add_child(sprite)
	z_index = 4
	queue_redraw()

func _process(delta: float) -> void:
	phase += delta
	if shake_time > 0.0:
		shake_time = maxf(0.0, shake_time - delta)
		sprite.position = Vector2(randf_range(-3, 3), randf_range(-3, 3))
	else:
		sprite.position = Vector2.ZERO
	queue_redraw()

func take_spirit_hit(amount: float) -> void:
	hp -= amount
	shake_time = 0.16
	if game and is_instance_valid(game):
		game.spawn_burst(global_position, Color("#ffd478"), 8)
		game.shake_camera(1.0)
	if hp <= 0.0:
		if game and is_instance_valid(game):
			game.open_chest(global_position)
		queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(phase * 3.0) * 0.06
	draw_circle(Vector2.ZERO, 42.0 * pulse, Color(1.0, 0.78, 0.35, 0.08))
	draw_arc(Vector2.ZERO, 35.0 * pulse, 0, TAU, 28, Color(1.0, 0.78, 0.35, 0.35), 2.0)
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(-24, -46, 48, 6), Color("#172126"))
	draw_rect(Rect2(-24, -46, 48 * ratio, 6), Color("#ffd478"))

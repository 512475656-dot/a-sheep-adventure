extends Node2D

var game: Node
var kind := ""
var amount := 1
var icon: Texture2D
var tint := Color.WHITE
var life := 45.0
var delay := 0.28
var phase := 0.0
var sprite: Sprite2D
var label: Label

func setup(owner_game: Node, loot_kind: String, loot_amount: int, texture: Texture2D, color: Color) -> void:
	game = owner_game
	kind = loot_kind
	amount = loot_amount
	icon = texture
	tint = color

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = icon
	sprite.scale = Vector2(2.0, 2.0)
	sprite.modulate = tint
	sprite.z_index = 18
	add_child(sprite)
	label = Label.new()
	label.text = ("+%dG" % amount) if kind == "金币" else ("×%d" % amount)
	label.position = Vector2(-16, -34)
	label.size = Vector2(32, 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("#fff2c2"))
	label.add_theme_color_override("font_outline_color", Color("#1b0f08"))
	label.add_theme_constant_override("outline_size", 2)
	add_child(label)
	queue_redraw()

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if not visible:
		return
	phase += delta
	delay -= delta
	position.y += sin(phase * 4.0) * 6.0 * delta
	if delay > 0.0 or not is_instance_valid(game) or not is_instance_valid(game.player):
		return
	var target: Vector2 = game.player.global_position
	var dist := global_position.distance_to(target)
	var magnet: float = game.magnet_radius()
	if dist < 28.0:
		game.collect_loot(kind, amount)
		queue_free()
	elif dist < magnet:
		global_position = global_position.move_toward(target, delta * (460.0 + (magnet - dist) * 1.5))

func add_amount(extra: int) -> void:
	amount += maxi(1, extra)
	if is_instance_valid(label):
		label.text = ("+%dG" % amount) if kind == "金币" else ("×%d" % amount)

func _draw() -> void:
	draw_circle(Vector2.ZERO, 20.0, Color(tint, 0.10))
	draw_circle(Vector2.ZERO, 13.0, Color(tint, 0.16))

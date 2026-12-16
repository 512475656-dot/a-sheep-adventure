extends Area2D
class_name TalentOrb

const QUALITY_COLORS := {
	1: Color("#e6e6e6"),
	2: Color("#7fc8ff"),
	3: Color("#c08bff"),
	4: Color("#ffcf5a"),
}

var game: Node
var target: EmberPlayer
var sprite: Sprite2D
var icon_label: Label
var talent_id := ""
var quality := 1
var quality_color := Color.WHITE
var phase := 0.0
var collected := false
var life := 60.0
var pickup_delay := 1.0

func setup(owner_game: Node, player: EmberPlayer, id := "", orb_quality := 1) -> void:
	game = owner_game
	target = player
	talent_id = id
	quality = clampi(orb_quality, 1, 4)
	quality_color = QUALITY_COLORS.get(quality, Color.WHITE)

func _ready() -> void:
	collision_layer = 0
	collision_mask = 5
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 28.0
	shape.shape = circle
	add_child(shape)
	sprite = Sprite2D.new()
	var texture = load("res://tiles/crystal_01.png")
	if texture:
		sprite.texture = texture
	sprite.scale = Vector2(0.56, 0.56)
	sprite.modulate = quality_color
	sprite.z_index = 5
	add_child(sprite)
	icon_label = Label.new()
	icon_label.position = Vector2(-30, -32)
	icon_label.size = Vector2(60, 60)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_label.add_theme_font_size_override("font_size", 34)
	icon_label.add_theme_color_override("font_color", quality_color)
	icon_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.01, 0.95))
	icon_label.add_theme_constant_override("outline_size", 5)
	icon_label.z_index = 7
	icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph := "✦"
	if is_instance_valid(game) and game.has_method("talent_orb_icon"):
		glyph = str(game.talent_orb_icon(talent_id))
	icon_label.text = glyph
	add_child(icon_label)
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
	if is_instance_valid(icon_label):
		icon_label.position.y = -32.0 + sin(phase * 2.6) * 6.0
	if pickup_delay > 0.0:
		pickup_delay = maxf(0.0, pickup_delay - delta)
		queue_redraw()
		return
	if is_instance_valid(target) and target.alive:
		var distance := target.global_position.distance_to(global_position)
		var magnet_all := false
		if is_instance_valid(game):
			magnet_all = float(game.get("loot_magnet_timer")) > 0.0
		if distance < 340.0 or magnet_all:
			var pull_speed := 340.0 + (340.0 - distance)
			if magnet_all:
				pull_speed = maxf(900.0, distance * 2.2)
			global_position = global_position.move_toward(target.global_position, pull_speed * delta)
		if distance < 32.0:
			_collect()
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if collected or pickup_delay > 0.0:
		return
	if body is EmberPlayer:
		_collect()
	elif body is EmberEnemy and body.kind == "rival":
		collected = true
		body.grant_rival_talent()
		if is_instance_valid(game):
			game.spawn_burst(global_position, quality_color, 22)
		queue_free()

func _collect() -> void:
	if collected:
		return
	collected = true
	if is_instance_valid(game):
		if game.has_method("grant_talent_orb"):
			game.grant_talent_orb(talent_id, quality)
		else:
			game.grant_random_talent()
		game.spawn_burst(global_position, quality_color, 26)
	queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(phase * 3.4) * 0.12
	var beam_height := 58.0 + float(quality) * 20.0
	var beam_width := 5.0 + float(quality) * 2.2
	for i in 4:
		var alpha := (0.16 - float(i) * 0.025) * (0.75 + 0.25 * sin(phase * 4.0 + float(i)))
		draw_rect(Rect2(Vector2(-beam_width * 0.5, -beam_height + float(i) * 9.0), Vector2(beam_width, beam_height)), Color(quality_color.r, quality_color.g, quality_color.b, alpha))
	draw_circle(Vector2.ZERO, (23.0 + float(quality) * 2.0) * pulse, Color(quality_color.r, quality_color.g, quality_color.b, 0.13))
	draw_arc(Vector2.ZERO, 19.0 * pulse, 0, TAU, 28, Color(quality_color.r, quality_color.g, quality_color.b, 0.78), 2.0)
	draw_arc(Vector2.ZERO, 13.0 * pulse, phase, phase + PI * 1.3, 20, Color(1.0, 0.98, 0.86, 0.8), 1.5)
	for i in quality + 2:
		var a := phase * 1.8 + TAU * float(i) / float(quality + 2)
		var p := Vector2.RIGHT.rotated(a) * (25.0 + float(quality) * 2.5)
		draw_circle(p, 1.5 + float(quality) * 0.6, Color(quality_color.r, quality_color.g, quality_color.b, 0.55))

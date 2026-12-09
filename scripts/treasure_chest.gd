extends Node2D
class_name TreasureChest

var game: Node
var hp := 48.0
var max_hp := 48.0
var sprite: Sprite2D
var flash_sprite: Sprite2D
var base_scale := Vector2(0.95, 0.95)
var hit_flash := 0.0
var phase := 0.0
var opened := false

func setup(owner_game: Node) -> void:
	game = owner_game

func _ready() -> void:
	sprite = Sprite2D.new()
	var texture = load("res://tiles/chest_closed_01.png")
	if texture:
		sprite.texture = texture
	sprite.scale = Vector2(0.95, 0.95)
	add_child(sprite)
	flash_sprite = Sprite2D.new()
	flash_sprite.texture = texture
	flash_sprite.scale = sprite.scale
	flash_sprite.visible = false
	flash_sprite.z_index = 1
	var flash_shader := Shader.new()
	flash_shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 tex = texture(TEXTURE, UV);\n\tCOLOR = vec4(1.0, 1.0, 1.0, tex.a);\n}\n"
	var flash_material := ShaderMaterial.new()
	flash_material.shader = flash_shader
	flash_sprite.material = flash_material
	add_child(flash_sprite)
	z_index = 4
	queue_redraw()

func _process(delta: float) -> void:
	phase += delta
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var strength := clampf(hit_flash / 0.16, 0.0, 1.0)
		sprite.position = Vector2(randf_range(-3.2, 3.2), randf_range(-3.2, 3.2))
		sprite.scale = base_scale * (1.0 + 0.12 * strength)
		if is_instance_valid(flash_sprite):
			flash_sprite.visible = true
			flash_sprite.position = sprite.position
			flash_sprite.scale = sprite.scale
			flash_sprite.modulate.a = strength
	else:
		sprite.position = Vector2.ZERO
		sprite.scale = base_scale
		if is_instance_valid(flash_sprite):
			flash_sprite.visible = false
	queue_redraw()

func take_spirit_hit(amount: float) -> void:
	if opened:
		return
	hp -= amount
	hit_flash = 0.16
	if game and is_instance_valid(game):
		game.play_chest_hit(global_position)
		game.spawn_damage_number(global_position + Vector2(0, -18), amount, true)
		game.spawn_burst(global_position, Color("#ffd478"), 8)
		game.shake_camera(1.0)
	if hp <= 0.0:
		opened = true
		if game and is_instance_valid(game):
			game.open_chest(global_position)
		queue_free()

func _draw() -> void:
	var pulse := 1.0 + sin(phase * 3.0) * 0.06
	draw_circle(Vector2.ZERO, 42.0 * pulse, Color(1.0, 0.78, 0.35, 0.08))
	draw_arc(Vector2.ZERO, 35.0 * pulse, 0, TAU, 28, Color(1.0, 0.78, 0.35, 0.35), 2.0)

extends Area2D
class_name EmberProjectile

var game: Node
var direction := Vector2.RIGHT
var speed := 600.0
var damage := 10.0
var friendly := true
var remaining_pierce := 0
var burn := false
var lifetime := 3.0
var hit_ids: Dictionary = {}
var color := Color("#f0bd63")
var max_hp := 10.0
var hp := 10.0
var source_level := 1
var hit_cooldowns: Dictionary = {}
var flash_time := 0.0
var trail: Line2D
var trail_tick := 0

func setup(owner_game: Node, dir: Vector2, amount: float, projectile_speed: float, is_friendly: bool, pierce := 0, ignite := false) -> void:
	game=owner_game; direction=dir.normalized(); damage=amount; speed=projectile_speed; friendly=is_friendly; remaining_pierce=pierce; burn=ignite
	lifetime = 2.4 if friendly else 3.0
	color = Color("#f0bd63") if friendly else Color("#ff5948")

func set_durability(level_value: int) -> void:
	source_level = maxi(1, level_value)
	max_hp = 10.0 * (1.0 + (source_level - 1) * 0.12)
	hp = max_hp

func take_hit(amount: float, source_id: int) -> bool:
	if hp <= 0.0:
		return false
	var now := Time.get_ticks_msec()
	if now < int(hit_cooldowns.get(source_id, 0)):
		return false
	hit_cooldowns[source_id] = now + 180
	hp -= amount
	flash_time = 0.08
	if hp <= 0.0:
		if is_instance_valid(game):
			game.spawn_burst(global_position, color, 7)
			if not friendly and game.has_method("play_bullet_break"):
				game.play_bullet_break(global_position)
		queue_free()
	return true

func _ready() -> void:
	collision_layer = 4 if friendly else 8
	collision_mask = 2 if friendly else 1
	monitoring = true
	var shape:=CollisionShape2D.new();var circle:=CircleShape2D.new();circle.radius=5 if friendly else 7;shape.shape=circle;add_child(shape)
	body_entered.connect(_on_body_entered); queue_redraw()
	var parent := get_parent()
	if friendly and parent and parent.get_child_count() < 120:
		_build_trail()

func _build_trail() -> void:
	trail = Line2D.new()
	trail.width = 10.0 if friendly else 6.0
	trail.default_color = Color(color, 0.75)
	trail.z_index = -1
	trail.top_level = true
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	get_parent().add_child(trail)
	trail.add_point(global_position)
	tree_exiting.connect(_release_trail)

func _release_trail() -> void:
	if is_instance_valid(trail):
		trail.queue_free()
		trail = null

func _physics_process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if is_instance_valid(cam):
		var view_size := get_viewport_rect().size
		var view_rect := Rect2(cam.get_screen_center_position() - view_size * 0.5, view_size).grow(260.0)
		if not view_rect.has_point(global_position):
			queue_free()
			return
	position += direction * speed * delta; lifetime -= delta
	var was_flashing := flash_time > 0.0
	flash_time = maxf(0.0, flash_time - delta)
	if was_flashing and flash_time <= 0.0:
		queue_redraw()
	if is_instance_valid(trail):
		trail_tick += 1
		if trail_tick % 2 == 0:
			trail.add_point(global_position)
			while trail.get_point_count() > 8:
				trail.remove_point(0)
	if flash_time > 0.0:
		queue_redraw()
	if friendly and is_instance_valid(game) and game.chests.get_child_count() > 0:
		for chest_node in game.chests.get_children():
			if not is_instance_valid(chest_node) or not chest_node is TreasureChest:
				continue
			if chest_node.global_position.distance_to(global_position) < 34.0:
				chest_node.take_spirit_hit(damage)
				game.spawn_burst(global_position, color, 6)
				queue_free()
				return
	if lifetime <= 0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body) or hit_ids.has(body.get_instance_id()): return
	hit_ids[body.get_instance_id()] = true
	if friendly and body is EmberEnemy:
		body.take_damage(damage, burn)
		if game.player.lifesteal > 0: game.player.heal(damage * game.player.lifesteal)
		if remaining_pierce > 0: remaining_pierce -= 1
		else: queue_free()
	elif not friendly and body is EmberPlayer:
		body.take_damage(damage, global_position); queue_free()

func _draw() -> void:
	if friendly:
		draw_circle(Vector2.ZERO, 15.0, Color(color, 0.10))
		draw_circle(Vector2.ZERO, 7.0, Color(color, 0.24))
		draw_line(-direction * 17.0, direction * 10.0, Color(color, 0.92), 4.0)
		draw_circle(direction * 10.0, 5.0, Color(color, 1.0))
		draw_circle(direction * 10.0, 2.5, Color.WHITE)
	else:
		var back := -direction
		var side := direction.orthogonal()
		draw_colored_polygon(PackedVector2Array([
			back * 5.0 + side * 4.0,
			back * 30.0,
			back * 5.0 - side * 4.0,
		]), Color(0.95, 0.16, 0.05, 0.30))
		draw_line(back * 4.0, back * 22.0, Color(1.0, 0.24, 0.08, 0.40), 4.0)
		draw_line(back * 3.0, back * 14.0, Color(1.0, 0.58, 0.16, 0.55), 2.0)
		draw_circle(Vector2.ZERO, 15.0, Color(0.95, 0.12, 0.04, 0.12))
		draw_circle(Vector2.ZERO, 9.5, Color(0.72, 0.04, 0.02, 0.92))
		draw_circle(Vector2.ZERO, 6.8, Color(1.0, 0.22, 0.03, 0.98))
		draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.62, 0.12, 1.0))
		draw_circle(Vector2.ZERO, 2.0, Color(1.0, 0.96, 0.78, 1.0))
		draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 20, Color(1.0, 0.62, 0.18, 0.55), 1.5)
		draw_circle(direction * 8.0, 2.2, Color(1.0, 0.82, 0.35, 0.9))
		draw_circle(-side * 7.0 + back * 6.0, 1.4, Color(1.0, 0.30, 0.08, 0.8))
	if flash_time > 0.0:
		draw_circle(Vector2.ZERO, 8.0, Color(1.0, 1.0, 1.0, clampf(flash_time / 0.08, 0.0, 1.0)))

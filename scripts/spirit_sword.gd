extends Node2D
class_name SpiritSword

var game: Node
var target: Node2D
var damage := 24.0
var speed := 520.0
var direction := Vector2.RIGHT
var life := 2.4
var phase := 0.0
var retarget_timer := 0.0
var sprite: Sprite2D
var trail: Array[Vector2] = []
var tint := Color("#9fe8ff")
var hostile := false
var size_scale := 1.0
var ignore_enemy: EmberEnemy
var bounce_depth := 0

func setup(owner_game: Node, initial_direction: Vector2, amount: float, color: Color, is_hostile := false, visual_size := 1.0) -> void:
	game = owner_game
	direction = initial_direction.normalized()
	damage = amount
	tint = color
	hostile = is_hostile
	size_scale = visual_size

func _ready() -> void:
	sprite = Sprite2D.new()
	var texture = load("res://tiles/short_sword_01.png")
	if texture:
		sprite.texture = texture
	sprite.scale = Vector2(0.6, 0.6) * size_scale
	sprite.modulate = tint
	sprite.z_index = 6
	add_child(sprite)
	queue_redraw()

func _physics_process(delta: float) -> void:
	phase += delta
	life -= delta
	retarget_timer -= delta
	if retarget_timer <= 0.0:
		retarget_timer = 0.25
		if is_instance_valid(game):
			if hostile:
				target = game.player
			else:
				target = game.nearest_sword_target(global_position)
	if is_instance_valid(target):
		var desired := (target.global_position - global_position).normalized()
		var chasing_chest := target is TreasureChest
		var homing := 8.0 if chasing_chest else 4.5
		direction = direction.lerp(desired, clampf(delta * homing, 0.0, 1.0)).normalized()
		if not chasing_chest:
			direction = direction.rotated(sin(phase * 9.0) * delta * 2.6).normalized()
	var wave := 0.0 if (is_instance_valid(target) and target is TreasureChest) else sin(phase * 8.0) * 190.0
	var perpendicular := direction.orthogonal()
	global_position += (direction * speed + perpendicular * wave) * delta
	rotation = direction.angle() + PI * 0.25
	trail.append(global_position)
	if trail.size() > 16:
		trail.pop_front()
	if hostile:
		_check_player_hit()
	else:
		_check_enemy_hit()
		_check_chest_hit()
		_check_projectile_hit()
	if life <= 0.0:
		queue_free()
	queue_redraw()

func _check_player_hit() -> void:
	if not is_instance_valid(target) or not target is EmberPlayer:
		return
	var player := target as EmberPlayer
	if player.alive and player.global_position.distance_to(global_position) < 28.0:
		var vulnerable := player.invulnerable <= 0.0
		player.take_damage(damage, global_position)
		if vulnerable:
			game.on_rival_sword_hit_player()
		queue_free()

func _check_enemy_hit() -> void:
	for enemy_node in game.enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy == ignore_enemy or enemy.hp <= 0.0:
			continue
		var radius: float = (46.0 if enemy.boss else 30.0) * size_scale
		if enemy.global_position.distance_to(global_position) < radius:
			enemy.take_damage(damage, false)
			game.on_spirit_sword_hit(enemy, damage, bounce_depth)
			if game.player.blade_knockback > 0.0:
				var push_dir: Vector2 = (enemy.global_position - game.player.global_position).normalized()
				enemy.apply_knockback(push_dir * game.player.blade_knockback * (0.35 if enemy.boss else 1.0))
			game.spawn_burst(global_position, tint, 12)
			game.shake_camera(1.2)
			queue_free()
			return

func _check_projectile_hit() -> void:
	for proj_node in game.projectiles.get_children():
		if not is_instance_valid(proj_node) or not proj_node is EmberProjectile:
			continue
		var proj := proj_node as EmberProjectile
		if proj.friendly:
			continue
		if proj.global_position.distance_to(global_position) < 26.0 * size_scale:
			proj.take_hit(damage, get_instance_id())
			game.spawn_burst(proj.global_position, tint, 3)
			game.shake_camera(0.5)

func _check_chest_hit() -> void:
	for chest_node in game.chests.get_children():
		if not is_instance_valid(chest_node) or not chest_node is TreasureChest:
			continue
		if chest_node.global_position.distance_to(global_position) < 60.0 * size_scale:
			chest_node.take_spirit_hit(damage)
			queue_free()
			return

func _draw() -> void:
	if trail.size() > 1:
		var points: Array[Vector2] = []
		for point in trail:
			points.append(to_local(point))
		for i in range(1, points.size()):
			var strength := float(i) / float(points.size())
			var width := 1.2 + strength * 3.2
			draw_line(points[i - 1], points[i], Color(tint, strength * 0.42), width)
			draw_line(points[i - 1], points[i], Color(1.0, 1.0, 1.0, strength * 0.18), width * 0.4)
	draw_circle(Vector2.ZERO, 13.0, Color(tint, 0.10))
	draw_arc(Vector2.ZERO, 8.0, 0, TAU, 16, Color(tint, 0.45), 1.5)

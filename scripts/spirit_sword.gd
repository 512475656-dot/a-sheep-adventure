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
var origin_pos := Vector2.ZERO
var max_range := 800.0
var weapon_texture: Texture2D
var weapon_rotation_offset := PI * 0.25
var preferred_target: Node2D
var fixed_target: Node2D
var hostile_owner_id := 0
var route_timer := 0.0
var route_points := PackedVector2Array()
var route_index := 0

func setup(owner_game: Node, initial_direction: Vector2, amount: float, color: Color, is_hostile := false, visual_size := 1.0, range_limit := 800.0, texture: Texture2D = null, rotation_offset := PI * 0.25) -> void:
	game = owner_game
	direction = initial_direction.normalized()
	damage = amount
	tint = color
	hostile = is_hostile
	size_scale = visual_size
	max_range = range_limit
	weapon_texture = texture
	weapon_rotation_offset = rotation_offset

func _ready() -> void:
	origin_pos = global_position
	sprite = Sprite2D.new()
	var texture = weapon_texture
	if not texture:
		texture = load("res://tiles/short_sword_01.png")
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
				var fixed_valid := is_instance_valid(fixed_target)
				if fixed_valid and fixed_target is EmberEnemy:
					fixed_valid = (fixed_target as EmberEnemy).hp > 0.0
				elif fixed_valid and fixed_target is EmberPlayer:
					fixed_valid = (fixed_target as EmberPlayer).alive
				if fixed_valid:
					target = fixed_target
				elif hostile_owner_id != 0:
					target = game.nearest_hostile_sword_target(global_position, hostile_owner_id, max_range)
				else:
					target = game.player
				if not is_instance_valid(target):
					target = game.player
			else:
				if is_instance_valid(preferred_target):
					var preferred_alive := not (preferred_target is EmberEnemy) or (preferred_target as EmberEnemy).hp > 0.0
					if preferred_alive and preferred_target.global_position.distance_to(global_position) <= max_range:
						target = preferred_target
					else:
						preferred_target = null
				if not is_instance_valid(preferred_target):
					target = game.nearest_sword_target(global_position, max_range)
	if is_instance_valid(target):
		var desired := (target.global_position - global_position).normalized()
		if is_instance_valid(game) and game.dungeon_mode and is_instance_valid(game.dungeon_mask):
			route_timer -= delta
			if route_timer <= 0.0:
				route_timer = 0.18
				route_points = game.dungeon_mask.find_route(global_position, target.global_position)
				route_index = 0
			while route_index < route_points.size() and global_position.distance_to(route_points[route_index]) < 30.0:
				route_index += 1
			if route_index < route_points.size():
				desired = (route_points[route_index] - global_position).normalized()
		var chasing_chest := target is TreasureChest
		var homing := 8.0 if chasing_chest else 4.5
		direction = direction.lerp(desired, clampf(delta * homing, 0.0, 1.0)).normalized()
		if not chasing_chest:
			direction = direction.rotated(sin(phase * 9.0) * delta * 2.6).normalized()
	else:
		route_points = PackedVector2Array()
		route_index = 0
	var wave := 0.0 if (is_instance_valid(target) and target is TreasureChest) else sin(phase * 8.0) * 190.0
	var perpendicular := direction.orthogonal()
	global_position += (direction * speed + perpendicular * wave) * delta
	if global_position.distance_to(origin_pos) > max_range:
		queue_free()
		return
	if is_instance_valid(game) and game.dungeon_mode and is_instance_valid(game.dungeon_mask):
		if game.dungeon_mask.is_blocked_at(global_position, 6.0):
			global_position = game.dungeon_mask.constrain_position(global_position, 6.0)
			# Hit a wall: turn around toward the most open direction instead of
			# grinding the wall. Prefer reversing the current travel direction.
			var best_dir := -direction
			var best_score := -INF
			for k in 12:
				var probe_dir := Vector2.RIGHT.rotated(TAU * float(k) / 12.0)
				var free_len := 0.0
				for step_index in range(1, 5):
					var probe_pos := global_position + probe_dir * (30.0 * float(step_index))
					if game.dungeon_mask.is_blocked_at(probe_pos, 6.0):
						break
					free_len += 30.0
				if free_len <= 0.0:
					continue
				var score := free_len + probe_dir.dot(-direction) * 40.0
				if score > best_score:
					best_score = score
					best_dir = probe_dir
			direction = best_dir.normalized()
			route_points = PackedVector2Array()
			route_index = 0
			route_timer = 0.05
	rotation = direction.angle() + weapon_rotation_offset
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
	if not is_instance_valid(target):
		return
	if target is EmberEnemy:
		var rival := target as EmberEnemy
		if rival.kind == "rival" and rival.hp > 0.0 and rival.global_position.distance_to(global_position) < 30.0:
			rival.take_damage(damage, false)
			game.spawn_burst(global_position, tint, 10)
			queue_free()
		return
	if not target is EmberPlayer:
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
		if enemy.kind == "rival" or enemy.boss:
			for blade_index in range(enemy.rival_blades.size() - 1, -1, -1):
				var orbit_blade: Sprite2D = enemy.rival_blades[blade_index]
				if not is_instance_valid(orbit_blade):
					continue
				var blade_pos := enemy.global_position + orbit_blade.position
				if blade_pos.distance_to(global_position) < 24.0 * size_scale:
					enemy.damage_rival_blade(blade_index, damage)
					enemy.remove_rival_blade_at(blade_index)
					game.spawn_weapon_pickup_at(blade_pos, 0.4)
					game.spawn_burst(blade_pos, tint, 10)
					queue_free()
					return
		var radius: float = (46.0 if enemy.boss else 30.0) * size_scale
		if enemy.global_position.distance_to(global_position) < radius:
			var player: EmberPlayer = game.player
			if is_instance_valid(player) and player.weapon_poison:
				enemy.apply_poison(maxf(3.0, damage * 0.14), player.weapon_poison_duration)
			var hit_damage := damage
			if is_instance_valid(player) and player.weapon_fire:
				if enemy.fire_mark_time > 0.0:
					hit_damage *= 1.0 + player.fire_mark_damage_bonus
				enemy.apply_fire_mark()
			if is_instance_valid(player) and player.rune_mark_enabled and enemy.rune_mark_time > 0.0:
				hit_damage *= 1.0 + player.rune_mark_damage_bonus
			enemy.mark_attacker(player)
			enemy.take_damage(hit_damage, false)
			game.on_spirit_sword_hit(enemy, hit_damage, bounce_depth)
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

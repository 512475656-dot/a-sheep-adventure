extends CharacterBody2D
class_name EmberEnemy

signal defeated(enemy: EmberEnemy, xp_value: int)

var game: Node
var target: EmberPlayer
var kind := "chaser"
var enemy_level := 1
var max_hp := 40.0
var hp := 40.0
var speed := 105.0
var damage := 10.0
var xp_value := 8
var attack_cd := 0.0
var ranged_cd := 1.2
var touch_cd := 0.0
var home_position := Vector2.ZERO
var home_set := false
var patrol_target := Vector2.ZERO
var patrol_timer := 0.0
var aggro_memory := 0.0
var aggro_cooldown := 0.0
var aggro_active := false
var marked_time := 0.0
const AGGRO_TIME := 15.0
const AGGRO_COOLDOWN := 6.0
var burn_time := 0.0
var burn_tick := 0.0
var poison_time := 0.0
var poison_tick := 0.0
var poison_damage := 0.0
var elite := false
var boss := false
var boss_tier := 1
var boss_scale := 1.0
var boss_dash_cd := 3.0
var boss_dash_time := 0.0
var boss_windup := 0.0
var boss_dash_dir := Vector2.ZERO
var boss_dash_hit_ids: Dictionary = {}
var phase := 0.0
var sprite: Sprite2D
var flash_sprite: Sprite2D
var rival_blades: Array[Sprite2D] = []
var rival_blade_strengths: Array[float] = []
var rival_blade_count := 2
var rival_blade_cap := 63
var rival_rings := 1
var rival_volley := 1
var rival_tracking_unlocked := false
var rival_interval := 2.6
var rival_orbit_angle := 0.0
var rival_blade_cd := 0.0
var rival_recoil_cd := 0.0
var rival_combat_target: Node2D
var rival_avoid_target: Node2D
var rival_retarget := 0.0
var rival_talents: Array[String] = []
var rival_blade_scale := 1.0
var rival_blade_size_stacks := 0
const RIVAL_BLADE_BASE_SCALE := 0.605
var rival_orbit_bonus := 0.0
var rival_range_stacks := 0
var rival_range_mult := 1.0
var rival_damage_mult := 1.0
var rival_blade_strength_mult := 1.0
var rival_crit_chance := 0.0
var rival_spin_mult := 1.0
var rival_flee_timer := 0.0
var rival_flee_from: Node2D
var rival_recent_hits := 0
var rival_hit_decay := 0.0
var hit_flash := 0.0
var stun_time := 0.0
var base_scale := Vector2.ONE
var sprite_candidates := {"chaser":"tile_0097.png", "shooter":"tile_0100.png", "tank":"tile_0098.png", "boss":"tile_0102.png"}

func setup(owner_game: Node, player: EmberPlayer, enemy_kind: String, difficulty: float, is_elite := false, is_boss := false, damage_scale := 1.0, tier := 1) -> void:
	game = owner_game; target = player; kind = enemy_kind; elite = is_elite; boss = is_boss
	if boss:
		boss_tier = tier
		boss_scale = 1.0 + minf(0.7, float(tier - 1) * 0.12)
	match kind:
		"chaser": max_hp = 36; speed = 118; damage = 9; xp_value = 7
		"shooter": max_hp = 48; speed = 74; damage = 8; xp_value = 10
		"tank": max_hp = 105; speed = 62; damage = 16; xp_value = 16
		"rival": max_hp = 140; speed = 96; damage = 11; xp_value = 28
		"boss": max_hp = 1150; speed = 56; damage = 18; xp_value = 120; boss = true
	if kind == "rival":
		var power := clampf(difficulty, 1.0, 8.0)
		rival_blade_count = clampi(2 + int((power - 1.0) * 3.0), 2, 18)
		rival_rings = 1
		rival_volley = 1
		rival_interval = maxf(0.9, 2.6 - (power - 1.0) * 0.35)
		xp_value = 70
	if elite:
		max_hp *= 2.2; damage *= 1.35; speed *= 1.08; xp_value *= 3
	var player_level := 1
	if is_instance_valid(game):
		var level_value = game.get("level")
		if level_value != null:
			player_level = int(level_value)
	enemy_level = maxi(1, player_level + int(maxf(0.0, difficulty - 1.0) * 2.0))
	max_hp *= difficulty * (1.0 + (enemy_level - 1) * 0.04)
	damage *= damage_scale * (1.0 + (enemy_level - 1) * 0.02)
	if boss:
		max_hp = 620.0 * pow(difficulty, 0.7) * (1.0 + (enemy_level - 1) * 0.04)
		damage = minf(damage, 30.0)
	if kind == "rival":
		max_hp *= 2.0
		damage *= 2.0
		_apply_rival_talents()
	xp_value = int(xp_value * (1.0 + (enemy_level - 1) * 0.08))
	hp = max_hp

func _apply_rival_talents() -> void:
	var bosses := 0
	if is_instance_valid(game):
		var boss_value = game.get("bosses_killed")
		if boss_value != null:
			bosses = int(boss_value)
	var count := clampi(1 + int(enemy_level / 8) + int(bosses / 2), 1, 16)
	for i in count:
		grant_rival_talent()

func grant_rival_talent() -> void:
	if rival_talents.size() >= 16:
		return
	var pool := ["刃锋淬火", "精钢剑胚", "致命锋刃", "疾旋核心", "心炉外壳", "疾风之靴", "余烬弹芯", "巨剑术", "外环共鸣", "环域扩张", "追踪御剑"]
	if rival_blade_size_stacks >= 10:
		pool.erase("巨剑术")
	if rival_rings >= 2:
		pool.erase("外环共鸣")
	if rival_range_stacks >= 5:
		pool.erase("环域扩张")
	if rival_tracking_unlocked:
		pool.erase("追踪御剑")
		if rival_volley < 10:
			pool.append("追踪剑阵")
	var picked: String = pool[randi_range(0, pool.size() - 1)]
	rival_talents.append(picked)
	match picked:
		"刃锋淬火":
			rival_damage_mult *= 1.25
		"精钢剑胚":
			rival_blade_strength_mult *= 1.35
			var new_max := 30.0
			if is_instance_valid(game) and is_instance_valid(game.player):
				new_max = game.player.blade_strength_max
			new_max *= rival_blade_strength_mult
			for i in rival_blade_strengths.size():
				rival_blade_strengths[i] = new_max
		"致命锋刃":
			rival_crit_chance = minf(0.6, rival_crit_chance + 0.10)
		"疾旋核心":
			rival_spin_mult *= 1.25
		"心炉外壳":
			max_hp += 25.0
			hp += 25.0
		"疾风之靴":
			speed += 35.0
		"余烬弹芯":
			rival_damage_mult *= 1.28
		"护体圆盘":
			add_rival_blade()
		"巨剑术":
			if rival_blade_size_stacks < 10:
				rival_blade_size_stacks += 1
				rival_blade_scale *= 1.2
				for blade in rival_blades:
					if is_instance_valid(blade):
						blade.scale = Vector2(RIVAL_BLADE_BASE_SCALE, RIVAL_BLADE_BASE_SCALE) * rival_visual_scale()
		"外环共鸣":
			rival_rings = mini(2, rival_rings + 1)
		"环域扩张":
			if rival_range_stacks < 5:
				rival_range_stacks += 1
				rival_range_mult = 1.0 + rival_range_stacks * 0.05
		"追踪御剑":
			rival_tracking_unlocked = true
			rival_volley = maxi(1, rival_volley)
		"追踪剑阵":
			rival_volley = mini(10, rival_volley * 2)

func _ready() -> void:
	collision_layer = 4; collision_mask = 4
	var shape := CollisionShape2D.new(); var circle := CircleShape2D.new(); circle.radius = 34.0 * boss_scale if boss else (16 if kind == "tank" else 12); shape.shape = circle; add_child(shape)
	sprite = Sprite2D.new()
	var level_sets := [
		{"chaser":"tile_0120.png", "shooter":"tile_0108.png", "tank":"tile_0122.png", "boss":"tile_0123.png", "rival":"tile_0088.png"},
		{"chaser":"tile_0121.png", "shooter":"tile_0124.png", "tank":"tile_0122.png", "boss":"tile_0108.png", "rival":"tile_0098.png"},
		{"chaser":"tile_0110.png", "shooter":"tile_0111.png", "tank":"tile_0122.png", "boss":"tile_0110.png", "rival":"tile_0099.png"}
	]
	var set_index: int = clampi(game.level_id, 0, level_sets.size() - 1)
	var file: String = level_sets[set_index].get(kind, "tile_0120.png")
	var tex = load("res://assets/kenney_tiny_dungeon/Tiles/" + file)
	if tex:
		sprite.texture = tex
		sprite.scale = Vector2(4.2, 4.2) * boss_scale if boss else Vector2(2.4, 2.4)
	base_scale = sprite.scale
	flash_sprite = Sprite2D.new()
	flash_sprite.texture = tex
	flash_sprite.scale = base_scale
	flash_sprite.visible = false
	flash_sprite.z_index = 1
	var flash_shader := Shader.new()
	flash_shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 tex = texture(TEXTURE, UV);\n\tCOLOR = vec4(1.0, 1.0, 1.0, tex.a);\n}\n"
	var flash_material := ShaderMaterial.new()
	flash_material.shader = flash_shader
	flash_sprite.material = flash_material
	add_child(sprite)
	add_child(flash_sprite)
	if kind == "rival" or boss:
		for i in rival_blade_count:
			_create_rival_blade_sprite()
	queue_redraw()

func update_hit_feedback(delta: float) -> void:
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		var strength := clampf(hit_flash / 0.16, 0.0, 1.0)
		var jitter := 6.0 if boss else 3.2
		if sprite:
			sprite.position = Vector2(randf_range(-jitter, jitter), randf_range(-jitter, jitter))
			sprite.scale = base_scale * (1.0 + 0.12 * strength)
		if flash_sprite:
			flash_sprite.visible = true
			flash_sprite.position = sprite.position
			flash_sprite.scale = sprite.scale
			flash_sprite.modulate.a = strength
	else:
		if sprite:
			sprite.position = Vector2.ZERO
			sprite.scale = base_scale
		if flash_sprite:
			flash_sprite.visible = false

func _refresh_aggro() -> void:
	if boss or kind == "rival":
		return
	aggro_active = true
	aggro_memory = AGGRO_TIME
	aggro_cooldown = 0.0

func _collision_radius() -> float:
	if boss:
		return 34.0 * boss_scale
	return 16.0 if kind == "tank" else 12.0

func _move_dungeon_safe() -> void:
	move_and_slide()
	if is_instance_valid(game) and game.dungeon_mode and is_instance_valid(game.dungeon_mask):
		global_position = game.dungeon_mask.constrain_position(global_position, _collision_radius())

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.alive: return
	update_hit_feedback(delta)
	marked_time = maxf(0.0, marked_time - delta)
	phase += delta; attack_cd=maxf(0,attack_cd-delta); ranged_cd=maxf(0,ranged_cd-delta); touch_cd=maxf(0,touch_cd-delta)
	var far_limit := 1600.0
	if kind == "rival":
		far_limit = 2200.0
	if boss:
		far_limit = 2400.0
	if global_position.distance_squared_to(target.global_position) > far_limit * far_limit:
		velocity = Vector2.ZERO
		return
	rival_flee_timer = maxf(0.0, rival_flee_timer - delta)
	rival_hit_decay = maxf(0.0, rival_hit_decay - delta)
	if rival_hit_decay <= 0.0:
		rival_recent_hits = 0
	if burn_time > 0:
		burn_time -= delta; burn_tick -= delta
		if burn_tick <= 0:
			burn_tick = 0.5
			take_damage(4.0, false, false, true, false)
	if poison_time > 0.0:
		poison_time -= delta
		poison_tick -= delta
		if poison_tick <= 0.0:
			poison_tick = 0.5
			take_damage(poison_damage, false, false, false, false)
	if stun_time > 0.0:
		stun_time = maxf(0.0, stun_time - delta)
		velocity = Vector2.ZERO
		_move_dungeon_safe()
		queue_redraw()
		return
	var to_target := target.global_position - global_position; var dist := to_target.length(); var dir := to_target.normalized()
	if not home_set:
		home_position = global_position
		patrol_target = home_position
		patrol_timer = randf_range(0.8, 2.0)
		home_set = true
	var aggro_range := 520.0
	var leash_range := 1600.0
	if boss:
		aggro_range = 900.0
		leash_range = 1250.0
	elif kind == "rival":
		aggro_range = 700.0
		leash_range = 1000.0
	var home_distance := global_position.distance_to(home_position)
	var persistent_aggro := boss or kind == "rival"
	if not persistent_aggro:
		aggro_cooldown = maxf(0.0, aggro_cooldown - delta)
		if aggro_active:
			aggro_memory -= delta
			if aggro_memory <= 0.0:
				aggro_active = false
				aggro_cooldown = AGGRO_COOLDOWN
		if not aggro_active and aggro_cooldown <= 0.0 and dist <= aggro_range and home_distance <= leash_range:
			aggro_active = true
			aggro_memory = AGGRO_TIME
	var must_disengage := false
	if persistent_aggro:
		must_disengage = dist > aggro_range or home_distance > leash_range
	else:
		must_disengage = not aggro_active or home_distance > leash_range
	if must_disengage:
		if home_distance > leash_range or (not persistent_aggro and not aggro_active and home_distance > 70.0):
			if not persistent_aggro:
				aggro_active = false
			var home_dir := (home_position - global_position).normalized()
			velocity = home_dir * speed * 0.7
			_move_dungeon_safe()
			if sprite: sprite.flip_h = home_dir.x < 0
			return
		if kind != "rival" and not boss:
			patrol_timer -= delta
			if patrol_timer <= 0.0 or global_position.distance_to(patrol_target) < 14.0:
				patrol_timer = randf_range(1.6, 3.4)
				var angle := randf() * TAU
				patrol_target = home_position + Vector2.RIGHT.rotated(angle) * randf_range(45.0, 145.0)
			var patrol_dir := (patrol_target - global_position).normalized()
			velocity = patrol_dir * speed * 0.35
			_move_dungeon_safe()
			if sprite: sprite.flip_h = patrol_dir.x < 0
			return
		var home_dir := (home_position - global_position).normalized()
		velocity = home_dir * speed * 0.7 if home_distance > 24.0 else Vector2.ZERO
		_move_dungeon_safe()
		if sprite: sprite.flip_h = home_dir.x < 0
		return
	match kind:
		"chaser": velocity = dir * speed
		"tank": velocity = dir * speed
		"shooter":
			velocity = (dir if dist > 330 else -dir if dist < 210 else dir.orthogonal() * sin(phase * 2.0)) * speed
			if ranged_cd <= 0 and dist < 540:
				ranged_cd = 1.65
				_refresh_aggro()
				game.spawn_enemy_projectile(global_position, dir, damage, 260.0, enemy_level)
		"rival":
			rival_retarget -= delta
			if rival_retarget <= 0.0:
				rival_retarget = 0.45
				rival_combat_target = null
				rival_avoid_target = null
				var player_distance := global_position.distance_to(target.global_position)
				if target.alive and player_distance <= 560.0:
					rival_combat_target = target
				else:
					var best_rival: EmberEnemy = null
					var best_distance := 700.0 * 700.0
					for enemy_node in game.enemies.get_children():
						if enemy_node == self or not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
							continue
						var other := enemy_node as EmberEnemy
						if other.kind != "rival" or other.hp <= 0.0:
							continue
						var other_distance: float = global_position.distance_squared_to(other.global_position)
						if other_distance < best_distance:
							best_distance = other_distance
							best_rival = other
					if best_rival:
						if combat_power() >= best_rival.combat_power():
							rival_combat_target = best_rival
						else:
							rival_avoid_target = best_rival
						if is_instance_valid(rival_avoid_target):
							rival_combat_target = null
					else:
						var best_monster: EmberEnemy = null
						var monster_distance := 600.0 * 600.0
						for enemy_node in game.enemies.get_children():
							if enemy_node == self or not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
								continue
							var other := enemy_node as EmberEnemy
							if other.boss or other.kind == "rival" or other.hp <= 0.0:
								continue
							var other_distance: float = global_position.distance_squared_to(other.global_position)
							if other_distance < monster_distance:
								monster_distance = other_distance
								best_monster = other
						rival_combat_target = best_monster
				if rival_flee_timer > 0.0 and is_instance_valid(rival_flee_from):
					rival_avoid_target = rival_flee_from
					rival_combat_target = null
			var move_target: Node2D = target
			var avoiding := is_instance_valid(rival_avoid_target)
			if avoiding:
				move_target = rival_avoid_target
			elif is_instance_valid(rival_combat_target):
				move_target = rival_combat_target
			var rival_delta := move_target.global_position - global_position
			var rival_dist := rival_delta.length()
			var rival_dir := rival_delta.normalized()
			var pickup_target: Node2D = game.nearest_weapon_pickup(global_position)
			if not avoiding and is_instance_valid(pickup_target) and global_position.distance_to(pickup_target.global_position) < game.magnet_radius():
				velocity = (pickup_target.global_position - global_position).normalized() * speed
			elif avoiding:
				velocity = -rival_dir * speed
			elif move_target is EmberEnemy:
				velocity = rival_dir * speed if rival_dist > 64.0 else Vector2.ZERO
			else:
				velocity = (rival_dir if rival_dist > 340 else -rival_dir if rival_dist < 220 else rival_dir.orthogonal()) * speed
			var separation := rival_separation()
			if separation.length() > 0.0:
				velocity = (velocity + separation * 3.0).limit_length(speed)
			rival_orbit_angle = fmod(rival_orbit_angle + delta * (2.0 + rival_rings * 0.4) * rival_spin_mult, TAU)
			for i in rival_blades.size():
				var ring := i % rival_rings
				var ring_count := rival_ring_count(ring)
				var slot := rival_ring_slot(i)
				var blade_angle := rival_orbit_angle + TAU * slot / ring_count + ring * PI / ring_count
				var blade_radius := (48.0 + ring * 28.0) * rival_range_mult + rival_orbit_bonus
				rival_blades[i].position = Vector2.RIGHT.rotated(blade_angle) * blade_radius
				rival_blades[i].rotation = blade_angle + PI * 0.25
			if rival_tracking_unlocked and ranged_cd <= 0 and dist < 800.0:
				ranged_cd = rival_interval
				var volley_count := clampi(rival_volley, 1, 10)
				for j in volley_count:
					var offset_angle := (j - (volley_count - 1) * 0.5) * 0.18
					game.cast_hostile_spirit_sword(global_position, damage * rival_damage_mult * 0.9, offset_angle)
			rival_blade_cd = maxf(0.0, rival_blade_cd - delta)
			rival_recoil_cd = maxf(0.0, rival_recoil_cd - delta)
			var hit_target: Node2D = target
			if is_instance_valid(rival_combat_target):
				hit_target = rival_combat_target
			if rival_blade_cd <= 0.0 and is_instance_valid(hit_target):
				for i in rival_blades.size():
					var blade_world := global_position + rival_blades[i].position
					if blade_world.distance_to(hit_target.global_position) < 30.0:
						var blade_damage_value := damage * 0.5 * rival_damage_mult
						var is_crit := randf() < rival_crit_chance
						if is_crit:
							blade_damage_value *= 1.8
						var player_target := hit_target as EmberPlayer
						if player_target:
							if player_target.invulnerable <= 0.0:
								player_target.take_damage(blade_damage_value, Vector2.INF)
								player_target.apply_impact_knockback(player_target.global_position - global_position, 230.0)
						else:
							var enemy_target := hit_target as EmberEnemy
							if enemy_target:
								enemy_target.take_damage(blade_damage_value, false, is_crit)
								enemy_target.apply_knockback((enemy_target.global_position - global_position).normalized() * 24.0)
						rival_blade_cd = 0.65
						if kind == "rival" and rival_recoil_cd <= 0.0:
							var recoil_dir := (global_position - hit_target.global_position).normalized()
							apply_knockback(recoil_dir * 6.0)
							rival_recoil_cd = 0.16
						break
		"boss":
			boss_dash_cd = maxf(0.0, boss_dash_cd - delta)
			if boss_windup > 0.0:
				boss_windup -= delta
				velocity = Vector2.ZERO
				if boss_windup <= 0.0:
					boss_dash_time = 0.35
					game.spawn_burst(global_position, Color("#ff7048"), 18)
					game.shake_camera(3.0)
			elif boss_dash_time > 0.0:
				boss_dash_time -= delta
				velocity = boss_dash_dir * 1140.0
				if target is EmberPlayer and is_instance_valid(game):
					var dash_player := target as EmberPlayer
					for i in dash_player.orbit_count:
						if boss_dash_hit_ids.has(i):
							continue
						var blade_pos := dash_player.blade_position(i)
						if global_position.distance_to(blade_pos) > 56.0:
							continue
						boss_dash_hit_ids[i] = true
						dash_player.damage_blade(i, damage * 1.5)
						game.spawn_burst(blade_pos, Color("#ff9a8a"), 6)
						game.spawn_blade_hit_effect(blade_pos, Color("#ff7048"))
						game.play_sword_clash()
			else:
				velocity = dir * speed if dist > 190 else dir.orthogonal() * speed
				if boss_tier >= 2 and boss_dash_cd <= 0.0 and dist > 140.0:
					boss_dash_cd = maxf(1.8, 4.4 - boss_tier * 0.35)
					boss_windup = 1.05
					boss_dash_dir = dir
					boss_dash_hit_ids.clear()
					game.spawn_burst(global_position, Color("#ffd45a"), 10)
			if ranged_cd <= 0:
				var volley_interval := 1.4 if hp > max_hp * 0.5 else 0.9
				if is_instance_valid(game) and game.dungeon_mode and boss_tier >= 5:
					volley_interval *= 1.25
				ranged_cd = volley_interval
				var count := mini(14, (10 if hp > max_hp * 0.5 else 16) + boss_tier * 2)
				for i in count:
					game.spawn_enemy_projectile(global_position, Vector2.RIGHT.rotated(TAU * i / count + phase * 0.3), damage * 0.55, 210.0, enemy_level)
				game.spawn_burst(global_position, Color("#ff7048"), 18)
			rival_orbit_angle = fmod(rival_orbit_angle + delta * (2.0 + rival_rings * 0.4) * rival_spin_mult, TAU)
			for i in rival_blades.size():
				var ring := i % rival_rings
				var ring_count := rival_ring_count(ring)
				var slot := rival_ring_slot(i)
				var blade_angle := rival_orbit_angle + TAU * slot / ring_count + ring * PI / ring_count
				var blade_radius := (48.0 + ring * 28.0) * rival_range_mult + rival_orbit_bonus
				rival_blades[i].position = Vector2.RIGHT.rotated(blade_angle) * blade_radius
				rival_blades[i].rotation = blade_angle + PI * 0.25
			rival_blade_cd = maxf(0.0, rival_blade_cd - delta)
			if rival_blade_cd <= 0.0 and is_instance_valid(target) and target.alive:
				for i in rival_blades.size():
					var blade_world := global_position + rival_blades[i].position
					if blade_world.distance_to(target.global_position) < 30.0:
						var boss_player_target := target as EmberPlayer
						if boss_player_target:
							if boss_player_target.invulnerable <= 0.0:
								boss_player_target.take_damage(damage * 0.5, Vector2.INF)
								boss_player_target.apply_impact_knockback(boss_player_target.global_position - global_position, 230.0)
						rival_blade_cd = 0.75
						break
	if kind != "rival" and not boss and dist < 30.0:
		velocity = -dir * speed * 0.85
	_move_dungeon_safe()
	if dist < (38.0 * boss_scale if boss else 32) and touch_cd <= 0:
		touch_cd = 1.6 if kind == "rival" else 0.75
		var contact_damage := damage * (rival_damage_mult * 0.65 if kind == "rival" else 1.0)
		if boss and boss_dash_time > 0.0:
			contact_damage *= 0.5
		target.take_damage(contact_damage, Vector2.INF)
		_refresh_aggro()
		if kind == "rival":
			game.on_rival_contact()
	if sprite: sprite.flip_h = dir.x < 0
	if flash_sprite: flash_sprite.flip_h = sprite.flip_h
	queue_redraw()

func _create_rival_blade_sprite() -> void:
	var rival_blade := Sprite2D.new()
	rival_blade.texture = load("res://tiles/short_sword_01.png")
	rival_blade.scale = Vector2(RIVAL_BLADE_BASE_SCALE, RIVAL_BLADE_BASE_SCALE) * rival_visual_scale()
	rival_blade.modulate = Color("#ff9a8a")
	rival_blade.z_index = 2
	add_child(rival_blade)
	rival_blades.append(rival_blade)
	rival_blade_strengths.append((game.player.blade_strength_max if is_instance_valid(game) and is_instance_valid(game.player) else 30.0) * rival_blade_strength_mult)

func add_rival_blade() -> void:
	if rival_blade_count >= rival_blade_cap:
		return
	rival_blade_count += 1
	if is_inside_tree():
		_create_rival_blade_sprite()

func damage_rival_blade(index: int, amount: float) -> bool:
	if index < 0 or index >= rival_blade_strengths.size():
		return false
	if rival_blade_strengths[index] <= 0.0:
		return false
	rival_blade_strengths[index] -= amount
	return rival_blade_strengths[index] <= 0.0

func remove_rival_blade_at(index: int) -> void:
	if index < 0 or index >= rival_blades.size():
		return
	rival_blade_count = maxi(0, rival_blade_count - 1)
	var blade: Sprite2D = rival_blades[index]
	rival_blades.remove_at(index)
	if index < rival_blade_strengths.size():
		rival_blade_strengths.remove_at(index)
	if is_instance_valid(blade):
		blade.queue_free()

func double_rival_blades() -> void:
	var target := mini(rival_blade_cap, rival_blade_count * 2)
	while rival_blade_count < target:
		add_rival_blade()

func rival_visual_scale() -> float:
	return minf(rival_blade_scale, 1.9)

func increase_rival_blade_size() -> void:
	if rival_blade_size_stacks >= 10:
		return
	rival_blade_size_stacks += 1
	rival_blade_scale *= 1.3
	for blade in rival_blades:
		if is_instance_valid(blade):
			blade.scale = Vector2(RIVAL_BLADE_BASE_SCALE, RIVAL_BLADE_BASE_SCALE) * rival_visual_scale()

func combat_power() -> float:
	return rival_blade_count * rival_blade_scale * (1.0 + rival_talents.size() * 0.12) + max_hp * 0.25

func rival_separation() -> Vector2:
	var push := Vector2.ZERO
	for enemy_node in game.enemies.get_children():
		if enemy_node == self or not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var other := enemy_node as EmberEnemy
		if other.kind != "rival" or other.hp <= 0.0:
			continue
		var offset: Vector2 = global_position - other.global_position
		var distance := offset.length()
		if distance > 0.1 and distance < 130.0:
			push += offset.normalized() * ((130.0 - distance) / 130.0)
	return push

func note_rival_hit(opponent: Node2D, amount: float) -> void:
	rival_recent_hits += 1
	rival_hit_decay = 1.4
	var other := opponent as EmberEnemy
	if other and rival_recent_hits >= 3 and (hp <= other.hp or hp / max_hp < 0.7):
		rival_flee_timer = 2.8
		rival_flee_from = opponent

func rival_ring_count(ring: int) -> int:
	var amount := 0
	for i in rival_blades.size():
		if i % maxi(1, rival_rings) == ring:
			amount += 1
	return maxi(1, amount)

func rival_ring_slot(index: int) -> int:
	var ring := index % maxi(1, rival_rings)
	var slot := 0
	for i in index:
		if i % maxi(1, rival_rings) == ring:
			slot += 1
	return slot

func apply_knockback(force: Vector2) -> void:
	global_position += force

func apply_poison(dps: float, duration := 3.0) -> void:
	poison_damage = maxf(poison_damage, dps)
	poison_time = maxf(poison_time, duration)
	poison_tick = minf(poison_tick, 0.5)

func take_damage(amount: float, ignite := false, crit := false, hit_sound := true, apply_stun := true) -> void:
	if hp <= 0: return
	if hit_sound and is_instance_valid(game):
		game.play_monster_hit()
	if apply_stun and kind != "rival" and not boss:
		stun_time = maxf(stun_time, 0.4)
	hp -= amount
	hit_flash = 0.16
	_refresh_aggro()
	if ignite: burn_time = maxf(burn_time, 3.0)
	game.spawn_damage_number(global_position, amount, elite or boss or crit)
	if hp <= 0:
		defeated.emit(self, xp_value)
		game.spawn_enemy_death(global_position, Color("#d76643") if not boss else Color("#f5bd63"), boss)
		queue_free()

func _draw() -> void:
	var c := Color("#f3b25b") if elite else Color("#d55b43") if not boss else Color("#ff7b45")
	var rad := 34.0 if boss else 20.0 if elite else 15.0
	draw_circle(Vector2.ZERO, rad + sin(phase*4)*1.5, Color(c,0.12))
	draw_arc(Vector2.ZERO, rad, 0, TAU, 24, Color(c,0.55), 2)
	if marked_time > 0.0:
		var mark_alpha := clampf(marked_time / 1.5, 0.0, 1.0)
		draw_circle(Vector2(0, -rad - 18), 4.0, Color(1.0, 0.45, 0.25, 0.9 * mark_alpha))
		draw_arc(Vector2.ZERO, rad + 7.0, 0.0, TAU, 28, Color(1.0, 0.45, 0.25, 0.55 * mark_alpha), 2.0)
	if kind == "rival" or boss:
		for r in rival_rings:
			var ring_radius := (48.0 + r * 28.0) * rival_range_mult + rival_orbit_bonus
			draw_arc(Vector2.ZERO, ring_radius, 0, TAU, 64, Color(1.0, 0.82, 0.35, 0.42), 2.0)
			draw_arc(Vector2.ZERO, ring_radius - 3.0, 0, TAU, 64, Color(1.0, 0.9, 0.55, 0.16), 1.0)
	if elite or boss:
		draw_rect(Rect2(-rad, -rad-8, rad*2, 4), Color("#172126"))
		draw_rect(Rect2(-rad, -rad-8, rad*2*clampf(hp/max_hp,0,1), 4), c)
	if enemy_level > 1:
		draw_string(ThemeDB.fallback_font, Vector2(-14, -rad - 14), "Lv%d" % enemy_level, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#ffd9a0"))
	if boss and boss_windup > 0.0:
		var pulse := 0.5 + 0.5 * sin(phase * 18.0)
		draw_circle(Vector2.ZERO, rad + 18.0, Color(1.0, 0.25, 0.08, 0.10))
		draw_arc(Vector2.ZERO, rad + 18.0, 0, TAU, 32, Color(1.0, 0.35, 0.12, 0.55 + pulse * 0.35), 4.0)
		draw_line(Vector2.ZERO, boss_dash_dir * (rad + 95.0), Color(1.0, 0.4, 0.12, 0.65), 5.0)

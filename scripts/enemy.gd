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
var alert_timer := 0.0
var alert_active := false
var observe_timer := 0.0
var alert_proximity := 0.0
var marked_time := 0.0
const AGGRO_TIME := 25.0
const AGGRO_COOLDOWN := 6.0
var burn_time := 0.0
var burn_tick := 0.0
var fire_mark_time := 0.0
var rune_mark_time := 0.0
var poison_time := 0.0
var poison_tick := 0.0
var poison_damage := 0.0
var path_route: PackedVector2Array = PackedVector2Array()
var path_route_timer := 0.0
var path_route_index := 0
var stuck_time := 0.0
var mouse_variant := false
var mouse_dash_cd := 1.5
var mouse_dash_time := 0.0
var mouse_windup := 0.0
var mouse_hold := false
var mouse_facing_sign := 0
var mouse_facing_candidate := 0
var mouse_facing_candidate_time := 0.0
var mouse_dash_dir := Vector2.ZERO
var elite := false
var boss := false
var boss_tier := 1
var boss_scale := 1.0
var boss_dash_cd := 3.0
var boss_volley_left := 0
var boss_volley_timer := 0.0
var boss_volley_interval := 1.4
var boss_rage := 0.0
var boss_armor := 0.0
const BOSS_RAGE_MAX := 100.0
const BOSS_ARMOR_TIME := 2.0
var boss_dash_time := 0.0
var boss_dash_duration := 0.35
var boss_dash_distance := 399.0
var boss_dash_damage_mult := 0.35
var sixth_skill_active := false
var sixth_skill_cd := 20.0
var boss_windup := 0.0
var boss_dash_dir := Vector2.ZERO
var boss_dash_hit_ids: Dictionary = {}
var phase := 0.0
var lod_interval := 0.0
var lod_timer := 0.0
var sprite: Sprite2D
var flash_sprite: Sprite2D
var last_attacker: Node2D
var rival_blades: Array[Sprite2D] = []
var rival_weapon_texture: Texture2D
var rival_blade_rotation_offset := PI * 0.25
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
var rival_chest_target: Node2D
var rival_chest_cd := 0.0
var rival_sword_ids: Array[int] = []
var rival_sep_cache := Vector2.ZERO
var rival_sep_timer := 0.0
var knockback_velocity := Vector2.ZERO
var rival_sword_launch_cd := 0.0
var rival_pickup_target: Node2D
var rival_pickup_lock := 0.0
var rival_retarget := 0.0
var rival_dash_time := 0.0
var rival_dash_cd := 1.5
var rival_dash_dir := Vector2.ZERO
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
		var dash_power := clampf(difficulty, 0.8, 4.5)
		boss_dash_distance = randf_range(500.0, 760.0) * clampf(0.92 + (dash_power - 0.8) * 0.12, 0.92, 1.45)
		boss_dash_damage_mult = clampf(0.32 + (dash_power - 0.8) * 0.075, 0.32, 0.78)
	match kind:
		"chaser": max_hp = 36; speed = 118; damage = 9; xp_value = 7
		"shooter": max_hp = 48; speed = 74; damage = 8; xp_value = 10
		"tank": max_hp = 105; speed = 62; damage = 16; xp_value = 16
		"rival": max_hp = 140; speed = 255; damage = 11; xp_value = 28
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
		rival_tracking_unlocked = true
		_apply_rival_talents()
		var rival_weapon_paths := [
			"res://tiles/weapons/ink_obsidian_blade.png",
			"res://tiles/weapons/ink_verdant_blade.png",
			"res://tiles/weapons/ink_blood_blade.png",
			"res://tiles/weapons/ink_flame_blade.png",
			"res://tiles/weapons/ink_thorn_blade.png",
			"res://tiles/weapons/lei.png"
		]
		rival_weapon_texture = load(rival_weapon_paths[randi_range(0, rival_weapon_paths.size() - 1)])
		rival_blade_rotation_offset = PI * 0.5
	elif kind == "boss":
		rival_weapon_texture = load("res://tiles/short_sword_01.png")
		# Same orientation as the player's blades: short sword tip points outward.
		rival_blade_rotation_offset = PI * 0.25
	xp_value = int(xp_value * (1.0 + (enemy_level - 1) * 0.08))
	hp = max_hp

func _apply_rival_talents() -> void:
	var bosses := 0
	if is_instance_valid(game):
		var boss_value = game.get("bosses_killed")
		if boss_value != null:
			bosses = int(boss_value)
	var count := 1
	if is_instance_valid(game) and game.get("competitive_mode"):
		count = 1
	else:
		count = clampi(1 + int(enemy_level / 8) + int(bosses / 2), 1, 16)
	for i in count:
		grant_rival_talent()

func grant_rival_talent() -> void:
	if rival_talents.size() >= 16:
		return
	var pool: Array[String] = []
	if is_instance_valid(game) and game.has_method("available_upgrades"):
		pool = game.available_upgrades()
	if pool.is_empty():
		pool = ["blade_power", "blade_strength", "blade_crit", "blade_size", "orbit_range", "vitality"]
	var picked: String = pool[randi_range(0, pool.size() - 1)]
	rival_talents.append(picked)
	_apply_shared_rival_talent(picked)

func _apply_shared_rival_talent(talent_id: String) -> void:
	match talent_id:
		"vitality", "max_hp":
			max_hp += 25.0
			hp += 25.0
		"spin", "orbit_speed":
			rival_spin_mult *= 1.15
		"leech":
			rival_damage_mult *= 1.10
			max_hp += 10.0
			hp += 10.0
		"dash_heart", "swift", "dash_distance", "dash_charge":
			speed += 24.0
		"dash_spin":
			rival_spin_mult *= 1.12
			speed += 10.0
		"orbit_radius":
			rival_range_mult *= 1.10
		"orbit_range":
			if rival_range_stacks < 5:
				rival_range_stacks += 1
				rival_range_mult *= 1.05
		"orbit_double":
			double_rival_blades()
		"impact":
			rival_damage_mult *= 1.08
		"blade_power", "power":
			rival_damage_mult *= 1.18
		"blade_strength":
			rival_blade_strength_mult *= 1.20
			var new_max := 30.0
			if is_instance_valid(game) and is_instance_valid(game.player):
				new_max = game.player.blade_strength_max
			new_max *= rival_blade_strength_mult
			for i in rival_blade_strengths.size():
				rival_blade_strengths[i] = new_max
		"blade_size":
			if rival_blade_size_stacks < 10:
				rival_blade_size_stacks += 1
				rival_blade_scale *= 1.15
				for blade in rival_blades:
					if is_instance_valid(blade):
						blade.scale = Vector2(rival_blade_visual_scale(), rival_blade_visual_scale())
		"blade_crit", "hunter":
			rival_crit_chance = minf(0.65, rival_crit_chance + 0.08)
		"flame_talent", "wind_talent", "thunder_talent", "crit_thunder", "dash_thunder", "thunder_power":
			rival_damage_mult *= 1.12
		"spirit_rate", "spirit_power", "spirit_more", "spirit_double", "spirit_bounce", "thunder_bounce":
			rival_tracking_unlocked = true
			if talent_id.contains("double"):
				rival_volley = mini(10, rival_volley * 2)
			else:
				rival_volley = mini(10, rival_volley + 1)
		"kill_damage", "kill_spin", "kill_speed", "magnet_range", "poison_gas":
			rival_damage_mult *= 1.06
			speed += 8.0
		"outer_ring":
			pass
		_:
			rival_damage_mult *= 1.08

func inherit_rival_talents(talents: Array) -> void:
	for talent in talents:
		var talent_id := str(talent)
		if talent_id.is_empty():
			continue
		rival_talents.append(talent_id)
		_apply_shared_rival_talent(talent_id)

func mark_attacker(attacker: Node2D) -> void:
	if is_instance_valid(attacker):
		last_attacker = attacker

func _ready() -> void:
	collision_layer = 4; collision_mask = 0
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new(); var circle := CircleShape2D.new(); circle.radius = 34.0 * boss_scale if boss else (16 if kind == "tank" else 12); shape.shape = circle; add_child(shape)
	sprite = Sprite2D.new()
	var level_sets := [
		{"chaser":"tile_0120.png", "shooter":"mouse.png", "tank":"tile_0085.png", "boss":"tile_0084.png", "rival":"tile_0086.png"},
		{"chaser":"tile_0121.png", "shooter":"tile_0109.png", "tank":"tile_0096.png", "boss":"tile_0097.png", "rival":"tile_0098.png"},
		{"chaser":"tile_0087.png", "shooter":"tile_0084.png", "tank":"tile_0111.png", "boss":"tile_0099.png", "rival":"tile_0100.png"},
		{"chaser":"tile_0110.png", "shooter":"tile_0109.png", "tank":"tile_0123.png", "boss":"tile_0124.png", "rival":"tile_0108.png"},
		{"chaser":"tile_0108.png", "shooter":"tile_0124.png", "tank":"tile_0110.png", "boss":"tile_0122.png", "rival":"tile_0121.png"}
	]
	var boss_files: Array[String] = [
		"tile_0084.png", "tile_0085.png", "tile_0086.png", "tile_0087.png", "tile_0088.png",
		"tile_0096.png", "tile_0097.png", "tile_0098.png", "tile_0099.png", "tile_0100.png",
		"tile_0108.png", "tile_0109.png", "tile_0110.png", "tile_0111.png", "tile_0112.png",
		"tile_0120.png", "tile_0121.png", "tile_0122.png", "tile_0123.png", "tile_0124.png",
		"tile_0084.png", "tile_0085.png", "tile_0086.png", "tile_0087.png", "tile_0088.png",
		"tile_0096.png", "tile_0097.png", "tile_0098.png", "tile_0099.png", "tile_0100.png"
	]
	var boss_companions: Array[String] = [
		"", "", "", "", "", "", "", "", "", "",
		"", "", "", "", "", "", "", "", "", "",
		"tile_0108.png", "tile_0096.png", "tile_0109.png", "tile_0110.png", "tile_0121.png",
		"tile_0120.png", "tile_0122.png", "tile_0123.png", "tile_0124.png", "tile_0111.png"
	]
	var run_level := 1
	if is_instance_valid(game):
		run_level = maxi(1, int(game.get("run_level")))
	var set_index: int = 0
	if is_instance_valid(game):
		if game.dungeon_mode:
			set_index = clampi((run_level - 1) / 6, 0, level_sets.size() - 1)
		else:
			set_index = clampi(game.level_id, 0, level_sets.size() - 1)
	var file: String = boss_files[(run_level - 1) % boss_files.size()] if boss else level_sets[set_index].get(kind, "tile_0120.png")
	var chapter_one: bool = is_instance_valid(game) and game.dungeon_mode and run_level <= 6
	var desert_sets := [
		{"chaser":"tile_0120.png", "shooter":"mouse.png", "tank":"tile_0110.png", "boss":"tile_0124.png", "rival":"tile_0108.png"},
		{"chaser":"tile_0121.png", "shooter":"tile_0109.png", "tank":"tile_0112.png", "boss":"tile_0111.png", "rival":"tile_0110.png"},
		{"chaser":"tile_0108.png", "shooter":"mouse.png", "tank":"tile_0123.png", "boss":"tile_0122.png", "rival":"tile_0121.png"},
		{"chaser":"tile_0110.png", "shooter":"tile_0112.png", "tank":"tile_0124.png", "boss":"tile_0109.png", "rival":"tile_0123.png"},
		{"chaser":"tile_0122.png", "shooter":"mouse.png", "tank":"tile_0111.png", "boss":"tile_0120.png", "rival":"tile_0112.png"},
		{"chaser":"tile_0109.png", "shooter":"tile_0108.png", "tank":"tile_0121.png", "boss":"tile_0123.png", "rival":"tile_0120.png"},
	]
	if chapter_one:
		file = desert_sets[(run_level - 1) % desert_sets.size()].get(kind, file)
	var is_mouse := file == "mouse.png"
	mouse_variant = is_mouse
	if mouse_variant:
		damage *= 0.45
		max_hp *= 0.65
		hp = max_hp
	var tex_path := "res://assets/monsters/mouse.png" if is_mouse else "res://assets/kenney_tiny_dungeon/Tiles/" + file
	var tex = load(tex_path)
	if tex:
		sprite.texture = tex
		sprite.scale = Vector2(1.05, 1.05) if is_mouse else (Vector2(4.2, 4.2) * boss_scale if boss else Vector2(2.4, 2.4))
	if chapter_one:
		var desert_tints := [
			Color(1.0, 0.96, 0.82), Color(1.0, 0.86, 0.76), Color(0.88, 0.96, 0.82),
			Color(0.82, 0.90, 1.0), Color(0.92, 0.84, 1.0), Color(1.0, 0.88, 0.68)
		]
		sprite.modulate = desert_tints[(run_level - 1) % desert_tints.size()]
	if boss:
		var companion_file: String = boss_companions[(run_level - 1) % boss_companions.size()]
		if companion_file != "":
			var companion := Sprite2D.new()
			companion.texture = load("res://assets/kenney_tiny_dungeon/Tiles/" + companion_file)
			companion.scale = Vector2(2.1, 2.1) * boss_scale
			companion.position = Vector2(-48.0, 12.0)
			companion.modulate = Color(0.72, 0.82, 0.92)
			companion.z_index = -1
			add_child(companion)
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

func _fire_boss_radial_volley() -> void:
	if not is_instance_valid(game):
		return
	var count := mini(14, (10 if hp > max_hp * 0.5 else 16) + boss_tier * 2)
	for i in count:
		game.spawn_enemy_projectile(global_position, Vector2.RIGHT.rotated(TAU * i / count + phase * 0.3), damage * 0.55, 210.0, enemy_level)
	game.spawn_burst(global_position, Color("#ff7048"), 18)

func _refresh_aggro() -> void:
	if boss or kind == "rival":
		aggro_active = true
		return
	aggro_active = true
	alert_active = true
	alert_timer = 1.0
	observe_timer = 0.0
	aggro_memory = AGGRO_TIME
	aggro_cooldown = 0.0

func _collision_radius() -> float:
	if boss:
		return 34.0 * boss_scale
	return 16.0 if kind == "tank" else 12.0

func _set_facing(direction_x: float) -> void:
	if not sprite:
		return
	if mouse_variant:
		if absf(direction_x) < 0.35:
			mouse_facing_candidate_time = 0.0
			return
		var desired := 1 if direction_x > 0.0 else -1
		if desired == mouse_facing_sign:
			mouse_facing_candidate_time = 0.0
			return
		if desired != mouse_facing_candidate:
			mouse_facing_candidate = desired
			mouse_facing_candidate_time = 0.0
		mouse_facing_candidate_time += get_physics_process_delta_time()
		if mouse_facing_candidate_time >= 0.16:
			mouse_facing_sign = desired
			sprite.flip_h = desired > 0
			if flash_sprite:
				flash_sprite.flip_h = sprite.flip_h
		return
	if absf(direction_x) < 0.18:
		return
	sprite.flip_h = direction_x < 0.0
	if flash_sprite:
		flash_sprite.flip_h = sprite.flip_h

func _move_dungeon_safe() -> void:
	var before := global_position
	move_and_slide()
	if is_instance_valid(game) and game.dungeon_mode and is_instance_valid(game.dungeon_mask):
		global_position = game.dungeon_mask.constrain_position(global_position, _collision_radius())
	if velocity.length() > 1.0 and global_position.distance_to(before) < maxf(0.05, velocity.length() * get_physics_process_delta_time() * 0.25):
		stuck_time += get_physics_process_delta_time()
		if stuck_time >= 0.18:
			stuck_time = 0.0
			velocity = Vector2.ZERO
			path_route_timer = 0.0
	else:
		stuck_time = 0.0

func _physics_process(delta: float) -> void:
	if lod_interval > 0.0:
		lod_timer -= delta
		if lod_timer > 0.0:
			return
		lod_timer = lod_interval
	if not is_instance_valid(target) or not target.alive: return
	if boss and boss_armor > 0.0:
		boss_armor = maxf(0.0, boss_armor - delta)
	if boss and boss_armor > 0.0:
		knockback_velocity = Vector2.ZERO
	if knockback_velocity.length_squared() > 1.0:
		global_position += knockback_velocity * delta
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1500.0 * delta)
	update_hit_feedback(delta)
	marked_time = maxf(0.0, marked_time - delta)
	phase += delta; attack_cd=maxf(0,attack_cd-delta); ranged_cd=maxf(0,ranged_cd-delta); touch_cd=maxf(0,touch_cd-delta)
	if kind == "rival" or boss:
		_update_rival_orbit_blades(delta)
	if kind == "rival" and game.competitive_mode:
		var zone_center: Vector2 = game.spawn_origin
		var zone_distance := global_position.distance_to(zone_center)
		var safe_inner := maxf(120.0, game.competitive_zone_radius * 0.30)
		if zone_distance > safe_inner:
			var to_zone := (zone_center - global_position).normalized()
			velocity = to_zone * speed
			_move_dungeon_safe()
			_set_facing(to_zone.x)
			queue_redraw()
			return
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
	fire_mark_time = maxf(0.0, fire_mark_time - delta)
	rune_mark_time = maxf(0.0, rune_mark_time - delta)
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
			if is_instance_valid(game):
				game.on_poison_damage_tick(self, poison_damage)
	if stun_time > 0.0:
		stun_time = maxf(0.0, stun_time - delta)
		velocity = Vector2.ZERO
		_move_dungeon_safe()
		queue_redraw()
		return
	var to_target := target.global_position - global_position; var dist := to_target.length(); var dir := to_target.normalized()
	if mouse_variant:
		_set_facing(to_target.x)
	var move_dir := dir
	var needs_path: bool = boss or kind == "rival" or (aggro_active and dist > 120.0)
	if game is Node and game.dungeon_mode and needs_path:
		path_route_timer -= delta
		if path_route_timer <= 0.0:
			path_route_timer = 0.30 if boss else 0.50
			path_route = game.dungeon_mask.find_route(global_position, target.global_position)
			path_route_index = 0
		while path_route_index < path_route.size() and global_position.distance_to(path_route[path_route_index]) < 44.0:
			path_route_index += 1
		if path_route_index < path_route.size():
			move_dir = (path_route[path_route_index] - global_position).normalized()
	elif path_route.size() > 0:
		path_route.clear()
		path_route_index = 0
	if not home_set:
		home_position = global_position
		patrol_target = home_position
		patrol_timer = randf_range(0.8, 2.0)
		home_set = true
	var aggro_range := 6.6667 * (float(game.get("pixels_per_meter")) if is_instance_valid(game) else 48.0)
	var leash_range := 1600.0
	if boss:
		leash_range = 1250.0
	elif kind == "rival":
		leash_range = 1000.0
	var home_distance := global_position.distance_to(home_position)
	var persistent_aggro := boss or kind == "rival"
	var player_hidden := target is EmberPlayer and target.in_grass
	if player_hidden:
		aggro_active = false
	if not persistent_aggro:
		aggro_cooldown = maxf(0.0, aggro_cooldown - delta)
		var in_aggro_range := not player_hidden and dist <= aggro_range and home_distance <= leash_range
		if in_aggro_range:
			if not alert_active:
				alert_active = true
				observe_timer = 1.0
				aggro_active = false
			alert_proximity = clampf(1.0 - dist / maxf(1.0, aggro_range), 0.0, 1.0)
			alert_timer = 1.0
			observe_timer = maxf(0.0, observe_timer - delta)
		elif alert_active:
			alert_timer = maxf(0.0, alert_timer - delta)
			if alert_timer <= 0.0:
				alert_active = false
				observe_timer = 0.0
				aggro_active = false
				aggro_cooldown = AGGRO_COOLDOWN
		if alert_active and observe_timer > 0.0:
			aggro_active = false
			velocity = Vector2.ZERO
			_set_facing(dir.x)
			queue_redraw()
			return
		if alert_active:
			aggro_active = true
			aggro_memory = AGGRO_TIME
	else:
		if not player_hidden and not aggro_active and dist <= aggro_range:
			aggro_active = true
		if not aggro_active and boss:
			velocity = Vector2.ZERO
			_move_dungeon_safe()
			return
	var must_disengage := false
	if persistent_aggro:
		must_disengage = home_distance > leash_range
	else:
		must_disengage = not aggro_active or home_distance > leash_range
	if must_disengage:
		if home_distance > leash_range or (not persistent_aggro and not aggro_active and home_distance > 320.0):
			if not persistent_aggro:
				aggro_active = false
			var home_dir := (home_position - global_position).normalized()
			velocity = home_dir * speed * 0.7
			_move_dungeon_safe()
			_set_facing(home_dir.x)
			return
		if kind != "rival" and not boss:
			patrol_timer -= delta
			if patrol_timer <= 0.0 or global_position.distance_to(patrol_target) < 14.0:
				patrol_timer = randf_range(4.0, 8.0)
				var candidate := patrol_target
				for attempt in 6:
					var angle := randf() * TAU
					candidate = home_position + Vector2.RIGHT.rotated(angle) * randf_range(90.0, 290.0)
					if is_instance_valid(game) and game.dungeon_mode and is_instance_valid(game.dungeon_mask):
						candidate = game.dungeon_mask.constrain_position(candidate, _collision_radius() + 18.0)
					if candidate.distance_to(global_position) > 50.0:
						break
				patrol_target = candidate
			var patrol_dir := (patrol_target - global_position).normalized()
			velocity = patrol_dir * speed * 0.35
			_move_dungeon_safe()
			_set_facing(patrol_dir.x)
			return
		var home_dir := (home_position - global_position).normalized()
		velocity = home_dir * speed * 0.7 if home_distance > 24.0 else Vector2.ZERO
		_move_dungeon_safe()
		_set_facing(home_dir.x)
		return
	match kind:
		"chaser": velocity = move_dir * speed
		"tank": velocity = move_dir * speed
		"shooter":
			if mouse_variant:
				mouse_dash_cd -= delta
				if mouse_dash_time > 0.0:
					mouse_dash_time -= delta
					velocity = mouse_dash_dir * 620.0
					_set_facing(mouse_dash_dir.x)
				elif mouse_windup > 0.0:
					mouse_windup -= delta
					velocity = Vector2.ZERO
					_set_facing(mouse_dash_dir.x)
					if mouse_windup <= 0.0:
						mouse_dash_time = 0.18
						game.spawn_burst(global_position, Color("#9a9a9a"), 7)
				else:
					if dist < 40.0:
						mouse_hold = true
					elif dist > 75.0:
						mouse_hold = false
					if mouse_hold:
						velocity = Vector2.ZERO
					else:
						velocity = move_dir * speed * 0.8
						if mouse_dash_cd <= 0.0 and dist < 300.0:
							mouse_dash_cd = 7.5
							mouse_windup = 0.55
							mouse_dash_dir = dir
			else:
				var following_path := path_route.size() > 1 and path_route_index < path_route.size() - 1
				velocity = (move_dir if following_path else (move_dir if dist > 330 else -move_dir if dist < 210 else move_dir.orthogonal() * sin(phase * 2.0))) * speed
				if ranged_cd <= 0 and dist < 540:
					ranged_cd = 1.65
					_refresh_aggro()
					game.spawn_enemy_projectile(global_position, dir, damage, 260.0, enemy_level)
		"rival":
			rival_retarget -= delta
			rival_chest_cd = maxf(0.0, rival_chest_cd - delta)
			rival_pickup_lock = maxf(0.0, rival_pickup_lock - delta)
			rival_dash_cd = maxf(0.0, rival_dash_cd - delta)
			if rival_dash_time > 0.0:
				rival_dash_time -= delta
				velocity = rival_dash_dir * 620.0
				_move_dungeon_safe()
				_set_facing(rival_dash_dir.x)
				return
			if _rival_should_flee():
				_rival_flee_from_player()
				return
			if rival_retarget <= 0.0:
				rival_retarget = 0.70
				rival_combat_target = null
				rival_avoid_target = null
				rival_chest_target = game.nearest_competitive_chest(global_position)
				if game.competitive_mode:
					rival_combat_target = _pick_competitive_prey()
					rival_avoid_target = null
				else:
					var player_distance := global_position.distance_to(target.global_position)
					if target.alive and player_distance <= 560.0:
						rival_combat_target = target
					else:
						var best_rival: EmberEnemy = null
						var best_distance := 700.0 * 700.0
						var rival_scan: Array = game.enemies.get_children()
						for enemy_node in rival_scan:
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
							rival_combat_target = best_rival
							rival_avoid_target = null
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
						rival_avoid_target = null
			var move_target: Node2D = target
			var avoiding := is_instance_valid(rival_avoid_target)
			if avoiding:
				move_target = rival_avoid_target
			elif is_instance_valid(rival_combat_target):
				move_target = rival_combat_target
			var rival_delta := move_target.global_position - global_position
			var rival_dist := rival_delta.length()
			var rival_dir := rival_delta.normalized()
			if move_target == target and path_route_index < path_route.size():
				rival_dir = move_dir
			var pickup_target: Node2D = rival_pickup_target
			if rival_pickup_lock <= 0.0 or not is_instance_valid(pickup_target):
				pickup_target = game.nearest_rival_pickup(global_position)
				rival_pickup_target = pickup_target
				rival_pickup_lock = 0.55
			var prey_is_monster := false
			if is_instance_valid(rival_combat_target):
				prey_is_monster = rival_combat_target is EmberEnemy and (rival_combat_target as EmberEnemy).kind != "rival"
			var chest_priority := is_instance_valid(rival_chest_target) and (not is_instance_valid(rival_combat_target) or prey_is_monster)
			if is_instance_valid(pickup_target) and global_position.distance_to(pickup_target.global_position) < 1400.0:
				move_target = pickup_target
				rival_dir = (pickup_target.global_position - global_position).normalized()
				velocity = rival_dir * speed
			elif is_instance_valid(rival_combat_target) and not chest_priority:
				move_target = rival_combat_target
				rival_dir = (rival_combat_target.global_position - global_position).normalized()
				rival_dist = global_position.distance_to(rival_combat_target.global_position)
				velocity = rival_dir * speed if rival_dist > 64.0 else Vector2.ZERO
			elif chest_priority:
				move_target = rival_chest_target
				rival_dir = (rival_chest_target.global_position - global_position).normalized()
				velocity = rival_dir * speed if global_position.distance_to(rival_chest_target.global_position) > 96.0 else Vector2.ZERO
			elif avoiding:
				velocity = -rival_dir * speed
			elif move_target is EmberEnemy:
				velocity = rival_dir * speed if rival_dist > 64.0 else Vector2.ZERO
			else:
				velocity = (rival_dir if rival_dist > 340 else -rival_dir if rival_dist < 220 else rival_dir.orthogonal()) * speed
			if rival_dash_cd <= 0.0 and global_position.distance_to(move_target.global_position) > 300.0:
				rival_dash_dir = (move_target.global_position - global_position).normalized()
				rival_dash_time = 0.22
				rival_dash_cd = 3.2
			var separation := rival_separation()
			if separation.length() > 0.0:
				velocity = (velocity + separation * 1.2).limit_length(speed)
			if rival_tracking_unlocked and ranged_cd <= 0 and dist < 800.0:
				ranged_cd = rival_interval
				var targets: Array[Node2D] = game.hostile_sword_targets(global_position, get_instance_id(), 1200.0)
				var volley_count := clampi(rival_volley, 1, 10)
				rival_sword_ids.clear()
				for target_node in targets:
					if rival_sword_ids.size() >= volley_count:
						break
					rival_sword_ids.append(target_node.get_instance_id())
				rival_sword_launch_cd = 0.0
			if not rival_sword_ids.is_empty():
				rival_sword_launch_cd -= delta
				if rival_sword_launch_cd <= 0.0:
					rival_sword_launch_cd = 0.14
					var target_id: int = rival_sword_ids.pop_front()
					var sword_target := instance_from_id(target_id) as Node2D
					if is_instance_valid(sword_target):
						game.cast_hostile_spirit_sword(global_position, damage * rival_damage_mult * 0.9, 0.0, self, sword_target)
			rival_blade_cd = maxf(0.0, rival_blade_cd - delta)
			rival_recoil_cd = maxf(0.0, rival_recoil_cd - delta)
			if chest_priority and is_instance_valid(rival_chest_target):
				if global_position.distance_to(rival_chest_target.global_position) < 100.0 and rival_chest_cd <= 0.0:
					rival_chest_cd = 0.75
					var chest := rival_chest_target as TreasureChest
					if chest:
						chest.take_spirit_hit(damage * 0.9 * rival_damage_mult)
			else:
				rival_chest_target = null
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
								enemy_target.mark_attacker(self)
								enemy_target.take_damage(blade_damage_value, false, is_crit)
						rival_blade_cd = 0.65
						break
		"boss":
			if game.competitive_mode:
				var boss_pickup: Node2D = game.nearest_rival_pickup(global_position)
				if is_instance_valid(boss_pickup) and global_position.distance_to(boss_pickup.global_position) < 1800.0:
					var pickup_dir := (boss_pickup.global_position - global_position).normalized()
					velocity = pickup_dir * speed
					_move_dungeon_safe()
					_set_facing(pickup_dir.x)
					return
			if sixth_skill_active:
				sixth_skill_cd -= delta
				if sixth_skill_cd <= 0.0 and dist < 760.0:
					sixth_skill_cd = 12.0
					game.spawn_boss_light_pillars(global_position)
			boss_dash_cd = maxf(0.0, boss_dash_cd - delta)
			if boss_windup > 0.0:
				boss_windup -= delta
				velocity = Vector2.ZERO
				if boss_windup <= 0.0:
					boss_dash_time = boss_dash_duration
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
						game.play_sword_clash(blade_pos)
			else:
				velocity = move_dir * speed if dist > 190 else move_dir.orthogonal() * speed
				if boss_tier >= 2 and boss_dash_cd <= 0.0 and dist > 140.0:
					var run_pressure := 0.0
					if is_instance_valid(game):
						run_pressure = float(maxi(0, int(game.get("run_tier")) - 1))
					var pressure := float(boss_tier - 1) + run_pressure * 1.4
					boss_dash_distance = randf_range(480.0, 760.0) * (1.0 + minf(0.55, pressure * 0.07))
					boss_dash_duration = maxf(0.30, boss_dash_distance / 1140.0)
					boss_dash_damage_mult = clampf(0.30 + pressure * 0.045, 0.30, 0.78)
					boss_windup = maxf(0.88, 1.15 - pressure * 0.025)
					boss_dash_cd = maxf(1.15, 4.2 - pressure * 0.22)
					boss_dash_dir = dir
					boss_dash_hit_ids.clear()
					game.spawn_burst(global_position, Color("#ffd45a"), 10)
			if boss_volley_left > 0:
				boss_volley_timer -= delta
				if boss_volley_timer <= 0.0:
					_fire_boss_radial_volley()
					boss_volley_left -= 1
					boss_volley_timer = 0.18
					if boss_volley_left <= 0:
						var level_now := 1
						if is_instance_valid(game):
							level_now = maxi(1, int(game.run_level))
						ranged_cd = maxf(1.0, 11.0 - float(level_now))
			elif ranged_cd <= 0:
				var volley_interval := 1.4 if hp > max_hp * 0.5 else 0.9
				if is_instance_valid(game) and game.dungeon_mode and boss_tier >= 5:
					volley_interval *= 1.25
				boss_volley_interval = volley_interval
				boss_volley_left = 2
				boss_volley_timer = 0.18
				_fire_boss_radial_volley()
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
	if kind != "rival" and not boss and not mouse_variant and dist < 28.0:
		velocity = -dir * speed * 0.55 if dist < 18.0 else Vector2.ZERO
	_move_dungeon_safe()
	if dist < (38.0 * boss_scale if boss else 32) and touch_cd <= 0:
		touch_cd = 1.6 if kind == "rival" else 0.75
		var contact_damage := damage * (rival_damage_mult * 0.65 if kind == "rival" else 1.0)
		if boss and boss_dash_time > 0.0:
			contact_damage *= boss_dash_damage_mult
		target.take_damage(contact_damage, global_position)
		_refresh_aggro()
		if kind == "rival":
			game.on_rival_contact()
	_set_facing(dir.x)
	queue_redraw()

func rival_blade_visual_scale() -> float:
	return RIVAL_BLADE_BASE_SCALE * rival_visual_scale() * (1.3 if boss else 1.0)

func _create_rival_blade_sprite() -> void:
	var rival_blade := Sprite2D.new()
	rival_blade.texture = rival_weapon_texture if rival_weapon_texture else load("res://tiles/short_sword_01.png")
	rival_blade.scale = Vector2(rival_blade_visual_scale(), rival_blade_visual_scale())
	rival_blade.modulate = Color.WHITE
	if boss:
		rival_blade.z_index = 0
		rival_blade.show_behind_parent = true
	else:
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
			blade.scale = Vector2(rival_blade_visual_scale(), rival_blade_visual_scale())

func combat_power() -> float:
	return rival_blade_count * rival_blade_scale * (1.0 + rival_talents.size() * 0.12) + max_hp * 0.25

func _rival_should_flee() -> bool:
	if kind != "rival" or not is_instance_valid(target):
		return false
	if not target is EmberPlayer or not target.alive:
		return false
	if global_position.distance_to(target.global_position) > 720.0:
		return false
	var player_power := target.orbit_count * 4.0 + target.max_hp * 0.2
	if is_instance_valid(game):
		player_power += game.run_upgrades.size() * 3.0
	return player_power > combat_power() * 1.6

func _rival_flee_from_player() -> void:
	var threat: Node2D = target
	var away := (global_position - threat.global_position)
	if away.length_squared() < 1.0:
		away = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
	away = away.normalized()
	var pickup_target: Node2D = game.nearest_rival_pickup(global_position)
	if is_instance_valid(pickup_target):
		var current_threat_distance := global_position.distance_to(threat.global_position)
		if pickup_target.global_position.distance_to(threat.global_position) > current_threat_distance + 80.0:
			away = (pickup_target.global_position - global_position).normalized()
	rival_flee_timer = 1.0
	rival_flee_from = threat
	rival_combat_target = null
	velocity = away * speed
	if rival_dash_cd <= 0.0 and global_position.distance_to(threat.global_position) < 420.0:
		rival_dash_dir = away
		rival_dash_time = 0.22
		rival_dash_cd = 2.4
	_move_dungeon_safe()
	_set_facing(away.x)

func _pick_competitive_prey() -> Node2D:
	var need_blades: bool = rival_blade_count <= 0 and kind == "rival"
	var focus: Node2D = game.get_competitive_focus(self)
	if is_instance_valid(focus) and not (need_blades and focus is EmberPlayer):
		return focus
	var best: Node2D = null
	var best_score := -1.0e20
	var fallback: Node2D = null
	var fallback_distance := 1300.0 * 1300.0
	var self_power := combat_power()
	var candidates: Array[Node2D] = []
	if not need_blades and is_instance_valid(target) and target is EmberPlayer and target.alive and not target.in_grass:
		candidates.append(target)
	for enemy_node in game.competitive_rivals:
		if not is_instance_valid(enemy_node) or enemy_node == self or enemy_node.hp <= 0.0:
			continue
		candidates.append(enemy_node)
	for candidate in candidates:
		var distance := global_position.distance_to(candidate.global_position)
		if distance > 1300.0:
			continue
		if distance < fallback_distance:
			fallback_distance = distance
			fallback = candidate
		var candidate_power := 0.0
		var talents := 0
		var blades := 0
		var candidate_hp := 0.0
		if candidate is EmberPlayer:
			var player_target := candidate as EmberPlayer
			candidate_power = player_target.orbit_count * 12.0 + player_target.max_hp * 0.3
			talents = game.run_upgrades.size()
			blades = player_target.orbit_count
			candidate_hp = player_target.hp
		elif candidate is EmberEnemy:
			var rival_target := candidate as EmberEnemy
			candidate_power = rival_target.combat_power()
			talents = rival_target.rival_talents.size()
			blades = rival_target.rival_blade_count
			candidate_hp = rival_target.hp
		if candidate_power > self_power * 1.30:
			continue
		var score := talents * 180.0 + blades * 12.0 - candidate_hp * 2.0 - distance * 0.05
		if score > best_score:
			best_score = score
			best = candidate
	if is_instance_valid(best):
		return best
	if is_instance_valid(fallback):
		return fallback
	var best_monster: EmberEnemy = null
	var monster_distance := 700.0 * 700.0
	for enemy_node in game.enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var monster := enemy_node as EmberEnemy
		if monster == self or monster.kind == "rival" or monster.boss or monster.hp <= 0.0:
			continue
		var distance: float = global_position.distance_squared_to(monster.global_position)
		if distance < monster_distance:
			monster_distance = distance
			best_monster = monster
	return best_monster

func rival_separation() -> Vector2:
	if rival_sep_timer > 0.0:
		rival_sep_timer -= get_physics_process_delta_time()
		return rival_sep_cache
	rival_sep_timer = 0.10
	var push := Vector2.ZERO
	var rivals: Array = game.competitive_rivals if is_instance_valid(game) and game.competitive_mode else game.enemies.get_children()
	for enemy_node in rivals:
		if enemy_node == self or not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var other := enemy_node as EmberEnemy
		if other.kind != "rival" or other.hp <= 0.0:
			continue
		var offset: Vector2 = global_position - other.global_position
		var distance := offset.length()
		if distance > 0.1 and distance < 130.0:
			push += offset.normalized() * ((130.0 - distance) / 130.0)
	rival_sep_cache = push
	return push

func note_rival_hit(opponent: Node2D, amount: float) -> void:
	rival_recent_hits += 1
	rival_hit_decay = 1.4
	rival_flee_timer = 0.0
	rival_flee_from = null

func _update_rival_orbit_blades(delta: float) -> void:
	if rival_blades.is_empty():
		return
	rival_orbit_angle = fmod(rival_orbit_angle + delta * (4.5 + rival_rings * 0.6) * rival_spin_mult, TAU)
	for i in rival_blades.size():
		var ring := rival_ring_for_index(i)
		var ring_count := rival_ring_count(ring)
		var slot := rival_ring_slot(i)
		var blade_angle := rival_orbit_angle + TAU * slot / ring_count + ring * PI / ring_count
		var blade_radius := (48.0 + ring * 28.0) * rival_range_mult + rival_orbit_bonus
		if boss:
			blade_radius *= 1.35
		if rival_blade_count > 20:
			blade_radius += float(rival_blade_count - 20) * 2.2
		rival_blades[i].position = Vector2.RIGHT.rotated(blade_angle) * blade_radius
		rival_blades[i].rotation = blade_angle + rival_blade_rotation_offset

func rival_first_ring_capacity() -> int:
	if is_instance_valid(game) and is_instance_valid(game.player):
		return maxi(1, game.player.max_blades())
	return 20

func rival_ring_for_index(index: int) -> int:
	var first_cap := rival_first_ring_capacity()
	if index < first_cap:
		return 0
	if rival_rings <= 1:
		return 0
	return 1

func rival_ring_count(ring: int) -> int:
	var amount := 0
	for i in rival_blades.size():
		if rival_ring_for_index(i) == ring:
			amount += 1
	return maxi(1, amount)

func rival_ring_slot(index: int) -> int:
	var ring := rival_ring_for_index(index)
	if ring == 0:
		return index
	return index - rival_first_ring_capacity()

func apply_knockback(force: Vector2) -> void:
	if boss and boss_armor > 0.0:
		return
	knockback_velocity = (knockback_velocity + force * 3.0).limit_length(900.0)

func enable_sixth_skill() -> void:
	sixth_skill_active = true
	sixth_skill_cd = 5.0

func apply_fire_mark(duration := 6.0) -> void:
	fire_mark_time = maxf(fire_mark_time, duration)
	if is_instance_valid(game):
		game.spawn_burst(global_position + Vector2(0, -10), Color("#ff7048"), 6)

func apply_poison(dps: float, duration := 3.0) -> void:
	poison_damage = maxf(poison_damage, dps)
	poison_time = maxf(poison_time, duration)
	poison_tick = minf(poison_tick, 0.5)
	if is_instance_valid(game):
		game.spawn_burst(global_position + Vector2(0, -8), Color("#6fe37a"), 9)

func set_boss_rage_debug(value: float) -> void:
	if not boss:
		return
	boss_rage = clampf(value, 0.0, BOSS_RAGE_MAX)
	if boss_rage >= BOSS_RAGE_MAX:
		_add_boss_rage(0.0)


func _add_boss_rage(amount: float) -> void:
	boss_rage = minf(BOSS_RAGE_MAX, boss_rage + maxf(3.0, amount * 0.50))
	if boss_rage >= BOSS_RAGE_MAX:
		boss_rage = 0.0
		boss_armor = BOSS_ARMOR_TIME
		# Super armor: immune to knockback/stun, takes 50% less damage,
		# and immediately begins a dash wind-up.
		boss_dash_time = 0.0
		boss_dash_cd = 3.0
		boss_windup = _boss_rage_windup_time()
		if is_instance_valid(target):
			boss_dash_dir = (target.global_position - global_position).normalized()
		boss_dash_hit_ids.clear()
		_fire_boss_radial_volley()
		if is_instance_valid(game):
			game.spawn_burst(global_position, Color("#ffd478"), 24)
			game.shake_camera(3.0)

func _boss_rage_windup_time() -> float:
	var run_tier := 1
	if is_instance_valid(game):
		run_tier = maxi(1, int(game.get("run_tier")))
	var stage := float(maxi(0, boss_tier - 1)) + float(run_tier - 1) * 1.4
	return clampf(1.5 - stage * 0.15, 0.5, 1.5)

func take_damage(amount: float, ignite := false, crit := false, hit_sound := true, apply_stun := true) -> void:
	if hp <= 0: return
	if hit_sound and is_instance_valid(game):
		game.play_monster_hit(global_position)
	if apply_stun and kind != "rival" and not boss:
		stun_time = maxf(stun_time, 0.4)
	var rage_damage := amount
	if boss and boss_armor > 0.0:
		amount *= 0.5
	hp -= amount
	hit_flash = 0.16
	if boss and hp > 0.0:
		_add_boss_rage(rage_damage)
	_refresh_aggro()
	if ignite: burn_time = maxf(burn_time, 3.0)
	if ignite and is_instance_valid(game):
		game.spawn_burst(global_position + Vector2(0, -10), Color("#ff7048"), 7)
	game.spawn_damage_number(global_position, amount, elite or boss or crit)
	if hp <= 0:
		defeated.emit(self, xp_value)
		game.spawn_enemy_death(global_position, Color("#d76643") if not boss else Color("#f5bd63"), boss)
		queue_free()

func _draw() -> void:
	var c := Color("#f3b25b") if elite else Color("#d55b43") if not boss else Color("#ff7b45")
	var rad := 34.0 if boss else 20.0 if elite else 15.0
	if not mouse_variant:
		draw_circle(Vector2.ZERO, rad + sin(phase*4)*1.5, Color(c,0.12))
		draw_arc(Vector2.ZERO, rad, 0, TAU, 24, Color(c,0.55), 2)
	if mouse_variant and mouse_windup > 0.0:
		var dash_end := mouse_dash_dir * 111.6
		draw_line(Vector2.ZERO, dash_end, Color(1.0, 0.25, 0.12, 0.85), 4.0)
		draw_circle(dash_end, 9.0, Color(1.0, 0.25, 0.12, 0.45))
		draw_arc(dash_end, 11.0, 0, TAU, 18, Color(1.0, 0.35, 0.18, 0.85), 2.0)
	if rune_mark_time > 0.0:
		var rune_pulse := 0.5 + 0.5 * sin(phase * 8.0)
		draw_arc(Vector2.ZERO, rad + 6.0, phase * 1.8, phase * 1.8 + TAU, 28, Color(0.42, 0.92, 1.0, 0.75), 2.0)
		for i in 3:
			var a := phase * 1.5 + TAU * float(i) / 3.0
			draw_circle(Vector2.RIGHT.rotated(a) * (rad + 7.0), 2.5 + rune_pulse * 1.5, Color(0.55, 0.95, 1.0, 0.8))
	if poison_time > 0.0:
		var poison_pulse := 0.5 + 0.5 * sin(phase * 7.0)
		draw_circle(Vector2(0, -4), rad + 13.0 + poison_pulse * 5.0, Color(0.30, 0.95, 0.38, 0.20))
		for i in 5:
			var a := phase * 2.2 + TAU * float(i) / 5.0
			var p := Vector2.RIGHT.rotated(a) * (rad * 0.75)
			draw_circle(p + Vector2(0, -12 + sin(phase * 3.0 + i) * 5.0), 5.0 + poison_pulse * 3.0, Color(0.35, 1.0, 0.40, 0.48))
	if burn_time > 0.0 or fire_mark_time > 0.0:
		var fire_flicker := 0.55 + 0.45 * sin(phase * 15.0)
		draw_circle(Vector2.ZERO, rad + 9.0, Color(1.0, 0.28, 0.06, 0.20))
		for i in 6:
			var a := phase * 3.0 + TAU * float(i) / 6.0
			var p := Vector2.RIGHT.rotated(a) * (rad * 0.7)
			draw_circle(p + Vector2(0, -14 - sin(phase * 8.0 + i) * 6.0), 4.5 + fire_flicker * 3.0, Color(1.0, 0.42, 0.08, 0.72))
		draw_arc(Vector2.ZERO, rad + 7.0, 0, TAU, 28, Color(1.0, 0.42, 0.10, 0.86), 3.0)
	if marked_time > 0.0:
		var mark_alpha := clampf(marked_time / 1.5, 0.0, 1.0)
		draw_circle(Vector2(0, -rad - 18), 4.0, Color(1.0, 0.45, 0.25, 0.9 * mark_alpha))
		draw_arc(Vector2.ZERO, rad + 7.0, 0.0, TAU, 28, Color(1.0, 0.45, 0.25, 0.55 * mark_alpha), 2.0)
	if kind == "rival" or boss:
		var used_rings := 1
		for i in rival_blades.size():
			used_rings = maxi(used_rings, rival_ring_for_index(i) + 1)
		for r in used_rings:
			var ring_radius := (48.0 + r * 28.0) * rival_range_mult + rival_orbit_bonus
			if boss:
				ring_radius *= 1.35
			draw_arc(Vector2.ZERO, ring_radius, 0, TAU, 64, Color(1.0, 0.82, 0.35, 0.42), 2.0)
			draw_arc(Vector2.ZERO, ring_radius - 3.0, 0, TAU, 64, Color(1.0, 0.9, 0.55, 0.16), 1.0)
	if alert_active and observe_timer > 0.0 and not boss and kind != "rival":
		var alert_pulse := 0.5 + 0.5 * sin(phase * 12.0)
		var alert_scale := 0.78 + alert_pulse * 0.44
		var alert_size := int(25.0 * alert_scale)
		var alert_pos := Vector2(0, -rad - 38.0 + sin(phase * 10.0) * 2.5)
		var warn_color := Color("#ffd35a").lerp(Color("#ff2818"), alert_proximity)
		draw_circle(alert_pos, 11.0 * alert_scale, Color(warn_color, 0.16 + alert_pulse * 0.14))
		draw_string(ThemeDB.fallback_font, alert_pos + Vector2(-alert_size * 0.16 + 1, alert_size * 0.34 + 1), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, alert_size, Color(0.05, 0.02, 0.01, 0.95))
		draw_string(ThemeDB.fallback_font, alert_pos + Vector2(-alert_size * 0.16, alert_size * 0.34), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, alert_size, warn_color)
	if enemy_level > 1:
		draw_string(ThemeDB.fallback_font, Vector2(-14, -rad - 14), "Lv%d" % enemy_level, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#ffd9a0"))
	if boss and boss_armor > 0.0:
		var armor_pulse := 0.5 + 0.5 * sin(phase * 16.0)
		draw_arc(Vector2.ZERO, rad + 22.0, 0, TAU, 40, Color(1.0, 0.85, 0.35, 0.55 + armor_pulse * 0.35), 4.0)
		draw_circle(Vector2.ZERO, rad + 16.0, Color(1.0, 0.80, 0.30, 0.10))
	if boss and boss_windup > 0.0:
		var pulse := 0.5 + 0.5 * sin(phase * 18.0)
		draw_circle(Vector2.ZERO, rad + 18.0, Color(1.0, 0.25, 0.08, 0.10))
		draw_arc(Vector2.ZERO, rad + 18.0, 0, TAU, 32, Color(1.0, 0.35, 0.12, 0.55 + pulse * 0.35), 4.0)
		draw_line(Vector2.ZERO, boss_dash_dir * boss_dash_distance, Color(1.0, 0.4, 0.12, 0.78), 4.0)
		draw_circle(boss_dash_dir * boss_dash_distance, 10.0, Color(1.0, 0.35, 0.10, 0.30))
		draw_arc(boss_dash_dir * boss_dash_distance, 12.0, 0, TAU, 20, Color(1.0, 0.5, 0.15, 0.7), 2.0)

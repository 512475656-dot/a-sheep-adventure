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
var burn_time := 0.0
var burn_tick := 0.0
var elite := false
var boss := false
var boss_tier := 1
var boss_scale := 1.0
var boss_dash_cd := 3.0
var boss_dash_time := 0.0
var boss_windup := 0.0
var boss_dash_dir := Vector2.ZERO
var phase := 0.0
var sprite: Sprite2D
var flash_sprite: Sprite2D
var rival_blades: Array[Sprite2D] = []
var rival_blade_count := 2
var rival_rings := 1
var rival_volley := 1
var rival_interval := 2.6
var rival_orbit_angle := 0.0
var rival_blade_cd := 0.0
var hit_flash := 0.0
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
		rival_rings = clampi(1 + int((power - 1.0) / 1.5), 1, 3)
		rival_volley = clampi(1 + int((power - 1.0) * 0.8), 1, 5)
		rival_interval = maxf(0.9, 2.6 - (power - 1.0) * 0.35)
	if elite:
		max_hp *= 2.2; damage *= 1.35; speed *= 1.08; xp_value *= 3
	enemy_level = 1 + int(maxf(0.0, difficulty - 1.0) * 6.0)
	max_hp *= difficulty
	damage *= damage_scale
	if boss:
		max_hp = 620.0 * pow(difficulty, 0.7)
		damage = minf(damage, 24.0)
	xp_value = int(xp_value * (1.0 + (enemy_level - 1) * 0.08))
	hp = max_hp

func _ready() -> void:
	collision_layer = 2; collision_mask = 1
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
	if kind == "rival":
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

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.alive: return
	update_hit_feedback(delta)
	phase += delta; attack_cd=maxf(0,attack_cd-delta); ranged_cd=maxf(0,ranged_cd-delta); touch_cd=maxf(0,touch_cd-delta)
	if burn_time > 0:
		burn_time -= delta; burn_tick -= delta
		if burn_tick <= 0:
			burn_tick = 0.5
			take_damage(4.0, false)
	var to_target := target.global_position - global_position; var dist := to_target.length(); var dir := to_target.normalized()
	match kind:
		"chaser": velocity = dir * speed
		"tank": velocity = dir * speed
		"shooter":
			velocity = (dir if dist > 330 else -dir if dist < 210 else dir.orthogonal() * sin(phase * 2.0)) * speed
			if ranged_cd <= 0 and dist < 540:
				ranged_cd = 1.65
				game.spawn_enemy_projectile(global_position, dir, damage, 260.0, enemy_level)
		"rival":
			var pickup_target: Node2D = game.nearest_weapon_pickup(global_position)
			if is_instance_valid(pickup_target) and global_position.distance_to(pickup_target.global_position) < 360.0:
				velocity = (pickup_target.global_position - global_position).normalized() * speed
			else:
				velocity = (dir if dist > 340 else -dir if dist < 220 else dir.orthogonal()) * speed
			rival_orbit_angle = fmod(rival_orbit_angle + delta * (2.0 + rival_rings * 0.4), TAU)
			for i in rival_blades.size():
				var ring := i % rival_rings
				var ring_count := rival_ring_count(ring)
				var slot := rival_ring_slot(i)
				var blade_angle := rival_orbit_angle + TAU * slot / ring_count + ring * PI / ring_count
				var blade_radius := 48.0 + ring * 28.0
				rival_blades[i].position = Vector2.RIGHT.rotated(blade_angle) * blade_radius
				rival_blades[i].rotation = blade_angle + PI * 0.25
			if ranged_cd <= 0:
				ranged_cd = rival_interval
				for j in rival_volley:
					var offset_angle := (j - (rival_volley - 1) * 0.5) * 0.18
					game.cast_hostile_spirit_sword(global_position, damage * 0.9, offset_angle)
			rival_blade_cd = maxf(0.0, rival_blade_cd - delta)
			if rival_blade_cd <= 0.0 and is_instance_valid(target) and target.alive:
				for i in rival_blades.size():
					var blade_world := global_position + rival_blades[i].position
					if blade_world.distance_to(target.global_position) < 26.0:
						target.take_damage(damage * 0.5, blade_world)
						rival_blade_cd = 0.65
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
				velocity = boss_dash_dir * 760.0
			else:
				velocity = dir * speed if dist > 190 else dir.orthogonal() * speed
				if boss_tier >= 2 and boss_dash_cd <= 0.0 and dist > 140.0:
					boss_dash_cd = maxf(1.8, 4.4 - boss_tier * 0.35)
					boss_windup = 0.55
					boss_dash_dir = dir
					game.spawn_burst(global_position, Color("#ffd45a"), 10)
			if ranged_cd <= 0:
				ranged_cd = 1.4 if hp > max_hp * 0.5 else 0.9
				var count := (10 if hp > max_hp * 0.5 else 16) + boss_tier * 2
				for i in count:
					game.spawn_enemy_projectile(global_position, Vector2.RIGHT.rotated(TAU * i / count + phase * 0.3), damage * 0.55, 210.0, enemy_level)
				game.spawn_burst(global_position, Color("#ff7048"), 18)
	move_and_slide()
	if dist < (38.0 * boss_scale if boss else 27) and touch_cd <= 0:
		touch_cd = 1.6 if kind == "rival" else 0.75
		target.take_damage(damage, global_position)
		if kind == "rival":
			game.on_rival_contact()
	if sprite: sprite.flip_h = dir.x < 0
	if flash_sprite: flash_sprite.flip_h = sprite.flip_h
	queue_redraw()

func _create_rival_blade_sprite() -> void:
	var rival_blade := Sprite2D.new()
	rival_blade.texture = load("res://tiles/short_sword_01.png")
	rival_blade.scale = Vector2(0.42, 0.42)
	rival_blade.modulate = Color("#ff9a8a")
	rival_blade.z_index = 2
	add_child(rival_blade)
	rival_blades.append(rival_blade)

func add_rival_blade() -> void:
	if rival_blade_count >= 24:
		return
	rival_blade_count += 1
	_create_rival_blade_sprite()
	if rival_blade_count >= 9 and rival_rings < 2:
		rival_rings = 2
	if rival_blade_count >= 15 and rival_rings < 3:
		rival_rings = 3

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

func take_damage(amount: float, ignite := false, crit := false) -> void:
	if hp <= 0: return
	hp -= amount
	hit_flash = 0.16
	if ignite: burn_time = maxf(burn_time, 3.0)
	game.spawn_damage_number(global_position, amount, elite or boss or crit)
	if hp <= 0:
		defeated.emit(self, xp_value)
		game.spawn_burst(global_position, Color("#d76643") if not boss else Color("#f5bd63"), 18 if boss else 7)
		queue_free()

func _draw() -> void:
	var c := Color("#f3b25b") if elite else Color("#d55b43") if not boss else Color("#ff7b45")
	var rad := 34.0 if boss else 20.0 if elite else 15.0
	draw_circle(Vector2.ZERO, rad + sin(phase*4)*1.5, Color(c,0.12))
	draw_arc(Vector2.ZERO, rad, 0, TAU, 24, Color(c,0.55), 2)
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

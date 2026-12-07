extends CharacterBody2D
class_name EmberPlayer

signal died
signal hp_changed(current: float, maximum: float)
signal dash_changed(value: float)
signal ability_changed(value: float)
signal weapon_changed(weapon: WeaponData, slot: int)
signal blades_changed(count: int, rings: int)
signal spirit_changed(count: int, interval: float)

var max_hp := 100.0
var hp := 100.0
var speed := 255.0
var damage_multiplier := 1.0
var orbit_damage_mult := 1.0
var crit_damage_mult := 1.8
var attack_speed_multiplier := 1.0
var crit_chance := 0.08
var multishot := 2
var projectile_damage_mult := 1.0
var attack_range_mult := 1.0
var blade_size_mult := 1.0
var level_damage_mult := 1.0
var pierce := 0
var burn := false
var lifesteal := 0.0
var orbit_count := 2
var orbit_rings := 1
var blade_strength_max := 30.0
var blade_strengths: Array[float] = []
var sword_spirit_unlocked := false
var spirit_count := 1
var spirit_interval := 3.5
var spirit_timer := 1.5
var spirit_damage_mult := 1.0
var blade_knockback := 0.0
const SPIRIT_BASE_DAMAGE := 24.0
const HERO_TEXTURE = preload("res://assets/player/hero.png")
var alive := true
var invulnerable := 0.0
var dash_cd := 0.0
var ability_cd := 0.0
var attack_cd := 0.0
var dash_time := 0.0
var dash_dir := Vector2.RIGHT
var aim_dir := Vector2.RIGHT
var game: Node
var body_sprite: Sprite2D
var flash_sprite: Sprite2D
var flash_time := 0.0
var knockback := Vector2.ZERO
var weapon_sprite: Sprite2D
var blade_container: Node2D
var blade_sprites: Array[Sprite2D] = []
var blade_texture: Texture2D
var glow_phase := 0.0
var current_slot := 0
var weapons: Array[WeaponData] = []
var orbit_angle := 0.0
var orbit_radius := 86.0
var orbit_speed := 3.0
var dash_cd_mult := 1.0
const DASH_BASE_CD := 0.82
const ABILITY_BASE_CD := 6.0

func setup(owner_game: Node) -> void:
	game = owner_game

func _ready() -> void:
	collision_layer = 1
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13
	shape.shape = circle
	add_child(shape)
	body_sprite = Sprite2D.new()
	var hero_texture = HERO_TEXTURE
	if hero_texture:
		body_sprite.texture = hero_texture
		body_sprite.scale = Vector2(0.252, 0.252)
	add_child(body_sprite)
	flash_sprite = Sprite2D.new()
	flash_sprite.texture = hero_texture
	flash_sprite.scale = Vector2(0.252, 0.252)
	flash_sprite.visible = false
	flash_sprite.z_index = 1
	var flash_shader := Shader.new()
	flash_shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 tex = texture(TEXTURE, UV);\n\tCOLOR = vec4(1.0, 1.0, 1.0, tex.a);\n}\n"
	var flash_material := ShaderMaterial.new()
	flash_material.shader = flash_shader
	flash_sprite.material = flash_material
	add_child(flash_sprite)
	weapon_sprite = Sprite2D.new()
	weapon_sprite.position = Vector2(22, -2)
	weapon_sprite.scale = Vector2(0.5, 0.5)
	weapon_sprite.z_index = 2
	add_child(weapon_sprite)
	blade_container = Node2D.new()
	blade_container.z_index = 3
	add_child(blade_container)
	blade_texture = load("res://tiles/short_sword_01.png")
	create_loadout()
	equip_weapon(0)
	for i in orbit_count:
		_add_blade_sprite()
	blades_changed.emit(orbit_count, orbit_rings)
	queue_redraw()

func create_loadout() -> void:
	weapons = [
		WeaponData.make_ranged("ember_bow", "弧光战弓", "res://tiles/bow_loaded_01.png", 20.0, 4.0, 690.0, Color("#ee8a58")),
		WeaponData.make_melee("short_sword", "余烬短剑", "res://tiles/short_sword_01.png", 28.0, 3.2, 76.0, 105.0, 135.0, Color("#f0bd63")),
		WeaponData.make_melee("katana", "裂风太刀", "res://tiles/katana_01.png", 42.0, 1.85, 105.0, 82.0, 190.0, Color("#70dfc8"))
	]

func equip_weapon(slot: int) -> void:
	if slot < 0 or slot >= weapons.size():
		return
	current_slot = slot
	var weapon := get_weapon()
	var texture = load(weapon.icon_path)
	if texture:
		weapon_sprite.texture = texture
	weapon_sprite.modulate = weapon.tint
	weapon_changed.emit(weapon, current_slot)
	game.spawn_burst(global_position, weapon.tint, 10)

func get_weapon() -> WeaponData:
	return weapons[current_slot]

func _add_blade_sprite() -> void:
	var blade := Sprite2D.new()
	blade.texture = blade_texture
	blade.scale = Vector2(0.66, 0.66)
	blade.z_index = 4
	blade_container.add_child(blade)
	blade_sprites.append(blade)
	blade_strengths.append(blade_strength_max)

func add_blade() -> void:
	orbit_count = mini(24, orbit_count + 1)
	if blade_sprites.size() < orbit_count:
		_add_blade_sprite()
	blades_changed.emit(orbit_count, orbit_rings)
	spawn_ring()

func remove_blades(amount: int) -> int:
	var lost := mini(amount, orbit_count)
	orbit_count -= lost
	while blade_sprites.size() > orbit_count:
		var blade: Sprite2D = blade_sprites.pop_back()
		if not blade_strengths.is_empty():
			blade_strengths.pop_back()
		if is_instance_valid(blade):
			blade.queue_free()
	blades_changed.emit(orbit_count, orbit_rings)
	return lost

func remove_blade_at(index: int) -> void:
	if index < 0 or index >= blade_sprites.size():
		return
	orbit_count = maxi(0, orbit_count - 1)
	var blade: Sprite2D = blade_sprites[index]
	blade_sprites.remove_at(index)
	if index < blade_strengths.size():
		blade_strengths.remove_at(index)
	if is_instance_valid(blade):
		blade.queue_free()
	blades_changed.emit(orbit_count, orbit_rings)

func damage_blade(index: int, amount: float) -> bool:
	if index < 0 or index >= blade_strengths.size():
		return false
	if blade_strengths[index] <= 0.0:
		return false
	blade_strengths[index] -= amount
	return blade_strengths[index] <= 0.0

func average_blade_strength() -> float:
	if blade_strengths.is_empty():
		return 0.0
	var total := 0.0
	for strength in blade_strengths:
		total += strength
	return total / float(blade_strengths.size())

func has_blades() -> bool:
	return orbit_count > 0

func ring_radius(ring: int) -> float:
	return orbit_radius - 22.0 + ring * 34.0

func blade_ring(index: int) -> int:
	return index % maxi(1, orbit_rings)

func blades_in_ring(ring: int) -> int:
	var amount := 0
	for i in orbit_count:
		if i % maxi(1, orbit_rings) == ring:
			amount += 1
	return maxi(1, amount)

func blade_slot_in_ring(index: int) -> int:
	var ring := blade_ring(index)
	var slot := 0
	for i in index:
		if i % maxi(1, orbit_rings) == ring:
			slot += 1
	return slot

func blade_position(index: int) -> Vector2:
	var ring := blade_ring(index)
	var count := blades_in_ring(ring)
	var slot := blade_slot_in_ring(index)
	var angle := orbit_angle + TAU * slot / count + ring * PI / count
	return global_position + Vector2.RIGHT.rotated(angle) * ring_radius(ring)

func spawn_ring() -> void:
	var ring := BladeRing.new()
	ring.setup(global_position, Color("#f0bd63"))
	get_parent().add_child(ring)

func update_hit_feedback(delta: float) -> void:
	if flash_time > 0.0:
		flash_time = maxf(0.0, flash_time - delta)
		if flash_sprite:
			flash_sprite.visible = true
			flash_sprite.modulate.a = clampf(flash_time / 0.22, 0.0, 1.0)
			flash_sprite.flip_h = body_sprite.flip_h
	else:
		if flash_sprite:
			flash_sprite.visible = false
	global_position += knockback * delta
	knockback = knockback.move_toward(Vector2.ZERO, 1650.0 * delta)

func _physics_process(delta: float) -> void:
	if not alive:
		return
	invulnerable = maxf(0.0, invulnerable - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	ability_cd = maxf(0.0, ability_cd - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	glow_phase += delta
	update_hit_feedback(delta)
	if sword_spirit_unlocked:
		spirit_timer -= delta
		if spirit_timer <= 0.0:
			spirit_timer = spirit_interval
			game.cast_spirit_swords(spirit_count, SPIRIT_BASE_DAMAGE * damage_multiplier * spirit_damage_mult * level_damage_mult)
	if Input.is_action_just_pressed("weapon_1"):
		equip_weapon(0)
	elif Input.is_action_just_pressed("weapon_2"):
		equip_weapon(1)
	elif Input.is_action_just_pressed("weapon_3"):
		equip_weapon(2)
	if dash_time > 0:
		dash_time -= delta
		velocity = dash_dir * 720.0
		move_and_slide()
		update_blades()
		queue_redraw()
		return
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = movement * speed
	var mouse_delta := get_global_mouse_position() - global_position
	if mouse_delta.length() > 5:
		aim_dir = mouse_delta.normalized()
	if Input.is_action_just_pressed("dash") and dash_cd <= 0:
		dash_dir = movement.normalized() if movement.length() > 0.1 else aim_dir
		dash_time = 0.16
		dash_cd = DASH_BASE_CD * dash_cd_mult
		invulnerable = 0.24
		game.spawn_burst(global_position, Color("#57d6be"), 12)
	if attack_cd <= 0:
		attack()
	if Input.is_action_just_pressed("ability") and ability_cd <= 0:
		ability_cd = ABILITY_BASE_CD
		game.player_nova(global_position, get_weapon().base_damage * damage_multiplier * 1.8)
		invulnerable = 0.35
	move_and_slide()
	body_sprite.flip_h = aim_dir.x > 0
	weapon_sprite.position = aim_dir * 23.0
	weapon_sprite.rotation = aim_dir.angle()
	weapon_sprite.flip_v = aim_dir.x < 0
	update_blades()
	dash_changed.emit(get_dash_ratio())
	ability_changed.emit(get_ability_ratio())
	queue_redraw()

func get_dash_ratio() -> float:
	return clampf(1.0 - dash_cd / (DASH_BASE_CD * dash_cd_mult), 0.0, 1.0)

func get_ability_ratio() -> float:
	return clampf(1.0 - ability_cd / ABILITY_BASE_CD, 0.0, 1.0)

func update_blades() -> void:
	orbit_angle = fmod(orbit_angle + get_physics_process_delta_time() * orbit_speed, TAU)
	for i in blade_sprites.size():
		var blade := blade_sprites[i]
		if i >= orbit_count:
			blade.visible = false
			continue
		blade.visible = true
		blade.scale = Vector2(0.66, 0.66) * blade_size_mult
		var ring := blade_ring(i)
		var count := blades_in_ring(ring)
		var slot := blade_slot_in_ring(i)
		var angle := orbit_angle + TAU * slot / count + ring * PI / count
		blade.position = Vector2.RIGHT.rotated(angle) * ring_radius(ring)
		blade.rotation = angle + PI * 0.25
		var ratio := 1.0
		if i < blade_strengths.size():
			ratio = clampf(blade_strengths[i] / blade_strength_max, 0.0, 1.0)
		blade.modulate = Color(1.0, 0.55 + 0.45 * ratio, 0.45 + 0.4 * ratio)

func attack() -> void:
	var weapon := get_weapon()
	var base_interval := 1.0 / (weapon.attack_rate * attack_speed_multiplier)
	if weapon.weapon_type == WeaponData.WeaponType.MELEE:
		attack_cd = base_interval
		game.perform_melee_attack(global_position, aim_dir, weapon.base_damage * damage_multiplier * level_damage_mult, weapon.range_value * attack_range_mult, weapon.arc_degrees, weapon.knockback, weapon.tint, burn)
	else:
		attack_cd = base_interval / maxf(1.0, float(multishot))
		game.spawn_player_projectile(global_position + aim_dir * 22.0, aim_dir, weapon.base_damage * damage_multiplier * projectile_damage_mult * level_damage_mult, weapon.projectile_speed, pierce, burn, attack_range_mult)
		game.spawn_burst(global_position + aim_dir * 20.0, weapon.tint, 4)

func take_damage(amount: float, source := Vector2.INF) -> void:
	if not alive or invulnerable > 0:
		return
	hp = maxf(0.0, hp - amount)
	invulnerable = 0.52
	flash_time = 0.22
	if source != Vector2.INF and source.distance_to(global_position) > 1.0:
		knockback = (global_position - source).normalized() * 430.0
	hp_changed.emit(hp, max_hp)
	game.hit_flash(global_position, Color("#ff6b4d"))
	game.shake_camera(4.0)
	if hp <= 0:
		alive = false
		died.emit()

func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)

func apply_level_bonus() -> void:
	level_damage_mult *= 1.05
	max_hp += 6.0
	hp = minf(max_hp, hp + 6.0)
	hp_changed.emit(hp, max_hp)

func apply_upgrade(id: String) -> void:
	match id:
		"rapid":
			attack_speed_multiplier *= 1.24
			orbit_speed *= 1.08
		"power":
			damage_multiplier *= 1.28
		"blade_power":
			orbit_damage_mult *= 1.25
		"blade_crit":
			crit_chance = minf(0.6, crit_chance + 0.10)
		"blade_strength":
			blade_strength_max *= 1.35
			for i in blade_strengths.size():
				blade_strengths[i] = blade_strength_max
		"multishot":
			multishot = mini(8, multishot + 1)
			damage_multiplier *= 0.94
		"multi_fan":
			multishot = mini(8, multishot + 2)
			projectile_damage_mult *= 0.90
		"multi_storm":
			multishot = mini(8, multishot + 3)
			projectile_damage_mult *= 0.82
		"multi_precise":
			multishot = mini(8, multishot + 1)
			projectile_damage_mult *= 1.10
		"pierce":
			pierce += 1
		"burn":
			burn = true
		"vitality":
			max_hp += 25
			hp += 25
			hp_changed.emit(hp, max_hp)
		"agility":
			dash_cd_mult = maxf(0.55, dash_cd_mult * 0.88)
		"range_up":
			attack_range_mult *= 1.2
		"blade_size":
			blade_size_mult *= 1.2
			for blade in blade_sprites:
				blade.scale = Vector2(0.66, 0.66) * blade_size_mult
		"swift":
			speed += 35.0
		"spin":
			orbit_speed *= 1.25
		"leech":
			lifesteal += 0.025
		"orbit":
			add_blade()
		"orbit_double":
			var orbit_target := mini(24, orbit_count * 2)
			while orbit_count < orbit_target:
				add_blade()
		"spirit_double":
			spirit_count = mini(10, spirit_count * 2)
			spirit_changed.emit(spirit_count, spirit_interval)
		"outer_ring":
			orbit_rings = mini(2, orbit_rings + 1)
			blades_changed.emit(orbit_count, orbit_rings)
		"sword_spirit":
			sword_spirit_unlocked = true
			spirit_timer = minf(spirit_timer, 1.0)
			spirit_changed.emit(spirit_count, spirit_interval)
		"spirit_count":
			spirit_count = mini(10, spirit_count + 1)
			spirit_changed.emit(spirit_count, spirit_interval)
		"spirit_rate":
			spirit_interval = maxf(0.55, spirit_interval / 1.25)
			spirit_changed.emit(spirit_count, spirit_interval)
		"spirit_power":
			spirit_damage_mult *= 1.3
		"impact":
			blade_knockback = 56.0

func _draw() -> void:
	var c := Color("#57d6be") if invulnerable <= 0 else Color("#e7fff9")
	draw_circle(Vector2.ZERO, 18 + sin(glow_phase * 5.0) * 1.5, Color(c, 0.12))
	draw_arc(Vector2.ZERO, 17, 0, TAU, 24, Color(c, 0.45), 2)
	draw_line(Vector2.ZERO, aim_dir * 27, Color(get_weapon().tint, 0.55), 2)
	for ring in orbit_rings:
		draw_arc(Vector2.ZERO, ring_radius(ring), 0, TAU, 48, Color(0.94, 0.74, 0.39, 0.10 - ring * 0.02), 1.4)

class BladeRing extends Node2D:
	var life := 0.4
	var tint := Color.WHITE
	func setup(pos: Vector2, color: Color) -> void:
		global_position = pos
		tint = color
	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0:
			queue_free()
	func _draw() -> void:
		var progress := 1.0 - life / 0.4
		draw_arc(Vector2.ZERO, 20.0 + progress * 55.0, 0, TAU, 32, Color(tint, life / 0.4), 3.0)

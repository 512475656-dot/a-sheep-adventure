extends CharacterBody2D
class_name EmberPlayer

signal died
signal hp_changed(current: float, maximum: float)
signal dash_changed(value: float)
signal ability_changed(value: float)
signal weapon_changed(weapon: WeaponData, slot: int)
signal blades_changed(count: int, rings: int)
signal scabbard_changed(stored: int, capacity: int)
signal spirit_changed(count: int, interval: float)

var max_hp := 100.0
var hp := 100.0
var revive_charges := 0
var speed := 280.5
var damage_multiplier := 1.0
var orbit_damage_mult := 1.0
var crit_damage_mult := 1.8
var attack_speed_multiplier := 1.0
var crit_chance := 0.10
var multishot := 2
var projectile_damage_mult := 1.0
var attack_range_mult := 1.0
var blade_size_mult := 1.0
var spirit_size_mult := 1.2
var blade_size_stacks := 0
var magnet_bonus_m := 0.0
var kill_damage_enabled := false
var kill_spin_enabled := false
var kill_speed_enabled := false
var kill_damage_per_kill := 0.0
var kill_spin_per_kill := 0.0
var kill_speed_per_kill := 0.0
var dash_thunder_power := 1
var flame_talent := false
var wind_talent := false
var thunder_talent := false
var crit_thunder_talent := false
var spirit_thunder_talent := false
var poison_thunder_talent := false
var lightning_damage_mult := 1.0
var dash_thunder_talent := false
var death_explosion := false
var chain_lightning_level := 0
var lightning_chance_bonus := 0.0
var level_damage_mult := 1.0
var pierce := 0
var burn := false
var lifesteal := 0.0
var damage_reduction := 0.0
var dash_spin_bonus := 0.0
var weapon_id := ""
var weapon_poison := false
var weapon_fire := false
var weapon_level := 1
var fire_mark_crit_bonus := 0.0
var fire_mark_damage_bonus := 0.0
var weapon_poison_duration := 5.0
var spirit_bounces := 0
var orbit_count := 2
var orbit_rings := 1
var scabbard_bonus := 0
var scabbard_stored := 0
var scabbard_refill_active := false
var scabbard_auto_interval := 0.0
var scabbard_auto_timer := 0.0
var scabbard_refill_cd := 0.0
var orbit_range_stacks := 0
var orbit_radius_stacks := 0
var orbit_range_mult := 1.0
var blade_strength_max := 30.0
var blade_strengths: Array[float] = []
var sword_spirit_unlocked := true
var spirit_count := 1
var spirit_double_stacks := 0
var spirit_interval := 3.5
var spirit_timer := 1.5
var spirit_cd_reduction := 0.0
var spirit_damage_mult := 1.0
var blade_knockback := 0.0
const SPIRIT_BASE_DAMAGE := 24.0
const RUNE_MAX_CHARGE := 1.0
const RUNE_MIN_CHARGE := 0.5
const HERO_TEXTURE = preload("res://assets/player/inside_male.png")
const BLADES_PER_RING := [20, 30]
const BLADE_VISUAL_CAP := 3.05
const BLADE_BASE_SCALE := 0.8712
const MAX_BLADES := 180
var alive := true
var in_grass := false
var invulnerable := 0.0
var dash_cd := 0.0          # time left until the next dash charge comes back
var dash_extra_max := 0     # bonus dash charges granted by talents
var dash_charges := 1       # dash charges currently available (1 base + bonuses)
var dash_trail_enabled := false
var dash_afterimage_enabled := true
var dash_speed_mult := 1.0
var dash_distance_stacks := 0
var dash_afterimage_timer := 0.0
var dash_blade_ghost_timer := 0.0
var ability_cd := 0.0
var attack_cd := 0.0
var charging := false
var charge_time := 0.0
var rune_charges := 2
var rune_max_charges := 2
var rune_recharge := 0.0
var rune_poison_mode := false
var rune_mark_enabled := false
var rune_mark_damage_bonus := 0.0
var rune_pierce := false
var rune_shock := false
var rune_thunder := false
var dash_time := 0.0
var dash_dir := Vector2.RIGHT
var aim_dir := Vector2.RIGHT
var facing := 1
var game: Node
var body_sprite: Sprite2D
var flash_sprite: Sprite2D
var flash_material: ShaderMaterial
var flash_time := 0.0
var flash_tint := Color.WHITE
var knockback := Vector2.ZERO
var orbit_recoil_cd := 0.0
var weapon_sprite: Sprite2D
var blade_container: Node2D
var blade_sprites: Array[Sprite2D] = []
var blade_texture: Texture2D
var orbit_weapon_id := "thunder"
var orbit_weapon_name := "雷鸣剑"
var orbit_weapon_tint := Color("#7fc8ff")
var blade_rotation_offset := PI * 0.25
var glow_phase := 0.0
var current_slot := 0
var weapons: Array[WeaponData] = []
var orbit_angle := 0.0
var orbit_radius := 86.0
var orbit_radius_bonus := 0.0
var orbit_speed := 3.3
var dash_cd_mult := 1.0
var dash_cd_reduction := 0.0
var hunter_mark_enabled := false
var hunter_crit_bonus := 0.0
const DASH_BASE_CD := 1.0
const ABILITY_BASE_CD := 6.0

func setup(owner_game: Node) -> void:
	game = owner_game

func _ready() -> void:
	collision_layer = 1
	collision_mask = 2
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13
	shape.shape = circle
	add_child(shape)
	body_sprite = Sprite2D.new()
	body_sprite.z_index = 20
	var hero_texture = HERO_TEXTURE
	var inside_skin := "male"
	if is_instance_valid(game) and is_instance_valid(game.state):
		inside_skin = str(game.state.inside_skin)
	var chosen_inside := load("res://assets/player/inside_%s.png" % inside_skin)
	if chosen_inside:
		hero_texture = chosen_inside
	var hero_scale := 0.252
	if hero_texture:
		hero_scale = 56.0 / maxf(1.0, float(hero_texture.get_height()))
		body_sprite.texture = hero_texture
		body_sprite.scale = Vector2(hero_scale, hero_scale)
	add_child(body_sprite)
	flash_sprite = Sprite2D.new()
	flash_sprite.texture = hero_texture
	flash_sprite.scale = Vector2(hero_scale, hero_scale)
	flash_sprite.visible = false
	flash_sprite.z_index = 21
	var flash_shader := Shader.new()
	flash_shader.code = "shader_type canvas_item;\nuniform vec4 flash_color : source_color = vec4(1.0);\nvoid fragment() {\n\tvec4 tex = texture(TEXTURE, UV);\n\tCOLOR = vec4(flash_color.rgb, tex.a);\n}\n"
	flash_material = ShaderMaterial.new()
	flash_material.shader = flash_shader
	flash_sprite.material = flash_material
	add_child(flash_sprite)
	weapon_sprite = Sprite2D.new()
	weapon_sprite.position = Vector2(22, -2)
	weapon_sprite.scale = Vector2(0.5, 0.5)
	weapon_sprite.z_index = 22
	weapon_sprite.visible = false
	add_child(weapon_sprite)
	blade_container = Node2D.new()
	blade_container.z_index = 3
	add_child(blade_container)
	blade_texture = load("res://tiles/tanto_01.png")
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
	blade.modulate = orbit_weapon_tint
	blade.scale = Vector2(BLADE_BASE_SCALE, BLADE_BASE_SCALE) * blade_visual_scale()
	blade.z_index = 4
	blade_container.add_child(blade)
	blade_sprites.append(blade)
	blade_strengths.append(blade_strength_max)

func set_orbit_weapon(id: String) -> void:
	match id:
		"flame":
			orbit_weapon_id = "flame"
			orbit_weapon_name = "灼焰剑"
			orbit_weapon_tint = Color("#ff7048")
			blade_texture = load("res://tiles/long_sword_01.png")
			blade_rotation_offset = PI * 0.25
		"wind":
			orbit_weapon_id = "wind"
			orbit_weapon_name = "风剑"
			orbit_weapon_tint = Color.WHITE
			blade_texture = load("res://tiles/weapons/ink_verdant_blade.png")
			blade_rotation_offset = PI * 0.5
		"thunder":
			orbit_weapon_id = "thunder"
			orbit_weapon_name = "雷剑"
			orbit_weapon_tint = Color.WHITE
			blade_texture = load("res://tiles/weapons/lei.png")
			blade_rotation_offset = PI * 0.5
		"dragon":
			orbit_weapon_id = "dragon"
			orbit_weapon_name = "青龙刀"
			orbit_weapon_tint = Color.WHITE
			blade_texture = load("res://tiles/weapons/ink_blood_blade.png")
			blade_rotation_offset = PI * 0.5
		"fire":
			orbit_weapon_id = "fire"
			orbit_weapon_name = "火剑"
			orbit_weapon_tint = Color.WHITE
			blade_texture = load("res://tiles/weapons/ink_flame_blade.png")
			blade_rotation_offset = PI * 0.5
		"poison":
			orbit_weapon_id = "poison"
			orbit_weapon_name = "毒剑"
			orbit_weapon_tint = Color.WHITE
			blade_texture = load("res://tiles/weapons/ink_thorn_blade.png")
			blade_rotation_offset = PI * 0.5
		_:
			orbit_weapon_id = "default"
			orbit_weapon_name = "多宝"
			orbit_weapon_tint = Color.WHITE
			blade_texture = load("res://tiles/weapons/ink_obsidian_blade.png")
			blade_rotation_offset = PI * 0.5
	for blade in blade_sprites:
		if is_instance_valid(blade):
			blade.texture = blade_texture
			blade.modulate = orbit_weapon_tint
	if is_instance_valid(game) and is_instance_valid(game.hud):
		game.hud.set_orbit_weapon_name(orbit_weapon_name, orbit_weapon_tint)
	queue_redraw()

func add_blade() -> void:
	if orbit_count >= max_blades():
		if scabbard_stored < scabbard_capacity():
			scabbard_stored += 1
			scabbard_changed.emit(scabbard_stored, scabbard_capacity())
		return
	orbit_count += 1
	if blade_sprites.size() < orbit_count:
		_add_blade_sprite()
	blades_changed.emit(orbit_count, orbit_rings)
	spawn_ring()

func scabbard_capacity() -> int:
	return mini(50, 10 + scabbard_bonus)

func add_blade_to_scabbard() -> void:
	if scabbard_stored >= scabbard_capacity():
		return
	scabbard_stored += 1
	scabbard_changed.emit(scabbard_stored, scabbard_capacity())
	_try_scabbard_refill()

func scabbard_slot_position(index: int) -> Vector2:
	var count := maxi(1, orbit_count + 1)
	var ring := blade_ring(index)
	var slot := blade_slot_in_ring(index)
	var angle := orbit_angle + TAU * slot / count + ring * PI / count
	return global_position + Vector2.RIGHT.rotated(angle) * ring_radius(ring)

func _try_scabbard_refill() -> void:
	if scabbard_refill_active or scabbard_refill_cd > 0.0 or scabbard_stored <= 0:
		return
	if orbit_count >= max_blades() or not alive or not is_instance_valid(game):
		return
	scabbard_stored -= 1
	scabbard_changed.emit(scabbard_stored, scabbard_capacity())
	scabbard_refill_active = true
	scabbard_refill_cd = 0.55
	var effect := ScabbardFlyEffect.new()
	effect.setup(game, self, blade_texture, orbit_weapon_tint, BLADE_BASE_SCALE * blade_visual_scale(), orbit_count, blade_rotation_offset)
	game.effects.add_child(effect)

func complete_scabbard_refill() -> void:
	scabbard_refill_active = false
	if orbit_count < max_blades():
		orbit_count += 1
		if blade_sprites.size() < orbit_count:
			_add_blade_sprite()
		blades_changed.emit(orbit_count, orbit_rings)
		spawn_ring()
	_try_scabbard_refill()

func max_blades() -> int:
	var total := 0
	for r in orbit_rings:
		total += ring_capacity(r)
	return maxi(1, total - 5)

func ring_capacity(ring: int) -> int:
	if is_instance_valid(game) and game.competitive_mode:
		return 80
	var base := int(BLADES_PER_RING[clampi(ring, 0, BLADES_PER_RING.size() - 1)])
	return ceili(float(base) * orbit_range_mult)

func max_potential_blades() -> int:
	var total := 0
	for base in BLADES_PER_RING:
		total += ceili(float(base) * 1.25)
	return total

func blade_visual_scale() -> float:
	return minf(blade_size_mult, BLADE_VISUAL_CAP)

func register_kill() -> void:
	if kill_damage_enabled:
		damage_multiplier *= 1.0 + kill_damage_per_kill
	if kill_spin_enabled:
		orbit_speed *= 1.0 + kill_spin_per_kill
	if kill_speed_enabled:
		speed *= 1.0 + kill_speed_per_kill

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
	_try_scabbard_refill()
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
	_try_scabbard_refill()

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
	var radius := (orbit_radius - 22.0 + ring * 34.0) * orbit_range_mult
	radius += orbit_radius_bonus
	return radius

func blade_ring(index: int) -> int:
	var start := 0
	for r in orbit_rings:
		var cap := ring_capacity(r)
		if index < start + cap:
			return r
		start += cap
	return maxi(0, orbit_rings - 1)

func blades_in_ring(ring: int) -> int:
	var start := 0
	for r in ring:
		start += ring_capacity(r)
	return clampi(orbit_count - start, 0, ring_capacity(ring))

func blade_slot_in_ring(index: int) -> int:
	var ring := blade_ring(index)
	var start := 0
	for r in ring:
		start += ring_capacity(r)
	return index - start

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
			flash_sprite.modulate = Color(flash_tint.r, flash_tint.g, flash_tint.b, clampf(flash_time / 0.22, 0.0, 1.0))
			flash_sprite.flip_h = body_sprite.flip_h
		if body_sprite:
			body_sprite.modulate = Color(1.0, 0.30, 0.26) if flash_tint != Color.WHITE else Color.WHITE
	else:
		if flash_sprite:
			flash_sprite.visible = false
		if body_sprite:
			body_sprite.modulate = Color.WHITE
	global_position += knockback * delta
	knockback = knockback.move_toward(Vector2.ZERO, 1650.0 * delta)
	orbit_recoil_cd = maxf(0.0, orbit_recoil_cd - delta)

func _physics_process(delta: float) -> void:
	if not alive:
		return
	scabbard_refill_cd = maxf(0.0, scabbard_refill_cd - delta)
	if not scabbard_refill_active and scabbard_stored > 0:
		_try_scabbard_refill()
	invulnerable = maxf(0.0, invulnerable - delta)
	_tick_dash_charges(delta)
	ability_cd = maxf(0.0, ability_cd - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	if rune_charges < rune_max_charges:
		rune_recharge = maxf(0.0, rune_recharge - delta)
		if rune_recharge <= 0.0:
			rune_charges += 1
			if rune_charges < rune_max_charges:
				rune_recharge = 5.0
	glow_phase += delta
	update_hit_feedback(delta)
	if sword_spirit_unlocked:
		spirit_timer -= delta
		if spirit_timer <= 0.0:
			spirit_timer = spirit_cooldown()
			game.cast_spirit_swords(spirit_count, SPIRIT_BASE_DAMAGE * damage_multiplier * spirit_damage_mult * level_damage_mult)
	if Input.is_action_just_pressed("weapon_1"):
		equip_weapon(0)
	elif Input.is_action_just_pressed("weapon_2"):
		equip_weapon(1)
	elif Input.is_action_just_pressed("weapon_3"):
		equip_weapon(2)
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if absf(movement.x) > 0.1:
		facing = 1 if movement.x > 0.0 else -1
	if is_instance_valid(body_sprite):
		body_sprite.flip_h = facing > 0
	if dash_time > 0:
		dash_time -= delta
		if dash_afterimage_enabled:
			dash_afterimage_timer -= delta
			if dash_afterimage_timer <= 0.0:
				dash_afterimage_timer = 0.035
				spawn_dash_afterimage()
		dash_blade_ghost_timer -= delta
		if dash_blade_ghost_timer <= 0.0:
			dash_blade_ghost_timer = 0.06
			spawn_dash_blade_ghosts()
		velocity = dash_dir * 780.0 * dash_speed_mult
		move_and_slide()
		update_blades()
		# The dash lock-out returns early, so push the cooldown/charge readout here
		# as well: otherwise the refill bar freezes for the whole dash and snaps.
		dash_changed.emit(get_dash_ratio())
		ability_changed.emit(get_ability_ratio())
		queue_redraw()
		return
	velocity = movement * speed
	var mouse_delta := get_global_mouse_position() - global_position
	if mouse_delta.length() > 5:
		aim_dir = mouse_delta.normalized()
	if Input.is_action_just_pressed("shoot") and rune_charges > 0:
		charging = true
		charge_time = 0.0
	if charging:
		charge_time = minf(RUNE_MAX_CHARGE, charge_time + delta)
		if Input.is_action_just_released("shoot"):
			if charge_time >= RUNE_MIN_CHARGE:
				_release_rune_charge()
			else:
				# Release too early: cancel instead of firing a weak shot.
				charging = false
				charge_time = 0.0
	if Input.is_action_just_pressed("dash") and dash_charges > 0:
		dash_dir = movement.normalized() if movement.length() > 0.1 else aim_dir
		dash_time = 0.20
		dash_charges -= 1
		# The refill bar starts running as soon as the first charge is spent and
		# keeps filling one charge at a time instead of waiting for the last dash.
		if dash_cd <= 0.0 and dash_charges < get_dash_max_charges():
			dash_cd = dash_charge_time()
		if dash_afterimage_enabled:
			dash_afterimage_timer = 0.0
			spawn_dash_afterimage()
			if dash_trail_enabled:
				invulnerable = maxf(invulnerable, 0.22)
		dash_blade_ghost_timer = 0.0
		game.spawn_burst(global_position, Color("#57d6be"), 12)
		game.on_player_dash(global_position)
	if Input.is_action_just_pressed("ability") and ability_cd <= 0:
		ability_cd = ABILITY_BASE_CD
		game.player_nova(global_position, get_weapon().base_damage * damage_multiplier * 1.8)
		invulnerable = 0.35
	move_and_slide()
	body_sprite.flip_h = facing > 0
	weapon_sprite.position = aim_dir * 23.0
	weapon_sprite.rotation = aim_dir.angle()
	weapon_sprite.flip_v = aim_dir.x < 0
	update_blades()
	dash_changed.emit(get_dash_ratio())
	ability_changed.emit(get_ability_ratio())
	queue_redraw()

func get_dash_max_charges() -> int:
	return 1 + dash_extra_max

func dash_charge_time() -> float:
	return maxf(0.05, DASH_BASE_CD * dash_cd_mult)

func _tick_dash_charges(delta: float) -> void:
	var dash_max := get_dash_max_charges()
	if dash_charges > dash_max:
		dash_charges = dash_max
	if dash_charges >= dash_max:
		dash_cd = 0.0
		return
	if dash_cd <= 0.0:
		dash_cd = dash_charge_time()
	dash_cd = maxf(0.0, dash_cd - delta)
	if dash_cd <= 0.0:
		dash_charges += 1
		if dash_charges < dash_max:
			dash_cd = dash_charge_time()

func get_dash_ratio() -> float:
	if dash_charges >= get_dash_max_charges():
		return 1.0
	var total := dash_charge_time()
	return clampf(1.0 - dash_cd / total, 0.0, 1.0)

func spirit_cooldown() -> float:
	return maxf(0.35, spirit_interval * (1.0 - spirit_cd_reduction))

func spawn_dash_afterimage() -> void:
	if not is_instance_valid(game) or not is_instance_valid(body_sprite):
		return
	var ghost := DashGhost.new()
	ghost.setup(global_position, body_sprite.texture, body_sprite.flip_h, body_sprite.scale, Color(0.4, 0.95, 0.9, 0.45))
	game.effects.add_child(ghost)

func spawn_dash_blade_ghosts() -> void:
	if not is_instance_valid(game) or orbit_count <= 0:
		return
	var limit := mini(orbit_count, blade_sprites.size())
	var step := maxi(1, limit / 12)
	for i in range(0, limit, step):
		var blade := blade_sprites[i]
		if not is_instance_valid(blade) or not blade.visible:
			continue
		var ghost := DashBladeGhost.new()
		ghost.setup(blade.global_position, blade.texture, blade.rotation, blade.scale, Color(0.55, 1.0, 0.92, 0.34))
		game.effects.add_child(ghost)

func rune_range_ratio() -> float:
	return clampf(charge_time / RUNE_MAX_CHARGE, 0.15, 1.0)

func _release_rune_charge() -> void:
	if not charging:
		return
	charging = false
	if rune_charges <= 0:
		return
	rune_charges -= 1
	rune_recharge = 5.0
	if is_instance_valid(game):
		game.cast_rune_spell(global_position, aim_dir, rune_poison_mode, rune_range_ratio())

func get_ability_ratio() -> float:
	return clampf(1.0 - ability_cd / ABILITY_BASE_CD, 0.0, 1.0)

func update_blades() -> void:
	var target_radius_bonus := 0.0
	if is_instance_valid(game) and game.competitive_mode and orbit_count > 20:
		target_radius_bonus = float(orbit_count - 20) * 2.8
	orbit_radius_bonus = lerpf(orbit_radius_bonus, target_radius_bonus, 1.0 - exp(-get_physics_process_delta_time() * 4.0))
	var spin_speed := orbit_speed
	if dash_time > 0.0:
		spin_speed *= 1.0 + dash_spin_bonus
	orbit_angle = fmod(orbit_angle + get_physics_process_delta_time() * spin_speed, TAU)
	for i in blade_sprites.size():
		var blade := blade_sprites[i]
		if i >= orbit_count:
			blade.visible = false
			continue
		blade.visible = true
		blade.scale = Vector2(BLADE_BASE_SCALE, BLADE_BASE_SCALE) * blade_visual_scale()
		var ring := blade_ring(i)
		var count := blades_in_ring(ring)
		var slot := blade_slot_in_ring(i)
		var angle := orbit_angle + TAU * slot / count + ring * PI / count
		blade.position = Vector2.RIGHT.rotated(angle) * ring_radius(ring)
		blade.rotation = angle + blade_rotation_offset
		var ratio := 1.0
		if i < blade_strengths.size():
			ratio = clampf(blade_strengths[i] / blade_strength_max, 0.0, 1.0)
		var fade := 0.62 + 0.38 * ratio
		blade.modulate = Color(orbit_weapon_tint.r * fade, orbit_weapon_tint.g * fade, orbit_weapon_tint.b * fade, 1.0)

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

func apply_impact_knockback(direction: Vector2, strength := 230.0) -> void:
	if alive and direction.length_squared() > 0.01:
		var competitive_scale := 0.72 if is_instance_valid(game) and game.competitive_mode else 1.0
		knockback = direction.normalized() * strength * competitive_scale

func apply_orbit_recoil(direction: Vector2, strength := 150.0) -> void:
	if not alive or direction.length_squared() <= 0.01:
		return
	knockback = (knockback + direction.normalized() * strength).limit_length(520.0)
	orbit_recoil_cd = 0.12

func take_damage(amount: float, source := Vector2.INF) -> void:
	if not alive or invulnerable > 0:
		return
	var actual_damage := amount * (1.0 - clampf(damage_reduction, 0.0, 0.8))
	hp = maxf(0.0, hp - actual_damage)
	invulnerable = 0.52
	flash_time = 0.22
	flash_tint = Color("#ff5a4a")
	if flash_material:
		flash_material.set_shader_parameter("flash_color", Color("#ff3a2a"))
	if source != Vector2.INF and source.distance_to(global_position) > 1.0:
		var recoil_strength := 260.0 if is_instance_valid(game) and game.competitive_mode else 430.0
		knockback = (global_position - source).normalized() * recoil_strength
	hp_changed.emit(hp, max_hp)
	if is_instance_valid(game):
		if game.has_method("spawn_player_damage_number"):
			game.spawn_player_damage_number(global_position + Vector2(0, -36), actual_damage)
		if game.has_method("play_player_hurt"):
			game.play_player_hurt(global_position)
	game.hit_flash(global_position, Color("#ff6b4d"))
	game.shake_camera(4.0)
	if hp <= 0:
		alive = false
		died.emit()

func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)

func revive(hp_ratio := 0.5) -> void:
	alive = true
	hp = maxf(1.0, max_hp * clampf(hp_ratio, 0.1, 1.0))
	invulnerable = 3.0
	flash_time = 0.3
	flash_tint = Color.WHITE
	if flash_material:
		flash_material.set_shader_parameter("flash_color", Color.WHITE)
	hp_changed.emit(hp, max_hp)
	queue_redraw()

func apply_level_bonus() -> void:
	level_damage_mult *= 1.05
	max_hp += 6.0
	hp = minf(max_hp, hp + 6.0)
	hp_changed.emit(hp, max_hp)

func apply_upgrade(id: String, power := 1) -> void:
	var q := float(maxi(1, power))
	match id:
		"rapid":
			attack_speed_multiplier *= 1.0 + 0.24 * q
			orbit_speed *= 1.0 + 0.08 * q
		"power":
			damage_multiplier *= 1.0 + 0.28 * q
		"blade_power":
			orbit_damage_mult *= 1.0 + 0.25 * q
		"blade_crit":
			crit_chance = minf(0.6, crit_chance + 0.10 * q)
		"blade_strength":
			blade_strength_max *= 1.0 + 0.35 * q
			for i in blade_strengths.size():
				blade_strengths[i] = blade_strength_max
		"multishot":
			multishot = mini(8, multishot + maxi(1, power))
			damage_multiplier *= pow(0.94, q)
		"multi_fan":
			multishot = mini(8, multishot + 2 * maxi(1, power))
			projectile_damage_mult *= pow(0.90, q)
		"multi_storm":
			multishot = mini(8, multishot + 3 * maxi(1, power))
			projectile_damage_mult *= pow(0.82, q)
		"multi_precise":
			multishot = mini(8, multishot + maxi(1, power))
			projectile_damage_mult *= pow(1.10, q)
		"pierce":
			pierce += maxi(1, power)
		"burn":
			burn = true
		"vitality":
			max_hp += 25.0 * q
			hp = minf(max_hp, hp + 25.0 * q)
			hp_changed.emit(hp, max_hp)
		"dash_heart":
			var old_mult := dash_cd_mult
			dash_cd_reduction = minf(0.8, dash_cd_reduction + 0.2 * q)
			dash_cd_mult = 1.0 - dash_cd_reduction
			if old_mult > 0.0:
				dash_cd *= dash_cd_mult / old_mult
		"agility":
			dash_cd_mult = maxf(0.55, dash_cd_mult * pow(0.88, q))
		"range_up":
			attack_range_mult *= 1.0 + 0.2 * q
		"blade_size":
			for i in maxi(1, power):
				if blade_size_stacks < 5:
					blade_size_stacks += 1
					blade_size_mult *= 1.25
					spirit_size_mult *= 1.05
			for blade in blade_sprites:
				blade.scale = Vector2(BLADE_BASE_SCALE, BLADE_BASE_SCALE) * blade_visual_scale()
		"magnet_range":
			magnet_bonus_m += 1.0 * q
		"kill_damage":
			kill_damage_enabled = true
			kill_damage_per_kill = maxf(kill_damage_per_kill, 0.001 * q)
		"kill_spin":
			kill_spin_enabled = true
			kill_spin_per_kill = maxf(kill_spin_per_kill, 0.001 * q)
		"kill_speed":
			kill_speed_enabled = true
			kill_speed_per_kill = maxf(kill_speed_per_kill, 0.001 * q)
		"flame_talent":
			flame_talent = true
		"wind_talent":
			wind_talent = true
		"thunder_talent":
			thunder_talent = true
		"crit_thunder":
			crit_thunder_talent = true
		"spirit_thunder":
			spirit_thunder_talent = true
		"poison_thunder":
			poison_thunder_talent = true
		"poison_gas":
			rune_poison_mode = true
		"rune_pierce":
			rune_pierce = true
		"rune_shock":
			rune_shock = true
		"rune_thunder":
			rune_thunder = true
		"thunder_bounce":
			spirit_bounces = mini(6, spirit_bounces + maxi(1, power))
		"thunder_power":
			lightning_damage_mult *= 1.0 + 0.25 * maxi(1, power)
		"dash_thunder":
			dash_thunder_talent = true
			dash_thunder_power = maxi(dash_thunder_power, maxi(1, power))
		"death_explosion":
			death_explosion = true
		"chain_lightning":
			chain_lightning_level = maxi(chain_lightning_level, clampi(maxi(1, power), 1, 4))
		"lightning_amp":
			lightning_chance_bonus = minf(0.8, lightning_chance_bonus + 0.20)
		"dash_charge":
			dash_extra_max = mini(5, dash_extra_max + maxi(1, power))
			dash_charges = get_dash_max_charges()
		"dash_light":
			if dash_cd_mult > 0.25:
				dash_cd_mult *= pow(0.5, q)
				dash_cd *= pow(0.5, q)
		"swift":
			dash_trail_enabled = true
		"dash_distance":
			dash_distance_stacks = mini(5, dash_distance_stacks + maxi(1, power))
			dash_speed_mult = 1.0 + dash_distance_stacks * 0.10
		"dash_spin":
			dash_spin_bonus = maxf(dash_spin_bonus, q)
		"spin":
			orbit_speed *= 1.0 + 0.25 * q
		"leech":
			lifesteal += 0.025 * q
		"orbit":
			for i in maxi(1, power):
				add_blade()
		"orbit_double":
			for i in maxi(1, power):
				var orbit_target: int = mini(max_blades(), orbit_count * 2)
				while orbit_count < orbit_target:
					add_blade()
		"spirit_double":
			for i in maxi(1, power):
				if spirit_double_stacks < 5:
					spirit_double_stacks += 1
					spirit_count *= 2
			spirit_changed.emit(spirit_count, spirit_cooldown())
		"outer_ring":
			orbit_rings = mini(2, orbit_rings + 1)
			blades_changed.emit(orbit_count, orbit_rings)
		"orbit_range":
			orbit_range_stacks = mini(5, orbit_range_stacks + maxi(1, power))
			orbit_range_mult *= 1.0 + 0.20 * q
			blades_changed.emit(orbit_count, orbit_rings)
			queue_redraw()
		"scabbard_refill":
			var interval := 7.0 - q
			if scabbard_auto_interval <= 0.0 or interval < scabbard_auto_interval:
				scabbard_auto_interval = interval
				scabbard_auto_timer = minf(scabbard_auto_timer, interval)
		"orbit_radius":
			orbit_radius_stacks = mini(5, orbit_radius_stacks + 1)
			orbit_range_mult *= 1.0 + 0.20 * q
			blades_changed.emit(orbit_count, orbit_rings)
			queue_redraw()
		"spirit_rate":
			spirit_interval = maxf(0.55, spirit_interval / pow(1.25, q))
			spirit_changed.emit(spirit_count, spirit_cooldown())
		"spirit_haste":
			# 剑灵归心: 追踪飞剑冷却 -20% per layer, capped at -80%.
			spirit_cd_reduction = minf(0.8, spirit_cd_reduction + 0.2 * q)
			spirit_timer = minf(spirit_timer, spirit_cooldown())
			spirit_changed.emit(spirit_count, spirit_cooldown())
		"spirit_power":
			spirit_damage_mult *= 1.0 + 0.3 * q
		"spirit_more":
			spirit_count += 2 * maxi(1, power)
			spirit_changed.emit(spirit_count, spirit_cooldown())
		"spirit_bounce":
			spirit_bounces = mini(6, spirit_bounces + maxi(1, power))
		"impact":
			blade_knockback = 26.0 + 6.0 * (q - 1.0)
		"hunter":
			hunter_mark_enabled = true
			hunter_crit_bonus = maxf(hunter_crit_bonus, 0.10 * q)
	_try_scabbard_refill()

func _draw() -> void:
	var c := Color("#57d6be") if invulnerable <= 0 else Color("#e7fff9")
	draw_circle(Vector2.ZERO, 18 + sin(glow_phase * 5.0) * 1.5, Color(c, 0.12))
	draw_arc(Vector2.ZERO, 17, 0, TAU, 24, Color(c, 0.45), 2)
	draw_line(Vector2.ZERO, aim_dir * 27, Color(orbit_weapon_tint, 0.55), 2)
	if charging:
		var indicator_radius := maxf(96.0, ring_radius(maxi(0, orbit_rings - 1)) + 42.0)
		var center := aim_dir * indicator_radius
		var side := aim_dir.orthogonal()
		var charge_color := Color("#73f2a0") if rune_poison_mode else Color("#79e9ff")
		var triangle := PackedVector2Array([
			center + aim_dir * 24.0,
			center - side * 17.0 - aim_dir * 8.0,
			center + side * 17.0 - aim_dir * 8.0
		])
		draw_colored_polygon(triangle, Color(charge_color, 0.20))
		draw_polyline(PackedVector2Array([triangle[0], triangle[1], triangle[2], triangle[0]]), Color(charge_color, 0.95), 3.0)
		draw_arc(center, 31.0, 0, TAU, 28, Color(charge_color, 0.35), 2.0)
		if rune_poison_mode:
			var poison_target := get_global_mouse_position() - global_position
			var max_place := 480.0 * rune_range_ratio()
			if poison_target.length() > max_place:
				poison_target = poison_target.normalized() * max_place
			draw_circle(poison_target, 118.0, Color(0.18, 0.82, 0.30, 0.12))
			draw_circle(poison_target, 88.0, Color(0.28, 0.95, 0.38, 0.10))
			draw_arc(poison_target, 118.0, 0, TAU, 44, Color(0.38, 0.98, 0.45, 0.65), 2.5)
			for i in 7:
				var a := glow_phase * 1.2 + TAU * float(i) / 7.0
				var p := poison_target + Vector2.RIGHT.rotated(a) * (38.0 + float(i % 3) * 18.0)
				draw_circle(p, 7.0 + sin(glow_phase * 4.0 + i) * 2.0, Color(0.40, 1.0, 0.48, 0.28))
		else:
			var charge_range := lerpf(192.0, 960.0, rune_range_ratio())
			draw_line(Vector2.ZERO, aim_dir * charge_range, Color(charge_color, 0.18), 2.0)
			draw_arc(aim_dir * charge_range, 12.0, 0, TAU, 20, Color(charge_color, 0.45), 1.5)
	for ring in orbit_rings:
		draw_arc(Vector2.ZERO, ring_radius(ring), 0, TAU, 48, Color(0.94, 0.74, 0.39, 0.10 - ring * 0.02), 1.4)
	var effect_radius := ring_radius(0)
	if flame_talent:
		draw_arc(Vector2.ZERO, effect_radius + 12.0, orbit_angle * 0.2, orbit_angle * 0.2 + TAU, 48, Color(1.0, 0.32, 0.06, 0.14), 4.0)
		for i in 28:
			var a := orbit_angle * 0.35 + TAU * i / 28.0
			var flicker := 0.6 + 0.4 * sin(glow_phase * 9.0 + i * 1.7)
			var p := Vector2.RIGHT.rotated(a) * (effect_radius + 8.0 + sin(glow_phase * 6.0 + i) * 5.0)
			draw_circle(p, 2.5 + flicker * 3.0, Color(1.0, 0.30, 0.05, 0.26 * flicker))
			draw_circle(p, 1.2 + flicker * 1.4, Color(1.0, 0.85, 0.40, 0.65 * flicker))
	if wind_talent:
		var start := orbit_angle * 1.6
		for ring in 3:
			var rr := effect_radius + 18.0 + ring * 12.0
			var spin := start + ring * 1.1
			draw_arc(Vector2.ZERO, rr, spin, spin + PI * 1.45, 40, Color(0.45, 0.95, 0.72, 0.34 - ring * 0.06), 2.5)
			draw_arc(Vector2.ZERO, rr - 6.0, -spin * 1.2, -spin * 1.2 + PI * 0.9, 28, Color(0.82, 1.0, 0.92, 0.24 - ring * 0.04), 1.5)
		for i in 8:
			var a := -glow_phase * 3.0 + TAU * float(i) / 8.0
			var dist := effect_radius + 28.0 + 12.0 * sin(glow_phase * 4.0 + i)
			var p := Vector2.RIGHT.rotated(a) * dist
			draw_line(p, p + Vector2.RIGHT.rotated(a + PI * 0.5) * 9.0, Color(0.72, 1.0, 0.86, 0.40), 2.0)
			draw_circle(p, 2.0, Color(0.9, 1.0, 0.96, 0.55))
	if thunder_talent:
		for i in 8:
			var a := orbit_angle * 0.8 + TAU * i / 8.0
			var p := Vector2.RIGHT.rotated(a) * (effect_radius + 18.0)
			var flicker := 0.5 + 0.5 * sin(glow_phase * 13.0 + i * 2.1)
			var tangent := Vector2.RIGHT.rotated(a + PI * 0.5)
			var tip := p + tangent * (10.0 + flicker * 14.0)
			draw_line(p, tip, Color(0.65, 0.86, 1.0, 0.45 + flicker * 0.35), 2.0)
			draw_line(tip, tip + Vector2.RIGHT.rotated(a - 0.8) * 8.0, Color(0.9, 0.97, 1.0, 0.35 + flicker * 0.3), 1.5)
			if flicker > 0.75:
				draw_circle(tip, 2.2, Color(0.85, 0.95, 1.0, 0.7))

class ScabbardFlyEffect extends Node2D:
	var game: Node
	var owner_player: EmberPlayer
	var sprite: Sprite2D
	var slot_index := 0
	var phase := 0
	var phase_time := 0.0
	var start_pos := Vector2.ZERO
	var return_velocity := Vector2.ZERO
	var trail_history: Array[Vector2] = []
	var rotation_offset := PI * 0.5
	var orbit_angle := 0.0
	var orbit_radius := 120.0

	func setup(owner_game: Node, player_node: EmberPlayer, tex: Texture2D, tint: Color, visual_scale: float, target_slot: int, rot_offset := PI * 0.5) -> void:
		game = owner_game
		owner_player = player_node
		slot_index = target_slot
		start_pos = player_node.global_position
		rotation_offset = rot_offset
		global_position = start_pos
		sprite = Sprite2D.new()
		sprite.texture = tex
		sprite.modulate = tint
		sprite.scale = Vector2(visual_scale, visual_scale)
		sprite.rotation = -PI * 0.5 + rotation_offset
		sprite.z_index = 8
		add_child(sprite)
		z_index = 8

	func _process(delta: float) -> void:
		if not is_instance_valid(owner_player) or not owner_player.alive:
			queue_free()
			return
		phase_time += delta
		match phase:
			0:
				var top_y := owner_player.global_position.y - 300.0
				global_position = Vector2(owner_player.global_position.x, global_position.y - 520.0 * delta)
				if is_instance_valid(sprite):
					sprite.rotation = -PI * 0.5 + rotation_offset
				if global_position.y <= top_y:
					global_position.y = top_y
					phase = 1
					phase_time = 0.0
					orbit_angle = 0.0
					orbit_radius = 120.0
			1:
				var entry := owner_player.global_position + Vector2.RIGHT.rotated(orbit_angle) * orbit_radius
				var to_entry := entry - global_position
				if to_entry.length() > 18.0:
					var dir := to_entry.normalized()
					global_position += dir * 640.0 * delta
					if is_instance_valid(sprite):
						sprite.rotation = dir.angle() + rotation_offset
				else:
					phase = 2
					phase_time = 0.0
			2:
				orbit_angle += delta * 4.6
				orbit_radius = move_toward(orbit_radius, 52.0, 110.0 * delta)
				global_position = owner_player.global_position + Vector2.RIGHT.rotated(orbit_angle) * orbit_radius
				var tangent := Vector2.RIGHT.rotated(orbit_angle + PI * 0.5)
				if is_instance_valid(sprite):
					sprite.rotation = tangent.angle() + rotation_offset
				if phase_time >= 0.55:
					phase = 3
					phase_time = 0.0
			3:
				var target := owner_player.scabbard_slot_position(slot_index)
				var to_target := target - global_position
				if to_target.length() <= 24.0:
					owner_player.complete_scabbard_refill()
					queue_free()
					return
				var dir := to_target.normalized()
				global_position += dir * 640.0 * delta
				if is_instance_valid(sprite):
					sprite.rotation = dir.angle() + rotation_offset
		trail_history.append(global_position)
		if trail_history.size() > 16:
			trail_history.pop_front()
		queue_redraw()

	func _draw() -> void:
		if trail_history.size() > 1:
			var points := PackedVector2Array()
			for point in trail_history:
				points.append(point - global_position)
			draw_polyline(points, Color(0.58, 0.92, 1.0, 0.28), 5.0)
			draw_polyline(points, Color(0.88, 1.0, 1.0, 0.42), 2.0)
		draw_circle(Vector2.ZERO, 18.0, Color(1.0, 1.0, 1.0, 0.16))
		draw_circle(Vector2.ZERO, 9.0, Color(1.0, 1.0, 1.0, 0.28))
		for i in trail_history.size():
			var fade := float(i + 1) / float(trail_history.size())
			var p := trail_history[i] - global_position
			draw_circle(p, 2.0 + 3.0 * fade, Color(0.72, 0.96, 1.0, 0.12 * fade))

class DashBladeGhost extends Sprite2D:
	var life := 0.20
	var total := 0.20

	func setup(pos: Vector2, tex: Texture2D, rot: float, visual_scale: Vector2, tint: Color) -> void:
		texture = tex
		global_position = pos
		rotation = rot
		scale = visual_scale
		modulate = tint
		z_index = 5
		centered = true

	func _process(delta: float) -> void:
		life -= delta
		modulate.a = clampf(life / total, 0.0, 1.0) * 0.42
		scale *= 0.995
		if life <= 0.0:
			queue_free()

class DashGhost extends Sprite2D:
	var life := 0.24
	var total := 0.24
	func setup(pos: Vector2, tex: Texture2D, flip: bool, body_scale: Vector2, tint: Color) -> void:
		texture = tex
		global_position = pos
		flip_h = flip
		scale = body_scale
		modulate = tint
		z_index = 19
	func _process(delta: float) -> void:
		life -= delta
		modulate.a = clampf(life / total, 0.0, 1.0) * 0.45
		if life <= 0.0:
			queue_free()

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

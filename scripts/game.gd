extends Node2D

signal return_to_menu
signal next_level(level_id: int)
signal return_to_city
signal restart_dungeon_requested

var level_id := 0
var dungeon_mode := false
var dungeon_minute := 0
var dungeon_final_boss: EmberEnemy
var dungeon_finished := false
var dungeon_stage := 1
var dungeon_corridor_half_length := 125.0 * 48.0
var dungeon_corridor_half_width := 12.5 * 48.0
var dungeon_start_pos := Vector2.ZERO
var dungeon_mini_index := 0
var dungeon_mini_points: Array = []
var dungeon_path: PackedVector2Array = PackedVector2Array()
var dungeon_final_point := Vector2.ZERO
var dungeon_last_safe := Vector2.ZERO
var dungeon_mask: Node2D
var run_gold := 0
var run_materials := {"玄铁": 0, "灵石": 0, "妖丹": 0}
var boss_damage_mult := 1.0
var sword_drop_bonus := 0.0
var spirit_stone_bonus := 0.0
var gold_gain_mult := 1.0
var xp_gain_mult := 1.0
var chest_rate_mult := 1.0
var extra_chests := 0
var weapon_id := ""
var orbit_gift_interval := 5.0
var orbit_gift_timer := 0.0
var enemy_lod_timer := 0.0

# 距离难度与 BOSS 分布参数
@export var pixels_per_meter := 48.0
@export var region_meters := 250.0
@export var boss_ring_meters := 50.0
@export var max_bosses := 2
@export var distance_power_per_100m := 0.35
var spawn_origin := Vector2.ZERO
var next_boss_ring := 1
var world: ArenaWorld

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const WorldScript = preload("res://scripts/arena_world.gd")
const HUDScript = preload("res://scripts/hud.gd")
const MeleeSlashScript = preload("res://scripts/melee_slash.gd")
const PickupScript = preload("res://scripts/weapon_pickup.gd")
const OrbitWeaponPickupScript = preload("res://scripts/orbit_weapon_pickup.gd")
const IMPACT_SOUND = preload("res://audio/sword_hit.wav")
const MONSTER_HIT_SOUND = preload("res://audio/monster_hit.wav")
const ROTATE_LOOP_SOUND = preload("res://audio/rotate_loop.wav")
const SpiritSwordScript = preload("res://scripts/spirit_sword.gd")
const TreasureChestScript = preload("res://scripts/treasure_chest.gd")
const TalentOrbScript = preload("res://scripts/talent_orb.gd")
const MaterialPickupScript = preload("res://scripts/material_pickup.gd")
const DungeonMaskScript = preload("res://scripts/dungeon_mask.gd")
const LOOT_ICONS := {
	"玄铁": preload("res://addons/pixel_ui/icons/sword.png"),
	"灵石": preload("res://addons/pixel_ui/icons/gem.png"),
	"妖丹": preload("res://addons/pixel_ui/icons/potion.png"),
	"金币": preload("res://addons/pixel_ui/icons/coin.png")
}
const LOOT_COLORS := {
	"玄铁": Color("#b8c6d2"), "灵石": Color("#8fd8ff"), "妖丹": Color("#ff8e6b"),
	"金币": Color("#ffd36b")
}

var player: EmberPlayer
var hud: GameHUD
var camera: Camera2D
var enemies := Node2D.new()
var projectiles := Node2D.new()
var effects := Node2D.new()
var pickups := Node2D.new()
var chests := Node2D.new()
var rival_timer := 14.0
var chest_timer := 8.0
var chests_opened := 0
var blades_scattered := 0
var talents_granted := 0
var elapsed := 0.0
var spawn_timer := 0.8
var pickup_timer := 2.5
var wave := 1
var last_wave := 1
var wave_bonus := 0
var rival_deaths := 0
var boss_backfill_timer := 0.0
var kills := 0
var xp := 0
var level := 1
var xp_needed := 30
var bosses_killed := 0
var scaling := 1.0
var camera_shake := 0.0
var ended := false
var rng := RandomNumberGenerator.new()
var blade_cooldowns: Dictionary = {}
var blade_contact_cd: Dictionary = {}
var rival_duel_cd: Dictionary = {}
var rival_body_cd: Dictionary = {}
var rival_duel_tick := 0
var lightning_cd: Dictionary = {}
var last_impact_sound_ms := 0
var last_monster_hit_ms := 0
var last_chest_hit_ms := 0
var rotate_audio: AudioStreamPlayer
var blade_damage := 13.0
var state: Node

func _build_dungeon_path() -> void:
	var y0 := spawn_origin.y + rng.randf_range(-900.0, 900.0)
	var start := Vector2(spawn_origin.x - 5500.0, y0)
	var end_x := spawn_origin.x + 5500.0
	dungeon_path = PackedVector2Array()
	if dungeon_stage >= 3:
		var sx1 := spawn_origin.x - 3600.0
		var sx2 := spawn_origin.x - 900.0
		var sx3 := spawn_origin.x + 1900.0
		var sx4 := spawn_origin.x + 4300.0
		var sy1 := y0 + rng.randf_range(-2200.0, 2200.0)
		var sy2 := sy1 + rng.randf_range(-2200.0, 2200.0)
		var sy3 := sy2 + rng.randf_range(-1800.0, 1800.0)
		var sy4 := sy3 + rng.randf_range(-1600.0, 1600.0)
		dungeon_path.append(start)
		dungeon_path.append(Vector2(sx1, y0))
		dungeon_path.append(Vector2(sx1, sy1))
		dungeon_path.append(Vector2(sx2, sy1))
		dungeon_path.append(Vector2(sx2, sy2))
		dungeon_path.append(Vector2(sx3, sy2))
		dungeon_path.append(Vector2(sx3, sy3))
		dungeon_path.append(Vector2(sx4, sy3))
		dungeon_path.append(Vector2(sx4, sy4))
		dungeon_path.append(Vector2(end_x, sy4))
	elif dungeon_stage == 2:
		var tx1 := spawn_origin.x - 3300.0
		var tx2 := spawn_origin.x + 900.0
		var tx3 := spawn_origin.x + 4100.0
		var ty1 := y0 + rng.randf_range(1600.0, 2400.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var ty2 := ty1 + rng.randf_range(1400.0, 2200.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var ty3 := ty2 + rng.randf_range(1100.0, 1800.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		dungeon_path.append(start)
		dungeon_path.append(Vector2(tx1, y0))
		dungeon_path.append(Vector2(tx1, ty1))
		dungeon_path.append(Vector2(tx2, ty1))
		dungeon_path.append(Vector2(tx2, ty2))
		dungeon_path.append(Vector2(tx3, ty2))
		dungeon_path.append(Vector2(tx3, ty3))
		dungeon_path.append(Vector2(end_x, ty3))
	elif rng.randf() < 0.5:
		var xmid := spawn_origin.x + rng.randf_range(-2200.0, 2200.0)
		var y1 := y0 + rng.randf_range(1600.0, 2600.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		dungeon_path.append(start)
		dungeon_path.append(Vector2(xmid, y0))
		dungeon_path.append(Vector2(xmid, y1))
		dungeon_path.append(Vector2(end_x, y1))
	else:
		var x1 := spawn_origin.x - 2200.0
		var x2 := spawn_origin.x + 2200.0
		var dir1 := 1.0 if rng.randf() < 0.5 else -1.0
		var dir2 := -dir1
		var y1 := y0 + dir1 * rng.randf_range(1500.0, 2300.0)
		var y2 := y1 + dir2 * rng.randf_range(1500.0, 2300.0)
		dungeon_path.append(start)
		dungeon_path.append(Vector2(x1, y0))
		dungeon_path.append(Vector2(x1, y1))
		dungeon_path.append(Vector2(x2, y1))
		dungeon_path.append(Vector2(x2, y2))
		dungeon_path.append(Vector2(end_x, y2))
	dungeon_final_point = dungeon_path[dungeon_path.size() - 1]
	dungeon_mini_points.clear()
	var total_length := 0.0
	for i in range(dungeon_path.size() - 1):
		total_length += dungeon_path[i].distance_to(dungeon_path[i + 1])
	for i in range(1, 6):
		dungeon_mini_points.append(_path_point_at(total_length * float(i) / 6.0))
	if dungeon_stage == 1:
		dungeon_mini_points.clear()
		for frac in [0.28, 0.55, 0.82]:
			dungeon_mini_points.append(_path_point_at(total_length * frac))

func _path_point_at(distance_along: float) -> Vector2:
	var remaining := distance_along
	for i in range(dungeon_path.size() - 1):
		var a := dungeon_path[i]
		var b := dungeon_path[i + 1]
		var seg_len := a.distance_to(b)
		if remaining <= seg_len:
			return a.lerp(b, remaining / maxf(0.001, seg_len))
		remaining -= seg_len
	return dungeon_path[dungeon_path.size() - 1]

func _ready() -> void:
	state = get_node_or_null("/root/GameState")
	if dungeon_mode and is_instance_valid(state):
		dungeon_stage = state.dungeon_stage
		scaling = 0.72 + float(dungeon_stage - 1) * 0.18
		dungeon_corridor_half_width = (12.5 + float(dungeon_stage - 1) * 1.5) * 48.0
	rng.randomize()
	if dungeon_mode:
		spawn_origin = Vector2(12000.0, 12000.0)
		_build_dungeon_path()
		dungeon_start_pos = dungeon_path[0]
		max_bosses = 0
	else:
		var spawn_cell := Vector2i(rng.randi_range(-10, 10), rng.randi_range(-10, 10))
		spawn_origin = (Vector2(spawn_cell) + Vector2(0.5, 0.5)) * region_meters * pixels_per_meter
	world = ArenaWorld.new()
	world.setup(region_pixels(), spawn_origin)
	add_child(world)
	if dungeon_mode:
		if dungeon_stage == 2:
			world.modulate = Color(0.88, 0.96, 1.0)
		elif dungeon_stage >= 3:
			world.modulate = Color(1.0, 0.91, 0.84)
	enemies.name="Enemies";projectiles.name="Projectiles";effects.name="Effects";pickups.name="Pickups";chests.name="Chests"
	add_child(enemies);add_child(projectiles);add_child(effects);add_child(pickups);add_child(chests)
	player=EmberPlayer.new();player.setup(self);player.global_position=dungeon_start_pos if dungeon_mode else spawn_origin;add_child(player)
	if dungeon_mode:
		dungeon_last_safe = player.global_position
	if is_instance_valid(state):
		state.apply_to_player(player)
		state.apply_to_game(self)
	if dungeon_mode:
		dungeon_mask = DungeonMaskScript.new()
		dungeon_mask.setup(dungeon_path, dungeon_corridor_half_width, 7000 + dungeon_stage * 97 + int(spawn_origin.x))
		add_child(dungeon_mask)
	camera=Camera2D.new();camera.position_smoothing_enabled=true;camera.position_smoothing_speed=9.0
	add_child(camera);camera.make_current();camera.global_position=player.global_position;camera.reset_smoothing()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("warp="):
			var parts := argument.trim_prefix("warp=").split(",")
			if parts.size() == 2:
				player.global_position = Vector2(float(parts[0]), float(parts[1]))
				camera.global_position = player.global_position
				camera.reset_smoothing()
	hud=GameHUD.new();add_child(hud)
	hud.player = player
	hud.world = world
	hud.update_minimap_refs()
	if dungeon_mode:
		hud.setup_dungeon_map(dungeon_path, dungeon_mini_points, dungeon_final_point, dungeon_stage)
	hud.set_level(level_id)
	player.died.connect(_on_player_died);player.hp_changed.connect(func(_a,_b): update_hud());player.dash_changed.connect(func(v):hud.set_cooldowns(v,player.get_ability_ratio()));player.ability_changed.connect(func(v):hud.set_cooldowns(player.get_dash_ratio(),v))
	player.weapon_changed.connect(hud.set_weapon)
	player.blades_changed.connect(hud.set_blades)
	player.spirit_changed.connect(hud.set_spirit)
	hud.set_weapon(player.get_weapon(), player.current_slot)
	hud.set_blades(player.orbit_count, player.orbit_rings)
	rotate_audio = AudioStreamPlayer.new()
	var rotate_stream: AudioStreamWAV = ROTATE_LOOP_SOUND
	rotate_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rotate_audio.stream = rotate_stream
	rotate_audio.volume_db = -60.0
	add_child(rotate_audio)
	hud.set_boss_stage(bosses_killed)
	hud.upgrade_selected.connect(_on_upgrade);hud.restart_requested.connect(restart_game)
	hud.menu_requested.connect(func(): return_to_menu.emit())
	hud.city_requested.connect(func(): return_to_city.emit())
	hud.next_requested.connect(func(): next_level.emit(level_id + 1))
	if dungeon_mode:
		_spawn_dungeon_population()
	else:
		for i in 5:
			spawn_enemy("chaser")
	update_hud()
	if OS.get_cmdline_user_args().has("chest_demo"):
		spawn_chest()
		for chest_node in chests.get_children():
			chest_node.global_position = player.global_position + Vector2(220, -30)
	if OS.get_cmdline_user_args().has("map_demo"):
		hud.toggle_world_map()
	if OS.get_cmdline_user_args().has("test_upgrade_cards"):
		_run_upgrade_card_test()
	if OS.get_cmdline_user_args().has("test_multishot"):
		_run_multishot_test()
	if OS.get_cmdline_user_args().has("test_boss_damage"):
		_run_boss_damage_test()
	if OS.get_cmdline_user_args().has("test_new_talents"):
		_run_new_talent_test()
	if OS.get_cmdline_user_args().has("test_double_talents"):
		_run_double_talent_test()
	if OS.get_cmdline_user_args().has("test_loot"):
		_run_loot_test()
	if OS.get_cmdline_user_args().has("test_post_boss"):
		_run_post_boss_test()
	if OS.get_cmdline_user_args().has("test_no_orbit_cap"):
		for i in 4:
			player.apply_upgrade("orbit_double")
		print("ORBIT_COUNT=%d" % player.orbit_count)
	if OS.get_cmdline_user_args().has("test_ring_limit"):
		for i in 52:
			player.add_blade()
		print("RING_TEST=%d/%d" % [player.orbit_count, player.orbit_rings])
		for i in 50:
			player.add_blade()
		print("RING_TEST=%d/%d" % [player.orbit_count, player.orbit_rings])
		for i in 50:
			player.add_blade()
		print("RING_TEST=%d/%d" % [player.orbit_count, player.orbit_rings])
		for i in 50:
			player.add_blade()
		print("RING_TEST=%d/%d" % [player.orbit_count, player.orbit_rings])
	if OS.get_cmdline_user_args().has("test_rival_combat"):
		_run_rival_combat_test()
	if OS.get_cmdline_user_args().has("test_rival_cap"):
		bosses_killed = 3
		spawn_rival()
		for enemy_node in enemies.get_children():
			if enemy_node is EmberEnemy and enemy_node.kind == "rival":
				print("RIVAL_CAP=%d STRENGTH=%.1f SCALE=%.2f" % [enemy_node.rival_blade_count, enemy_node.rival_blade_strengths[0], enemy_node.rival_blade_scale])
				enemy_node.double_rival_blades()
				enemy_node.grant_rival_talent()
				enemy_node.increase_rival_blade_size()
				print("RIVAL_CAP_DOUBLE=%d SCALE=%.2f" % [enemy_node.rival_blade_count, enemy_node.rival_blade_scale])
	if OS.get_cmdline_user_args().has("test_rival_wave"):
		wave = 8
		last_wave = 8
		spawn_rival()
		for enemy_node in enemies.get_children():
			if enemy_node is EmberEnemy and enemy_node.kind == "rival":
				print("RIVAL_WAVE=%d TALENTS=%d LIST=%s" % [wave, enemy_node.rival_talents.size(), ",".join(enemy_node.rival_talents)])
	if OS.get_cmdline_user_args().has("test_rival_wave_death"):
		for i in 3:
			var fake := EmberEnemy.new()
			fake.kind = "rival"
			_on_enemy_defeated(fake, 0)
			fake.free()
		print("RIVAL_DEATH_WAVE bonus=%d deaths=%d" % [wave_bonus, rival_deaths])
	if OS.get_cmdline_user_args().has("test_rival_talents"):
		bosses_killed = 3
		spawn_rival()
		for enemy_node in enemies.get_children():
			if enemy_node is EmberEnemy and enemy_node.kind == "rival":
				enemy_node.global_position = player.global_position + Vector2(220, 0)
				enemy_node.speed = 0.0
				print("RIVAL_TALENTS level=%d count=%d list=%s scale=%.2f orbit=%.1f" % [enemy_node.enemy_level, enemy_node.rival_talents.size(), ",".join(enemy_node.rival_talents), enemy_node.rival_blade_scale, enemy_node.rival_orbit_bonus])
	if OS.get_cmdline_user_args().has("test_boss_blades"):
		spawn_ring_boss(1)
		for enemy_node in enemies.get_children():
			if enemy_node is EmberEnemy and enemy_node.boss:
				enemy_node.global_position = player.global_position + Vector2(230, 0)
				enemy_node.speed = 0.0
				print("BOSS_BLADES=%d RINGS=%d" % [enemy_node.rival_blade_count, enemy_node.rival_rings])
	if OS.get_cmdline_user_args().has("test_manual_rings"):
		for i in 40:
			player.add_blade()
		print("MANUAL_RING=%d/%d" % [player.orbit_count, player.orbit_rings])
		player.apply_upgrade("outer_ring")
		for i in 50:
			player.add_blade()
		print("MANUAL_RING=%d/%d" % [player.orbit_count, player.orbit_rings])
		player.apply_upgrade("outer_ring")
		for i in 50:
			player.add_blade()
		print("MANUAL_RING=%d/%d" % [player.orbit_count, player.orbit_rings])
		player.apply_upgrade("outer_ring")
		for i in 60:
			player.add_blade()
		print("MANUAL_RING=%d/%d" % [player.orbit_count, player.orbit_rings])
	if OS.get_cmdline_user_args().has("dungeon_loot_demo"):
		var demo_kinds := ["玄铁", "灵石", "妖丹", "金币"]
		for i in demo_kinds.size():
			spawn_loot_drop(player.global_position + Vector2(80 + i * 55, -80), demo_kinds[i], i + 1)
	if OS.get_cmdline_user_args().has("dungeon_ten_minute"):
		elapsed = 600.0
		dungeon_minute = 9
	if OS.get_cmdline_user_args().has("dungeon_finish_demo"):
		_finish_dungeon()
	if OS.get_cmdline_user_args().has("test_stun"):
		var stun_enemy := EmberEnemy.new()
		stun_enemy.setup(self, player, "chaser", 1.0, false, false)
		stun_enemy.take_damage(1.0, false, false, false)
		print("STUN=%.1f" % stun_enemy.stun_time)
		stun_enemy.free()
	if OS.get_cmdline_user_args().has("test_giant_card"):
		var ids: Array[String] = ["blade_size", "flame_talent", "orbit_range"]
		hud.show_upgrades(ids)
	if OS.get_cmdline_user_args().has("test_giant_cap"):
		for i in 20:
			player.apply_upgrade("blade_size")
		for i in 3:
			player.apply_upgrade("magnet_range")
		print("GIANT_CAP stacks=%d orbit=%.2f spirit=%.2f magnet=%.0f" % [player.blade_size_stacks, player.blade_size_mult, player.spirit_size_mult, magnet_radius()])
	if OS.get_cmdline_user_args().has("test_orbit_range"):
		player.apply_upgrade("outer_ring")
		print("ORBIT_RANGE base=%d radius=%.1f" % [player.max_blades(), player.ring_radius(1)])
		for i in 5:
			player.apply_upgrade("orbit_range")
		for i in 120:
			player.add_blade()
		print("ORBIT_RANGE max=%d count=%d radius=%.1f stacks=%d" % [player.max_blades(), player.orbit_count, player.ring_radius(1), player.orbit_range_stacks])
	if OS.get_cmdline_user_args().has("test_orbit_weapon"):
		for arg in OS.get_cmdline_user_args():
			if arg in ["flame", "wind", "thunder"]:
				player.set_orbit_weapon(arg)
				print("ORBIT_WEAPON=%s" % arg)
	if OS.get_cmdline_user_args().has("test_kill_talents"):
		player.apply_upgrade("kill_damage")
		player.apply_upgrade("kill_spin")
		player.apply_upgrade("kill_speed")
		var base_damage := player.damage_multiplier
		var base_spin := player.orbit_speed
		var base_speed := player.speed
		for i in 1000:
			player.register_kill()
		print("KILL_TALENTS dmg=%.3f spin=%.3f speed=%.3f" % [player.damage_multiplier / base_damage, player.orbit_speed / base_spin, player.speed / base_speed])
	if OS.get_cmdline_user_args().has("test_contact"):
		var foe := EmberEnemy.new()
		foe.setup(self, player, "chaser", 1.0, false, false)
		foe.global_position = player.global_position + Vector2(25, 0)
		enemies.add_child(foe)
		await get_tree().create_timer(1.2).timeout
		print("CONTACT hp=%.0f dist=%.0f" % [player.hp, foe.global_position.distance_to(player.global_position) if is_instance_valid(foe) else -1.0])
	if OS.get_cmdline_user_args().has("test_pause_flow"):
		show_level_up()
		await get_tree().create_timer(0.25).timeout
		print("PAUSE_BEFORE=%s" % str(get_tree().paused))
		hud._pick("vitality")
		await get_tree().create_timer(0.2).timeout
		print("PAUSE_AFTER=%s" % str(get_tree().paused))
	if OS.get_cmdline_user_args().has("test_audio"):
		var impact_stream = load("res://audio/sword_hit.wav")
		print("IMPACT_LEN=%.3f" % (impact_stream.get_length() if impact_stream else -1.0))
	if OS.get_cmdline_user_args().has("test_impact_fx"):
		var foe := EmberEnemy.new()
		foe.setup(self, player, "chaser", 1.0, false, false)
		foe.global_position = player.global_position + Vector2(player.orbit_radius, 0)
		foe.hp = 9999.0
		enemies.add_child(foe)
		await get_tree().create_timer(0.8).timeout
		print("IMPACT_FX_DONE")
	if OS.get_cmdline_user_args().has("test_chest_fx"):
		spawn_chest()
		await get_tree().create_timer(0.2).timeout
		for chest_node in chests.get_children():
			if chest_node is TreasureChest:
				chest_node.take_spirit_hit(12.0)
		await get_tree().create_timer(0.3).timeout
		print("CHEST_FX_DONE")

func _run_rival_combat_test() -> void:
	spawn_rival()
	spawn_rival()
	var rivals: Array[EmberEnemy] = []
	for enemy_node in enemies.get_children():
		if enemy_node is EmberEnemy and enemy_node.kind == "rival":
			rivals.append(enemy_node)
	if rivals.size() >= 2:
		rivals[0].global_position = player.global_position + Vector2(600, 0)
		rivals[1].global_position = player.global_position + Vector2(660, 0)
		var hp0 := rivals[0].hp
		var hp1 := rivals[1].hp
		await get_tree().create_timer(3.0).timeout
		if is_instance_valid(rivals[0]) and is_instance_valid(rivals[1]):
			print("RIVAL_COMBAT=%.1f/%.1f -> %.1f/%.1f" % [hp0, hp1, rivals[0].hp, rivals[1].hp])

func _run_post_boss_test() -> void:
	player.global_position = spawn_origin
	for i in 3:
		scaling *= 1.4
	spawn_enemy("chaser")
	var chaser: EmberEnemy = null
	for enemy_node in enemies.get_children():
		if enemy_node is EmberEnemy and enemy_node.kind == "chaser":
			chaser = enemy_node
	for i in 11:
		player.apply_level_bonus()
	if chaser:
		print("POST_BOSS scaling=%.2f chaser_dmg=%.1f chaser_hp=%.1f player_maxhp=%.1f" % [scaling, chaser.damage, chaser.max_hp, player.max_hp])

func _run_loot_test() -> void:
	var boss := EmberEnemy.new()
	boss.setup(self, player, "boss", 1.0, false, true, 1.0, 1)
	boss.global_position = player.global_position + Vector2(260, 0)
	boss.defeated.connect(_on_enemy_defeated)
	enemies.add_child(boss)
	boss.take_damage(99999.0)
	await get_tree().create_timer(0.2).timeout
	var blades := 0
	var orbs := 0
	for pickup_node in pickups.get_children():
		if pickup_node is WeaponPickup:
			blades += 1
		elif pickup_node is TalentOrb:
			orbs += 1
	print("LOOT_TEST blades=%d orbs=%d" % [blades, orbs])

func _run_double_talent_test() -> void:
	player.apply_upgrade("orbit_double")
	player.sword_spirit_unlocked = true
	player.apply_upgrade("spirit_double")
	player.apply_upgrade("spirit_double")
	print("DOUBLE_TALENTS orbit=%d spirit=%d" % [player.orbit_count, player.spirit_count])

func _run_new_talent_test() -> void:
	player.apply_upgrade("blade_size")
	player.apply_upgrade("range_up")
	player.apply_level_bonus()
	player.apply_level_bonus()
	player.apply_level_bonus()
	print("NEW_TALENTS size=%.2f range=%.2f level_dmg=%.2f" % [player.blade_size_mult, player.attack_range_mult, player.level_damage_mult])

func _run_boss_damage_test() -> void:
	await get_tree().create_timer(0.4).timeout
	spawn_ring_boss(1)
	var boss_node: EmberEnemy = null
	for enemy_node in enemies.get_children():
		if enemy_node is EmberEnemy and enemy_node.boss:
			boss_node = enemy_node
	if not boss_node:
		print("BOSS_DMG_TEST=no_boss")
		return
	boss_node.global_position = player.global_position + Vector2(220, 0)
	boss_node.speed = 0.0
	boss_node.ranged_cd = 999.0
	boss_node.damage = 0.0
	var before := boss_node.hp
	for i in 20:
		spawn_player_projectile(boss_node.global_position + Vector2(-70, 0), Vector2.RIGHT, 20.0, 500.0, 0, false)
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(boss_node):
		print("BOSS_DMG_BEFORE=%.1f AFTER=%.1f MAX=%.1f DMG=%.1f PLAYER_HP=%.1f" % [before, boss_node.hp, boss_node.max_hp, boss_node.damage, player.hp])
	else:
		print("BOSS_DMG_TEST=dead")

func _run_multishot_test() -> void:
	player.apply_upgrade("multi_fan")
	player.apply_upgrade("multi_storm")
	player.apply_upgrade("multi_precise")
	print("MULTISHOT=%d PROJECTILE_DMG=%.2f" % [player.multishot, player.projectile_damage_mult])

func _run_upgrade_card_test() -> void:
	await get_tree().create_timer(0.4).timeout
	show_level_up()
	await get_tree().create_timer(0.3).timeout
	print("UPGRADE_PAUSED=%s CHOICES=%d" % [str(get_tree().paused), 3])
	if OS.get_cmdline_user_args().has("test_pickup"):
		_run_pickup_test()
	if OS.get_cmdline_user_args().has("test_orbit"):
		_run_orbit_test()
	if OS.get_cmdline_user_args().has("test_bosses"):
		_run_boss_test()
	if OS.get_cmdline_user_args().has("test_hurt"):
		_run_hurt_test()
	if OS.get_cmdline_user_args().has("test_spirit"):
		_run_spirit_test()
	if OS.get_cmdline_user_args().has("test_rival_chest"):
		_run_rival_chest_test()
	if OS.get_cmdline_user_args().has("test_impact"):
		_run_impact_test()
	if OS.get_cmdline_user_args().has("test_distance"):
		_run_distance_test()
	if OS.get_cmdline_user_args().has("test_chest_spirit"):
		_run_chest_spirit_test()
	if OS.get_cmdline_user_args().has("test_cancel"):
		_run_cancel_test()
	if OS.get_cmdline_user_args().has("test_chest_orbit"):
		_run_chest_orbit_test()
	if OS.get_cmdline_user_args().has("test_rival_scale"):
		_run_rival_scale_test()
	if OS.get_cmdline_user_args().has("test_projectile"):
		_run_projectile_test()
	if OS.get_cmdline_user_args().has("test_blade_talents"):
		_run_blade_talent_test()
	if OS.get_cmdline_user_args().has("test_enemy_level"):
		_run_enemy_level_test()
	if OS.get_cmdline_user_args().has("test_chest_stack"):
		_run_chest_stack_test()
	if OS.get_cmdline_user_args().has("test_bullet_cut"):
		_run_bullet_cut_test()
	if OS.get_cmdline_user_args().has("test_rival_collect"):
		_run_rival_collect_test()
	if OS.get_cmdline_user_args().has("test_bullet_hp"):
		_run_bullet_hp_test()
	if OS.get_cmdline_user_args().has("test_blade_break"):
		_run_blade_break_test()
	if OS.get_cmdline_user_args().has("test_boss_tier"):
		_run_boss_tier_test()
	if OS.get_cmdline_user_args().has("test_blade_strength"):
		_run_blade_strength_test()

func _run_blade_strength_test() -> void:
	player.apply_upgrade("blade_strength")
	print("BLADE_STRENGTH_TEST_MAX=%.1f CURRENT=%.1f" % [player.blade_strength_max, player.blade_strengths[0]])

func _run_blade_break_test() -> void:
	await get_tree().create_timer(0.4).timeout
	var bullet := EmberProjectile.new()
	bullet.setup(self, Vector2.RIGHT, 10.0, 0.0, false)
	bullet.set_durability(50)
	bullet.global_position = player.blade_position(0)
	projectiles.add_child(bullet)
	await get_tree().create_timer(2.4).timeout
	print("BLADE_BREAK_LEFT=%d PICKUPS=%d STRENGTH=%.1f" % [player.orbit_count, pickups.get_child_count(), player.average_blade_strength()])

func _run_boss_tier_test() -> void:
	spawn_ring_boss(3)
	for enemy_node in enemies.get_children():
		if enemy_node is EmberEnemy and enemy_node.boss:
			enemy_node.global_position = player.global_position + Vector2(220, -40)
			print("BOSS_TIER_TEST=%d SCALE=%.2f SPRITE=%.2f HP=%.1f DMG=%.1f BULLET=%.1f" % [enemy_node.boss_tier, enemy_node.boss_scale, enemy_node.sprite.scale.x, enemy_node.max_hp, enemy_node.damage, enemy_node.damage * 0.55])

func _run_bullet_hp_test() -> void:
	var low := EmberProjectile.new()
	low.setup(self, Vector2.RIGHT, 10.0, 200.0, false)
	low.set_durability(1)
	var high := EmberProjectile.new()
	high.setup(self, Vector2.RIGHT, 10.0, 200.0, false)
	high.set_durability(20)
	high.take_hit(10.0, 1)
	print("BULLET_HP_L1=%.1f BULLET_HP_L20=%.1f AFTER_HIT=%.1f" % [low.max_hp, high.max_hp, high.hp])
	low.queue_free()
	high.queue_free()

func _run_bullet_cut_test() -> void:
	await get_tree().create_timer(0.3).timeout
	var bullet := EmberProjectile.new()
	bullet.setup(self, Vector2.LEFT, 10.0, 260.0, false)
	bullet.speed = 0.0
	bullet.global_position = player.global_position + Vector2(120, 0)
	projectiles.add_child(bullet)
	var sword := SpiritSwordScript.new()
	sword.setup(self, Vector2.RIGHT, 10.0, Color("#9fe8ff"))
	sword.speed = 0.0
	sword.global_position = player.global_position + Vector2(120, 0)
	effects.add_child(sword)
	await get_tree().create_timer(0.5).timeout
	print("BULLET_CUT_LEFT=%d SWORD_ALIVE=%s" % [projectiles.get_child_count(), str(is_instance_valid(sword))])

func _run_rival_collect_test() -> void:
	await get_tree().create_timer(0.3).timeout
	spawn_rival()
	var rival: EmberEnemy = null
	for enemy_node in enemies.get_children():
		if enemy_node is EmberEnemy and enemy_node.kind == "rival":
			rival = enemy_node
	if not is_instance_valid(rival):
		print("RIVAL_COLLECT_TEST=none")
		return
	rival.global_position = player.global_position + Vector2(160, 0)
	var before := rival.rival_blade_count
	spawn_weapon_pickup_at(rival.global_position)
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(rival):
		print("RIVAL_COLLECT_BLADES=%d->%d" % [before, rival.rival_blade_count])
	else:
		print("RIVAL_COLLECT_TEST=died")

func _run_chest_stack_test() -> void:
	await get_tree().create_timer(0.3).timeout
	spawn_chest()
	for chest_node in chests.get_children():
		chest_node.global_position = player.global_position
	await get_tree().create_timer(3.0).timeout
	print("CHEST_STACK_OPENED=%d LEFT=%d BLADES=%d" % [chests_opened, chests.get_child_count(), player.orbit_count])

func _run_chest_orbit_test() -> void:
	await get_tree().create_timer(0.3).timeout
	while player.orbit_count < 6:
		player.add_blade()
	spawn_chest()
	for chest_node in chests.get_children():
		chest_node.global_position = player.global_position + Vector2(70, 0)
	await get_tree().create_timer(2.0).timeout
	print("CHEST_ORBIT_OPENED=%d LEFT=%d" % [chests_opened, chests.get_child_count()])

func _run_rival_scale_test() -> void:
	await get_tree().create_timer(0.4).timeout
	spawn_rival()
	for enemy_node in enemies.get_children():
		if enemy_node is EmberEnemy and enemy_node.kind == "rival":
			enemy_node.global_position = player.global_position + Vector2(200, -60)
			print("RIVAL_SCALE_BLADES=%d RINGS=%d VOLLEY=%d INTERVAL=%.1f DIST=%.0f" % [enemy_node.rival_blade_count, enemy_node.rival_rings, enemy_node.rival_volley, enemy_node.rival_interval, distance_from_origin_meters()])

func _run_projectile_test() -> void:
	await get_tree().create_timer(0.3).timeout
	spawn_player_projectile(player.global_position + Vector2(30, 0), Vector2.RIGHT, 10.0, 500.0, 0, false)
	await get_tree().create_timer(0.4).timeout
	print("PROJECTILE_TEST_ALIVE=%d" % projectiles.get_child_count())

func _run_blade_talent_test() -> void:
	player.apply_upgrade("blade_power")
	player.apply_upgrade("blade_power")
	player.apply_upgrade("blade_crit")
	player.apply_upgrade("blade_crit")
	player.apply_upgrade("blade_crit")
	print("BLADE_TALENT_DMG=%.2f CRIT=%.2f" % [player.orbit_damage_mult, player.crit_chance])

func _run_enemy_level_test() -> void:
	await get_tree().create_timer(0.3).timeout
	var test_enemy := EmberEnemy.new()
	var dist_scale := distance_scale()
	test_enemy.setup(self, player, "chaser", scaling * dist_scale, false, false, scaling * dist_scale)
	test_enemy.global_position = player.global_position + Vector2(200, 0)
	enemies.add_child(test_enemy)
	await get_tree().create_timer(1.2).timeout
	print("ENEMY_LEVEL_TEST=%d XP=%d DIST=%.0f" % [test_enemy.enemy_level, test_enemy.xp_value, distance_from_origin_meters()])
	test_enemy.queue_free()

func _run_chest_spirit_test() -> void:
	await get_tree().create_timer(0.3).timeout
	for enemy_node in enemies.get_children():
		enemy_node.queue_free()
	player.apply_upgrade("spirit_double")
	spawn_chest()
	for chest_node in chests.get_children():
		chest_node.global_position = player.global_position + Vector2(220, 0)
	await get_tree().create_timer(6.5).timeout
	print("CHEST_SPIRIT_OPENED=%d LEFT=%d" % [chests_opened, chests.get_child_count()])

func _run_cancel_test() -> void:
	await get_tree().create_timer(0.3).timeout
	while player.orbit_count < 2:
		player.add_blade()
	var sword := SpiritSwordScript.new()
	sword.setup(self, Vector2.RIGHT, 10.0, Color("#ff7a6a"), true)
	sword.speed = 0.0
	sword.global_position = player.blade_position(0)
	effects.add_child(sword)
	await get_tree().create_timer(0.3).timeout
	print("CANCEL_TEST_ALIVE=%s PICKUPS=%d" % [str(is_instance_valid(sword)), pickups.get_child_count()])

func _run_distance_test() -> void:
	await get_tree().create_timer(0.6).timeout
	print("DIST_TEST_M=%.0f BOSSES=%d NEXT_RING=%d SCALE=%.2f" % [distance_from_origin_meters(), count_bosses(), next_boss_ring, distance_scale()])

func _run_impact_test() -> void:
	await get_tree().create_timer(0.4).timeout
	player.apply_upgrade("impact")
	var test_enemy := EmberEnemy.new()
	test_enemy.setup(self, player, "chaser", 1.0, false, false)
	test_enemy.speed = 0.0
	test_enemy.global_position = player.global_position + Vector2(60, 0)
	enemies.add_child(test_enemy)
	var start_distance := test_enemy.global_position.distance_to(player.global_position)
	await get_tree().create_timer(0.9).timeout
	if is_instance_valid(test_enemy):
		var moved := test_enemy.global_position.distance_to(player.global_position) - start_distance
		print("IMPACT_TEST_MOVED=%.0f KNOCKBACK=%.0f" % [moved, player.blade_knockback])
	else:
		print("IMPACT_TEST_KILL=true KNOCKBACK=%.0f" % player.blade_knockback)

func _run_rival_chest_test() -> void:
	await get_tree().create_timer(0.4).timeout
	while player.orbit_count < 6:
		player.add_blade()
	var before_blades := player.orbit_count
	spawn_rival()
	for enemy_node in enemies.get_children():
		if enemy_node is EmberEnemy and enemy_node.kind == "rival":
			enemy_node.global_position = player.global_position + Vector2(140, 0)
	await get_tree().create_timer(2.2).timeout
	print("RIVAL_TEST_BLADES=%d->%d SCATTERED=%d" % [before_blades, player.orbit_count, blades_scattered])
	spawn_chest()
	for chest_node in chests.get_children():
		chest_node.global_position = player.global_position + Vector2(70, 0)
	var sword := SpiritSwordScript.new()
	sword.setup(self, Vector2.RIGHT, 90.0, Color("#ffffff"))
	sword.global_position = player.global_position + Vector2(50, 0)
	effects.add_child(sword)
	await get_tree().create_timer(0.6).timeout
	print("CHEST_TEST_OPENED=%d LEFT=%d" % [chests_opened, chests.get_child_count()])
	await get_tree().create_timer(1.5).timeout
	print("TALENT_TEST_GRANTED=%d" % talents_granted)

func _run_spirit_test() -> void:
	await get_tree().create_timer(0.4).timeout
	player.apply_upgrade("spirit_double")
	player.apply_upgrade("outer_ring")
	player.apply_upgrade("outer_ring")
	var test_enemy := EmberEnemy.new()
	test_enemy.setup(self, player, "chaser", 1.0, false, false)
	test_enemy.speed = 0.0
	test_enemy.global_position = player.global_position + Vector2(240, 0)
	enemies.add_child(test_enemy)
	var start_hp := test_enemy.hp
	await get_tree().create_timer(2.8).timeout
	if is_instance_valid(test_enemy):
		print("SPIRIT_TEST_DAMAGED=%s HP=%.0f/%.0f RINGS=%d" % [str(test_enemy.hp < start_hp), test_enemy.hp, start_hp, player.orbit_rings])
	else:
		print("SPIRIT_TEST_KILL=true RINGS=%d" % player.orbit_rings)

func _run_hurt_test() -> void:
	await get_tree().create_timer(0.5).timeout
	player.take_damage(1.0, player.global_position + Vector2(60, 0))
	print("HURT_TEST_FLASH=%s KNOCKBACK=%.0f" % [str(player.flash_time > 0.0), player.knockback.length()])

func _run_boss_test() -> void:
	await get_tree().create_timer(0.5).timeout
	spawn_ring_boss(1)
	var boss_node: EmberEnemy = null
	for child in enemies.get_children():
		if child is EmberEnemy and child.boss:
			boss_node = child
	if boss_node:
		boss_node.global_position = player.global_position + Vector2(player.orbit_radius, 0)
		boss_node.hp = 1.0
	await get_tree().create_timer(2.2).timeout
	print("BOSS_TEST_KILLS=%d SCALING=%.1f ALIVE=%d" % [bosses_killed, scaling, count_bosses()])

func _run_orbit_test() -> void:
	print("ORBIT_TEST_START")
	await get_tree().create_timer(0.4).timeout
	var test_enemy := EmberEnemy.new()
	test_enemy.setup(self, player, "chaser", 1.0, false, false)
	test_enemy.global_position = player.global_position + Vector2(player.orbit_radius, 0)
	test_enemy.speed = 0.0
	test_enemy.defeated.connect(func(_e, _v): print("ORBIT_TEST_KILL=true"))
	enemies.add_child(test_enemy)
	await get_tree().create_timer(2.5).timeout
	if is_instance_valid(test_enemy):
		print("ORBIT_TEST_DAMAGED=%s" % str(test_enemy.hp < test_enemy.max_hp))
	else:
		print("ORBIT_TEST_KILL=true")

func _run_pickup_test() -> void:
	await get_tree().create_timer(0.5).timeout
	spawn_weapon_pickup_at(player.global_position + Vector2(18, 0))
	await get_tree().create_timer(1.2).timeout
	print("PICKUP_TEST_BLADES=%d" % player.orbit_count)

func _notification(what: int) -> void:
	if not is_instance_valid(rotate_audio):
		return
	if what == NOTIFICATION_PAUSED:
		rotate_audio.stream_paused = true
	elif what == NOTIFICATION_UNPAUSED:
		rotate_audio.stream_paused = false

func _process(delta: float) -> void:
	if ended:
		return
	if is_instance_valid(rotate_audio) and is_instance_valid(player):
		var rotation_active := player.orbit_count >= 10
		var target_db := -20.0 if rotation_active else -60.0
		rotate_audio.volume_db = move_toward(rotate_audio.volume_db, target_db, delta * 24.0)
		rotate_audio.pitch_scale = clampf(player.orbit_speed / 3.0, 0.8, 2.4)
		if rotation_active and not rotate_audio.playing:
			rotate_audio.play()
		elif not rotation_active and rotate_audio.volume_db <= -55.0 and rotate_audio.playing:
			rotate_audio.stop()
	elapsed += delta
	orbit_gift_timer += delta
	if orbit_gift_timer >= orbit_gift_interval:
		orbit_gift_timer = 0.0
		if is_instance_valid(player) and player.alive:
			player.add_blade()
	enemy_lod_timer -= delta
	if enemy_lod_timer <= 0.0:
		enemy_lod_timer = 0.35
		if is_instance_valid(player):
			for enemy_node in enemies.get_children():
				if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
					continue
				var enemy := enemy_node as EmberEnemy
				var lod_range := 2400.0 if enemy.boss else (2200.0 if enemy.kind == "rival" else 1600.0)
				enemy.set_physics_process(enemy.global_position.distance_to(player.global_position) < lod_range)
	if dungeon_mode:
		_update_dungeon(delta)
	wave = 1 + int(elapsed / 38.0) + wave_bonus
	if wave != last_wave:
		last_wave = wave
		hud.show_toast("第 %d 波 · 敌人增强" % wave, Color("#ff9a8a"))
	camera.global_position = player.global_position
	camera_shake = maxf(0.0, camera_shake - delta * 26.0)
	if camera_shake > 0.01:
		camera.offset = Vector2(rng.randf_range(-camera_shake, camera_shake), rng.randf_range(-camera_shake, camera_shake))
	else:
		camera.offset = Vector2.ZERO
	spawn_timer -= delta
	pickup_timer -= delta
	var distance_m := distance_from_origin_meters()
	var swarm_mult := mini(16, 1 << int(elapsed / 180.0))
	var cap := mini(400, (16 + wave * 4 + int(distance_m / 10.0)) * swarm_mult + (dungeon_stage - 1) * 3)
	if not dungeon_mode and spawn_timer <= 0 and enemies.get_child_count() < cap:
		spawn_timer = maxf(0.06, (0.725 - wave * 0.045 - distance_m * 0.0015) / float(swarm_mult))
		var roll:=rng.randf();var kind:="chaser"
		if (level_id >= 1 or elapsed > 25) and roll > 0.52:
			kind = "shooter"
		if (level_id >= 2 or elapsed > 50) and roll > 0.78:
			kind = "tank"
		var elite_chance := 0.12 + level_id * 0.04 + minf(0.35, distance_m / 400.0)
		spawn_enemy(kind, elapsed > 55 and rng.randf() < elite_chance)
	if pickup_timer <= 0:
		pickup_timer = rng.randf_range(2.8, 5.0)
		spawn_weapon_pickup_at(position_around_player(220.0, 620.0))
	rival_timer -= delta
	if not dungeon_mode and rival_timer <= 0.0:
		rival_timer = rng.randf_range(10.0, 14.0)
		if count_rivals() < 8:
			spawn_rival()
	if not dungeon_mode:
		chest_timer -= delta * chest_rate_mult
		if chest_timer <= 0.0:
			chest_timer = rng.randf_range(11.0, 16.0)
			if chests.get_child_count() < 4:
				spawn_chest()
	var current_ring := int(distance_m / boss_ring_meters)
	if not dungeon_mode and current_ring >= next_boss_ring and count_bosses() < max_bosses:
		spawn_ring_boss(next_boss_ring)
		next_boss_ring += 1
	if not dungeon_mode and elapsed >= 360.0:
		var time_boss_cap := mini(8, max_bosses * (1 << int(elapsed / 360.0)))
		if count_bosses() < time_boss_cap:
			boss_backfill_timer -= delta
			if boss_backfill_timer <= 0.0:
				spawn_ring_boss(next_boss_ring, true)
				next_boss_ring += 1
				boss_backfill_timer = 1.0
	process_orbitals(delta)
	rival_duel_tick += 1
	if rival_duel_tick % 2 == 0:
		process_rival_blade_duels()
		process_rival_body_duels()
	despawn_far_enemies()
	if Input.is_action_just_pressed("restart") and ended:
		restart_game()
	update_hud()

func region_pixels() -> float:
	return region_meters * pixels_per_meter

func distance_from_origin_meters() -> float:
	if not is_instance_valid(player):
		return 0.0
	return player.global_position.distance_to(spawn_origin) / pixels_per_meter

func count_bosses() -> int:
	var total := 0
	for enemy_node in enemies.get_children():
		if is_instance_valid(enemy_node) and enemy_node is EmberEnemy and enemy_node.boss:
			total += 1
	return total

func shake_camera(amount: float) -> void:
	camera_shake = maxf(camera_shake, amount)

func spawn_ring_boss(ring_index: int, offscreen := false) -> EmberEnemy:
	if ended:
		return null
	var boss := EmberEnemy.new()
	var ring_scale := 1.0 + float(ring_index - 1) * 0.55
	boss.setup(self, player, "boss", scaling * (1.0 + elapsed / 600.0) * ring_scale, false, true, scaling * ring_scale, ring_index)
	boss.rival_blade_cap = 180
	var boss_blade_total := 10 * int(pow(2.0, float(bosses_killed)))
	if dungeon_mode and dungeon_stage == 1:
		boss_blade_total = maxi(2, int(boss_blade_total * 0.5))
	boss.rival_blade_count = mini(180, boss_blade_total)
	boss.rival_rings = 1
	if boss.rival_blade_count > 9:
		boss.rival_rings = 2
	if boss.rival_blade_count > 15:
		boss.rival_rings = 3
	boss.global_position = position_around_player(1050.0, 1400.0) if offscreen else position_around_player(520.0, 700.0)
	boss.defeated.connect(_on_enemy_defeated)
	enemies.add_child(boss)
	if not dungeon_mode:
		hud.show_toast("第 %d 区领主降临" % ring_index, Color("#ff9a62"))
	shake_camera(4.0)
	return boss

func position_around_player(min_distance: float, max_distance: float) -> Vector2:
	var angle := rng.randf_range(0.0, TAU)
	var distance := rng.randf_range(min_distance, max_distance)
	return player.global_position + Vector2.RIGHT.rotated(angle) * distance

func distance_scale() -> float:
	return 1.0 + distance_from_origin_meters() * distance_power_per_100m / 100.0

func magnet_radius() -> float:
	var bonus_m := 0.0
	if is_instance_valid(player):
		bonus_m = player.magnet_bonus_m
	return 150.0 + float(level - 1) * 5.0 + bonus_m * pixels_per_meter

func enemy_pickup_radius() -> float:
	return maxf(70.0, magnet_radius() * 0.55)

func spawn_enemy(kind: String, elite := false, boss := false, spawn_pos := Vector2.INF) -> void:
	if ended:
		return
	var dist_scale := distance_scale()
	var enemy := EmberEnemy.new()
	enemy.setup(self, player, kind, scaling * (1.0 + elapsed / 600.0) * dist_scale, elite, boss, scaling * dist_scale)
	var spawn_point: Vector2 = spawn_pos if spawn_pos != Vector2.INF else (position_around_player(460.0, 620.0) if boss else position_around_player(900.0, 1150.0))
	if dungeon_mode and is_instance_valid(dungeon_mask):
		spawn_point = dungeon_mask.clamp_position(spawn_point)
		if dungeon_mask.is_blocked_at(spawn_point):
			spawn_point = dungeon_mask.nearest_point(spawn_point)
	enemy.global_position = spawn_point
	enemy.defeated.connect(_on_enemy_defeated)
	enemies.add_child(enemy)

func _spawn_dungeon_population() -> void:
	var total := 0.0
	for i in range(dungeon_path.size() - 1):
		total += dungeon_path[i].distance_to(dungeon_path[i + 1])
	var mob_count := mini(260, 80 + (dungeon_stage - 1) * 20)
	for i in mob_count:
		var u := float(i) / float(maxi(1, mob_count - 1))
		var t := 0.02 + 0.96 * (1.0 - pow(1.0 - u, 1.45))
		var pos := _path_point_at(total * t)
		var ahead := _path_point_at(minf(total, total * t + 10.0))
		var side := (ahead - pos).normalized().orthogonal()
		pos += side * rng.randf_range(-220.0, 220.0)
		var kind := "chaser"
		if i % 5 == 0:
			kind = "shooter"
		elif i % 7 == 0:
			kind = "tank"
		spawn_enemy(kind, i % 12 == 0, false, pos)
	for i in 3:
		spawn_rival(_path_point_at(total * (0.18 + 0.26 * float(i))), false)
	for i in 8 + extra_chests:
		var t := 0.10 + 0.78 * float(i) / 7.0
		var chest_pos := _path_point_at(total * t)
		var ahead := _path_point_at(minf(total, total * t + 10.0))
		var chest_side := (ahead - chest_pos).normalized().orthogonal()
		chest_pos += chest_side * (220.0 if i % 2 == 0 else -220.0)
		spawn_chest(chest_pos, false)

func count_rivals() -> int:
	var total := 0
	for enemy_node in enemies.get_children():
		if is_instance_valid(enemy_node) and enemy_node is EmberEnemy and enemy_node.kind == "rival":
			total += 1
	return total

func _nerf_stage1_guardian(enemy: EmberEnemy, is_boss: bool) -> void:
	if not dungeon_mode or dungeon_stage != 1 or not is_instance_valid(enemy):
		return
	enemy.rival_blade_strength_mult *= 0.6667
	for i in enemy.rival_blade_strengths.size():
		enemy.rival_blade_strengths[i] *= 0.6667
	if is_boss:
		enemy.rival_interval *= 1.6

func spawn_rival(spawn_pos := Vector2.INF, announce := true) -> void:
	if ended:
		return
	var rival := EmberEnemy.new()
	rival.setup(self, player, "rival", (1.0 + elapsed / 900.0) * distance_scale(), false, false, scaling * distance_scale())
	rival.rival_blade_cap = player.max_potential_blades()
	var rival_blade_total := 10 * int(pow(2.0, float(bosses_killed)))
	if dungeon_mode and dungeon_stage == 1:
		rival_blade_total = maxi(2, int(rival_blade_total * 0.5))
	rival.rival_blade_count = mini(rival.rival_blade_cap, rival_blade_total)
	var size_growth := mini(maxi(0, 10 - rival.rival_blade_size_stacks), bosses_killed)
	rival.rival_blade_scale *= pow(1.3, float(size_growth))
	rival.rival_blade_size_stacks += size_growth
	var rival_point: Vector2 = spawn_pos if spawn_pos != Vector2.INF else position_around_player(560.0, 820.0)
	if dungeon_mode and is_instance_valid(dungeon_mask):
		rival_point = dungeon_mask.clamp_position(rival_point)
		if dungeon_mask.is_blocked_at(rival_point):
			rival_point = dungeon_mask.nearest_point(rival_point)
	rival.global_position = rival_point
	rival.defeated.connect(_on_enemy_defeated)
	enemies.add_child(rival)
	_nerf_stage1_guardian(rival, false)
	if announce:
		hud.show_toast("游荡剑士出现 · 小心飞剑被夺", Color("#ff9a8a"))

func spawn_chest(spawn_pos := Vector2.INF, announce := true) -> void:
	if ended:
		return
	var chest := TreasureChestScript.new()
	chest.setup(self)
	var chest_point: Vector2 = spawn_pos if spawn_pos != Vector2.INF else position_around_player(380.0, 660.0)
	if dungeon_mode and is_instance_valid(dungeon_mask) and dungeon_mask.is_blocked_at(chest_point):
		chest_point = dungeon_mask.nearest_point(chest_point)
	chest.global_position = chest_point
	chests.add_child(chest)
	if announce:
		hud.show_toast("发现余烬宝箱 · 用飞剑击破", Color("#ffd478"))

func cast_hostile_spirit_sword(origin: Vector2, amount: float, angle_offset := 0.0) -> void:
	if ended:
		return
	var direction := (player.global_position - origin).normalized().rotated(angle_offset)
	var sword := SpiritSwordScript.new()
	sword.setup(self, direction, amount, Color("#ff7a6a"), true)
	sword.global_position = origin + direction * 26.0
	effects.add_child(sword)

func on_rival_contact() -> void:
	scatter_player_blades(1)
	shake_camera(3.0)

func on_rival_sword_hit_player() -> void:
	scatter_player_blades(2)
	shake_camera(3.5)

func scatter_player_blades(amount: int) -> void:
	if not is_instance_valid(player) or player.orbit_count <= 0:
		return
	var lost := player.remove_blades(amount)
	if lost <= 0:
		return
	blades_scattered += lost
	for i in lost:
		var offset := _drop_scatter(560.0, 980.0)
		spawn_weapon_pickup_at(player.global_position + offset, 2.0, offset.normalized() * 520.0)
	hud.show_toast("飞剑散落！", Color("#9fe8ff"))
	spawn_burst(player.global_position, Color("#9fe8ff"), 18)

func grant_random_talent() -> void:
	var pool := available_upgrades()
	if pool.is_empty():
		return
	var chosen: String = pool[rng.randi_range(0, pool.size() - 1)]
	player.apply_upgrade(chosen)
	talents_granted += 1
	var data: Dictionary = hud.upgrade_data[chosen]
	hud.show_toast("获得天赋：" + str(data["name"]), Color("#ffd478"))
	spawn_burst(player.global_position, Color("#ffd478"), 26)
	update_hud()

func open_chest(pos: Vector2) -> void:
	chests_opened += 1
	var sword_drops := rng.randi_range(1, 5)
	for i in sword_drops:
		var offset := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(30.0, 90.0)
		spawn_weapon_pickup_at(pos + offset)
	if rng.randf() < 0.05:
		_spawn_talent_orb(pos + Vector2(0, -10))
	if dungeon_mode:
		var chest_gold := int(float(rng.randi_range(5, 16)) * gold_gain_mult)
		spawn_loot_drop(pos, "金币", chest_gold)
		for i in rng.randi_range(1, 3):
			spawn_loot_drop(pos, random_material_kind(), 1)
		spawn_loot_drop(pos, "灵石", 1)
		if rng.randf() < 0.45 + spirit_stone_bonus:
			spawn_loot_drop(pos, "灵石", 1)
	shake_camera(5.0)
	spawn_burst(pos, Color("#ffd478"), 40)
	hud.show_toast("宝箱开启！", Color("#ffd478"))

func despawn_far_enemies() -> void:
	if dungeon_mode:
		return
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node):
			continue
		var despawn_distance := 1800.0
		if enemy_node is EmberEnemy and enemy_node.kind == "rival":
			despawn_distance = 2400.0
		elif enemy_node is EmberEnemy and enemy_node.boss:
			despawn_distance = 3000.0
		if enemy_node.global_position.distance_to(player.global_position) > despawn_distance:
			enemy_node.queue_free()
	for pickup_node in pickups.get_children():
		if not is_instance_valid(pickup_node):
			continue
		if pickup_node.global_position.distance_to(player.global_position) > 2500.0:
			pickup_node.queue_free()
	for chest_node in chests.get_children():
		if not is_instance_valid(chest_node):
			continue
		if chest_node.global_position.distance_to(player.global_position) > 2600.0:
			chest_node.queue_free()

func _drop_scatter(min_distance: float, max_distance: float) -> Vector2:
	var t := pow(rng.randf(), 0.85)
	var distance := lerpf(min_distance, max_distance, t)
	return Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * distance

func _drop_broken_blade(pos: Vector2, toss: Vector2, delay := 0.4) -> void:
	if rng.randf() < 0.5:
		spawn_weapon_pickup_at(pos, delay, toss)
		spawn_burst(pos, Color("#ffd478"), 7)
	else:
		spawn_burst(pos, Color("#8da8aa"), 6)

func spawn_weapon_pickup_at(pos: Vector2, delay := 0.0, toss := Vector2.ZERO) -> void:
	var tint := Color("#ffd478")
	if level_id == 1:
		tint = Color("#8fd8f0")
	elif level_id == 2:
		tint = Color("#ff9a62")
	var pickup := PickupScript.new()
	pickup.setup(self, player, tint, delay, toss)
	pickup.global_position = pos
	pickups.add_child(pickup)

func _spawn_talent_orb(pos: Vector2) -> void:
	var orb := TalentOrbScript.new()
	orb.setup(self, player)
	orb.global_position = pos
	pickups.add_child(orb)

func spawn_orbit_weapon_pickup(pos: Vector2, id: String) -> void:
	var orb := OrbitWeaponPickupScript.new()
	orb.setup(self, player, id)
	orb.global_position = pos
	pickups.add_child(orb)

func nearest_weapon_pickup(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_distance := 1.0e20
	for pickup_node in pickups.get_children():
		if not is_instance_valid(pickup_node) or not pickup_node is WeaponPickup:
			continue
		var pickup := pickup_node as WeaponPickup
		if pickup.is_protected():
			continue
		var distance: float = pickup.global_position.distance_squared_to(pos)
		if distance < best_distance:
			best_distance = distance
			best = pickup
	return best

func nearest_rival_for_bar() -> EmberEnemy:
	var best: EmberEnemy = null
	var best_distance := 1.0e20
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.kind != "rival":
			continue
		var distance: float = enemy.global_position.distance_to(player.global_position)
		if distance > 900.0:
			continue
		if enemy.hp >= enemy.max_hp and distance > 520.0:
			continue
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best

func nearest_chest(pos: Vector2) -> TreasureChest:
	var best: TreasureChest = null
	var best_distance := 1.0e20
	for chest_node in chests.get_children():
		if not is_instance_valid(chest_node) or not chest_node is TreasureChest:
			continue
		var chest := chest_node as TreasureChest
		var distance: float = chest.global_position.distance_squared_to(pos)
		if distance < best_distance:
			best_distance = distance
			best = chest
	return best

func nearest_sword_target(pos: Vector2) -> Node2D:
	var chest := nearest_chest(pos)
	if is_instance_valid(chest) and chest.global_position.distance_to(pos) < 440.0:
		return chest
	return nearest_enemy(pos)

func nearest_enemy(pos: Vector2) -> EmberEnemy:
	var best: EmberEnemy = null
	var best_distance := 1.0e20
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.hp <= 0.0:
			continue
		var distance: float = enemy.global_position.distance_squared_to(pos)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best

func cast_spirit_swords(count: int, amount: float) -> void:
	if not is_instance_valid(player) or ended:
		return
	var origin := player.global_position
	var base_dir := player.aim_dir
	var target := nearest_enemy(origin)
	if is_instance_valid(target):
		base_dir = (target.global_position - origin).normalized()
	var tint := Color("#9fe8ff") if level_id != 2 else Color("#ffc27a")
	if is_instance_valid(state):
		tint = state.weapon_color()
	for i in count:
		var offset_angle := (i - (count - 1) * 0.5) * 0.22
		var launch_dir := base_dir.rotated(offset_angle)
		var sword := SpiritSwordScript.new()
		sword.setup(self, launch_dir, amount, tint, false, player.spirit_size_mult)
		sword.global_position = origin + launch_dir * 28.0
		effects.add_child(sword)
	shake_camera(1.0)

func process_orbitals(_delta: float) -> void:
	if not is_instance_valid(player) or player.orbit_count <= 0:
		return
	var now := Time.get_ticks_msec()
	var broken_rival_blades: Array = []
	var broad_radius := player.ring_radius(player.orbit_rings - 1) + 90.0
	var nearby_enemies: Array[EmberEnemy] = []
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var near_enemy := enemy_node as EmberEnemy
		if near_enemy.global_position.distance_squared_to(player.global_position) <= broad_radius * broad_radius:
			nearby_enemies.append(near_enemy)
	for i in player.orbit_count:
		var blade_pos := player.blade_position(i)
		for enemy_node in nearby_enemies:
			if not is_instance_valid(enemy_node):
				continue
			var radius := 46.0 if enemy_node.boss else (32.0 if enemy_node.elite else 24.0)
			if enemy_node.global_position.distance_to(blade_pos) > radius + 14.0 * player.blade_size_mult:
				continue
			var key: int = i * 1000000007 + int(enemy_node.get_instance_id())
			if now < int(blade_cooldowns.get(key, 0)):
				continue
			blade_cooldowns[key] = now + 350
			var crit := rng.randf() < player.crit_chance
			var orbit_hit_damage := blade_damage * player.damage_multiplier * player.orbit_damage_mult * player.level_damage_mult
			if crit:
				orbit_hit_damage *= player.crit_damage_mult
			if enemy_node.boss:
				orbit_hit_damage *= boss_damage_mult
			var ignite_hit: bool = player.burn or player.flame_talent
			enemy_node.take_damage(orbit_hit_damage, ignite_hit, crit)
			if player.weapon_poison and enemy_node.is_inside_tree():
				enemy_node.apply_poison(maxf(2.0, orbit_hit_damage * 0.10), player.weapon_poison_duration)
			spawn_blade_hit_effect(blade_pos, player.orbit_weapon_tint)
			if crit:
				spawn_burst(blade_pos, Color("#ffd24a"), 8)
				shake_camera(2.2)
			var knock_force := maxf(player.blade_knockback, 24.0)
			if player.wind_talent:
				knock_force = maxf(knock_force, 30.0)
			var push_dir: Vector2 = (enemy_node.global_position - player.global_position).normalized()
			if knock_force > 0.0:
				enemy_node.apply_knockback(push_dir * knock_force * (0.35 if enemy_node.boss else 1.0))
			if player.orbit_recoil_cd <= 0.0:
				player.apply_orbit_recoil(-push_dir, 200.0)
			if player.thunder_talent:
				try_lightning_on(enemy_node, orbit_hit_damage * 0.8, 0.22)
			if crit and player.crit_thunder_talent:
				try_lightning_on(enemy_node, orbit_hit_damage * 0.7, 1.0)
			if player.lifesteal > 0:
				player.heal(blade_damage * player.lifesteal)
			if player.flame_talent:
				spawn_burst(blade_pos, Color("#ff7048"), 5)
			elif player.wind_talent:
				spawn_burst(blade_pos, Color("#7fe6b0"), 4)
			elif player.thunder_talent:
				spawn_burst(blade_pos, Color("#9fd8ff"), 4)
			else:
				spawn_burst(blade_pos, Color("#f0bd63"), 3)
			player.damage_blade(i, 2.0 if enemy_node.boss else 1.0)
		for chest_node in chests.get_children():
			if not is_instance_valid(chest_node) or not chest_node is TreasureChest:
				continue
			var chest := chest_node as TreasureChest
			var chest_center := chest.global_position
			var blade_near := chest_center.distance_to(blade_pos) <= 56.0 * player.blade_size_mult
			var player_near := chest_center.distance_to(player.global_position) <= 76.0
			if not blade_near and not player_near:
				continue
			var chest_key: int = -int(chest.get_instance_id()) - 1
			if now < int(blade_cooldowns.get(chest_key, 0)):
				continue
			blade_cooldowns[chest_key] = now + 380
			chest.take_spirit_hit(blade_damage * player.damage_multiplier * 0.8)
			spawn_burst(chest_center, Color("#ffd478"), 4)
			shake_camera(1.0)
		for sword_node in effects.get_children():
			if not is_instance_valid(sword_node) or not sword_node is SpiritSword:
				continue
			var hostile_sword := sword_node as SpiritSword
			if not hostile_sword.hostile:
				continue
			if hostile_sword.global_position.distance_to(blade_pos) > 34.0 * player.blade_size_mult:
				continue
			var cancel_pos := hostile_sword.global_position
			hostile_sword.queue_free()
			spawn_weapon_pickup_at(cancel_pos, 0.4)
			spawn_burst(cancel_pos, Color("#9fe8ff"), 10)
			spawn_blade_hit_effect(cancel_pos, Color("#9fe8ff"))
			play_sword_clash()
			shake_camera(1.2)
			player.damage_blade(i, 8.0)
		for proj_node in projectiles.get_children():
			if not is_instance_valid(proj_node) or not proj_node is EmberProjectile:
				continue
			var enemy_bullet := proj_node as EmberProjectile
			if enemy_bullet.friendly:
				continue
			if enemy_bullet.global_position.distance_to(blade_pos) > 32.0 * player.blade_size_mult:
				continue
			if enemy_bullet.take_hit(blade_damage * player.damage_multiplier * 0.7, -i - 1):
				player.damage_blade(i, 5.0)
		for enemy_node in enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			var rival := enemy_node as EmberEnemy
			if rival.kind != "rival" and not rival.boss:
				continue
			for j in rival.rival_blades.size():
				var rival_blade_pos: Vector2 = rival.global_position + rival.rival_blades[j].position
				if rival_blade_pos.distance_to(blade_pos) > 30.0 * player.blade_size_mult:
					continue
				var contact_key: int = i * 1000 + j
				if now < int(blade_contact_cd.get(contact_key, 0)):
					continue
				blade_contact_cd[contact_key] = now + 420
				player.damage_blade(i, 9.0)
				if rival.damage_rival_blade(j, 9.0):
					broken_rival_blades.append({"rival": rival, "index": j, "pos": rival_blade_pos})
				spawn_burst(blade_pos, Color("#ff9a8a"), 2)
				spawn_blade_hit_effect(rival_blade_pos, Color("#ff9a8a"))
				play_sword_clash()
				if player.thunder_talent:
					try_lightning_on(rival, blade_damage * player.damage_multiplier * player.level_damage_mult * 0.8, 0.25)
	if not broken_rival_blades.is_empty():
		var groups: Dictionary = {}
		for entry in broken_rival_blades:
			var rival: EmberEnemy = entry["rival"]
			if not is_instance_valid(rival):
				continue
			if not groups.has(rival):
				groups[rival] = []
			groups[rival].append(entry)
		for rival in groups.keys():
			var entries: Array = groups[rival]
			entries.sort_custom(func(a, b): return int(a["index"]) > int(b["index"]))
			for entry in entries:
				var drop_pos: Vector2 = entry["pos"]
				var toss_dir: Vector2 = drop_pos - rival.global_position
				rival.remove_rival_blade_at(int(entry["index"]))
				spawn_weapon_pickup_at(drop_pos, 0.4, toss_dir.normalized() * 280.0)
				spawn_burst(drop_pos, Color("#ff9a8a"), 6)
	var broken_any := false
	for idx in range(player.blade_strengths.size() - 1, -1, -1):
		if player.blade_strengths[idx] <= 0.0:
			var drop_pos := player.blade_position(idx) + _drop_scatter(70.0, 700.0)
			var toss_dir := drop_pos - player.global_position
			if toss_dir.length() < 1.0:
				toss_dir = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU))
			player.remove_blade_at(idx)
			_drop_broken_blade(drop_pos, toss_dir.normalized() * rng.randf_range(480.0, 1050.0), 2.0)
			broken_any = true
	if broken_any:
		shake_camera(1.2)
	if blade_cooldowns.size() > 1200:
		for key in blade_cooldowns.keys():
			if int(blade_cooldowns[key]) < now:
				blade_cooldowns.erase(key)

func _resolve_rival_blade_breaks(entries: Array) -> void:
	if entries.is_empty():
		return
	var groups: Dictionary = {}
	for entry in entries:
		var rival: EmberEnemy = entry["rival"]
		if not is_instance_valid(rival):
			continue
		if not groups.has(rival):
			groups[rival] = []
		groups[rival].append(entry)
	for rival in groups.keys():
		var rival_entries: Array = groups[rival]
		rival_entries.sort_custom(func(a, b): return int(a["index"]) > int(b["index"]))
		for entry in rival_entries:
			var drop_pos: Vector2 = entry["pos"] + _drop_scatter(70.0, 700.0)
			var toss_dir: Vector2 = drop_pos - rival.global_position
			rival.remove_rival_blade_at(int(entry["index"]))
			_drop_broken_blade(drop_pos, toss_dir.normalized() * rng.randf_range(480.0, 1050.0), 2.0)

func process_rival_blade_duels() -> void:
	var entries: Array = []
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.kind != "rival" and not enemy.boss:
			continue
		for j in enemy.rival_blades.size():
			if not is_instance_valid(enemy.rival_blades[j]):
				continue
			var blade_pos: Vector2 = enemy.global_position + enemy.rival_blades[j].position
			var cell := Vector2i(floori(blade_pos.x / 48.0), floori(blade_pos.y / 48.0))
			entries.append({"rival": enemy, "index": j, "pos": blade_pos, "cell": cell})
	if entries.size() < 2:
		return
	var grid: Dictionary = {}
	for entry in entries:
		var cell: Vector2i = entry["cell"]
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(entry)
	var now := Time.get_ticks_msec()
	var seen: Dictionary = {}
	var broken: Array = []
	for entry in entries:
		var cell: Vector2i = entry["cell"]
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var near_cell := cell + Vector2i(dx, dy)
				if not grid.has(near_cell):
					continue
				for other in grid[near_cell]:
					var enemy_a: EmberEnemy = entry["rival"]
					var enemy_b: EmberEnemy = other["rival"]
					if enemy_a == enemy_b:
						continue
					var id_a := int(enemy_a.get_instance_id())
					var id_b := int(enemy_b.get_instance_id())
					var idx_a := int(entry["index"])
					var idx_b := int(other["index"])
					if id_a > id_b:
						var tmp_id := id_a
						id_a = id_b
						id_b = tmp_id
						var tmp_idx := idx_a
						idx_a = idx_b
						idx_b = tmp_idx
					var pair_key := "%d:%d-%d:%d" % [id_a, idx_a, id_b, idx_b]
					if seen.has(pair_key):
						continue
					seen[pair_key] = true
					var pos_a: Vector2 = entry["pos"]
					var pos_b: Vector2 = other["pos"]
					if pos_a.distance_to(pos_b) > 30.0:
						continue
					if now < int(rival_duel_cd.get(pair_key, 0)):
						continue
					rival_duel_cd[pair_key] = now + 420
					enemy_a.note_rival_hit(enemy_b, 9.0)
					enemy_b.note_rival_hit(enemy_a, 9.0)
					play_sword_clash()
					var clash_mid: Vector2 = (entry["pos"] + other["pos"]) * 0.5
					spawn_blade_hit_effect(clash_mid, Color("#ffd478"))
					spawn_burst(clash_mid, Color("#ffd478"), 5)
					if enemy_a.damage_rival_blade(idx_a, 9.0):
						broken.append(entry)
					if enemy_b.damage_rival_blade(idx_b, 9.0):
						broken.append(other)
	_resolve_rival_blade_breaks(broken)
	if rival_duel_cd.size() > 2500:
		for key in rival_duel_cd.keys():
			if int(rival_duel_cd[key]) < now:
				rival_duel_cd.erase(key)

func process_rival_body_duels() -> void:
	var rivals: Array[EmberEnemy] = []
	for enemy_node in enemies.get_children():
		if is_instance_valid(enemy_node) and enemy_node is EmberEnemy and enemy_node.kind == "rival":
			rivals.append(enemy_node)
	if rivals.size() < 2:
		return
	var now := Time.get_ticks_msec()
	for i in rivals.size():
		for j in range(i + 1, rivals.size()):
			var a := rivals[i]
			var b := rivals[j]
			if not is_instance_valid(a) or not is_instance_valid(b):
				continue
			if a.global_position.distance_to(b.global_position) > 72.0:
				continue
			var key := "%d-%d" % [int(a.get_instance_id()), int(b.get_instance_id())]
			if now < int(rival_body_cd.get(key, 0)):
				continue
			rival_body_cd[key] = now + 1300
			var mid := (a.global_position + b.global_position) * 0.5
			var push_dir := (b.global_position - a.global_position).normalized()
			a.apply_knockback(-push_dir * 160.0)
			b.apply_knockback(push_dir * 160.0)
			if is_instance_valid(player) and player.thunder_talent:
				var body_lightning_damage := blade_damage * player.damage_multiplier * player.level_damage_mult * 1.5
				try_lightning_on(a, body_lightning_damage, 1.0)
				try_lightning_on(b, body_lightning_damage, 1.0)
			var broken: Array = []
			for rival in [a, b]:
				if rival.rival_blade_count > 0 and not rival.rival_blades.is_empty():
					var blade_pos: Vector2 = rival.global_position + rival.rival_blades[0].position
					if rival.damage_rival_blade(0, 9999.0):
						broken.append({"rival": rival, "index": 0, "pos": blade_pos})
			if not broken.is_empty():
				_resolve_rival_blade_breaks(broken)
			spawn_blade_hit_effect(mid, Color("#ffd478"))
			spawn_burst(mid, Color("#ffd478"), 8)
			play_sword_clash()
			shake_camera(1.8)
	if rival_body_cd.size() > 400:
		for key in rival_body_cd.keys():
			if int(rival_body_cd[key]) < now:
				rival_body_cd.erase(key)

func perform_melee_attack(origin: Vector2, direction: Vector2, amount: float, reach: float, arc_degrees: float, knockback: float, tint: Color, ignite: bool) -> void:
	var slash := MeleeSlash.new()
	slash.setup(origin, direction, reach, arc_degrees, tint)
	effects.add_child(slash)
	var half_arc := deg_to_rad(arc_degrees) * 0.5
	var hit_count := 0
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var offset: Vector2 = enemy_node.global_position - origin
		if offset.length() > reach + (28.0 if enemy_node.boss else 14.0):
			continue
		if absf(direction.angle_to(offset.normalized())) > half_arc:
			continue
		enemy_node.take_damage(amount, ignite)
		enemy_node.apply_knockback(offset.normalized() * knockback * (0.25 if enemy_node.boss else 1.0))
		hit_count += 1
		if player.lifesteal > 0:
			player.heal(amount * player.lifesteal)
	spawn_burst(origin + direction * reach * 0.75, tint, 5 + hit_count * 2)
	if hit_count > 0:
		shake_camera(2.6)
	for chest_node in chests.get_children():
		if not is_instance_valid(chest_node) or not chest_node is TreasureChest:
			continue
		var chest := chest_node as TreasureChest
		var chest_offset: Vector2 = chest.global_position - origin
		if chest_offset.length() > reach + 40.0:
			continue
		if absf(direction.angle_to(chest_offset.normalized())) > half_arc:
			continue
		chest.take_spirit_hit(amount * 0.6)

func spawn_player_projectile(pos:Vector2,dir:Vector2,amount:float,speed:float,pierce:int,burn:bool,life_mult := 1.0)->void:
	var p:=EmberProjectile.new();p.setup(self,dir,amount,speed,true,pierce,burn);p.lifetime = 540.0 / maxf(1.0, speed) * life_mult;p.global_position=pos;projectiles.add_child(p)
func spawn_enemy_projectile(pos:Vector2,dir:Vector2,amount:float,speed:float,source_level := 1)->void:
	var p:=EmberProjectile.new();p.setup(self,dir,amount,speed,false);p.set_durability(source_level);p.global_position=pos;projectiles.add_child(p)

func player_nova(pos:Vector2,amount:float)->void:
	var skill_visual := SkillVisual.new()
	skill_visual.setup(pos, Color("#62e5c8"))
	effects.add_child(skill_visual)
	spawn_burst(pos,Color("#57d6be"),32)
	for e in enemies.get_children():
		if is_instance_valid(e) and e.global_position.distance_to(pos)<190:e.take_damage(amount,true)

func spawn_burst(pos:Vector2,color:Color,count:int)->void:
	var burst:=BurstEffect.new();burst.setup(pos,color,count);effects.add_child(burst)

func play_monster_hit() -> void:
	var now := Time.get_ticks_msec()
	if now - last_monster_hit_ms < 85:
		return
	last_monster_hit_ms = now
	var audio := AudioStreamPlayer.new()
	audio.stream = MONSTER_HIT_SOUND
	audio.volume_db = -11.0
	audio.max_polyphony = 1
	add_child(audio)
	audio.play()
	get_tree().create_timer(0.50).timeout.connect(func():
		if is_instance_valid(audio):
			audio.queue_free()
	)

func play_chest_hit() -> void:
	var now := Time.get_ticks_msec()
	if now - last_chest_hit_ms < 80:
		return
	last_chest_hit_ms = now
	var audio := AudioStreamPlayer.new()
	audio.stream = MONSTER_HIT_SOUND
	audio.volume_db = -8.0
	audio.pitch_scale = 0.82
	audio.max_polyphony = 1
	add_child(audio)
	audio.play()
	get_tree().create_timer(0.50).timeout.connect(func():
		if is_instance_valid(audio):
			audio.queue_free()
	)

func spawn_blade_hit_effect(pos: Vector2, tint: Color) -> void:
	var spark := BladeHitSpark.new()
	spark.setup(pos, tint)
	effects.add_child(spark)

func play_sword_clash() -> void:
	var now := Time.get_ticks_msec()
	if now - last_impact_sound_ms < 90:
		return
	last_impact_sound_ms = now
	var audio := AudioStreamPlayer.new()
	audio.stream = IMPACT_SOUND
	audio.volume_db = -9.0
	audio.max_polyphony = 1
	add_child(audio)
	audio.play()
	get_tree().create_timer(0.30).timeout.connect(func():
		if is_instance_valid(audio):
			audio.queue_free()
	)

func play_blade_impact(pos: Vector2, tint: Color) -> void:
	spawn_blade_hit_effect(pos, tint)
	play_sword_clash()

func spawn_enemy_death(pos:Vector2,color:Color,is_boss:bool)->void:
	spawn_burst(pos,color,34 if is_boss else 16)
	var ring:=DeathRing.new()
	ring.setup(pos,color,150.0 if is_boss else 64.0)
	effects.add_child(ring)
	shake_camera(4.5 if is_boss else 2.0)

func on_spirit_sword_hit(enemy: EmberEnemy, damage: float, bounce_depth := 0) -> void:
	if not is_instance_valid(enemy) or enemy.hp <= 0.0:
		return
	if is_instance_valid(player) and player.weapon_poison:
		enemy.apply_poison(maxf(2.0, damage * 0.10), player.weapon_poison_duration)
		spawn_burst(enemy.global_position, Color("#8ee36b"), 8)
	if is_instance_valid(player) and player.spirit_bounces > 0 and bounce_depth < player.spirit_bounces:
		_spawn_ricochet_sword(enemy, damage * 0.75, bounce_depth + 1)
	if is_instance_valid(player) and player.spirit_thunder_talent:
		try_lightning_on(enemy, damage * 0.8, 1.0)

func _spawn_ricochet_sword(from_enemy: EmberEnemy, damage: float, depth: int) -> void:
	var next_enemy: EmberEnemy = null
	var best := 520.0
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy == from_enemy or enemy.hp <= 0.0:
			continue
		var d := from_enemy.global_position.distance_to(enemy.global_position)
		if d < best:
			best = d
			next_enemy = enemy
	if not is_instance_valid(next_enemy):
		return
	var dir := (next_enemy.global_position - from_enemy.global_position).normalized()
	var sword := SpiritSwordScript.new()
	sword.setup(self, dir, damage, Color("#ffd36b"), false, player.spirit_size_mult * 0.85)
	sword.ignore_enemy = from_enemy
	sword.bounce_depth = depth
	sword.global_position = from_enemy.global_position + dir * 24.0
	effects.add_child(sword)

func on_player_dash(pos: Vector2) -> void:
	if not is_instance_valid(player) or not player.dash_thunder_talent:
		return
	var nearest: EmberEnemy = null
	var best := 300.0
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.hp <= 0.0:
			continue
		var distance: float = pos.distance_to(enemy.global_position)
		if distance < best:
			best = distance
			nearest = enemy
	if nearest:
		try_lightning_on(nearest, blade_damage * player.damage_multiplier * 1.2, 1.0)

func try_lightning_on(target: EmberEnemy, damage: float, chance := 1.0) -> bool:
	if not is_instance_valid(target) or target.hp <= 0.0:
		return false
	var now := Time.get_ticks_msec()
	var key := int(target.get_instance_id())
	if now < int(lightning_cd.get(key, 0)):
		return false
	if chance < 1.0 and rng.randf() > chance:
		return false
	lightning_cd[key] = now + 700
	spawn_lightning_strike(target.global_position, damage, target)
	return true

func spawn_lightning_strike(pos: Vector2, damage: float, target: EmberEnemy) -> void:
	var bolt := LightningStrike.new()
	bolt.setup(pos)
	effects.add_child(bolt)
	spawn_burst(pos, Color("#bfe8ff"), 22)
	shake_camera(3.0)
	if is_instance_valid(target) and target.hp > 0.0:
		target.take_damage(damage, false, true)
func hit_flash(pos:Vector2,color:Color)->void:
	var burst:=BurstEffect.new();burst.setup(pos,color,10);effects.add_child(burst)
func spawn_damage_number(pos:Vector2,amount:float,strong:bool)->void:
	var l:=Label.new()
	l.text=str(int(amount))
	l.position=pos+Vector2(rng.randf_range(-10,10),-26)
	l.add_theme_font_size_override("font_size",26 if strong else 17)
	l.add_theme_color_override("font_color",Color("#ffd478") if strong else Color("#eaf5f1"))
	l.add_theme_color_override("font_outline_color",Color("#1b0f08"))
	l.add_theme_constant_override("outline_size",4)
	l.add_theme_color_override("font_shadow_color",Color("#1b0f08"))
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.pivot_offset=Vector2(18,12)
	l.scale=Vector2(1.15,1.15)
	l.z_index=30
	effects.add_child(l)
	var peak:=Vector2(1.85,1.85) if strong else Vector2(1.55,1.55)
	var pop:=create_tween()
	pop.tween_property(l,"scale",Vector2(0.55,0.55),0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	pop.tween_property(l,"scale",peak,0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(l,"scale",Vector2.ONE,0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var float_tw:=create_tween()
	float_tw.set_parallel()
	float_tw.tween_property(l,"position:y",l.position.y-44.0,0.66)
	float_tw.tween_property(l,"modulate:a",0.0,0.42).set_delay(0.22)
	float_tw.chain().tween_callback(l.queue_free)

func spawn_gold_text(pos: Vector2, amount: int) -> void:
	var l := Label.new()
	l.text = "+%dG" % amount
	l.position = pos + Vector2(-14, -40)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color("#ffd36b"))
	l.add_theme_color_override("font_outline_color", Color("#1b0f08"))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 30
	effects.add_child(l)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 34.0, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(l.queue_free)

func add_run_gold(amount: int) -> void:
	run_gold += maxi(0, amount)
	update_hud()

func add_run_material(kind: String, amount: int) -> void:
	run_materials[kind] = int(run_materials.get(kind, 0)) + maxi(0, amount)
	update_hud()

func random_material_kind() -> String:
	var kinds := ["玄铁", "灵石", "灵石", "妖丹"]
	return kinds[rng.randi_range(0, kinds.size() - 1)]

func spawn_loot_drop(pos: Vector2, kind: String, amount: int) -> void:
	var loot := MaterialPickupScript.new()
	loot.setup(self, kind, amount, LOOT_ICONS.get(kind, LOOT_ICONS["金币"]), LOOT_COLORS.get(kind, Color.WHITE))
	loot.global_position = pos + Vector2(rng.randf_range(-26, 26), rng.randf_range(-22, 22))
	pickups.add_child(loot)

func collect_loot(kind: String, amount: int) -> void:
	if kind == "金币":
		add_run_gold(amount)
	else:
		add_run_material(kind, amount)

func _on_enemy_defeated(enemy:EmberEnemy,value:int)->void:
	kills+=1
	player.register_kill()
	if dungeon_mode and (enemy.kind == "rival" or enemy.boss):
		grant_random_talent()
	if dungeon_mode and enemy.boss and enemy != dungeon_final_boss:
		force_level_up()
	if dungeon_mode and enemy == dungeon_final_boss:
		spawn_loot_drop(enemy.global_position, "金币", int(120.0 * gold_gain_mult))
		for i in 5:
			spawn_loot_drop(enemy.global_position, random_material_kind(), 2)
		spawn_loot_drop(enemy.global_position, "灵石", 3)
		_finish_dungeon()
		return
	if dungeon_mode:
		var gold_drop := int(float(2 + (4 if enemy.elite else 0) + (10 if enemy.boss else 0)) * gold_gain_mult)
		spawn_loot_drop(enemy.global_position, "金币", gold_drop)
		if enemy.elite or enemy.boss:
			spawn_loot_drop(enemy.global_position, random_material_kind(), 1 + (2 if enemy.boss else 0))
		elif rng.randf() < 0.28:
			spawn_loot_drop(enemy.global_position, random_material_kind(), 1)
		if enemy.boss or rng.randf() < 0.18 + spirit_stone_bonus:
			spawn_loot_drop(enemy.global_position, "灵石", 1 + (2 if enemy.boss else 0))
	if enemy.boss:
		bosses_killed += 1
		scaling *= 1.4
		player.heal(25.0)
		hud.hide_boss()
		hud.set_boss_stage(bosses_killed)
		hud.show_toast("第 %d 位领主被击破 · 敌人强度 ×%d" % [bosses_killed, int(scaling)], Color("#ffd478"))
		shake_camera(7.0)
		spawn_burst(enemy.global_position, Color("#ffd478"), 44)
		for i in 6:
			var angle := TAU * i / 6.0
			spawn_weapon_pickup_at(enemy.global_position + Vector2.RIGHT.rotated(angle) * rng.randf_range(38.0, 68.0), 0.12 * i)
		if rng.randf() < 0.001:
			_spawn_talent_orb(enemy.global_position + Vector2(0, -18))
		for enemy_node in enemies.get_children():
			if is_instance_valid(enemy_node) and enemy_node is EmberEnemy and enemy_node.kind == "rival":
				enemy_node.double_rival_blades()
				enemy_node.increase_rival_blade_size()
		return
	var drop_chance := 0.05 + sword_drop_bonus
	if enemy.elite:
		drop_chance = 0.30 + sword_drop_bonus
	if enemy.kind == "rival":
		rival_deaths += 1
		if rival_deaths % 3 == 0:
			wave_bonus += 1
			for rival_node in enemies.get_children():
				if is_instance_valid(rival_node) and rival_node is EmberEnemy and rival_node.kind == "rival":
					rival_node.grant_rival_talent()
			hud.show_toast("3 名剑士陨落 · 其余剑士习得天赋", Color("#ff9a8a"))
		for i in 3:
			spawn_weapon_pickup_at(enemy.global_position + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40)))
		hud.show_toast("剑士被击破 · 夺回飞剑", Color("#9fe8ff"))
		rival_timer = minf(rival_timer, 6.0)
	if enemy.kind != "rival" and rng.randf() < drop_chance:
		spawn_weapon_pickup_at(enemy.global_position)
	var talent_chance := 0.03 + wave * 0.002
	if enemy.elite:
		talent_chance = 0.08
	if enemy.kind != "rival" and rng.randf() < talent_chance:
		_spawn_talent_orb(enemy.global_position + Vector2(0, -12))
	shake_camera(2.2)
	xp+=int(float(value) * xp_gain_mult)
	while xp>=xp_needed:
		xp-=xp_needed;level+=1;xp_needed=int(xp_needed*1.28+8);player.apply_level_bonus();show_level_up()

func force_level_up() -> void:
	level += 1
	xp_needed = int(xp_needed * 1.28 + 8)
	player.apply_level_bonus()
	show_level_up()
	update_hud()

func available_upgrades() -> Array[String]:
	var pool: Array[String] = ["vitality","agility","spin","leech"]
	if not player.dash_trail_enabled:
		pool.append("swift")
	if player.dash_distance_stacks < 5:
		pool.append("dash_distance")
	if player.orbit_rings < 2:
		pool.append("outer_ring")
	if player.orbit_range_stacks < 5:
		pool.append("orbit_range")
	if player.orbit_count > 0 and player.orbit_count < player.max_blades():
		pool.append("orbit_double")
	if player.blade_knockback <= 0.0:
		pool.append("impact")
	pool.append("blade_power")
	pool.append("blade_strength")
	if player.blade_size_stacks < 5:
		pool.append("blade_size")
	pool.append("magnet_range")
	if not player.kill_damage_enabled:
		pool.append("kill_damage")
	if not player.kill_spin_enabled:
		pool.append("kill_spin")
	if not player.kill_speed_enabled:
		pool.append("kill_speed")
	if not player.flame_talent:
		pool.append("flame_talent")
	if not player.wind_talent:
		pool.append("wind_talent")
	if not player.thunder_talent:
		pool.append("thunder_talent")
	if not player.crit_thunder_talent:
		pool.append("crit_thunder")
	if not player.dash_thunder_talent:
		pool.append("dash_thunder")
	if player.dash_extra_max < 5:
		pool.append("dash_charge")
	if player.dash_cd_mult > 0.25:
		pool.append("dash_light")
	if player.sword_spirit_unlocked and not player.spirit_thunder_talent:
		pool.append("spirit_thunder")
	if player.crit_chance < 0.6:
		pool.append("blade_crit")
	pool.append_array(["spirit_rate","spirit_power"])
	if player.spirit_double_stacks < 5:
		pool.append("spirit_double")
	return pool

func upgrade_weight(id: String) -> float:
	match id:
		"blade_power":
			return 2.8
		"power":
			return 2.2
		"blade_crit":
			return 2.0
		"blade_strength":
			return 1.6
		"range_up":
			return 1.2
		"blade_size":
			return 3.2
		"orbit_double":
			return 0.8
		"spirit_double":
			return 0.8
		"spirit_power":
			return 1.8
		"rapid":
			return 1.2
		"multi_fan":
			return 1.0
		"multi_storm":
			return 0.8
		"multi_precise":
			return 1.1
		_:
			return 1.0

func show_level_up()->void:
	var pool:=available_upgrades()
	var choices:Array[String]=[]
	while choices.size() < 3 and not pool.is_empty():
		var total := 0.0
		for id in pool:
			total += upgrade_weight(id)
		var roll := rng.randf() * total
		var picked: String = pool[0]
		for id in pool:
			roll -= upgrade_weight(id)
			if roll <= 0.0:
				picked = id
				break
		choices.append(picked)
		pool.erase(picked)
	hud.show_upgrades(choices)
func _on_upgrade(id: String) -> void:
	player.apply_upgrade(id)
	spawn_burst(player.global_position, Color("#f0bd63"), 20)
	update_hud()
func _update_dungeon(_delta: float) -> void:
	if ended:
		return
	if is_instance_valid(dungeon_mask):
		var target_pos := player.global_position
		if dungeon_mask.is_blocked_at(target_pos):
			var try_x := Vector2(target_pos.x, dungeon_last_safe.y)
			var try_y := Vector2(dungeon_last_safe.x, target_pos.y)
			if not dungeon_mask.is_blocked_at(try_x):
				player.global_position = try_x
				dungeon_last_safe = try_x
			elif not dungeon_mask.is_blocked_at(try_y):
				player.global_position = try_y
				dungeon_last_safe = try_y
			else:
				player.global_position = dungeon_last_safe
		else:
			dungeon_last_safe = target_pos
	var minute := int(elapsed / 60.0)
	if minute != dungeon_minute:
		dungeon_minute = minute
		scaling *= 1.15
		hud.show_toast("历练第 %d 分钟 · 敌人强化" % minute, Color("#ffb27a"))
	if dungeon_mini_index < dungeon_mini_points.size():
		var next_point: Vector2 = dungeon_mini_points[dungeon_mini_index]
		if player.global_position.distance_to(next_point) < 950.0:
			spawn_dungeon_miniboss(dungeon_mini_index)
			dungeon_mini_index += 1
	if dungeon_mini_index >= dungeon_mini_points.size() and not is_instance_valid(dungeon_final_boss) and player.global_position.distance_to(dungeon_final_point) < 1200.0:
		dungeon_final_boss = spawn_dungeon_boss_at(dungeon_final_point, 5, 1.8)

func spawn_dungeon_miniboss(index: int) -> void:
	var pos: Vector2 = dungeon_mini_points[index]
	spawn_dungeon_boss_at(pos, 1 + index, 0.75 + index * 0.12)

func spawn_dungeon_boss_at(pos: Vector2, tier: int, hp_mult: float) -> EmberEnemy:
	var boss := spawn_ring_boss(tier, true)
	if not is_instance_valid(boss):
		return null
	_nerf_stage1_guardian(boss, true)
	boss.global_position = pos
	boss.max_hp *= hp_mult
	boss.hp = boss.max_hp
	boss.damage *= 1.0 + float(tier - 1) * 0.12
	return boss

func _finish_dungeon() -> void:
	if dungeon_finished:
		return
	dungeon_finished = true
	ended = true
	hud.show_toast("历练成功 · 正在结算奖励", Color("#ffe3a2"))
	await get_tree().create_timer(3.2).timeout
	state.bank_run(run_materials, run_gold, 1.0)
	state.run_reward()
	state.complete_stage()
	hud.show_end(true, elapsed, kills, level)

func _on_player_died()->void:
	ended=true
	if is_instance_valid(state):
		if dungeon_mode:
			state.bank_run(run_materials, run_gold, 0.5)
		state.save_state()
	hud.show_end(false,elapsed,kills,level)
func restart_game()->void:
	if dungeon_mode:
		restart_dungeon_requested.emit()
	else:
		get_tree().reload_current_scene()
func update_hud()->void:
	if not is_instance_valid(hud) or not is_instance_valid(player):return
	hud.update_status(player.hp,player.max_hp,xp,xp_needed,elapsed,wave,kills)
	hud.set_player_level(level)
	hud.set_blade_strength(player.average_blade_strength(), player.blade_strength_max)
	hud.set_distance(distance_from_origin_meters(), next_boss_ring * boss_ring_meters)
	if dungeon_mode:
		hud.set_dungeon_time(elapsed, is_instance_valid(dungeon_final_boss), dungeon_stage)
		hud.set_bag(run_materials, run_gold)
	else:
		hud.hide_bag()
	var shown_boss := false
	for e in enemies.get_children():
		if e is EmberEnemy and e.boss:
			hud.show_boss(e.hp, e.max_hp)
			hud.set_boss_name("区域领主 Lv.%d" % e.enemy_level)
			shown_boss = true
			break
	if not shown_boss:
		var rival := nearest_rival_for_bar()
		if is_instance_valid(rival):
			hud.show_boss(rival.hp, rival.max_hp)
			hud.set_boss_name("游荡剑士 Lv.%d · 天赋%d" % [rival.enemy_level, rival.rival_talents.size()])
			shown_boss = true
	if not shown_boss:
		hud.hide_boss()

class SkillVisual extends Sprite2D:
	var life := 0.5
	func setup(pos: Vector2, tint: Color) -> void:
		global_position = pos
		texture = load("res://tiles/magic_dust_01.png")
		modulate = tint
		scale = Vector2(1.2, 1.2)
		z_index = 25
	func _process(delta: float) -> void:
		life -= delta
		rotation += delta * 5.0
		scale += Vector2.ONE * delta * 8.0
		modulate.a = clampf(life / 0.5, 0.0, 1.0)
		if life <= 0:
			queue_free()

class BurstEffect extends Node2D:
	var particles:Array[Dictionary]=[]
	var life:=0.55
	var base_color:=Color.WHITE
	func setup(pos:Vector2,color:Color,count:int)->void:
		global_position=pos;base_color=color
		for i in count:
			var a:=randf()*TAU;particles.append({"p":Vector2.ZERO,"v":Vector2.RIGHT.rotated(a)*randf_range(45,180),"s":randf_range(2,5)})
	func _process(delta: float) -> void:
		life -= delta
		for item in particles:
			item["p"] += item["v"] * delta
			item["v"] *= 0.90
		queue_redraw()
		if life <= 0:
			queue_free()
	func _draw() -> void:
		for item in particles:
			var size_value: float = item["s"]
			draw_rect(Rect2(item["p"] - Vector2(size_value, size_value) / 2.0, Vector2(size_value, size_value)), Color(base_color, clampf(life / 0.55, 0, 1)))

class BladeHitSpark extends Node2D:
	var life := 0.16
	var total := 0.16
	var tint := Color.WHITE
	func setup(pos: Vector2, color: Color) -> void:
		global_position = pos
		tint = color
		z_index = 35
	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()
	func _draw() -> void:
		var fade := clampf(life / total, 0.0, 1.0)
		var radius := 7.0 + (1.0 - fade) * 18.0
		draw_arc(Vector2.ZERO, radius, 0, TAU, 20, Color(tint, 0.75 * fade), 2.0)
		draw_line(Vector2(-13, 0), Vector2(13, 0), Color(1.0, 0.96, 0.8, 0.85 * fade), 2.0)
		draw_line(Vector2(0, -13), Vector2(0, 13), Color(1.0, 0.96, 0.8, 0.85 * fade), 2.0)

class DeathRing extends Node2D:
	var life := 0.45
	var total := 0.45
	var max_radius := 64.0
	var tint := Color.WHITE
	func setup(pos: Vector2, color: Color, radius: float) -> void:
		global_position = pos
		tint = color
		max_radius = radius
		z_index = 24
	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()
	func _draw() -> void:
		var t := clampf(1.0 - life / total, 0.0, 1.0)
		var radius := lerpf(10.0, max_radius, t)
		var fade := 1.0 - t
		draw_circle(Vector2.ZERO, radius, Color(tint, 0.10 * fade))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(tint, 0.85 * fade), 4.0)
		draw_arc(Vector2.ZERO, radius * 0.68, 0, TAU, 40, Color(1.0, 0.95, 0.75, 0.55 * fade), 2.0)
		draw_circle(Vector2.ZERO, 14.0 * fade, Color(1.0, 1.0, 1.0, 0.35 * fade))

class LightningStrike extends Node2D:
	var life := 0.22
	var total := 0.22
	var points: Array[Vector2] = []
	var branch_points: Array[Vector2] = []
	func setup(pos: Vector2) -> void:
		global_position = pos
		z_index = 36
		var steps := 7
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var x := randf_range(-30.0, 30.0) if i != steps else 0.0
			points.append(Vector2(x, lerpf(-420.0, 0.0, t)))
		var start := points[4]
		branch_points = [start]
		for i in 4:
			branch_points.append(start + Vector2(randf_range(20.0, 70.0), randf_range(-30.0, 40.0)) * (1.0 if i % 2 == 0 else -1.0) + Vector2(0, -20.0 * i))
	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()
	func _draw() -> void:
		var fade := clampf(life / total, 0.0, 1.0)
		draw_polyline(points, Color(0.75, 0.9, 1.0, 0.9 * fade), 5.0)
		draw_polyline(points, Color(1.0, 1.0, 1.0, 0.95 * fade), 2.0)
		if branch_points.size() >= 2:
			draw_polyline(branch_points, Color(0.6, 0.82, 1.0, 0.7 * fade), 2.0)
		draw_circle(Vector2.ZERO, 22.0 * fade, Color(0.7, 0.9, 1.0, 0.35 * fade))
		draw_arc(Vector2.ZERO, 34.0 * (1.0 - fade) + 10.0, 0, TAU, 32, Color(0.8, 0.95, 1.0, 0.45 * fade), 2.0)

extends Node2D

signal return_to_menu
signal next_level(level_id: int)

var level_id := 0

# 距离难度与 BOSS 分布参数
@export var pixels_per_meter := 48.0
@export var region_meters := 1000.0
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
const SpiritSwordScript = preload("res://scripts/spirit_sword.gd")
const TreasureChestScript = preload("res://scripts/treasure_chest.gd")
const TalentOrbScript = preload("res://scripts/talent_orb.gd")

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
var blade_damage := 13.0

func _ready() -> void:
	rng.randomize()
	spawn_origin = Vector2(1500.0, 1500.0) * pixels_per_meter
	world = ArenaWorld.new()
	world.setup(region_pixels(), spawn_origin)
	add_child(world)
	enemies.name="Enemies";projectiles.name="Projectiles";effects.name="Effects";pickups.name="Pickups";chests.name="Chests"
	add_child(enemies);add_child(projectiles);add_child(effects);add_child(pickups);add_child(chests)
	player=EmberPlayer.new();player.setup(self);player.global_position=spawn_origin;add_child(player)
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
	hud.set_level(level_id)
	player.died.connect(_on_player_died);player.hp_changed.connect(func(_a,_b): update_hud());player.dash_changed.connect(func(v):hud.set_cooldowns(v,player.get_ability_ratio()));player.ability_changed.connect(func(v):hud.set_cooldowns(player.get_dash_ratio(),v))
	player.weapon_changed.connect(hud.set_weapon)
	player.blades_changed.connect(hud.set_blades)
	player.spirit_changed.connect(hud.set_spirit)
	hud.set_weapon(player.get_weapon(), player.current_slot)
	hud.set_blades(player.orbit_count, player.orbit_rings)
	hud.set_boss_stage(bosses_killed)
	hud.upgrade_selected.connect(_on_upgrade);hud.restart_requested.connect(restart_game)
	hud.menu_requested.connect(func(): return_to_menu.emit())
	hud.next_requested.connect(func(): next_level.emit(level_id + 1))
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

func _run_post_boss_test() -> void:
	player.global_position = spawn_origin + Vector2(150.0 * pixels_per_meter, 0)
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
	player.apply_upgrade("sword_spirit")
	player.apply_upgrade("spirit_count")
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
	player.apply_upgrade("sword_spirit")
	player.apply_upgrade("spirit_count")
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

func _process(delta: float) -> void:
	if ended:
		return
	elapsed += delta
	wave = 1 + int(elapsed / 38.0)
	camera.global_position = player.global_position
	camera_shake = maxf(0.0, camera_shake - delta * 26.0)
	if camera_shake > 0.01:
		camera.offset = Vector2(rng.randf_range(-camera_shake, camera_shake), rng.randf_range(-camera_shake, camera_shake))
	else:
		camera.offset = Vector2.ZERO
	spawn_timer -= delta
	pickup_timer -= delta
	var distance_m := distance_from_origin_meters()
	var cap := mini(40, 8 + wave * 2 + int(distance_m / 20.0))
	if spawn_timer <= 0 and enemies.get_child_count() < cap:
		spawn_timer = maxf(0.25, 1.45 - wave * 0.09 - distance_m * 0.003)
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
	chest_timer -= delta
	if rival_timer <= 0.0:
		rival_timer = rng.randf_range(10.0, 14.0)
		if count_rivals() < 4:
			spawn_rival()
	if chest_timer <= 0.0:
		chest_timer = rng.randf_range(11.0, 16.0)
		if chests.get_child_count() < 4:
			spawn_chest()
	var current_ring := int(distance_m / boss_ring_meters)
	if current_ring >= next_boss_ring and count_bosses() < max_bosses:
		spawn_ring_boss(next_boss_ring)
		next_boss_ring += 1
	process_orbitals(delta)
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

func spawn_ring_boss(ring_index: int) -> void:
	if ended:
		return
	var boss := EmberEnemy.new()
	var ring_scale := 1.0 + float(ring_index - 1) * 0.55
	boss.setup(self, player, "boss", scaling * (1.0 + elapsed / 600.0) * ring_scale, false, true, scaling * ring_scale, ring_index)
	boss.global_position = position_around_player(520.0, 700.0)
	boss.defeated.connect(_on_enemy_defeated)
	enemies.add_child(boss)
	hud.show_toast("第 %d 区领主降临" % ring_index, Color("#ff9a62"))
	shake_camera(4.0)

func position_around_player(min_distance: float, max_distance: float) -> Vector2:
	var angle := rng.randf_range(0.0, TAU)
	var distance := rng.randf_range(min_distance, max_distance)
	return player.global_position + Vector2.RIGHT.rotated(angle) * distance

func distance_scale() -> float:
	return 1.0 + distance_from_origin_meters() * distance_power_per_100m / 100.0

func spawn_enemy(kind: String, elite := false, boss := false) -> void:
	if ended:
		return
	var dist_scale := distance_scale()
	var enemy := EmberEnemy.new()
	enemy.setup(self, player, kind, scaling * (1.0 + elapsed / 600.0) * dist_scale, elite, boss, scaling * dist_scale)
	enemy.global_position = position_around_player(460.0, 620.0) if boss else position_around_player(720.0, 980.0)
	enemy.defeated.connect(_on_enemy_defeated)
	enemies.add_child(enemy)

func count_rivals() -> int:
	var total := 0
	for enemy_node in enemies.get_children():
		if is_instance_valid(enemy_node) and enemy_node is EmberEnemy and enemy_node.kind == "rival":
			total += 1
	return total

func spawn_rival() -> void:
	if ended:
		return
	var rival := EmberEnemy.new()
	rival.setup(self, player, "rival", (1.0 + elapsed / 900.0) * distance_scale(), false, false, scaling * distance_scale())
	rival.global_position = position_around_player(560.0, 820.0)
	rival.defeated.connect(_on_enemy_defeated)
	enemies.add_child(rival)
	hud.show_toast("游荡剑士出现 · 小心飞剑被夺", Color("#ff9a8a"))

func spawn_chest() -> void:
	if ended:
		return
	var chest := TreasureChestScript.new()
	chest.setup(self)
	chest.global_position = position_around_player(380.0, 660.0)
	chests.add_child(chest)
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
		var offset := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(140.0, 260.0)
		spawn_weapon_pickup_at(player.global_position + offset, 1.2)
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
	var sword_drops := rng.randi_range(5, 8)
	for i in sword_drops:
		var offset := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(30.0, 90.0)
		spawn_weapon_pickup_at(pos + offset)
	var orb := TalentOrbScript.new()
	orb.setup(self, player)
	orb.global_position = pos + Vector2(0, -10)
	pickups.add_child(orb)
	if rng.randf() < 0.35:
		var extra := TalentOrbScript.new()
		extra.setup(self, player)
		extra.global_position = pos + Vector2(30, 20)
		pickups.add_child(extra)
	shake_camera(5.0)
	spawn_burst(pos, Color("#ffd478"), 40)
	hud.show_toast("宝箱开启！", Color("#ffd478"))

func despawn_far_enemies() -> void:
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node):
			continue
		if enemy_node.global_position.distance_to(player.global_position) > 2600.0:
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

func spawn_weapon_pickup_at(pos: Vector2, delay := 0.0) -> void:
	var tint := Color("#ffd478")
	if level_id == 1:
		tint = Color("#8fd8f0")
	elif level_id == 2:
		tint = Color("#ff9a62")
	var pickup := PickupScript.new()
	pickup.setup(self, player, tint, delay)
	pickup.global_position = pos
	pickups.add_child(pickup)

func _spawn_talent_orb(pos: Vector2) -> void:
	var orb := TalentOrbScript.new()
	orb.setup(self, player)
	orb.global_position = pos
	pickups.add_child(orb)

func nearest_weapon_pickup(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_distance := 1.0e20
	for pickup_node in pickups.get_children():
		if not is_instance_valid(pickup_node) or not pickup_node is WeaponPickup:
			continue
		var pickup := pickup_node as WeaponPickup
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
	for i in count:
		var offset_angle := (i - (count - 1) * 0.5) * 0.22
		var launch_dir := base_dir.rotated(offset_angle)
		var sword := SpiritSwordScript.new()
		sword.setup(self, launch_dir, amount, tint, false, player.blade_size_mult)
		sword.global_position = origin + launch_dir * 28.0
		effects.add_child(sword)
	shake_camera(1.0)

func process_orbitals(_delta: float) -> void:
	if not is_instance_valid(player) or player.orbit_count <= 0:
		return
	var now := Time.get_ticks_msec()
	for i in player.orbit_count:
		var blade_pos := player.blade_position(i)
		for enemy_node in enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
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
			enemy_node.take_damage(orbit_hit_damage, player.burn, crit)
			if crit:
				spawn_burst(blade_pos, Color("#ffd24a"), 8)
				shake_camera(2.2)
			if player.blade_knockback > 0.0:
				var push_dir: Vector2 = (enemy_node.global_position - player.global_position).normalized()
				enemy_node.apply_knockback(push_dir * player.blade_knockback * (1.5 if enemy_node.boss else 1.0))
			if player.lifesteal > 0:
				player.heal(blade_damage * player.lifesteal)
			spawn_burst(blade_pos, Color("#f0bd63"), 3)
			shake_camera(1.4)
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
			if rival.kind != "rival":
				continue
			for j in rival.rival_blades.size():
				var rival_blade_pos: Vector2 = rival.global_position + rival.rival_blades[j].position
				if rival_blade_pos.distance_to(blade_pos) > 30.0:
					continue
				var contact_key: int = i * 1000 + j
				if now < int(blade_contact_cd.get(contact_key, 0)):
					continue
				blade_contact_cd[contact_key] = now + 420
				player.damage_blade(i, 9.0)
				spawn_burst(blade_pos, Color("#ff9a8a"), 2)
	var broken_any := false
	for idx in range(player.blade_strengths.size() - 1, -1, -1):
		if player.blade_strengths[idx] <= 0.0:
			var drop_pos := player.blade_position(idx)
			player.remove_blade_at(idx)
			spawn_weapon_pickup_at(drop_pos, 0.6)
			spawn_burst(drop_pos, Color("#ffd478"), 10)
			broken_any = true
	if broken_any:
		shake_camera(1.2)
		hud.show_toast("飞剑强度耗尽 · 掉落到地面", Color("#ffb070"))
	if blade_cooldowns.size() > 1200:
		for key in blade_cooldowns.keys():
			if int(blade_cooldowns[key]) < now:
				blade_cooldowns.erase(key)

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
func hit_flash(pos:Vector2,color:Color)->void:
	var burst:=BurstEffect.new();burst.setup(pos,color,10);effects.add_child(burst)
func spawn_damage_number(pos:Vector2,amount:float,strong:bool)->void:
	var l:=Label.new()
	l.text=str(int(amount))
	l.position=pos+Vector2(rng.randf_range(-10,10),-26)
	l.add_theme_font_size_override("font_size",24 if strong else 16)
	l.add_theme_color_override("font_color",Color("#ffd478") if strong else Color("#eaf5f1"))
	l.add_theme_color_override("font_shadow_color",Color("#1b0f08"))
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.pivot_offset=Vector2(10,10)
	l.scale=Vector2(1.65,1.65) if strong else Vector2(1.35,1.35)
	l.z_index=30
	effects.add_child(l)
	var tw:=create_tween()
	tw.set_parallel()
	tw.tween_property(l,"scale",Vector2.ONE,0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l,"position",l.position+Vector2(0,-42),0.62)
	tw.tween_property(l,"modulate:a",0.0,0.62).set_delay(0.12)
	tw.chain().tween_callback(l.queue_free)

func _on_enemy_defeated(enemy:EmberEnemy,value:int)->void:
	kills+=1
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
		_spawn_talent_orb(enemy.global_position + Vector2(0, -18))
		if rng.randf() < 0.5:
			_spawn_talent_orb(enemy.global_position + Vector2(0, 22))
		return
	var drop_chance := 0.16 + wave * 0.01
	if enemy.elite:
		drop_chance = 0.55
	if enemy.kind == "rival":
		for i in 3:
			spawn_weapon_pickup_at(enemy.global_position + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40)))
		if rng.randf() < 0.6:
			_spawn_talent_orb(enemy.global_position)
		hud.show_toast("剑士被击破 · 夺回飞剑", Color("#9fe8ff"))
	if rng.randf() < drop_chance:
		spawn_weapon_pickup_at(enemy.global_position)
	var talent_chance := 0.03 + wave * 0.002
	if enemy.elite:
		talent_chance = 0.08
	if rng.randf() < talent_chance:
		_spawn_talent_orb(enemy.global_position + Vector2(0, -12))
	shake_camera(2.2)
	xp+=value
	while xp>=xp_needed:
		xp-=xp_needed;level+=1;xp_needed=int(xp_needed*1.28+8);player.apply_level_bonus();show_level_up()

func available_upgrades() -> Array[String]:
	var pool: Array[String] = ["rapid","power","multishot","pierce","burn","vitality","agility","swift","spin","leech","orbit"]
	if player.orbit_rings < 2:
		pool.append("outer_ring")
	if player.orbit_count > 0:
		pool.append("orbit_double")
	if player.blade_knockback <= 0.0:
		pool.append("impact")
	pool.append("blade_power")
	pool.append("blade_strength")
	pool.append("range_up")
	pool.append("blade_size")
	if player.crit_chance < 0.6:
		pool.append("blade_crit")
	if player.multishot < 8:
		pool.append_array(["multi_fan","multi_storm","multi_precise"])
	if player.sword_spirit_unlocked:
		pool.append_array(["spirit_count","spirit_rate","spirit_power"])
		if player.spirit_count < 10:
			pool.append("spirit_double")
	else:
		pool.append("sword_spirit")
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
			return 1.4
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
func _on_player_died()->void:
	ended=true;hud.show_end(false,elapsed,kills,level)
func restart_game()->void:get_tree().reload_current_scene()
func update_hud()->void:
	if not is_instance_valid(hud) or not is_instance_valid(player):return
	hud.update_status(player.hp,player.max_hp,xp,xp_needed,elapsed,wave,kills)
	hud.set_player_level(level)
	hud.set_blade_strength(player.average_blade_strength(), player.blade_strength_max)
	hud.set_distance(distance_from_origin_meters(), next_boss_ring * boss_ring_meters)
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
			hud.set_boss_name("游荡剑士 Lv.%d" % rival.enemy_level)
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

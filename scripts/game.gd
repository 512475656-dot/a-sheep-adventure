extends Node2D
signal return_to_menu
signal next_level(level_id: int)
signal return_to_city
signal restart_dungeon_requested
signal dungeon_level_cleared(run_state: Dictionary)
var level_id := 0
var dungeon_mode := false
var dungeon_minute := 0
var dungeon_final_boss: EmberEnemy
var dungeon_cleared := false
var dungeon_is_big := false
var competitive_mode := false
var networked := false
var net_session: Node
var net_players: Dictionary = {}
var net_ghosts: Dictionary = {}
var net_send_timer := 0.0
var competitive_zone_radius := 2400.0
var competitive_zone_timer := 0.0
var competitive_zone_tick := 0.0
var competitive_zone_damage := 2.0
var competitive_zone_node: Node2D
var competitive_palette_material: ShaderMaterial
var competitive_zone_target_radius := 0.0
var competitive_zone_shrink_active := false
var competitive_zone_shrink_speed := 0.0
var competitive_zone_started := false
var competitive_countdown := 10.0
var competitive_zone_shrinks := 0
var competitive_win_timer := 0.5
var competitive_focus_id := 0
var competitive_focus_timer := 0.0
var vfx_test_step := 0
var orbit_nearby_cache: Array[EmberEnemy] = []
var orbit_nearby_timer := 0.0
var grass_patches: Array[Node2D] = []
var wilderness_patches: Array[Node2D] = []
var competitive_rivals: Array[EmberEnemy] = []
var small_mirror := false
var run_level := 1
var run_tier := 1
var run_upgrades: Array[String] = []
var run_qualities: Array[int] = []
var run_state: Dictionary = {}
var run_banked := false
var pending_talent_advance := false
var dungeon_corridor_half_width := 5.0 * 48.0
var dungeon_start_pos := Vector2.ZERO
var dungeon_mini_index := 0
var dungeon_mini_points: Array = []
var dungeon_path: PackedVector2Array = PackedVector2Array()
var dungeon_final_point := Vector2.ZERO
var dungeon_last_safe := Vector2.ZERO
var dungeon_mask: Node2D
var map_data: Node
var map_painter: Node
var dungeon_arenas: Array = []
var portal_node: Node2D
var portal_timer := -1.0
var portal_ready := false
var portal_used := false
var portal_pos := Vector2.ZERO
var interact_was_pressed := false
var run_gold := 0
var run_materials := {"玄铁": 0, "灵石": 0, "妖丹": 0}
var boss_damage_mult := 1.0
var sword_drop_bonus := 0.0
var spirit_stone_bonus := 0.0
var iron_drop_bonus := 0.0
var demon_drop_bonus := 0.0
var gold_gain_mult := 1.0
var xp_gain_mult := 1.0
var chest_rate_mult := 1.0
var extra_chests := 0
var weapon_id := ""
var spirit_sword_range := 800.0
var weather_schemes: Array = []
var weather_scheme_cursor := -1
var spirit_launch_queue: Array[Dictionary] = []
var spirit_launch_running := false
var enemy_lod_timer := 0.0
# Distance/difficulty and BOSS distribution parameters
@export var pixels_per_meter := 48.0
@export var region_meters := 250.0
@export var boss_ring_meters := 50.0
@export var max_bosses := 2
@export var distance_power_per_100m := 0.35
const DUNGEON_CELL := 48.0
const LEVELS_PER_CYCLE := 6
const SMALL_LEVEL_METERS := Vector2(66.0, 58.0)
const BIG_LEVEL_METERS := Vector2(74.0, 42.0)
var spawn_origin := Vector2.ZERO
var next_boss_ring := 1
var world: ArenaWorld
var rain_weather
var post_process
const PlayerScript = preload("res://scripts/player.gd")
const NET_HERO_TEXTURE = preload("res://assets/player/inside_male.png")
const EnemyScript = preload("res://scripts/enemy.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const WorldScript = preload("res://scripts/arena_world.gd")
const RainWeatherScene = preload("res://weather/rain_weather.tscn")
const PlayerReflectionScript = preload("res://scripts/player_reflection.gd")
const PostProcessScript = preload("res://scripts/post_process.gd")
const HUDScript = preload("res://scripts/hud.gd")
const MeleeSlashScript = preload("res://scripts/melee_slash.gd")
const PickupScript = preload("res://scripts/weapon_pickup.gd")
const OrbitWeaponPickupScript = preload("res://scripts/orbit_weapon_pickup.gd")
const IMPACT_SOUND = preload("res://audio/sword_hit.wav")
const MONSTER_HIT_SOUND = preload("res://audio/monster_hit.wav")
const ROTATE_LOOP_SOUND = preload("res://audio/rotate_loop.wav")
const SpiritSwordScript = preload("res://scripts/spirit_sword.gd")
const LightPillarScript = preload("res://scripts/light_pillar.gd")
const RuneOrbScript = preload("res://scripts/rune_orb.gd")
const PoisonCloudScript = preload("res://scripts/poison_cloud.gd")
const BossExplosionScript = preload("res://scripts/boss_explosion.gd")
const ZoneRingScript = preload("res://scripts/zone_ring.gd")
const HealthPotionScript = preload("res://scripts/health_potion.gd")
const StealthGrassScript = preload("res://scripts/stealth_grass.gd")
const WildernessPatchScript = preload("res://scripts/wilderness_patch.gd")
const TreasureChestScript = preload("res://scripts/treasure_chest.gd")
const TalentOrbScript = preload("res://scripts/talent_orb.gd")
const PaintedMapScript = preload("res://scripts/map_data.gd")
const MapPainterScript = preload("res://scripts/map_painter.gd")
const TalentBeamScript = preload("res://scripts/talent_beam.gd")
const MaterialPickupScript = preload("res://scripts/material_pickup.gd")
const DungeonMaskScript = preload("res://scripts/dungeon_mask.gd")
const PortalScript = preload("res://scripts/dungeon_portal.gd")
const DUNGEON_MUSIC := [
	preload("res://audio/music/chaos-onset.mp3"),
	preload("res://audio/music/charge-split.mp3")
]
const MUSIC_DB := -12.0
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
var loot_magnet_timer := 0.0
var kills := 0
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
var chain_lightning_cd: Dictionary = {}
var last_impact_sound_ms := 0
var last_monster_hit_ms := 0
var last_chest_hit_ms := 0
var last_player_hurt_ms := 0
var last_bullet_break_ms := 0
var active_damage_labels: Array[Label] = []
var burst_budget_window := 0.0
var burst_budget_count := 0
var rotate_audio: AudioStreamPlayer
var dungeon_music: AudioStreamPlayer
var blade_damage := 13.0
var state: Node
func _build_competitive_level() -> void:
	var size_px := 200.0 * pixels_per_meter
	var center := spawn_origin
	var half := size_px * 0.5
	var points: Array[Vector2] = []
	var start_side := 1.0 if rng.randf() < 0.5 else -1.0
	points.append(center + Vector2(-start_side * half * 0.82, half * 0.68))
	var segments := 5
	for i in range(1, segments):
		var t := float(i) / float(segments)
		var x := -half * 0.72 + size_px * 0.72 * t
		var y := half * (0.52 - float(i % 2) * 0.62 + rng.randf_range(-0.08, 0.08))
		points.append(center + Vector2(x * start_side, y))
	points.append(center + Vector2(start_side * half * 0.78, -half * 0.72))
	dungeon_path = PackedVector2Array(points)
	dungeon_final_point = dungeon_path[dungeon_path.size() - 1]
	dungeon_mini_points.clear()
	dungeon_corridor_half_width = rng.randf_range(24.0, 32.0) * pixels_per_meter
	dungeon_arenas.clear()
	for i in 8:
		dungeon_arenas.append({
			"pos": center + Vector2(rng.randf_range(-half * 0.65, half * 0.65), rng.randf_range(-half * 0.65, half * 0.65)),
			"radius": rng.randf_range(12.0, 24.0) * pixels_per_meter,
			"bonus": rng.randf_range(6.0, 12.0) * pixels_per_meter
		})
func _build_dungeon_level() -> void:
	var size_m: Vector2 = BIG_LEVEL_METERS if dungeon_is_big else SMALL_LEVEL_METERS
	var width := size_m.x * pixels_per_meter
	var height := size_m.y * pixels_per_meter
	var margin := 1.5 * pixels_per_meter
	var left := spawn_origin.x - width * 0.5 + margin
	var right := spawn_origin.x + width * 0.5 - margin
	var bottom := spawn_origin.y + height * 0.5 - margin
	var top := spawn_origin.y - height * 0.5 + margin
	if dungeon_is_big:
		var room_y := (top + bottom) * 0.5
		var wobble := height * 0.16
		dungeon_path = PackedVector2Array([
			Vector2(left, room_y + wobble),
			Vector2(left + (right - left) * 0.30, room_y - wobble),
			Vector2(left + (right - left) * 0.62, room_y + wobble * 0.8),
			Vector2(right, room_y - wobble * 0.5)
		])
		dungeon_final_point = dungeon_path[1]
		dungeon_mini_points.clear()
		dungeon_mini_points.append(Vector2(left + (right - left) * 0.33, room_y))
		dungeon_mini_points.append(Vector2(left + (right - left) * 0.66, room_y))
		dungeon_corridor_half_width = height * 0.5 - margin - 18.0
		return
	if run_level % LEVELS_PER_CYCLE == 2:
		# Level 2 uses a broad zig-zag route instead of the mirrored small-room path.
		small_mirror = false
		dungeon_path = PackedVector2Array([
			Vector2(left + (right - left) * 0.16, bottom - height * 0.20),
			Vector2(left + (right - left) * 0.18, top + height * 0.30),
			Vector2(left + (right - left) * 0.40, top + height * 0.18),
			Vector2(left + (right - left) * 0.48, top + height * 0.50),
			Vector2(left + (right - left) * 0.68, top + height * 0.64),
			Vector2(left + (right - left) * 0.84, top + height * 0.30),
		])
		dungeon_final_point = dungeon_path[dungeon_path.size() - 1]
		dungeon_mini_points.clear()
		dungeon_corridor_half_width = rng.randf_range(7.6, 9.4) * pixels_per_meter
		return
	var variant := (run_level - 1) % 3
	small_mirror = variant == 1
	var direction := -1.0 if small_mirror else 1.0
	var main_y := spawn_origin.y + height * rng.randf_range(0.05, 0.14)
	var upper_y := spawn_origin.y - height * rng.randf_range(0.18, 0.30)
	var left_off := width * rng.randf_range(0.28, 0.38)
	var mid_off := width * rng.randf_range(0.04, 0.14)
	var right_off := width * rng.randf_range(0.28, 0.38)
	if variant == 2:
		left_off = width * 0.40
		mid_off = width * 0.20
		right_off = width * 0.38
	var left_x := spawn_origin.x - left_off * direction
	var mid_x := spawn_origin.x + mid_off * direction
	var right_x := spawn_origin.x + right_off * direction
	dungeon_path = PackedVector2Array([
		Vector2(left_x, main_y + height * 0.12),
		Vector2(left_x, main_y),
		Vector2(mid_x, main_y),
		Vector2(mid_x, upper_y),
		Vector2(right_x, upper_y)
	])
	dungeon_final_point = dungeon_path[dungeon_path.size() - 1]
	dungeon_mini_points.clear()
	dungeon_corridor_half_width = rng.randf_range(7.2, 9.2) * pixels_per_meter
	return

func _carve_maze_walls() -> void:
	# Keep a few large blocking shapes instead of many small fragments.
	var cell := 80.0
	var total := _path_length()
	var carved := 0
	var placed := 0
	var max_walls := 2 if dungeon_is_big else 1
	var hole_cells: Dictionary = {}
	var shapes := []
	var shape_candidates := [
		{"kind": "rect", "size": Vector2i(6, 4)},
		{"kind": "l", "size": Vector2i(5, 5)},
		{"kind": "oval", "size": Vector2i(5, 4)},
		{"kind": "t", "size": Vector2i(5, 5)},
		{"kind": "diamond", "size": Vector2i(5, 5)},
		{"kind": "z", "size": Vector2i(5, 5)},
		{"kind": "octagon", "size": Vector2i(5, 4)},
		{"kind": "plus", "size": Vector2i(7, 7)},
		{"kind": "rect", "size": Vector2i(5, 4)},
		{"kind": "rect", "size": Vector2i(4, 4)},
	]
	for candidate in shape_candidates:
		if _maze_shape_has_hollow(str(candidate["kind"]), Vector2i(candidate["size"])):
			shapes.append(candidate)
	shapes.shuffle()
	var step := cell * 7.0
	var along := cell * 5.0
	var side := 1.0 if (run_level % 2 == 1) else -1.0
	var idx := 0
	while along < total - cell * 4.0:
		var base := _path_point_at(along)
		var ahead := _path_point_at(minf(along + 80.0, total))
		var tangent := ahead - base
		if tangent.length() < 1.0:
			tangent = Vector2.RIGHT
		tangent = tangent.normalized()
		var normal := tangent.orthogonal()
		var width: float = dungeon_mask.half_width_at(base)
		var shape: Dictionary = shapes[idx % shapes.size()]
		var shape_kind: String = shape["kind"]
		var size: Vector2i = shape["size"]
		var lateral := width * 0.05 * side
		var center := base + normal * lateral + tangent * (cell * 0.5 * float(idx % 2))
		var origin_cell := Vector2i(
			roundi((center.x - (float(size.x) - 1.0) * 0.5 * cell) / cell),
			roundi((center.y - (float(size.y) - 1.0) * 0.5 * cell) / cell)
		)
		var near_arena := false
		for arena in dungeon_arenas:
			if center.distance_to(arena["pos"]) < float(arena["radius"]) * 0.9:
				near_arena = true
				break
		if not near_arena and center.distance_to(spawn_origin) > 300.0 and center.distance_to(dungeon_final_point) > 340.0:
			# Only carve when the whole shape is inside the walkable corridor.
			# Partial intersections become ugly single bars, so skip those instead.
			var block_cells: Array[Vector2i] = []
			var block_fits := true
			for offset in _maze_shape_cells(shape_kind, size):
				var wpos := Vector2((origin_cell.x + offset.x) * cell + cell * 0.5, (origin_cell.y + offset.y) * cell + cell * 0.5)
				if not map_data.has_cell_at(wpos):
					block_fits = false
					break
				block_cells.append(map_data.world_to_cell(wpos))
			if block_fits:
				placed += 1
				for block_cell in block_cells:
					if map_data.has_cell(block_cell):
						map_data.erase_cell(block_cell)
						hole_cells[block_cell] = true
						carved += 1
			if placed >= max_walls:
				break
		along += step
		side = -side
		idx += 1
	if is_instance_valid(map_data):
		map_data.set_meta("internal_hole_cells", hole_cells)
	print("MAZE_WALLS carved=", carved)

func _maze_shape_has_hollow(kind: String, size: Vector2i) -> bool:
	var cells := _maze_shape_cells(kind, size)
	var lookup: Dictionary = {}
	for cell in cells:
		lookup[cell] = true
	var hollow := 0
	for cell in cells:
		var touches_floor := false
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not lookup.has(cell + dir):
				touches_floor = true
				break
		if not touches_floor:
			hollow += 1
	return hollow >= 2

func _maze_shape_cells(kind: String, size: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var cx := size.x / 2
	var cy := size.y / 2
	for x in size.x:
		for y in size.y:
			var keep := true
			match kind:
				"diamond":
					keep = absi(x - cx) + absi(y - cy) <= cx
				"oval":
					var nx := (float(x) - float(size.x - 1) * 0.5) / (float(size.x) * 0.5)
					var ny := (float(y) - float(size.y - 1) * 0.5) / (float(size.y) * 0.5)
					keep = nx * nx + ny * ny <= 1.0
				"octagon":
					var corner_x := x == 0 or x == size.x - 1
					var corner_y := y == 0 or y == size.y - 1
					keep = not (corner_x and corner_y)
				"l":
					keep = x < 3 or y < 3
				"t":
					keep = y < 3 or (x >= 2 and x <= 4)
				"plus":
					keep = (x >= 2 and x <= 4) or (y >= 2 and y <= 4)
				"z":
					if y < 2 or y >= size.y - 2:
						keep = true
					else:
						keep = x >= 1 and x <= size.x - 2
			if keep:
				cells.append(Vector2i(x, y))
	return cells

func _build_boss_arenas() -> void:
	dungeon_arenas.clear()
	for p in dungeon_mini_points:
		dungeon_arenas.append({"pos": p, "radius": 12.0 * pixels_per_meter, "bonus": 3.0 * pixels_per_meter})
	if not dungeon_is_big:
		var bump_side := 1.0 if small_mirror else -1.0
		dungeon_arenas.append({
			"pos": Vector2(spawn_origin.x + bump_side * SMALL_LEVEL_METERS.x * 0.16 * pixels_per_meter, spawn_origin.y - SMALL_LEVEL_METERS.y * 0.04 * pixels_per_meter),
			"radius": 7.0 * pixels_per_meter,
			"bonus": 4.5 * pixels_per_meter
		})
	dungeon_arenas.append({"pos": dungeon_final_point, "radius": 16.0 * pixels_per_meter, "bonus": (5.5 if dungeon_is_big else 4.5) * pixels_per_meter})
func _path_length() -> float:
	var total := 0.0
	for i in range(dungeon_path.size() - 1):
		total += dungeon_path[i].distance_to(dungeon_path[i + 1])
	return total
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
func _level_scaling() -> float:
	var tier_index := float(run_tier - 1)
	var cycle_idx := float(((run_level - 1) % LEVELS_PER_CYCLE) + 1)
	var scale := 0.8 + tier_index * 0.55 + cycle_idx * 0.05
	if run_tier == 2:
		scale += 0.10
	return scale
func _apply_run_state() -> void:
	run_upgrades.clear()
	run_qualities.clear()
	var saved_ids: Array = run_state.get("upgrades", [])
	var saved_powers: Array = run_state.get("qualities", [])
	for i in saved_ids.size():
		var upgrade_id := str(saved_ids[i])
		var power := int(saved_powers[i]) if i < saved_powers.size() else 1
		player.apply_upgrade(upgrade_id, power)
		run_upgrades.append(upgrade_id)
		run_qualities.append(power)
	var blade_target := mini(int(run_state.get("blades", 0)), player.max_blades())
	while player.orbit_count < blade_target:
		player.add_blade()
	if run_state.is_empty():
		return
	run_gold = int(run_state.get("gold", 0))
	var mats: Dictionary = run_state.get("materials", {})
	for key in run_materials.keys():
		run_materials[key] = int(mats.get(key, 0))
	kills = int(run_state.get("kills", 0))
	if float(run_state.get("hp", 0.0)) > 0.0:
		player.hp = clampf(float(run_state["hp"]), 1.0, player.max_hp)
		player.hp_changed.emit(player.hp, player.max_hp)
func _offer_starting_talent() -> void:
	if ended or not is_instance_valid(hud):
		return
	if OS.get_cmdline_user_args().has("skip_start_talent"):
		return
	await get_tree().create_timer(0.35).timeout
	if ended or not is_instance_valid(hud):
		return
	pending_talent_advance = false
	_show_talent_choices("开局天赋 · 选择一项传承")
func _start_dungeon_music() -> void:
	var parent := get_parent()
	if is_instance_valid(parent) and parent.has_method("stop_hub_music"):
		parent.stop_hub_music()
	if not is_instance_valid(dungeon_music):
		dungeon_music = AudioStreamPlayer.new()
		var stream: AudioStream = DUNGEON_MUSIC[(run_level - 1) % DUNGEON_MUSIC.size()]
		if stream is AudioStreamMP3:
			stream.loop = true
		dungeon_music.stream = stream
		dungeon_music.bus = "Music"
		dungeon_music.volume_db = -40.0
		dungeon_music.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(dungeon_music)
	if not dungeon_music.playing:
		dungeon_music.play()
		var tw := create_tween()
		tw.tween_property(dungeon_music, "volume_db", MUSIC_DB, 1.2)
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	Engine.max_fps = 0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	state = get_node_or_null("/root/GameState")
	rng.randomize()
	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
		var interact_event := InputEventKey.new()
		interact_event.physical_keycode = KEY_E
		InputMap.action_add_event("interact", interact_event)
	if dungeon_mode:
		if competitive_mode:
			run_level = 1
			run_tier = 1
			dungeon_is_big = false
			scaling = 1.0
			spawn_origin = Vector2(12000.0, 12000.0)
			_build_competitive_level()
			dungeon_start_pos = _random_safe_zone_point()
			max_bosses = 0
		else:
			run_level = maxi(1, int(run_state.get("level", 1)))
			run_tier = int((run_level - 1) / LEVELS_PER_CYCLE) + 1
			dungeon_is_big = run_level % LEVELS_PER_CYCLE == 0
			scaling = _level_scaling()
			spawn_origin = Vector2(12000.0, 12000.0)
			_build_dungeon_level()
			_build_boss_arenas()
			dungeon_start_pos = dungeon_path[0]
			max_bosses = 0
	else:
		var spawn_cell := Vector2i(rng.randi_range(-10, 10), rng.randi_range(-10, 10))
		spawn_origin = (Vector2(spawn_cell) + Vector2(0.5, 0.5)) * region_meters * pixels_per_meter
	world = ArenaWorld.new()
	world.setup(region_pixels(), spawn_origin, clampi(run_tier, 1, 5), run_level)
	add_child(world)
	if dungeon_mode:
		var chapter_tints := [
			Color(1.0, 0.98, 0.93), Color(0.90, 0.96, 1.0),
			Color(0.90, 1.0, 0.90), Color(1.0, 0.89, 0.83),
			Color(0.92, 0.88, 1.0)
		]
		var visual_tier := 2 if run_tier == 1 else run_tier
		world.modulate = chapter_tints[clampi(visual_tier, 1, 5) - 1]
		if competitive_mode:
			_apply_competitive_palette()
	enemies.name="Enemies";projectiles.name="Projectiles";effects.name="Effects";pickups.name="Pickups";chests.name="Chests"
	add_child(enemies);add_child(projectiles);add_child(effects);add_child(pickups);add_child(chests)
	player=EmberPlayer.new();player.setup(self);player.global_position=dungeon_start_pos if dungeon_mode else spawn_origin;add_child(player)
	var reflection := PlayerReflectionScript.new()
	reflection.setup(self, player)
	add_child(reflection)
	move_child(reflection, player.get_index() - 1)
	if competitive_mode:
		_add_local_nameplate()
	if dungeon_mode:
		dungeon_last_safe = player.global_position
	if is_instance_valid(state) and not competitive_mode:
		state.apply_to_player(player)
		state.apply_to_game(self)
	if dungeon_mode:
		if not competitive_mode:
			_apply_run_state()
		if run_level > 1 and is_instance_valid(state) and not competitive_mode:
			var heal_lv: int = state.talent_level("level_heal")
			if heal_lv > 0:
				player.heal(float(heal_lv * 2))
		dungeon_mask = DungeonMaskScript.new()
		if competitive_mode:
			var arena_size := 200.0 * pixels_per_meter
			dungeon_mask.setup_square(Rect2(spawn_origin - Vector2(arena_size, arena_size) * 0.5, Vector2(arena_size, arena_size)), 9000 + run_level * 97)
		else:
			dungeon_mask.setup(dungeon_path, dungeon_corridor_half_width, 7000 + run_level * 97 + run_tier * 31, dungeon_arenas)
		add_child(dungeon_mask)
		map_data = PaintedMapScript.new()
		map_data.name = "PaintedMap"
		add_child(map_data)
		if competitive_mode:
			map_data.fill_rect(dungeon_mask.square_rect)
		else:
			map_data.fill_from_mask(dungeon_mask)
			_carve_maze_walls()
		world.map_data = map_data
		world.dungeon_mask = dungeon_mask
		dungeon_mask.map_data = map_data
		map_painter = MapPainterScript.new()
		map_painter.name = "MapPainter"
		add_child(map_painter)
		map_painter.setup(map_data, camera, player)
	camera=Camera2D.new()
	camera.position_smoothing_enabled=false
	player.add_child(camera)
	camera.position=Vector2.ZERO
	camera.make_current()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("warp="):
			var parts := argument.trim_prefix("warp=").split(",")
			if parts.size() == 2:
				player.global_position = Vector2(float(parts[0]), float(parts[1]))
	hud=GameHUD.new();add_child(hud)
	hud.player = player
	hud.world = world
	hud.competitive_mode = competitive_mode
	hud.weather_toggled.connect(_set_rain_weather)
	hud.weather_param_changed.connect(_set_weather_param)
	hud.weather_color_changed.connect(_set_weather_color)
	hud.post_process_changed.connect(_set_post_process)
	hud.weather_save_requested.connect(_save_weather_level_default)
	hud.weather_apply_scheme_requested.connect(_apply_next_weather_scheme)
	hud.weather_scheme_selected.connect(_on_weather_scheme_selected)
	hud.weather_scheme_delete_requested.connect(_delete_weather_scheme)
	_refresh_weather_scheme_ui()
	# Vignette is a global gameplay default, independent of weather schemes.
	_set_post_process("vignette", float(hud.post_params.get("vignette", 0.75)))
	_load_weather_level_default()
	if OS.get_cmdline_user_args().has("rain_demo"):
		_set_rain_weather(true)
	if OS.get_cmdline_user_args().has("talent_drop_demo"):
		_spawn_talent_orb(player.global_position + Vector2(170, 0), "blade_power", 4)
	if OS.get_cmdline_user_args().has("post_demo"):
		_set_post_process("saturation", 0.25)
	if OS.get_cmdline_user_args().has("hurt_demo"):
		player.take_damage(15.0, player.global_position + Vector2(100.0, 0.0))
	if OS.get_cmdline_user_args().has("weather_save_demo"):
		_save_weather_level_default()
	hud.update_minimap_refs()
	if competitive_mode and is_instance_valid(state):
		player.set_orbit_weapon(str(state.blade_skin))
	if dungeon_mode:
		var size_text := "200 × 200 竞技" if competitive_mode else "%d × %d" % [int(BIG_LEVEL_METERS.x if dungeon_is_big else SMALL_LEVEL_METERS.x), int(BIG_LEVEL_METERS.y if dungeon_is_big else SMALL_LEVEL_METERS.y)]
		hud.setup_dungeon_map(dungeon_path, dungeon_mini_points, dungeon_final_point, run_level, size_text, dungeon_is_big or competitive_mode, dungeon_mask)
	hud.set_level(level_id)
	player.died.connect(_on_player_died);player.hp_changed.connect(func(_a,_b): update_hud());player.dash_changed.connect(func(v):hud.set_cooldowns(v,player.get_ability_ratio()));player.ability_changed.connect(func(v):hud.set_cooldowns(player.get_dash_ratio(),v))
	player.weapon_changed.connect(hud.set_weapon)
	player.blades_changed.connect(hud.set_blades)
	player.scabbard_changed.connect(hud.set_scabbard)
	player.spirit_changed.connect(hud.set_spirit)
	if networked and is_instance_valid(net_session):
		net_session.remote_transform.connect(_on_net_remote_transform)
		net_session.peer_left.connect(_on_net_peer_left)
		net_session.player_eliminated.connect(_on_net_player_eliminated)
		_spawn_net_ghosts()
	hud.set_weapon(player.get_weapon(), player.current_slot)
	hud.set_blades(player.orbit_count, player.orbit_rings)
	hud.set_scabbard(player.scabbard_stored, player.scabbard_capacity())
	rotate_audio = AudioStreamPlayer.new()
	var rotate_stream: AudioStreamWAV = ROTATE_LOOP_SOUND
	rotate_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rotate_audio.stream = rotate_stream
	rotate_audio.bus = "SFX"
	rotate_audio.volume_db = -60.0
	add_child(rotate_audio)
	hud.set_boss_stage(bosses_killed)
	hud.upgrade_selected.connect(_on_upgrade);hud.restart_requested.connect(restart_game)
	hud.menu_requested.connect(func(): return_to_menu.emit())
	hud.city_requested.connect(_return_to_city)
	hud.vfx_test_requested.connect(_cycle_vfx_test)
	hud.talent_book_requested.connect(_open_talent_book)
	hud.next_requested.connect(func(): next_level.emit(level_id + 1))
	if dungeon_mode:
		if competitive_mode:
			_setup_competitive_mode()
		else:
			_spawn_dungeon_population()
	else:
		for i in 5:
			spawn_enemy("chaser")
	update_hud()
	if dungeon_mode:
		run_banked = false
		_start_dungeon_music()
		if run_level == 1 and run_upgrades.is_empty() and not competitive_mode:
			call_deferred("_offer_starting_talent")
	if OS.get_cmdline_user_args().has("vfx_demo"):
		call_deferred("_run_vfx_demo")
	if OS.get_cmdline_user_args().has("settings_demo"):
		hud.settings_panel.visible = true
		hud.vfx_preview_toggle.button_pressed = true
		hud.vfx_test_button.disabled = false
		hud.vfx_test_button.modulate = Color.WHITE
	if OS.get_cmdline_user_args().has("talent_book_demo"):
		hud.show_talent_book(["orbit_range", "rapid", "blade_size"], [1, 2, 3])
	if OS.get_cmdline_user_args().has("pause_demo"):
		hud._open_pause_menu()
	if OS.get_cmdline_user_args().has("scabbard_demo"):
		player.scabbard_stored = 3
		player.remove_blades(1)
	if OS.get_cmdline_user_args().has("chest_demo"):
		spawn_chest()
		for chest_node in chests.get_children():
			chest_node.global_position = player.global_position + Vector2(220, -30)
	if OS.get_cmdline_user_args().has("map_demo"):
		hud.toggle_world_map()
	if OS.get_cmdline_user_args().has("screenshot_talent"):
		_capture_talent_screenshot()
	if OS.get_cmdline_user_args().has("screenshot_boss"):
		_capture_boss_screenshot()
	if OS.get_cmdline_user_args().has("test_dungeon_flow"):
		_run_dungeon_flow_test()
	if OS.get_cmdline_user_args().has("status_demo"):
		_run_status_demo()
	if OS.get_cmdline_user_args().has("mouse_demo"):
		spawn_enemy("shooter", false, false, player.global_position + Vector2(130, 0))
	if OS.get_cmdline_user_args().has("test_dungeon_death"):
		_run_dungeon_death_test()
	if OS.get_cmdline_user_args().has("test_dungeon_bounds"):
		_run_dungeon_bounds_test()
	if OS.get_cmdline_user_args().has("test_aggro"):
		_run_aggro_test()
	if OS.get_cmdline_user_args().has("test_talent_quality"):
		_run_talent_quality_test()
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
		_complete_dungeon_level(player.global_position)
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
func _run_status_demo() -> void:
	await get_tree().create_timer(0.4).timeout
	var enemy := EmberEnemy.new()
	enemy.setup(self, player, "tank", 1.0, false, false)
	enemy.global_position = player.global_position + Vector2(130, -10)
	enemies.add_child(enemy)
	enemy.apply_poison(12.0, 6.0)
	enemy.burn_time = 6.0
	enemy.burn_tick = 0.5
	player.weapon_poison = true
	player.weapon_fire = true
func _run_dungeon_death_test() -> void:
	await get_tree().create_timer(0.4).timeout
	player.take_damage(player.max_hp * 5.0)
	await get_tree().create_timer(0.3).timeout
	var panel_ok := is_instance_valid(hud.end_panel)
	var button_texts: Array[String] = []
	if panel_ok:
		for child in hud.end_panel.get_children():
			if child is Button:
				button_texts.append(child.text)
	print("DEATH_TEST panel=%s buttons=%s talents=%d" % [str(panel_ok), ",".join(button_texts), run_upgrades.size()])
	get_tree().quit()
func _capture_talent_screenshot() -> void:
	await get_tree().create_timer(1.3).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://talent_shot.png")
	print("TALENT_SHOT_SAVED")
	get_tree().quit()
func _capture_boss_screenshot() -> void:
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(hud) and is_instance_valid(hud.upgrade_panel):
		hud._pick(available_upgrades()[0])
	await get_tree().create_timer(0.3).timeout
	player.global_position = dungeon_final_point
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(dungeon_final_boss):
		dungeon_final_boss.take_damage(99999.0)
	await get_tree().create_timer(3.6).timeout
	if is_instance_valid(portal_node):
		player.global_position = portal_node.global_position + Vector2(-150.0, 0.0)
	await get_tree().create_timer(0.3).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://boss_shot.png")
	print("BOSS_SHOT_SAVED portal=%s pickups=%d" % [str(portal_ready), pickups.get_child_count()])
	get_tree().quit()
func _run_talent_quality_test() -> void:
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(hud) and is_instance_valid(hud.upgrade_panel):
		hud._pick(available_upgrades()[0])
	await get_tree().create_timer(0.2).timeout
	player.apply_upgrade("dash_heart", 1)
	player.apply_upgrade("dash_heart", 4)
	player.apply_upgrade("hunter", 4)
	var probe: EmberEnemy = null
	for e in enemies.get_children():
		if e is EmberEnemy:
			probe = e
			break
	if is_instance_valid(probe):
		probe.marked_time = 0.0
		on_spirit_sword_hit(probe, 1.0)
	var counts := [0, 0, 0, 0, 0]
	for i in 400:
		counts[_roll_quality()] += 1
	print("TALENT_TEST dash_red=%.2f dash_mult=%.2f hunter=%.2f marked=%.1f" % [player.dash_cd_reduction, player.dash_cd_mult, player.hunter_crit_bonus, probe.marked_time if is_instance_valid(probe) else -1.0])
	run_state = {"upgrades": ["hunter"], "qualities": [4]}
	player.hunter_crit_bonus = 0.0
	player.hunter_mark_enabled = false
	_apply_run_state()
	print("TALENT_CARRY hunter=%.2f enabled=%s" % [player.hunter_crit_bonus, str(player.hunter_mark_enabled)])
	print("QUALITY_ROLLS white=%d blue=%d purple=%d gold=%d" % [counts[1], counts[2], counts[3], counts[4]])
	get_tree().quit()
func _run_aggro_test() -> void:
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(hud) and is_instance_valid(hud.upgrade_panel):
		hud._pick(available_upgrades()[0])
	await get_tree().create_timer(0.2).timeout
	var probe: EmberEnemy = null
	for e in enemies.get_children():
		if e is EmberEnemy:
			probe = e
			break
	if not is_instance_valid(probe):
		print("AGGRO no_enemy")
		get_tree().quit()
		return
	probe.home_position = probe.global_position
	probe.home_set = true
	player.global_position = probe.global_position + Vector2(220, 0)
	probe.aggro_active = true
	probe.aggro_memory = 0.05
	probe.aggro_cooldown = 0.0
	probe._physics_process(0.2)
	await get_tree().create_timer(0.05).timeout
	print("AGGRO_GIVEUP active=%s cd=%.1f" % [str(probe.aggro_active), probe.aggro_cooldown])
	probe.take_damage(1.0, false, false, false, false)
	print("AGGRO_HIT active=%s mem=%.1f" % [str(probe.aggro_active), probe.aggro_memory])
	get_tree().quit()
func _run_dungeon_bounds_test() -> void:
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(hud) and is_instance_valid(hud.upgrade_panel):
		hud._pick(available_upgrades()[0])
	await get_tree().create_timer(0.2).timeout
	var probe_enemy: EmberEnemy = null
	for e in enemies.get_children():
		if e is EmberEnemy:
			probe_enemy = e
			break
	if not is_instance_valid(probe_enemy):
		print("BOUNDS no_enemy")
		get_tree().quit()
		return
	probe_enemy.global_position = player.global_position + Vector2(900, 0)
	await get_tree().create_timer(0.7).timeout
	var ep := probe_enemy.global_position
	var en: Vector2 = dungeon_mask.nearest_point(ep)
	print("BOUNDS_ENEMY blocked=%s off=%.0f half=%.0f" % [str(dungeon_mask.is_blocked_at(ep, 12.0)), ep.distance_to(en), dungeon_mask.half_width])
	var probe_pickup: Node2D = PickupScript.new()
	probe_pickup.setup(self, player, Color.WHITE)
	probe_pickup.global_position = player.global_position + Vector2(-800, 0)
	pickups.add_child(probe_pickup)
	await get_tree().create_timer(0.3).timeout
	var pp: Vector2 = probe_pickup.global_position
	var pn: Vector2 = dungeon_mask.nearest_point(pp)
	print("BOUNDS_ITEM blocked=%s off=%.0f" % [str(dungeon_mask.is_blocked_at(pp, 30.0)), pp.distance_to(pn)])
	var probe_chest: Node2D = TreasureChestScript.new()
	probe_chest.setup(self)
	probe_chest.global_position = player.global_position + Vector2(700, 0)
	chests.add_child(probe_chest)
	await get_tree().create_timer(0.3).timeout
	var cp: Vector2 = probe_chest.global_position
	var cn: Vector2 = dungeon_mask.nearest_point(cp)
	print("BOUNDS_CHEST blocked=%s off=%.0f" % [str(dungeon_mask.is_blocked_at(cp, 42.0)), cp.distance_to(cn)])
	print("BOUNDS_MUSIC playing=%s loop=%s len=%.1fs" % [str(dungeon_music.playing), str(dungeon_music.stream.loop), dungeon_music.stream.get_length()])
	get_tree().quit()
func _run_dungeon_flow_test() -> void:
	await get_tree().create_timer(0.4).timeout
	print("FLOW_START level=%d big=%s tier=%d upgrades=%d blades=%d hp=%.0f/%.0f path_len=%.0fm scale=%.2f music=%.1fs loop=%s" % [run_level, str(dungeon_is_big), run_tier, run_upgrades.size(), player.orbit_count, player.hp, player.max_hp, _path_length() / pixels_per_meter, scaling, dungeon_music.stream.get_length() if is_instance_valid(dungeon_music) else -1.0, str(dungeon_music.stream.loop) if is_instance_valid(dungeon_music) and dungeon_music.stream is AudioStreamMP3 else "?"])
	if is_instance_valid(hud) and is_instance_valid(hud.upgrade_panel):
		hud._pick(available_upgrades()[0])
	await get_tree().create_timer(0.2).timeout
	print("FLOW_AFTER_START level=%d upgrades=%d" % [run_level, run_upgrades.size()])
	if dungeon_mode:
		for mini_point in dungeon_mini_points:
			player.global_position = mini_point
			_update_dungeon(0.0)
	player.global_position = dungeon_final_point
	_update_dungeon(0.0)
	print("FLOW_BOSS_CHECK level=%d big=%s minis=%d bosses=%d final_valid=%s half=%.0f arena=%.0f" % [run_level, str(dungeon_is_big), dungeon_mini_points.size(), count_bosses(), str(is_instance_valid(dungeon_final_boss)), dungeon_mask.half_width if is_instance_valid(dungeon_mask) else -1.0, dungeon_mask.half_width_at(dungeon_final_point) if is_instance_valid(dungeon_mask) else -1.0])
	if run_level < 7:
		if is_instance_valid(dungeon_final_boss):
			dungeon_final_boss.take_damage(99999.0)
		else:
			_complete_dungeon_level(player.global_position)
		await get_tree().create_timer(0.2).timeout
		print("FLOW_LOOT level=%d pickups=%d chests=%d" % [run_level, pickups.get_child_count(), chests.get_child_count()])
		await get_tree().create_timer(3.4).timeout
		print("FLOW_PORTAL level=%d ready=%s" % [run_level, str(portal_ready)])
		if is_instance_valid(portal_node):
			player.global_position = portal_node.global_position
		Input.action_press("interact")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("interact")
		await get_tree().create_timer(0.15).timeout
		var e_ok := is_instance_valid(hud) and is_instance_valid(hud.upgrade_panel)
		print("FLOW_E level=%d panel=%s" % [run_level, str(e_ok)])
		if not e_ok:
			_use_portal()
			await get_tree().create_timer(0.2).timeout
		if is_instance_valid(hud) and is_instance_valid(hud.upgrade_panel):
			hud._pick(available_upgrades()[0])
	else:
		print("FLOW_DONE")
		get_tree().quit()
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
	loot_magnet_timer = maxf(0.0, loot_magnet_timer - delta)
	if ended:
		return
	if networked:
		_send_net_state(delta)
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
	if competitive_mode:
		_update_competitive_zone(delta)
		_update_stealth_grass()
		competitive_win_timer -= delta
		if competitive_win_timer <= 0.0:
			competitive_win_timer = 1.0
			_check_competitive_win()
		competitive_focus_timer -= delta
		if competitive_focus_timer <= 0.0:
			competitive_focus_timer = 1.0
			_update_competitive_focus()
	if is_instance_valid(player) and player.alive and player.scabbard_auto_interval > 0.0:
		player.scabbard_auto_timer += delta
		if player.scabbard_auto_timer >= player.scabbard_auto_interval:
			player.scabbard_auto_timer = 0.0
			player.add_blade_to_scabbard()
	enemy_lod_timer -= delta
	if enemy_lod_timer <= 0.0:
		enemy_lod_timer = 0.5
		if competitive_mode:
			competitive_rivals = competitive_rivals.filter(func(rival): return is_instance_valid(rival) and rival.hp > 0.0)
		if is_instance_valid(player):
			var low_fps := Engine.get_frames_per_second() < 30
			var view_center := camera.get_screen_center_position() if is_instance_valid(camera) else player.global_position
			var view_rect := Rect2(view_center - get_viewport_rect().size * 0.5, get_viewport_rect().size).grow(280.0)
			for enemy_node in enemies.get_children():
				if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
					continue
				var enemy := enemy_node as EmberEnemy
				var lod_range := 1200.0
				if enemy.boss:
					lod_range = 1800.0
				elif enemy.kind == "rival":
					lod_range = 1500.0
				if low_fps:
					lod_range *= 0.72
				if competitive_mode and enemy.kind == "rival":
					lod_range = 2600.0
				var enemy_pos := enemy.global_position
				var distance := enemy_pos.distance_to(player.global_position)
				var on_screen := view_rect.has_point(enemy_pos)
				# Off-screen ordinary enemies sleep completely. BOSS keeps running so
				# its fight state does not freeze when it leaves the view.
				var active := distance < lod_range
				if not enemy.boss:
					active = active and on_screen
				enemy.set_visible(on_screen)
				enemy.set_physics_process(active)
				enemy.set_process(active or enemy.boss)
				if enemy.boss:
					enemy.lod_interval = 0.0
				elif enemy.kind == "rival":
					enemy.lod_interval = 0.06 if on_screen and distance > 1000.0 else 0.0
				else:
					if distance > 1400.0:
						enemy.lod_interval = 0.16
					elif distance > 900.0:
						enemy.lod_interval = 0.08
					else:
						enemy.lod_interval = 0.0
				if not active or enemy.lod_interval <= 0.0:
					enemy.lod_timer = 0.0
			for chest_node in chests.get_children():
				if is_instance_valid(chest_node):
					chest_node.set_visible(view_rect.has_point(chest_node.global_position))
			for pickup_node in pickups.get_children():
				if is_instance_valid(pickup_node):
					var pickup_near: bool = pickup_node.global_position.distance_to(player.global_position) < 950.0
					var pickup_on_screen := view_rect.has_point(pickup_node.global_position)
					var magnet_all := loot_magnet_timer > 0.0
					var pickup_active := magnet_all or (pickup_near and pickup_on_screen)
					pickup_node.set_visible(pickup_on_screen or magnet_all)
					pickup_node.set_physics_process(pickup_active)
					pickup_node.set_process(pickup_active)
			if competitive_mode:
				for patch in wilderness_patches:
					if is_instance_valid(patch):
						patch.set_visible(view_rect.grow(1100.0).has_point(patch.global_position))
				for grass in grass_patches:
					if is_instance_valid(grass):
						grass.set_visible(view_rect.grow(160.0).has_point(grass.global_position))
	if dungeon_mode:
		if not competitive_mode:
			_update_dungeon(delta)
			_update_portal(delta)
		_clamp_dungeon_items()
	if dungeon_mode:
		wave = run_level
		last_wave = wave
	else:
		wave = 1 + int(elapsed / 38.0) + wave_bonus
		if wave != last_wave:
			last_wave = wave
			hud.show_toast("第 %d 波 · 敌人增强" % wave, Color("#ff9a8a"))
	camera_shake = maxf(0.0, camera_shake - delta * 26.0)
	if camera_shake > 0.01:
		camera.offset = Vector2(rng.randf_range(-camera_shake, camera_shake), rng.randf_range(-camera_shake, camera_shake))
	else:
		camera.offset = Vector2.ZERO
	spawn_timer -= delta
	pickup_timer -= delta
	var distance_m := distance_from_origin_meters()
	var swarm_mult := mini(16, 1 << int(elapsed / 180.0))
	var cap := mini(400, (16 + wave * 4 + int(distance_m / 10.0)) * swarm_mult)
	if not dungeon_mode and spawn_timer <= 0 and enemies.get_child_count() < cap:
		spawn_timer = maxf(0.06, (0.725 - wave * 0.045 - distance_m * 0.0015) / float(swarm_mult))
		var roll:=rng.randf();var kind:="chaser"
		if (level_id >= 1 or elapsed > 25) and roll > 0.52:
			kind = "shooter"
		if (level_id >= 2 or elapsed > 50) and roll > 0.78:
			kind = "tank"
		var elite_chance := 0.12 + level_id * 0.04 + minf(0.35, distance_m / 400.0)
		spawn_enemy(kind, elapsed > 55 and rng.randf() < elite_chance)
	if not dungeon_mode and pickup_timer <= 0:
		pickup_timer = rng.randf_range(4.5, 7.5)
		spawn_weapon_pickup_at(position_around_player(220.0, 620.0))
	rival_timer -= delta
	if not dungeon_mode and rival_timer <= 0.0:
		rival_timer = rng.randf_range(10.0, 14.0)
		if count_rivals() < 8:
			spawn_rival()
	if not dungeon_mode:
		chest_timer -= delta * chest_rate_mult
		if chest_timer <= 0.0:
			chest_timer = rng.randf_range(10.0, 15.0)
			if chests.get_child_count() < 5:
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
	if competitive_mode:
		amount = minf(amount * 0.12, 0.18)
	camera_shake = maxf(camera_shake, amount)
func spawn_ring_boss(ring_index: int, offscreen := false) -> EmberEnemy:
	if ended:
		return null
	var boss := EmberEnemy.new()
	var ring_scale := 1.0 + float(ring_index - 1) * 0.55
	boss.setup(self, player, "boss", scaling * ring_scale, false, true, scaling * ring_scale, ring_index)
	boss.rival_blade_cap = 180
	var boss_blade_total := 10 * int(pow(2.0, float(bosses_killed)))
	if dungeon_mode:
		boss_blade_total = mini(40, 6 + run_tier * 2 + (4 if dungeon_is_big else 0))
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
		hud.show_toast("第 %d 环 · BOSS 降临" % ring_index, Color("#ff9a62"))
	shake_camera(4.0)
	return boss
func position_around_player(min_distance: float, max_distance: float) -> Vector2:
	var angle := rng.randf_range(0.0, TAU)
	var distance := rng.randf_range(min_distance, max_distance)
	return player.global_position + Vector2.RIGHT.rotated(angle) * distance
func distance_scale() -> float:
	return 1.0 + distance_from_origin_meters() * distance_power_per_100m / 100.0
func magnet_radius() -> float:
	if loot_magnet_timer > 0.0:
		return 1000000.0
	var bonus_m := 0.0
	if is_instance_valid(player):
		bonus_m = player.magnet_bonus_m
	return 150.0 + bonus_m * pixels_per_meter
func enemy_pickup_radius() -> float:
	if loot_magnet_timer > 0.0:
		return 70.0
	return maxf(70.0, magnet_radius() * 0.55)
func spawn_enemy(kind: String, elite := false, boss := false, spawn_pos := Vector2.INF) -> void:
	if ended:
		return
	var dist_scale := 1.0 if dungeon_mode else distance_scale()
	var enemy := EmberEnemy.new()
	enemy.setup(self, player, kind, scaling * dist_scale, elite, boss, scaling * dist_scale)
	var spawn_point: Vector2 = spawn_pos if spawn_pos != Vector2.INF else (position_around_player(460.0, 620.0) if boss else position_around_player(900.0, 1150.0))
	if dungeon_mode and is_instance_valid(dungeon_mask):
		spawn_point = dungeon_mask.constrain_position(spawn_point, 20.0)
	enemy.global_position = spawn_point
	enemy.defeated.connect(_on_enemy_defeated)
	enemies.add_child(enemy)
	if competitive_mode and spawn_point.distance_to(player.global_position) > 1200.0:
		enemy.set_physics_process(false)
func _update_stealth_grass() -> void:
	if not is_instance_valid(player):
		return
	var hidden := false
	for grass in grass_patches:
		if is_instance_valid(grass) and grass.contains(player.global_position):
			hidden = true
			break
	player.in_grass = hidden
	player.modulate.a = 0.55 if hidden else 1.0
func _apply_competitive_palette() -> void:
	if not is_instance_valid(world):
		return
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform vec2 zone_center = vec2(0.0, 0.0);
uniform float zone_radius = 4800.0;
varying vec2 world_pos;
void vertex() {
	world_pos = VERTEX;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float zone_dist = length(world_pos - zone_center);
	float outside = smoothstep(zone_radius - 90.0, zone_radius + 90.0, zone_dist);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 base = mix(vec3(luma), tex.rgb, 0.38);
	base *= vec3(0.70, 0.78, 0.70);
	base = mix(base, vec3(0.20, 0.25, 0.20), 0.20);
	vec3 poison = mix(base, vec3(0.14, 0.34, 0.12), 0.68);
	COLOR = vec4(mix(base, poison, outside * 0.80), tex.a);
}
"""
	var palette := ShaderMaterial.new()
	palette.shader = shader
	palette.set_shader_parameter("zone_center", spawn_origin)
	palette.set_shader_parameter("zone_radius", competitive_zone_radius)
	world.material = palette
	competitive_palette_material = palette

func _update_competitive_zone_visual() -> void:
	if is_instance_valid(competitive_palette_material):
		competitive_palette_material.set_shader_parameter("zone_center", spawn_origin)
		competitive_palette_material.set_shader_parameter("zone_radius", competitive_zone_radius)

func _update_competitive_zone(delta: float) -> void:
	if not competitive_mode:
		return
	if not competitive_zone_started:
		competitive_countdown = maxf(0.0, competitive_countdown - delta)
		if competitive_countdown > 0.0:
			return
		competitive_zone_started = true
		competitive_zone_timer = 0.0
		_begin_competitive_zone_shrink()
	else:
		if competitive_zone_shrink_active:
			competitive_zone_radius = move_toward(
				competitive_zone_radius,
				competitive_zone_target_radius,
				competitive_zone_shrink_speed * delta
			)
			_update_competitive_zone_visual()
			if is_equal_approx(competitive_zone_radius, competitive_zone_target_radius):
				competitive_zone_radius = competitive_zone_target_radius
				competitive_zone_shrink_active = false
				competitive_zone_timer = 0.0
				_update_competitive_zone_visual()
				hud.show_toast("毒圈收缩完成", Color("#ff6a58"))
		else:
			competitive_zone_timer += delta
			if competitive_zone_timer >= 20.0:
				_begin_competitive_zone_shrink()
	competitive_zone_tick -= delta
	if competitive_zone_tick <= 0.0:
		competitive_zone_tick = 0.8
		if is_instance_valid(player) and player.alive:
			if player.global_position.distance_to(spawn_origin) > competitive_zone_radius:
				if player.invulnerable <= 0.0:
					player.take_damage(competitive_zone_damage, Vector2.INF)
					spawn_burst(player.global_position, Color("#65e36f"), 18)
					spawn_damage_number(player.global_position + Vector2(0, -20), competitive_zone_damage, false)
		for enemy_node in enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			var poison_target := enemy_node as EmberEnemy
			if poison_target.hp <= 0.0:
				continue
			if poison_target.global_position.distance_to(spawn_origin) <= competitive_zone_radius:
				continue
			poison_target.set_meta("zone_death", true)
			var zone_damage := competitive_zone_damage
			if poison_target.kind != "rival" and not poison_target.boss:
				zone_damage *= 2.0
			poison_target.take_damage(zone_damage, false)

func _begin_competitive_zone_shrink() -> void:
	competitive_zone_timer = 0.0
	competitive_zone_target_radius = maxf(260.0, competitive_zone_radius * 0.78)
	competitive_zone_shrink_speed = (competitive_zone_radius - competitive_zone_target_radius) / 6.0
	competitive_zone_shrink_active = true
	competitive_zone_damage += 2.0
	competitive_zone_shrinks += 1
	_update_competitive_zone_visual()
	hud.show_toast("毒圈开始缓慢收缩", Color("#ff6a58"))
func _random_safe_zone_point() -> Vector2:
	var angle := rng.randf_range(0.0, TAU)
	var distance := sqrt(rng.randf()) * 86.0 * pixels_per_meter
	return spawn_origin + Vector2.RIGHT.rotated(angle) * distance
func _random_competitive_point() -> Vector2:
	if competitive_mode:
		var half := 100.0 * pixels_per_meter
		return spawn_origin + Vector2(rng.randf_range(-half * 0.92, half * 0.92), rng.randf_range(-half * 0.92, half * 0.92))
	var total := _path_length()
	var point := _path_point_at(rng.randf_range(0.0, total))
	var ahead := _path_point_at(minf(total, point.distance_to(dungeon_path[0]) + 12.0))
	var side := (ahead - point).normalized().orthogonal()
	point += side * rng.randf_range(-dungeon_corridor_half_width * 0.65, dungeon_corridor_half_width * 0.65)
	if is_instance_valid(dungeon_mask):
		point = dungeon_mask.constrain_position(point, 24.0)
	return point
func _transfer_rival_talents(dead_rival: EmberEnemy) -> bool:
	if dead_rival.rival_talents.is_empty():
		return false
	var recipient: Node2D = dead_rival.last_attacker
	if not is_instance_valid(recipient) or recipient == dead_rival:
		recipient = null
	if not is_instance_valid(recipient):
		var best_distance := 1.0e20
		if is_instance_valid(player) and player.alive:
			best_distance = player.global_position.distance_squared_to(dead_rival.global_position)
			recipient = player
		for enemy_node in enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			var rival := enemy_node as EmberEnemy
			if rival == dead_rival or rival.kind != "rival" or rival.hp <= 0.0:
				continue
			var distance: float = rival.global_position.distance_squared_to(dead_rival.global_position)
			if distance < best_distance:
				best_distance = distance
				recipient = rival
	if recipient is EmberPlayer:
		_grant_player_competitive_talents(dead_rival.rival_talents)
	elif recipient is EmberEnemy:
		(recipient as EmberEnemy).inherit_rival_talents(dead_rival.rival_talents)
	else:
		return false
	return true
func _grant_player_competitive_talents(talents: Array) -> void:
	for talent in talents:
		var talent_id := str(talent)
		if not hud.upgrade_data.has(talent_id):
			continue
		if run_upgrades.has(talent_id):
			continue
		player.apply_upgrade(talent_id)
		run_upgrades.append(talent_id)
		run_qualities.append(1)
		talents_granted += 1
	if not talents.is_empty():
		hud.show_toast("夺取剑士天赋 ×%d" % talents.size(), Color("#ffd478"))
		spawn_burst(player.global_position, Color("#ffd478"), 24)
		update_hud()
func _update_competitive_focus() -> void:
	var best_id := 0
	var best_score := 0.0
	var second_score := 0.0
	var total_score := 0.0
	var count := 0
	if is_instance_valid(player) and player.alive and not player.in_grass:
		var player_score := player.orbit_count + run_upgrades.size() * 7.0
		best_id = player.get_instance_id()
		best_score = player_score
		second_score = 0.0
		total_score = player_score
		count = 1
	for enemy_node in competitive_rivals:
		if not is_instance_valid(enemy_node) or enemy_node.hp <= 0.0:
			continue
		var rival := enemy_node as EmberEnemy
		var score := rival.rival_blade_count + rival.rival_talents.size() * 7.0
		total_score += score
		count += 1
		if score > best_score:
			second_score = best_score
			best_score = score
			best_id = rival.get_instance_id()
		elif score > second_score:
			second_score = score
	var average := total_score / float(maxi(1, count))
	var leader_clear := best_score >= 24.0 and (best_score >= second_score * 1.30 or best_score >= average * 1.45)
	competitive_focus_id = best_id if leader_clear else 0
func get_competitive_focus(requester: Node) -> Node2D:
	if competitive_focus_id == 0 or not is_instance_valid(requester):
		return null
	if requester.get_instance_id() == competitive_focus_id:
		return null
	var focus := instance_from_id(competitive_focus_id) as Node2D
	if not is_instance_valid(focus):
		return null
	if focus is EmberPlayer and (focus as EmberPlayer).alive:
		return focus
	if focus is EmberEnemy and (focus as EmberEnemy).hp > 0.0:
		return focus
	return null
func _check_competitive_win() -> void:
	if not competitive_mode or ended:
		return
	if networked:
		if not is_instance_valid(player) or not player.alive:
			return
		if is_instance_valid(net_session) and net_session.alive_real_count() <= 1:
			ended = true
			_bank_run(1.0)
			hud.show_toast("竞技胜利 · 最后一名真人玩家", Color("#ffd478"))
			hud.show_end(true, elapsed, kills, run_upgrades.size(), _competitive_loot_summary())
		return
	if count_rivals() <= 0:
		ended = true
		_bank_run(1.0)
		hud.show_toast("竞技胜利 · 所有剑士已被击败", Color("#ffd478"))
		hud.show_end(true, elapsed, kills, run_upgrades.size(), _competitive_loot_summary())
func _competitive_loot_summary() -> String:
	var parts: Array[String] = []
	if run_gold > 0:
		parts.append("金币 %d" % run_gold)
	for key in ["玄铁", "灵石", "妖丹"]:
		var amount := int(run_materials.get(key, 0))
		if amount > 0:
			parts.append("%s %d" % [key, amount])
	return "、".join(parts) if not parts.is_empty() else "无"
func _spawn_competitive_rival(pos: Vector2) -> void:
	var rival := EmberEnemy.new()
	rival.setup(self, player, "rival", 2.0, false, false, 2.0)
	rival.rival_blade_cap = 80
	rival.rival_blade_count = 5
	rival.max_hp = 100.0
	rival.hp = 100.0
	rival.global_position = pos
	rival.defeated.connect(_on_enemy_defeated)
	enemies.add_child(rival)
	competitive_rivals.append(rival)
	if pos.distance_to(player.global_position) > 1600.0:
		rival.set_physics_process(false)

func _spawn_competitive_boss(pos: Vector2) -> void:
	var boss := EmberEnemy.new()
	boss.setup(self, player, "boss", scaling, false, true, scaling, 1)
	boss.rival_blade_cap = 180
	boss.rival_blade_count = 10
	boss.rival_rings = 2
	boss.global_position = pos
	boss.defeated.connect(_on_enemy_defeated)
	enemies.add_child(boss)

func _living_competitive_bosses() -> int:
	var total := 0
	for enemy_node in enemies.get_children():
		if is_instance_valid(enemy_node) and enemy_node is EmberEnemy and enemy_node.kind == "boss" and enemy_node.hp > 0.0:
			total += 1
	return total

func _add_local_nameplate() -> void:
	var display_name := "剑客"
	if networked and is_instance_valid(net_session) and net_session.players.has(net_session.my_id):
		display_name = str(net_session.players[net_session.my_id].get("name", "剑客"))
	var nameplate := Label.new()
	nameplate.text = display_name
	nameplate.position = Vector2(22, -62)
	nameplate.size = Vector2(140, 22)
	nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nameplate.add_theme_font_size_override("font_size", 14)
	var font := preload("res://assets/fonts/NotoSansSC-Bold.otf")
	nameplate.add_theme_font_override("font", font)
	nameplate.add_theme_color_override("font_color", Color("#9fe8ff"))
	nameplate.add_theme_color_override("font_outline_color", Color("#071014"))
	nameplate.add_theme_constant_override("outline_size", 4)
	nameplate.z_index = 31
	nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.add_child(nameplate)

func _send_net_state(delta: float) -> void:
	if not networked or not is_instance_valid(net_session) or not is_instance_valid(player):
		return
	net_send_timer += delta
	if net_send_timer < 1.0 / 20.0:
		return
	net_send_timer = 0.0
	var facing := -1.0 if player.velocity.x < -1.0 else 1.0
	net_session.send_transform(player.global_position, facing)

func _spawn_net_ghosts() -> void:
	if not is_instance_valid(net_session):
		return
	for id in net_players.keys():
		if int(id) == int(net_session.my_id):
			continue
		_ensure_net_ghost(int(id), str(net_players[id].get("name", "玩家%d" % int(id))))

func _ensure_net_ghost(id: int, nickname: String) -> void:
	if net_ghosts.has(id):
		return
	var ghost := Node2D.new()
	ghost.z_index = 19
	var sprite := Sprite2D.new()
	sprite.texture = NET_HERO_TEXTURE
	sprite.scale = Vector2(56.0 / maxf(1.0, float(NET_HERO_TEXTURE.get_height())), 56.0 / maxf(1.0, float(NET_HERO_TEXTURE.get_height())))
	ghost.add_child(sprite)
	var name_label := Label.new()
	name_label.text = nickname
	name_label.position = Vector2(-42, -52)
	name_label.size = Vector2(84, 22)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", Color("#9fe8ff"))
	name_label.add_theme_color_override("font_outline_color", Color("#071014"))
	name_label.add_theme_constant_override("outline_size", 4)
	ghost.add_child(name_label)
	ghost.global_position = player.global_position + Vector2(80.0 * (net_ghosts.size() + 1), 0.0)
	world.add_child(ghost)
	net_ghosts[id] = ghost

func _on_net_remote_transform(id: int, pos: Vector2, _facing: float) -> void:
	if not is_instance_valid(net_session):
		return
	_ensure_net_ghost(id, str(net_players.get(id, {}).get("name", "玩家%d" % id)))
	if net_ghosts.has(id):
		net_ghosts[id].global_position = net_ghosts[id].global_position.lerp(pos, 0.35)

func _on_net_peer_left(id: int) -> void:
	if net_ghosts.has(id):
		net_ghosts[id].queue_free()
		net_ghosts.erase(id)
	_check_competitive_win()

func _on_net_player_eliminated(_id: int) -> void:
	_check_competitive_win()

func _setup_competitive_mode() -> void:
	competitive_zone_radius = 100.0 * pixels_per_meter
	competitive_zone_target_radius = competitive_zone_radius
	competitive_zone_shrink_active = false
	competitive_zone_shrink_speed = 0.0
	competitive_zone_timer = 0.0
	competitive_zone_tick = 0.0
	competitive_zone_damage = 2.0
	competitive_zone_started = false
	competitive_countdown = 10.0
	competitive_zone_shrinks = 0
	player.max_hp = 100.0
	player.hp = 100.0
	while player.orbit_count < 5:
		player.add_blade()
	while player.orbit_count > 5:
		player.remove_blades(1)
	for i in 400:
		var kind := "chaser"
		if i % 5 == 0:
			kind = "shooter"
		elif i % 9 == 0:
			kind = "tank"
		spawn_enemy(kind, i % 17 == 0, false, _random_competitive_point())
	for i in 20:
		_spawn_competitive_rival(_random_safe_zone_point())
	for i in 10:
		_spawn_competitive_boss(_random_competitive_point())
	for i in 60:
		var chest_pos := _random_competitive_point()
		for attempt in 24:
			var too_close := false
			for chest_node in chests.get_children():
				if is_instance_valid(chest_node) and chest_node.global_position.distance_to(chest_pos) < 620.0:
					too_close = true
					break
			if not too_close:
				break
			chest_pos = _random_competitive_point()
		spawn_chest(chest_pos, false)
	grass_patches.clear()
	wilderness_patches.clear()
	competitive_zone_node = ZoneRingScript.new()
	competitive_zone_node.setup(self)
	add_child(competitive_zone_node)
	_update_competitive_zone_visual()
	call_deferred("_offer_starting_talent")
	hud.show_toast("竞技模式 · 20 名剑士 + 10 名 BOSS + 400 小怪", Color("#ffcf7a"))
func _spawn_dungeon_population() -> void:
	var total := _path_length()
	var mob_count := mini(260, (75 + (run_tier - 1) * 8) if dungeon_is_big else (70 + (run_tier - 1) * 15))
	if run_tier == 2:
		mob_count = mini(260, int(ceil(float(mob_count) * 1.08)))
	for i in mob_count:
		var u := float(i) / float(maxi(1, mob_count - 1))
		var t := 0.08 + 0.90 * (1.0 - pow(1.0 - u, 1.45))
		var pos := _path_point_at(total * t)
		var ahead := _path_point_at(minf(total, total * t + 10.0))
		var side := (ahead - pos).normalized().orthogonal()
		pos += side * rng.randf_range(-dungeon_corridor_half_width * 0.55, dungeon_corridor_half_width * 0.55)
		var kind := "chaser"
		if i % 5 == 0:
			kind = "shooter"
		elif i % 7 == 0:
			kind = "tank"
		spawn_enemy(kind, i % 10 == 0, false, pos)
	var chest_total := 12 if dungeon_is_big else 6
	for i in chest_total + extra_chests:
		var t := 0.12 + 0.76 * float(i) / float(maxi(1, chest_total - 1))
		var chest_pos := _path_point_at(total * t)
		var ahead := _path_point_at(minf(total, total * t + 10.0))
		var chest_side := (ahead - chest_pos).normalized().orthogonal()
		chest_pos += chest_side * (dungeon_corridor_half_width * 0.55 if i % 2 == 0 else -dungeon_corridor_half_width * 0.55)
		spawn_chest(chest_pos, false)
func count_rivals() -> int:
	var total := 0
	for enemy_node in enemies.get_children():
		if is_instance_valid(enemy_node) and enemy_node is EmberEnemy and enemy_node.kind == "rival" and enemy_node.hp > 0.0:
			total += 1
	return total
func _nerf_stage1_guardian(enemy: EmberEnemy, is_boss: bool) -> void:
	if not dungeon_mode or run_level != 1 or not is_instance_valid(enemy):
		return
	enemy.rival_blade_strength_mult *= 0.6667
	for i in enemy.rival_blade_strengths.size():
		enemy.rival_blade_strengths[i] *= 0.6667
	if is_boss:
		enemy.max_hp *= 0.70
		enemy.hp = enemy.max_hp
		enemy.rival_interval *= 1.6
func spawn_rival(spawn_pos := Vector2.INF, announce := true) -> void:
	if ended:
		return
	var rival_scale := scaling if dungeon_mode else distance_scale()
	var rival := EmberEnemy.new()
	rival.setup(self, player, "rival", rival_scale, false, false, rival_scale)
	rival.rival_blade_cap = player.max_potential_blades()
	var rival_blade_total := 10 * int(pow(2.0, float(bosses_killed)))
	if dungeon_mode and run_level == 1:
		rival_blade_total = maxi(2, int(rival_blade_total * 0.5))
	rival.rival_blade_count = mini(rival.rival_blade_cap, rival_blade_total)
	var size_growth := mini(maxi(0, 10 - rival.rival_blade_size_stacks), bosses_killed)
	rival.rival_blade_scale *= pow(1.3, float(size_growth))
	rival.rival_blade_size_stacks += size_growth
	var rival_point: Vector2 = spawn_pos if spawn_pos != Vector2.INF else position_around_player(560.0, 820.0)
	if dungeon_mode and is_instance_valid(dungeon_mask):
		rival_point = dungeon_mask.constrain_position(rival_point, 22.0)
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
	chest_point = _clamp_dungeon_item(chest_point, 42.0)
	chest.global_position = chest_point
	chests.add_child(chest)
	if announce:
		hud.show_toast("发现余烬宝箱 · 用飞剑击破", Color("#ffd478"))
func hostile_sword_targets(pos: Vector2, owner_id: int, max_range: float) -> Array[Node2D]:
	var targets: Array[Node2D] = []
	var max_squared := max_range * max_range
	if is_instance_valid(player) and player.alive and player.get_instance_id() != owner_id:
		if pos.distance_squared_to(player.global_position) <= max_squared:
			targets.append(player)
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var rival := enemy_node as EmberEnemy
		if rival.get_instance_id() == owner_id or rival.hp <= 0.0:
			continue
		if pos.distance_squared_to(rival.global_position) <= max_squared:
			targets.append(rival)
	targets.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return pos.distance_squared_to(a.global_position) < pos.distance_squared_to(b.global_position)
	)
	return targets
func nearest_hostile_sword_target(pos: Vector2, owner_id: int, max_range: float) -> Node2D:
	var targets: Array[Node2D] = hostile_sword_targets(pos, owner_id, max_range)
	return targets[0] if not targets.is_empty() else null
func cast_hostile_spirit_sword(origin: Vector2, amount: float, angle_offset := 0.0, owner: Node = null, forced_target: Node2D = null) -> void:
	if ended:
		return
	var owner_id := owner.get_instance_id() if is_instance_valid(owner) else 0
	var hostile_target: Node2D = forced_target if is_instance_valid(forced_target) else (player if owner_id == 0 else nearest_hostile_sword_target(origin, owner_id, 2200.0))
	var direction := ((hostile_target.global_position if is_instance_valid(hostile_target) else player.global_position) - origin).normalized().rotated(angle_offset)
	var sword := SpiritSwordScript.new()
	sword.setup(self, direction, amount, Color("#ff7a6a"), true, 1.0, 2200.0)
	sword.hostile_owner_id = owner_id
	sword.preferred_target = hostile_target
	sword.fixed_target = hostile_target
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
	hud.show_toast("飞剑散落", Color("#9fe8ff"))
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
	var sword_drops := rng.randi_range(2, 3)
	for i in sword_drops:
		var offset := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(30.0, 90.0)
		spawn_weapon_pickup_at(pos + offset)
	if rng.randf() < (0.35 if competitive_mode else 0.05):
		_spawn_talent_orb(pos + Vector2(0, -10))
	for i in 1:
		var potion_offset := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(26.0, 58.0)
		_spawn_health_potion(pos + potion_offset)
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
	hud.show_toast("宝箱开启", Color("#ffd478"))
func _clamp_dungeon_items() -> void:
	if not is_instance_valid(dungeon_mask):
		return
	var magnet_reach: float = 0.0
	if is_instance_valid(player):
		magnet_reach = magnet_radius() * 1.15
	for node in pickups.get_children():
		if not is_instance_valid(node) or not node is Node2D:
			continue
		# Magnetised pickups fly straight through walls to the player.
		if magnet_reach > 0.0 and node.global_position.distance_to(player.global_position) < magnet_reach:
			continue
		var radius := 24.0
		if node is WeaponPickup:
			radius = 30.0
		elif node is OrbitWeaponPickup:
			radius = 32.0
		elif node is TalentOrb:
			radius = 28.0
		node.global_position = dungeon_mask.constrain_position(node.global_position, radius)
	for chest_node in chests.get_children():
		if is_instance_valid(chest_node) and chest_node is TreasureChest:
			chest_node.global_position = dungeon_mask.constrain_position(chest_node.global_position, 42.0)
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
func _clamp_dungeon_item(pos: Vector2, radius: float) -> Vector2:
	if dungeon_mode and is_instance_valid(dungeon_mask):
		return dungeon_mask.constrain_position(pos, radius)
	return pos
func spawn_weapon_pickup_at(pos: Vector2, delay := 0.0, toss := Vector2.ZERO) -> void:
	var tint := Color("#ffd478")
	if level_id == 1:
		tint = Color("#8fd8f0")
	elif level_id == 2:
		tint = Color("#ff9a62")
	if competitive_mode:
		var existing := nearest_weapon_pickup(pos)
		if is_instance_valid(existing) and (pickups.get_child_count() >= 160 or existing.global_position.distance_to(pos) < 260.0):
			existing.add_stack(1)
			return
	var pickup := PickupScript.new()
	pickup.setup(self, player, tint, delay, toss)
	pickup.global_position = _clamp_dungeon_item(pos, 30.0)
	pickups.add_child(pickup)
func _spawn_health_potion(pos: Vector2) -> void:
	var potion := HealthPotionScript.new()
	potion.setup(self, player)
	potion.global_position = _clamp_dungeon_item(pos, 24.0)
	pickups.add_child(potion)
func _spawn_talent_orb(pos: Vector2, talent: String = "", quality_value := 0) -> void:
	var chosen := talent
	if chosen.is_empty():
		var pool := available_upgrades()
		if pool.is_empty():
			return
		chosen = str(pool[rng.randi_range(0, pool.size() - 1)])
	var quality := quality_value if quality_value > 0 else _roll_quality()
	var orb := TalentOrbScript.new()
	orb.setup(self, player, chosen, quality)
	var scatter := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(46.0, 112.0)
	orb.global_position = _clamp_dungeon_item(pos + scatter, 28.0)
	pickups.add_child(orb)

func talent_orb_icon(talent: String) -> String:
	if not is_instance_valid(hud) or talent.is_empty():
		return "✦"
	var data: Dictionary = hud.upgrade_data.get(talent, {})
	return str(data.get("icon", "✦"))

func grant_talent_orb(talent: String, quality: int) -> void:
	if talent.is_empty() or not is_instance_valid(hud) or not hud.upgrade_data.has(talent) or run_upgrades.has(talent):
		grant_random_talent()
		return
	player.apply_upgrade(talent, quality)
	run_upgrades.append(talent)
	run_qualities.append(quality)
	talents_granted += 1
	var data: Dictionary = hud.upgrade_data[talent]
	hud.show_toast("获得天赋：%s · %s" % [str(data["name"]), ["", "白", "蓝", "紫", "金"][clampi(quality, 1, 4)]], Color("#ffd478"))
	spawn_talent_pickup_effect(player.global_position, quality)
	update_hud()

func spawn_talent_pickup_effect(pos: Vector2, quality: int) -> void:
	var beam := TalentBeamScript.new()
	beam.setup(pos, hud.QUALITY_COLORS.get(quality, Color("#ffd478")) if is_instance_valid(hud) else Color("#ffd478"), player)
	effects.add_child(beam)
	spawn_burst(pos, Color("#ffd478") if quality < 4 else Color("#fff0a0"), 26 + quality * 8)
	shake_camera(3.0 + float(quality) * 1.2)
func spawn_orbit_weapon_pickup(pos: Vector2, id: String) -> void:
	var orb := OrbitWeaponPickupScript.new()
	orb.setup(self, player, id)
	orb.global_position = _clamp_dungeon_item(pos, 32.0)
	pickups.add_child(orb)
func nearest_competitive_chest(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_distance := 2400.0 * 2400.0
	for chest_node in chests.get_children():
		if not is_instance_valid(chest_node):
			continue
		if competitive_mode and competitive_zone_started and chest_node.global_position.distance_to(spawn_origin) > competitive_zone_radius - 60.0:
			continue
		var distance: float = chest_node.global_position.distance_squared_to(pos)
		if distance < best_distance:
			best_distance = distance
			best = chest_node
	return best
func nearest_rival_pickup(pos: Vector2) -> Node2D:
	var best_weapon: Node2D = null
	var weapon_distance := 1.0e20
	var best_talent: Node2D = null
	var talent_distance := 1.0e20
	for pickup_node in pickups.get_children():
		if not is_instance_valid(pickup_node):
			continue
		if competitive_mode and competitive_zone_started and pickup_node.global_position.distance_to(spawn_origin) > competitive_zone_radius - 50.0:
			continue
		var distance: float = pickup_node.global_position.distance_squared_to(pos)
		if pickup_node is WeaponPickup:
			if pickup_node.is_protected():
				continue
			if distance < weapon_distance:
				weapon_distance = distance
				best_weapon = pickup_node
		elif pickup_node is TalentOrb:
			if pickup_node.pickup_delay > 0.0:
				continue
			if distance < talent_distance:
				talent_distance = distance
				best_talent = pickup_node
	if is_instance_valid(best_weapon):
		return best_weapon
	return best_talent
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
func nearest_sword_target(pos: Vector2, max_distance := 800.0) -> Node2D:
	var chest := nearest_chest(pos)
	if is_instance_valid(chest) and chest.global_position.distance_to(pos) < minf(440.0, max_distance):
		return chest
	var best: EmberEnemy = null
	var best_distance := max_distance * max_distance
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
func nearest_enemy_in_range(pos: Vector2, max_distance: float) -> EmberEnemy:
	var best: EmberEnemy = null
	var best_distance := max_distance * max_distance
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
func cast_rune_spell(origin: Vector2, dir: Vector2, poison_mode: bool, range_ratio := 1.0) -> void:
	if not is_instance_valid(player) or ended:
		return
	range_ratio = clampf(range_ratio, 0.15, 1.0)
	if poison_mode:
		var target := player.get_global_mouse_position()
		var offset := target - origin
		var max_place := 480.0 * range_ratio
		if offset.length() > max_place:
			offset = offset.normalized() * max_place
		var cloud := PoisonCloudScript.new()
		cloud.setup(self, origin + offset, 5.0)
		effects.add_child(cloud)
		spawn_burst(origin + offset, Color("#68e878"), 14)
	else:
		var orb := RuneOrbScript.new()
		orb.setup(self, dir, 42.0 * player.damage_multiplier * player.level_damage_mult)
		orb.max_distance = 960.0 * range_ratio
		orb.global_position = origin + dir * 30.0
		effects.add_child(orb)
	shake_camera(0.8)
func spirit_targets_in_range(pos: Vector2, max_distance: float) -> Array[EmberEnemy]:
	var targets: Array[EmberEnemy] = []
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.hp <= 0.0:
			continue
		if enemy.global_position.distance_to(pos) <= max_distance:
			targets.append(enemy)
	targets.sort_custom(func(a: EmberEnemy, b: EmberEnemy):
		return a.global_position.distance_squared_to(pos) < b.global_position.distance_squared_to(pos)
	)
	return targets
func cast_spirit_swords(count: int, amount: float) -> void:
	if not is_instance_valid(player) or ended:
		return
	var targets := spirit_targets_in_range(player.global_position, spirit_sword_range)
	for i in count:
		var preferred: EmberEnemy = null
		if not targets.is_empty():
			preferred = targets[i % targets.size()]
		spirit_launch_queue.append({"amount": amount, "target": preferred})
	if not spirit_launch_running:
		_drain_spirit_sword_queue()
func _drain_spirit_sword_queue() -> void:
	spirit_launch_running = true
	while not spirit_launch_queue.is_empty() and not ended and is_instance_valid(player):
		var entry: Dictionary = spirit_launch_queue.pop_front()
		var pending_target = entry.get("target")
		var preferred_target: Node2D = null
		if pending_target != null and is_instance_valid(pending_target):
			preferred_target = pending_target as Node2D
		_launch_spirit_sword(float(entry.get("amount", 0.0)), preferred_target)
		await get_tree().create_timer(0.065).timeout
	spirit_launch_running = false
func _launch_spirit_sword(amount: float, preferred_target: Node2D = null) -> void:
	if not is_instance_valid(player) or ended:
		return
	var origin := player.global_position
	var target: Node2D = preferred_target
	if not is_instance_valid(target) or (target is EmberEnemy and (target as EmberEnemy).hp <= 0.0):
		target = nearest_enemy_in_range(origin, spirit_sword_range)
	var base_dir := player.aim_dir
	if is_instance_valid(target):
		base_dir = (target.global_position - origin).normalized()
	var launch_dir := base_dir.rotated(rng.randf_range(-0.10, 0.10))
	var tint := Color.WHITE
	if level_id == 2:
		tint = Color("#ffc27a")
	var sword := SpiritSwordScript.new()
	sword.setup(self, launch_dir, amount, tint, false, player.spirit_size_mult, spirit_sword_range, player.blade_texture, player.blade_rotation_offset)
	sword.preferred_target = target
	sword.global_position = origin + launch_dir * 28.0
	effects.add_child(sword)
	shake_camera(0.55)
func process_orbitals(_delta: float) -> void:
	if not is_instance_valid(player) or player.orbit_count <= 0:
		return
	var now := Time.get_ticks_msec()
	var broken_rival_blades: Array = []
	var broad_radius := player.ring_radius(player.orbit_rings - 1) + 90.0
	orbit_nearby_timer -= _delta
	if orbit_nearby_timer <= 0.0:
		orbit_nearby_timer = 0.12
		orbit_nearby_cache.clear()
		for enemy_node in enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			var near_enemy := enemy_node as EmberEnemy
			if near_enemy.global_position.distance_squared_to(player.global_position) <= broad_radius * broad_radius:
				orbit_nearby_cache.append(near_enemy)
	var nearby_enemies: Array[EmberEnemy] = orbit_nearby_cache
	for i in range(player.orbit_count - 1, -1, -1):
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
			var fire_marked := player.weapon_fire and enemy_node.fire_mark_time > 0.0
			var crit_bonus := player.hunter_crit_bonus if enemy_node.marked_time > 0.0 else 0.0
			if fire_marked:
				crit_bonus += player.fire_mark_crit_bonus
			var crit := rng.randf() < minf(0.9, player.crit_chance + crit_bonus)
			var orbit_hit_damage := blade_damage * player.damage_multiplier * player.orbit_damage_mult * player.level_damage_mult
			if crit:
				orbit_hit_damage *= player.crit_damage_mult
			if fire_marked:
				orbit_hit_damage *= 1.0 + player.fire_mark_damage_bonus
			if player.rune_mark_enabled and enemy_node.rune_mark_time > 0.0:
				orbit_hit_damage *= 1.0 + player.rune_mark_damage_bonus
			if enemy_node.boss:
				orbit_hit_damage *= boss_damage_mult
			var ignite_hit: bool = player.burn or player.flame_talent
			if player.weapon_poison and enemy_node.is_inside_tree():
				enemy_node.apply_poison(maxf(3.0, orbit_hit_damage * 0.14), player.weapon_poison_duration)
			if player.weapon_fire:
				enemy_node.apply_fire_mark()
			enemy_node.mark_attacker(player)
			enemy_node.take_damage(orbit_hit_damage, ignite_hit, crit)
			spawn_blade_hit_effect(blade_pos, player.orbit_weapon_tint)
			play_monster_hit(blade_pos)
			if not crit:
				shake_camera(0.35)
			if crit:
				spawn_burst(blade_pos, Color("#ffd24a"), 8)
				shake_camera(2.2)
			var knock_force := maxf(player.blade_knockback, 24.0)
			if player.wind_talent:
				knock_force = maxf(knock_force, 30.0)
			var push_dir: Vector2 = (enemy_node.global_position - player.global_position).normalized()
			if knock_force > 0.0:
				enemy_node.apply_knockback(push_dir * knock_force * (0.35 if enemy_node.boss else 1.0))
			if player.thunder_talent:
				try_lightning_on(enemy_node, orbit_hit_damage * 0.8, 0.22)
			if crit and player.crit_thunder_talent:
				try_lightning_on(enemy_node, orbit_hit_damage * 0.7, 1.0)
			if player.chain_lightning_level > 0:
				try_chain_lightning(enemy_node, orbit_hit_damage * 0.75, player.chain_lightning_level)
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
			var chest_key: int = i * 1000000007 + int(chest.get_instance_id())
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
			play_sword_clash(cancel_pos)
			shake_camera(1.2)
			player.remove_blade_at(i)
			break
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
				play_sword_clash(rival_blade_pos)
				if player.orbit_recoil_cd <= 0.0:
					var recoil_dir: Vector2 = (player.global_position - rival_blade_pos).normalized()
					if recoil_dir.length_squared() < 0.01:
						recoil_dir = -player.aim_dir
					player.apply_orbit_recoil(recoil_dir, 200.0)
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
		if competitive_mode and not enemy.visible:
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
					var clash_mid: Vector2 = (entry["pos"] + other["pos"]) * 0.5
					play_sword_clash(clash_mid)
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
			var both_empty := a.rival_blade_count <= 0 and b.rival_blade_count <= 0
			var body_damage_a := clampf(b.damage * (0.35 if both_empty else 0.20), 5.0, 18.0)
			var body_damage_b := clampf(a.damage * (0.35 if both_empty else 0.20), 5.0, 18.0)
			a.take_damage(body_damage_a, false)
			b.take_damage(body_damage_b, false)
			for rival in [a, b]:
				if not is_instance_valid(rival) or rival.hp <= 0.0:
					continue
				if rival.rival_blade_count > 0 and not rival.rival_blades.is_empty():
					var blade_pos: Vector2 = rival.global_position + rival.rival_blades[0].position
					if rival.damage_rival_blade(0, 9999.0):
						broken.append({"rival": rival, "index": 0, "pos": blade_pos})
			if not broken.is_empty():
				_resolve_rival_blade_breaks(broken)
			spawn_blade_hit_effect(mid, Color("#ffd478"))
			spawn_burst(mid, Color("#ffd478"), 8)
			play_sword_clash(mid)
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
func spawn_boss_poison_cloud(world_pos: Vector2) -> void:
	var cloud := PoisonCloudScript.new()
	cloud.setup(self, world_pos, 6.0, true)
	effects.add_child(cloud)
func spawn_boss_explosion(world_pos: Vector2, blast_radius := 110.0) -> void:
	var blast := BossExplosionScript.new()
	blast.setup(world_pos, blast_radius)
	effects.add_child(blast)
func damage_orbit_blades_in_radius(center: Vector2, radius: float, amount: float) -> void:
	var broken_any := false
	for idx in range(player.blade_strengths.size() - 1, -1, -1):
		if idx >= player.blade_strengths.size():
			continue
		var blade_pos := player.blade_position(idx)
		if blade_pos.distance_to(center) > radius:
			continue
		if player.damage_blade(idx, amount):
			var drop_pos := blade_pos + _drop_scatter(50.0, 520.0)
			var toss_dir := drop_pos - player.global_position
			if toss_dir.length() < 1.0:
				toss_dir = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU))
			player.remove_blade_at(idx)
			_drop_broken_blade(drop_pos, toss_dir.normalized() * rng.randf_range(420.0, 900.0), 2.0)
			spawn_burst(blade_pos, Color("#ff9a5a"), 10)
			broken_any = true
		else:
			spawn_burst(blade_pos, Color("#ffb066"), 4)
	if broken_any:
		shake_camera(3.0)
func spawn_boss_light_pillars(center: Vector2) -> void:
	if ended:
		return
	var count := rng.randi_range(3, 5)
	for i in count:
		var angle := TAU * float(i) / float(count) + rng.randf_range(-0.45, 0.45)
		var distance := rng.randf_range(150.0, 430.0)
		var pillar_pos := center + Vector2.RIGHT.rotated(angle) * distance
		if dungeon_mode and is_instance_valid(dungeon_mask):
			pillar_pos = dungeon_mask.constrain_position(pillar_pos, 74.0)
		var pillar := LightPillarScript.new()
		pillar.setup(self, pillar_pos, 3.0)
		pillar.leave_poison = i % 2 == 0
		effects.add_child(pillar)
	hud.show_toast("烈焰将至 · 2 秒后爆炸", Color("#ffd478"))
func spawn_burst(pos:Vector2,color:Color,count:int)->void:
	if not _sound_visible(pos, 120.0):
		return
	burst_budget_window -= get_process_delta_time()
	if burst_budget_window <= 0.0:
		burst_budget_window = 0.05
		burst_budget_count = 0
	if burst_budget_count >= 10:
		return
	burst_budget_count += 1
	var burst:=BurstEffect.new();burst.setup(pos,color,count);effects.add_child(burst)
func _sound_visible(source_pos: Vector2, margin := 160.0) -> bool:
	if source_pos == Vector2.INF or not is_instance_valid(camera):
		return true
	var view_center := camera.get_screen_center_position()
	var view_rect := Rect2(view_center - get_viewport_rect().size * 0.5, get_viewport_rect().size).grow(margin)
	return view_rect.has_point(source_pos)
func play_monster_hit(source_pos := Vector2.INF) -> void:
	if not _sound_visible(source_pos):
		return
	var now := Time.get_ticks_msec()
	if now - last_monster_hit_ms < 85:
		return
	last_monster_hit_ms = now
	var audio := AudioStreamPlayer.new()
	audio.stream = MONSTER_HIT_SOUND
	audio.bus = "SFX"
	audio.volume_db = -11.0
	audio.max_polyphony = 1
	add_child(audio)
	audio.play()
	get_tree().create_timer(0.50).timeout.connect(func():
		if is_instance_valid(audio):
			audio.queue_free()
	)
func play_chest_hit(source_pos := Vector2.INF) -> void:
	if not _sound_visible(source_pos):
		return
	var now := Time.get_ticks_msec()
	if now - last_chest_hit_ms < 80:
		return
	last_chest_hit_ms = now
	var audio := AudioStreamPlayer.new()
	audio.stream = MONSTER_HIT_SOUND
	audio.bus = "SFX"
	audio.volume_db = -8.0
	audio.pitch_scale = 0.82
	audio.max_polyphony = 1
	add_child(audio)
	audio.play()
	get_tree().create_timer(0.50).timeout.connect(func():
		if is_instance_valid(audio):
			audio.queue_free()
	)
func play_player_hurt(source_pos := Vector2.INF) -> void:
	if not _sound_visible(source_pos):
		return
	var now := Time.get_ticks_msec()
	if now - last_player_hurt_ms < 110:
		return
	last_player_hurt_ms = now
	var audio := AudioStreamPlayer.new()
	audio.stream = MONSTER_HIT_SOUND
	audio.bus = "SFX"
	audio.volume_db = -6.0
	audio.pitch_scale = 0.62
	audio.max_polyphony = 1
	add_child(audio)
	audio.play()
	get_tree().create_timer(0.45).timeout.connect(func():
		if is_instance_valid(audio):
			audio.queue_free()
	)
func play_bullet_break(source_pos := Vector2.INF) -> void:
	if not _sound_visible(source_pos, 120.0):
		return
	var now := Time.get_ticks_msec()
	if now - last_bullet_break_ms < 65:
		return
	last_bullet_break_ms = now
	var audio := AudioStreamPlayer.new()
	audio.stream = MONSTER_HIT_SOUND
	audio.bus = "SFX"
	audio.volume_db = -10.0
	audio.pitch_scale = 1.42
	audio.max_polyphony = 1
	add_child(audio)
	audio.play()
	get_tree().create_timer(0.35).timeout.connect(func():
		if is_instance_valid(audio):
			audio.queue_free()
	)
func spawn_blade_hit_effect(pos: Vector2, tint: Color) -> void:
	if not _sound_visible(pos, 120.0):
		return
	var spark := BladeHitSpark.new()
	spark.setup(pos, tint)
	effects.add_child(spark)
func play_sword_clash(source_pos := Vector2.INF) -> void:
	if not _sound_visible(source_pos):
		return
	var now := Time.get_ticks_msec()
	if now - last_impact_sound_ms < 90:
		return
	last_impact_sound_ms = now
	var audio := AudioStreamPlayer.new()
	audio.stream = IMPACT_SOUND
	audio.bus = "SFX"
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
	play_sword_clash(pos)
func spawn_enemy_death(pos:Vector2,color:Color,is_boss:bool)->void:
	if not _sound_visible(pos, 160.0):
		return
	spawn_burst(pos,color,52 if is_boss else 26)
	spawn_burst(pos,color.lightened(0.35),18 if is_boss else 9)
	spawn_burst(pos,Color(1.0,0.92,0.72),10 if is_boss else 5)
	shake_camera(4.5 if is_boss else 2.0)
func on_spirit_sword_hit(enemy: EmberEnemy, damage: float, bounce_depth := 0) -> void:
	if not is_instance_valid(enemy) or enemy.hp <= 0.0:
		return
	if is_instance_valid(player) and player.spirit_bounces > 0 and bounce_depth < player.spirit_bounces:
		_spawn_ricochet_sword(enemy, damage * 0.75, bounce_depth + 1)
	if is_instance_valid(player) and player.spirit_thunder_talent:
		try_lightning_on(enemy, damage * 0.8, 1.0)
	if is_instance_valid(player) and player.hunter_mark_enabled:
		enemy.marked_time = maxf(enemy.marked_time, 6.0)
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
	sword.setup(self, dir, damage, Color("#ffd36b"), false, player.spirit_size_mult * 0.85, spirit_sword_range, player.blade_texture, player.blade_rotation_offset)
	sword.ignore_enemy = from_enemy
	sword.bounce_depth = depth
	sword.global_position = from_enemy.global_position + dir * 24.0
	effects.add_child(sword)
func on_player_dash(pos: Vector2) -> void:
	if not is_instance_valid(player) or not player.dash_thunder_talent:
		return
	var candidates: Array[EmberEnemy] = []
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.hp <= 0.0:
			continue
		if pos.distance_to(enemy.global_position) <= 460.0:
			candidates.append(enemy)
	candidates.sort_custom(func(a, b): return pos.distance_squared_to(a.global_position) < pos.distance_squared_to(b.global_position))
	var bolts := mini(player.dash_thunder_power, candidates.size())
	for i in bolts:
		try_lightning_on(candidates[i], blade_damage * player.damage_multiplier * 1.2, 1.0)
func on_poison_damage_tick(enemy: EmberEnemy, poison_damage: float) -> void:
	if not is_instance_valid(player) or not player.poison_thunder_talent:
		return
	if not is_instance_valid(enemy) or enemy.hp <= 0.0:
		return
	try_lightning_on(enemy, maxf(12.0, poison_damage * 4.0), 1.0, 450)
func try_lightning_on(target: EmberEnemy, damage: float, chance := 1.0, cooldown_ms := 700) -> bool:
	if not is_instance_valid(target) or target.hp <= 0.0:
		return false
	var now := Time.get_ticks_msec()
	var key := int(target.get_instance_id())
	if now < int(lightning_cd.get(key, 0)):
		return false
	if chance < 1.0 and rng.randf() > minf(1.0, chance + player.lightning_chance_bonus):
		return false
	lightning_cd[key] = now + cooldown_ms
	spawn_lightning_strike(target.global_position, damage * player.lightning_damage_mult, target)
	return true

func try_chain_lightning(source: EmberEnemy, damage: float, level: int) -> void:
	if not is_instance_valid(source) or source.hp <= 0.0:
		return
	var now := Time.get_ticks_msec()
	var key := int(source.get_instance_id())
	if now < int(chain_lightning_cd.get(key, 0)):
		return
	var base_chance: float = [0.10, 0.25, 0.40, 0.50][clampi(level - 1, 0, 3)]
	if rng.randf() > minf(1.0, base_chance + player.lightning_chance_bonus):
		return
	chain_lightning_cd[key] = now + 450
	var points: Array[Vector2] = [source.global_position]
	var hit_ids := {key: true}
	var current := source
	var jumps := mini(3 + level, 7)
	for i in jumps:
		var next: EmberEnemy = null
		var best_dist := INF
		for enemy_node in enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			var enemy := enemy_node as EmberEnemy
			if enemy.hp <= 0.0 or hit_ids.has(int(enemy.get_instance_id())):
				continue
			var d := current.global_position.distance_squared_to(enemy.global_position)
			if d < best_dist and d <= 300.0 * 300.0:
				best_dist = d
				next = enemy
		if not is_instance_valid(next):
			break
		hit_ids[int(next.get_instance_id())] = true
		points.append(next.global_position)
		next.take_damage(damage * player.lightning_damage_mult * (1.0 - i * 0.08), false)
		spawn_burst(next.global_position, Color("#bfe8ff"), 8)
		current = next
	if points.size() < 2:
		return
	var bolt := ChainLightningBolt.new()
	bolt.setup(points)
	effects.add_child(bolt)
func _run_vfx_demo() -> void:
	if not is_instance_valid(player):
		return
	spawn_lightning_strike(player.global_position + Vector2(170, -20), 0.0, null)
	spawn_boss_explosion(player.global_position + Vector2(-220, 40), 110.0)
	spawn_boss_poison_cloud(player.global_position + Vector2(240, 80))
	cast_rune_spell(player.global_position, Vector2.RIGHT, false, 1.0)

func _weather_level_config_path() -> String:
	return "user://level_weather.cfg"

func _weather_schemes_path() -> String:
	return "user://weather_schemes.json"

func _load_weather_schemes() -> void:
	weather_schemes = []
	if not FileAccess.file_exists(_weather_schemes_path()):
		return
	var file := FileAccess.open(_weather_schemes_path(), FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Array:
		for entry in parsed:
			if entry is Dictionary:
				if entry.has("post") and typeof(entry["post"]) == TYPE_DICTIONARY:
					entry["post"].erase("vignette")
				weather_schemes.append(entry)

func _save_weather_schemes() -> void:
	var file := FileAccess.open(_weather_schemes_path(), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(weather_schemes, "\t"))
	file.close()

func _save_weather_level_default() -> void:
	_load_weather_schemes()
	var colors_json := {}
	for key in hud.weather_colors.keys():
		colors_json[key] = (hud.weather_colors[key] as Color).to_html(true)
	var post_for_scheme: Dictionary = hud.post_params.duplicate(true)
	post_for_scheme.erase("vignette")
	var scheme := {
		"params": hud.weather_params.duplicate(true),
		"colors": colors_json,
		"post": post_for_scheme,
	}
	weather_schemes.append(scheme)
	weather_scheme_cursor = weather_schemes.size() - 1
	_save_weather_schemes()
	_refresh_weather_scheme_ui()
	if is_instance_valid(hud):
		hud.show_toast("已保存 自定义方案%d" % weather_schemes.size(), Color("#8fe8ff"))

func _scheme_data(scheme: Dictionary) -> Dictionary:
	var params: Dictionary = scheme.get("params", {})
	var colors_out := {}
	var raw_colors: Dictionary = scheme.get("colors", {})
	for key in raw_colors.keys():
		colors_out[key] = Color(str(raw_colors[key]))
	var post: Dictionary = scheme.get("post", {})
	var post_out: Dictionary = post.duplicate(true)
	post_out.erase("vignette")
	return {"enabled": hud.weather_enabled, "params": params.duplicate(true), "colors": colors_out, "post": post_out}

func _apply_weather_scheme(index: int, announce := true) -> void:
	if index < 0 or index >= weather_schemes.size():
		return
	var data := _scheme_data(weather_schemes[index])
	hud.apply_weather_default(data)
	for key in data["post"].keys():
		if str(key) == "vignette":
			continue
		_set_post_process(str(key), float(data["post"][key]))
	if is_instance_valid(rain_weather):
		for key in data["params"].keys():
			rain_weather.set_parameter(str(key), float(data["params"][key]))
		for key in data["colors"].keys():
			rain_weather.set_color_parameter(str(key), data["colors"][key])
	if announce and is_instance_valid(hud):
		hud.show_toast("已应用 自定义方案%d" % (index + 1), Color("#8fe8ff"))

func _refresh_weather_scheme_ui() -> void:
	if not is_instance_valid(hud):
		return
	_load_weather_schemes()
	hud.set_weather_schemes(weather_schemes, weather_scheme_cursor)

func _on_weather_scheme_selected(index: int) -> void:
	_load_weather_schemes()
	if index < 0 or index >= weather_schemes.size():
		return
	weather_scheme_cursor = index
	_refresh_weather_scheme_ui()
	_apply_weather_scheme(index)

func _delete_weather_scheme(index: int) -> void:
	_load_weather_schemes()
	if index < 0 or index >= weather_schemes.size():
		return
	weather_schemes.remove_at(index)
	if weather_schemes.is_empty():
		weather_scheme_cursor = -1
	else:
		weather_scheme_cursor = mini(index, weather_schemes.size() - 1)
	_save_weather_schemes()
	_refresh_weather_scheme_ui()
	if weather_schemes.is_empty():
		_apply_builtin_weather_defaults()
	else:
		_apply_weather_scheme(weather_scheme_cursor, false)
	if is_instance_valid(hud):
		hud.show_toast("已删除自定义方案", Color("#8fe8ff"))

func _apply_next_weather_scheme() -> void:
	_load_weather_schemes()
	if weather_schemes.is_empty():
		if is_instance_valid(hud):
			hud.show_toast("还没有保存方案", Color("#ffb86b"))
		return
	weather_scheme_cursor = (weather_scheme_cursor + 1) % weather_schemes.size()
	_refresh_weather_scheme_ui()
	_apply_weather_scheme(weather_scheme_cursor)

func _apply_builtin_weather_defaults() -> void:
	var defaults := {
		"rain_thickness": 0.075, "rain_density": 0.8, "rain_angle_degrees": 18.0,
		"rain_brightness": 1.0, "rain_length": 0.75, "rain_speed": 1.0,
		"puddle_scale": 110.0, "reflection_strength": 1.0, "shape_variation": 0.30,
		"size_random": 0.55, "puddle_brightness": 1.0, "ripple_size": 1.0,
		"ripple_count": 8.0, "depth_strength": 0.7
	}
	var default_colors := {
		"rain_color": Color(0.65, 0.82, 0.95, 0.80),
		"water_color": Color(0.22, 0.60, 0.66, 1.0),
		"rim_color": Color(0.55, 0.86, 0.90, 1.0)
	}
	hud.apply_weather_default({"enabled": hud.weather_enabled, "params": defaults, "colors": default_colors, "post": {}})
	if is_instance_valid(rain_weather):
		for param in defaults.keys():
			rain_weather.set_parameter(str(param), float(defaults[param]))
		for param in default_colors.keys():
			rain_weather.set_color_parameter(str(param), default_colors[param])

func _load_weather_level_default() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_weather_level_config_path()) != OK:
		return
	var section := "level_%d" % run_level
	if not cfg.has_section_key(section, "data"):
		return
	var data = cfg.get_value(section, "data", {})
	if data is Dictionary:
		hud.apply_weather_default(data)
		for param in hud.post_params.keys():
			_set_post_process(str(param), float(hud.post_params[param]))
		if hud.weather_enabled:
			_set_rain_weather(true)

func _set_weather_param(param: String, value: float) -> void:
	if is_instance_valid(rain_weather) and rain_weather.has_method("set_parameter"):
		rain_weather.set_parameter(param, value)

func _set_weather_color(param: String, color: Color) -> void:
	if is_instance_valid(rain_weather) and rain_weather.has_method("set_color_parameter"):
		rain_weather.set_color_parameter(param, color)

func _set_post_process(param: String, value: float) -> void:
	if not is_instance_valid(post_process):
		post_process = PostProcessScript.new()
		add_child(post_process)
	post_process.set_param(param, value)

func _set_rain_weather(enabled: bool) -> void:
	if enabled:
		if not is_instance_valid(rain_weather):
			rain_weather = RainWeatherScene.instantiate()
			rain_weather.setup(camera, dungeon_mask, world)
			add_child(rain_weather)
		rain_weather.set_weather_visible(true)
		_load_weather_schemes()
		if not weather_schemes.is_empty():
			# Rainy levels randomly use one of the saved custom schemes.
			_apply_weather_scheme(rng.randi_range(0, weather_schemes.size() - 1), false)
		else:
			_apply_builtin_weather_defaults()
	elif is_instance_valid(rain_weather):
		rain_weather.set_weather_visible(false)

func _set_boss_rage_debug(value: float) -> void:
	if not is_instance_valid(enemies):
		return
	for e in enemies.get_children():
		if e is EmberEnemy and e.boss:
			e.set_boss_rage_debug(value)
			break


func _open_talent_book() -> void:
	hud.show_talent_book(run_upgrades, run_qualities)

func _cycle_vfx_test() -> void:
	if not is_instance_valid(player):
		return
	if not hud.vfx_preview_enabled:
		hud.show_toast("请在设置中开启特效预览", Color("#8fe8ff"))
		return
	vfx_test_step = (vfx_test_step + 1) % 6
	var pos := player.global_position + Vector2(190, -25)
	var label_text := ""
	match vfx_test_step:
		0:
			spawn_lightning_strike(pos, 0.0, null)
			label_text = "定点落雷"
		1:
			cast_rune_spell(player.global_position, (pos - player.global_position).normalized(), false, 1.0)
			label_text = "红色菱形火焰"
		2:
			spawn_boss_explosion(pos, 110.0)
			label_text = "火焰聚集爆炸"
		3:
			spawn_boss_poison_cloud(pos)
			label_text = "毒雾"
		4:
			var pillar := LightPillarScript.new()
			pillar.setup(self, pos, 0.0)
			pillar.warning_time = 1.4
			effects.add_child(pillar)
			label_text = "聚火落柱"
		5:
			spawn_lightning_strike(player.global_position + Vector2(260, -40), 0.0, null)
			spawn_boss_explosion(player.global_position + Vector2(-240, 40), 110.0)
			spawn_boss_poison_cloud(player.global_position + Vector2(260, 80))
			cast_rune_spell(player.global_position, Vector2.RIGHT, false, 1.0)
			label_text = "全部特效"
	hud.show_toast("特效测试：" + label_text, Color("#8fe8ff"))

func spawn_lightning_strike(pos: Vector2, damage: float, target: EmberEnemy) -> void:
	var bolt := LightningStrike.new()
	bolt.setup(pos)
	effects.add_child(bolt)
	spawn_burst(pos, Color("#bfe8ff"), 22)
	shake_camera(3.0)
	if is_instance_valid(target) and target.hp > 0.0:
		target.take_damage(damage, false, true)

func spawn_rune_thunder_barrage(center: Vector2, damage: float) -> void:
	if not is_instance_valid(player):
		return
	var barrage := RuneThunderBarrage.new()
	barrage.setup(self, center, damage * player.lightning_damage_mult)
	effects.add_child(barrage)

func spawn_rune_thunder_strike(pos: Vector2, damage: float, radius := 120.0) -> void:
	spawn_lightning_strike(pos, 0.0, null)
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.hp <= 0.0:
			continue
		if enemy.global_position.distance_to(pos) <= radius:
			enemy.take_damage(damage, false, false)
	spawn_burst(pos, Color("#bfe8ff"), 10)
func hit_flash(pos:Vector2,color:Color)->void:
	var burst:=BurstEffect.new();burst.setup(pos,color,10);effects.add_child(burst)
func spawn_damage_number(pos:Vector2,amount:float,strong:bool)->void:
	if not _sound_visible(pos, 100.0):
		return
	active_damage_labels = active_damage_labels.filter(func(label): return is_instance_valid(label) and not label.is_queued_for_deletion())
	if active_damage_labels.size() >= 30:
		return
	var l:=Label.new()
	active_damage_labels.append(l)
	l.text=str(int(amount))
	l.position=pos+Vector2(28.0+rng.randf_range(-6,6),-48.0+rng.randf_range(-4,4))
	l.add_theme_font_size_override("font_size",34 if strong else 22)
	l.add_theme_color_override("font_color",Color("#ffd478") if strong else Color("#eaf5f1"))
	l.add_theme_color_override("font_outline_color",Color("#1b0f08"))
	l.add_theme_constant_override("outline_size",5)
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

func spawn_player_damage_number(pos: Vector2, amount: float) -> void:
	if amount < 1.0 or not _sound_visible(pos, 100.0):
		return
	active_damage_labels = active_damage_labels.filter(func(label): return is_instance_valid(label) and not label.is_queued_for_deletion())
	if active_damage_labels.size() >= 30:
		return
	var l := Label.new()
	active_damage_labels.append(l)
	l.text = "-%d" % int(round(amount))
	l.position = pos + Vector2(-10.0 + rng.randf_range(-5, 5), rng.randf_range(-5, 3))
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", Color("#ff5a4a"))
	l.add_theme_color_override("font_outline_color", Color("#240505"))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_shadow_color", Color("#1b0f08"))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.pivot_offset = Vector2(24, 16)
	l.scale = Vector2(1.2, 1.2)
	l.z_index = 31
	effects.add_child(l)
	var pop := create_tween()
	pop.tween_property(l, "scale", Vector2(0.6, 0.6), 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	pop.tween_property(l, "scale", Vector2(1.8, 1.8), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(l, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var float_tw := create_tween()
	float_tw.set_parallel()
	float_tw.tween_property(l, "position:y", l.position.y - 42.0, 0.7)
	float_tw.tween_property(l, "modulate:a", 0.0, 0.42).set_delay(0.28)
	float_tw.chain().tween_callback(l.queue_free)

func spawn_gold_text(pos: Vector2, amount: int) -> void:
	if not _sound_visible(pos, 100.0):
		return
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
	var existing := _nearest_material_pickup(pos, kind)
	if is_instance_valid(existing) and (existing.global_position.distance_to(pos) < 220.0 or pickups.get_child_count() >= 140):
		existing.add_amount(amount)
		return
	if pickups.get_child_count() >= 160:
		collect_loot(kind, amount)
		return
	var loot := MaterialPickupScript.new()
	loot.setup(self, kind, amount, LOOT_ICONS.get(kind, LOOT_ICONS["金币"]), LOOT_COLORS.get(kind, Color.WHITE))
	loot.global_position = _clamp_dungeon_item(pos + Vector2(rng.randf_range(-26, 26), rng.randf_range(-22, 22)), 24.0)
	pickups.add_child(loot)

func _nearest_material_pickup(pos: Vector2, kind: String) -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for node in pickups.get_children():
		if not is_instance_valid(node) or not node.has_method("add_amount"):
			continue
		if str(node.get("kind")) != kind:
			continue
		var node_pos: Vector2 = node.global_position
		var distance := node_pos.distance_squared_to(pos)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best
func collect_loot(kind: String, amount: int) -> void:
	if kind == "金币":
		add_run_gold(amount)
	else:
		add_run_material(kind, amount)
func _spawn_death_explosion(source: EmberEnemy) -> void:
	if not is_instance_valid(source):
		return
	var center := source.global_position
	var blast_radius := 76.0
	var blast_damage := blade_damage * 0.75
	var fire := DeathFireBurst.new()
	fire.setup(center)
	fire.scale = Vector2(1.2, 1.2)
	effects.add_child(fire)
	spawn_burst(center, Color("#ff8a4c"), 10)
	shake_camera(0.8)
	for enemy_node in enemies.get_children():
		if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy or enemy_node == source:
			continue
		var enemy := enemy_node as EmberEnemy
		if enemy.hp <= 0.0 or enemy.global_position.distance_to(center) > blast_radius:
			continue
		enemy.set_meta("no_death_explosion", true)
		enemy.take_damage(blast_damage, false)
		if is_instance_valid(enemy) and enemy.hp > 0.0:
			enemy.set_meta("no_death_explosion", false)

func _on_enemy_defeated(enemy:EmberEnemy,value:int)->void:
	kills+=1
	player.register_kill()
	var can_explode := not bool(enemy.get_meta("no_death_explosion", false))
	if can_explode and is_instance_valid(player) and player.death_explosion and not enemy.boss:
		_spawn_death_explosion(enemy)
	if competitive_mode and enemy.kind == "rival":
		if rng.randf() < 0.55:
			var talent_drop := ""
			if not enemy.rival_talents.is_empty():
				talent_drop = str(enemy.rival_talents[rng.randi_range(0, enemy.rival_talents.size() - 1)])
			_spawn_talent_orb(enemy.global_position, talent_drop, _roll_quality())
		call_deferred("_check_competitive_win")
	if is_instance_valid(player) and player.weapon_fire:
		spawn_burst(enemy.global_position, Color("#ff7048"), 24)
		spawn_burst(enemy.global_position + Vector2(0, -12), Color("#ffd478"), 10)
	if is_instance_valid(player) and player.weapon_poison:
		spawn_burst(enemy.global_position, Color("#5fe06a"), 28)
		spawn_burst(enemy.global_position + Vector2(0, -10), Color("#b8ff9a"), 12)
	if dungeon_mode:
		_handle_dungeon_kill(enemy)
		return
	if enemy.boss:
		loot_magnet_timer = 6.0
		bosses_killed += 1
		scaling *= 1.4
		player.heal(25.0)
		hud.hide_boss()
		hud.set_boss_stage(bosses_killed)
		hud.show_toast("第 %d 位 BOSS 被击破 · 敌人强度 ×%d" % [bosses_killed, int(scaling)], Color("#ffd478"))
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
	var drop_chance := 0.08 + sword_drop_bonus
	if enemy.elite:
		drop_chance = 0.36 + sword_drop_bonus
	if competitive_mode:
		drop_chance = 0.60
	if enemy.kind == "rival":
		rival_deaths += 1
		if rival_deaths % 3 == 0:
			wave_bonus += 1
			for rival_node in enemies.get_children():
				if is_instance_valid(rival_node) and rival_node is EmberEnemy and rival_node.kind == "rival":
					rival_node.grant_rival_talent()
			hud.show_toast("3 名剑士陨落 · 其余剑士习得天赋", Color("#ff9a8a"))
		for i in maxi(1, enemy.rival_blade_count):
			var sword_offset := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(24.0, 92.0)
			spawn_weapon_pickup_at(enemy.global_position + sword_offset, 0.06 * i)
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
func _handle_dungeon_kill(enemy: EmberEnemy) -> void:
	var is_final := is_instance_valid(dungeon_final_boss) and enemy == dungeon_final_boss
	if enemy.boss:
		loot_magnet_timer = 6.0
		bosses_killed += 1
		hud.set_boss_stage(bosses_killed)
		hud.hide_boss()
		shake_camera(6.0)
		spawn_burst(enemy.global_position, Color("#ffd478"), 44)
		spawn_loot_drop(enemy.global_position, "金币", int((12 if is_final else 7) * gold_gain_mult))
		_boss_loot_burst(enemy.global_position, is_final)
		if is_final:
			dungeon_final_boss = null
			_complete_dungeon_level(enemy.global_position)
		else:
			player.heal(15.0)
			hud.show_toast("小 BOSS 被击破", Color("#ffd478"))
		if competitive_mode and rng.randf() < 0.35:
			_spawn_talent_orb(enemy.global_position + Vector2(0, -18))
		return
	spawn_loot_drop(enemy.global_position, "金币", int(float(2 + (4 if enemy.elite else 0)) * gold_gain_mult))
	if competitive_mode and enemy.kind != "rival":
		spawn_weapon_pickup_at(enemy.global_position)
		if rng.randf() < (0.18 if enemy.elite else 0.05):
			_spawn_talent_orb(enemy.global_position + Vector2(0, -14))
	if enemy.elite:
		spawn_loot_drop(enemy.global_position, random_material_kind(), 1)
	elif rng.randf() < 0.26:
		spawn_loot_drop(enemy.global_position, random_material_kind(), 1)
	if rng.randf() < iron_drop_bonus:
		spawn_loot_drop(enemy.global_position, "玄铁", 1)
	if rng.randf() < demon_drop_bonus:
		spawn_loot_drop(enemy.global_position, "妖丹", 1)
	if rng.randf() < 0.12 + spirit_stone_bonus:
		spawn_loot_drop(enemy.global_position, "灵石", 1)
	if not competitive_mode and (rng.randf() < 0.06 + sword_drop_bonus or (enemy.elite and rng.randf() < 0.32)):
		spawn_weapon_pickup_at(enemy.global_position)
	shake_camera(2.2)
	if competitive_mode and enemy.kind != "rival" and not enemy.get_meta("zone_death", false):
		var respawn_kind := enemy.kind
		get_tree().create_timer(10.0).timeout.connect(_respawn_competitive_enemy.bind(respawn_kind))
func _respawn_competitive_enemy(kind: String) -> void:
	if not competitive_mode or ended or not is_instance_valid(player):
		return
	spawn_enemy(kind, false, false, _random_competitive_point())
func available_upgrades() -> Array[String]:
	var pool: Array[String] = ["vitality","spin","leech"]
	if player.dash_cd_reduction < 0.8:
		pool.append("dash_heart")
	if player.hunter_crit_bonus < 0.4:
		pool.append("hunter")
	if not player.dash_trail_enabled:
		pool.append("swift")
	if player.dash_distance_stacks < 5:
		pool.append("dash_distance")
	pool.append("dash_spin")
	if player.orbit_range_stacks < 5:
		pool.append("orbit_range")
	if player.scabbard_auto_interval <= 0.0 or player.scabbard_auto_interval > 3.0:
		pool.append("scabbard_refill")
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
	if player.weapon_id == "thunder" and player.sword_spirit_unlocked and not player.spirit_thunder_talent:
		pool.append("spirit_thunder")
	if player.weapon_id == "thunder" and player.spirit_bounces < 6:
		pool.append("thunder_bounce")
	if player.weapon_id == "thunder" or player.thunder_talent:
		pool.append("thunder_power")
	if player.thunder_talent and player.weapon_poison and not player.poison_thunder_talent:
		pool.append("poison_thunder")
	if not player.rune_poison_mode:
		pool.append("poison_gas")
	if not player.rune_pierce:
		pool.append("rune_pierce")
	if not player.rune_shock:
		pool.append("rune_shock")
	if not player.rune_thunder:
		pool.append("rune_thunder")
	if player.crit_chance < 0.6:
		pool.append("blade_crit")
	pool.append_array(["spirit_rate","spirit_power"])
	if player.spirit_cd_reduction < 0.799:
		pool.append("spirit_haste")
	if player.spirit_double_stacks < 5:
		pool.append("spirit_double")
	pool.append("spirit_more")
	if player.spirit_bounces < 6:
		pool.append("spirit_bounce")
	pool.append_array(["death_explosion", "chain_lightning", "lightning_amp"])
	var fresh: Array[String] = []
	for id in pool:
		if not run_upgrades.has(id):
			fresh.append(id)
	return fresh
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
		"spirit_more":
			return 1.4
		"spirit_bounce":
			return 1.2
		"thunder_bounce":
			return 1.0
		"thunder_power":
			return 0.9
		"death_explosion":
			return 1.2
		"chain_lightning":
			return 1.1
		"lightning_amp":
			return 1.0
		"poison_thunder":
			return 1.2
		"poison_gas":
			return 1.0
		"orbit_radius":
			return 1.1
		"dash_spin":
			return 1.0
		"spirit_power":
			return 1.8
		"spirit_haste":
			return 1.4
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
func _show_talent_choices(heading := "") -> bool:
	var pool := available_upgrades()
	var unique_pool: Array[String] = []
	for id in pool:
		if not unique_pool.has(id):
			unique_pool.append(id)
	pool = unique_pool
	var choices: Array[String] = []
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
	if choices.is_empty():
		return false
	var entries: Array = []
	for id in choices:
		entries.append({"id": id, "power": _roll_quality()})
	hud.show_upgrades(entries, heading)
	return true
func _roll_quality() -> int:
	var blue_bonus := 0.0
	var purple_bonus := 0.0
	var gold_bonus := 0.0
	if is_instance_valid(state):
		blue_bonus = 0.03 * float(state.talent_level("xp_gain"))
		purple_bonus = 0.03 * float(state.talent_level("sword_drop"))
		gold_bonus = 0.03 * float(state.talent_level("orbit_gift"))
	var gold_chance := 0.01 + gold_bonus
	var purple_chance := 0.03 + purple_bonus
	var blue_chance := 0.10 + blue_bonus
	var roll := rng.randf()
	if roll < gold_chance:
		return 4
	if roll < gold_chance + purple_chance:
		return 3
	if roll < gold_chance + purple_chance + blue_chance:
		return 2
	return 1
func show_level_up() -> void:
	_show_talent_choices("")
func _on_upgrade(id: String, power := 1) -> void:
	player.apply_upgrade(id, power)
	run_upgrades.append(id)
	run_qualities.append(power)
	spawn_burst(player.global_position, Color("#f0bd63"), 20)
	update_hud()
	if pending_talent_advance:
		pending_talent_advance = false
		_advance_to_next_level()
func _update_dungeon(_delta: float) -> void:
	if ended:
		return
	if is_instance_valid(dungeon_mask):
		var target_pos := player.global_position
		if dungeon_mask.is_blocked_at(target_pos, 0.0):
			var try_x := Vector2(target_pos.x, dungeon_last_safe.y)
			var try_y := Vector2(dungeon_last_safe.x, target_pos.y)
			if not dungeon_mask.is_blocked_at(try_x, 0.0):
				player.global_position = try_x
				dungeon_last_safe = try_x
			elif not dungeon_mask.is_blocked_at(try_y, 0.0):
				player.global_position = try_y
				dungeon_last_safe = try_y
			else:
				player.global_position = dungeon_last_safe
		else:
			dungeon_last_safe = target_pos
	if not dungeon_cleared and dungeon_mini_index < dungeon_mini_points.size():
		var next_point: Vector2 = dungeon_mini_points[dungeon_mini_index]
		if player.global_position.distance_to(next_point) < 760.0:
			spawn_dungeon_miniboss(dungeon_mini_index)
			dungeon_mini_index += 1
	if not dungeon_cleared and not is_instance_valid(dungeon_final_boss) and player.global_position.distance_to(dungeon_final_point) < 900.0:
		dungeon_final_boss = spawn_dungeon_boss_at(dungeon_final_point, run_tier + (2 if dungeon_is_big else 1), 2.2 if dungeon_is_big else 1.0)
		if run_level == 6 and dungeon_is_big and is_instance_valid(dungeon_final_boss):
			dungeon_final_boss.rival_blade_count = mini(120, dungeon_final_boss.rival_blade_count + 24)
			dungeon_final_boss.rival_rings = maxi(2, dungeon_final_boss.rival_rings)
			dungeon_final_boss.max_hp *= 1.30
			dungeon_final_boss.hp = dungeon_final_boss.max_hp
			dungeon_final_boss.damage *= 1.15
			dungeon_final_boss.enable_sixth_skill()
		hud.show_toast("大 BOSS 现身 · 击破后进入下一关" if dungeon_is_big else "守关 BOSS 现身 · 击破后进入下一关", Color("#ff9a62"))
func spawn_dungeon_miniboss(index: int) -> void:
	var pos: Vector2 = dungeon_mini_points[index]
	spawn_dungeon_boss_at(pos, run_tier + 1, 0.85)
	hud.show_toast("大 BOSS 出现", Color("#ff9a62"))
func spawn_dungeon_boss_at(pos: Vector2, tier: int, hp_mult: float) -> EmberEnemy:
	var boss := spawn_ring_boss(tier, true)
	if not is_instance_valid(boss):
		return null
	_nerf_stage1_guardian(boss, true)
	boss.global_position = pos
	boss.max_hp *= hp_mult
	boss.hp = boss.max_hp
	boss.damage *= 1.0 + float(tier - 1) * 0.10
	return boss
func _complete_dungeon_level(portal_center: Vector2) -> void:
	if dungeon_cleared or ended:
		return
	dungeon_cleared = true
	player.heal(player.max_hp * 0.15)
	portal_pos = _clamp_dungeon_item(portal_center, 70.0)
	portal_timer = 3.0
	hud.show_toast("BOSS 被击破 · 传送门 3 秒后开启", Color("#ffe3a2"))
	shake_camera(8.0)
	spawn_burst(portal_pos, Color("#ffd478"), 60)
func _spawn_dungeon_portal() -> void:
	if portal_ready or not dungeon_cleared or ended:
		return
	portal_pos = _clamp_dungeon_item(portal_pos, 70.0)
	portal_node = PortalScript.new()
	portal_node.setup(portal_pos, hud.ui_font)
	effects.add_child(portal_node)
	portal_ready = true
	hud.show_toast("传送门已开启 · 走近后按 E 进入下一关", Color("#8fe8ff"))
	spawn_burst(portal_pos, Color("#8fe8ff"), 30)
func _update_portal(delta: float) -> void:
	if portal_timer > 0.0:
		portal_timer -= delta
		if portal_timer <= 0.0:
			_spawn_dungeon_portal()
	var pressed_now := Input.is_action_pressed("interact")
	var just_pressed := pressed_now and not interact_was_pressed
	interact_was_pressed = pressed_now
	if not portal_ready or portal_used or not is_instance_valid(portal_node):
		return
	var near := player.global_position.distance_to(portal_node.global_position) < 120.0
	hud.set_interact_prompt("按 E 进入下一关" if near else "", portal_node.global_position)
	if near and just_pressed:
		_use_portal()
func _use_portal() -> void:
	if portal_used or not portal_ready or ended:
		return
	portal_used = true
	hud.set_interact_prompt("")
	player.heal(player.max_hp * 0.15)
	pending_talent_advance = true
	if not _show_talent_choices("关卡通过 · 选择一项天赋"):
		pending_talent_advance = false
		_advance_to_next_level()
func _boss_loot_burst(center: Vector2, is_final: bool) -> void:
	var burst_center := _clamp_dungeon_item(center, 24.0)
	var drops := 22 if is_final else 14
	var kinds := ["金币", "金币", "灵石", "妖丹", "玄铁"]
	for i in drops:
		var angle := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(30.0, 320.0 if is_final else 220.0)
		var drop_pos := _clamp_dungeon_item(burst_center + Vector2.RIGHT.rotated(angle) * dist, 24.0)
		spawn_loot_drop(drop_pos, kinds[i % kinds.size()], 1 + rng.randi_range(0, 2))
	var blades := 12 if is_final else 8
	for i in blades:
		var angle := TAU * float(i) / float(blades) + rng.randf_range(-0.2, 0.2)
		var toss := Vector2.RIGHT.rotated(angle) * rng.randf_range(260.0, 560.0)
		spawn_weapon_pickup_at(burst_center + Vector2.RIGHT.rotated(angle) * rng.randf_range(18.0, 60.0), 0.03 * i, toss)
	if is_final:
		for i in 2:
			var angle := rng.randf_range(0.0, TAU)
			var chest_pos := _clamp_dungeon_item(burst_center + Vector2.RIGHT.rotated(angle) * rng.randf_range(180.0, 340.0), 42.0)
			spawn_chest(chest_pos, false)
	spawn_burst(burst_center, Color("#ffd478"), 70 if is_final else 42)
func _advance_to_next_level() -> void:
	if not dungeon_mode:
		return
	var next_state := {
		"level": run_level + 1,
		"upgrades": run_upgrades.duplicate(),
		"qualities": run_qualities.duplicate(),
		"gold": run_gold,
		"materials": run_materials.duplicate(),
		"hp": player.hp,
		"kills": kills,
		"blades": player.orbit_count,
	}
	dungeon_level_cleared.emit(next_state)
func _play_death_burst() -> void:
	if not is_instance_valid(player):
		return
	var death_pos := player.global_position
	player.visible = false
	spawn_burst(death_pos, Color("#9fe8ff"), 48)
	spawn_burst(death_pos, Color("#ffd478"), 28)
	spawn_burst(death_pos, Color("#ffffff"), 16)
	spawn_enemy_death(death_pos, Color("#9fe8ff"), false)
	shake_camera(8.0)
func _on_player_died()->void:
	if not competitive_mode and dungeon_mode and is_instance_valid(player) and player.revive_charges > 0:
		player.revive_charges -= 1
		_play_death_burst()
		await get_tree().create_timer(0.55).timeout
		if not is_instance_valid(player):
			return
		player.visible = true
		player.revive(0.5)
		ended = false
		for enemy_node in enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			enemy_node.rival_combat_target = null
			enemy_node.target = player
		spawn_burst(player.global_position, Color("#ffd478"), 40)
		hud.show_toast("涅槃天赋生效 · 原地复活（剩余 %d 次）" % player.revive_charges, Color("#ffe3a2"))
		update_hud()
		return
	if not competitive_mode and dungeon_mode and is_instance_valid(state) and state.consume_revive_pill():
		_play_death_burst()
		await get_tree().create_timer(0.55).timeout
		if not is_instance_valid(player):
			return
		player.visible = true
		player.revive(0.5)
		ended = false
		for enemy_node in enemies.get_children():
			if not is_instance_valid(enemy_node) or not enemy_node is EmberEnemy:
				continue
			var enemy := enemy_node as EmberEnemy
			if enemy.global_position.distance_to(player.global_position) < 360.0:
				var push := (enemy.global_position - player.global_position)
				if push.length_squared() < 1.0:
					push = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU))
				enemy.apply_knockback(push.normalized() * 360.0)
		spawn_burst(player.global_position, Color("#ffd478"), 40)
		hud.show_toast("还魂丹生效 · 原地复活", Color("#ffe3a2"))
		update_hud()
		return
	if networked and is_instance_valid(net_session):
		net_session.report_eliminated()
	ended=true
	_play_death_burst()
	await get_tree().create_timer(1.15).timeout
	if dungeon_mode and not competitive_mode:
		_bank_run(1.0)
	elif is_instance_valid(state) and not competitive_mode:
		state.save_state()
	hud.show_end(false,elapsed,kills,run_upgrades.size())
func _return_to_city() -> void:
	if dungeon_mode and not competitive_mode:
		_bank_run(1.0)
	return_to_city.emit()
func _bank_run(ratio: float) -> void:
	if run_banked or not is_instance_valid(state):
		return
	run_banked = true
	state.bank_run(run_materials, run_gold, ratio)
	state.save_state()
func restart_game()->void:
	if dungeon_mode:
		restart_dungeon_requested.emit()
	else:
		get_tree().reload_current_scene()
func update_hud()->void:
	if not is_instance_valid(hud) or not is_instance_valid(player):return
	hud.update_status(player.hp,player.max_hp,elapsed,wave,kills)
	hud.set_rune_skill(player.rune_charges, player.rune_max_charges, player.rune_recharge)
	hud.set_blade_strength(player.average_blade_strength(), player.blade_strength_max)
	hud.set_distance(distance_from_origin_meters(), next_boss_ring * boss_ring_meters)
	if dungeon_mode:
		if competitive_mode:
			hud.set_competitive_status(elapsed, count_rivals(), competitive_zone_radius, competitive_zone_damage, spawn_origin, competitive_zone_started, competitive_countdown)
		else:
			hud.set_run_info(run_level, dungeon_is_big, run_upgrades.size())
			hud.set_dungeon_time(elapsed, is_instance_valid(dungeon_final_boss), run_level, dungeon_is_big, run_upgrades.size(), portal_ready)
		hud.set_bag(run_materials, run_gold)
	else:
		hud.hide_bag()
	var shown_boss := false
	for e in enemies.get_children():
		if e is EmberEnemy and e.boss and e.hp > 0.0:
			hud.show_boss(e.hp, e.max_hp)
			hud.set_boss_rage(e.boss_rage / 100.0)
			if dungeon_mode:
				if e == dungeon_final_boss:
					hud.set_boss_name("大 BOSS" if dungeon_is_big else "守关 BOSS")
				else:
					hud.set_boss_name("大 BOSS")
			else:
				hud.set_boss_name("区域领主 Lv.%d" % e.enemy_level)
			shown_boss = true
			break
	if not shown_boss:
		var rival := nearest_rival_for_bar()
		if is_instance_valid(rival):
			hud.show_boss(rival.hp, rival.max_hp)
			hud.set_boss_rage(0.0)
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
class RuneThunderBarrage extends Node2D:
	var game
	var center := Vector2.ZERO
	var damage := 0.0
	var left := 5
	var timer := 0.0
	func setup(owner_game, origin: Vector2, amount: float) -> void:
		game = owner_game
		center = origin
		damage = amount
	func _process(delta: float) -> void:
		timer -= delta
		if timer > 0.0:
			return
		if left <= 0 or not is_instance_valid(game):
			queue_free()
			return
		var offset := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(0.0, 115.0)
		game.spawn_rune_thunder_strike(center + offset, damage, 125.0)
		left -= 1
		if left <= 0:
			queue_free()
		else:
			timer = 0.15

class LightningStrike extends Node2D:
	var life := 0.30
	var total := 0.30
	var points: Array[Vector2] = []
	var branches: Array[PackedVector2Array] = []
	func setup(pos: Vector2) -> void:
		global_position = pos
		z_index = 36
		var steps := 7
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var x := randf_range(-26.0, 26.0) if i != steps else 0.0
			points.append(Vector2(x, lerpf(-400.0, 0.0, t)))
		var branch := PackedVector2Array()
		var cursor := points[4]
		branch.append(cursor)
		var side := 1.0 if randf() < 0.5 else -1.0
		for i in 3:
			cursor += Vector2(side * randf_range(8.0, 18.0), randf_range(14.0, 24.0))
			branch.append(cursor)
		branches.append(branch)
	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()
	func _draw() -> void:
		var fade := clampf(life / total, 0.0, 1.0)
		# Narrow blue halo behind the bolt.
		draw_polyline(points, Color(0.08, 0.30, 1.0, 0.20 * fade), 9.0)
		draw_polyline(points, Color(0.32, 0.70, 1.0, 0.62 * fade), 4.5)
		draw_polyline(points, Color(0.88, 0.97, 1.0, 0.86 * fade), 2.0)
		draw_polyline(points, Color(1.0, 1.0, 1.0, 0.98 * fade), 1.1)
		for branch in branches:
			draw_polyline(branch, Color(0.12, 0.38, 1.0, 0.18 * fade), 4.5)
			draw_polyline(branch, Color(0.68, 0.90, 1.0, 0.52 * fade), 2.0)
			draw_polyline(branch, Color(0.96, 1.0, 1.0, 0.82 * fade), 0.9)
		draw_circle(Vector2.ZERO, 36.0 * fade, Color(0.10, 0.34, 1.0, 0.12 * fade))
		draw_arc(Vector2.ZERO, 46.0 * (1.0 - fade) + 16.0, 0, TAU, 32, Color(0.65, 0.88, 1.0, 0.55 * fade), 3.0)
		draw_arc(Vector2.ZERO, 30.0, 0, TAU, 24, Color(1.0, 1.0, 1.0, 0.35 * fade), 1.5)

class ChainLightningBolt extends Node2D:
	var life := 0.30
	var total := 0.30
	var points: Array[Vector2] = []
	func setup(world_points: Array[Vector2]) -> void:
		if world_points.is_empty():
			return
		global_position = world_points[0]
		points.clear()
		for point in world_points:
			points.append(point - global_position)
		z_index = 12
	func _ready() -> void:
		queue_redraw()
	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()
	func _draw() -> void:
		if points.size() < 2:
			return
		var fade := clampf(life / total, 0.0, 1.0)
		var jagged := PackedVector2Array()
		for i in range(points.size() - 1):
			var a := points[i]
			var b := points[i + 1]
			jagged.append(a)
			var mid := a.lerp(b, 0.5)
			var normal := (b - a).normalized().orthogonal()
			jagged.append(mid + normal * randf_range(-10.0, 10.0))
		jagged.append(points[points.size() - 1])
		draw_polyline(jagged, Color(0.10, 0.28, 1.0, 0.20 * fade), 9.0, true)
		draw_polyline(jagged, Color(0.36, 0.72, 1.0, 0.72 * fade), 4.0, true)
		draw_polyline(jagged, Color(0.92, 0.98, 1.0, 0.95 * fade), 1.6, true)
		for point in points:
			draw_circle(point, 5.0 * fade, Color(0.55, 0.84, 1.0, 0.35 * fade))

class DeathFireBurst extends Node2D:
	var life := 0.38
	var total := 0.38
	var puffs: Array = []
	var sparks: Array = []
	func setup(world_pos: Vector2) -> void:
		global_position = world_pos
		z_index = 10
		for i in 5:
			var angle := TAU * float(i) / 5.0 + randf_range(-0.35, 0.35)
			puffs.append({
				"p": Vector2.RIGHT.rotated(angle) * randf_range(2.0, 10.0),
				"v": Vector2.RIGHT.rotated(angle) * randf_range(20.0, 48.0),
				"r": randf_range(10.0, 17.0),
			})
		for i in 11:
			var angle := randf_range(0.0, TAU)
			sparks.append({
				"p": Vector2.ZERO,
				"v": Vector2.RIGHT.rotated(angle) * randf_range(70.0, 150.0),
				"life": randf_range(0.18, 0.34),
			})
	func _process(delta: float) -> void:
		life -= delta
		for puff in puffs:
			puff["p"] += puff["v"] * delta
			puff["v"] *= 0.88
			puff["r"] += 13.0 * delta
		for spark in sparks:
			spark["p"] += spark["v"] * delta
			spark["v"] *= 0.82
			spark["life"] -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()
	func _draw() -> void:
		var fade := clampf(life / total, 0.0, 1.0)
		var flash := clampf((total - life) / 0.10, 0.0, 1.0)
		if flash < 1.0:
			draw_circle(Vector2.ZERO, 26.0 * (1.0 - flash), Color(1.0, 0.96, 0.66, 0.55 * (1.0 - flash)))
		for puff in puffs:
			var p: Vector2 = puff["p"]
			var r: float = puff["r"]
			draw_circle(p, r, Color(0.92, 0.22, 0.02, 0.42 * fade))
			draw_circle(p + Vector2(0, -2), r * 0.68, Color(1.0, 0.48, 0.05, 0.68 * fade))
			draw_circle(p + Vector2(-2, -3), r * 0.34, Color(1.0, 0.84, 0.30, 0.82 * fade))
		for spark in sparks:
			if spark["life"] <= 0.0:
				continue
			var p: Vector2 = spark["p"]
			var alpha: float = clampf(spark["life"] / 0.20, 0.0, 1.0)
			draw_line(p, p - spark["v"] * 0.035, Color(1.0, 0.55, 0.12, 0.55 * alpha), 2.0)
			draw_circle(p, 2.2, Color(1.0, 0.88, 0.45, 0.75 * alpha))

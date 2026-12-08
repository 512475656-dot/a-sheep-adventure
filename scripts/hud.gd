extends CanvasLayer
class_name GameHUD

signal upgrade_selected(id: String, power: int)
signal restart_requested
signal menu_requested
signal next_requested
signal city_requested

const WOOD_THEME = preload("res://addons/pixel_ui/themes/wood.tres")
const BAR_RED = preload("res://addons/pixel_ui/bars/bar_red.png")
const BAR_GREEN = preload("res://addons/pixel_ui/bars/bar_green.png")
const BAR_BLUE = preload("res://addons/pixel_ui/bars/bar_blue.png")
const BAR_GOLD = preload("res://addons/pixel_ui/bars/bar_gold.png")
const ICON_IRON = preload("res://addons/pixel_ui/icons/sword.png")
const ICON_GEM = preload("res://addons/pixel_ui/icons/gem.png")
const ICON_POTION = preload("res://addons/pixel_ui/icons/potion.png")
const ICON_COIN = preload("res://addons/pixel_ui/icons/coin.png")
const ICON_HEART = preload("res://addons/pixel_ui/icons/heart.png")
const ICON_STAR = preload("res://addons/pixel_ui/icons/star.png")
const ICON_SHIELD = preload("res://addons/pixel_ui/icons/shield.png")
const ICON_PLAY = preload("res://addons/pixel_ui/icons/play.png")
const QUALITY_NAMES := {1: "白", 2: "蓝", 3: "紫", 4: "金"}
const QUALITY_COLORS := {1: Color("#e6e6e6"), 2: Color("#7fc8ff"), 3: Color("#c08bff"), 4: Color("#ffcf5a")}
const SCALED_TALENTS := ["rapid", "power", "blade_power", "blade_crit", "blade_strength", "vitality", "range_up", "magnet_range", "spin", "leech", "spirit_power"]
const PROGRESS_BG = preload("res://addons/pixel_ui/themes/wood/progress_bg.png")

var hp_bar: ProgressBar
var xp_bar: ProgressBar
var ability_bar: ProgressBar
var time_label: Label
var wave_label: Label
var kill_label: Label
var boss_stage_label: Label
var distance_label: Label
var weapon_label: Label
var orbit_weapon_name := "雷鸣剑"
var orbit_weapon_tint := Color("#7fc8ff")
var skin_buttons: Dictionary = {}
var skin_panel: Control
var blade_label: Label
var strength_label: Label
var spirit_label: Label
var hp_text_label: Label
var xp_text_label: Label
var player_level_label: Label
var boss_bar: ProgressBar
var boss_name_label: Label
var dungeon_label: Label
var interact_label: Label
var dungeon_map: Control
var dungeon_mode := false
var map_frame: Panel
var bag_root: Control
var bag_slots: Array[Label] = []
var bag_gold_label: Label
var upgrade_panel: ColorRect
var upgrade_queue: Array = []
var end_panel: ColorRect
var pause_panel: Control
var world_map: Control
var minimap: Control
var ui_font: SystemFont
var player: EmberPlayer
var world: ArenaWorld

var upgrade_data := {
	"rapid":{"name":"疾速机芯","desc":"射速 +24%","icon":"»"},
	"power":{"name":"余烬弹芯","desc":"伤害 +28%","icon":"◆"},
	"multishot":{"name":"连射棱镜","desc":"普攻射速 +1 段，弹幕更密集","icon":"≡"},
	"multi_fan":{"name":"疾风箭幕","desc":"普攻射速 +2 段，单发伤害 -10%","icon":"≋"},
	"multi_storm":{"name":"暴雨箭幕","desc":"普攻射速 +3 段，单发伤害 -18%","icon":"⁂"},
	"multi_precise":{"name":"精准速射","desc":"普攻射速 +1 段，单发伤害 +10%","icon":"⋮"},
	"pierce":{"name":"裂隙针","desc":"投射物穿透 +1","icon":"→"},
	"burn":{"name":"灼烧契约","desc":"命中附加 3 秒灼烧","icon":"▲"},
	"vitality":{"name":"心炉外壳","desc":"最大生命 +25，并恢复 25","icon":"+"},
	"agility":{"name":"闪避之心","desc":"闪避冷却 -12%","icon":"◇"},
	"range_up":{"name":"千里锋芒","desc":"普攻射程与近战范围 +20%","icon":"↗"},
	"blade_size":{"name":"巨剑术","desc":"环绕剑体积与判定 +25%，飞剑 +5%；最多 5 层，最高 3.05 倍","icon":"↑"},
	"magnet_range":{"name":"引力扩容","desc":"飞剑自动吸附范围 +1 米","icon":"◎"},
	"kill_damage":{"name":"嗜战锋芒","desc":"每击杀 1 个敌人，伤害 +0.1%（永久叠加）","icon":"▲"},
	"kill_spin":{"name":"旋风永动","desc":"每击杀 1 个敌人，环绕剑转速 +0.1%（永久叠加）","icon":"↻"},
	"kill_speed":{"name":"猎风疾行","desc":"每击杀 1 个敌人，移动速度 +0.1%（永久叠加）","icon":"➤"},
	"flame_talent":{"name":"火焰附魔","desc":"环绕剑命中附加 3 秒灼烧；内圈显示火焰","icon":"▲"},
	"wind_talent":{"name":"风压剑","desc":"环绕剑命中击退怪物；内圈显示旋风","icon":"↻"},
	"thunder_talent":{"name":"雷电附魔","desc":"环绕剑命中 22% 概率落雷；内圈显示闪电","icon":"ϟ"},
	"crit_thunder":{"name":"暴击引雷","desc":"环绕剑暴击时必定触发一次落雷","icon":"ϟ"},
	"spirit_thunder":{"name":"追击引雷","desc":"剑灵飞剑命中时触发落雷","icon":"ϟ"},
	"dash_thunder":{"name":"闪避引雷","desc":"闪避时对最近的一个敌人落雷","icon":"ϟ"},
	"dash_charge":{"name":"连续闪避","desc":"每层 +1 次无 CD 连续闪避；最多 5 层","icon":"»"},
	"dash_light":{"name":"轻盈步伐","desc":"闪避冷却减半，可叠加，最低 25%","icon":"➤"},
	"dash_distance":{"name":"疾影距离","desc":"闪避距离每层 +10%，最多 5 层","icon":"→"},
	"swift":{"name":"闪避之靴","desc":"闪避期间无敌，并留下残影","icon":"»"},
	"spin":{"name":"疾旋核心","desc":"环绕剑旋转速度 +25%","icon":"↻"},
	"leech":{"name":"回声虹吸","desc":"获得 2.5% 生命汲取","icon":"◉"},
	"orbit": {"name":"护体圆盘","desc":"增加一个环绕伤害圆盘","icon":"○"},
	"orbit_double":{"name":"剑轮翻倍","desc":"环绕剑数量翻倍，受当前圈数容量限制","icon":"◎"},
	"spirit_double":{"name":"剑灵倍增","desc":"自动飞剑数量翻倍；最多 5 层，最高 32 把","icon":"✦"},
	"outer_ring":{"name":"外环共鸣","desc":"解锁第二圈飞剑；最多 2 圈","icon":"◎"},
	"orbit_range":{"name":"环域扩张","desc":"轨道范围 +5%，同时每圈容量 +5%；最多 5 层","icon":"◌"},
	"spirit_rate":{"name":"剑灵疾风","desc":"飞剑频率 +25%","icon":"≫"},
	"spirit_power":{"name":"剑灵锋锐","desc":"飞剑伤害 +30%","icon":"✧"},
	"impact":{"name":"震荡冲击","desc":"击退约一个小怪身位；BOSS 击退大幅减弱","icon":"➤"},
	"blade_power":{"name":"刃锋淬火","desc":"环绕剑伤害 +25%","icon":"†"},
	"blade_crit":{"name":"致命锋刃","desc":"环绕剑暴击率 +10%（暴击 1.8 倍）","icon":"✶"},
	"blade_strength":{"name":"精钢剑胚","desc":"飞剑强度上限 +35%，并回满所有飞剑","icon":"◆"},
	"hunter":{"name":"猎人","desc":"追踪飞剑命中标记目标；环绕剑命中标记目标暴击率 +10%","icon":"✶"},
	"dash_heart":{"name":"闪避之心","desc":"闪避冷却 -20%，最多 -80%","icon":"◇"}
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "Microsoft JhengHei", "Noto Sans CJK SC"])
	build_ui()

func build_skin_selector() -> void:
	var panel := ColorRect.new()
	skin_panel = panel
	panel.color = Color(0.02, 0.04, 0.05, 0.72)
	panel.position = Vector2(22, 300)
	panel.size = Vector2(118, 196)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var heading := label("剑刃外观", 13, Color("#ffd478"))
	heading.position = Vector2(12, 6)
	panel.add_child(heading)
	var skins := [
		{"id": "default", "text": "默认"},
		{"id": "flame", "text": "灼焰"},
		{"id": "wind", "text": "风卷"},
		{"id": "thunder", "text": "雷鸣"},
	]
	for i in skins.size():
		var data: Dictionary = skins[i]
		var button := Button.new()
		button.text = str(data["text"])
		button.theme = WOOD_THEME
		button.position = Vector2(10, 28 + i * 40)
		button.size = Vector2(98, 32)
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(_select_skin.bind(str(data["id"])))
		panel.add_child(button)
		skin_buttons[str(data["id"])] = button
	_highlight_skin("thunder")

func _select_skin(id: String) -> void:
	if is_instance_valid(player):
		player.set_orbit_weapon(id)
	_highlight_skin(id)

func _highlight_skin(id: String) -> void:
	for key in skin_buttons.keys():
		var button: Button = skin_buttons[key]
		if is_instance_valid(button):
			button.modulate = Color(1.0, 0.95, 0.65) if key == id else Color(0.78, 0.84, 0.82)

func label(text: String, size := 12, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.92))
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	if ui_font:
		l.add_theme_font_override("font", ui_font)
	return l

func tex_bar(texture: Texture2D, tint := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = texture
	s.texture_margin_left = 2.0
	s.texture_margin_top = 2.0
	s.texture_margin_right = 2.0
	s.texture_margin_bottom = 2.0
	s.modulate_color = tint
	return s

func build_ui() -> void:
	var panel := Panel.new()
	panel.position = Vector2(560, 806)
	panel.size = Vector2(480, 76)
	panel.theme = WOOD_THEME
	add_child(panel)
	var inner := ColorRect.new()
	inner.position = Vector2(8, 8)
	inner.size = Vector2(464, 60)
	inner.color = Color(0.03, 0.06, 0.07, 0.9)
	panel.add_child(inner)
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(16, 10)
	hp_bar.size = Vector2(430, 16)
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	hp_bar.add_theme_stylebox_override("fill", tex_bar(BAR_RED))
	panel.add_child(hp_bar)
	hp_text_label = label("生命 100/100", 12, Color("#fff1e8"))
	hp_text_label.position = Vector2(16, 9)
	hp_text_label.size = Vector2(430, 18)
	hp_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hp_text_label)
	xp_bar = ProgressBar.new()
	xp_bar.position = Vector2(16, 40)
	xp_bar.size = Vector2(430, 5)
	xp_bar.max_value = 30
	xp_bar.value = 0
	xp_bar.show_percentage = false
	xp_bar.visible = false
	xp_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	xp_bar.add_theme_stylebox_override("fill", tex_bar(BAR_GREEN))
	panel.add_child(xp_bar)
	player_level_label = label("第 1 关", 11, Color("#ffd478"))
	player_level_label.position = Vector2(16, 49)
	panel.add_child(player_level_label)
	xp_text_label = label("天赋 ×0", 11, Color("#bfe8a8"))
	xp_text_label.position = Vector2(110, 48)
	panel.add_child(xp_text_label)
	weapon_label = label("余烬短剑", 14, Color("#ffd788"))
	weapon_label.position = Vector2(246, 8)
	weapon_label.visible = false
	panel.add_child(weapon_label)
	blade_label = label("剑 ×2 · 1环", 12, Color("#ffd478"))
	blade_label.position = Vector2(246, 30)
	blade_label.visible = false
	panel.add_child(blade_label)
	strength_label = label("强度30/30", 12, Color("#ffb070"))
	strength_label.position = Vector2(246, 48)
	strength_label.visible = false
	panel.add_child(strength_label)
	spirit_label = label("", 10, Color("#9fe8ff"))
	spirit_label.position = Vector2(246, 66)
	spirit_label.visible = false
	panel.add_child(spirit_label)
	time_label = label("00:00", 18, Color("#ffffff"))
	time_label.position = Vector2(500, 8)
	time_label.visible = false
	panel.add_child(time_label)
	wave_label = label("波次 1", 13, Color("#8fe8d8"))
	wave_label.position = Vector2(500, 40)
	wave_label.visible = false
	panel.add_child(wave_label)
	kill_label = label("击破 0", 12, Color("#c9d6d4"))
	kill_label.position = Vector2(466, 30)
	kill_label.visible = false
	panel.add_child(kill_label)
	distance_label = label("0m · 领主50m", 11, Color("#a9e4ff"))
	distance_label.position = Vector2(404, 48)
	distance_label.visible = false
	panel.add_child(distance_label)
	boss_stage_label = label("领主 × 0", 11, Color("#ffd478"))
	boss_stage_label.position = Vector2(404, 64)
	boss_stage_label.visible = false
	panel.add_child(boss_stage_label)
	var map_hint := label("M 世界地图", 10, Color("#b9c8c4"))
	map_hint.position = Vector2(556, 38)
	map_hint.visible = false
	panel.add_child(map_hint)
	var auto_label := label("普攻关闭 · 飞剑输出", 10, Color("#8fe8d8"))
	auto_label.position = Vector2(556, 54)
	auto_label.visible = false
	panel.add_child(auto_label)
	boss_name_label = label("", 12, Color("#ffd9a0"))
	boss_name_label.position = Vector2(550, 8)
	boss_name_label.size = Vector2(500, 16)
	boss_name_label.visible = false
	add_child(boss_name_label)
	dungeon_label = label("", 18, Color("#ffe3a2"))
	dungeon_label.position = Vector2(650, 50)
	dungeon_label.size = Vector2(300, 30)
	dungeon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dungeon_label.visible = false
	add_child(dungeon_label)
	interact_label = label("", 18, Color("#ffe3a2"))
	interact_label.position = Vector2(600, 762)
	interact_label.size = Vector2(400, 30)
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_label.visible = false
	add_child(interact_label)
	bag_root = Control.new()
	bag_root.position = Vector2(1240, 16)
	bag_root.size = Vector2(350, 44)
	bag_root.visible = false
	add_child(bag_root)
	var gold_icon := TextureRect.new()
	gold_icon.texture = ICON_COIN
	gold_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_icon.position = Vector2(0, 4)
	gold_icon.size = Vector2(24, 24)
	bag_root.add_child(gold_icon)
	bag_gold_label = label("0", 15, Color("#ffd36b"))
	bag_gold_label.position = Vector2(28, 4)
	bag_gold_label.size = Vector2(50, 24)
	bag_root.add_child(bag_gold_label)
	var material_names := ["灵石", "妖丹", "玄铁"]
	var icons := [ICON_GEM, ICON_POTION, ICON_IRON]
	for i in material_names.size():
		var ix := 80.0 + i * 90.0
		var icon := TextureRect.new()
		icon.texture = icons[i]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(ix, 4)
		icon.size = Vector2(32, 32)
		bag_root.add_child(icon)
		var slot_label := label("0", 15, Color("#e6f2eb"))
		slot_label.position = Vector2(ix + 36, 6)
		slot_label.size = Vector2(44, 24)
		bag_root.add_child(slot_label)
		bag_slots.append(slot_label)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(550, 26)
	boss_bar.size = Vector2(500, 12)
	boss_bar.show_percentage = false
	boss_bar.visible = false
	boss_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	boss_bar.add_theme_stylebox_override("fill", tex_bar(BAR_RED))
	add_child(boss_bar)
	map_frame = Panel.new()
	map_frame.position = Vector2(1452, 10)
	map_frame.size = Vector2(136, 142)
	map_frame.theme = WOOD_THEME
	add_child(map_frame)
	minimap = Minimap.new()
	minimap.font = ui_font
	minimap.world = world
	minimap.player = player
	minimap.position = Vector2(1457, 15)
	minimap.size = Vector2(126, 132)
	add_child(minimap)
	dungeon_map = DungeonMap.new()
	dungeon_map.position = Vector2(14, 14)
	dungeon_map.size = Vector2(448, 78)
	dungeon_map.player = player
	dungeon_map.font = ui_font
	dungeon_map.visible = false
	add_child(dungeon_map)
	update_minimap_refs()

func setup_dungeon_map(path_points: PackedVector2Array, mini_points: Array, final_point: Vector2, stage: int, level_size := "40 × 60", is_big := false) -> void:
	dungeon_mode = true
	if is_instance_valid(map_frame):
		map_frame.visible = false
	if is_instance_valid(minimap):
		minimap.visible = false
	if is_instance_valid(dungeon_map):
		dungeon_map.visible = true
		dungeon_map.path_points = path_points
		dungeon_map.mini_points = mini_points
		dungeon_map.final_point = final_point
		dungeon_map.stage = stage
		dungeon_map.level_size = level_size
		dungeon_map.is_big = is_big
		dungeon_map.player = player
		dungeon_map.queue_redraw()

func update_minimap_refs() -> void:
	if is_instance_valid(minimap):
		minimap.world = world
		minimap.player = player
		minimap.queue_redraw()
	if is_instance_valid(dungeon_map):
		dungeon_map.player = player

func _unhandled_input(event: InputEvent) -> void:
	if dungeon_mode and event.is_action_pressed("ui_cancel") and not is_instance_valid(end_panel):
		if is_instance_valid(pause_panel):
			_close_pause_menu()
		else:
			_open_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map"):
		toggle_world_map()
		get_viewport().set_input_as_handled()

func toggle_world_map() -> void:
	if dungeon_mode:
		return
	if is_instance_valid(upgrade_panel) or is_instance_valid(end_panel):
		return
	if is_instance_valid(world_map):
		world_map.queue_free()
		world_map = null
		get_tree().paused = false
		return
	world_map = WorldMap.new()
	world_map.font = ui_font
	world_map.world = world
	world_map.player = player
	world_map.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(world_map)
	get_tree().paused = true

func set_level(_level_id: int) -> void:
	pass

func set_boss_stage(count: int) -> void:
	if is_instance_valid(boss_stage_label):
		boss_stage_label.text = "领主 × %d" % count

func set_distance(distance_m: float, next_boss_m: float) -> void:
	if is_instance_valid(distance_label):
		distance_label.text = "%dm · 领主%.0fm" % [int(distance_m), next_boss_m]

func set_player_level(value: int) -> void:
	if is_instance_valid(player_level_label):
		player_level_label.text = "第 %d 关" % value

func set_run_info(level: int, is_big: bool, talents: int) -> void:
	if is_instance_valid(player_level_label):
		player_level_label.text = "第 %d 关 · %s" % [level, "大关" if is_big else "小关"]
	if is_instance_valid(xp_text_label):
		xp_text_label.text = "天赋 ×%d" % talents

func set_blades(count: int, rings := 1) -> void:
	if is_instance_valid(blade_label):
		blade_label.text = "剑 ×%d · %d环" % [count, rings]

func set_blade_strength(current: float, maximum: float) -> void:
	if is_instance_valid(strength_label):
		strength_label.text = "强度%d/%d" % [int(round(current)), int(round(maximum))]
		var ratio := clampf(current / maxf(1.0, maximum), 0.0, 1.0)
		strength_label.add_theme_color_override("font_color", Color(1.0, 0.45 + 0.4 * ratio, 0.35))

func set_spirit(count: int, interval: float) -> void:
	if is_instance_valid(spirit_label):
		spirit_label.text = "飞剑 ×%d  %.1fs" % [count, interval]

func set_weapon(weapon: WeaponData, slot: int) -> void:
	if not is_instance_valid(weapon_label):
		return
	weapon_label.text = orbit_weapon_name
	weapon_label.add_theme_color_override("font_color", orbit_weapon_tint)

func set_orbit_weapon_name(name: String, tint: Color) -> void:
	orbit_weapon_name = name
	orbit_weapon_tint = tint
	if is_instance_valid(weapon_label):
		weapon_label.text = name
		weapon_label.add_theme_color_override("font_color", tint)

func update_status(hp: float, max_hp: float, elapsed: float, wave: int, kills: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	if is_instance_valid(hp_text_label):
		hp_text_label.text = "生命 %d/%d" % [int(hp), int(max_hp)]
	var sec := int(elapsed)
	time_label.text = "%02d:%02d" % [sec / 60, sec % 60]
	wave_label.text = "波次 %d" % wave
	if is_instance_valid(kill_label):
		kill_label.text = "击破 %d" % kills

func set_dungeon_time(seconds: float, final_boss: bool, level := 1, is_big := false, talents := 0, portal_open := false) -> void:
	if not is_instance_valid(dungeon_label):
		return
	dungeon_label.visible = true
	var sec := int(seconds)
	dungeon_label.text = "第 %d 关 · %s · 历练 %02d:%02d · 天赋 ×%d" % [level, "大关" if is_big else "小关", sec / 60, sec % 60, talents]
	if portal_open:
		dungeon_label.text = "第 %d 关 · 传送门已开启 · 按 E 进入下一关" % level
		dungeon_label.add_theme_color_override("font_color", Color("#8fe8ff"))
	elif final_boss:
		dungeon_label.text = "第 %d 关 · BOSS 战 · 击破后开启传送门" % level
		dungeon_label.add_theme_color_override("font_color", Color("#ff9a62"))

func set_bag(materials: Dictionary, gold: int) -> void:
	if not is_instance_valid(bag_root):
		return
	bag_root.visible = true
	bag_gold_label.text = str(gold)
	var names := ["灵石", "妖丹", "玄铁"]
	for i in mini(names.size(), bag_slots.size()):
		bag_slots[i].text = str(int(materials.get(names[i], 0)))

func hide_bag() -> void:
	if is_instance_valid(bag_root):
		bag_root.visible = false

func set_cooldowns(_dash: float, ability: float) -> void:
	if is_instance_valid(ability_bar):
		ability_bar.value = ability

func show_boss(current: float, maximum: float) -> void:
	boss_bar.visible = true
	boss_bar.max_value = maximum
	boss_bar.value = current
	boss_name_label.visible = true

func set_boss_name(text: String) -> void:
	boss_name_label.text = text

func hide_boss() -> void:
	boss_bar.visible = false
	boss_name_label.visible = false

func show_upgrades(ids: Array, heading_text := "") -> void:
	get_tree().paused = true
	if is_instance_valid(skin_panel):
		skin_panel.visible = false
	var entries: Array = []
	for item in ids:
		if item is Dictionary:
			entries.append(item)
		else:
			entries.append({"id": str(item), "power": 1})
	if entries.is_empty():
		return
	if is_instance_valid(upgrade_panel):
		upgrade_queue.append({"entries": entries, "heading": heading_text})
		return
	_open_upgrade_cards(entries, heading_text)

func _open_upgrade_cards(entries: Array, heading_text := "") -> void:
	get_tree().paused = true
	if is_instance_valid(skin_panel):
		skin_panel.visible = false
	upgrade_panel = ColorRect.new()
	upgrade_panel.color = Color(0.015, 0.02, 0.035, 0.45)
	upgrade_panel.position = Vector2.ZERO
	upgrade_panel.size = Vector2(1600, 900)
	upgrade_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	upgrade_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(upgrade_panel)
	var heading := label(heading_text if not heading_text.is_empty() else "选择一项余烬刻印", 34, Color("#ffe0a0"))
	heading.position = Vector2(0, 78)
	heading.size = Vector2(1600, 46)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	upgrade_panel.add_child(heading)
	var sub := label("游戏已暂停 · 点击球形天赋选择", 17, Color("#cfe0da"))
	sub.position = Vector2(0, 128)
	sub.size = Vector2(1600, 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	upgrade_panel.add_child(sub)
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var id: String = str(entry.get("id", ""))
		var power: int = int(entry.get("power", 1))
		if not upgrade_data.has(id):
			continue
		var data: Dictionary = upgrade_data[id]
		var quality_color: Color = QUALITY_COLORS.get(power, Color.WHITE)
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.position = Vector2(310 + i * 340, 196)
		b.size = Vector2(300, 400)
		b.pivot_offset = b.size * 0.5
		b.pressed.connect(_pick.bind(id, power))
		b.mouse_entered.connect(func(): b.scale = Vector2(1.03, 1.03))
		b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
		upgrade_panel.add_child(b)
		var bg := Panel.new()
		bg.position = Vector2(-6, -6)
		bg.size = Vector2(312, 412)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.0, 0.0, 0.0, 0.55)
		bg_style.corner_radius_top_left = 14
		bg_style.corner_radius_top_right = 14
		bg_style.corner_radius_bottom_left = 14
		bg_style.corner_radius_bottom_right = 14
		bg_style.border_color = Color(quality_color.r, quality_color.g, quality_color.b, 0.45)
		bg_style.set_border_width_all(1)
		bg.add_theme_stylebox_override("panel", bg_style)
		b.add_child(bg)
		var sphere := TalentSphere.new()
		sphere.position = Vector2(80, 4)
		sphere.size = Vector2(140, 140)
		sphere.tint = talent_tint(id)
		sphere.glyph = talent_glyph(id)
		sphere.ring_color = quality_color
		sphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sphere)
		var name_label := label("%s · %s" % [str(data["name"]), QUALITY_NAMES.get(power, "白")], 30, quality_color)
		name_label.position = Vector2(0, 156)
		name_label.size = Vector2(300, 42)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name_label)
		var desc := label(talent_desc(id, power), 16, Color("#e9f1ea"))
		desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		desc.clip_text = true
		desc.max_lines_visible = 7
		desc.position = Vector2(16, 206)
		desc.size = Vector2(268, 156)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(desc)
		var hint := label("点击选择", 13, Color("#bcd0cb"))
		hint.position = Vector2(0, 360)
		hint.size = Vector2(300, 22)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.modulate.a = 0.65
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hint)

func talent_tint(id: String) -> Color:
	match id:
		"vitality", "leech":
			return Color("#7fe29a")
		"agility", "swift", "dash_distance", "dash_charge", "dash_light", "wind_talent":
			return Color("#7fd8ff")
		"spirit_rate", "spirit_power", "spirit_double", "spirit_thunder", "thunder_talent", "crit_thunder":
			return Color("#b49bff")
		"flame_talent", "burn", "power", "multishot", "multi_fan", "multi_storm", "multi_precise", "pierce":
			return Color("#ff9a6a")
		"blade_crit":
			return Color("#ffd36b")
		"range_up", "magnet_range", "impact":
			return Color("#8fe8d8")
		_:
			return Color("#ffcf7a")

func talent_glyph(id: String) -> Texture2D:
	match id:
		"vitality", "leech":
			return ICON_HEART
		"agility", "swift", "dash_distance", "dash_charge", "dash_light", "wind_talent":
			return ICON_PLAY
		"blade_crit", "crit_thunder":
			return ICON_STAR
		"spirit_rate", "spirit_power", "spirit_double", "spirit_thunder", "thunder_talent":
			return ICON_GEM
		"impact", "blade_strength":
			return ICON_SHIELD
		_:
			return ICON_IRON

func talent_desc(id: String, power: int) -> String:
	match id:
		"hunter":
			return "追踪飞剑命中后标记目标 6 秒；环绕剑命中标记目标时暴击率 +%d%%" % (10 * power)
		"dash_heart":
			return "闪避冷却 -%d%%（最多 -80%%）" % (20 * power)
		_:
			var base := str(upgrade_data[id].get("desc", ""))
			if power > 1 and SCALED_TALENTS.has(id):
				return "%s（%s品质 · 数值 ×%d）" % [base, QUALITY_NAMES.get(power, "白"), power]
			return base

func _pick(id: String, power := 1) -> void:
	upgrade_selected.emit(id, power)
	if is_instance_valid(upgrade_panel):
		upgrade_panel.queue_free()
		upgrade_panel = null
	if not upgrade_queue.is_empty():
		var next: Dictionary = upgrade_queue.pop_front()
		call_deferred("_open_upgrade_cards", next.get("entries", []), next.get("heading", ""))
	else:
		get_tree().paused = false
		if is_instance_valid(skin_panel):
			skin_panel.visible = true

func _open_pause_menu() -> void:
	if is_instance_valid(pause_panel) or is_instance_valid(end_panel):
		return
	get_tree().paused = true
	pause_panel = ColorRect.new()
	pause_panel.color = Color(0.01, 0.02, 0.03, 0.62)
	pause_panel.position = Vector2.ZERO
	pause_panel.size = Vector2(1600, 900)
	pause_panel.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	add_child(pause_panel)
	var box := Panel.new()
	box.theme = WOOD_THEME
	box.position = Vector2(600, 300)
	box.size = Vector2(400, 270)
	pause_panel.add_child(box)
	var title := Label.new()
	title.text = "暂 停"
	title.position = Vector2(0, 28)
	title.size = Vector2(400, 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ui_font)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#ffe3a2"))
	box.add_child(title)
	var resume := Button.new()
	resume.text = "继续游戏"
	resume.position = Vector2(60, 100)
	resume.size = Vector2(280, 56)
	resume.theme = WOOD_THEME
	resume.add_theme_font_override("font", ui_font)
	resume.add_theme_font_size_override("font_size", 20)
	resume.pressed.connect(_close_pause_menu)
	box.add_child(resume)
	var city := Button.new()
	city.text = "返回洞府"
	city.position = Vector2(60, 176)
	city.size = Vector2(280, 56)
	city.theme = WOOD_THEME
	city.add_theme_font_override("font", ui_font)
	city.add_theme_font_size_override("font_size", 20)
	city.pressed.connect(func():
		get_tree().paused = false
		city_requested.emit()
	)
	box.add_child(city)

func _close_pause_menu() -> void:
	if is_instance_valid(pause_panel):
		pause_panel.queue_free()
		pause_panel = null
	get_tree().paused = false

func set_interact_prompt(text: String) -> void:
	if not is_instance_valid(interact_label):
		return
	interact_label.text = text
	interact_label.visible = not text.is_empty()

func show_end(victory: bool, elapsed: float, kills: int, talents: int) -> void:
	set_interact_prompt("")
	if is_instance_valid(upgrade_panel):
		upgrade_panel.queue_free()
		upgrade_panel = null
	upgrade_queue.clear()
	if is_instance_valid(skin_panel):
		skin_panel.visible = false
	get_tree().paused = true
	end_panel = ColorRect.new()
	end_panel.color = Color("#071014f2")
	end_panel.position = Vector2.ZERO
	end_panel.size = Vector2(1600, 900)
	end_panel.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	add_child(end_panel)
	var end_title := "游戏失败"
	if victory:
		end_title = "历练成功" if dungeon_mode else "区域净化完成"
	elif dungeon_mode:
		end_title = "历练失败 · 本局结束"
	var title := label(end_title, 34, Color("#f0bd63") if victory else Color("#ef765a"))
	title.position = Vector2(600, 200)
	end_panel.add_child(title)
	var stat := label("坚持时间  %02d:%02d\n击破敌人  %d\n已获天赋  %d" % [int(elapsed) / 60, int(elapsed) % 60, kills, talents], 18, Color("#c8d8d7"))
	stat.position = Vector2(640, 280)
	stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_panel.add_child(stat)
	if dungeon_mode:
		var city_button := Button.new()
		city_button.position = Vector2(620, 470)
		city_button.size = Vector2(190, 48)
		city_button.text = "返回洞府"
		city_button.theme = WOOD_THEME
		city_button.add_theme_font_size_override("font_size", 16)
		city_button.add_theme_font_override("font", ui_font)
		city_button.pressed.connect(func(): get_tree().paused = false; city_requested.emit())
		end_panel.add_child(city_button)
		var retry_button := Button.new()
		retry_button.position = Vector2(840, 470)
		retry_button.size = Vector2(190, 48)
		retry_button.text = "从第一关重来"
		retry_button.theme = WOOD_THEME
		retry_button.add_theme_font_size_override("font_size", 16)
		retry_button.add_theme_font_override("font", ui_font)
		retry_button.pressed.connect(func(): get_tree().paused = false; restart_requested.emit())
		end_panel.add_child(retry_button)
		return
	var retry := Button.new()
	retry.position = Vector2(540, 470)
	retry.size = Vector2(150, 44)
	retry.text = "重新挑战"
	retry.theme = WOOD_THEME
	retry.add_theme_font_size_override("font_size", 14)
	retry.add_theme_font_override("font", ui_font)
	retry.pressed.connect(func(): get_tree().paused = false; restart_requested.emit())
	end_panel.add_child(retry)
	var proceed := Button.new()
	proceed.position = Vector2(750, 470)
	proceed.size = Vector2(150, 44)
	proceed.text = "进入下一关" if victory else "返回首页"
	proceed.theme = WOOD_THEME
	proceed.add_theme_font_size_override("font_size", 14)
	proceed.add_theme_font_override("font", ui_font)
	if victory:
		proceed.pressed.connect(func(): get_tree().paused = false; next_requested.emit())
	else:
		proceed.pressed.connect(func(): get_tree().paused = false; menu_requested.emit())
	end_panel.add_child(proceed)
	var menu := Button.new()
	menu.position = Vector2(960, 470)
	menu.size = Vector2(150, 44)
	menu.text = "返回首页"
	menu.theme = WOOD_THEME
	menu.add_theme_font_size_override("font_size", 14)
	menu.add_theme_font_override("font", ui_font)
	menu.pressed.connect(func(): get_tree().paused = false; menu_requested.emit())
	end_panel.add_child(menu)

func show_toast(text: String, color := Color.WHITE) -> void:
	var existing := 0
	for child in get_children():
		if child is Label and child.has_meta("toast"):
			existing += 1
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x < 1.0:
		view_size = Vector2(1600, 900)
	var screen_pos := view_size * 0.5
	if is_instance_valid(player):
		var camera := get_viewport().get_camera_2d()
		if camera:
			var offset := player.global_position - camera.get_screen_center_position()
			if offset.length() < view_size.length() * 2.0:
				screen_pos += offset
	var toast := label(text, 16, color)
	toast.set_meta("toast", true)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.position = Vector2(screen_pos.x - 300, maxf(24.0, screen_pos.y - 100.0 - existing * 20.0))
	toast.size = Vector2(600, 26)
	toast.modulate.a = 0.0
	add_child(toast)
	var target_y := toast.position.y - 10
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(toast, "modulate:a", 1.0, 0.12)
	tw.tween_property(toast, "position:y", target_y, 1.5)
	tw.chain().tween_interval(0.9)
	tw.chain().tween_property(toast, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(toast.queue_free)

class DungeonMap extends Control:
	var player: EmberPlayer
	var font: Font
	var stage := 1
	var level_size := "40 × 60"
	var is_big := false
	var path_points: PackedVector2Array = PackedVector2Array()
	var mini_points: Array = []
	var final_point := Vector2.ZERO

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if path_points.size() < 2:
			return
		var area := Rect2(8, 8, size.x - 16, size.y - 16)
		var min_p := path_points[0]
		var max_p := path_points[0]
		for p in path_points:
			min_p.x = minf(min_p.x, p.x)
			min_p.y = minf(min_p.y, p.y)
			max_p.x = maxf(max_p.x, p.x)
			max_p.y = maxf(max_p.y, p.y)
		var span := max_p - min_p
		var scale := minf(area.size.x / maxf(1.0, span.x), area.size.y / maxf(1.0, span.y))
		var offset := area.position + (area.size - span * scale) * 0.5
		var map_points := PackedVector2Array()
		for p in path_points:
			map_points.append(offset + (p - min_p) * scale)
		draw_polyline(map_points, Color(1.0, 1.0, 1.0, 0.65), 5.0)
		if is_instance_valid(player):
			var pp: Vector2 = offset + (player.global_position - min_p) * scale
			draw_circle(pp, 5.5, Color("#ffd478"))

class Minimap extends Control:
	var world: ArenaWorld
	var player: EmberPlayer
	var font: Font
	var span := 5
	var cell := 20.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1115e6"))
		draw_rect(Rect2(Vector2(6, 18), Vector2(span * cell, span * cell)), Color("#172126"))
		if is_instance_valid(font):
			draw_string(font, Vector2(8, 13), "小地图", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#9fe8ff"))
		if not is_instance_valid(world) or not is_instance_valid(player):
			return
		var region_px := world.region_pixels
		var pr := Vector2i(floori(player.global_position.x / region_px), floori(player.global_position.y / region_px))
		var origin := Vector2(6, 18)
		for dy in span:
			for dx in span:
				var rx := pr.x - span / 2 + dx
				var ry := pr.y - span / 2 + dy
				var biome := world.biome_for_region(rx, ry)
				var color := _biome_color(biome)
				if rx == pr.x and ry == pr.y:
					color = color.lightened(0.18)
				draw_rect(Rect2(origin + Vector2(dx * cell, dy * cell), Vector2(cell - 1, cell - 1)), color)
		var fx := fposmod(player.global_position.x, region_px) / region_px
		var fy := fposmod(player.global_position.y, region_px) / region_px
		var dot := origin + Vector2((span / 2 + fx) * cell, (span / 2 + fy) * cell)
		draw_circle(dot, 4.0, Color("#ffd478"))
		draw_circle(dot, 2.0, Color.WHITE)
		draw_rect(Rect2(Vector2(6, 18), Vector2(span * cell, span * cell)), Color("#4a5f66"), false, 1.0)

	func _biome_color(biome: int) -> Color:
		match biome:
			0:
				return Color("#3f7a3a")
			1:
				return Color("#8a6a4f")
			_:
				return Color("#5a2420")

class WorldMap extends Control:
	var world: ArenaWorld
	var player: EmberPlayer
	var font: Font
	var span := 21
	var cell := 26.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var view := get_viewport_rect().size
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.04, 0.05, 0.95))
		if is_instance_valid(font):
			draw_string(font, Vector2(40, 42), "世界地图", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ffd788"))
			draw_string(font, Vector2(40, 66), "区域 250 × 250 米 · 无限世界 · 按 M 关闭", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#9fb6b0"))
		if not is_instance_valid(world) or not is_instance_valid(player):
			return
		var region_px := world.region_pixels
		var pr := Vector2i(floori(player.global_position.x / region_px), floori(player.global_position.y / region_px))
		var grid_size := span * cell
		var origin := Vector2((view.x - grid_size) * 0.5, 110)
		for dy in span:
			for dx in span:
				var rx := pr.x - span / 2 + dx
				var ry := pr.y - span / 2 + dy
				var biome := world.biome_for_region(rx, ry)
				var color := _biome_color(biome)
				if rx == pr.x and ry == pr.y:
					color = color.lightened(0.22)
				draw_rect(Rect2(origin + Vector2(dx * cell, dy * cell), Vector2(cell - 1, cell - 1)), color)
		draw_rect(Rect2(origin, Vector2(grid_size, grid_size)), Color("#4a5f66"), false, 2.0)
		var fx := fposmod(player.global_position.x, region_px) / region_px
		var fy := fposmod(player.global_position.y, region_px) / region_px
		var dot := origin + Vector2((span / 2 + fx) * cell, (span / 2 + fy) * cell)
		draw_circle(dot, 6.0, Color("#ffd478"))
		draw_circle(dot, 3.0, Color.WHITE)
		if is_instance_valid(font):
			draw_string(font, Vector2(40, 110 + grid_size + 30), "当前位置  区域 (%d, %d)" % [pr.x, pr.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d6e5d5"))
			draw_string(font, Vector2(40, 110 + grid_size + 50), "绿色：林地   棕色：地牢   暗红：熔炉", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#9fb6b0"))

	func _biome_color(biome: int) -> Color:
		match biome:
			0:
				return Color("#3f7a3a")
			1:
				return Color("#8a6a4f")
			_:
				return Color("#5a2420")

class TalentSphere extends Control:
	var tint := Color("#ffcf7a")
	var ring_color := Color.TRANSPARENT
	var glyph: Texture2D
	var pulse := 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		pulse += delta
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.40
		var glow := 0.030 + 0.015 * (0.5 + 0.5 * sin(pulse * 2.0))
		for i in 5:
			draw_circle(center, radius + 8.0 + i * 7.0, Color(tint.r, tint.g, tint.b, glow))
		draw_circle(center, radius, tint.darkened(0.65))
		draw_circle(center + Vector2(-radius * 0.10, -radius * 0.10), radius * 0.92, tint.darkened(0.25))
		draw_circle(center + Vector2(-radius * 0.26, -radius * 0.26), radius * 0.62, tint.lightened(0.10))
		draw_circle(center + Vector2(-radius * 0.38, -radius * 0.38), radius * 0.30, Color(1, 1, 1, 0.42))
		draw_arc(center, radius, 0.0, TAU, 64, tint.lightened(0.55), 2.0)
		if ring_color.a > 0.0:
			draw_arc(center, radius + 7.0, 0.0, TAU, 64, Color(ring_color.r, ring_color.g, ring_color.b, 0.85), 2.5)
		draw_arc(center, radius * 0.72, -0.7, 1.5, 40, Color(1, 1, 1, 0.16), 2.0)
		if glyph:
			draw_texture_rect(glyph, Rect2(center - Vector2(26, 26), Vector2(52, 52)), false, Color(1, 1, 1, 0.92))

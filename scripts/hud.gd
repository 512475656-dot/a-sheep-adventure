extends CanvasLayer
class_name GameHUD

signal upgrade_selected(id: String)
signal restart_requested
signal menu_requested
signal next_requested

const WOOD_THEME = preload("res://addons/pixel_ui/themes/wood.tres")
const BAR_RED = preload("res://addons/pixel_ui/bars/bar_red.png")
const BAR_GREEN = preload("res://addons/pixel_ui/bars/bar_green.png")
const BAR_BLUE = preload("res://addons/pixel_ui/bars/bar_blue.png")
const BAR_GOLD = preload("res://addons/pixel_ui/bars/bar_gold.png")
const PROGRESS_BG = preload("res://addons/pixel_ui/themes/wood/progress_bg.png")

var hp_bar: ProgressBar
var xp_bar: ProgressBar
var dash_bar: ProgressBar
var ability_bar: ProgressBar
var time_label: Label
var wave_label: Label
var kill_label: Label
var boss_stage_label: Label
var distance_label: Label
var weapon_label: Label
var blade_label: Label
var strength_label: Label
var spirit_label: Label
var hp_text_label: Label
var player_level_label: Label
var boss_bar: ProgressBar
var boss_name_label: Label
var upgrade_panel: ColorRect
var upgrade_queue: Array = []
var end_panel: ColorRect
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
	"blade_size":{"name":"巨剑术","desc":"飞剑体积 +20%，命中范围同步提升","icon":"↑"},
	"swift":{"name":"疾风之靴","desc":"移动速度 +35","icon":"»"},
	"spin":{"name":"疾旋核心","desc":"环绕剑旋转速度 +25%","icon":"↻"},
	"leech":{"name":"回声虹吸","desc":"获得 2.5% 生命汲取","icon":"◉"},
	"orbit": {"name":"护体圆盘","desc":"增加一个环绕伤害圆盘","icon":"○"},
	"orbit_double":{"name":"剑轮翻倍","desc":"环绕剑数量翻倍，上限 24 把","icon":"◎"},
	"spirit_double":{"name":"剑灵倍增","desc":"自动飞剑数量翻倍，上限 10 把","icon":"✦"},
	"outer_ring":{"name":"外环共鸣","desc":"增加一圈环绕剑","icon":"◎"},
	"sword_spirit":{"name":"剑灵契约","desc":"解锁飞剑：每 3.5 秒自动射向最近敌人","icon":"✦"},
	"spirit_count":{"name":"剑灵分身","desc":"飞剑数量 +1","icon":"⁂"},
	"spirit_rate":{"name":"剑灵疾风","desc":"飞剑频率 +25%","icon":"≫"},
	"spirit_power":{"name":"剑灵锋锐","desc":"飞剑伤害 +30%","icon":"✧"},
	"impact":{"name":"震荡冲击","desc":"环绕剑与飞剑命中时击退怪物约一个身位","icon":"➤"},
	"blade_power":{"name":"刃锋淬火","desc":"环绕剑伤害 +25%","icon":"†"},
	"blade_crit":{"name":"致命锋刃","desc":"环绕剑暴击率 +10%（暴击 1.8 倍）","icon":"✶"},
	"blade_strength":{"name":"精钢剑胚","desc":"飞剑强度上限 +35%，并回满所有飞剑","icon":"◆"}
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "Microsoft JhengHei", "Noto Sans CJK SC"])
	build_ui()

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
	panel.position = Vector2(446, 798)
	panel.size = Vector2(708, 92)
	panel.theme = WOOD_THEME
	add_child(panel)
	var inner := ColorRect.new()
	inner.position = Vector2(8, 8)
	inner.size = Vector2(692, 76)
	inner.color = Color(0.03, 0.06, 0.07, 0.9)
	panel.add_child(inner)
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(16, 12)
	hp_bar.size = Vector2(210, 12)
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	hp_bar.add_theme_stylebox_override("fill", tex_bar(BAR_RED))
	panel.add_child(hp_bar)
	hp_text_label = label("生命 100/100", 12, Color("#fff1e8"))
	hp_text_label.position = Vector2(16, 28)
	panel.add_child(hp_text_label)
	xp_bar = ProgressBar.new()
	xp_bar.position = Vector2(16, 50)
	xp_bar.size = Vector2(210, 6)
	xp_bar.max_value = 30
	xp_bar.value = 0
	xp_bar.show_percentage = false
	xp_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	xp_bar.add_theme_stylebox_override("fill", tex_bar(BAR_GREEN))
	panel.add_child(xp_bar)
	player_level_label = label("Lv.1", 11, Color("#9fe8ff"))
	player_level_label.position = Vector2(16, 60)
	panel.add_child(player_level_label)
	weapon_label = label("弧光战弓", 14, Color("#ffd788"))
	weapon_label.position = Vector2(246, 8)
	panel.add_child(weapon_label)
	blade_label = label("剑 ×2 · 1环", 12, Color("#ffd478"))
	blade_label.position = Vector2(246, 30)
	panel.add_child(blade_label)
	strength_label = label("强度30/30", 12, Color("#ffb070"))
	strength_label.position = Vector2(246, 48)
	panel.add_child(strength_label)
	spirit_label = label("", 10, Color("#9fe8ff"))
	spirit_label.position = Vector2(246, 66)
	panel.add_child(spirit_label)
	time_label = label("00:00", 13, Color("#ffffff"))
	time_label.position = Vector2(404, 8)
	panel.add_child(time_label)
	wave_label = label("波次 1", 12, Color("#8fe8d8"))
	wave_label.position = Vector2(404, 30)
	panel.add_child(wave_label)
	kill_label = label("击破 0", 12, Color("#c9d6d4"))
	kill_label.position = Vector2(466, 30)
	panel.add_child(kill_label)
	distance_label = label("0m · 领主50m", 11, Color("#a9e4ff"))
	distance_label.position = Vector2(404, 48)
	panel.add_child(distance_label)
	boss_stage_label = label("领主 × 0", 11, Color("#ffd478"))
	boss_stage_label.position = Vector2(404, 64)
	panel.add_child(boss_stage_label)
	var dash_label := label("SPACE", 11, Color("#d8fff8"))
	dash_label.position = Vector2(556, 8)
	panel.add_child(dash_label)
	dash_bar = ProgressBar.new()
	dash_bar.position = Vector2(556, 22)
	dash_bar.size = Vector2(60, 6)
	dash_bar.max_value = 1
	dash_bar.value = 1
	dash_bar.show_percentage = false
	dash_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	dash_bar.add_theme_stylebox_override("fill", tex_bar(BAR_BLUE))
	panel.add_child(dash_bar)
	var ability_label := label("RMB", 11, Color("#ffdca8"))
	ability_label.position = Vector2(624, 8)
	panel.add_child(ability_label)
	ability_bar = ProgressBar.new()
	ability_bar.position = Vector2(624, 22)
	ability_bar.size = Vector2(60, 6)
	ability_bar.max_value = 1
	ability_bar.value = 1
	ability_bar.show_percentage = false
	ability_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	ability_bar.add_theme_stylebox_override("fill", tex_bar(BAR_GOLD))
	panel.add_child(ability_bar)
	var map_hint := label("M 世界地图", 10, Color("#b9c8c4"))
	map_hint.position = Vector2(556, 38)
	panel.add_child(map_hint)
	var auto_label := label("自动攻击 ON", 10, Color("#8fe8d8"))
	auto_label.position = Vector2(556, 54)
	panel.add_child(auto_label)
	boss_name_label = label("", 12, Color("#ffd9a0"))
	boss_name_label.position = Vector2(550, 8)
	boss_name_label.size = Vector2(500, 16)
	boss_name_label.visible = false
	add_child(boss_name_label)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(550, 26)
	boss_bar.size = Vector2(500, 12)
	boss_bar.show_percentage = false
	boss_bar.visible = false
	boss_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	boss_bar.add_theme_stylebox_override("fill", tex_bar(BAR_RED))
	add_child(boss_bar)
	var map_frame := Panel.new()
	map_frame.position = Vector2(1414, 10)
	map_frame.size = Vector2(172, 182)
	map_frame.theme = WOOD_THEME
	add_child(map_frame)
	minimap = Minimap.new()
	minimap.font = ui_font
	minimap.world = world
	minimap.player = player
	minimap.position = Vector2(1419, 15)
	minimap.size = Vector2(162, 172)
	add_child(minimap)
	update_minimap_refs()

func update_minimap_refs() -> void:
	if is_instance_valid(minimap):
		minimap.world = world
		minimap.player = player
		minimap.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		toggle_world_map()
		get_viewport().set_input_as_handled()

func toggle_world_map() -> void:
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
		player_level_label.text = "Lv.%d" % value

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
	var type_text := "近战" if weapon.weapon_type == WeaponData.WeaponType.MELEE else "远程"
	weapon_label.text = "%d %s · %s" % [slot + 1, weapon.display_name, type_text]
	weapon_label.add_theme_color_override("font_color", weapon.tint)

func update_status(hp: float, max_hp: float, xp: int, xp_needed: int, elapsed: float, wave: int, kills: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	xp_bar.max_value = xp_needed
	xp_bar.value = xp
	if is_instance_valid(hp_text_label):
		hp_text_label.text = "生命 %d/%d" % [int(hp), int(max_hp)]
	var sec := int(elapsed)
	time_label.text = "%02d:%02d" % [sec / 60, sec % 60]
	wave_label.text = "波次 %d" % wave
	kill_label.text = "击破 %d" % kills

func set_cooldowns(dash: float, ability: float) -> void:
	dash_bar.value = dash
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

func show_upgrades(ids: Array[String]) -> void:
	if is_instance_valid(upgrade_panel):
		upgrade_queue.append(ids)
		return
	_open_upgrade_cards(ids)

func _open_upgrade_cards(ids: Array) -> void:
	upgrade_panel = ColorRect.new()
	upgrade_panel.color = Color(0.02, 0.03, 0.04, 0.5)
	upgrade_panel.position = Vector2.ZERO
	upgrade_panel.size = Vector2(1600, 900)
	upgrade_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	upgrade_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(upgrade_panel)
	var heading := label("选择一项余烬刻印", 32, Color("#ffe0a0"))
	heading.position = Vector2(640, 108)
	upgrade_panel.add_child(heading)
	var sub := label("战斗仍在继续 · 点击卡牌选择", 18, Color("#cfe0da"))
	sub.position = Vector2(625, 154)
	upgrade_panel.add_child(sub)
	for i in ids.size():
		var id: String = ids[i]
		var data: Dictionary = upgrade_data[id]
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.position = Vector2(310 + i * 340, 250)
		b.size = Vector2(300, 230)
		b.pivot_offset = b.size * 0.5
		b.pressed.connect(_pick.bind(id))
		b.mouse_entered.connect(func(): b.scale = Vector2(1.03, 1.03))
		b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
		upgrade_panel.add_child(b)
		var bg := ColorRect.new()
		bg.position = Vector2.ZERO
		bg.size = b.size
		bg.color = Color(0.012, 0.012, 0.016, 0.97)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bg)
		var name_label := label(str(data["name"]), 30, Color("#ffd478"))
		name_label.position = Vector2(15, 34)
		name_label.size = Vector2(270, 42)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name_label)
		var desc := label(str(data["desc"]), 18, Color("#f0f3ef"))
		desc.position = Vector2(15, 96)
		desc.size = Vector2(270, 116)
		desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(desc)

func _pick(id: String) -> void:
	upgrade_selected.emit(id)
	if is_instance_valid(upgrade_panel):
		upgrade_panel.queue_free()
		upgrade_panel = null
	if not upgrade_queue.is_empty():
		var next: Array = upgrade_queue.pop_front()
		call_deferred("_open_upgrade_cards", next)

func show_end(victory: bool, elapsed: float, kills: int, level: int) -> void:
	if is_instance_valid(upgrade_panel):
		upgrade_panel.queue_free()
		upgrade_panel = null
	upgrade_queue.clear()
	get_tree().paused = true
	end_panel = ColorRect.new()
	end_panel.color = Color("#071014f2")
	end_panel.position = Vector2.ZERO
	end_panel.size = Vector2(1600, 900)
	end_panel.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	add_child(end_panel)
	var title := label("区域净化完成" if victory else "回响中断", 34, Color("#f0bd63") if victory else Color("#ef765a"))
	title.position = Vector2(660, 200)
	end_panel.add_child(title)
	var stat := label("坚持时间  %02d:%02d\n击破敌人  %d\n构筑等级  %d" % [int(elapsed) / 60, int(elapsed) % 60, kills, level], 18, Color("#c8d8d7"))
	stat.position = Vector2(700, 280)
	stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_panel.add_child(stat)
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

class Minimap extends Control:
	var world: ArenaWorld
	var player: EmberPlayer
	var font: Font
	var span := 7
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
			draw_string(font, Vector2(40, 66), "区域 1000 × 1000 米 · 无限世界 · 按 M 关闭", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#9fb6b0"))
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

extends CanvasLayer
class_name GameHUD

signal upgrade_selected(id: String, power: int)
signal restart_requested
signal menu_requested
signal next_requested
signal city_requested
signal vfx_test_requested
signal talent_book_requested
signal weather_toggled(enabled: bool)
signal weather_param_changed(param: String, value: float)
signal weather_color_changed(param: String, color: Color)
signal post_process_changed(param: String, value: float)
signal boss_rage_changed(value: float)
signal weather_save_requested
signal weather_apply_scheme_requested
signal weather_scheme_selected(index: int)
signal weather_scheme_delete_requested(index: int)

const WOOD_THEME = preload("res://assets/ui/modern_theme.tres")
const UiKit = preload("res://scripts/ui_kit.gd")
const DashIndicatorScript = preload("res://scripts/widgets/dash_indicator.gd")
const ScabbardStripScript = preload("res://scripts/widgets/scabbard_strip.gd")
const RuneDiamondScript = preload("res://scripts/widgets/rune_diamond_icon.gd")
const BarMeterScript = preload("res://scripts/widgets/bar_meter.gd")
const UiLabelScript = preload("res://scripts/widgets/ui_label.gd")
const FogOfWarScript = preload("res://scripts/fog_of_war.gd")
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
var orbit_weapon_name := "雷鸣"
var orbit_weapon_tint := Color("#7fc8ff")
var skin_buttons: Dictionary = {}
var skin_panel: Control
var blade_label: Label
var strength_label: Label
var spirit_label: Label
var hp_text_label: Label
var scabbard_strip: Control
var dash_indicator: Control
var xp_text_label: Label
var player_level_label: Label
var boss_bar: ProgressBar
var boss_name_label: Label
var boss_hp_label: Label
var boss_hp_template := "%d/%d"
var boss_rage_root: Control
var boss_rage_bg: ColorRect
var boss_rage_bar: ColorRect
var dungeon_label: Label
var run_info_panel: Panel
var run_info_sub_label: Label
var interact_label: Label
var interact_panel: Panel
var controls_panel: Panel
var rune_skill_panel: Panel
var vitals_panel: Panel
var talent_button: Button
var rune_charge_label: Label
var rune_cd_label: Label
var vfx_test_button: Button
var settings_panel: Control
var vfx_preview_toggle: CheckButton
var vfx_preview_enabled := false
var weather_enabled := false
var weather_params: Dictionary = {
	"rain_thickness": 0.075,
	"rain_density": 0.8,
	"rain_angle_degrees": 18.0,
	"rain_length": 0.75,
	"rain_brightness": 1.0,
	"rain_speed": 1.0,
	"puddle_scale": 110.0,
	"reflection_strength": 1.0,
	"shape_variation": 0.30,
	"size_random": 0.55,
	"puddle_brightness": 1.0,
	"ripple_strength": 1.0,
	"ripple_size": 1.0,
	"ripple_count": 8.0,
	"depth_strength": 0.7,
}
var weather_colors: Dictionary = {
	"rain_color": Color(0.65, 0.82, 0.95, 0.80),
	"water_color": Color(0.01, 0.07, 0.32, 1.0),
	"rim_color": Color(0.30, 0.62, 0.72, 1.0),
}
var post_params: Dictionary = {
	"brightness": 1.0,
	"contrast": 1.0,
	"saturation": 1.0,
	"hue_shift": 0.0,
	"vignette": 0.75,
}
var weather_toggle: CheckButton
var weather_sliders: Dictionary = {}
var weather_value_labels: Dictionary = {}
var weather_color_pickers: Dictionary = {}
var scheme_panel: Panel
var scheme_list: VBoxContainer
var scheme_delete_button: Button
var scheme_active_index := -1
var scheme_has_items := false
var post_sliders: Dictionary = {}
var post_value_labels: Dictionary = {}
var fps_label: Label
var fps_visible := true
var fps_refresh_timer := 0.0
var fps_worst_ms := 0.0
var fog_of_war: ColorRect
var competitive_mode := false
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
var talent_book: Control
var talent_book_list: VBoxContainer
var ui_font: Font
var player: EmberPlayer
var world: ArenaWorld

var upgrade_data := {
	"rapid":{"name":"疾速机芯","desc":"射速 +24%，环绕剑转速 +8%","icon":"»"},
	"power":{"name":"余烬弹芯","desc":"伤害 +28%","icon":"◆"},
	"multishot":{"name":"连射棱镜","desc":"普攻射速 +1 段，弹幕更密集","icon":"≡"},
	"multi_fan":{"name":"疾风箭幕","desc":"普攻射速 +2 段，单发伤害 -10%","icon":"≋"},
	"multi_storm":{"name":"暴雨箭幕","desc":"普攻射速 +3 段，单发伤害 -18%","icon":"⁂"},
	"multi_precise":{"name":"精准速射","desc":"普攻射速 +1 段，单发伤害 +10%","icon":"⋮"},
	"pierce":{"name":"裂隙针","desc":"投射物穿透 +1","icon":"→"},
	"burn":{"name":"灼烧契约","desc":"命中附加 3 秒灼烧","icon":"▲"},
	"vitality":{"name":"心炉外壳","desc":"最大生命 +25，并恢复 25","icon":"+"},
	"agility":{"name":"冲刺之心","desc":"冲刺冷却 -12%","icon":"◇"},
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
	"spirit_thunder":{"name":"追击引雷","desc":"雷剑专属：追踪飞剑命中时触发落雷","icon":"ϟ"},
	"thunder_bounce":{"name":"雷剑·连环","desc":"追踪飞剑弹射次数 +1","icon":"↻"},
	"thunder_power":{"name":"引雷强化","desc":"雷电伤害 +25%","icon":"ϟ"},
	"poison_thunder":{"name":"阴雷","desc":"中毒目标每次毒伤引发一次落雷","icon":"☇"},
	"poison_gas":{"name":"蚀骨毒瘴","desc":"蓄力技能改为鼠标位置释放 5 秒毒气","icon":"☠"},
	"rune_pierce":{"name":"破障穿云","desc":"蓄力攻击穿透敌人，不会被首个敌人阻挡","icon":"➤"},
	"rune_shock":{"name":"震波","desc":"蓄力攻击击退弹道周围的敌人","icon":"≋"},
	"rune_thunder":{"name":"雷罚","desc":"蓄力攻击命中后连续落下 5 道雷电，对目标周围造成伤害","icon":"ϟ"},
	"dash_thunder":{"name":"冲刺引雷","desc":"冲刺时对最近的一个敌人落雷","icon":"ϟ"},
	"death_explosion":{"name":"爆裂余烬","desc":"小怪死亡时引爆火焰，对周围造成范围伤害","icon":"✹"},
	"chain_lightning":{"name":"连锁闪电","desc":"绕剑命中时 10%-50% 概率释放弹射闪电","icon":"ϟ"},
	"lightning_amp":{"name":"雷法共鸣","desc":"所有闪电的触发概率提高 20%","icon":"⚡"},
	"dash_charge":{"name":"连续冲刺","desc":"每层 +1 次无 CD 连续冲刺；最多 5 层","icon":"»"},
	"dash_light":{"name":"轻盈步伐","desc":"冲刺冷却减半，可叠加，最低 25%","icon":"➤"},
	"dash_distance":{"name":"疾影距离","desc":"冲刺距离每层 +10%，最多 5 层","icon":"→"},
	"dash_spin":{"name":"疾影剑轮","desc":"冲刺时绕剑速度提升 1 倍","icon":"↻"},
	"swift":{"name":"冲刺之靴","desc":"冲刺期间无敌，并留下残影","icon":"»"},
	"spin":{"name":"疾旋核心","desc":"环绕剑旋转速度 +25%","icon":"↻"},
	"leech":{"name":"回声虹吸","desc":"获得 2.5% 生命汲取","icon":"◉"},
	"orbit": {"name":"护体圆盘","desc":"增加一个环绕伤害圆盘","icon":"○"},
	"orbit_double":{"name":"剑轮翻倍","desc":"环绕剑数量翻倍，受当前圈数容量限制","icon":"◎"},
	"spirit_double":{"name":"剑灵倍增","desc":"自动飞剑数量翻倍；最多 5 层，最高 32 把","icon":"✦"},
	"outer_ring":{"name":"外环共鸣","desc":"解锁第二圈飞剑；最多 2 圈","icon":"◎"},
	"orbit_range":{"name":"轨道扩容","desc":"绕剑直径提升 20%/40%/60%/80%，每圈可容纳剑数同步增加","icon":"◌"},
	"orbit_radius":{"name":"轨道扩容","desc":"绕剑直径提升 20%/40%/60%/80%，每圈可容纳剑数同步增加","icon":"◯"},
	"scabbard_refill":{"name":"无限续杯","desc":"每 6 秒向剑匣补充 1 把飞剑；蓝/紫/金依次缩短到 5/4/3 秒","icon":"∞"},
	"spirit_rate":{"name":"剑灵疾风","desc":"飞剑频率 +25%","icon":"≫"},
	"spirit_haste":{"name":"剑灵归心","desc":"追踪飞剑冷却 -20%，最多 -80%","icon":"≪"},
	"spirit_power":{"name":"剑灵锋锐","desc":"飞剑伤害 +30%","icon":"✧"},
	"spirit_more":{"name":"剑灵分身","desc":"追踪飞剑数量 +2","icon":"✦"},
	"spirit_bounce":{"name":"轮回剑意","desc":"追踪剑弹射次数 +1","icon":"↻"},
	"impact":{"name":"震荡冲击","desc":"击退约一个小怪身位；BOSS 击退大幅减弱","icon":"➤"},
	"blade_power":{"name":"刃锋淬火","desc":"环绕剑伤害 +25%","icon":"†"},
	"blade_crit":{"name":"致命锋刃","desc":"环绕剑暴击率 +10%（暴击 1.8 倍）","icon":"✶"},
	"blade_strength":{"name":"精钢剑胚","desc":"飞剑强度上限 +35%，并回满所有飞剑","icon":"◆"},
	"hunter":{"name":"猎人","desc":"追踪飞剑命中标记目标；环绕剑命中标记目标暴击率 +10%","icon":"✶"},
	"dash_heart":{"name":"冲刺之心","desc":"冲刺冷却 -20%，最多 -80%","icon":"◇"}
}

func _ready() -> void:
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	ui_font = preload("res://assets/fonts/NotoSansSC-Bold.otf")
	build_ui()
	get_viewport().size_changed.connect(_layout_hud)
	if OS.get_cmdline_user_args().has("save_hud_layout"):
		_save_hud_layout()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("sync_hud_layout_styles"):
		_sync_hud_layout_styles()
		get_tree().quit()
		return
	_apply_hud_layout()
	fps_label = label("FPS 60", 18, Color("#9fe8ff"))
	fps_label.position = Vector2(18, 12)
	fps_label.z_index = 200
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.visible = fps_visible
	fps_label.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.04))
	fps_label.add_theme_constant_override("outline_size", 4)
	add_child(fps_label)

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

func _ensure_audio_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	apply_audio_settings()

func _audio_settings_path() -> String:
	return "user://audio_settings.cfg"

func _audio_level(bus_name: String, fallback: float) -> float:
	var cfg := ConfigFile.new()
	if cfg.load(_audio_settings_path()) == OK:
		return clampf(float(cfg.get_value("audio", bus_name.to_lower(), fallback)), 0.0, 1.0)
	return fallback

func apply_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(_audio_settings_path())
	var music := clampf(float(cfg.get_value("audio", "music", 0.8)), 0.0, 1.0)
	var sfx := clampf(float(cfg.get_value("audio", "sfx", 0.8)), 0.0, 1.0)
	for pair in [["Music", music], ["SFX", sfx]]:
		var idx := AudioServer.get_bus_index(pair[0])
		if idx >= 0:
			AudioServer.set_bus_mute(idx, float(pair[1]) <= 0.001)
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(float(pair[1]), 0.001)))

func _save_audio_settings(music: float, sfx: float) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", clampf(music, 0.0, 1.0))
	cfg.set_value("audio", "sfx", clampf(sfx, 0.0, 1.0))
	cfg.save(_audio_settings_path())

func label(text: String, size := 12, color := Color.WHITE) -> Label:
	var l := UiLabelScript.new()
	l.text = text
	l.font_px = size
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
	vitals_panel = panel
	panel.position = Vector2(536, 786)
	panel.size = Vector2(528, 98)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(panel)
	hp_bar = BarMeterScript.new()
	hp_bar.name = "HpBar"
	hp_bar.position = Vector2(16, 32)
	hp_bar.size = Vector2(496, 26)
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	# Keep the native minimum size tiny so the bar obeys the layout scene.
	hp_bar.add_theme_font_size_override("font_size", 1)
	# Colours come from BarMeter's exported properties (or the layout scene).
	panel.add_child(hp_bar)
	hp_text_label = label("生命 100/100", 13, Color("#14181B"))
	hp_text_label.name = "HpText"
	hp_text_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.55))
	hp_text_label.add_theme_constant_override("outline_size", 2)
	hp_text_label.position = Vector2(16, 35)
	hp_text_label.size = Vector2(496, 20)
	hp_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hp_text_label)
	scabbard_strip = ScabbardStripScript.new()
	scabbard_strip.name = "Scabbard"
	scabbard_strip.position = Vector2(16, 64)
	scabbard_strip.size = Vector2(496, 8)
	scabbard_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(scabbard_strip)
	dash_indicator = DashIndicatorScript.new()
	dash_indicator.name = "Dash"
	dash_indicator.position = Vector2(16, 12)
	dash_indicator.size = Vector2(496, 14)
	dash_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(dash_indicator)
	xp_bar = ProgressBar.new()
	xp_bar.position = Vector2(16, 78)
	xp_bar.size = Vector2(496, 4)
	xp_bar.max_value = 30
	xp_bar.value = 0
	xp_bar.show_percentage = false
	xp_bar.visible = false
	xp_bar.add_theme_stylebox_override("background", tex_bar(PROGRESS_BG))
	xp_bar.add_theme_stylebox_override("fill", tex_bar(BAR_GREEN))
	panel.add_child(xp_bar)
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
	boss_name_label.position = Vector2(546, 38)
	boss_name_label.size = Vector2(360, 18)
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	boss_name_label.visible = false
	add_child(boss_name_label)
	run_info_panel = Panel.new()
	run_info_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	run_info_panel.position = Vector2(330, 14)
	run_info_panel.size = Vector2(200, 46)
	run_info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	run_info_panel.visible = false
	add_child(run_info_panel)
	dungeon_label = label("", 14, Color("#F2E7CE"))
	dungeon_label.name = "Title"
	dungeon_label.position = Vector2(0, 6)
	dungeon_label.size = Vector2(200, 20)
	dungeon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dungeon_label.visible = false
	run_info_panel.add_child(dungeon_label)
	run_info_sub_label = label("", 11, Color("#9FB0AC"))
	run_info_sub_label.name = "Sub"
	run_info_sub_label.position = Vector2(0, 26)
	run_info_sub_label.size = Vector2(200, 16)
	run_info_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	run_info_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	run_info_sub_label.visible = false
	run_info_panel.add_child(run_info_sub_label)
	interact_panel = Panel.new()
	interact_panel.position = Vector2(600, 730)
	interact_panel.size = Vector2(280, 44)
	interact_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interact_panel.z_index = 60
	interact_panel.visible = false
	interact_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(interact_panel)
	interact_label = label("", 18, Color("#ffe3a2"))
	interact_label.name = "Text"
	interact_label.position = Vector2(0, 8)
	interact_label.size = Vector2(280, 28)
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interact_panel.add_child(interact_label)
	controls_panel = Panel.new()
	controls_panel.position = Vector2(14, 826)
	controls_panel.size = Vector2(430, 58)
	controls_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_panel.z_index = 60
	var controls_style := StyleBoxEmpty.new()
	controls_panel.add_theme_stylebox_override("panel", controls_style)
	add_child(controls_panel)
	var controls_label := label("WASD 移动  |  鼠标瞄准\nSPACE 冲刺   左键蓄力   E 交互   M 地图   F1 设置", 13, Color("#dbe8e2"))
	controls_label.name = "Text"
	controls_label.position = Vector2(12, 7)
	controls_label.size = Vector2(406, 44)
	controls_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	controls_label.add_theme_constant_override("shadow_offset_x", 1)
	controls_label.add_theme_constant_override("shadow_offset_y", 1)
	controls_panel.add_child(controls_label)
	rune_skill_panel = Panel.new()
	rune_skill_panel.position = Vector2(1078, 786)
	rune_skill_panel.size = Vector2(84, 98)
	rune_skill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rune_style := StyleBoxEmpty.new()
	rune_skill_panel.add_theme_stylebox_override("panel", rune_style)
	add_child(rune_skill_panel)
	var rune_icon := RuneDiamondScript.new()
	rune_icon.name = "Icon"
	rune_icon.position = Vector2(16, 4)
	rune_icon.size = Vector2(52, 52)
	rune_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rune_skill_panel.add_child(rune_icon)
	rune_cd_label = label("", 18, Color("#ffffff"))
	rune_cd_label.name = "Cooldown"
	rune_cd_label.position = Vector2(0, 28)
	rune_cd_label.size = Vector2(84, 28)
	rune_cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rune_cd_label.visible = false
	rune_cd_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rune_skill_panel.add_child(rune_cd_label)
	rune_charge_label = label("2/2", 13, Color("#bff4ff"))
	rune_charge_label.name = "Charges"
	rune_charge_label.position = Vector2(0, 62)
	rune_charge_label.size = Vector2(84, 20)
	rune_charge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rune_charge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rune_skill_panel.add_child(rune_charge_label)
	var gear_button := Button.new()
	gear_button.position = Vector2(1196, 16)
	gear_button.size = Vector2(36, 36)
	gear_button.text = "⚙"
	gear_button.flat = true
	gear_button.add_theme_font_override("font", ui_font)
	gear_button.add_theme_font_size_override("font_size", 25)
	gear_button.add_theme_color_override("font_color", Color("#e8fbff"))
	gear_button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	gear_button.add_theme_color_override("font_pressed_color", Color("#9fe8ff"))
	gear_button.focus_mode = Control.FOCUS_NONE
	gear_button.z_index = 90
	gear_button.tooltip_text = "设置（F1）"
	gear_button.visible = false
	gear_button.pressed.connect(func():
		settings_panel.visible = not settings_panel.visible
		if is_instance_valid(scheme_panel):
			scheme_panel.visible = settings_panel.visible and scheme_has_items
	)
	add_child(gear_button)
	settings_panel = Control.new()
	settings_panel.position = Vector2(1140, 16)
	settings_panel.size = Vector2(450, 868)
	settings_panel.visible = false
	settings_panel.z_index = 90
	add_child(settings_panel)
	var settings_bg := Panel.new()
	settings_bg.position = Vector2.ZERO
	settings_bg.size = settings_panel.size
	settings_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var settings_bg_style := StyleBoxFlat.new()
	settings_bg_style.bg_color = Color(0.02, 0.05, 0.06, 0.94)
	settings_bg_style.border_width_left = 2
	settings_bg_style.border_width_top = 2
	settings_bg_style.border_width_right = 2
	settings_bg_style.border_width_bottom = 2
	settings_bg_style.border_color = Color(0.45, 0.85, 0.95, 0.72)
	settings_bg_style.corner_radius_top_left = 10
	settings_bg_style.corner_radius_top_right = 10
	settings_bg_style.corner_radius_bottom_left = 10
	settings_bg_style.corner_radius_bottom_right = 10
	settings_bg.add_theme_stylebox_override("panel", settings_bg_style)
	settings_panel.add_child(settings_bg)
	var settings_title := label("设置 · F1", 18, Color("#bff4ff"))
	settings_title.position = Vector2(16, 8)
	settings_panel.add_child(settings_title)
	vfx_preview_toggle = CheckButton.new()
	vfx_preview_toggle.position = Vector2(12, 40)
	vfx_preview_toggle.size = Vector2(190, 38)
	vfx_preview_toggle.text = "特效预览"
	vfx_preview_toggle.button_pressed = false
	vfx_preview_toggle.focus_mode = Control.FOCUS_NONE
	vfx_preview_toggle.add_theme_font_override("font", ui_font)
	vfx_preview_toggle.add_theme_font_size_override("font_size", 15)
	vfx_preview_toggle.add_theme_color_override("font_color", Color("#dbe8e2"))
	vfx_preview_toggle.toggled.connect(func(on: bool):
		vfx_preview_enabled = on
		vfx_test_button.disabled = not on
		if is_instance_valid(vfx_test_button):
			vfx_test_button.modulate = Color.WHITE if on else Color(0.55, 0.60, 0.62, 0.75)
	)
	settings_panel.add_child(vfx_preview_toggle)
	vfx_test_button = Button.new()
	vfx_test_button.position = Vector2(16, 90)
	vfx_test_button.size = Vector2(180, 42)
	vfx_test_button.text = "播放下一特效"
	vfx_test_button.theme = WOOD_THEME
	vfx_test_button.add_theme_font_override("font", ui_font)
	vfx_test_button.add_theme_font_size_override("font_size", 14)
	vfx_test_button.focus_mode = Control.FOCUS_NONE
	vfx_test_button.disabled = true
	vfx_test_button.modulate = Color(0.55, 0.60, 0.62, 0.75)
	vfx_test_button.pressed.connect(func(): vfx_test_requested.emit())
	settings_panel.add_child(vfx_test_button)
	weather_toggle = CheckButton.new()
	weather_toggle.position = Vector2(12, 140)
	weather_toggle.size = Vector2(240, 38)
	weather_toggle.text = "雨天 / 积水预览"
	weather_toggle.button_pressed = false
	weather_toggle.focus_mode = Control.FOCUS_NONE
	weather_toggle.add_theme_font_override("font", ui_font)
	weather_toggle.add_theme_font_size_override("font_size", 15)
	weather_toggle.add_theme_color_override("font_color", Color("#dbe8e2"))
	weather_toggle.toggled.connect(func(on: bool):
		weather_enabled = on
		weather_toggled.emit(on)
	)
	settings_panel.add_child(weather_toggle)
	var save_weather := Button.new()
	save_weather.text = "保存方案"
	save_weather.position = Vector2(258, 141)
	save_weather.size = Vector2(96, 32)
	save_weather.theme = WOOD_THEME
	save_weather.add_theme_font_override("font", ui_font)
	save_weather.add_theme_font_size_override("font_size", 12)
	save_weather.focus_mode = Control.FOCUS_NONE
	save_weather.pressed.connect(func(): weather_save_requested.emit())
	settings_panel.add_child(save_weather)
	var apply_weather := Button.new()
	apply_weather.text = "应用方案"
	apply_weather.position = Vector2(144, 141)
	apply_weather.size = Vector2(108, 32)
	apply_weather.theme = WOOD_THEME
	apply_weather.add_theme_font_override("font", ui_font)
	apply_weather.add_theme_font_size_override("font_size", 12)
	apply_weather.focus_mode = Control.FOCUS_NONE
	apply_weather.pressed.connect(func(): weather_apply_scheme_requested.emit())
	settings_panel.add_child(apply_weather)
	var rain_title := label("雨", 14, Color("#ffd478"))
	rain_title.position = Vector2(16, 182)
	settings_panel.add_child(rain_title)
	_add_weather_slider(settings_panel, 204, "粗细", "rain_thickness", 0.01, 0.5, 0.005)
	_add_weather_slider(settings_panel, 234, "密度", "rain_density", 0.0, 1.5, 0.01)
	_add_weather_slider(settings_panel, 264, "角度", "rain_angle_degrees", -60.0, 60.0, 1.0)
	_add_weather_slider(settings_panel, 294, "长度", "rain_length", 0.2, 1.8, 0.01)
	_add_weather_slider(settings_panel, 324, "雨明度", "rain_brightness", 0.2, 3.0, 0.01)
	_add_weather_slider(settings_panel, 354, "雨速", "rain_speed", 0.2, 3.0, 0.01)
	var puddle_title := label("积水", 14, Color("#ffd478"))
	puddle_title.position = Vector2(16, 386)
	settings_panel.add_child(puddle_title)
	_add_weather_slider(settings_panel, 408, "大小", "puddle_scale", 30.0, 500.0, 1.0)
	_add_weather_slider(settings_panel, 438, "反射", "reflection_strength", 0.0, 2.0, 0.01)
	_add_weather_slider(settings_panel, 468, "形状变幻", "shape_variation", 0.0, 5.0, 0.01)
	_add_weather_slider(settings_panel, 498, "大小随机", "size_random", 0.0, 5.0, 0.01)
	_add_weather_slider(settings_panel, 528, "水明度", "puddle_brightness", 0.2, 2.0, 0.01)
	_add_weather_slider(settings_panel, 558, "水波大小", "ripple_size", 0.25, 2.5, 0.01)
	_add_weather_slider(settings_panel, 588, "雨滴涟漪", "ripple_count", 0.0, 12.0, 1.0)
	_add_weather_slider(settings_panel, 618, "深度渐变", "depth_strength", 0.0, 1.0, 0.01)
	var color_title := label("颜色", 14, Color("#ffd478"))
	color_title.position = Vector2(16, 648)
	settings_panel.add_child(color_title)
	_add_color_picker(settings_panel, 670, "雨色", "rain_color")
	_add_color_picker(settings_panel, 698, "水色", "water_color")
	_add_color_picker(settings_panel, 726, "边缘色", "rim_color")
	var post_title := label("场景调色", 14, Color("#ffd478"))
	post_title.position = Vector2(16, 754)
	settings_panel.add_child(post_title)
	_add_post_slider(settings_panel, 776, "亮度", "brightness", 0.5, 1.8, 0.01)
	_add_post_slider(settings_panel, 804, "对比", "contrast", 0.5, 1.8, 0.01)
	_add_post_slider(settings_panel, 832, "饱和", "saturation", 0.0, 1.8, 0.01)
	_add_post_slider(settings_panel, 860, "色相", "hue_shift", -180.0, 180.0, 1.0)
	_add_post_slider(settings_panel, 888, "暗角", "vignette", 0.0, 1.0, 0.01)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2.ZERO
	scroll.size = settings_panel.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	settings_panel.add_child(scroll)
	var content := Control.new()
	content.custom_minimum_size = Vector2(430, 1000)
	content.size = Vector2(430, 1000)
	scroll.add_child(content)
	for child in settings_panel.get_children():
		if child == settings_bg or child == scroll:
			continue
		settings_panel.remove_child(child)
		content.add_child(child)
	scheme_panel = Panel.new()
	scheme_panel.position = Vector2(936, 16)
	scheme_panel.size = Vector2(192, 868)
	scheme_panel.visible = false
	scheme_panel.z_index = 91
	var scheme_style := StyleBoxFlat.new()
	scheme_style.bg_color = Color(0.02, 0.045, 0.055, 0.96)
	scheme_style.border_width_left = 1
	scheme_style.border_width_top = 1
	scheme_style.border_width_right = 1
	scheme_style.border_width_bottom = 1
	scheme_style.border_color = Color(0.45, 0.85, 0.95, 0.5)
	scheme_style.corner_radius_top_left = 8
	scheme_style.corner_radius_top_right = 8
	scheme_style.corner_radius_bottom_left = 8
	scheme_style.corner_radius_bottom_right = 8
	scheme_panel.add_theme_stylebox_override("panel", scheme_style)
	add_child(scheme_panel)
	var scheme_title := label("自定义方案", 15, Color("#bff4ff"))
	scheme_title.position = Vector2(12, 10)
	scheme_title.size = Vector2(168, 24)
	scheme_panel.add_child(scheme_title)
	var scheme_hint := label("点击切换已保存方案", 11, Color("#8fa9aa"))
	scheme_hint.position = Vector2(12, 32)
	scheme_hint.size = Vector2(168, 18)
	scheme_panel.add_child(scheme_hint)
	scheme_list = VBoxContainer.new()
	scheme_list.position = Vector2(8, 58)
	scheme_list.size = Vector2(176, 732)
	scheme_list.add_theme_constant_override("separation", 6)
	scheme_panel.add_child(scheme_list)
	scheme_delete_button = Button.new()
	scheme_delete_button.text = "删除选中方案"
	scheme_delete_button.position = Vector2(8, 806)
	scheme_delete_button.size = Vector2(176, 40)
	scheme_delete_button.theme = WOOD_THEME
	scheme_delete_button.add_theme_font_override("font", ui_font)
	scheme_delete_button.add_theme_font_size_override("font_size", 13)
	scheme_delete_button.focus_mode = Control.FOCUS_NONE
	scheme_delete_button.disabled = true
	scheme_delete_button.pressed.connect(func():
		if scheme_active_index >= 0:
			weather_scheme_delete_requested.emit(scheme_active_index)
	)
	scheme_panel.add_child(scheme_delete_button)
	if is_instance_valid(settings_panel):
		settings_panel.visibility_changed.connect(func():
			if is_instance_valid(scheme_panel):
				scheme_panel.visible = scheme_has_items and settings_panel.visible
		)
	bag_root = Control.new()
	bag_root.position = Vector2(1150, 12)
	bag_root.size = Vector2(424, 40)
	bag_root.visible = false
	add_child(bag_root)
	var bag_plate := Panel.new()
	bag_plate.position = Vector2(-12, -6)
	bag_plate.size = Vector2(432, 46)
	bag_plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	bag_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag_root.add_child(bag_plate)
	var gold_icon := TextureRect.new()
	gold_icon.texture = ICON_COIN
	gold_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_icon.position = Vector2(0, 4)
	gold_icon.size = Vector2(24, 24)
	bag_root.add_child(gold_icon)
	bag_gold_label = label("0", 15, Color("#ffd36b"))
	bag_gold_label.name = "Gold"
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
		slot_label.name = "Mat%d" % (i + 1)
		slot_label.position = Vector2(ix + 36, 6)
		slot_label.size = Vector2(44, 24)
		bag_root.add_child(slot_label)
		bag_slots.append(slot_label)
	boss_bar = BarMeterScript.new()
	boss_bar.position = Vector2(546, 18)
	boss_bar.size = Vector2(528, 14)
	boss_bar.show_percentage = false
	boss_bar.add_theme_font_size_override("font_size", 1)
	boss_bar.visible = false
	boss_bar.corner_radius = 3
	add_child(boss_bar)
	boss_rage_root = Control.new()
	boss_rage_root.name = "BossRage"
	boss_rage_root.position = Vector2(546, 34)
	boss_rage_root.size = Vector2(264, 4)
	boss_rage_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_rage_root)
	boss_rage_bg = ColorRect.new()
	boss_rage_bg.position = Vector2.ZERO
	boss_rage_bg.size = Vector2(264, 4)
	boss_rage_bg.color = Color(0.0, 0.0, 0.0, 0.45)
	boss_rage_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_rage_bg.visible = false
	boss_rage_root.add_child(boss_rage_bg)
	boss_rage_bar = ColorRect.new()
	boss_rage_bar.position = Vector2.ZERO
	boss_rage_bar.size = Vector2(0, 4)
	boss_rage_bar.color = Color(1.0, 1.0, 1.0, 0.95)
	boss_rage_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_rage_bar.visible = false
	boss_rage_root.add_child(boss_rage_bar)
	boss_hp_label = label("0/0", 12, Color("#14181B"))
	boss_hp_label.name = "BossHp"
	boss_hp_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.5))
	boss_hp_label.add_theme_constant_override("outline_size", 2)
	boss_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boss_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_hp_label.visible = false
	add_child(boss_hp_label)
	map_frame = Panel.new()
	map_frame.position = Vector2(1452, 10)
	map_frame.size = Vector2(136, 142)
	map_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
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
	dungeon_map.size = Vector2(300, 220)
	dungeon_map.player = player
	dungeon_map.font = ui_font
	dungeon_map.visible = false
	add_child(dungeon_map)
	talent_button = Button.new()
	talent_button.position = Vector2(1432, 813)
	talent_button.size = Vector2(48, 48)
	talent_button.theme = null
	talent_button.z_index = 80
	talent_button.tooltip_text = "已获天赋"
	UiKit.dress_icon_button(talent_button, Color("#7FE6B0"))
	var talent_icon := TextureRect.new()
	talent_icon.name = "Icon"
	talent_icon.texture = ICON_STAR
	talent_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	talent_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	talent_icon.position = Vector2(12, 12)
	talent_icon.size = Vector2(24, 24)
	talent_icon.modulate = Color("#7FE6B0")
	talent_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	talent_button.add_child(talent_icon)
	talent_button.mouse_entered.connect(func(): talent_icon.modulate = Color.WHITE)
	talent_button.mouse_exited.connect(func(): talent_icon.modulate = Color("#7FE6B0"))
	talent_button.add_theme_font_override("font", ui_font)
	talent_button.pressed.connect(func(): talent_book_requested.emit())
	add_child(talent_button)
	_build_talent_book()
	update_minimap_refs()
	_track_layout([
		["Vitals", vitals_panel],
		["Rune", rune_skill_panel],
		["RunInfo", run_info_panel],
		["BossBar", boss_bar],
		["BossName", boss_name_label],
		["BossHp", boss_hp_label],
		["BossRage", boss_rage_root],
		["Currency", bag_root],
		["Controls", controls_panel],
		["Interact", interact_panel],
		["MapFrame", map_frame],
		["Talent", talent_button],
	])
	_layout_hud()

## Single source of truth for the persistent HUD geometry.
## Bottom row (left to right): rune skill | vitals card | talent button, all
## sharing one bottom margin and one height. Top row (left to right): minimap |
## run info | boss bar | currency, all sharing one top margin.
func _layout_hud() -> void:
	if layout_override:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 320.0 or vp.y < 240.0:
		return
	var margin := 16.0
	var bottom := vp.y - margin
	var card_h := 88.0
	var card_w := 528.0
	var rune_w := 84.0
	var gap := 12.0
	var btn_w := 48.0
	var btn_h := 48.0
	var total := rune_w + gap + card_w + gap + btn_w
	var left := floorf((vp.x - total) * 0.5)
	if is_instance_valid(rune_skill_panel):
		rune_skill_panel.position = Vector2(left, bottom - card_h)
		rune_skill_panel.size = Vector2(rune_w, card_h)
	if is_instance_valid(vitals_panel):
		vitals_panel.position = Vector2(left + rune_w + gap, bottom - card_h)
		vitals_panel.size = Vector2(card_w, card_h)
	if is_instance_valid(talent_button):
		talent_button.position = Vector2(left + rune_w + gap + card_w + gap, bottom - card_h + (card_h - btn_h) * 0.5)
	if is_instance_valid(controls_panel):
		controls_panel.position = Vector2(margin, bottom - controls_panel.size.y)
	# --- top row ---
	var top := 14.0
	var map_top := 56.0
	if is_instance_valid(map_frame):
		map_frame.position = Vector2(margin, map_top)
	if is_instance_valid(minimap) and is_instance_valid(map_frame):
		minimap.position = Vector2(map_frame.position.x + 5.0, map_top + 5.0)
	if is_instance_valid(dungeon_map):
		dungeon_map.position = Vector2(margin - 2.0, map_top)
	var info_x := margin
	if is_instance_valid(dungeon_map) and dungeon_map.visible:
		info_x = dungeon_map.position.x + dungeon_map.size.x + 12.0
	elif is_instance_valid(map_frame):
		info_x = map_frame.position.x + map_frame.size.x + 16.0
	if is_instance_valid(run_info_panel):
		run_info_panel.position = Vector2(info_x, top)
	var boss_x := info_x + (run_info_panel.size.x if is_instance_valid(run_info_panel) else 200.0) + 16.0
	var boss_w := vp.x - 26.0 - 424.0 - 16.0 - boss_x
	if boss_w < 240.0:
		boss_w = 240.0
	if is_instance_valid(boss_bar):
		boss_bar.position = Vector2(boss_x, top)
		boss_bar.size = Vector2(boss_w, 14.0)
	if is_instance_valid(boss_name_label):
		boss_name_label.position = Vector2(boss_x, top + 18.0)
		boss_name_label.size = Vector2(boss_w, 18.0)
	if is_instance_valid(boss_rage_root):
		boss_rage_root.position = Vector2(boss_x, top + 34.0)
		boss_rage_root.size = Vector2(boss_w, 4.0)
	if is_instance_valid(bag_root):
		bag_root.position = Vector2(vp.x - 26.0 - bag_root.size.x, top + 6.0)
	if is_instance_valid(interact_panel):
		interact_panel.position = Vector2((vp.x - interact_panel.size.x) * 0.5, bottom - card_h - 56.0)

# --- Editable layout -------------------------------------------------------
# The persistent HUD is still assembled in code, but every top level block is
# registered here so the geometry can live in an ordinary Godot scene that you
# can open, drag, resize and stretch in the 2D editor. Save that scene and the
# HUD adopts it on the next launch (`-- ignore_hud_layout` bypasses it, and
# `-- save_hud_layout` re-dumps the current geometry).
const HUD_LAYOUT_PATH := "res://ui/hud_layout.tscn"
var layout_roots: Array = []
var layout_override := false


func _track_layout(entries: Array) -> void:
	for entry in entries:
		var key: String = entry[0]
		var node = entry[1]
		if is_instance_valid(node) and node is Control:
			node.name = key
			layout_roots.append(node)


func _apply_hud_layout() -> void:
	if OS.get_cmdline_user_args().has("ignore_hud_layout"):
		return
	if not ResourceLoader.exists(HUD_LAYOUT_PATH):
		return
	var packed: PackedScene = load(HUD_LAYOUT_PATH)
	if packed == null:
		return
	var root := packed.instantiate()
	for node in layout_roots:
		var src := root.get_node_or_null(NodePath(node.name))
		if src is Control:
			_copy_layout(src, node)
	# The scene's BossHp text doubles as the label template ("生命值 1730/2400").
	var boss_src := root.get_node_or_null(NodePath("BossHp"))
	if boss_src is Label and not str(boss_src.text).is_empty():
		boss_hp_template = str(boss_src.text)
	root.queue_free()
	layout_override = true
	_pin_map_widgets()


## One editable map block (MapFrame) drives both map widgets.
func _pin_map_widgets() -> void:
	if not is_instance_valid(map_frame):
		return
	if is_instance_valid(minimap):
		minimap.position = map_frame.position + Vector2(5, 5)
		minimap.size = Vector2(maxf(40.0, map_frame.size.x - 10.0), maxf(40.0, map_frame.size.y - 10.0))
	if is_instance_valid(dungeon_map):
		dungeon_map.position = map_frame.position + Vector2(2, 2)
		dungeon_map.size = Vector2(maxf(60.0, map_frame.size.x - 4.0), maxf(60.0, map_frame.size.y - 4.0))


func _copy_layout(src: Node, dst: Node) -> void:
	if src is Control and dst is Control:
		dst.position = src.position
		dst.size = src.size
		dst.scale = src.scale
		# Colours and styleboxes live in the layout scene too, so editing a bar's
		# colour in the 2D editor changes it in game.
		_copy_style_node(src, dst)
	# Text: size, outline and colours are all edited through the Label's theme
	# overrides in the inspector, and they are applied here at boot.
	if src is Label and dst is Label:
		if src.has_theme_font_size_override("font_size"):
			dst.add_theme_font_size_override("font_size", src.get_theme_font_size("font_size"))
		if src.has_theme_constant_override("outline_size"):
			dst.add_theme_constant_override("outline_size", src.get_theme_constant("outline_size"))
		if src.has_theme_color_override("font_outline_color"):
			dst.add_theme_color_override("font_outline_color", src.get_theme_color("font_outline_color"))
		if src.has_theme_color_override("font_color"):
			dst.add_theme_color_override("font_color", src.get_theme_color("font_color"))
		if src.has_theme_color_override("font_shadow_color"):
			dst.add_theme_color_override("font_shadow_color", src.get_theme_color("font_shadow_color"))
	for child in src.get_children():
		var match_node := dst.get_node_or_null(NodePath(str(child.name)))
		if match_node:
			_copy_layout(child, match_node)


func _save_hud_layout() -> void:
	var merge := OS.get_cmdline_user_args().has("merge_hud_layout")
	# Never clobber a layout that was tuned in the editor: re-dumping requires the
	# explicit force_hud_layout flag, or merge_hud_layout to keep the geometry.
	if ResourceLoader.exists(HUD_LAYOUT_PATH) and not OS.get_cmdline_user_args().has("force_hud_layout") and not merge:
		print("HUD_LAYOUT_EXISTS path=%s (add force_hud_layout to overwrite)" % HUD_LAYOUT_PATH)
		return
	var old_root: Node = null
	if merge and ResourceLoader.exists(HUD_LAYOUT_PATH):
		var old_packed: PackedScene = load(HUD_LAYOUT_PATH)
		if old_packed != null:
			old_root = old_packed.instantiate()
	var root := Control.new()
	root.name = "HudLayout"
	root.size = get_viewport().get_visible_rect().size
	for node in layout_roots:
		var copy: Node = node.duplicate()
		root.add_child(copy)
		_prepare_layout_copy(copy)
		if old_root != null:
			var prev := old_root.get_node_or_null(NodePath(str(copy.name)))
			if prev != null:
				_copy_layout(prev, copy)
		copy.owner = root
		_set_owner_recursive(copy, root)
	if old_root != null:
		old_root.queue_free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ui"))
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, HUD_LAYOUT_PATH)
	print("HUD_LAYOUT_SAVED path=%s err=%d nodes=%d merged=%s" % [HUD_LAYOUT_PATH, err, layout_roots.size(), str(merge)])


## The dumped scene is a layout template: make every block visible and give empty
## labels a placeholder so nothing is invisible in the 2D editor.
## Sample text written into the layout template so empty labels are readable in
## the 2D editor instead of showing up as a bare dash.
const LAYOUT_SAMPLES := {
	"Title": "第 1 关 · 小关",
	"Sub": "历练 00:24 · 天赋 ×2",
	"BossName": "守关 BOSS",
	"HpText": "生命 200/200",
	"Cooldown": "0.8s",
	"Charges": "2/2",
	"Text": "按 E 交互",
}


func _prepare_layout_copy(node: Node) -> void:
	var auto_named := str(node.name).begins_with("_")
	if node is CanvasItem:
		if not auto_named:
			node.visible = true
		node.modulate = Color.WHITE
	if node is Label and not auto_named:
		if LAYOUT_SAMPLES.has(str(node.name)):
			node.text = str(LAYOUT_SAMPLES[str(node.name)])
		elif str(node.text).is_empty():
			node.text = "—"
	if node is ProgressBar and node.value <= 0.0:
		node.value = node.max_value
	# The minimap blocks paint themselves at runtime, so tag them in the template.
	if str(node.name) in ["MapFrame", "Minimap", "DungeonMap"] and node.get_child_count() == 0:
		var tag := Label.new()
		tag.name = "Tag"
		tag.text = "小地图·关卡" if str(node.name) == "DungeonMap" else "小地图"
		tag.position = Vector2(8, 30 if str(node.name) == "DungeonMap" else 6)
		tag.add_theme_font_size_override("font_size", 12)
		tag.add_theme_color_override("font_color", Color(0.8, 0.9, 0.9, 0.85))
		node.add_child(tag)
	for child in node.get_children():
		_prepare_layout_copy(child)


func _set_owner_recursive(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_set_owner_recursive(child, owner_node)

func _bar_box(color: Color, radius: int, border := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	# Bars must not carry content margins, otherwise ProgressBar grows past the
	# size stored in the layout scene.
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = 0.0
	s.content_margin_right = 0.0
	s.content_margin_top = 0.0
	s.content_margin_bottom = 0.0
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(1)
	return s


## Writes the current runtime styles (bar colours, widget colours) into the layout
## scene without touching any node position or size, so the 2D editor preview and
## the game agree.
func _sync_hud_layout_styles() -> void:
	if not ResourceLoader.exists(HUD_LAYOUT_PATH):
		print("HUD_LAYOUT_MISSING path=%s" % HUD_LAYOUT_PATH)
		return
	var packed: PackedScene = load(HUD_LAYOUT_PATH)
	if packed == null:
		return
	var root := packed.instantiate()
	for node in layout_roots:
		var target := root.get_node_or_null(NodePath(str(node.name)))
		if target is Control:
			_copy_style(node, target)
	var out := PackedScene.new()
	var err := out.pack(root)
	if err == OK:
		err = ResourceSaver.save(out, HUD_LAYOUT_PATH)
	print("HUD_LAYOUT_STYLES_SYNCED path=%s err=%d" % [HUD_LAYOUT_PATH, err])


## Copies only look-and-feel: styleboxes and the exported tuning properties of the
## widgets (bar colours, text size, outline...).
const COPIED_LOOK_PROPS := [
	"fill_color", "base_color", "edge_color", "corner_radius",
	"energy_color", "track_color", "outward_color",
	"cell_color", "empty_color", "empty_border",
	"font_px", "outline_px", "outline_tint", "shadow_tint", "auto_fit_height",
]


func _copy_style_node(src: Node, dst: Node) -> void:
	if not (src is Control and dst is Control):
		return
	for style_name in ["panel", "background", "fill"]:
		if src.has_theme_stylebox_override(style_name):
			dst.add_theme_stylebox_override(style_name, src.get_theme_stylebox(style_name))
	for prop_name in COPIED_LOOK_PROPS:
		if prop_name in src and prop_name in dst:
			dst.set(prop_name, src.get(prop_name))


func _copy_style(src: Node, dst: Node) -> void:
	_copy_style_node(src, dst)
	for child in src.get_children():
		var match_node := dst.get_node_or_null(NodePath(str(child.name)))
		if match_node:
			_copy_style(child, match_node)

func setup_dungeon_map(path_points: PackedVector2Array, mini_points: Array, final_point: Vector2, stage: int, level_size := "40 × 60", is_big := false, mask: Node2D = null) -> void:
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
		dungeon_map.mask = mask
		dungeon_map.rebuild_terrain()
		dungeon_map.queue_redraw()

func update_minimap_refs() -> void:
	if is_instance_valid(minimap):
		minimap.world = world
		minimap.player = player
		minimap.queue_redraw()
	if is_instance_valid(dungeon_map):
		dungeon_map.player = player

func set_scabbard(stored: int, capacity: int) -> void:
	if is_instance_valid(scabbard_strip):
		scabbard_strip.stored = stored
		scabbard_strip.capacity = capacity
		scabbard_strip.queue_redraw()

func apply_weather_default(data: Dictionary) -> void:
	weather_enabled = bool(data.get("enabled", false))
	if is_instance_valid(weather_toggle):
		weather_toggle.set_pressed_no_signal(weather_enabled)
	var params: Dictionary = data.get("params", {})
	for key in params.keys():
		var value := float(params[key])
		weather_params[key] = value
		var slider: HSlider = weather_sliders.get(key)
		if is_instance_valid(slider):
			slider.set_value_no_signal(value)
			var value_label: Label = weather_value_labels.get(key)
			if is_instance_valid(value_label):
				value_label.text = "%.2f" % value
	var colors: Dictionary = data.get("colors", {})
	for key in colors.keys():
		weather_colors[key] = colors[key]
		var picker: ColorPickerButton = weather_color_pickers.get(key)
		if is_instance_valid(picker):
			picker.color = colors[key]
	var post: Dictionary = data.get("post", {})
	for key in post.keys():
		if str(key) == "vignette":
			# Screen vignette is a global gameplay default, not a weather-scheme parameter.
			continue
		var value := float(post[key])
		post_params[key] = value
		var slider: HSlider = post_sliders.get(key)
		if is_instance_valid(slider):
			slider.set_value_no_signal(value)
			var value_label: Label = post_value_labels.get(key)
			if is_instance_valid(value_label):
				value_label.text = "%.2f" % value

func _add_weather_slider(parent: Control, y: float, text: String, param: String, min_value: float, max_value: float, step: float) -> void:
	var name_label := label(text, 12, Color("#dbe8e2"))
	name_label.position = Vector2(16, y + 1)
	name_label.size = Vector2(96, 22)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(name_label)
	var slider := HSlider.new()
	slider.position = Vector2(112, y - 2)
	slider.size = Vector2(250, 26)
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = float(weather_params.get(param, min_value))
	slider.focus_mode = Control.FOCUS_NONE
	parent.add_child(slider)
	var value_label := label("%.2f" % slider.value, 10, Color("#9fe8ff"))
	value_label.position = Vector2(368, y + 2)
	value_label.size = Vector2(54, 20)
	parent.add_child(value_label)
	slider.value_changed.connect(func(value: float):
		weather_params[param] = value
		value_label.text = "%.2f" % value
		weather_param_changed.emit(param, value)
	)
	weather_sliders[param] = slider
	weather_value_labels[param] = value_label

func _add_color_picker(parent: Control, y: float, text: String, param: String) -> void:
	var name_label := label(text, 12, Color("#dbe8e2"))
	name_label.position = Vector2(16, y + 2)
	name_label.size = Vector2(96, 22)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(name_label)
	var picker := ColorPickerButton.new()
	picker.position = Vector2(112, y)
	picker.size = Vector2(250, 26)
	picker.color = weather_colors.get(param, Color.WHITE)
	picker.focus_mode = Control.FOCUS_NONE
	picker.color_changed.connect(func(color: Color):
		weather_colors[param] = color
		weather_color_changed.emit(param, color)
	)
	weather_color_pickers[param] = picker
	parent.add_child(picker)

func _add_post_slider(parent: Control, y: float, text: String, param: String, min_value: float, max_value: float, step: float) -> void:
	var name_label := label(text, 12, Color("#dbe8e2"))
	name_label.position = Vector2(16, y + 1)
	name_label.size = Vector2(96, 22)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(name_label)
	var slider := HSlider.new()
	slider.position = Vector2(112, y - 2)
	slider.size = Vector2(250, 26)
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = float(post_params.get(param, 1.0))
	slider.focus_mode = Control.FOCUS_NONE
	parent.add_child(slider)
	var value_label := label("%.2f" % slider.value, 10, Color("#9fe8ff"))
	value_label.position = Vector2(368, y + 2)
	value_label.size = Vector2(54, 20)
	parent.add_child(value_label)
	slider.value_changed.connect(func(value: float):
		post_params[param] = value
		value_label.text = "%.2f" % value
		post_process_changed.emit(param, value)
	)
	post_sliders[param] = slider
	post_value_labels[param] = value_label

func _build_talent_book() -> void:
	talent_book = Control.new()
	talent_book.position = Vector2.ZERO
	talent_book.size = Vector2(1600, 900)
	talent_book.z_index = 120
	talent_book.visible = false
	add_child(talent_book)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.03, 0.62)
	dim.position = Vector2.ZERO
	dim.size = Vector2(1600, 900)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	talent_book.add_child(dim)
	var box := Panel.new()
	box.position = Vector2(430, 130)
	box.size = Vector2(740, 640)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.05, 0.06, 0.97)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.45, 0.85, 0.95, 0.72)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	box.add_theme_stylebox_override("panel", style)
	talent_book.add_child(box)
	var title := label("已获天赋", 26, Color("#bff4ff"))
	title.position = Vector2(28, 16)
	box.add_child(title)
	var close := Button.new()
	close.text = "×"
	close.position = Vector2(684, 12)
	close.size = Vector2(40, 40)
	close.theme = WOOD_THEME
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_override("font", ui_font)
	close.add_theme_font_size_override("font_size", 24)
	close.add_theme_color_override("font_color", Color("#cfe7e2"))
	close.add_theme_color_override("font_hover_color", Color("#ffd478"))
	close.pressed.connect(func(): talent_book.visible = false)
	box.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(26, 68)
	scroll.size = Vector2(688, 548)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	talent_book_list = VBoxContainer.new()
	talent_book_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talent_book_list.add_theme_constant_override("separation", 10)
	scroll.add_child(talent_book_list)

func show_talent_book(ids: Array, qualities: Array) -> void:
	if not is_instance_valid(talent_book):
		return
	for child in talent_book_list.get_children():
		child.queue_free()
	var counts: Dictionary = {}
	for i in mini(ids.size(), qualities.size()):
		var key := "%s|%d" % [str(ids[i]), int(qualities[i])]
		counts[key] = int(counts.get(key, 0)) + 1
	var keys := counts.keys()
	keys.sort()
	if keys.is_empty():
		var empty := label("本局还没有获得天赋。", 17, Color("#a9b8b5"))
		empty.custom_minimum_size = Vector2(650, 44)
		talent_book_list.add_child(empty)
	else:
		for key in keys:
			var parts := str(key).split("|")
			var id := parts[0]
			var quality := int(parts[1])
			var count := int(counts[key])
			var data: Dictionary = upgrade_data.get(id, {})
			var qcolor: Color = QUALITY_COLORS.get(quality, Color.WHITE)
			var line := label("%s · %s  ×%d\n%s" % [str(data.get("name", id)), str(QUALITY_NAMES.get(quality, "?")), count, talent_desc(id, quality)], 15, qcolor)
			line.custom_minimum_size = Vector2(650, 58)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			talent_book_list.add_child(line)
	talent_book.visible = true

func _process(delta: float) -> void:
	if not is_instance_valid(fps_label) or not fps_label.visible:
		return
	fps_worst_ms = maxf(fps_worst_ms, delta * 1000.0)
	fps_refresh_timer -= delta
	if fps_refresh_timer <= 0.0:
		fps_refresh_timer = 0.20
		var fps := Engine.get_frames_per_second()
		fps_label.text = "FPS %d  %.1fms" % [fps, fps_worst_ms]
		fps_label.add_theme_color_override("font_color", Color("#ffb066") if fps_worst_ms > 25.0 else Color("#9fe8ff"))
		fps_worst_ms = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_F2 or event.physical_keycode == KEY_F2):
		fps_visible = not fps_visible
		if is_instance_valid(fps_label):
			fps_label.visible = fps_visible
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_F1 or event.physical_keycode == KEY_F1):
		if is_instance_valid(settings_panel):
			settings_panel.visible = not settings_panel.visible
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(talent_book) and talent_book.visible and event.is_action_pressed("ui_cancel"):
		talent_book.visible = false
		get_viewport().set_input_as_handled()
		return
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

func enable_fog() -> void:
	if is_instance_valid(fog_of_war):
		return
	fog_of_war = FogOfWarScript.new()
	add_child(fog_of_war)
	move_child(fog_of_war, 0)
	fog_of_war.setup(player)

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
	if is_instance_valid(run_info_panel):
		run_info_panel.visible = true
	var sec := int(seconds)
	var title := "第 %d 关 · %s" % [level, "大关" if is_big else "小关"]
	var sub := "历练 %02d:%02d · 天赋 ×%d" % [sec / 60, sec % 60, talents]
	if portal_open:
		title = "第 %d 关 · 传送门开启" % level
		sub = "按 E 进入下一关"
		dungeon_label.add_theme_color_override("font_color", Color("#8fe8ff"))
	elif final_boss:
		title = "第 %d 关 · BOSS 战" % level
		sub = "击破后开启传送门"
		dungeon_label.add_theme_color_override("font_color", Color("#ff9a62"))
	dungeon_label.text = title
	if is_instance_valid(run_info_sub_label):
		run_info_sub_label.visible = true
		run_info_sub_label.text = sub

func set_competitive_status(seconds: float, rivals: int, zone_radius: float, zone_damage: float, zone_center: Vector2, zone_started: bool, countdown: float) -> void:
	if not is_instance_valid(dungeon_label):
		return
	dungeon_label.visible = true
	if is_instance_valid(run_info_panel):
		run_info_panel.visible = true
	var sec := int(seconds)
	dungeon_label.text = "竞技模式 · 剩余 %d" % rivals
	if is_instance_valid(run_info_sub_label):
		run_info_sub_label.visible = true
		if not zone_started:
			run_info_sub_label.text = "%02d:%02d · %.0f 秒后缩圈" % [sec / 60, sec % 60, countdown]
		else:
			run_info_sub_label.text = "%02d:%02d · 圈外伤害 %.0f" % [sec / 60, sec % 60, zone_damage]
	dungeon_label.add_theme_color_override("font_color", Color("#ffcf7a"))
	if is_instance_valid(dungeon_map):
		dungeon_map.safe_center = zone_center
		dungeon_map.safe_radius = zone_radius
		dungeon_map.show_safe_zone = true
		dungeon_map.queue_redraw()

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

func set_cooldowns(dash: float, ability: float) -> void:
	if is_instance_valid(dash_indicator):
		dash_indicator.ratio = clampf(dash, 0.0, 1.0)
		var charges := 1
		var charge_max := 1
		if is_instance_valid(player):
			charges = player.dash_charges
			charge_max = player.get_dash_max_charges()
		dash_indicator.charges = charges
		dash_indicator.charge_max = charge_max
		dash_indicator.queue_redraw()
	if is_instance_valid(ability_bar):
		ability_bar.value = ability

func set_rune_skill(charges: int, max_charges: int, recharge: float) -> void:
	if not is_instance_valid(rune_charge_label):
		return
	rune_charge_label.text = "%d/%d" % [charges, max_charges]
	rune_charge_label.add_theme_color_override("font_color", Color("#bff4ff") if charges > 0 else Color("#ff9a8a"))
	if is_instance_valid(rune_cd_label):
		var show_cd := charges < max_charges and recharge > 0.0
		rune_cd_label.visible = show_cd
		rune_cd_label.text = "%.1fs" % recharge if show_cd else ""
	if is_instance_valid(rune_skill_panel):
		rune_skill_panel.modulate = Color.WHITE if charges > 0 else Color(0.72, 0.72, 0.72)

func set_weather_schemes(schemes: Array, active_index := -1) -> void:
	if not is_instance_valid(scheme_panel) or not is_instance_valid(scheme_list):
		return
	for child in scheme_list.get_children():
		child.queue_free()
	for i in schemes.size():
		var entry = schemes[i]
		var title := "方案%d" % (i + 1)
		if entry is Dictionary and entry.has("name"):
			title = str(entry["name"])
		var btn := Button.new()
		btn.text = title
		btn.custom_minimum_size = Vector2(176, 34)
		btn.theme = WOOD_THEME
		btn.add_theme_font_override("font", ui_font)
		btn.add_theme_font_size_override("font_size", 13)
		btn.focus_mode = Control.FOCUS_NONE
		if i == active_index:
			btn.modulate = Color(1.0, 0.86, 0.52, 1.0)
		btn.pressed.connect(func(): weather_scheme_selected.emit(i))
		scheme_list.add_child(btn)
	scheme_has_items = not schemes.is_empty()
	if active_index >= 0 and active_index < schemes.size():
		scheme_active_index = active_index
	else:
		scheme_active_index = 0 if not schemes.is_empty() else -1
	if is_instance_valid(scheme_delete_button):
		scheme_delete_button.disabled = scheme_active_index < 0
	scheme_panel.visible = scheme_has_items and is_instance_valid(settings_panel) and settings_panel.visible


func set_boss_rage(ratio: float) -> void:
	if not is_instance_valid(boss_rage_bg) or not is_instance_valid(boss_rage_bar):
		return
	var shown := boss_bar.visible
	boss_rage_bg.visible = shown
	boss_rage_bar.visible = shown
	boss_rage_bg.position = Vector2.ZERO
	boss_rage_bg.size = boss_rage_root.size
	boss_rage_bar.position = Vector2.ZERO
	boss_rage_bar.size = Vector2(boss_rage_root.size.x * clampf(ratio, 0.0, 1.0), boss_rage_root.size.y)


func show_boss(current: float, maximum: float) -> void:
	boss_bar.visible = true
	boss_bar.max_value = maximum
	boss_bar.value = current
	boss_name_label.visible = true
	if is_instance_valid(boss_hp_label):
		boss_hp_label.visible = true
		boss_hp_label.text = _format_boss_hp(current, maximum)
		if not layout_override:
			boss_hp_label.position = boss_bar.position
			boss_hp_label.size = boss_bar.size

func set_boss_name(text: String) -> void:
	boss_name_label.text = text


## Keeps whatever prefix the layout scene put in the BossHp label, e.g.
## "生命值 1730/2400" becomes "生命值 <cur>/<max>". {cur}/{max} work too.
func _format_boss_hp(current: float, maximum: float) -> String:
	var cur := str(int(current))
	var mx := str(int(maximum))
	if boss_hp_template.contains("{cur}") or boss_hp_template.contains("{max}"):
		return boss_hp_template.replace("{cur}", cur).replace("{max}", mx)
	var prefix := ""
	for i in boss_hp_template.length():
		var ch := boss_hp_template[i]
		if ch.is_valid_int() or ch == "/":
			continue
		prefix += ch
	return "%s%s/%s" % [prefix, cur, mx]

func hide_boss() -> void:
	if is_instance_valid(boss_rage_bg):
		boss_rage_bg.visible = false
	if is_instance_valid(boss_rage_bar):
		boss_rage_bar.visible = false
	boss_bar.visible = false
	boss_name_label.visible = false
	if is_instance_valid(boss_hp_label):
		boss_hp_label.visible = false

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
		var name_label := label("%s · %s" % [str(data["name"]), QUALITY_NAMES.get(power, "?")], 30, quality_color)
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
		"agility", "swift", "dash_distance", "dash_charge", "dash_light", "wind_talent", "rune_pierce", "rune_shock":
			return Color("#7fd8ff")
		"spirit_rate", "spirit_power", "spirit_double", "spirit_thunder", "spirit_haste", "thunder_talent", "crit_thunder", "chain_lightning", "lightning_amp", "rune_thunder":
			return Color("#b49bff")
		"flame_talent", "burn", "power", "multishot", "multi_fan", "multi_storm", "multi_precise", "pierce", "death_explosion":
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
		"agility", "swift", "dash_distance", "dash_charge", "dash_light", "wind_talent", "rune_pierce", "rune_shock":
			return ICON_PLAY
		"blade_crit", "crit_thunder", "death_explosion":
			return ICON_STAR
		"spirit_rate", "spirit_power", "spirit_double", "spirit_bounce", "spirit_haste", "spirit_thunder", "thunder_talent", "thunder_bounce", "thunder_power", "poison_thunder", "chain_lightning", "lightning_amp", "rune_thunder":
			return ICON_GEM
		"impact", "blade_strength":
			return ICON_SHIELD
		_:
			return ICON_IRON

func talent_desc(id: String, power: int) -> String:
	var q := maxi(1, power)
	match id:
		"rapid":
			return "射速 +%d%%，环绕剑转速 +%d%%" % [24 * q, 8 * q]
		"power":
			return "伤害 +%d%%" % (28 * q)
		"blade_power":
			return "环绕剑伤害 +%d%%" % (25 * q)
		"blade_crit":
			return "环绕剑暴击率 +%d%%（上限 60%%）" % (10 * q)
		"blade_strength":
			return "飞剑强度上限 +%d%%" % (35 * q)
		"vitality":
			return "最大生命 +%d，并恢复等量生命" % (25 * q)
		"range_up":
			return "普攻射程与近战范围 +%d%%" % (20 * q)
		"magnet_range":
			return "飞剑自动吸附范围 +%d 米" % q
		"spin":
			return "环绕剑旋转速度 +%d%%" % (25 * q)
		"leech":
			return "生命汲取 +%.1f%%" % (2.5 * q)
		"spirit_power":
			return "追踪飞剑伤害 +%d%%" % (30 * q)
		"hunter":
			return "追踪飞剑命中后标记目标 6 秒；环绕剑命中标记目标时暴击率 +%d%%" % (10 * q)
		"dash_heart":
			return "冲刺冷却 -%d%%（最多 -80%%）" % (20 * q)
		"dash_thunder":
			return "冲刺时向最近 %d 个敌人各落 1 道雷（共 %d 道）" % [q, q]
		"thunder_bounce":
			return "追踪飞剑弹射次数 +%d" % q
		"thunder_power":
			return "雷电伤害 +%d%%" % (25 * q)
		"death_explosion":
			return "小怪死亡时引爆火焰，对周围造成范围伤害"
		"chain_lightning":
			var chain_chance: int = [10, 25, 40, 50][clampi(q - 1, 0, 3)]
			return "绕剑命中时 %d%% 概率释放连锁闪电，在敌人之间弹射" % chain_chance
		"lightning_amp":
			return "所有闪电的触发概率提高 20%"
		"poison_thunder":
			return "中毒目标每次毒伤引发一次落雷"
		"poison_gas":
			return "蓄力技能改为在鼠标位置释放持续 5 秒的毒气"
		"kill_damage":
			return "每击杀 1 个敌人，伤害 +%.1f%%（永久叠加）" % (0.1 * q)
		"kill_spin":
			return "每击杀 1 个敌人，环绕剑转速 +%.1f%%（永久叠加）" % (0.1 * q)
		"kill_speed":
			return "每击杀 1 个敌人，移动速度 +%.1f%%（永久叠加）" % (0.1 * q)
		"dash_charge":
			return "获得 %d 次无冷却连续冲刺" % q
		"dash_distance":
			return "冲刺距离 +%d%%（每层 10%%，最多 50%%）" % (10 * q)
		"dash_spin":
			return "冲刺时绕剑旋转速度提升 %d 倍" % q
		"orbit_radius":
			return "绕剑直径 +%d%%，每圈容量同步增加" % (20 * q)
		"pierce":
			return "投射物穿透 +%d" % q
		"orbit":
			return "增加 %d 个环绕剑" % q
		"orbit_double":
			return "环绕剑数量翻倍 %d 次（受当前容量限制）" % q
		"spirit_double":
			return "追踪飞剑数量翻倍 %d 次（最多 5 层）" % q
		"orbit_range":
			return "绕剑直径 +%d%%，每圈容量同步增加" % (20 * q)
		"scabbard_refill":
			return "每 %d 秒向剑匣补充 1 把飞剑" % (7 - q)
		"spirit_rate":
			return "追踪飞剑频率 +%d%%" % int(round((pow(1.25, q) - 1.0) * 100.0))
		"spirit_haste":
			return "追踪飞剑冷却 -%d%%（最多 -80%%）" % int(20 * q)
		"spirit_more":
			return "追踪飞剑数量 +%d" % (2 * q)
		"spirit_bounce":
			return "追踪剑弹射次数 +%d（最多 +4）" % q
		"blade_size":
			return "巨剑 +%d 层（每层体积 +25%%，最多 5 层）" % q
		"multishot":
			return "普攻射速 +%d 段" % q
		"multi_fan":
			return "普攻射速 +%d 段，单发伤害 -%d%%" % [2 * q, int(round((1.0 - pow(0.9, q)) * 100.0))]
		"multi_storm":
			return "普攻射速 +%d 段，单发伤害 -%d%%" % [3 * q, int(round((1.0 - pow(0.82, q)) * 100.0))]
		"multi_precise":
			return "普攻射速 +%d 段，单发伤害 +%d%%" % [q, int(round((pow(1.1, q) - 1.0) * 100.0))]
		_:
			return str(upgrade_data[id].get("desc", ""))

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
	box.position = Vector2(600, 235)
	box.size = Vector2(400, 430)
	pause_panel.add_child(box)
	var title := Label.new()
	title.text = "暂停"
	title.position = Vector2(0, 18)
	title.size = Vector2(400, 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ui_font)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#ffe3a2"))
	box.add_child(title)
	var music_label := label("音乐", 15, Color("#dbe8e2"))
	music_label.position = Vector2(52, 76)
	music_label.size = Vector2(60, 24)
	box.add_child(music_label)
	var music_slider := HSlider.new()
	music_slider.position = Vector2(118, 74)
	music_slider.size = Vector2(230, 28)
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.01
	music_slider.value = _audio_level("Music", 0.8)
	music_slider.value_changed.connect(func(value: float):
		var idx := AudioServer.get_bus_index("Music")
		if idx >= 0:
			AudioServer.set_bus_mute(idx, value <= 0.001)
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value, 0.001)))
		_save_audio_settings(value, _audio_level("SFX", 0.8))
	)
	box.add_child(music_slider)
	var sfx_label := label("音效", 15, Color("#dbe8e2"))
	sfx_label.position = Vector2(52, 120)
	sfx_label.size = Vector2(60, 24)
	box.add_child(sfx_label)
	var sfx_slider := HSlider.new()
	sfx_slider.position = Vector2(118, 118)
	sfx_slider.size = Vector2(230, 28)
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.01
	sfx_slider.value = _audio_level("SFX", 0.8)
	sfx_slider.value_changed.connect(func(value: float):
		var idx := AudioServer.get_bus_index("SFX")
		if idx >= 0:
			AudioServer.set_bus_mute(idx, value <= 0.001)
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value, 0.001)))
		_save_audio_settings(_audio_level("Music", 0.8), value)
	)
	box.add_child(sfx_slider)
	var resume := Button.new()
	resume.text = "继续游戏"
	resume.position = Vector2(60, 186)
	resume.size = Vector2(280, 48)
	resume.theme = WOOD_THEME
	resume.add_theme_font_override("font", ui_font)
	resume.add_theme_font_size_override("font_size", 20)
	resume.pressed.connect(_close_pause_menu)
	box.add_child(resume)
	var city := Button.new()
	city.text = "返回洞府"
	city.position = Vector2(60, 248)
	city.size = Vector2(280, 48)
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

func set_interact_prompt(text: String, world_pos := Vector2.INF) -> void:
	if not is_instance_valid(interact_label) or not is_instance_valid(interact_panel):
		return
	interact_label.text = text
	interact_panel.visible = not text.is_empty()
	if text.is_empty():
		return
	var screen_pos := Vector2(800, 760)
	if world_pos != Vector2.INF:
		screen_pos = get_viewport().get_canvas_transform() * world_pos + Vector2(0, -86)
	interact_panel.position = Vector2(
		clampf(screen_pos.x - interact_panel.size.x * 0.5, 12.0, 1600.0 - interact_panel.size.x - 12.0),
		clampf(screen_pos.y - interact_panel.size.y * 0.5, 12.0, 900.0 - interact_panel.size.y - 12.0)
	)

func show_end(victory: bool, elapsed: float, kills: int, talents: int, loot_text := "") -> void:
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
		if competitive_mode:
			end_title = "竞技获胜 · 最后存活"
		else:
			end_title = "历练成功" if dungeon_mode else "区域净化完成"
	elif competitive_mode:
		end_title = "竞技失败 · 被淘汰"
	elif dungeon_mode:
		end_title = "历练失败 · 本局结束"
	var title := label(end_title, 34, Color("#f0bd63") if victory else Color("#ef765a"))
	title.position = Vector2(600, 200)
	end_panel.add_child(title)
	var stat_text := "坚持时间  %02d:%02d\n击破敌人  %d\n已获天赋  %d" % [int(elapsed) / 60, int(elapsed) % 60, kills, talents]
	if not loot_text.is_empty():
		stat_text += "\n携带战利品  " + loot_text
	var stat := label(stat_text, 18, Color("#c8d8d7"))
	stat.position = Vector2(640, 280)
	stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_panel.add_child(stat)
	if dungeon_mode:
		var city_button := Button.new()
		city_button.position = Vector2(620, 470)
		city_button.size = Vector2(190, 48)
		city_button.text = "携带战利品离开" if competitive_mode else "返回洞府"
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
	var mask: Node2D
	var terrain_texture: ImageTexture
	var map_grid := PackedByteArray()
	var map_grid_size := Vector2i.ZERO
	var terrain_bounds := Rect2()
	var safe_center := Vector2.ZERO
	var safe_radius := 0.0
	var show_safe_zone := false

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(_delta: float) -> void:
		queue_redraw()

	func rebuild_terrain() -> void:
		terrain_texture = null
		map_grid.clear()
		if not is_instance_valid(mask) or path_points.size() < 2:
			return
		var half_width: float = float(mask.get("half_width"))
		var min_p: Vector2
		var max_p: Vector2
		if bool(mask.get("square_mode")):
			var square_rect: Rect2 = mask.get("square_rect")
			min_p = square_rect.position
			max_p = square_rect.end
		else:
			min_p = path_points[0] - Vector2(half_width, half_width)
			max_p = path_points[0] + Vector2(half_width, half_width)
			for p in path_points:
				min_p.x = minf(min_p.x, p.x - half_width)
				min_p.y = minf(min_p.y, p.y - half_width)
				max_p.x = maxf(max_p.x, p.x + half_width)
				max_p.y = maxf(max_p.y, p.y + half_width)
			for arena in mask.get("arenas"):
				var center: Vector2 = arena["pos"]
				var reach: float = float(arena["radius"]) + float(arena["bonus"])
				min_p.x = minf(min_p.x, center.x - reach)
				min_p.y = minf(min_p.y, center.y - reach)
				max_p.x = maxf(max_p.x, center.x + reach)
				max_p.y = maxf(max_p.y, center.y + reach)
			min_p -= Vector2(36, 36)
			max_p += Vector2(36, 36)
		var cell_size: float = float(mask.call("cell_size"))
		var min_tx := floori(min_p.x / cell_size) - 1
		var min_ty := floori(min_p.y / cell_size) - 1
		var max_tx := ceili(max_p.x / cell_size) + 1
		var max_ty := ceili(max_p.y / cell_size) + 1
		var grid_w := maxi(1, max_tx - min_tx)
		var grid_h := maxi(1, max_ty - min_ty)
		map_grid_size = Vector2i(grid_w, grid_h)
		map_grid.resize(grid_w * grid_h)
		terrain_bounds = Rect2(Vector2(min_tx, min_ty) * cell_size, Vector2(grid_w, grid_h) * cell_size)
		var image := Image.create(grid_w, grid_h, false, Image.FORMAT_RGBA8)
		for gy in grid_h:
			for gx in grid_w:
				var center := Vector2((min_tx + gx + 0.5) * cell_size, (min_ty + gy + 0.5) * cell_size)
				var blocked: bool = mask.is_blocked_at(center, 0.0)
				map_grid[gy * grid_w + gx] = 0 if blocked else 1
				image.set_pixel(gx, gy, Color(1, 1, 1, 0.0) if blocked else Color(1, 1, 1, 1.0))
		terrain_texture = ImageTexture.create_from_image(image)

	func _draw() -> void:
		var area := Rect2(8, 8, size.x - 16, size.y - 16)
		area = Rect2(area.position + area.size * 0.1, area.size * 0.8)
		var draw_rect_area := Rect2()
		if is_instance_valid(terrain_texture) and terrain_bounds.size.x > 1.0:
			var scale := minf(area.size.x / terrain_bounds.size.x, area.size.y / terrain_bounds.size.y)
			var draw_size := terrain_bounds.size * scale
			var draw_pos := area.position + (area.size - draw_size) * 0.5
			draw_rect_area = Rect2(draw_pos, draw_size)
			draw_texture_rect(terrain_texture, draw_rect_area, false, Color(0.78, 0.78, 0.78, 0.80))
			_draw_map_edges(draw_rect_area)
			if show_safe_zone and safe_radius > 0.0:
				var safe_pos := draw_pos + (safe_center - terrain_bounds.position) * scale
				draw_arc(safe_pos, safe_radius * scale, 0, TAU, 80, Color(0.45, 1.0, 0.55, 0.9), 2.0)
				draw_circle(safe_pos, safe_radius * scale, Color(0.30, 0.90, 0.38, 0.06))
		if is_instance_valid(player) and terrain_bounds.size.x > 1.0:
			var scale := minf(area.size.x / terrain_bounds.size.x, area.size.y / terrain_bounds.size.y)
			var draw_size := terrain_bounds.size * scale
			var draw_pos := area.position + (area.size - draw_size) * 0.5
			var pp := draw_pos + (player.global_position - terrain_bounds.position) * scale
			draw_circle(pp, 4.5, Color("#111414"))
			draw_arc(pp, 7.0, 0, TAU, 16, Color(0.72, 0.74, 0.74, 0.7), 1.5)

	func _draw_map_edges(area: Rect2) -> void:
		if map_grid.size() < map_grid_size.x * map_grid_size.y or map_grid_size.x <= 0:
			return
		var cw := area.size.x / float(map_grid_size.x)
		var ch := area.size.y / float(map_grid_size.y)
		var edge_color := Color(0.84, 0.92, 0.92, 0.92)
		for gy in map_grid_size.y:
			for gx in map_grid_size.x:
				if map_grid[gy * map_grid_size.x + gx] == 0:
					continue
				var p := area.position + Vector2(gx * cw, gy * ch)
				var q := p + Vector2(cw, ch)
				if gx <= 0 or map_grid[gy * map_grid_size.x + gx - 1] == 0:
					draw_line(p, Vector2(p.x, q.y), edge_color, 2.6)
				if gx >= map_grid_size.x - 1 or map_grid[gy * map_grid_size.x + gx + 1] == 0:
					draw_line(Vector2(q.x, p.y), q, edge_color, 2.6)
				if gy <= 0 or map_grid[(gy - 1) * map_grid_size.x + gx] == 0:
					draw_line(p, Vector2(q.x, p.y), edge_color, 2.6)
				if gy >= map_grid_size.y - 1 or map_grid[(gy + 1) * map_grid_size.x + gx] == 0:
					draw_line(Vector2(p.x, q.y), q, edge_color, 2.6)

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
			draw_string(font, Vector2(40, 110 + grid_size + 50), "绿色：林地  棕色：地面  暗红：熔岩", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#9fb6b0"))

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

class ScabbardIcon extends Control:
	var stored := 0
	var capacity := 10

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(1, 1, w - 2, h - 2), Color(0.035, 0.065, 0.075, 0.96))
		draw_rect(Rect2(1, 1, w - 2, h - 2), Color(0.78, 0.62, 0.30, 0.85), false, 1.6)
		draw_rect(Rect2(5, 5, w - 10, h - 10), Color(0.06, 0.10, 0.11, 0.9))
		# A small sword rack: three angled blades rising from a dark scabbard box.
		draw_rect(Rect2(6, h - 15, w - 12, 10), Color(0.16, 0.10, 0.055, 0.98))
		draw_rect(Rect2(6, h - 15, w - 12, 10), Color(0.78, 0.62, 0.30, 0.9), false, 1.2)
		var tips := [Vector2(17, 8), Vector2(38, 4), Vector2(59, 9)]
		var bases := [Vector2(12, h - 11), Vector2(38, h - 9), Vector2(64, h - 11)]
		for i in 3:
			var base: Vector2 = bases[i]
			var tip: Vector2 = tips[i]
			var dir := (tip - base).normalized()
			var side := dir.orthogonal()
			var steel := Color(0.80, 0.91, 0.94, 1.0) if stored > 0 else Color(0.45, 0.54, 0.56, 0.8)
			draw_line(base, tip, Color(0.12, 0.18, 0.19, 0.95), 6.0)
			draw_line(base, tip, steel, 2.8)
			draw_line(tip - side * 2.0, tip, steel, 2.0)
			var guard := base + dir * 12.0
			draw_line(guard + side * 6.0, guard - side * 6.0, Color(0.95, 0.74, 0.31), 2.4)
			draw_circle(base + dir * 2.0, 2.4, Color(0.72, 0.40, 0.16))
		if stored > 0:
			draw_circle(Vector2(w - 9, 9), 3.0, Color(1.0, 0.82, 0.35, 0.95))
			draw_circle(Vector2(w - 9, 9), 6.0, Color(1.0, 0.60, 0.16, 0.16))

class RuneDiamondIconUnused extends Control:
	pass

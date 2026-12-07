extends Node

const GAME_SCRIPT = preload("res://scripts/game.gd")
const WOOD_THEME = preload("res://addons/pixel_ui/themes/wood.tres")
const FOREST_PREVIEW = preload("res://assets/ui/forest_preview.png")
const DUNGEON_PREVIEW = preload("res://assets/ui/dungeon_preview.png")
const FORGE_PREVIEW = preload("res://assets/ui/forge_preview.png")
const MAIN_COVER = preload("res://assets/ui/main_cover.png")

var current_game: Node
var menu_layer: CanvasLayer
var ui_font: SystemFont
var start_blades := -1

func _ready() -> void:
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "Microsoft JhengHei", "Noto Sans CJK SC"])
	var selected_level := -1
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("level="):
			selected_level = int(argument.trim_prefix("level="))
		elif argument.begins_with("orbit="):
			start_blades = int(argument.trim_prefix("orbit="))
	if selected_level >= 0:
		start_level(clampi(selected_level, 0, 2))
	else:
		show_main_menu()

func show_main_menu() -> void:
	if is_instance_valid(current_game):
		current_game.queue_free()
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.texture = MAIN_COVER
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.modulate = Color(0.92, 0.92, 0.96)
	menu_layer.add_child(background)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.03, 0.05, 0.55)
	menu_layer.add_child(shade)
	var title := Label.new()
	title.text = "一匹羊的冒险"
	title.position = Vector2(108, 88)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color("#ffe1a0"))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 0.95))
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_shadow_color", Color(0.1, 0.05, 0.02, 0.8))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 4)
	menu_layer.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "像素动作肉鸽 · 无限世界"
	subtitle.position = Vector2(118, 180)
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color("#f0f4e8"))
	subtitle.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05, 0.9))
	subtitle.add_theme_constant_override("outline_size", 5)
	menu_layer.add_child(subtitle)
	var prompt := Label.new()
	prompt.text = "区域 1000 × 1000 米 · 出生在 (1,1) 地牢区域"
	prompt.position = Vector2(118, 250)
	prompt.add_theme_font_size_override("font_size", 19)
	prompt.add_theme_color_override("font_color", Color("#ffd88a"))
	prompt.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05, 0.9))
	prompt.add_theme_constant_override("outline_size", 4)
	menu_layer.add_child(prompt)
	var start_button := Button.new()
	start_button.text = "开 始 冒 险"
	start_button.position = Vector2(118, 310)
	start_button.size = Vector2(320, 76)
	start_button.theme = WOOD_THEME
	start_button.add_theme_font_size_override("font_size", 28)
	start_button.pressed.connect(start_level.bind(0))
	menu_layer.add_child(start_button)
	var world_hint := Label.new()
	world_hint.text = "默认武器：弧光战弓\n鼠标瞄准，角色会自动连续攻击\n按 M 打开世界地图"
	world_hint.position = Vector2(120, 420)
	world_hint.add_theme_font_size_override("font_size", 17)
	world_hint.add_theme_color_override("font_color", Color("#e2ece4"))
	world_hint.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05, 0.85))
	world_hint.add_theme_constant_override("outline_size", 4)
	menu_layer.add_child(world_hint)
	var controls := Label.new()
	controls.text = "WASD 移动   鼠标瞄准（自动攻击）   SPACE 闪避   拾取武器增强环绕剑   M 世界地图"
	controls.position = Vector2(110, 820)
	controls.add_theme_font_size_override("font_size", 15)
	controls.add_theme_color_override("font_color", Color("#d6e5d5"))
	controls.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
	controls.add_theme_constant_override("outline_size", 4)
	menu_layer.add_child(controls)
	apply_ui_font(menu_layer)

func apply_ui_font(node: Node) -> void:
	if node is Control:
		node.add_theme_font_override("font", ui_font)
	for child in node.get_children():
		apply_ui_font(child)

func create_level_card(index: int, data: Dictionary) -> void:
	var panel := Panel.new()
	panel.position = Vector2(80 + index * 390, 250)
	panel.size = Vector2(350, 330)
	panel.theme = WOOD_THEME
	menu_layer.add_child(panel)
	var preview := TextureRect.new()
	preview.position = Vector2(16, 16)
	preview.size = Vector2(318, 180)
	preview.texture = data.texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	preview.modulate = Color(0.82, 0.82, 0.82, 1)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(preview)
	var color_band := ColorRect.new()
	color_band.position = Vector2(16, 196)
	color_band.size = Vector2(318, 4)
	color_band.color = data.color
	panel.add_child(color_band)
	var name_label := Label.new()
	name_label.text = data.name
	name_label.position = Vector2(22, 210)
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", Color("#fff0c0"))
	panel.add_child(name_label)
	var desc := Label.new()
	desc.text = data.desc
	desc.position = Vector2(22, 248)
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color("#d0c5ad"))
	panel.add_child(desc)
	var button := Button.new()
	button.position = Vector2(204, 274)
	button.size = Vector2(128, 42)
	button.text = "进入区域"
	button.theme = WOOD_THEME
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(start_level.bind(index))
	panel.add_child(button)

func start_level(level_id: int) -> void:
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
	current_game = GAME_SCRIPT.new()
	current_game.level_id = level_id
	current_game.return_to_menu.connect(show_main_menu)
	current_game.next_level.connect(_on_next_level)
	add_child(current_game)
	if start_blades > 0 and current_game.player:
		while current_game.player.orbit_count < start_blades:
			current_game.player.add_blade()

func _on_next_level(level_id: int) -> void:
	if is_instance_valid(current_game):
		current_game.queue_free()
	await get_tree().process_frame
	start_level(level_id % 3)

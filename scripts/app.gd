extends Node

const GAME_SCRIPT = preload("res://scripts/game.gd")
const CITY_SCRIPT = preload("res://scripts/city.gd")
const WOOD_THEME = preload("res://addons/pixel_ui/themes/wood.tres")
const FOREST_PREVIEW = preload("res://assets/ui/forest_preview.png")
const DUNGEON_PREVIEW = preload("res://assets/ui/dungeon_preview.png")
const FORGE_PREVIEW = preload("res://assets/ui/forge_preview.png")
const MAIN_COVER = preload("res://assets/ui/main_cover.png")
const HUB_MUSIC = preload("res://audio/music/ukraine-the-hole.mp3")
const MUSIC_DB := -12.0

var current_game: Node
var current_city: Node
var menu_layer: CanvasLayer
var ui_font: SystemFont
var hub_music: AudioStreamPlayer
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
	if OS.get_cmdline_user_args().has("test_music_switch"):
		show_main_menu()
		_test_music_switch()
		return
	if OS.get_cmdline_user_args().has("city_demo"):
		start_city()
		return
	if OS.get_cmdline_user_args().has("dungeon_demo"):
		start_dungeon()
		return
	if OS.get_cmdline_user_args().has("big_level_demo"):
		start_dungeon({"level": 6})
		return
	if OS.get_cmdline_user_args().has("competitive_demo"):
		start_competitive()
		return
	if selected_level >= 0:
		start_level(clampi(selected_level, 0, 2))
	else:
		show_main_menu()

func show_main_menu() -> void:
	_play_hub_music()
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
	title.text = "修仙纯阳"
	title.position = Vector2(600, 600)
	title.size = Vector2(400, 70)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color("#ffe1a0"))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 0.95))
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_shadow_color", Color(0.1, 0.05, 0.02, 0.8))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 4)
	menu_layer.add_child(title)
	var start_button := Button.new()
	start_button.text = "开 始 冒 险"
	start_button.position = Vector2(660, 686)
	start_button.size = Vector2(280, 64)
	start_button.theme = WOOD_THEME
	start_button.add_theme_font_size_override("font_size", 26)
	start_button.pressed.connect(start_city)
	menu_layer.add_child(start_button)
	var controls := Label.new()
	controls.text = "WASD 移动   鼠标瞄准   SPACE 冲刺   按住左键蓄力   拾取武器增强环绕剑   M 世界地图"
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

func start_city() -> void:
	_play_hub_music()
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
	if is_instance_valid(current_game):
		current_game.queue_free()
		current_game = null
	if is_instance_valid(current_city):
		current_city.queue_free()
	current_city = CITY_SCRIPT.new()
	current_city.enter_dungeon.connect(start_dungeon)
	current_city.enter_competitive.connect(start_competitive)
	current_city.return_to_menu.connect(show_main_menu)
	add_child(current_city)

func start_dungeon(run_state: Dictionary = {}) -> void:
	if is_instance_valid(current_city):
		current_city.queue_free()
		current_city = null
	if is_instance_valid(current_game):
		current_game.queue_free()
		current_game = null
	current_game = GAME_SCRIPT.new()
	current_game.dungeon_mode = true
	current_game.run_state = run_state.duplicate(true)
	current_game.return_to_city.connect(start_city)
	current_game.return_to_menu.connect(start_city)
	current_game.restart_dungeon_requested.connect(start_dungeon)
	current_game.dungeon_level_cleared.connect(_on_dungeon_level_cleared)
	add_child(current_game)

func start_competitive() -> void:
	if is_instance_valid(current_city):
		current_city.queue_free()
		current_city = null
	if is_instance_valid(current_game):
		current_game.queue_free()
		current_game = null
	current_game = GAME_SCRIPT.new()
	current_game.competitive_mode = true
	current_game.dungeon_mode = true
	current_game.run_state = {}
	current_game.return_to_city.connect(start_city)
	current_game.return_to_menu.connect(start_city)
	current_game.restart_dungeon_requested.connect(start_competitive)
	add_child(current_game)

func _on_dungeon_level_cleared(run_state: Dictionary) -> void:
	get_tree().paused = false
	if is_instance_valid(current_game):
		current_game.queue_free()
		current_game = null
	await get_tree().process_frame
	start_dungeon(run_state)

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

func _play_hub_music() -> void:
	if not is_instance_valid(hub_music):
		hub_music = AudioStreamPlayer.new()
		var stream: AudioStream = HUB_MUSIC
		if stream is AudioStreamMP3:
			stream.loop = true
		hub_music.stream = stream
		hub_music.volume_db = MUSIC_DB
		hub_music.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(hub_music)
	if not hub_music.playing:
		hub_music.play()
	if OS.get_cmdline_user_args().has("test_hub_music"):
		var music_stream: AudioStream = hub_music.stream
		print("HUB_MUSIC playing=%s loop=%s len=%.1fs" % [str(hub_music.playing), str(music_stream is AudioStreamMP3 and music_stream.loop), music_stream.get_length()])

func stop_hub_music() -> void:
	if is_instance_valid(hub_music) and hub_music.playing:
		hub_music.stop()

func _test_music_switch() -> void:
	await get_tree().create_timer(0.5).timeout
	var hub_before: bool = is_instance_valid(hub_music) and hub_music.playing
	start_dungeon()
	await get_tree().create_timer(0.9).timeout
	var hub_after: bool = is_instance_valid(hub_music) and hub_music.playing
	var game_playing := false
	if is_instance_valid(current_game):
		var player_node = current_game.get("dungeon_music")
		game_playing = is_instance_valid(player_node) and player_node.playing
	print("MUSIC_SWITCH hub_before=%s hub_after=%s game_music=%s" % [str(hub_before), str(hub_after), str(game_playing)])
	get_tree().quit()

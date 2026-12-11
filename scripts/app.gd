extends Node

const GAME_SCRIPT = preload("res://scripts/game.gd")
const CITY_SCRIPT = preload("res://scripts/city.gd")
const NET_ARENA_SCRIPT = preload("res://scripts/net_arena.gd")
const NET_SESSION_SCRIPT = preload("res://scripts/net_session.gd")
const ROOM_NET_SCRIPT = preload("res://scripts/room_net.gd")
const ROOM_SERVER_HOST := "47.108.138.190"
const WOOD_THEME = preload("res://addons/pixel_ui/themes/wood.tres")
const FOREST_PREVIEW = preload("res://assets/ui/forest_preview.png")
const DUNGEON_PREVIEW = preload("res://assets/ui/dungeon_preview.png")
const FORGE_PREVIEW = preload("res://assets/ui/forge_preview.png")
const MAIN_COVER = preload("res://assets/ui/main_cover.png")
const HUB_MUSIC = preload("res://audio/music/ukraine-the-hole.mp3")
const MUSIC_DB := -12.0

var current_game: Node
var current_city: Node
var current_net_arena: Node
var net_session: Node
var queue_layer: CanvasLayer
var queue_label: Label
var player_list_label: Label
var ready_button: Button
var queue_timer := 0.0
var queue_start_ms := 0
var room_server_host := ROOM_SERVER_HOST
var menu_layer: CanvasLayer
var ui_font: SystemFont
var hub_music: AudioStreamPlayer
var start_blades := -1

func _ready() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "Microsoft JhengHei", "Noto Sans CJK SC"])
	var selected_level := -1
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("level="):
			selected_level = int(argument.trim_prefix("level="))
		elif argument.begins_with("orbit="):
			start_blades = int(argument.trim_prefix("orbit="))
		elif argument.begins_with("room_host="):
			room_server_host = argument.trim_prefix("room_host=")
	if OS.get_cmdline_user_args().has("test_music_switch"):
		show_main_menu()
		_test_music_switch()
		return
	if OS.get_cmdline_user_args().has("server"):
		_start_dedicated_server()
		return
	if OS.get_cmdline_user_args().has("net_host_demo"):
		start_net_arena("host", "127.0.0.1", "Host")
		return
	if OS.get_cmdline_user_args().has("net_client_demo"):
		start_net_arena("client", "127.0.0.1", "Client")
		return
	if OS.get_cmdline_user_args().has("net_menu_demo"):
		show_multiplayer_menu()
		return
	if OS.get_cmdline_user_args().has("room_host_demo"):
		start_city()
		await get_tree().process_frame
		_start_room_session("host", "", "Host")
		await get_tree().create_timer(0.8).timeout
		_toggle_room_ready()
		return
	if OS.get_cmdline_user_args().has("room_client_demo"):
		start_city()
		await get_tree().process_frame
		_start_room_session("client", "127.0.0.1", "Client")
		await get_tree().create_timer(1.2).timeout
		_toggle_room_ready()
		return
	if OS.get_cmdline_user_args().has("competitive_online_demo"):
		start_city()
		await get_tree().process_frame
		if is_instance_valid(current_city):
			current_city._choose_online_mode()
		return
	if OS.get_cmdline_user_args().has("room_create_demo"):
		start_city()
		await get_tree().process_frame
		_start_room_session("host", "", "Host")
		await get_tree().create_timer(1.0).timeout
		_toggle_room_ready()
		return
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("room_join_demo="):
			var demo_code := argument.trim_prefix("room_join_demo=")
			start_city()
			await get_tree().process_frame
			_start_room_session("client", demo_code, "Client")
			await get_tree().create_timer(1.2).timeout
			_toggle_room_ready()
			return
	if OS.get_cmdline_user_args().has("competitive_menu_demo"):
		start_city()
		await get_tree().process_frame
		if is_instance_valid(current_city):
			current_city._open_competitive_dialog()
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
	if is_instance_valid(current_net_arena):
		current_net_arena.queue_free()
		current_net_arena = null
	multiplayer.multiplayer_peer = null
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
	controls.position = Vector2(110, 846)
	controls.add_theme_font_size_override("font_size", 15)
	controls.add_theme_color_override("font_color", Color("#d6e5d5"))
	controls.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
	controls.add_theme_constant_override("outline_size", 4)
	menu_layer.add_child(controls)
	apply_ui_font(menu_layer)

func show_multiplayer_menu() -> void:
	_play_hub_music()
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
	if is_instance_valid(current_game):
		current_game.queue_free()
		current_game = null
	if is_instance_valid(current_net_arena):
		current_net_arena.queue_free()
		current_net_arena = null
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.texture = MAIN_COVER
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.modulate = Color(0.70, 0.76, 0.86)
	menu_layer.add_child(background)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.025, 0.04, 0.72)
	menu_layer.add_child(shade)
	var title := Label.new()
	title.text = "联机对战"
	title.position = Vector2(600, 170)
	title.size = Vector2(400, 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color("#9fe8ff"))
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.05))
	title.add_theme_constant_override("outline_size", 7)
	menu_layer.add_child(title)
	var panel := Panel.new()
	panel.position = Vector2(430, 255)
	panel.size = Vector2(740, 470)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.045, 0.94)
	style.border_color = Color(0.22, 0.62, 0.72, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	menu_layer.add_child(panel)
	var heading := Label.new()
	heading.text = "创建或加入一个房间"
	heading.position = Vector2(28, 20)
	heading.add_theme_font_size_override("font_size", 20)
	heading.add_theme_color_override("font_color", Color("#ffd478"))
	panel.add_child(heading)
	var name_label := Label.new()
	name_label.text = "玩家名"
	name_label.position = Vector2(30, 72)
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.add_theme_color_override("font_color", Color("#dbe8e2"))
	panel.add_child(name_label)
	var name_edit := LineEdit.new()
	name_edit.position = Vector2(130, 66)
	name_edit.size = Vector2(220, 36)
	name_edit.text = "剑客"
	name_edit.max_length = 12
	panel.add_child(name_edit)
	var ip_label := Label.new()
	ip_label.text = "房间号"
	ip_label.position = Vector2(30, 124)
	ip_label.add_theme_font_size_override("font_size", 15)
	ip_label.add_theme_color_override("font_color", Color("#dbe8e2"))
	panel.add_child(ip_label)
	var ip_edit := LineEdit.new()
	ip_edit.position = Vector2(130, 118)
	ip_edit.size = Vector2(250, 36)
	ip_edit.text = ""
	ip_edit.max_length = 6
	ip_edit.placeholder_text = "输入 6 位房间号"
	panel.add_child(ip_edit)
	var port_label := Label.new()
	port_label.text = "大厅服务器 %s" % room_server_host
	port_label.position = Vector2(396, 124)
	port_label.add_theme_font_size_override("font_size", 12)
	port_label.add_theme_color_override("font_color", Color("#8fe8ff"))
	panel.add_child(port_label)
	var host_button := Button.new()
	host_button.text = "创建房间（我来当房主）"
	host_button.position = Vector2(30, 192)
	host_button.size = Vector2(320, 52)
	host_button.theme = WOOD_THEME
	host_button.add_theme_font_size_override("font_size", 17)
	host_button.pressed.connect(func(): _start_room_session("host", "", name_edit.text))
	panel.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "加入房间"
	join_button.position = Vector2(370, 192)
	join_button.size = Vector2(190, 52)
	join_button.theme = WOOD_THEME
	join_button.add_theme_font_size_override("font_size", 17)
	join_button.pressed.connect(func(): _start_room_session("client", ip_edit.text.strip_edges(), name_edit.text))
	panel.add_child(join_button)
	var hint := Label.new()
	hint.position = Vector2(30, 270)
	hint.size = Vector2(680, 130)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "创建房间后会生成 6 位房间号，把房间号发给朋友。\n朋友输入房间号即可加入；所有玩家点同意后开始对局。\n需要 ECS 大厅服运行 --server，安全组放行 UDP 27015。"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color("#b8cbc6"))
	panel.add_child(hint)
	var back := Button.new()
	back.text = "返回主菜单"
	back.position = Vector2(560, 400)
	back.size = Vector2(150, 40)
	back.theme = WOOD_THEME
	back.pressed.connect(start_city)
	panel.add_child(back)
	apply_ui_font(menu_layer)

func _start_room_session(net_mode: String, ip: String, nickname: String) -> void:
	if is_instance_valid(net_session):
		net_session.close()
		net_session.queue_free()
	net_session = ROOM_NET_SCRIPT.new()
	net_session.name = "RoomNet"
	add_child(net_session)
	net_session.lobby_changed.connect(_on_room_lobby_changed)
	net_session.match_started.connect(_on_room_match_started)
	net_session.status_changed.connect(_on_room_status_changed)
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
		menu_layer = null
	_build_queue_ui()
	queue_start_ms = Time.get_ticks_msec()
	var name_value := nickname.strip_edges() if not nickname.strip_edges().is_empty() else "剑客"
	if net_mode == "host":
		net_session.create_room(name_value, room_server_host)
	else:
		net_session.join_room(ip, name_value, room_server_host)

func _build_queue_ui() -> void:
	queue_layer = CanvasLayer.new()
	queue_layer.layer = 20
	add_child(queue_layer)
	var panel := Panel.new()
	panel.position = Vector2(410, 760)
	panel.size = Vector2(780, 112)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.045, 0.94)
	style.border_color = Color(0.22, 0.62, 0.72, 0.85)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)
	queue_layer.add_child(panel)
	queue_label = Label.new()
	queue_label.position = Vector2(18, 10)
	queue_label.add_theme_font_size_override("font_size", 16)
	queue_label.add_theme_color_override("font_color", Color("#9fe8ff"))
	queue_label.text = "房间模式 · 等待玩家 · 00:00"
	panel.add_child(queue_label)
	player_list_label = Label.new()
	player_list_label.position = Vector2(18, 38)
	player_list_label.size = Vector2(540, 52)
	player_list_label.add_theme_font_size_override("font_size", 13)
	player_list_label.add_theme_color_override("font_color", Color("#dbe8e2"))
	player_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(player_list_label)
	ready_button = Button.new()
	ready_button.text = "同意进入对局"
	ready_button.position = Vector2(580, 18)
	ready_button.size = Vector2(180, 44)
	ready_button.theme = WOOD_THEME
	ready_button.add_theme_font_override("font", ui_font)
	ready_button.add_theme_font_size_override("font_size", 15)
	ready_button.pressed.connect(_toggle_room_ready)
	panel.add_child(ready_button)
	var leave := Button.new()
	leave.text = "离开房间"
	leave.position = Vector2(580, 66)
	leave.size = Vector2(180, 30)
	leave.theme = WOOD_THEME
	leave.add_theme_font_override("font", ui_font)
	leave.add_theme_font_size_override("font_size", 12)
	leave.pressed.connect(_leave_room)
	panel.add_child(leave)

func _toggle_room_ready() -> void:
	if not is_instance_valid(net_session) or net_session.started:
		return
	if net_session.my_id <= 0:
		return
	var local_ready := false
	if net_session.players.has(net_session.my_id):
		local_ready = bool(net_session.players[net_session.my_id].get("ready", false))
	net_session.set_ready(not local_ready)

func _on_room_lobby_changed(players: Dictionary) -> void:
	if not is_instance_valid(player_list_label):
		return
	var lines: Array[String] = []
	var local_ready := false
	for id in players.keys():
		var data: Dictionary = players[id]
		var name := str(data.get("name", "玩家%d" % int(id)))
		var ready := bool(data.get("ready", false))
		if int(id) == net_session.my_id:
			local_ready = ready
			name = "你 · " + name
		lines.append("%s  %s" % [name, "已同意" if ready else "等待中"])
	player_list_label.text = "  |  ".join(lines)
	ready_button.text = "取消同意" if local_ready else "同意进入对局"
	queue_label.text = "房间号 %s · %d/%d 名真人 · 等待全部同意 · %s" % [net_session.room_code, players.size(), 4, _format_queue_time()]

func _on_room_status_changed(text: String) -> void:
	if is_instance_valid(queue_label):
		queue_label.text = "房间模式 · %s" % text

func _on_room_match_started(players: Dictionary) -> void:
	if is_instance_valid(queue_layer):
		queue_layer.queue_free()
		queue_layer = null
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
		menu_layer = null
	if is_instance_valid(current_city):
		current_city.queue_free()
		current_city = null
	current_game = GAME_SCRIPT.new()
	current_game.networked = true
	current_game.net_session = net_session
	current_game.net_players = players.duplicate(true)
	current_game.competitive_mode = true
	current_game.dungeon_mode = true
	current_game.run_state = {}
	current_game.return_to_city.connect(_return_from_net_match)
	current_game.return_to_menu.connect(_return_from_net_match)
	current_game.restart_dungeon_requested.connect(_return_from_net_match)
	add_child(current_game)

func _leave_room() -> void:
	if is_instance_valid(net_session):
		net_session.close()
		net_session.queue_free()
		net_session = null
	if is_instance_valid(queue_layer):
		queue_layer.queue_free()
		queue_layer = null
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
		menu_layer = null
	if not is_instance_valid(current_city):
		start_city()

func _return_from_net_match() -> void:
	if is_instance_valid(net_session):
		net_session.close()
		net_session.queue_free()
		net_session = null
	start_city()

func _format_queue_time() -> String:
	var elapsed := int((Time.get_ticks_msec() - queue_start_ms) / 1000)
	return "%02d:%02d" % [elapsed / 60, elapsed % 60]

func _process(_delta: float) -> void:
	if is_instance_valid(queue_label) and is_instance_valid(net_session):
		if not net_session.started:
			queue_label.text = "房间号 %s · %d/%d 名真人 · 等待全部同意 · %s" % [str(net_session.get("room_code")), net_session.players.size(), 4, _format_queue_time()]

func start_net_arena(net_mode: String, ip: String, nickname: String) -> void:
	if is_instance_valid(menu_layer):
		menu_layer.queue_free()
	if is_instance_valid(current_game):
		current_game.queue_free()
		current_game = null
	if is_instance_valid(current_city):
		current_city.queue_free()
		current_city = null
	current_net_arena = NET_ARENA_SCRIPT.new()
	current_net_arena.name = "NetArena"
	current_net_arena.mode = net_mode
	current_net_arena.address = ip if not ip.is_empty() else "127.0.0.1"
	current_net_arena.player_name = nickname.strip_edges() if not nickname.strip_edges().is_empty() else "剑客"
	current_net_arena.port = 27015
	current_net_arena.exit_requested.connect(_on_net_arena_exit)
	add_child(current_net_arena)

func _start_dedicated_server() -> void:
	var net_port := 27015
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("port="):
			net_port = int(argument.trim_prefix("port="))
	net_session = ROOM_NET_SCRIPT.new()
	net_session.name = "RoomNet"
	net_session.server_mode = true
	add_child(net_session)
	net_session.start_server(net_port)

func _on_net_arena_exit() -> void:
	if is_instance_valid(current_net_arena):
		current_net_arena.queue_free()
		current_net_arena = null
	multiplayer.multiplayer_peer = null
	start_city()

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
	current_city.enter_online.connect(show_multiplayer_menu)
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
		hub_music.bus = "Music"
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

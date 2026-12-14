extends Node2D

signal exit_requested

const HERO_TEXTURE = preload("res://assets/player/inside_male.png")
const DEFAULT_PORT := 27015
const ARENA_CENTER := Vector2(1200, 900)
const ARENA_HALF := 900.0

var mode := "host"
var address := "127.0.0.1"
var port := DEFAULT_PORT
var dedicated := false
var player_name := "剑客"

var peer: ENetMultiplayerPeer
var local_id := 0
var local_player: NetPlayer
var players: Dictionary = {}
var states: Dictionary = {}
var send_accum := 0.0
var broadcast_accum := 0.0

var world: ArenaWorld
var ui_layer: CanvasLayer
var status_label: Label
var room_label: Label

class NetPlayer extends CharacterBody2D:
	const HERO_TEXTURE = preload("res://assets/player/inside_male.png")
	const ARENA_CENTER := Vector2(1200, 900)
	const ARENA_HALF := 900.0
	var peer_id := 0
	var display_name := "剑客"
	var local_control := false
	var target_position := Vector2.ZERO
	var body: Sprite2D
	var name_label: Label

	func setup(id: int, nickname: String, is_local: bool) -> void:
		peer_id = id
		display_name = nickname
		local_control = is_local
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		collision_layer = 0
		collision_mask = 0
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 15.0
		shape.shape = circle
		add_child(shape)
		body = Sprite2D.new()
		body.texture = HERO_TEXTURE
		body.scale = Vector2(56.0 / maxf(1.0, float(HERO_TEXTURE.get_height())), 56.0 / maxf(1.0, float(HERO_TEXTURE.get_height())))
		body.z_index = 20
		add_child(body)
		name_label = Label.new()
		name_label.text = display_name
		name_label.position = Vector2(-42, -52)
		name_label.size = Vector2(84, 22)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.add_theme_color_override("font_color", Color("#dff8ff"))
		name_label.add_theme_color_override("font_outline_color", Color("#071014"))
		name_label.add_theme_constant_override("outline_size", 4)
		name_label.z_index = 30
		add_child(name_label)

	func _physics_process(delta: float) -> void:
		if local_control:
			var direction := Vector2(
				float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
				float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
			)
			velocity = direction.normalized() * 280.0
			move_and_slide()
			global_position.x = clampf(global_position.x, ARENA_CENTER.x - ARENA_HALF, ARENA_CENTER.x + ARENA_HALF)
			global_position.y = clampf(global_position.y, ARENA_CENTER.y - ARENA_HALF, ARENA_CENTER.y + ARENA_HALF)
			if absf(velocity.x) > 1.0:
				body.flip_h = velocity.x < 0.0
		else:
			global_position = global_position.lerp(target_position, minf(1.0, delta * 14.0))
			if global_position.distance_to(target_position) > 1.0:
				body.flip_h = target_position.x < global_position.x

func _ready() -> void:
	if dedicated:
		_start_server()
		return
	_build_arena()
	_build_ui()
	if mode == "host":
		_start_server()
		local_id = multiplayer.get_unique_id()
		_spawn_local_player()
	else:
		_start_client()

func _build_arena() -> void:
	world = ArenaWorld.new()
	world.setup(5000.0, ARENA_CENTER, 1, 1)
	add_child(world)

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	var panel := Panel.new()
	panel.position = Vector2(24, 24)
	panel.size = Vector2(430, 106)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.045, 0.90)
	style.border_color = Color(0.22, 0.62, 0.72, 0.75)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)
	ui_layer.add_child(panel)
	var title := Label.new()
	title.text = "联机房间"
	title.position = Vector2(16, 10)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#8fe8ff"))
	panel.add_child(title)
	room_label = Label.new()
	room_label.position = Vector2(16, 38)
	room_label.add_theme_font_size_override("font_size", 13)
	room_label.add_theme_color_override("font_color", Color("#dbe8e2"))
	room_label.text = "端口 %d" % port
	panel.add_child(room_label)
	status_label = Label.new()
	status_label.position = Vector2(16, 64)
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color("#ffd478"))
	status_label.text = "正在启动..."
	panel.add_child(status_label)
	var leave := Button.new()
	leave.text = "退出房间"
	leave.position = Vector2(292, 12)
	leave.size = Vector2(120, 34)
	leave.pressed.connect(func(): exit_requested.emit())
	panel.add_child(leave)
	var tip := Label.new()
	tip.position = Vector2(26, 146)
	tip.text = "WASD 移动 · 其他玩家会实时同步 · ESC 退出"
	tip.add_theme_font_size_override("font_size", 14)
	tip.add_theme_color_override("font_color", Color("#d6e5d5"))
	tip.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.9))
	tip.add_theme_constant_override("outline_size", 4)
	ui_layer.add_child(tip)

func _start_server() -> void:
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 8)
	if err != OK:
		_set_status("创建房间失败：%s" % str(err))
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_set_status("房间已创建 · 等待玩家加入")
	if is_instance_valid(room_label):
		room_label.text = "端口 %d · 让朋友输入你的公网 IP" % port

func _start_client() -> void:
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		_set_status("连接失败：%s" % str(err))
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_set_status("正在连接 %s:%d ..." % [address, port])

func _on_connected_to_server() -> void:
	local_id = multiplayer.get_unique_id()
	_spawn_local_player()
	_set_status("已加入房间 · 你的 ID %d" % local_id)

func _on_connection_failed() -> void:
	_set_status("连接失败，请检查 IP、端口和安全组 UDP 27015")

func _on_server_disconnected() -> void:
	_set_status("与房主断开连接")

func _on_peer_connected(id: int) -> void:
	_set_status("玩家 %d 已连接" % id)

func _on_peer_disconnected(id: int) -> void:
	states.erase(id)
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	if multiplayer.is_server():
		rpc("_remove_remote", id)

func _spawn_local_player() -> void:
	if is_instance_valid(local_player):
		return
	local_player = NetPlayer.new()
	local_player.setup(local_id, player_name, true)
	var spawn_side := -1.0 if local_id == 1 else 1.0
	local_player.global_position = ARENA_CENTER + Vector2(90.0 * spawn_side, 100.0)
	add_child(local_player)
	players[local_id] = local_player
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 10.0
	local_player.add_child(camera)
	camera.make_current()
	if is_instance_valid(world):
		world.queue_redraw()

func _process(delta: float) -> void:
	if dedicated:
		_broadcast(delta)
		return
	if is_instance_valid(local_player):
		send_accum += delta
		if send_accum >= 1.0 / 30.0:
			send_accum = 0.0
			var facing := -1.0 if local_player.body.flip_h else 1.0
			if multiplayer.is_server():
				states[local_id] = {"pos": local_player.global_position, "facing": facing, "name": player_name}
			elif multiplayer.multiplayer_peer != null:
				rpc_id(1, "_submit_state", local_player.global_position, facing, player_name)
	_broadcast(delta)

func _broadcast(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_peers().is_empty():
		return
	broadcast_accum += delta
	if broadcast_accum < 1.0 / 20.0:
		return
	broadcast_accum = 0.0
	for id in states.keys():
		var state: Dictionary = states[id]
		rpc("_apply_remote_state", int(id), state["pos"], float(state["facing"]), str(state["name"]))

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _submit_state(pos: Vector2, facing: float, nickname: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	var safe_pos := Vector2(
		clampf(pos.x, ARENA_CENTER.x - ARENA_HALF, ARENA_CENTER.x + ARENA_HALF),
		clampf(pos.y, ARENA_CENTER.y - ARENA_HALF, ARENA_CENTER.y + ARENA_HALF)
	)
	states[sender] = {"pos": safe_pos, "facing": facing, "name": nickname.substr(0, 12)}
	if not dedicated:
		_ensure_remote_player(sender, nickname, safe_pos)

@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_remote_state(id: int, pos: Vector2, facing: float, nickname: String) -> void:
	if id == local_id:
		return
	_ensure_remote_player(id, nickname, pos)
	if players.has(id):
		var p: NetPlayer = players[id]
		p.display_name = nickname
		p.target_position = pos
		p.body.flip_h = facing < 0.0
		p.name_label.text = nickname

@rpc("authority", "call_remote", "reliable")
func _remove_remote(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)

func _ensure_remote_player(id: int, nickname: String, pos: Vector2) -> void:
	if id == local_id or players.has(id):
		return
	var p := NetPlayer.new()
	p.setup(id, nickname, false)
	p.global_position = pos
	p.target_position = pos
	add_child(p)
	players[id] = p

func _set_status(text: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = text

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		exit_requested.emit()
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if multiplayer.multiplayer_peer == peer:
		multiplayer.multiplayer_peer = null

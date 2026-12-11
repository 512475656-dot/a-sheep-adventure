extends Node

signal lobby_changed(players: Dictionary)
signal match_started(players: Dictionary)
signal status_changed(text: String)
signal peer_left(id: int)
signal player_eliminated(id: int)
signal remote_transform(id: int, pos: Vector2, facing: float)

const MAX_PLAYERS := 4
const PORT := 27015
const DEFAULT_SERVER_HOST := "47.108.138.190"

var server_mode := false
var is_host := false
var my_id := 0
var room_code := ""
var players: Dictionary = {}
var started := false
var server_host := DEFAULT_SERVER_HOST
var client_nickname := "剑客"
var pending_mode := ""
var pending_code := ""
var peer: ENetMultiplayerPeer
var rooms: Dictionary = {}
var peer_room: Dictionary = {}
var remote_states: Dictionary = {}
var eliminated: Dictionary = {}
var broadcast_accum := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func start_server(port := PORT) -> bool:
	server_mode = true
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 64)
	if err != OK:
		push_error("房间服务器启动失败：%s" % str(err))
		return false
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_server_peer_connected)
	multiplayer.peer_disconnected.connect(_server_peer_disconnected)
	print("ROOM_SERVER_LISTEN port=%d" % port)
	return true

func create_room(nickname: String, host := DEFAULT_SERVER_HOST) -> void:
	client_nickname = nickname.substr(0, 12)
	server_host = host
	pending_mode = "create"
	pending_code = ""
	_connect_to_server()

func join_room(code: String, nickname: String, host := DEFAULT_SERVER_HOST) -> void:
	client_nickname = nickname.substr(0, 12)
	server_host = host
	pending_mode = "join"
	pending_code = code.strip_edges()
	_connect_to_server()

func _connect_to_server() -> void:
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(server_host, PORT)
	if err != OK:
		status_changed.emit("连接服务器失败：%s" % str(err))
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.connected_to_server.connect(_client_connected)
	multiplayer.connection_failed.connect(func(): status_changed.emit("连接大厅服务器失败"))
	multiplayer.server_disconnected.connect(func(): status_changed.emit("与大厅服务器断开"))
	status_changed.emit("正在连接大厅服务器...")

func _client_connected() -> void:
	my_id = multiplayer.get_unique_id()
	if pending_mode == "create":
		rpc_id(1, "_create_room", client_nickname)
	else:
		rpc_id(1, "_join_room", pending_code, client_nickname)

func _server_peer_connected(id: int) -> void:
	pass

func _server_peer_disconnected(id: int) -> void:
	var code := str(peer_room.get(id, ""))
	peer_room.erase(id)
	remote_states.erase(id)
	if code.is_empty() or not rooms.has(code):
		return
	var room: Dictionary = rooms[code]
	var room_players: Dictionary = room["players"]
	room_players.erase(id)
	room["eliminated"].erase(id)
	if room_players.is_empty():
		rooms.erase(code)
		return
	if int(room["host"]) == id:
		for peer_id in room_players.keys():
			rpc_id(int(peer_id), "_room_closed")
		rooms.erase(code)
		return
	for peer_id in room_players.keys():
		rpc_id(int(peer_id), "_remote_peer_left", id)
	_broadcast_lobby(code)

@rpc("authority", "call_remote", "reliable")
func _remote_peer_left(id: int) -> void:
	players.erase(id)
	eliminated.erase(id)
	peer_left.emit(id)

@rpc("any_peer", "call_remote", "reliable")
func _create_room(nickname: String) -> void:
	if not server_mode:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0 or peer_room.has(sender):
		return
	var code := ""
	for attempt in 20:
		var candidate := str(randi_range(100000, 999999))
		if not rooms.has(candidate):
			code = candidate
			break
	if code.is_empty():
		rpc_id(sender, "_room_error", "房间号分配失败，请重试")
		return
	rooms[code] = {
		"host": sender,
		"started": false,
		"players": {sender: {"name": nickname.substr(0, 12), "ready": false}},
		"eliminated": {},
	}
	peer_room[sender] = code
	rpc_id(sender, "_room_joined", code, rooms[code]["players"].duplicate(true), true)
	_broadcast_lobby(code)

@rpc("any_peer", "call_remote", "reliable")
func _join_room(code: String, nickname: String) -> void:
	if not server_mode:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0 or peer_room.has(sender):
		return
	if not rooms.has(code):
		rpc_id(sender, "_room_error", "房间不存在")
		return
	var room: Dictionary = rooms[code]
	if bool(room["started"]):
		rpc_id(sender, "_room_error", "房间已经开始")
		return
	var room_players: Dictionary = room["players"]
	if room_players.size() >= MAX_PLAYERS:
		rpc_id(sender, "_room_error", "房间已满")
		return
	room_players[sender] = {"name": nickname.substr(0, 12), "ready": false}
	peer_room[sender] = code
	rpc_id(sender, "_room_joined", code, room_players.duplicate(true), false)
	_broadcast_lobby(code)

@rpc("authority", "call_remote", "reliable")
func _room_joined(code: String, data: Dictionary, host: bool) -> void:
	room_code = code
	players = data
	is_host = host
	started = false
	lobby_changed.emit(players.duplicate(true))

@rpc("authority", "call_remote", "reliable")
func _lobby_update(code: String, data: Dictionary) -> void:
	room_code = code
	players = data
	lobby_changed.emit(players.duplicate(true))

@rpc("authority", "call_remote", "reliable")
func _room_error(message: String) -> void:
	status_changed.emit(message)

@rpc("authority", "call_remote", "reliable")
func _room_closed() -> void:
	status_changed.emit("房主已离开，房间关闭")
	started = false
	players.clear()

func _broadcast_lobby(code: String) -> void:
	if not rooms.has(code):
		return
	var room: Dictionary = rooms[code]
	var data: Dictionary = room["players"]
	for peer_id in data.keys():
		rpc_id(int(peer_id), "_lobby_update", code, data.duplicate(true))

func set_ready(value: bool) -> void:
	if started or peer == null:
		return
	rpc_id(1, "_set_ready", value)

@rpc("any_peer", "call_remote", "reliable")
func _set_ready(value: bool) -> void:
	if not server_mode:
		return
	var sender := multiplayer.get_remote_sender_id()
	var code := str(peer_room.get(sender, ""))
	if code.is_empty() or not rooms.has(code):
		return
	var room: Dictionary = rooms[code]
	if bool(room["started"]):
		return
	var room_players: Dictionary = room["players"]
	if room_players.has(sender):
		room_players[sender]["ready"] = value
		_broadcast_lobby(code)
		_try_start(code)

func _try_start(code: String) -> void:
	if not rooms.has(code):
		return
	var room: Dictionary = rooms[code]
	if bool(room["started"]):
		return
	var room_players: Dictionary = room["players"]
	if room_players.size() < 2:
		return
	for id in room_players.keys():
		if not bool(room_players[id].get("ready", false)):
			return
	room["started"] = true
	for peer_id in room_players.keys():
		rpc_id(int(peer_id), "_match_start", code, room_players.duplicate(true))

@rpc("authority", "call_remote", "reliable")
func _match_start(code: String, data: Dictionary) -> void:
	room_code = code
	players = data
	started = true
	match_started.emit(players.duplicate(true))

func send_transform(pos: Vector2, facing: float) -> void:
	if not started or peer == null:
		return
	rpc_id(1, "_submit_transform", pos, facing)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _submit_transform(pos: Vector2, facing: float) -> void:
	if not server_mode:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	remote_states[sender] = {"pos": pos, "facing": facing}

func _process(delta: float) -> void:
	if not server_mode or rooms.is_empty():
		return
	broadcast_accum += delta
	if broadcast_accum < 0.05:
		return
	broadcast_accum = 0.0
	for code in rooms.keys():
		var room: Dictionary = rooms[code]
		var room_players: Dictionary = room["players"]
		for state_id in remote_states.keys():
			if not room_players.has(state_id):
				continue
			var state: Dictionary = remote_states[state_id]
			for peer_id in room_players.keys():
				if int(peer_id) == int(state_id):
					continue
				rpc_id(int(peer_id), "_remote_transform", int(state_id), state["pos"], float(state["facing"]))

@rpc("authority", "call_remote", "unreliable_ordered")
func _remote_transform(id: int, pos: Vector2, facing: float) -> void:
	if id == my_id:
		return
	remote_transform.emit(id, pos, facing)

func report_eliminated() -> void:
	if not started or peer == null:
		return
	rpc_id(1, "_report_eliminated")

@rpc("any_peer", "call_remote", "reliable")
func _report_eliminated() -> void:
	if not server_mode:
		return
	var sender := multiplayer.get_remote_sender_id()
	var code := str(peer_room.get(sender, ""))
	if code.is_empty() or not rooms.has(code):
		return
	var room: Dictionary = rooms[code]
	room["eliminated"][sender] = true
	for peer_id in room["players"].keys():
		rpc_id(int(peer_id), "_remote_eliminated", sender)

@rpc("authority", "call_remote", "reliable")
func _remote_eliminated(id: int) -> void:
	eliminated[id] = true
	player_eliminated.emit(id)

func alive_real_count() -> int:
	var count := 0
	for id in players.keys():
		if not eliminated.has(int(id)):
			count += 1
	return count

func close() -> void:
	if multiplayer.multiplayer_peer == peer:
		multiplayer.multiplayer_peer = null
	if is_instance_valid(peer):
		peer.close()
	peer = null
	players.clear()
	started = false
	remote_states.clear()
	eliminated.clear()

func _exit_tree() -> void:
	close()

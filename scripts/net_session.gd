extends Node

signal lobby_changed(players: Dictionary)
signal match_started(players: Dictionary)
signal status_changed(text: String)
signal peer_left(id: int)
signal remote_transform(id: int, pos: Vector2, facing: float)
signal player_eliminated(id: int)

const MAX_PLAYERS := 4
const PORT := 27015

var is_host := false
var dedicated := false
var started := false
var my_id := 0
var player_name := "剑客"
var players: Dictionary = {}
var peer: ENetMultiplayerPeer
var join_timer := 0.0
var state_accum := 0.0
var remote_states: Dictionary = {}
var eliminated: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func host(nickname: String, port := PORT) -> bool:
	player_name = nickname.substr(0, 12)
	peer = ENetMultiplayerPeer.new()
	var max_clients := MAX_PLAYERS if dedicated else MAX_PLAYERS - 1
	var err := peer.create_server(port, max_clients)
	if err != OK:
		status_changed.emit("创建房间失败：%s" % str(err))
		return false
	multiplayer.multiplayer_peer = peer
	is_host = true
	my_id = multiplayer.get_unique_id()
	if not dedicated:
		players[my_id] = {"name": player_name, "ready": false}
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	lobby_changed.emit(players.duplicate(true))
	status_changed.emit("房间已创建 · 等待玩家")
	return true

func join(address: String, nickname: String, port := PORT) -> bool:
	player_name = nickname.substr(0, 12)
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		status_changed.emit("连接失败：%s" % str(err))
		return false
	multiplayer.multiplayer_peer = peer
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): status_changed.emit("连接失败，检查 IP / UDP 27015"))
	multiplayer.server_disconnected.connect(func(): status_changed.emit("房主已断开"))
	status_changed.emit("正在连接 %s:%d ..." % [address, port])
	return true

func _on_connected() -> void:
	my_id = multiplayer.get_unique_id()
	rpc_id(1, "_register_player", player_name)
	status_changed.emit("已加入房间")

func _on_peer_connected(id: int) -> void:
	if not players.has(id):
		players[id] = {"name": "玩家%d" % id, "ready": false}
	_broadcast_lobby()

func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	remote_states.erase(id)
	eliminated.erase(id)
	peer_left.emit(id)
	if is_host:
		if not multiplayer.get_peers().is_empty():
			rpc("_remote_peer_left", id)
		_broadcast_lobby()
		if not started:
			_try_start()

@rpc("authority", "call_remote", "reliable")
func _remote_peer_left(id: int) -> void:
	players.erase(id)
	remote_states.erase(id)
	eliminated.erase(id)
	peer_left.emit(id)

@rpc("any_peer", "call_remote", "reliable")
func _register_player(nickname: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0 or started:
		return
	players[sender] = {"name": nickname.substr(0, 12), "ready": false}
	_broadcast_lobby()

@rpc("any_peer", "call_remote", "reliable")
func _request_ready(value: bool) -> void:
	if not multiplayer.is_server() or started:
		return
	var sender := multiplayer.get_remote_sender_id()
	if players.has(sender):
		players[sender]["ready"] = value
		_broadcast_lobby()
		_try_start()

func set_ready(value: bool) -> void:
	if started:
		return
	if is_host:
		players[my_id]["ready"] = value
		_broadcast_lobby()
		_try_start()
	else:
		rpc_id(1, "_request_ready", value)

func _try_start() -> void:
	if started or not is_host or players.size() < 2:
		return
	for id in players.keys():
		if not bool(players[id].get("ready", false)):
			return
	started = true
	rpc("_match_start", players.duplicate(true))
	match_started.emit(players.duplicate(true))

func _broadcast_lobby() -> void:
	if not is_host:
		return
	if multiplayer.get_peers().is_empty():
		lobby_changed.emit(players.duplicate(true))
		return
	rpc("_lobby_sync", players.duplicate(true))
	lobby_changed.emit(players.duplicate(true))

@rpc("authority", "call_remote", "reliable")
func _lobby_sync(data: Dictionary) -> void:
	players = data
	lobby_changed.emit(players.duplicate(true))

@rpc("authority", "call_remote", "reliable")
func _match_start(data: Dictionary) -> void:
	players = data
	started = true
	match_started.emit(players.duplicate(true))

func send_transform(pos: Vector2, facing: float) -> void:
	if not started:
		return
	if is_host:
		remote_states[my_id] = {"pos": pos, "facing": facing}
	elif multiplayer.multiplayer_peer != null:
		rpc_id(1, "_submit_transform", pos, facing)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _submit_transform(pos: Vector2, facing: float) -> void:
	if not multiplayer.is_server() or not started:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender > 0:
		remote_states[sender] = {"pos": pos, "facing": facing}

@rpc("authority", "call_remote", "unreliable_ordered")
func _remote_transform(id: int, pos: Vector2, facing: float) -> void:
	if id == my_id:
		return
	remote_states[id] = {"pos": pos, "facing": facing}
	remote_transform.emit(id, pos, facing)

func report_eliminated() -> void:
	if not started or my_id <= 0:
		return
	if is_host:
		_mark_eliminated(my_id)
	elif multiplayer.multiplayer_peer != null:
		rpc_id(1, "_report_eliminated")

func alive_real_count() -> int:
	var alive := 0
	for id in players.keys():
		if not eliminated.has(int(id)):
			alive += 1
	return alive

@rpc("any_peer", "call_remote", "reliable")
func _report_eliminated() -> void:
	if not multiplayer.is_server() or not started:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender > 0:
		_mark_eliminated(sender)

func _mark_eliminated(id: int) -> void:
	if eliminated.has(id):
		return
	eliminated[id] = true
	player_eliminated.emit(id)
	if is_host and not multiplayer.get_peers().is_empty():
		rpc("_remote_eliminated", id)

@rpc("authority", "call_remote", "reliable")
func _remote_eliminated(id: int) -> void:
	if eliminated.has(id):
		return
	eliminated[id] = true
	player_eliminated.emit(id)

func _process(delta: float) -> void:
	if not started or not is_host:
		return
	state_accum += delta
	if state_accum < 1.0 / 20.0:
		return
	state_accum = 0.0
	if multiplayer.get_peers().is_empty():
		return
	for id in remote_states.keys():
		var s: Dictionary = remote_states[id]
		rpc("_remote_transform", int(id), s["pos"], float(s["facing"]))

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

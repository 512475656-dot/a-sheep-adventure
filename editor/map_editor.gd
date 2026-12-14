extends Node2D

## Layered map brush (like the mini-car map editor):
## pick a layer, paint with LMB, erase with RMB, save/load JSON.
## Launch: godot --path . res://editor/map_editor.tscn
## Output: res://maps/custom_map.json  { "tile": 80, "layers": { name: [[x,y], ...] } }

const TILE := 80.0
const MAP_PATH := "res://maps/custom_map.json"
const LAYER_NAMES := ["floor", "wall", "prop", "water"]
const FLOOR_TEX := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0048.png")
const WALL_TEX := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0040.png")
const PROP_TEX := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0063.png")

var layers: Dictionary = {}
var current_layer := "floor"
var camera: Camera2D
var dragging := false
var status_label: Label
var layer_buttons: Dictionary = {}
var cursor_cell := Vector2i.ZERO
var has_cursor := false


func _ready() -> void:
	for name in LAYER_NAMES:
		layers[name] = {}
	camera = Camera2D.new()
	camera.position = Vector2(1200, 900)
	camera.zoom = Vector2(0.55, 0.55)
	add_child(camera)
	_build_toolbar()
	_load_map()
	set_process(true)


func _build_toolbar() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	ui.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(190, 0)
	panel.add_child(box)
	var title := Label.new()
	title.text = "地图笔刷"
	box.add_child(title)
	for name in LAYER_NAMES:
		var btn := Button.new()
		btn.text = _layer_label(name)
		btn.toggle_mode = true
		btn.button_pressed = name == current_layer
		btn.pressed.connect(_select_layer.bind(name))
		box.add_child(btn)
		layer_buttons[name] = btn
	var save_btn := Button.new()
	save_btn.text = "保存 JSON"
	save_btn.pressed.connect(_save_map)
	box.add_child(save_btn)
	var load_btn := Button.new()
	load_btn.text = "读取 JSON"
	load_btn.pressed.connect(_load_map)
	box.add_child(load_btn)
	var clear_btn := Button.new()
	clear_btn.text = "清空"
	clear_btn.pressed.connect(_clear_map)
	box.add_child(clear_btn)
	status_label = Label.new()
	status_label.text = "左键绘制 / 右键擦除 / WASD 移动 / 滚轮缩放"
	box.add_child(status_label)


func _layer_label(name: String) -> String:
	match name:
		"floor": return "1 地面层"
		"wall": return "2 墙体层"
		"prop": return "3 装饰层"
		"water": return "4 水层"
	return name


func _select_layer(name: String) -> void:
	current_layer = name
	for key in layer_buttons.keys():
		layer_buttons[key].button_pressed = key == name
	status_label.text = "当前层：%s" % _layer_label(name)
	queue_redraw()


func _process(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1.0
	if move != Vector2.ZERO:
		camera.position += move.normalized() * 900.0 * delta / maxf(0.1, camera.zoom.x)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		cursor_cell = _cell_at(event.position)
		has_cursor = true
		if dragging:
			_paint_at(event.position)
		return
	if event is InputEventMouseButton:
		cursor_cell = _cell_at(event.position)
		has_cursor = true
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			camera.zoom = (camera.zoom * 1.12).clamp(Vector2(0.2, 0.2), Vector2(4.0, 4.0))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			camera.zoom = (camera.zoom / 1.12).clamp(Vector2(0.2, 0.2), Vector2(4.0, 4.0))
		elif event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			if event.pressed:
				_paint_at(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
			if event.pressed:
				_erase_at(event.position)


func _cell_at(screen_pos: Vector2) -> Vector2i:
	var world: Vector2 = get_canvas_transform().affine_inverse() * screen_pos
	return Vector2i(floori(world.x / TILE), floori(world.y / TILE))


func _paint_at(screen_pos: Vector2) -> void:
	var cell := _cell_at(screen_pos)
	if not layers[current_layer].has(cell):
		layers[current_layer][cell] = true
		queue_redraw()


func _erase_at(screen_pos: Vector2) -> void:
	var cell := _cell_at(screen_pos)
	if layers[current_layer].has(cell):
		layers[current_layer].erase(cell)
		queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	var top_left: Vector2 = get_canvas_transform().affine_inverse() * Vector2.ZERO
	var bottom_right: Vector2 = get_canvas_transform().affine_inverse() * view
	var start := Vector2i(floori(top_left.x / TILE) - 1, floori(top_left.y / TILE) - 1)
	var end := Vector2i(ceili(bottom_right.x / TILE) + 1, ceili(bottom_right.y / TILE) + 1)
	var grid_color := Color(1, 1, 1, 0.07)
	for x in range(start.x, end.x + 1):
		draw_line(Vector2(x * TILE, start.y * TILE), Vector2(x * TILE, end.y * TILE), grid_color, 1.0)
	for y in range(start.y, end.y + 1):
		draw_line(Vector2(start.x * TILE, y * TILE), Vector2(end.x * TILE, y * TILE), grid_color, 1.0)
	for name in ["floor", "water", "prop", "wall"]:
		for cell in layers[name].keys():
			var pos := Vector2(cell.x * TILE, cell.y * TILE)
			match name:
				"floor":
					draw_texture_rect(FLOOR_TEX, Rect2(pos, Vector2(TILE, TILE)), false)
				"water":
					draw_rect(Rect2(pos, Vector2(TILE, TILE)), Color(0.10, 0.55, 0.62, 0.42))
				"prop":
					draw_texture_rect(PROP_TEX, Rect2(pos + Vector2(8, 8), Vector2(TILE - 16, TILE - 16)), false)
				"wall":
					draw_texture_rect(WALL_TEX, Rect2(pos, Vector2(TILE, TILE)), false)
	if has_cursor:
		var cell_pos := Vector2(cursor_cell.x * TILE, cursor_cell.y * TILE)
		draw_rect(Rect2(cell_pos, Vector2(TILE, TILE)), Color(1.0, 0.9, 0.4, 0.9), false, 3.0)


func _save_map() -> void:
	var data := {"tile": int(TILE), "layers": {}}
	for name in LAYER_NAMES:
		var cells: Array = []
		for cell in layers[name].keys():
			cells.append([cell.x, cell.y])
		data["layers"][name] = cells
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://maps"))
	var file := FileAccess.open(MAP_PATH, FileAccess.WRITE)
	if file == null:
		status_label.text = "保存失败：%s" % MAP_PATH
		return
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	status_label.text = "已保存 %s" % MAP_PATH


func _load_map() -> void:
	if not FileAccess.file_exists(MAP_PATH):
		return
	var file := FileAccess.open(MAP_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return
	layers = {}
	for name in LAYER_NAMES:
		layers[name] = {}
	var raw_layers: Dictionary = parsed.get("layers", {})
	for name in LAYER_NAMES:
		for pair in raw_layers.get(name, []):
			if pair is Array and pair.size() >= 2:
				layers[name][Vector2i(int(pair[0]), int(pair[1]))] = true
	queue_redraw()
	status_label.text = "已读取 %s" % MAP_PATH


func _clear_map() -> void:
	for name in LAYER_NAMES:
		layers[name].clear()
	queue_redraw()
	status_label.text = "已清空"

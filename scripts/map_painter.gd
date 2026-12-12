extends Node2D
class_name MapPainter

const TILE := 80.0
const SAVE_PATH := "user://painted_map.json"
var map_data: Node
var camera: Camera2D
var player: Node2D
var active := false
var brush_radius := 2
var last_paint_cell := Vector2i(-9999, -9999)

func setup(data: Node, cam: Camera2D, target: Node2D) -> void:
	map_data = data
	camera = cam
	player = target
	z_index = 300

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F8:
			active = not active
			visible = active
			if active and is_instance_valid(map_data):
				map_data.load_from(SAVE_PATH)
			queue_redraw()
			return
	if not active or not is_instance_valid(map_data):
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			last_paint_cell = Vector2i(-9999, -9999)
			if event.pressed:
				_paint_at_mouse(true)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			last_paint_cell = Vector2i(-9999, -9999)
			if event.pressed:
				_paint_at_mouse(false)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_paint_at_mouse(true)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		_paint_at_mouse(false)

func _paint_at_mouse(paint: bool) -> void:
	var mouse := get_global_mouse_position()
	var cell := Vector2i(floori(mouse.x / TILE), floori(mouse.y / TILE))
	if cell == last_paint_cell:
		return
	last_paint_cell = cell
	for y in range(cell.y - brush_radius, cell.y + brush_radius + 1):
		for x in range(cell.x - brush_radius, cell.x + brush_radius + 1):
			if paint:
				map_data.paint_cell(Vector2i(x, y))
			else:
				map_data.erase_cell(Vector2i(x, y))
	queue_redraw()

func _process(_delta: float) -> void:
	if active:
		queue_redraw()

func _draw() -> void:
	if not active:
		return
	var mouse := get_global_mouse_position()
	var cell := Vector2i(floori(mouse.x / TILE), floori(mouse.y / TILE))
	var rect := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE)).grow(brush_radius * TILE)
	draw_rect(rect, Color(0.35, 0.9, 1.0, 0.18), true)
	draw_rect(rect, Color(0.6, 0.95, 1.0, 0.6), false, 2.0)

func _exit_tree() -> void:
	if is_instance_valid(map_data):
		map_data.save_to(SAVE_PATH)


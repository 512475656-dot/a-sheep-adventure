@tool
extends Node2D

## 地图编辑器
## 编辑器：选择 Floor，用底部 TileMap 面板绘制/擦除。
## 运行时：直接预览，用 WASD/方向键控制角色在绘制区域移动。
## 黑色是背景层，只有绘制过的格子可以行走。

const PREVIEW_SPEED := 280.0
const PREVIEW_RADIUS := 13.0

func _ready() -> void:
	if Engine.is_editor_hint():
		var floor_layer := get_node_or_null("Floor")
		if floor_layer == null:
			return
		if floor_layer.get_used_cells().is_empty():
			for y in range(8):
				for x in range(12):
					floor_layer.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
		return
	_start_preview()

func _start_preview() -> void:
	var floor_layer := get_node_or_null("Floor") as TileMapLayer
	if floor_layer == null:
		return
	var cells := floor_layer.get_used_cells()
	if cells.is_empty():
		for y in range(8):
			for x in range(12):
				floor_layer.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
		cells = floor_layer.get_used_cells()
		if cells.is_empty():
			var help := get_node_or_null("Help/HelpLabel") as Label
			if help:
				help.text = "地图为空：先回到编辑器，用 TileMap 面板绘制地块。"
			return
	var walker := PreviewWalker.new()
	walker.setup(floor_layer, PreviewWalker.preview_texture())
	add_child(walker)
	walker.global_position = _map_center(floor_layer, cells)
	walker.make_camera_current()
	var help := get_node_or_null("Help/HelpLabel") as Label
	if help:
		help.text = "地图预览 · WASD / 方向键移动 · 黑色区域不可行走 · ESC 退出预览"

func _map_center(floor_layer: TileMapLayer, cells: Array[Vector2i]) -> Vector2:
	var total := Vector2.ZERO
	for cell in cells:
		total += floor_layer.to_global(floor_layer.map_to_local(cell))
	return total / float(maxi(1, cells.size()))


class PreviewWalker extends CharacterBody2D:
	var floor_layer: TileMapLayer
	var sprite: Sprite2D
	var camera: Camera2D
	var facing := 1.0

	static func preview_texture() -> Texture2D:
		var texture: Texture2D = load("res://assets/player/inside_male.png")
		var state: Node = Engine.get_main_loop().root.get_node_or_null("GameState") if Engine.get_main_loop() else null
		if state and str(state.get("inside_skin")) == "female":
			var female: Texture2D = load("res://assets/player/inside_female.png")
			if female:
				texture = female
		return texture

	func setup(layer: TileMapLayer, texture: Texture2D) -> void:
		floor_layer = layer
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		collision_layer = 0
		collision_mask = 0
		z_index = 20
		sprite = Sprite2D.new()
		sprite.texture = texture
		if texture:
			var s := 56.0 / maxf(1.0, float(texture.get_height()))
			sprite.scale = Vector2(s, s)
		sprite.z_index = 20
		add_child(sprite)
		camera = Camera2D.new()
		camera.position_smoothing_enabled = false
		camera.zoom = Vector2(0.9, 0.9)
		add_child(camera)

	func make_camera_current() -> void:
		if is_instance_valid(camera):
			camera.make_current()

	func _physics_process(delta: float) -> void:
		if Input.is_action_just_pressed("ui_cancel"):
			get_tree().quit()
			return
		var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if absf(dir.x) > 0.05:
			facing = 1.0 if dir.x > 0.0 else -1.0
			if is_instance_valid(sprite):
				sprite.flip_h = facing > 0.0
		var step := dir * PREVIEW_SPEED * delta
		if step.length_squared() < 0.0001:
			return
		var target := global_position + step
		if _can_stand(target):
			global_position = target
			return
		# Slide along painted edges instead of sticking.
		var slide_x := global_position + Vector2(step.x, 0.0)
		if absf(step.x) > 0.01 and _can_stand(slide_x):
			global_position = slide_x
			return
		var slide_y := global_position + Vector2(0.0, step.y)
		if absf(step.y) > 0.01 and _can_stand(slide_y):
			global_position = slide_y

	func _can_stand(world_pos: Vector2) -> bool:
		if not is_instance_valid(floor_layer):
			return false
		var samples := [
			world_pos,
			world_pos + Vector2(PREVIEW_RADIUS, 0),
			world_pos - Vector2(PREVIEW_RADIUS, 0),
			world_pos + Vector2(0, PREVIEW_RADIUS),
			world_pos - Vector2(0, PREVIEW_RADIUS),
		]
		for point in samples:
			var cell := floor_layer.local_to_map(floor_layer.to_local(point))
			if floor_layer.get_cell_source_id(cell) < 0:
				return false
		return true

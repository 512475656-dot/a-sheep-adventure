extends Node
class_name PaintedMap

const TILE := 80.0
var cells: Dictionary = {}

func clear() -> void:
	cells.clear()

func paint_cell(cell: Vector2i) -> void:
	cells[cell] = true

func erase_cell(cell: Vector2i) -> void:
	cells.erase(cell)

func has_cell(cell: Vector2i) -> bool:
	return cells.has(cell)

func has_cell_at(world_pos: Vector2) -> bool:
	return cells.has(world_to_cell(world_pos))

func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / TILE), floori(world_pos.y / TILE))

func fill_rect(rect: Rect2) -> void:
	var from := world_to_cell(rect.position)
	var to := world_to_cell(rect.end)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			cells[Vector2i(x, y)] = true

func fill_from_mask(mask: Node) -> void:
	if not is_instance_valid(mask):
		return
	var bounds: Rect2
	if mask.square_mode:
		bounds = mask.square_rect
	else:
		var points: PackedVector2Array = mask.path
		if points.is_empty():
			return
		var min_point := points[0]
		var max_point := points[0]
		for point in points:
			min_point = min_point.min(point)
			max_point = max_point.max(point)
		bounds = Rect2(min_point, max_point - min_point)
	var margin: float = float(mask.half_width_at(bounds.get_center())) + 160.0
	bounds = bounds.grow(margin)
	var from := world_to_cell(bounds.position)
	var to := world_to_cell(bounds.end)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var center := Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			if not mask.is_blocked_at(center, 0.0):
				cells[Vector2i(x, y)] = true

func cell_count() -> int:
	return cells.size()

func save_to(path: String) -> void:
	var data: Array = []
	for cell in cells.keys():
		data.append([cell.x, cell.y])
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"tile": TILE, "cells": data}))

func load_from(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data = parsed.get("cells", [])
	if typeof(data) != TYPE_ARRAY:
		return false
	clear()
	for pair in data:
		if typeof(pair) == TYPE_ARRAY and pair.size() >= 2:
			paint_cell(Vector2i(int(pair[0]), int(pair[1])))
	return true

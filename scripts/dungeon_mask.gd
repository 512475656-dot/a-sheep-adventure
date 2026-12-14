extends Node2D

const TILE := 200.0

func cell_size() -> float:
	return TILE

var path: PackedVector2Array = PackedVector2Array()
var half_width := 1200.0
var seed := 1337
var active := false
var arenas: Array = []
var square_mode := false
var square_rect := Rect2()
var map_data: Node

func setup_square(rect: Rect2, edge_seed := 1337) -> void:
	square_mode = true
	square_rect = rect
	active = true
	seed = edge_seed
	path = PackedVector2Array([rect.position + rect.size * 0.5 - Vector2(1, 0), rect.position + rect.size * 0.5 + Vector2(1, 0)])
	half_width = rect.size.x * 0.5
	z_index = 100
	queue_redraw()

func setup(corridor_path: PackedVector2Array, width: float, edge_seed := 1337, arena_spots: Array = []) -> void:
	path = corridor_path
	half_width = width
	seed = edge_seed
	arenas = arena_spots
	active = path.size() >= 2
	z_index = 100
	queue_redraw()

func half_width_at(pos: Vector2) -> float:
	var extra := 0.0
	for arena in arenas:
		var center: Vector2 = arena["pos"]
		var reach: float = arena["radius"]
		var d := pos.distance_to(center)
		if d < reach:
			var t := 1.0 - d / reach
			extra = maxf(extra, float(arena["bonus"]) * sin(t * PI * 0.5))
	return half_width + extra

var mask_redraw_accum := 0.0

func _process(delta: float) -> void:
	if not active:
		return
	mask_redraw_accum += delta
	if mask_redraw_accum >= 1.0 / 30.0:
		mask_redraw_accum = 0.0
		queue_redraw()

func _hash(x: int, y: int) -> int:
	var n := x * 374761393 + y * 668265263 + seed * 69069
	n = (n ^ (n >> 13)) & 0xFFFFFFFF
	n = (n * 1274126177) & 0xFFFFFFFF
	return (n ^ (n >> 16)) & 0xFFFFFFFF

func nearest_point(pos: Vector2) -> Vector2:
	if square_mode:
		return Vector2(
			clampf(pos.x, square_rect.position.x, square_rect.end.x),
			clampf(pos.y, square_rect.position.y, square_rect.end.y)
		)
	var best := path[0]
	var best_d := INF
	for i in range(path.size() - 1):
		var a := path[i]
		var b := path[i + 1]
		var ab := b - a
		var t := clampf((pos - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
		var p := a + ab * t
		var d := pos.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best

func project_path(pos: Vector2) -> Dictionary:
	var best := path[0]
	var best_d := INF
	var best_along := 0.0
	var cumulative := 0.0
	for i in range(path.size() - 1):
		var a := path[i]
		var b := path[i + 1]
		var ab := b - a
		var seg_len := maxf(0.001, ab.length())
		var t := clampf((pos - a).dot(ab) / (seg_len * seg_len), 0.0, 1.0)
		var p := a + ab * t
		var d := pos.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = p
			best_along = cumulative + t * seg_len
		cumulative += seg_len
	return {"point": best, "along": best_along}


func has_cell(cell: Vector2i) -> bool:
	return is_instance_valid(map_data) and map_data.has_cell(cell)

func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * TILE + TILE * 0.5, cell.y * TILE + TILE * 0.5)

func _astar(from: Vector2, to: Vector2, limit := 3500) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not is_instance_valid(map_data) or map_data.cell_count() <= 0:
		return out
	var start: Vector2i = map_data.world_to_cell(from)
	var goal: Vector2i = map_data.world_to_cell(to)
	if not has_cell(goal):
		return out
	var open: Array[Vector2i] = [start]
	var came := {start: start}
	var cost := {start: 0.0}
	var steps := 0
	while not open.is_empty() and steps < limit:
		steps += 1
		var best_i := 0
		var best_f := INF
		for i in open.size():
			var c: Vector2i = open[i]
			var f: float = float(cost[c]) + float(c.distance_squared_to(goal))
			if f < best_f:
				best_f = f
				best_i = i
		var current: Vector2i = open[best_i]
		if current == goal:
			break
		open.remove_at(best_i)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var n := current + Vector2i(dx, dy)
				if not has_cell(n):
					continue
				# Do not cut corners diagonally through walls.
				if dx != 0 and dy != 0:
					if not has_cell(current + Vector2i(dx, 0)) or not has_cell(current + Vector2i(0, dy)):
						continue
				var ng: float = float(cost[current]) + (1.4142 if dx != 0 and dy != 0 else 1.0)
				if not cost.has(n) or ng < float(cost[n]):
					cost[n] = ng
					came[n] = current
					if not open.has(n):
						open.append(n)
	if not came.has(goal):
		return out
	var cells: Array[Vector2i] = []
	var walk: Vector2i = goal
	while walk != start:
		cells.push_front(walk)
		walk = came[walk]
	out.append(from)
	var i := 0
	while i < cells.size():
		var j := mini(cells.size() - 1, i + 2)
		out.append(cell_center(cells[j]))
		i = j + 1
	return out

func find_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	if not active:
		var direct := PackedVector2Array()
		direct.append(to)
		return direct
	if line_clear(from, to):
		var direct := PackedVector2Array()
		direct.append(to)
		return direct
	var route := _astar(from, to)
	if route.size() > 1:
		return route
	return route_between(from, to)

func line_clear(from: Vector2, to: Vector2) -> bool:
	var length := from.distance_to(to)
	var steps := maxi(2, int(ceil(length / 55.0)))
	for i in range(1, steps):
		var point := from.lerp(to, float(i) / float(steps))
		if is_blocked_at(point, 14.0):
			return false
	return true

func route_between(from: Vector2, to: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	if not active:
		result.append(to)
		return result
	if line_clear(from, to):
		result.append(to)
		return result
	var a := project_path(from)
	var b := project_path(to)
	var start_along: float = a["along"]
	var end_along: float = b["along"]
	result.append(from)
	if absf(end_along - start_along) > 18.0:
		if start_along < end_along:
			result.append(a["point"])
			var cumulative := 0.0
			for i in range(path.size() - 1):
				cumulative += path[i].distance_to(path[i + 1])
				if cumulative > start_along + 20.0 and cumulative < end_along - 20.0:
					result.append(path[i + 1])
			result.append(b["point"])
		else:
			result.append(a["point"])
			var cumulative := 0.0
			var lengths: Array[float] = []
			for i in range(path.size() - 1):
				lengths.append(path[i].distance_to(path[i + 1]))
				cumulative += lengths[i]
			var remaining := cumulative
			for i in range(path.size() - 2, -1, -1):
				if remaining < start_along - 20.0 and remaining > end_along + 20.0:
					result.append(path[i])
				remaining -= lengths[i]
			result.append(b["point"])
	result.append(to)
	return result

func clamp_position(pos: Vector2) -> Vector2:
	if not active:
		return pos
	if square_mode:
		return Vector2(
			clampf(pos.x, square_rect.position.x + 34.0, square_rect.end.x - 34.0),
			clampf(pos.y, square_rect.position.y + 34.0, square_rect.end.y - 34.0)
		)
	var p := nearest_point(pos)
	var delta := pos - p
	var limit := half_width_at(pos) - 34.0
	if delta.length() > limit:
		delta = delta.normalized() * limit
	var out := p + delta
	var min_x := INF
	var max_x := -INF
	for point in path:
		min_x = minf(min_x, point.x)
		max_x = maxf(max_x, point.x)
	out.x = clampf(out.x, min_x + 30.0, max_x - 30.0)
	return out

func constrain_position(pos: Vector2, radius: float) -> Vector2:
	if not active:
		return pos
	if is_instance_valid(map_data) and map_data.cell_count() > 0:
		if not is_blocked_at(pos, radius):
			return pos
		var origin: Vector2i = map_data.world_to_cell(pos)
		var best := pos
		var best_d := INF
		for r in range(1, 8):
			for y in range(origin.y - r, origin.y + r + 1):
				for x in range(origin.x - r, origin.x + r + 1):
					if not map_data.has_cell(Vector2i(x, y)):
						continue
					var center := Vector2(x, y) * 80.0 + Vector2(40.0, 40.0)
					if is_blocked_at(center, radius):
						continue
					var d := center.distance_squared_to(pos)
					if d < best_d:
						best_d = d
						best = center
			if best_d < INF:
				return best
		return best
	if square_mode:
		return Vector2(
			clampf(pos.x, square_rect.position.x + radius + 4.0, square_rect.end.x - radius - 4.0),
			clampf(pos.y, square_rect.position.y + radius + 4.0, square_rect.end.y - radius - 4.0)
		)
	var p := nearest_point(pos)
	var delta := pos - p
	var limit := maxf(8.0, half_width_at(pos) - radius - 4.0)
	if delta.length() > limit:
		delta = delta.normalized() * limit
	var out := p + delta
	var attempts := 0
	while attempts < 6 and is_blocked_at(out, radius):
		out = out.lerp(p, 0.30)
		attempts += 1
	return out

func is_blocked_at(pos: Vector2, radius := 24.0) -> bool:
	if not active:
		return true
	if is_instance_valid(map_data) and map_data.cell_count() > 0:
		var samples: Array[Vector2] = [pos]
		if radius > 0.01:
			samples.append_array([pos + Vector2(radius, 0), pos - Vector2(radius, 0), pos + Vector2(0, radius), pos - Vector2(0, radius)])
		for point in samples:
			if not map_data.has_cell_at(point):
				return true
		return false
	if square_mode:
		for offset in [Vector2.ZERO, Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
			if not square_rect.has_point(pos + offset):
				return true
		return false
	if radius <= 0.01:
		return _is_point_blocked(pos)
	for offset in [Vector2.ZERO, Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		if _is_point_blocked(pos + offset):
			return true
	return false

func _is_point_blocked(sample: Vector2) -> bool:
	var tx := floori(sample.x / TILE)
	var ty := floori(sample.y / TILE)
	var center := Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)
	var p := nearest_point(center)
	var dist := center.distance_to(p)
	var noise := float(int(_hash(tx, ty) % 3) - 1) * 18.0
	return dist > half_width_at(sample) + noise

func _draw() -> void:
	if not active:
		return
	if is_instance_valid(map_data):
		return
	var cam := get_viewport().get_camera_2d()
	var view := get_viewport_rect().size
	var center := cam.get_screen_center_position() if cam else (square_rect.position + square_rect.size * 0.5 if square_mode else path[path.size() / 2])
	var view_rect := Rect2(center - view * 0.5, view)
	if square_mode:
		var black := Color.BLACK
		if view_rect.position.y < square_rect.position.y:
			draw_rect(Rect2(view_rect.position, Vector2(view_rect.size.x, square_rect.position.y - view_rect.position.y)), black)
		if view_rect.end.y > square_rect.end.y:
			draw_rect(Rect2(Vector2(view_rect.position.x, square_rect.end.y), Vector2(view_rect.size.x, view_rect.end.y - square_rect.end.y)), black)
		if view_rect.position.x < square_rect.position.x:
			draw_rect(Rect2(Vector2(view_rect.position.x, square_rect.position.y), Vector2(square_rect.position.x - view_rect.position.x, square_rect.size.y)), black)
		if view_rect.end.x > square_rect.end.x:
			draw_rect(Rect2(Vector2(square_rect.end.x, square_rect.position.y), Vector2(view_rect.end.x - square_rect.end.x, square_rect.size.y)), black)
		return
	var start_x := floori((center.x - view.x * 0.5 - TILE) / TILE)
	var end_x := ceili((center.x + view.x * 0.5 + TILE) / TILE)
	var start_y := floori((center.y - view.y * 0.5 - TILE) / TILE)
	var end_y := ceili((center.y + view.y * 0.5 + TILE) / TILE)
	for ty in range(start_y, end_y + 1):
		for tx in range(start_x, end_x + 1):
			var center_tile := Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)
			var p := nearest_point(center_tile)
			var dist := center_tile.distance_to(p)
			var noise := float(int(_hash(tx, ty) % 3) - 1) * 18.0
			var edge := half_width_at(center_tile) + noise
			if dist > edge:
				draw_rect(Rect2(tx * TILE, ty * TILE, TILE + 1.0, TILE + 1.0), Color.BLACK)


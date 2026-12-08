extends Node2D

const TILE := 100.0

var path: PackedVector2Array = PackedVector2Array()
var half_width := 1200.0
var seed := 1337
var active := false
var arenas: Array = []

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

func _process(_delta: float) -> void:
	if active:
		queue_redraw()

func _hash(x: int, y: int) -> int:
	var n := x * 374761393 + y * 668265263 + seed * 69069
	n = (n ^ (n >> 13)) & 0xFFFFFFFF
	n = (n * 1274126177) & 0xFFFFFFFF
	return (n ^ (n >> 16)) & 0xFFFFFFFF

func nearest_point(pos: Vector2) -> Vector2:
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

func clamp_position(pos: Vector2) -> Vector2:
	if not active:
		return pos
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
	for offset in [Vector2.ZERO, Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		var sample: Vector2 = pos + offset
		var tx := floori(sample.x / TILE)
		var ty := floori(sample.y / TILE)
		var center := Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)
		var p := nearest_point(center)
		var dist := center.distance_to(p)
		var noise := float(int(_hash(tx, ty) % 3) - 1) * 38.0
		if dist > half_width_at(sample) + noise:
			return true
	return false

func _draw() -> void:
	if not active:
		return
	var cam := get_viewport().get_camera_2d()
	var view := get_viewport_rect().size
	var center := cam.get_screen_center_position() if cam else path[path.size() / 2]
	var start_x := floori((center.x - view.x * 0.5 - TILE) / TILE)
	var end_x := ceili((center.x + view.x * 0.5 + TILE) / TILE)
	var start_y := floori((center.y - view.y * 0.5 - TILE) / TILE)
	var end_y := ceili((center.y + view.y * 0.5 + TILE) / TILE)
	for ty in range(start_y, end_y + 1):
		for tx in range(start_x, end_x + 1):
			var center_tile := Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)
			var p := nearest_point(center_tile)
			var dist := center_tile.distance_to(p)
			var noise := float(int(_hash(tx, ty) % 3) - 1) * 38.0
			var edge := half_width_at(center_tile) + noise
			if dist > edge:
				draw_rect(Rect2(tx * TILE, ty * TILE, TILE + 1.0, TILE + 1.0), Color.BLACK)

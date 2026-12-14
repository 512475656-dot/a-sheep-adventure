extends Node2D

## Draws the cave wall ring above the puddle layer. Kept separate from
## ArenaWorld._draw so the draw order is explicit:
##   world floor/props  ->  puddle layer  ->  wall layer  ->  actors
## Walls only cover cells that are not walkable, so puddles clipped at the
## wall boundary are simply hidden under the wall tiles.

const TILE := 80.0
var world: Node
var _acc := 0.0
var _cells: Dictionary = {}


func _process(delta: float) -> void:
	_acc += delta
	if _acc < 0.05:
		return
	_acc = 0.0
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(world):
		return
	var cam: Vector2 = world.call("camera_center")
	var view: Vector2 = get_viewport_rect().size
	var margin := 160.0
	var start_x := floori((cam.x - view.x * 0.5 - margin) / TILE)
	var end_x := ceili((cam.x + view.x * 0.5 + margin) / TILE)
	var start_y := floori((cam.y - view.y * 0.5 - margin) / TILE)
	var end_y := ceili((cam.y + view.y * 0.5 + margin) / TILE)
	_cells.clear()
	for ty in range(start_y, end_y + 1):
		for tx in range(start_x, end_x + 1):
			if bool(world.call("is_border_wall", tx, ty)):
				_cells[Vector2i(tx, ty)] = true
	for cell in _cells.keys():
		_draw_wall(cell.x, cell.y)


func _draw_wall(tx: int, ty: int) -> void:
	var rect := Rect2(tx * TILE, ty * TILE, TILE, TILE)
	var h: int = int(world.call("hash2", tx, ty, 53))
	var variants: Array = world.get("cave_wall_variants")
	if variants.is_empty():
		return
	var texture: Texture2D = variants[h % variants.size()]
	var value := 0.94 + float(h % 9) * 0.012
	draw_texture_rect(texture, rect, false, Color(value, value * 0.99, value * 0.955))
	# Top face catches light; bottom sinks into shadow.
	if not _cells.has(Vector2i(tx, ty - 1)):
		draw_rect(Rect2(rect.position, Vector2(TILE, 6.0)), Color(0.68, 0.665, 0.635, 0.50))
		draw_rect(Rect2(rect.position + Vector2(0.0, 6.0), Vector2(TILE, 4.0)), Color(0.10, 0.095, 0.085, 0.30))
	if not _cells.has(Vector2i(tx, ty + 1)):
		draw_rect(Rect2(rect.position + Vector2(0.0, TILE - 10.0), Vector2(TILE, 10.0)), Color(0.05, 0.05, 0.045, 0.35))
	if not _cells.has(Vector2i(tx - 1, ty)):
		draw_rect(Rect2(rect.position, Vector2(5.0, TILE)), Color(0.68, 0.665, 0.635, 0.28))
	if not _cells.has(Vector2i(tx + 1, ty)):
		draw_rect(Rect2(rect.position + Vector2(TILE - 7.0, 0.0), Vector2(7.0, TILE)), Color(0.05, 0.05, 0.045, 0.32))

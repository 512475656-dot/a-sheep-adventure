extends Node2D

## Draws floor props (bookshelves, tombstones, crates, trees...) above the
## puddle layer so water never covers them. Floor itself stays in
## ArenaWorld._draw. Final order inside world:
##   world._draw(floor) -> puddle -> ObjectLayer -> WallLayer -> game actors

const WorldScript = preload("res://scripts/arena_world.gd")
const TILE := 80.0
var world
var _acc := 0.0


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
	for ty in range(start_y, end_y + 1):
		for tx in range(start_x, end_x + 1):
			if not bool(world.call("cell_is_floor", tx, ty)):
				continue
			var biome: int = int(world.call("biome_at_world", Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)))
			_draw_prop(tx, ty, biome)


func _draw_prop(tx: int, ty: int, biome: int) -> void:
	if bool(world.call("near_spawn", tx, ty)):
		return
	var center := Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)
	match biome:
		0:
			if bool(world.call("is_road", tx, ty)):
				return
			var roll := int(world.call("hash2", tx, ty, 7)) % 1000
			var forest_mask := sin(tx * 0.045 + 0.7) + cos(ty * 0.055 - 1.1)
			if forest_mask > 0.9 and roll < 110:
				draw_texture_rect(WorldScript.TREE, Rect2(center - Vector2(56, 74), Vector2(112, 112)), false)
				draw_circle(Vector2(center.x, center.y + 30), 26, Color(0.02, 0.05, 0.03, 0.35))
			elif roll < 14:
				draw_texture_rect(WorldScript.ROCK, Rect2(center - Vector2(26, 26), Vector2(52, 52)), false)
			elif roll < 30:
				draw_texture_rect(WorldScript.BUSH, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false)
			elif roll < 46:
				draw_texture_rect(WorldScript.FLOWERS, Rect2(center - Vector2(20, 20), Vector2(40, 40)), false)
			elif roll < 50:
				draw_texture_rect(WorldScript.STUMP, Rect2(center - Vector2(27, 27), Vector2(54, 54)), false)
		1:
			if int(world.get("chapter")) == 1:
				var kind: int = int(world.call("desert_prop_kind", tx, ty))
				match kind:
					1:
						draw_circle(Vector2(center.x, center.y + 24), 30, Color(0.18, 0.10, 0.04, 0.24))
						draw_texture_rect(WorldScript.SAND_CHEST, Rect2(center - Vector2(34, 34), Vector2(68, 68)), false, Color(1.0, 0.93, 0.78))
					2:
						draw_circle(Vector2(center.x, center.y + 24), 25, Color(0.18, 0.10, 0.04, 0.24))
						draw_texture_rect(WorldScript.SAND_CROSS, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false, Color(0.88, 0.90, 0.86))
					3:
						draw_circle(Vector2(center.x, center.y + 24), 27, Color(0.18, 0.10, 0.04, 0.24))
						draw_texture_rect(WorldScript.SAND_TOMB, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false, Color(0.90, 0.82, 0.68))
				return
			var roll := int(world.call("hash2", tx, ty, 9)) % 1000
			if roll < 55:
				var rubble: Texture2D = world.call("cave_wall_texture")
				draw_rect(Rect2(center + Vector2(-44, 30), Vector2(88, 22)), Color(0, 0, 0, 0.32))
				draw_texture_rect(rubble, Rect2(center - Vector2(40, 44), Vector2(80, 80)), false, Color(0.92, 0.90, 0.86))
				draw_texture_rect(rubble, Rect2(center + Vector2(-40, -4), Vector2(80, 80)), false, Color(0.74, 0.72, 0.68))
			elif roll < 88:
				draw_texture_rect(WorldScript.CRATE, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false)
			elif roll < 104:
				draw_texture_rect(WorldScript.STATUE, Rect2(center - Vector2(34, 34), Vector2(68, 68)), false)
				draw_circle(center, 40, Color(0.55, 0.75, 1.0, 0.05))
			elif roll < 122:
				draw_texture_rect(WorldScript.TORCH, Rect2(center - Vector2(26, 26), Vector2(52, 52)), false)
				draw_circle(center, 52, Color(1.0, 0.45, 0.16, 0.12))
			elif roll < 130:
				var ruin: Texture2D = world.call("cave_wall_texture")
				draw_texture_rect(ruin, Rect2(center + Vector2(-90, -36), Vector2(80, 80)), false, Color(0.82, 0.80, 0.76))
				draw_texture_rect(ruin, Rect2(center + Vector2(-10, -36), Vector2(80, 80)), false, Color(0.82, 0.80, 0.76))
				draw_texture_rect(ruin, Rect2(center + Vector2(-50, -108), Vector2(80, 80)), false, Color(0.95, 0.93, 0.89))
				draw_rect(Rect2(center + Vector2(-92, 40), Vector2(164, 22)), Color(0, 0, 0, 0.3))
		_:
			var roll := int(world.call("hash2", tx, ty, 11)) % 1000
			if roll < 40:
				draw_texture_rect(WorldScript.STONE, Rect2(center - Vector2(40, 40), Vector2(80, 80)), false, Color("#5e2f2c"))
				draw_texture_rect(WorldScript.STONE, Rect2(center - Vector2(40, -38), Vector2(80, 80)), false, Color("#4a2525"))
			elif roll < 64:
				draw_texture_rect(WorldScript.CORE, Rect2(center - Vector2(34, 34), Vector2(68, 68)), false, Color("#e88754"))
				draw_circle(center, 44, Color(1.0, 0.35, 0.12, 0.08))
				draw_circle(center, 24, Color(1.0, 0.55, 0.2, 0.11))
			elif roll < 84:
				draw_texture_rect(WorldScript.CRATE, Rect2(center - Vector2(28, 28), Vector2(56, 56)), false, Color("#9c5a45"))
			elif roll < 94:
				draw_texture_rect(WorldScript.TORCH, Rect2(center - Vector2(26, 26), Vector2(52, 52)), false, Color("#ffb278"))
				draw_circle(center, 32, Color(1.0, 0.4, 0.12, 0.10))

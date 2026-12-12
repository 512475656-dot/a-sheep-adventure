extends Node2D
class_name ArenaWorld

const GRASS_CLEAN := preload("res://tiles/clean/grass_clean.png")
const GRASS_CLEAN_2 := preload("res://tiles/clean/grass_clean_2.png")
const DIRT_CLEAN := preload("res://tiles/clean/dirt_clean.png")
const TREE := preload("res://tiles/16x16/tree_1.png")
const ROCK := preload("res://tiles/16x16/rock_1.png")
const BUSH := preload("res://tiles/16x16/bush_1.png")
const FLOWERS := preload("res://tiles/16x16/flowers_red_1.png")
const STUMP := preload("res://tiles/16x16/stump.png")
const DUNGEON_FLOOR := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0048.png")
const DUNGEON_FLOOR_ALT := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0049.png")
const SAND_TILES := [
	preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0048.png"),
	preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0049.png"),
	preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0050.png"),
	preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0051.png"),
	preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0052.png"),
	preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0053.png"),
]
const SAND_CHEST := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0063.png")
const SAND_CROSS := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0064.png")
const SAND_TOMB := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0065.png")
const STONE := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0014.png")
const TORCH := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0029.png")
const CRATE := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0063.png")
const STATUE := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0019.png")
const FORGE_FLOOR := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0001.png")
const FORGE_FLOOR_ALT := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0000.png")
const CORE := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0082.png")
const WALL := preload("res://assets/kenney_tiny_dungeon/Tiles/tile_0040.png")
const CHAPTER_TINTS := [
	Color("#b08a6d"), Color("#8fa6b8"), Color("#86a77a"),
	Color("#b37a60"), Color("#8d7aa8")
]

const TILE := 80.0

var world_seed := 9137
var map_data: Node
var region_pixels := 48000.0
var spawn_tile := Vector2i(600, 600)
var chapter := 1
var floor_chapter := 1
var level_variant := 0
const DESERT_TINTS := [
	Color(0.88, 1.00, 1.26), Color(0.92, 0.96, 1.20), Color(0.84, 1.02, 1.24),
	Color(0.80, 0.94, 1.30), Color(0.90, 0.90, 1.26), Color(0.95, 0.99, 1.16)
]

func setup(region_size: float, spawn_origin := Vector2.ZERO, chapter_index := 1, level_index := 1) -> void:
	region_pixels = maxf(TILE, region_size)
	spawn_tile = Vector2i(floori(spawn_origin.x / TILE), floori(spawn_origin.y / TILE))
	chapter = clampi(chapter_index, 1, 5)
	# Chapter 1 deliberately reuses the chapter-2 (level 7) ground palette.
	floor_chapter = 2 if chapter == 1 else chapter
	level_variant = (maxi(1, level_index) - 1) % 6

var world_redraw_accum := 0.0
const WORLD_REDRAW_INTERVAL := 1.0 / 30.0

func _ready() -> void:
	build_cave_walls()
	queue_redraw()

func _process(delta: float) -> void:
	world_redraw_accum += delta
	if world_redraw_accum < WORLD_REDRAW_INTERVAL:
		return
	world_redraw_accum = 0.0
	queue_redraw()

func camera_center() -> Vector2:
	var camera := get_viewport().get_camera_2d()
	if camera:
		return camera.get_screen_center_position()
	return Vector2.ZERO

func hash2(x: int, y: int, salt := 0) -> int:
	var n: int = x * 374761393 + y * 668265263 + salt * 69069 + world_seed
	n = (n ^ (n >> 13)) & 0xFFFFFFFF
	n = (n * 1274126177) & 0xFFFFFFFF
	n = (n ^ (n >> 16)) & 0xFFFFFFFF
	return n

func biome_for_region(rx: int, ry: int) -> int:
	if rx >= 0 and rx <= 2 and ry >= 0 and ry <= 2:
		return 1
	var n := sin(rx * 0.42) * cos(ry * 0.37) + 0.55 * sin(rx * 0.19 + ry * 0.23) + 0.35 * cos(rx * 0.11 - ry * 0.13)
	if n > 0.55:
		return 0
	if n < -0.35:
		return 1
	return 1

func biome_at_world(pos: Vector2) -> int:
	var rx := floori(pos.x / region_pixels)
	var ry := floori(pos.y / region_pixels)
	return biome_for_region(rx, ry)

func is_road(tx: int, ty: int) -> bool:
	var road_y := 3.2 * sin(tx * 0.055) + 2.4 * sin(tx * 0.021 + 1.7)
	var road_x := 2.8 * sin(ty * 0.048 + 0.6) + 2.0 * sin(ty * 0.017 + 2.3)
	return absf(ty - road_y) < 1.5 or absf(tx - road_x) < 1.4

func desert_prop_kind(tx: int, ty: int) -> int:
	if chapter != 1 or near_spawn(tx, ty):
		return 0
	var roll := hash2(tx, ty, 77 + level_variant * 13) % 1000
	var threshold := 38 + level_variant * 3
	if roll < 22:
		return 1
	if roll < threshold:
		return 2 if roll % 2 == 0 else 3
	return 0

func near_spawn(tx: int, ty: int) -> bool:
	return absi(tx - spawn_tile.x) <= 2 and absi(ty - spawn_tile.y) <= 2

var wall_cells: Dictionary = {}

func _draw() -> void:
	var cam := camera_center()
	var view := get_viewport_rect().size
	var margin := 200.0
	var start_x := floori((cam.x - view.x * 0.5 - margin) / TILE)
	var end_x := ceili((cam.x + view.x * 0.5 + margin) / TILE)
	var start_y := floori((cam.y - view.y * 0.5 - margin) / TILE)
	var end_y := ceili((cam.y + view.y * 0.5 + margin) / TILE)
	# Resolve the border ring once per frame, then reuse it for shadows and tiles.
	wall_cells.clear()
	for ty in range(start_y - 1, end_y + 2):
		for tx in range(start_x - 1, end_x + 2):
			if is_border_wall(tx, ty):
				wall_cells[Vector2i(tx, ty)] = true
	for ty in range(start_y, end_y + 1):
		for tx in range(start_x, end_x + 1):
			if not cell_is_floor(tx, ty):
				continue
			var biome := biome_at_world(Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5))
			draw_floor_tile(tx, ty, biome)
	# Contact shadow where the boundary wall meets the walkable floor.
	for ty in range(start_y, end_y + 1):
		for tx in range(start_x, end_x + 1):
			if cell_is_floor(tx, ty):
				draw_wall_shadow(tx, ty)
	# One tile thick wall ring hugging the painted (walkable) cells. Drawn after the
	# props so ruins next to the border do not cut holes into the wall.
	for ty in range(start_y, end_y + 1):
		for tx in range(start_x, end_x + 1):
			if not cell_is_floor(tx, ty):
				continue
			var biome := biome_at_world(Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5))
			draw_prop_tile(tx, ty, biome)
	for cell in wall_cells.keys():
		draw_wall_tile(cell.x, cell.y)

func is_wall(tx: int, ty: int) -> bool:
	return wall_cells.has(Vector2i(tx, ty))

func cell_is_floor(tx: int, ty: int) -> bool:
	if not is_instance_valid(map_data):
		return true
	return map_data.has_cell(Vector2i(tx, ty))

func is_border_wall(tx: int, ty: int) -> bool:
	if not is_instance_valid(map_data) or cell_is_floor(tx, ty):
		return false
	# 8-neighbourhood: a cell that only touches the floor diagonally (the inside of
	# a corner) still has to get a block, otherwise every turn leaves a hole.
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			if cell_is_floor(tx + dx, ty + dy):
				return true
	return false

# The dungeon border is built as its own warm grey cave masonry instead of the
# blue Kenney brick: muddy stone courses, chipped blocks, dark crevices.
const CAVE_MORTAR := Color(0.112, 0.110, 0.104)
const CAVE_STONE := Color(0.315, 0.305, 0.288)
const CAVE_RIM := Color(0.68, 0.665, 0.635)

var cave_wall_variants: Array = []

func build_cave_walls() -> void:
	if not cave_wall_variants.is_empty():
		return
	for variant in 3:
		cave_wall_variants.append(ImageTexture.create_from_image(_build_cave_wall_image(variant)))

func _build_cave_wall_image(variant: int) -> Image:
	var px := int(TILE)
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	img.fill(CAVE_MORTAR)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137 + variant * 613
	var rows := [38, 42]
	var y := 0
	for row_index in rows.size():
		var row_height: int = rows[row_index]
		var x := 0
		if row_index == 1:
			x = -rng.randi_range(14, 26)
		while x < px:
			var w := rng.randi_range(34, 52)
			var tone := rng.randf_range(-0.030, 0.040)
			var block := Color(
				clampf(CAVE_STONE.r + tone, 0.0, 1.0),
				clampf(CAVE_STONE.g + tone * 0.96, 0.0, 1.0),
				clampf(CAVE_STONE.b + tone * 0.88, 0.0, 1.0)
			)
			var rect := Rect2i(x + 2, y + 2, w - 4, row_height - 4)
			img.fill_rect(rect, block)
			img.fill_rect(Rect2i(rect.position.x, rect.position.y, rect.size.x, 3), block.lightened(0.26))
			img.fill_rect(Rect2i(rect.position.x, rect.position.y + rect.size.y - 3, rect.size.x, 3), block.darkened(0.24))
			for chip in rng.randi_range(3, 6):
				var chip_x := rect.position.x + rng.randi_range(2, maxi(3, rect.size.x - 4))
				var chip_y := rect.position.y + rng.randi_range(4, maxi(5, rect.size.y - 5))
				img.fill_rect(
					Rect2i(chip_x, chip_y, rng.randi_range(1, 4), rng.randi_range(1, 3)),
					block.darkened(rng.randf_range(0.10, 0.28))
				)
			x += w
		y += row_height
	return img

func cave_wall_texture() -> Texture2D:
	if cave_wall_variants.is_empty():
		build_cave_walls()
	if not cave_wall_variants.is_empty():
		return cave_wall_variants[0]
	return WALL

func draw_wall_tile(tx: int, ty: int) -> void:
	var rect := Rect2(tx * TILE, ty * TILE, TILE, TILE)
	var h := hash2(tx, ty, 53)
	var texture: Texture2D = WALL
	if not cave_wall_variants.is_empty():
		texture = cave_wall_variants[h % cave_wall_variants.size()]
	var value := 0.94 + float(h % 9) * 0.012
	var tint := Color(value, value * 0.99, value * 0.955)
	draw_texture_rect(texture, rect, false, tint)
	# Light comes from the top-left: outer north/west faces catch it, east/south sink.
	if not cell_is_floor(tx, ty - 1) and not is_wall(tx, ty - 1):
		draw_rect(Rect2(rect.position, Vector2(TILE, 7.0)), Color(CAVE_RIM, 0.55))
		draw_rect(Rect2(rect.position + Vector2(0.0, 7.0), Vector2(TILE, 4.0)), Color(0.16, 0.15, 0.13, 0.25))
	if not cell_is_floor(tx - 1, ty) and not is_wall(tx - 1, ty):
		draw_rect(Rect2(rect.position, Vector2(5.0, TILE)), Color(CAVE_RIM, 0.30))
	if not cell_is_floor(tx + 1, ty) and not is_wall(tx + 1, ty):
		draw_rect(Rect2(rect.position + Vector2(TILE - 7.0, 0.0), Vector2(7.0, TILE)), Color(0.06, 0.055, 0.05, 0.30))
	# Grime where the wall foot meets the floor.
	if cell_is_floor(tx, ty + 1):
		draw_rect(Rect2(rect.position + Vector2(0.0, TILE - 16.0), Vector2(TILE, 16.0)), Color(0.07, 0.065, 0.055, 0.30))
	# Damp dirt seeping down the stones, so the ring reads as cave rock, not tiles.
	if h % 3 == 0:
		var stain_x := rect.position.x + float((h >> 9) % 52) + 6.0
		var stain_h := 22.0 + float((h >> 5) % 34)
		draw_rect(Rect2(Vector2(stain_x, rect.position.y + TILE - stain_h), Vector2(9.0, stain_h)), Color(0.14, 0.115, 0.08, 0.20))
	if h % 5 == 0:
		var dry_x := rect.position.x + float((h >> 13) % 58) + 4.0
		draw_rect(Rect2(Vector2(dry_x, rect.position.y + 12.0), Vector2(6.0, 14.0)), Color(0.46, 0.43, 0.38, 0.12))

func draw_wall_shadow(tx: int, ty: int) -> void:
	var origin := Vector2(tx * TILE, ty * TILE)
	if is_wall(tx, ty - 1):
		draw_rect(Rect2(origin, Vector2(TILE, 11.0)), Color(0.0, 0.0, 0.0, 0.24))
		draw_rect(Rect2(origin + Vector2(0.0, 11.0), Vector2(TILE, 7.0)), Color(0.0, 0.0, 0.0, 0.12))
	if is_wall(tx, ty + 1):
		draw_rect(Rect2(origin + Vector2(0.0, TILE - 9.0), Vector2(TILE, 9.0)), Color(0.0, 0.0, 0.0, 0.18))
	if is_wall(tx - 1, ty):
		draw_rect(Rect2(origin, Vector2(9.0, TILE)), Color(0.0, 0.0, 0.0, 0.20))
	if is_wall(tx + 1, ty):
		draw_rect(Rect2(origin + Vector2(TILE - 9.0, 0.0), Vector2(9.0, TILE)), Color(0.0, 0.0, 0.0, 0.20))

func draw_floor_tile(tx: int, ty: int, biome: int) -> void:
	var rect := Rect2(tx * TILE, ty * TILE, TILE, TILE)
	match biome:
		0:
			var patch := sin(tx * 0.035) * cos(ty * 0.045)
			var texture: Texture2D = GRASS_CLEAN if patch < 0.55 else GRASS_CLEAN_2
			if is_road(tx, ty):
				texture = DIRT_CLEAN
			draw_texture_rect(texture, rect, false)
		1:
			var h := hash2(tx, ty, 2)
			if floor_chapter == 1:
				var sand_index := h % 2
				if h % 17 == 0:
					sand_index = 1
				draw_texture_rect(SAND_TILES[sand_index], rect, false, DESERT_TINTS[level_variant])
				if h % 11 == 0:
					draw_circle(Vector2(tx * TILE + float(h % 54), ty * TILE + float((h >> 6) % 54)), 3.0, Color(0.34, 0.20, 0.10, 0.20))
			else:
				var texture := DUNGEON_FLOOR if (tx + ty) % 7 != 0 else DUNGEON_FLOOR_ALT
				var base_tint: Color = CHAPTER_TINTS[floor_chapter - 1]
				if chapter == 1:
					var variation := (float(level_variant) - 2.5) * 0.018
					base_tint = Color(
						clampf(base_tint.r + variation, 0.0, 1.0),
						clampf(base_tint.g + variation * 0.55, 0.0, 1.0),
						clampf(base_tint.b + variation * 0.25, 0.0, 1.0),
						base_tint.a
					)
				var floor_tint := base_tint if h % 3 != 0 else base_tint.darkened(0.10)
				draw_texture_rect(texture, rect, false, floor_tint)
				if tx % 5 == 0 or ty % 5 == 0:
					draw_line(Vector2(tx * TILE, ty * TILE), Vector2(tx * TILE + TILE, ty * TILE), Color(0.12, 0.07, 0.05, 0.25), 2.0)
					draw_line(Vector2(tx * TILE, ty * TILE), Vector2(tx * TILE, ty * TILE + TILE), Color(0.12, 0.07, 0.05, 0.25), 2.0)
				if h % 4 == 0:
					draw_rect(Rect2(tx * TILE + float(h % 56), ty * TILE + float((h >> 6) % 56), 7, 7), Color(0.26, 0.16, 0.10, 0.28))
				if h % 13 == 0:
					draw_line(Vector2(tx * TILE + 18, ty * TILE + 20), Vector2(tx * TILE + 52, ty * TILE + 60), Color(0.16, 0.09, 0.06, 0.45), 2.0)
		_:
			var h := hash2(tx, ty, 3)
			var texture := FORGE_FLOOR if (tx * 3 + ty) % 11 != 0 else FORGE_FLOOR_ALT
			draw_texture_rect(texture, rect, false, Color("#4a1a15") if h % 4 != 0 else Color("#38110e"))
			if h % 14 == 0:
				var start_point := Vector2(tx * TILE + float(h % 50), ty * TILE + 8)
				var end_point := Vector2(tx * TILE + 30 + float((h >> 6) % 40), ty * TILE + 72)
				draw_line(start_point, end_point, Color(0.30, 0.05, 0.03, 0.55), 2.5)
				draw_line(start_point, end_point, Color(1.0, 0.38, 0.10, 0.32), 1.2)
			if h % 211 == 0:
				var pool := Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)
				draw_circle(pool, 28, Color("#240b08"))
				draw_circle(pool, 22, Color(0.95, 0.30, 0.08, 0.42))
				draw_circle(pool, 26, Color(1.0, 0.55, 0.18, 0.16))
			if h % 7 == 0:
				draw_line(Vector2(tx * TILE + 12, ty * TILE + 18), Vector2(tx * TILE + 58, ty * TILE + 66), Color(0.12, 0.02, 0.02, 0.45), 2.0)

func draw_prop_tile(tx: int, ty: int, biome: int) -> void:
	if near_spawn(tx, ty):
		return
	var center := Vector2(tx * TILE + TILE * 0.5, ty * TILE + TILE * 0.5)
	match biome:
		0:
			if is_road(tx, ty):
				return
			var roll := hash2(tx, ty, 7) % 1000
			var forest_mask := sin(tx * 0.045 + 0.7) + cos(ty * 0.055 - 1.1)
			if forest_mask > 0.9 and roll < 110:
				draw_texture_rect(TREE, Rect2(center - Vector2(56, 74), Vector2(112, 112)), false)
				draw_circle(Vector2(center.x, center.y + 30), 26, Color(0.02, 0.05, 0.03, 0.35))
			elif roll < 14:
				draw_texture_rect(ROCK, Rect2(center - Vector2(26, 26), Vector2(52, 52)), false)
			elif roll < 30:
				draw_texture_rect(BUSH, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false)
			elif roll < 46:
				draw_texture_rect(FLOWERS, Rect2(center - Vector2(20, 20), Vector2(40, 40)), false)
			elif roll < 50:
				draw_texture_rect(STUMP, Rect2(center - Vector2(27, 27), Vector2(54, 54)), false)
		1:
			if chapter == 1:
				var kind := desert_prop_kind(tx, ty)
				match kind:
					1:
						draw_circle(Vector2(center.x, center.y + 24), 30, Color(0.18, 0.10, 0.04, 0.24))
						draw_texture_rect(SAND_CHEST, Rect2(center - Vector2(34, 34), Vector2(68, 68)), false, Color(1.0, 0.93, 0.78))
					2:
						draw_circle(Vector2(center.x, center.y + 24), 25, Color(0.18, 0.10, 0.04, 0.24))
						draw_texture_rect(SAND_CROSS, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false, Color(0.88, 0.90, 0.86))
					3:
						draw_circle(Vector2(center.x, center.y + 24), 27, Color(0.18, 0.10, 0.04, 0.24))
						draw_texture_rect(SAND_TOMB, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false, Color(0.90, 0.82, 0.68))
				return
			var roll := hash2(tx, ty, 9) % 1000
			if roll < 55:
				var rubble := cave_wall_texture()
				draw_rect(Rect2(center + Vector2(-44, 30), Vector2(88, 22)), Color(0, 0, 0, 0.32))
				draw_texture_rect(rubble, Rect2(center - Vector2(40, 44), Vector2(80, 80)), false, Color(0.92, 0.90, 0.86))
				draw_texture_rect(rubble, Rect2(center + Vector2(-40, -4), Vector2(80, 80)), false, Color(0.74, 0.72, 0.68))
			elif roll < 88:
				draw_texture_rect(CRATE, Rect2(center - Vector2(32, 32), Vector2(64, 64)), false)
			elif roll < 104:
				draw_texture_rect(STATUE, Rect2(center - Vector2(34, 34), Vector2(68, 68)), false)
				draw_circle(center, 40, Color(0.55, 0.75, 1.0, 0.05))
			elif roll < 122:
				draw_texture_rect(TORCH, Rect2(center - Vector2(26, 26), Vector2(52, 52)), false)
				draw_circle(center, 52, Color(1.0, 0.45, 0.16, 0.12))
			elif roll < 130:
				var ruin := cave_wall_texture()
				draw_texture_rect(ruin, Rect2(center + Vector2(-90, -36), Vector2(80, 80)), false, Color(0.82, 0.80, 0.76))
				draw_texture_rect(ruin, Rect2(center + Vector2(-10, -36), Vector2(80, 80)), false, Color(0.82, 0.80, 0.76))
				draw_texture_rect(ruin, Rect2(center + Vector2(-50, -108), Vector2(80, 80)), false, Color(0.95, 0.93, 0.89))
				draw_rect(Rect2(center + Vector2(-92, 40), Vector2(164, 22)), Color(0, 0, 0, 0.3))
		_:
			var roll := hash2(tx, ty, 11) % 1000
			if roll < 40:
				draw_texture_rect(STONE, Rect2(center - Vector2(40, 40), Vector2(80, 80)), false, Color("#5e2f2c"))
				draw_texture_rect(STONE, Rect2(center - Vector2(40, -38), Vector2(80, 80)), false, Color("#4a2525"))
			elif roll < 64:
				draw_texture_rect(CORE, Rect2(center - Vector2(34, 34), Vector2(68, 68)), false, Color("#e88754"))
				draw_circle(center, 44, Color(1.0, 0.35, 0.12, 0.08))
				draw_circle(center, 24, Color(1.0, 0.55, 0.2, 0.11))
			elif roll < 84:
				draw_texture_rect(CRATE, Rect2(center - Vector2(28, 28), Vector2(56, 56)), false, Color("#9c5a45"))
			elif roll < 94:
				draw_texture_rect(TORCH, Rect2(center - Vector2(26, 26), Vector2(52, 52)), false, Color("#ffb278"))
				draw_circle(center, 32, Color(1.0, 0.4, 0.12, 0.10))

func draw_fireflies(cam: Vector2) -> void:
	var cell := 240.0
	var start_x := floori((cam.x - 760) / cell)
	var end_x := ceili((cam.x + 760) / cell)
	var start_y := floori((cam.y - 520) / cell)
	var end_y := ceili((cam.y + 520) / cell)
	var tint := Color("#9ef7a8")
	var biome := biome_at_world(cam)
	if biome == 1:
		tint = Color("#8fd0ec")
	elif biome == 2:
		tint = Color("#ff9a5e")
	for cy in range(start_y, end_y + 1):
		for cx in range(start_x, end_x + 1):
			var h := hash2(cx, cy, 21)
			if h % 3 == 0:
				continue
			var base := Vector2(cx * cell + float(h % 200), cy * cell + float((h >> 8) % 200))
			var drift := Vector2(sin(Time.get_ticks_msec() * 0.001 + h) * 12.0, cos(Time.get_ticks_msec() * 0.0013 + h) * 10.0)
			var point := base + drift
			var pulse := 1.6 + sin(Time.get_ticks_msec() * 0.003 + float(h)) * 0.9
			draw_circle(point, pulse + 7.0, Color(tint, 0.05))
			draw_circle(point, pulse + 2.0, Color(tint, 0.18))
			draw_rect(Rect2(point - Vector2(pulse, pulse), Vector2(pulse * 2, pulse * 2)), Color(tint, 0.75))

extends Node2D

var life := 0.75
var total := 0.75
var radius := 110.0
var phase := 0.0

func setup(world_pos: Vector2, blast_radius := 110.0) -> void:
	global_position = world_pos
	radius = blast_radius

func _ready() -> void:
	z_index = 9
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	queue_redraw()

func _process(delta: float) -> void:
	life -= delta
	phase += delta
	queue_redraw()
	if life <= 0.0:
		queue_free()

func _draw() -> void:
	var t := clampf(1.0 - life / total, 0.0, 1.0)
	var fade := clampf(1.0 - t, 0.0, 1.0)
	if t < 0.20:
		var gather := t / 0.20
		draw_circle(Vector2.ZERO, radius * (0.16 + gather * 0.30), Color(1.0, 0.34, 0.04, 0.22 + gather * 0.30))
		draw_circle(Vector2.ZERO, radius * (0.08 + gather * 0.16), Color(1.0, 0.88, 0.45, 0.45 + gather * 0.35))
		draw_arc(Vector2.ZERO, radius * (1.0 - gather * 0.55), 0, TAU, 56, Color(1.0, 0.48, 0.10, 0.42 * gather), 3.0)
		for i in 24:
			var a := TAU * float(i) / 24.0 + phase * 1.8
			var dist := radius * (1.0 - gather * 0.92) * (0.55 + 0.35 * sin(phase * 4.0 + i))
			var p := Vector2.RIGHT.rotated(a) * dist
			draw_line(p, p + Vector2.RIGHT.rotated(a + PI) * 18.0 * (1.0 - gather), Color(1.0, 0.62, 0.14, 0.65 * gather), 2.0)
			draw_circle(p, 2.5 + 2.0 * gather, Color(1.0, 0.86, 0.38, 0.75 * gather))
		return
	var burst := clampf((t - 0.20) / 0.80, 0.0, 1.0)
	var r := radius * (0.52 + burst * 0.38)
	draw_circle(Vector2.ZERO, r * 0.82, Color(1.0, 0.20, 0.02, 0.34 * fade))
	draw_circle(Vector2.ZERO, r * 0.56, Color(1.0, 0.52, 0.08, 0.60 * fade))
	draw_circle(Vector2.ZERO, r * 0.30, Color(1.0, 0.92, 0.56, 0.88 * fade))
	draw_arc(Vector2.ZERO, r - 3.0, 0, TAU, 56, Color(1.0, 0.34, 0.03, 0.98 * fade), 6.0)
	draw_arc(Vector2.ZERO, r * 0.72, 0, TAU, 48, Color(1.0, 0.78, 0.24, 0.82 * fade), 3.0)
	draw_arc(Vector2.ZERO, r * 0.90, 0, TAU, 52, Color(1.0, 0.94, 0.70, 0.44 * fade), 1.5)
	for i in 18:
		var a := TAU * float(i) / 18.0 + phase * 0.9
		var dir := Vector2.RIGHT.rotated(a)
		var base := dir * r * 0.40
		var tip := dir * r * (0.78 + 0.10 * sin(phase * 7.0 + i))
		var side := dir.orthogonal() * (9.0 + 5.0 * (0.5 + 0.5 * sin(phase * 9.0 + i)))
		draw_colored_polygon(PackedVector2Array([base - side, tip, base + side]), Color(1.0, 0.30 + 0.18 * (i % 3), 0.03, 0.30 * fade))
	for i in 22:
		var a := TAU * float(i) / 22.0 + phase * 1.2
		var p := Vector2.RIGHT.rotated(a) * r * (0.30 + 0.45 * sin(phase * 5.0 + i))
		var flame_len := (18.0 + 22.0 * (0.5 + 0.5 * sin(phase * 8.0 + i))) * fade
		flame_len = minf(flame_len, maxf(0.0, r - 4.0 - p.length()))
		var tip := p + Vector2.RIGHT.rotated(a) * flame_len
		draw_line(p, tip, Color(1.0, 0.48, 0.04, 0.72 * fade), 4.0)
		draw_circle(p, 4.0 + 3.0 * fade, Color(1.0, 0.86, 0.34, 0.78 * fade))
	for i in 10:
		var a := -TAU * float(i) / 10.0 + phase * 0.4
		var p := Vector2.RIGHT.rotated(a) * r * 0.80
		draw_circle(p, 11.0 * fade, Color(0.22, 0.12, 0.06, 0.26 * fade))
		draw_circle(p + Vector2(0, -7), 6.0 * fade, Color(0.36, 0.20, 0.08, 0.20 * fade))

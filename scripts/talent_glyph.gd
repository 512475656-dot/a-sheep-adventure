extends Control
class_name TalentGlyph

var talent_id := ""
var tint := Color("#ffffff")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(id: String, color: Color) -> void:
	talent_id = id
	tint = color
	queue_redraw()

func _draw() -> void:
	var c := tint.lightened(0.18)
	var dim := Color(c, 0.82)
	var w := 2.1
	var center := Vector2(16, 16)
	match talent_id:
		"vitality":
			_polygon([Vector2(0, -9), Vector2(7, -5), Vector2(7, 3), Vector2(0, 9), Vector2(-7, 3), Vector2(-7, -5)], c, w)
			_line([Vector2(-3.5, 0), Vector2(3.5, 0)], c, w)
			_line([Vector2(0, -3.5), Vector2(0, 3.5)], c, w)
		"damage_reduction":
			_polygon([Vector2(0, -9), Vector2(8, -4), Vector2(7, 4), Vector2(0, 9), Vector2(-7, 4), Vector2(-8, -4)], c, w)
			_arc(Vector2(0, 0), 4.5, -2.4, 2.4, dim, w)
			_line([Vector2(-3, 4), Vector2(0, 1), Vector2(3, 4)], dim, w)
		"lifesteal":
			_polygon([Vector2(0, -9), Vector2(5, -3), Vector2(5, 2), Vector2(0, 7), Vector2(-5, 2), Vector2(-5, -3)], c, w)
			_arc(Vector2(0, -1), 3.0, 0.2, 2.9, dim, w)
			_line([Vector2(1, 1), Vector2(4, 4), Vector2(1, 4)], dim, w)
		"dash_extra":
			for i in 3:
				var x := -6.0 + i * 5.0
				_line([Vector2(x, -7), Vector2(x + 5, 0), Vector2(x, 7)], c if i < 2 else dim, w + 0.3)
			_line([Vector2(-8, 8), Vector2(8, 8)], dim, 1.2)
		"dash_cooldown":
			_polygon([Vector2(-6, -8), Vector2(6, -8), Vector2(2, 0), Vector2(6, 8), Vector2(-6, 8), Vector2(-2, 0)], c, w)
			_line([Vector2(-4, -5), Vector2(4, -5)], dim, w)
			_line([Vector2(-4, 5), Vector2(4, 5)], dim, w)
			_line([Vector2(-8, -1), Vector2(-4, -1)], dim, 1.4)
		"move_speed":
			_line([Vector2(-8, -2), Vector2(-2, -2), Vector2(5, -8)], c, w)
			_line([Vector2(-8, 1), Vector2(0, 1), Vector2(7, -5)], c, w)
			_line([Vector2(-8, 4), Vector2(-1, 4), Vector2(6, -1)], c, w)
			_line([Vector2(-9, 8), Vector2(9, 8)], dim, 1.2)
		"chest_luck":
			_rect(Rect2(-8, -4, 16, 10), c, w)
			_line([Vector2(-8, -1), Vector2(8, -1)], c, w)
			_polygon([Vector2(0, -9), Vector2(2, -5), Vector2(6.5, -5), Vector2(3, -2), Vector2(4, 2.5), Vector2(0, 0), Vector2(-4, 2.5), Vector2(-3, -2), Vector2(-6.5, -5), Vector2(-2, -5)], dim, 1.4)
			_line([Vector2(-1, 2), Vector2(1, 2)], dim, 2)
		"pickup_range":
			_arc(Vector2(0, -2), 7.0, PI, TAU, c, w)
			_line([Vector2(-7, -2), Vector2(-7, 3)], c, w)
			_line([Vector2(7, -2), Vector2(7, 3)], c, w)
			_line([Vector2(-7, 3), Vector2(-5, 6)], c, w)
			_line([Vector2(7, 3), Vector2(5, 6)], c, w)
			_arc(Vector2(0, 0), 11.0, 3.6, 5.8, dim, 1.2)
		"level_heal":
			_line([Vector2(-7, 7), Vector2(-2, -2), Vector2(6, -8)], c, w)
			_line([Vector2(-7, 7), Vector2(1, 5), Vector2(6, -8)], c, w)
			_line([Vector2(-7, 7), Vector2(-8, 0)], dim, 1.5)
			_line([Vector2(3, -9), Vector2(3, -4)], c, w)
			_line([Vector2(0.5, -6.5), Vector2(5.5, -6.5)], c, w)
		"orbit_strength":
			_arc(Vector2.ZERO, 8.5, 0.2, TAU - 0.2, c, 1.8)
			_sword(Vector2(8, -2), 7.0, -0.7, c)
			_sword(Vector2(-5, 6), 6.0, 2.4, dim)
			_sword(Vector2(2, 10), 5.0, -2.2, dim)
			_circle(Vector2.ZERO, 1.8, c, 1.5)
		"blade_strength":
			_sword(Vector2(0, 0), 15.0, -PI * 0.5, c)
			_line([Vector2(-3, -8), Vector2(-10, -3)], dim, 1.6)
			_line([Vector2(-3, -4), Vector2(-9, 2)], dim, 1.6)
			_line([Vector2(3, -8), Vector2(10, -3)], dim, 1.6)
			_line([Vector2(3, -4), Vector2(9, 2)], dim, 1.6)
		"blade_size":
			_sword(Vector2(0, 0), 13.0, -PI * 0.5, c)
			_line([Vector2(-9, -8), Vector2(-13, -11)], dim, 1.5)
			_line([Vector2(9, -8), Vector2(13, -11)], dim, 1.5)
			_line([Vector2(-11, 8), Vector2(-14, 11)], dim, 1.5)
			_line([Vector2(11, 8), Vector2(14, 11)], dim, 1.5)
		"initial_orbit":
			_sword(Vector2(0, 0), 13.0, -PI * 0.5, c)
			_arc(Vector2.ZERO, 8.5, 0.2, TAU - 0.2, dim, 1.4)
			_circle(Vector2(8, 0), 1.8, c, 1.5)
		"crit_chance":
			_sword(Vector2(-2, 1), 14.0, -PI * 0.75, c)
			_sword(Vector2(2, 1), 14.0, -PI * 0.25, dim)
			_arc(Vector2(8, -8), 3.5, 0, TAU, c, 1.4)
			_circle(Vector2(8, -8), 1.2, c, 1.5)
		"crit_damage":
			_polygon([Vector2(0, -9), Vector2(2, -3), Vector2(8, -2), Vector2(3, 2), Vector2(5, 8), Vector2(0, 4), Vector2(-5, 8), Vector2(-3, 2), Vector2(-8, -2), Vector2(-2, -3)], c, 1.5)
			_arc(Vector2.ZERO, 11, 0, TAU, dim, 1.2)
			_circle(Vector2.ZERO, 2.2, c, 1.5)
		"boss_damage":
			_sword(Vector2(0, -2), 14.0, -PI * 0.5, c)
			_polygon([Vector2(-8, 7), Vector2(0, 12), Vector2(8, 7)], dim, 1.8)
			_line([Vector2(-4, 4), Vector2(4, 4)], dim, 1.4)
			_line([Vector2(-6, 9), Vector2(6, 9)], dim, 1.0)
		"rune_mark":
			_polygon([Vector2(0, -9), Vector2(8, -4.5), Vector2(8, 4.5), Vector2(0, 9), Vector2(-8, 4.5), Vector2(-8, -4.5)], c, w)
			_line([Vector2(-3, -4), Vector2(3, -4), Vector2(0, 1), Vector2(3, 5)], dim, 1.8)
			_circle(Vector2(0, 0), 1.2, c, 1.5)
		"scabbard_cap":
			_rect(Rect2(-8, -2, 16, 11), c, w)
			_line([Vector2(-8, 2), Vector2(8, 2)], dim, 1.5)
			_sword(Vector2(0, -2), 13.0, -PI * 0.5, c)
		"spirit_stone":
			_polygon([Vector2(0, -9), Vector2(7, -3), Vector2(5, 6), Vector2(0, 9), Vector2(-5, 6), Vector2(-7, -3)], c, w)
			_line([Vector2(0, -9), Vector2(0, 9)], dim, 1.2)
			_line([Vector2(-7, -3), Vector2(7, -3)], dim, 1.2)
		"gold_gain":
			_circle(Vector2(-3, 3), 6.2, c, false, w)
			_circle(Vector2(3, -1), 6.2, dim, false, w)
			_line([Vector2(0, -1), Vector2(0, 3)], dim, 1.4)
			_line([Vector2(-2, 1), Vector2(2, 1)], dim, 1.4)
		"xp_gain":
			_polygon([Vector2(-9, -6), Vector2(0, -3), Vector2(9, -6), Vector2(9, 6), Vector2(0, 9), Vector2(-9, 6)], c, w)
			_line([Vector2(0, -3), Vector2(0, 9)], dim, 1.4)
			_polygon([Vector2(0, -10), Vector2(1.5, -6), Vector2(6, -5.5), Vector2(2.5, -2.5), Vector2(3.5, 2), Vector2(0, -0.5), Vector2(-3.5, 2), Vector2(-2.5, -2.5), Vector2(-6, -5.5), Vector2(-1.5, -6)], dim, 1.2)
		"initial_spirit":
			_sword(Vector2(2, 0), 14.0, -PI * 0.5, c)
			_line([Vector2(-4, -7), Vector2(-8, -11)], dim, 1.5)
			_line([Vector2(-5, -1), Vector2(-11, -4)], dim, 1.5)
			_line([Vector2(-5, 5), Vector2(-11, 6)], dim, 1.5)
			_line([Vector2(-3, 10), Vector2(-8, 14)], dim, 1.5)
		"orbit_spin":
			_arc(Vector2.ZERO, 8.5, 0.2, 4.8, c, 2.2)
			_polygon([Vector2(7, -7), Vector2(11, -5), Vector2(6, -2)], c, 1.5)
			_arc(Vector2.ZERO, 4.0, 3.4, 6.0, dim, 1.5)
			_circle(Vector2.ZERO, 1.5, c, 1.5)
		"orbit_gift":
			_polygon([Vector2(0, -10), Vector2(2.5, -3), Vector2(10, -3), Vector2(4, 2), Vector2(6, 10), Vector2(0, 5), Vector2(-6, 10), Vector2(-4, 2), Vector2(-10, -3), Vector2(-2.5, -3)], c, 1.4)
			_circle(Vector2.ZERO, 3.0, dim, false, 1.2)
			_circle(Vector2.ZERO, 7.5, Color(c, 0.35), false, 1.0)
		"sword_drop":
			_sword(Vector2(0, -3), 14.0, -PI * 0.5, c)
			_line([Vector2(0, 6), Vector2(0, 12)], dim, 1.6)
			_line([Vector2(-3, 9), Vector2(0, 12), Vector2(3, 9)], dim, 1.6)
			_circle(Vector2(-8, -7), 1.5, c, 1.5)
			_circle(Vector2(8, -4), 1.0, c, 1.5)
		"spirit_extra":
			for i in 3:
				var offset := Vector2((i - 1) * 7.0, (i - 1) * -2.0)
				_sword(offset, 12.0, -PI * 0.5 + (i - 1) * 0.12, c if i == 1 else dim)
			_line([Vector2(-8, 9), Vector2(8, 9)], dim, 1.2)
		"facility_character":
			_circle(Vector2(0, -6), 4.2, c, false, 2.0)
			_line([Vector2(-6, 7), Vector2(-4, -1), Vector2(0, 1), Vector2(4, -1), Vector2(6, 7)], c, 2.0)
			_line([Vector2(-4, -1), Vector2(-8, 4)], dim, 1.8)
			_line([Vector2(4, -1), Vector2(8, 4)], dim, 1.8)
			_line([Vector2(-2, 8), Vector2(-2, 12)], dim, 1.8)
			_line([Vector2(2, 8), Vector2(2, 12)], dim, 1.8)
		"facility_sword":
			_sword(Vector2(0, 0), 20.0, -PI * 0.5, c)
			_line([Vector2(-4, 6), Vector2(4, 6)], dim, 1.6)
			_polygon([Vector2(-9, -6), Vector2(-5, -8), Vector2(-6, -3)], dim, 1.5)
		"revive":
			_polygon([Vector2(0, -9), Vector2(4, -3), Vector2(6, 2), Vector2(2, 7), Vector2(0, 10), Vector2(-3, 6), Vector2(-6, 1), Vector2(-3, -4)], c, 1.8)
			_arc(Vector2.ZERO, 8.0, -0.4, 3.8, dim, 1.6)
			_polygon([Vector2(7, -8), Vector2(11, -7), Vector2(8, -3)], dim, 1.5)
			_line([Vector2(0, 1), Vector2(0, 7)], dim, 1.4)
			_line([Vector2(-3, 4), Vector2(3, 4)], dim, 1.4)
		_:
			_circle(Vector2.ZERO, 8.0, c, false, w)

func _line(points: Array, color: Color, width := 2.0) -> void:
	var packed := PackedVector2Array()
	for p in points:
		packed.append(Vector2(16, 16) + p)
	draw_polyline(packed, color, width, 1.5)

func _polygon(points: Array, color: Color, width := 2.0) -> void:
	var packed := PackedVector2Array()
	for p in points:
		packed.append(Vector2(16, 16) + p)
	if packed.size() > 1:
		packed.append(packed[0])
	draw_polyline(packed, color, width, 1.5)

func _rect(rect: Rect2, color: Color, width := 2.0) -> void:
	var r := Rect2(Vector2(16, 16) + rect.position, rect.size)
	draw_rect(r, color, false, width)

func _circle(center: Vector2, radius: float, color: Color, filled := false, width := 2.0) -> void:
	if filled:
		draw_circle(Vector2(16, 16) + center, radius, color)
	else:
		draw_arc(Vector2(16, 16) + center, radius, 0, TAU, 28, color, width, 1.5)

func _arc(center: Vector2, radius: float, from: float, to: float, color: Color, width := 2.0) -> void:
	draw_arc(Vector2(16, 16) + center, radius, from, to, 24, color, width, 1.5)

func _sword(center: Vector2, length: float, angle: float, color: Color) -> void:
	var dir := Vector2.RIGHT.rotated(angle)
	var tip := center + dir * length * 0.58
	var pommel := center - dir * length * 0.42
	_line([pommel, tip], color, 2.0)
	var guard_center := center - dir * 4.0
	var side := dir.orthogonal() * 4.0
	_line([guard_center + side, guard_center - side], color, 1.8)
	_line([pommel - dir * 2.0, pommel], color, 2.2)
	_circle(tip, 1.0, color, 1.5)


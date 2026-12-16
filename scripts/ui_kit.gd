extends RefCounted

## Shared design tokens + widget builders for 练气一千年.
## Load it with `const UiKit := preload("res://scripts/ui_kit.gd")`.
## Ink-and-jade identity: warm paper text on deep ink glass, gold for currency,
## jade for energy/positive, crimson for danger, azure for info, violet for talent.

const INK := Color("#080B0E")
const PANEL := Color(0.035, 0.047, 0.055, 0.94)
const PANEL_SOFT := Color(0.055, 0.071, 0.079, 0.84)
const PANEL_HI := Color(0.086, 0.106, 0.114, 0.96)
const LINE := Color(0.74, 0.84, 0.86, 0.16)
const LINE_HI := Color(0.82, 0.92, 0.94, 0.40)
const TEXT := Color("#F4EFE6")
const TEXT_DIM := Color("#AEBDBB")
const TEXT_FAINT := Color("#788684")
const GOLD := Color("#F2C46B")
const JADE := Color("#7FE6B0")
const AZURE := Color("#8FD8FF")
const CRIMSON := Color("#E4553F")
const VIOLET := Color("#B49BFF")

# 4/8 rhythm
const S1 := 4.0
const S2 := 8.0
const S3 := 12.0
const S4 := 16.0
const S5 := 24.0
const S6 := 32.0

const R_SM := 6.0
const R_MD := 10.0
const R_LG := 14.0

const F_DISPLAY := 30
const F_TITLE := 24
const F_HEAD := 18
const F_BODY := 15
const F_LABEL := 13
const F_MICRO := 11


static func box(bg: Color, radius := R_MD, border := LINE, border_width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = int(radius)
	s.corner_radius_top_right = int(radius)
	s.corner_radius_bottom_left = int(radius)
	s.corner_radius_bottom_right = int(radius)
	s.border_color = border
	s.set_border_width_all(int(border_width))
	s.content_margin_left = S3
	s.content_margin_right = S3
	s.content_margin_top = S2
	s.content_margin_bottom = S2
	return s


static func soft_box(bg := PANEL_SOFT, radius := R_MD) -> StyleBoxFlat:
	var s := box(bg, radius, Color(0, 0, 0, 0), 0)
	return s


static func panel(bg := PANEL, radius := R_MD, border := LINE) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box(bg, radius, border))
	return p


## Removes the plate entirely: the panel keeps its size and children but draws
## nothing, so the HUD floats on the game art instead of sitting on a black slab.
static func strip_plate(p: Control) -> void:
	if p:
		p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())


## Square, borderless icon button used for HUD actions. The caller adds the icon
## as a TextureRect child so its pixel size stays crisp.
static func dress_icon_button(b: Button, tint := TEXT) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = ""
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.10)
	hover.set_corner_radius_all(8)
	b.add_theme_stylebox_override("hover", hover)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(1, 1, 1, 0.18)
	pressed.set_corner_radius_all(8)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_color_override("icon_normal_color", tint)
	b.add_theme_color_override("icon_hover_color", Color.WHITE)
	b.add_theme_color_override("icon_pressed_color", tint.lightened(0.2))
	b.add_theme_color_override("font_color", tint)


static func text_label(font: Font, text: String, size: int, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.92))
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


## Button with real hover / press / disabled / focus states.
## primary = filled accent (main call to action), otherwise a glass secondary.
static func dress_button(b: Button, accent := GOLD, primary := false) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var base_bg := accent.darkened(0.55) if primary else PANEL_SOFT
	var hover_bg := accent.darkened(0.40) if primary else Color(0.12, 0.15, 0.16, 0.92)
	var press_bg := accent.darkened(0.62) if primary else Color(0.16, 0.20, 0.21, 0.96)
	var border := accent if primary else LINE
	b.add_theme_stylebox_override("normal", box(base_bg, R_MD, border, 1))
	b.add_theme_stylebox_override("hover", box(hover_bg, R_MD, accent.lightened(0.15), 1))
	b.add_theme_stylebox_override("pressed", box(press_bg, R_MD, accent.lightened(0.05), 1))
	b.add_theme_stylebox_override("disabled", box(Color(0.10, 0.12, 0.13, 0.55), R_MD, LINE, 1))
	var focus := box(Color(0, 0, 0, 0), R_MD + 2.0, accent, 2)
	focus.content_margin_left = S3
	focus.content_margin_right = S3
	focus.content_margin_top = S2
	focus.content_margin_bottom = S2
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_color_override("font_color", TEXT if not primary else Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", TEXT)
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.67, 0.66, 0.72))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	b.add_theme_constant_override("outline_size", 2)
	b.add_theme_font_size_override("font_size", F_BODY)


## Small key hint chip, e.g. "SPACE".
static func key_chip(font: Font, key_text: String) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box(Color(0.10, 0.13, 0.14, 0.92), R_SM, LINE_HI, 1))
	p.custom_minimum_size = Vector2(0, 20)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := text_label(font, key_text, F_MICRO, TEXT_DIM)
	l.position = Vector2(6, 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

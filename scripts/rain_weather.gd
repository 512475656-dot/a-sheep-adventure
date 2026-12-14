extends CanvasLayer
class_name RainWeather

const RAIN_SHADER = preload("res://shaders/rain.gdshader")
const PUDDLE_SHADER = preload("res://shaders/puddle.gdshader")

var camera: Camera2D
var puddle_layer: ColorRect
var rain_layer: ColorRect
var mask_source: Node
var world_node: Node
var walkable_image: Image
var walkable_texture: ImageTexture
var mask_timer := 0.0
var mask_last_camera := Vector2.INF
var mask_origin := Vector2.ZERO
var mask_world_size := Vector2(1600.0, 900.0)

@export_group("Rain")
@export_range(0.01, 0.5, 0.005) var rain_thickness := 0.075:
	set(value):
		rain_thickness = value
		_apply_shader_params()
@export_range(0.0, 1.5, 0.01) var rain_density := 0.8:
	set(value):
		rain_density = value
		_apply_shader_params()
@export_range(-60.0, 60.0, 1.0) var rain_angle_degrees := 18.0:
	set(value):
		rain_angle_degrees = value
		_apply_shader_params()
@export_range(0.2, 3.0, 0.01) var rain_brightness := 1.0:
	set(value):
		rain_brightness = value
		_apply_shader_params()
@export_range(0.2, 1.8, 0.01) var rain_length := 0.75:
	set(value):
		rain_length = value
		_apply_shader_params()
@export_range(0.2, 3.0, 0.01) var rain_speed := 1.0:
	set(value):
		rain_speed = value
		_apply_shader_params()
@export var rain_color := Color(0.65, 0.82, 0.95, 0.80):
	set(value):
		rain_color = value
		_apply_shader_params()

@export_group("Puddle")
@export_range(30.0, 500.0, 1.0) var puddle_scale := 110.0:
	set(value):
		puddle_scale = value
		_apply_shader_params()
@export_range(0.0, 2.0, 0.01) var reflection_strength := 1.0:
	set(value):
		reflection_strength = value
		_apply_shader_params()
@export_range(0.0, 5.0, 0.01) var shape_variation := 0.30:
	set(value):
		shape_variation = value
		_apply_shader_params()
@export_range(0.0, 5.0, 0.01) var size_random := 0.55:
	set(value):
		size_random = value
		_apply_shader_params()
@export_range(0.2, 2.0, 0.01) var puddle_brightness := 1.0:
	set(value):
		puddle_brightness = value
		_apply_shader_params()
@export_range(0.0, 2.0, 0.01) var ripple_strength := 1.0:
	set(value):
		ripple_strength = value
		_apply_shader_params()
@export_range(0.25, 2.5, 0.01) var ripple_size := 1.0:
	set(value):
		ripple_size = value
		_apply_shader_params()
@export_range(0.0, 12.0, 1.0) var ripple_count := 8.0:
	set(value):
		ripple_count = value
		_apply_shader_params()
@export_range(0.0, 1.0, 0.01) var depth_strength := 0.7:
	set(value):
		depth_strength = value
		_apply_shader_params()
@export var water_color := Color(0.22, 0.60, 0.66, 1.0):
	set(value):
		water_color = value
		_apply_shader_params()
@export var rim_color := Color(0.55, 0.86, 0.90, 1.0):
	set(value):
		rim_color = value
		_apply_shader_params()

func setup(camera_node: Camera2D, mask_node: Node = null, puddle_parent: Node = null) -> void:
	if OS.get_cmdline_user_args().has("rain_extreme"):
		rain_angle_degrees = 60.0
		rain_thickness = 0.5
		rain_length = 1.8
		rain_speed = 3.0
		rain_density = 1.5
		rain_brightness = 3.0
	if OS.get_cmdline_user_args().has("rain_max"):
		rain_length = 1.8
		rain_speed = 3.0
		rain_density = 1.5
		rain_thickness = 0.12
	if OS.get_cmdline_user_args().has("puddle_max"):
		shape_variation = 5.0
		size_random = 5.0
	camera = camera_node
	mask_source = mask_node
	world_node = puddle_parent

func _ready() -> void:
	layer = 1
	var view_size := get_viewport().get_visible_rect().size
	walkable_image = Image.create(192, 108, false, Image.FORMAT_RGBA8)
	walkable_image.fill(Color.WHITE)
	walkable_texture = ImageTexture.create_from_image(walkable_image)

	puddle_layer = ColorRect.new()
	puddle_layer.color = Color.WHITE
	puddle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var puddle_material := ShaderMaterial.new()
	puddle_material.shader = PUDDLE_SHADER
	puddle_layer.material = puddle_material
	if is_instance_valid(world_node):
		# Drawn with the world: above the floor, below enemies/player.
		puddle_layer.position = Vector2(-20000.0, -20000.0)
		puddle_layer.size = Vector2(40000.0, 40000.0)
		world_node.add_child(puddle_layer)
		world_node.move_child(puddle_layer, 0)
	else:
		puddle_layer.position = Vector2.ZERO
		puddle_layer.size = view_size
		add_child(puddle_layer)

	rain_layer = ColorRect.new()
	rain_layer.color = Color.WHITE
	rain_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rain_layer.position = Vector2.ZERO
	rain_layer.size = view_size
	var rain_material := ShaderMaterial.new()
	rain_material.shader = RAIN_SHADER
	rain_layer.material = rain_material
	add_child(rain_layer)
	_apply_shader_params()

func _apply_shader_params() -> void:
	if is_instance_valid(rain_layer):
		var rain_mat := rain_layer.material as ShaderMaterial
		if rain_mat:
			rain_mat.set_shader_parameter("rain_thickness", rain_thickness)
			rain_mat.set_shader_parameter("rain_density", rain_density)
			rain_mat.set_shader_parameter("rain_angle_degrees", rain_angle_degrees)
			rain_mat.set_shader_parameter("rain_brightness", rain_brightness)
			rain_mat.set_shader_parameter("rain_length", rain_length)
			rain_mat.set_shader_parameter("rain_speed", rain_speed)
			rain_mat.set_shader_parameter("rain_color", rain_color)
	if is_instance_valid(puddle_layer):
		var puddle_mat := puddle_layer.material as ShaderMaterial
		if puddle_mat:
			puddle_mat.set_shader_parameter("puddle_scale", puddle_scale)
			puddle_mat.set_shader_parameter("reflection_strength", reflection_strength)
			puddle_mat.set_shader_parameter("shape_variation", shape_variation)
			puddle_mat.set_shader_parameter("size_random", size_random)
			puddle_mat.set_shader_parameter("puddle_brightness", puddle_brightness)
			puddle_mat.set_shader_parameter("ripple_strength", ripple_strength)
			puddle_mat.set_shader_parameter("ripple_size", ripple_size)
			puddle_mat.set_shader_parameter("ripple_count", ripple_count)
			puddle_mat.set_shader_parameter("depth_strength", depth_strength)
			puddle_mat.set_shader_parameter("water_color", water_color)
			puddle_mat.set_shader_parameter("rim_color", rim_color)
			puddle_mat.set_shader_parameter("walkable_mask", walkable_texture)
			puddle_mat.set_shader_parameter("mask_origin", mask_origin)
			puddle_mat.set_shader_parameter("mask_world_size", mask_world_size)
			puddle_mat.set_shader_parameter("use_walkable_mask", is_instance_valid(mask_source))

func set_parameter(param: String, value: float) -> void:
	match param:
		"rain_thickness":
			rain_thickness = value
		"rain_density":
			rain_density = value
		"rain_angle_degrees":
			rain_angle_degrees = value
		"rain_brightness":
			rain_brightness = value
		"rain_length":
			rain_length = value
		"rain_speed":
			rain_speed = value
		"puddle_scale":
			puddle_scale = value
		"reflection_strength":
			reflection_strength = value
		"shape_variation":
			shape_variation = value
		"size_random":
			size_random = value
		"puddle_brightness":
			puddle_brightness = value
		"ripple_strength":
			ripple_strength = value
		"ripple_size":
			ripple_size = value
		"ripple_count":
			ripple_count = value
		"depth_strength":
			depth_strength = value

func set_color_parameter(param: String, color: Color) -> void:
	match param:
		"rain_color":
			rain_color = color
		"water_color":
			water_color = color
		"rim_color":
			rim_color = color

func set_weather_visible(on: bool) -> void:
	visible = on
	if is_instance_valid(puddle_layer):
		puddle_layer.visible = on
	if is_instance_valid(rain_layer):
		rain_layer.visible = on

func _process(delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(camera) or not is_instance_valid(puddle_layer):
		return
	var mat := puddle_layer.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("camera_pos", camera.get_screen_center_position())
		mat.set_shader_parameter("view_size", get_viewport().get_visible_rect().size)
	if is_instance_valid(mask_source):
		mask_timer += delta
		var camera_moved := camera.get_screen_center_position().distance_to(mask_last_camera) > 0.45 * mask_world_size.x
		if mask_timer >= 0.90 or camera_moved or mask_last_camera == Vector2.INF:
			mask_timer = 0.0
			mask_last_camera = camera.get_screen_center_position()
			_update_walkable_mask()
		_set_mask_uniforms(true)
	else:
		_set_mask_uniforms(false)

func _set_mask_uniforms(enabled: bool) -> void:
	var puddle_mat := puddle_layer.material as ShaderMaterial if is_instance_valid(puddle_layer) else null
	if puddle_mat:
		puddle_mat.set_shader_parameter("use_walkable_mask", enabled)
		puddle_mat.set_shader_parameter("mask_origin", mask_origin)
		puddle_mat.set_shader_parameter("mask_world_size", mask_world_size)

func _update_walkable_mask() -> void:
	if not is_instance_valid(mask_source) or not is_instance_valid(walkable_image) or not is_instance_valid(camera):
		return
	var center := camera.get_screen_center_position()
	var view := get_viewport().get_visible_rect().size
	mask_world_size = view * 1.7
	mask_origin = center - mask_world_size * 0.5
	var w := walkable_image.get_width()
	var h := walkable_image.get_height()
	for y in h:
		for x in w:
			var uv := Vector2((float(x) + 0.5) / float(w), (float(y) + 0.5) / float(h))
			var world := mask_origin + uv * mask_world_size
			var blocked := bool(mask_source.call("is_blocked_at", world, 0.0))
			walkable_image.set_pixel(x, y, Color(1, 1, 1, 0.0 if blocked else 1.0))
	if is_instance_valid(walkable_texture):
		walkable_texture.update(walkable_image)

extends CanvasLayer
class_name PostProcessLayer

const COLOR_GRADE_SHADER = preload("res://shaders/color_grade.gdshader")

var board: ColorRect
var material_layer: ShaderMaterial

func _ready() -> void:
	layer = 2
	board = ColorRect.new()
	board.color = Color.WHITE
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.position = Vector2.ZERO
	board.size = get_viewport().get_visible_rect().size
	material_layer = ShaderMaterial.new()
	material_layer.shader = COLOR_GRADE_SHADER
	board.material = material_layer
	add_child(board)
	visible = false

func set_param(param: String, value: float) -> void:
	visible = true
	if not is_instance_valid(material_layer):
		return
	match param:
		"brightness":
			material_layer.set_shader_parameter("brightness", value)
		"contrast":
			material_layer.set_shader_parameter("contrast", value)
		"saturation":
			material_layer.set_shader_parameter("saturation", value)
		"hue_shift":
			material_layer.set_shader_parameter("hue_shift", value)
		"vignette":
			material_layer.set_shader_parameter("vignette", value)

func enable() -> void:
	visible = true

extends ColorRect

var player: EmberPlayer
var material_instance: ShaderMaterial

func setup(target_player: EmberPlayer) -> void:
	player = target_player
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.BLACK
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform vec2 light_center = vec2(0.5, 0.5);
uniform float light_radius = 0.55;
uniform float softness = 0.14;
void fragment() {
	float d = distance(SCREEN_UV, light_center);
	float shade = smoothstep(light_radius, light_radius + softness, d);
	COLOR = vec4(0.0, 0.0, 0.0, shade * 0.94);
}
"""
	material_instance = ShaderMaterial.new()
	material_instance.shader = shader
	material = material_instance

func _process(_delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(material_instance):
		return
	var view := get_viewport_rect().size
	if view.x <= 1.0:
		return
	var screen := get_viewport().get_canvas_transform() * player.global_position
	material_instance.set_shader_parameter("light_center", Vector2(screen.x / view.x, screen.y / view.y))

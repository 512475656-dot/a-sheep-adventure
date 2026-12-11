shader_type canvas_item;
render_mode unshaded;

uniform vec2 camera_pos = vec2(0.0, 0.0);
uniform vec2 view_size = vec2(1600.0, 900.0);
uniform vec4 water_color : source_color = vec4(0.01, 0.07, 0.32, 1.0);
uniform vec4 rim_color : source_color = vec4(0.30, 0.58, 0.68, 1.0);
uniform float puddle_scale = 110.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.62;
uniform float reflection_strength : hint_range(0.0, 2.0) = 1.0;
uniform float shape_variation : hint_range(0.0, 1.5) = 0.30;
uniform float size_random : hint_range(0.0, 1.5) = 0.55;
uniform float puddle_brightness : hint_range(0.2, 2.0) = 1.0;
uniform float ripple_strength : hint_range(0.0, 2.0) = 1.0;
uniform float ripple_size : hint_range(0.25, 2.5) = 1.0;
uniform sampler2D walkable_mask : filter_linear, repeat_disable;
uniform bool use_walkable_mask = false;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 world = camera_pos + (SCREEN_UV - vec2(0.5)) * view_size;
	vec2 warp = vec2(
		sin(world.x * 0.0081 + world.y * 0.0027),
		cos(world.y * 0.0073 - world.x * 0.0019)
	) * shape_variation * 4.5;
	vec2 field = world + warp;
	vec2 cell = floor(field / max(1.0, puddle_scale));
	vec2 local = field / max(1.0, puddle_scale) - cell - vec2(0.5);
	float seed = hash21(cell);
	float exists = step(0.56 - wetness * 0.08, seed);
	vec2 off1 = (vec2(hash21(cell + vec2(3.1, 7.4)), hash21(cell + vec2(9.2, 1.3))) - vec2(0.5)) * 0.12;
	vec2 off2 = (vec2(hash21(cell + vec2(1.7, 5.3)), hash21(cell + vec2(6.4, 8.8))) - vec2(0.5)) * 0.16;
	vec2 off3 = (vec2(hash21(cell + vec2(4.4, 2.8)), hash21(cell + vec2(8.1, 6.2))) - vec2(0.5)) * 0.20;
	float base_radius = 0.14 + hash21(cell + vec2(5.7, 2.2)) * 0.20;
	float radius1 = base_radius * (1.0 + (hash21(cell + vec2(2.9, 4.1)) - 0.5) * size_random * 2.6);
	float radius2 = base_radius * (0.35 + hash21(cell + vec2(7.1, 1.9)) * 0.55) * (1.0 + (hash21(cell + vec2(6.3, 8.7)) - 0.5) * size_random * 2.0);
	float radius3 = base_radius * (0.25 + hash21(cell + vec2(4.8, 9.4)) * 0.45) * (1.0 + (hash21(cell + vec2(2.2, 6.7)) - 0.5) * size_random * 1.6);
	radius1 = min(radius1, 0.48 - length(off1));
	radius2 = min(radius2, 0.48 - length(off2));
	radius3 = min(radius3, 0.48 - length(off3));
	float d1 = length(local - off1) / max(0.04, radius1);
	float d2 = length(local - off2) / max(0.04, radius2);
	float d3 = length(local - off3) / max(0.04, radius3);
	float shape_warp = sin(local.x * 11.0 + cell.y * 1.7) + cos(local.y * 9.0 + cell.x * 2.1);
	d1 += shape_warp * 0.10 * (0.25 + shape_variation);
	d2 += shape_warp * 0.07 * (0.20 + shape_variation);
	d3 += shape_warp * 0.05 * (0.20 + shape_variation);
	float puddle = exists * max(max(smoothstep(1.0, 0.60, d1), smoothstep(1.0, 0.58, d2) * 0.82), smoothstep(1.0, 0.56, d3) * 0.64);

	vec2 ripple_cell = cell * max(1.0, puddle_scale);
	vec2 ripple_center = ripple_cell + vec2(hash21(cell + vec2(3.1, 7.4)), hash21(cell + vec2(9.2, 1.3))) * max(1.0, puddle_scale);
	float phase = fract(TIME * 0.40 + seed * 4.7);
	float radius = (8.0 + phase * 38.0) * ripple_size;
	float dist = length(field - ripple_center);
	float ripple = smoothstep(3.2, 0.0, abs(dist - radius)) * (1.0 - phase) * puddle;
	float glint = smoothstep(4.0, 0.0, dist) * (1.0 - phase) * 0.35 * puddle;
	float ripple_mask = clamp(ripple * ripple_strength, 0.0, 1.0);
	float edge = smoothstep(0.02, 0.20, puddle) * (1.0 - smoothstep(0.55, 0.90, puddle));
	float reflection = clamp((ripple_mask * 0.55 + glint * 0.20 + edge * 0.35) * reflection_strength, 0.0, 1.0);
	vec3 color = mix(water_color.rgb, rim_color.rgb, reflection) * puddle_brightness;
	if (puddle > 0.005) {
		vec2 reflect_uv = SCREEN_UV + vec2(
			sin(world.y * 0.075 + TIME * 0.6),
			cos(world.x * 0.063 - TIME * 0.4)
		) * 0.0035 * ripple_strength + vec2(0.0, 0.012);
		vec3 reflected = texture(screen_texture, reflect_uv).rgb;
		float mirror = clamp(puddle * reflection_strength * 0.45, 0.0, 0.45);
		color = mix(color, reflected * 1.05 + water_color.rgb * 0.16, mirror);
	}
	color = mix(color, water_color.rgb, puddle * 0.28);
	float alpha = (puddle * 0.48 + edge * 0.08 + ripple_mask * 0.24) * wetness;
	float walk = 1.0;
	if (use_walkable_mask) {
		walk = texture(walkable_mask, SCREEN_UV).a;
	}
	alpha *= walk;
	COLOR = vec4(color, clamp(alpha, 0.0, 0.56));
}

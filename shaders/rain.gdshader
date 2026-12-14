shader_type canvas_item;
render_mode unshaded;

uniform vec2 camera_pos = vec2(0.0, 0.0);
uniform vec2 view_size = vec2(1600.0, 900.0);
uniform vec4 rain_color : source_color = vec4(0.65, 0.82, 0.95, 0.80);
uniform float rain_thickness : hint_range(0.01, 0.5) = 0.075;
uniform float rain_density : hint_range(0.0, 1.5) = 0.8;
uniform float rain_angle_degrees : hint_range(-60.0, 60.0) = 18.0;
uniform float rain_length : hint_range(0.2, 1.8) = 0.75;
uniform float rain_brightness : hint_range(0.2, 3.0) = 1.0;
uniform float rain_speed : hint_range(0.2, 3.0) = 1.0;
uniform float intensity : hint_range(0.0, 2.0) = 0.85;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 world = SCREEN_UV * view_size + camera_pos;
	float angle = radians(rain_angle_degrees);
	world = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle))) * world;
	vec2 uv = world / vec2(1600.0, 900.0);

	vec3 cold_tint = vec3(0.08, 0.14, 0.18);
	float tint_alpha = 0.035;
	float rain = 0.0;

	for (int layer = 0; layer < 4; layer++) {
		float fl = float(layer);
		vec2 p = uv * vec2(22.0, 13.0);
		p.x += p.y * 0.28;
		float column = floor(p.x * 0.5);
		float speed = 2.6 + hash21(vec2(column, fl * 7.3)) * 2.6;
		p.y -= TIME * speed * rain_speed;
		p += vec2(fl * 7.31 + hash21(vec2(fl, 3.7)) * 9.0, fl * 3.17);

		vec2 grid = p * vec2(6.0 + fl * 2.2, 2.2);
		vec2 id = floor(grid);
		vec2 f = fract(grid);
		float h = hash21(id + fl * 19.0);
		float threshold = clamp(1.0 - rain_density * 0.28, 0.35, 0.98);
		float selected = smoothstep(threshold, threshold + 0.08, h);
		float x_jitter = 0.40 + (h - 0.5) * 0.42 + (hash21(id + 41.0) - 0.5) * 0.18;
		float x_line = smoothstep(rain_thickness * (0.7 + h * 0.8), rain_thickness * 0.08, abs(f.x - x_jitter));
		float length_norm = clamp(rain_length, 0.2, 1.8) * (0.55 + h * 0.9);
		length_norm = clamp(length_norm, 0.08, 1.0);
		float ly = f.y / max(0.1, length_norm);
		float y_fade = smoothstep(0.0, 0.20, ly) * (1.0 - smoothstep(0.60, 1.0, ly));
		if (ly > 1.0) { y_fade = 0.0; }
		rain += selected * x_line * y_fade * (0.32 + fl * 0.07);
	}

	float alpha = clamp(rain * intensity, 0.0, 0.82) * rain_color.a;
	vec3 color = mix(cold_tint, rain_color.rgb * rain_brightness, clamp(rain * 1.8, 0.0, 0.75));
	COLOR = vec4(color, tint_alpha + alpha);
}

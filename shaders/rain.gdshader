shader_type canvas_item;
render_mode unshaded;

uniform float intensity : hint_range(0.0, 2.0) = 0.8;
uniform float rain_density : hint_range(0.0, 1.5) = 0.8;
uniform float rain_thickness : hint_range(0.01, 0.5) = 0.075;
uniform float rain_angle_degrees : hint_range(-60.0, 60.0) = 18.0;
uniform float rain_brightness : hint_range(0.2, 3.0) = 1.0;
uniform float rain_length : hint_range(0.2, 1.8) = 0.75;
uniform vec4 rain_color : source_color = vec4(0.65, 0.82, 0.95, 0.80);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float angle = radians(rain_angle_degrees);
	vec2 centered = uv - vec2(0.5);
	uv = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle))) * centered + vec2(0.5);
	vec3 cold_tint = vec3(0.08, 0.14, 0.18);
	float tint_alpha = 0.035;
	float rain = 0.0;

	for (int layer = 0; layer < 3; layer++) {
		float fl = float(layer);
		vec2 p = uv * vec2(22.0, 13.0);
		p.x += p.y * 0.28;
		p.y -= TIME * (3.2 + fl * 1.6);
		p += vec2(fl * 7.31, fl * 3.17);

		vec2 grid = p * vec2(7.0 + fl * 2.0, 2.4);
		vec2 id = floor(grid);
		vec2 f = fract(grid);
		float h = hash21(id + fl * 19.0);
		float threshold = clamp(1.0 - rain_density * 0.28, 0.35, 0.98);
		float selected = smoothstep(threshold, threshold + 0.08, h);
		float x_line = smoothstep(rain_thickness, rain_thickness * 0.08, abs(f.x - 0.40 - h * 0.16));
		float length_norm = clamp(rain_length, 0.2, 1.8);
		float ly = f.y / length_norm;
		float y_fade = smoothstep(0.0, 0.20, ly) * smoothstep(1.0, 0.56, ly);
		rain += selected * x_line * y_fade * (0.34 + fl * 0.08);
	}

	float alpha = clamp(rain * intensity, 0.0, 0.82) * rain_color.a;
	vec3 color = mix(cold_tint, rain_color.rgb * rain_brightness, clamp(rain * 1.8, 0.0, 0.75));
	COLOR = vec4(color, tint_alpha + alpha);
}

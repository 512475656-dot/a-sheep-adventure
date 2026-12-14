shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float brightness : hint_range(0.2, 2.0) = 1.0;
uniform float contrast : hint_range(0.2, 2.0) = 1.0;
uniform float saturation : hint_range(0.0, 2.0) = 1.0;
uniform float hue_shift : hint_range(-180.0, 180.0) = 0.0;
uniform float vignette : hint_range(0.0, 1.0) = 0.0;

vec3 rgb_to_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 source = texture(screen_texture, SCREEN_UV);
	vec3 color = source.rgb;
	color = (color - vec3(0.5)) * contrast + vec3(0.5);
	color *= brightness;
	vec3 hsv = rgb_to_hsv(color);
	hsv.x = fract(hsv.x + hue_shift / 360.0);
	hsv.y = clamp(hsv.y * saturation, 0.0, 1.0);
	color = hsv_to_rgb(hsv);
	vec2 vignette_uv = SCREEN_UV * 2.0 - 1.0;
	float vignette_dist = dot(vignette_uv, vignette_uv);
	float vignette_alpha = smoothstep(0.28, 1.65, vignette_dist) * vignette;
	color *= 1.0 - vignette_alpha * 0.88;
	COLOR = vec4(clamp(color, 0.0, 1.0), source.a);
}

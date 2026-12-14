shader_type canvas_item;
render_mode unshaded;

uniform vec2 camera_pos = vec2(0.0, 0.0);
uniform vec2 view_size = vec2(1600.0, 900.0);
uniform vec4 water_color : source_color = vec4(0.22, 0.60, 0.66, 1.0);
uniform vec4 rim_color : source_color = vec4(0.55, 0.86, 0.90, 1.0);
uniform float puddle_scale = 110.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.70;
uniform float shape_variation : hint_range(0.0, 5.0) = 0.30;
uniform float size_random : hint_range(0.0, 5.0) = 0.55;
uniform float puddle_brightness : hint_range(0.2, 2.0) = 1.0;
uniform float ripple_strength : hint_range(0.0, 2.0) = 1.0;
uniform float ripple_size : hint_range(0.25, 2.5) = 1.0;
uniform float ripple_count : hint_range(0.0, 12.0) = 8.0;
uniform float depth_strength : hint_range(0.0, 1.0) = 0.7;
uniform float reflection_strength : hint_range(0.0,2.0) = 1.0;
uniform sampler2D walkable_mask : filter_linear, repeat_disable;
uniform bool use_walkable_mask = false;
uniform vec2 mask_origin = vec2(0.0, 0.0);
uniform vec2 mask_world_size = vec2(1600.0, 900.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Metaball density of one cell (three blobs). Smooth falloff (1-d) so blobs in
// neighbouring cells merge into one continuous shape instead of hard overlaps.
float cell_density(vec2 c, vec2 local, float shape_var, float size_rnd, float wet) {
	float seed = hash21(c);
	if (seed < 0.56 - wet * 0.08) {
		return 0.0;
	}
	vec2 off1 = (vec2(hash21(c + vec2(3.1, 7.4)), hash21(c + vec2(9.2, 1.3))) - vec2(0.5)) * 0.10;
	vec2 off2 = (vec2(hash21(c + vec2(1.7, 5.3)), hash21(c + vec2(6.4, 8.8))) - vec2(0.5)) * 0.14;
	vec2 off3 = (vec2(hash21(c + vec2(4.4, 2.8)), hash21(c + vec2(8.1, 6.2))) - vec2(0.5)) * 0.17;
	float base_radius = 0.15 + hash21(c + vec2(5.7, 2.2)) * 0.19;
	float radius1 = base_radius * (1.0 + (hash21(c + vec2(2.9, 4.1)) - 0.5) * size_rnd * 4.0);
	float radius2 = base_radius * (0.38 + hash21(c + vec2(7.1, 1.9)) * 0.50) * (1.0 + (hash21(c + vec2(6.3, 8.7)) - 0.5) * size_rnd * 3.2);
	float radius3 = base_radius * (0.28 + hash21(c + vec2(4.8, 9.4)) * 0.40) * (1.0 + (hash21(c + vec2(2.2, 6.7)) - 0.5) * size_rnd * 2.6);
	radius1 = min(radius1, 0.80 - length(off1));
	radius2 = min(radius2, 0.80 - length(off2));
	radius3 = min(radius3, 0.80 - length(off3));
	float d1 = length(local - off1) / max(0.04, radius1);
	float d2 = length(local - off2) / max(0.04, radius2);
	float d3 = length(local - off3) / max(0.04, radius3);
	// Domain bend: smooth low-frequency warp instead of radial spikes.
	vec2 bend = vec2(
		sin(local.y * 3.1 + c.x * 2.3) + 0.5 * sin(local.x * 2.3 + c.y * 1.7),
		cos(local.x * 2.9 + c.y * 2.1) + 0.5 * cos(local.y * 2.2 + c.x * 1.9)
	);
	local += bend * 0.055 * shape_var;
	float radial_wave = sin(local.x * 3.4 + local.y * 2.7 + c.x * 1.3) * 0.03 * shape_var;
	d1 += radial_wave;
	d2 += radial_wave * 0.8;
	d3 += radial_wave * 0.6;
	float k = 0.0;
	k += max(0.0, 1.0 - d1);
	k += max(0.0, 1.0 - d2) * 0.82;
	k += max(0.0, 1.0 - d3) * 0.64;
	return k;
}

void fragment() {
	vec2 world = camera_pos + (SCREEN_UV - vec2(0.5)) * view_size;
	vec2 warp = vec2(
		sin(world.x * 0.0081 + world.y * 0.0027),
		cos(world.y * 0.0073 - world.x * 0.0019)
	) * shape_variation * 3.5;
	vec2 field = world + warp;
	float scale = max(1.0, puddle_scale);
	vec2 cell = floor(field / scale);
	vec2 local = field / scale - cell - vec2(0.5);

	// 3x3 cells of metaballs: touching puddles fuse smoothly, no seams.
	float density = 0.0;
	for (int oy = -1; oy <= 1; oy++) {
		for (int ox = -1; ox <= 1; ox++) {
			vec2 nc = cell + vec2(float(ox), float(oy));
			vec2 nlocal = local - vec2(float(ox), float(oy));
			density += cell_density(nc, nlocal, shape_variation, size_random, wetness);
		}
	}
	float puddle = smoothstep(0.30, 0.72, density);

	// Walkable mask: world anchored, eroded away from walls.
	float walk = 1.0;
	if (use_walkable_mask) {
		vec2 muv = (world - mask_origin) / max(vec2(1.0), mask_world_size);
		if (muv.x <= 0.0 || muv.x >= 1.0 || muv.y <= 0.0 || muv.y >= 1.0) {
			walk = 0.0;
		} else {
			// No erosion: water reaches the wall boundary and the wall layer
			// drawn above hides the rest.
			walk = smoothstep(0.05, 0.40, texture(walkable_mask, muv).a);
		}
	}

	// Raindrop ripples scattered over the water.
	float ripple = 0.0;
	float drops = clamp(ripple_count, 0.0, 12.0);
	for (int k = 0; k < 12; k++) {
		if (float(k) >= drops) {
			break;
		}
		float fk = float(k);
		vec2 drop_pos = (cell + vec2(0.5)) * scale + (vec2(
			hash21(cell + vec2(fk * 7.13, 3.37)),
			hash21(cell + vec2(fk * 3.71, 9.11))
		) - vec2(0.5)) * scale * 0.78;
		float dph = fract(TIME * 1.35 + hash21(cell + vec2(fk * 5.31, 2.27)) * 7.0);
		float drad = (1.5 + dph * 13.0) * ripple_size;
		float ddst = length(field - drop_pos);
		ripple += smoothstep(1.8, 0.0, abs(ddst - drad)) * (1.0 - dph);
	}
	ripple = clamp(ripple, 0.0, 1.0) * puddle;
	float ripple_mask = clamp(ripple * ripple_strength, 0.0, 1.0);

	float depth = clamp((puddle - 0.20) / 0.80, 0.0, 1.0);
	depth = pow(depth, mix(0.55, 1.9, clamp(depth_strength, 0.0, 1.0)));

	vec3 color = water_color.rgb * puddle_brightness;
	// Reflection slider: mirror-like sheen (edge colour mixed into the water),
	// stronger on ripple rings; 0 = pure water colour, 2 = bright glossy water.
	float refl = clamp(reflection_strength, 0.0, 2.0);
	float sheen = (0.10 + 0.35 * ripple_mask) * clamp(refl * 0.5, 0.0, 1.0);
	color = mix(color, rim_color.rgb * 1.35, sheen);
	color = mix(color, water_color.rgb * 0.82, depth * 0.35 * depth_strength);

	// Thin bright highlight line right at the outer edge.
	float edge_t = clamp((puddle - 0.25) / 0.60, 0.0, 1.0);
	float rim_line = smoothstep(0.0, 0.05, edge_t) * (1.0 - smoothstep(0.05, 0.16, edge_t));
	color = mix(color, rim_color.rgb * 1.55, rim_line * 0.60 * clamp(0.4 + refl * 0.6, 0.0, 1.6));
	float alpha = (puddle * mix(0.34, 0.60, depth) + ripple_mask * 0.10) * wetness * walk;
	alpha += rim_line * 0.16 * wetness * walk;
	COLOR = vec4(color, clamp(alpha, 0.0, 0.66));
}

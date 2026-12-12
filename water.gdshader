shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// WILDBOUND water (Compatibility-friendly).
// Unshaded: lighting is authored manually to avoid transparent-plane shadow
// artefacts. Water depth comes from a baked terrain heightmap rather than the
// screen depth buffer, which is both cheaper and far more reliable on the
// Compatibility renderer. Depth drives colour, opacity, shoreline foam and
// hiding of the surface where it would intersect dry land.

uniform vec3 shallow_color : source_color = vec3(0.22, 0.44, 0.44);
uniform vec3 deep_color : source_color = vec3(0.05, 0.17, 0.21);
uniform vec3 sky_color : source_color = vec3(0.5, 0.66, 0.8);
uniform vec3 foam_color : source_color = vec3(0.86, 0.92, 0.90);
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform vec3 sun_direction = vec3(0.4, 0.7, 0.2);
uniform float sun_glint = 0.55;
uniform float wave_speed = 0.55;
uniform float water_clarity = 1.1;
uniform float foam_strength = 0.75;
uniform float alpha_min = 0.55;
uniform float alpha_max = 0.92;
uniform float reflection_amount = 0.75;
uniform float ripple_strength = 0.05;

uniform sampler2D heightmap : filter_linear, repeat_disable;
uniform float map_size = 768.0;
uniform vec2 map_center = vec2(0.0, 0.0);
uniform float water_level = 0.0;
uniform float heightmap_enabled = 1.0;

varying vec3 world_position;

float wave_height(vec2 p, float t) {
	return sin(p.x * 0.32 + t) * 0.5
		+ sin(p.y * 0.27 - t * 0.8) * 0.35
		+ sin((p.x + p.y) * 0.71 + t * 1.6) * 0.15;
}

float terrain_height(vec2 p) {
	if (heightmap_enabled < 0.5) {
		return water_level - 0.6;
	}
	vec2 uv = (p - map_center) / map_size + vec2(0.5);
	vec2 clamped_uv = clamp(uv, vec2(0.001), vec2(0.999));
	float encoded = texture(heightmap, clamped_uv).r;
	return (encoded - 0.5) * 32.0;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float t = TIME * wave_speed;
	float eps = 0.35;
	float hx = wave_height(p + vec2(eps, 0.0), t) - wave_height(p - vec2(eps, 0.0), t);
	float hz = wave_height(p + vec2(0.0, eps), t) - wave_height(p - vec2(0.0, eps), t);
	hx += sin(p.x * 2.7 + p.y * 1.3 + t * 2.4) * 0.06;
	hz += cos(p.y * 3.1 - p.x * 1.1 + t * 2.1) * 0.06;
	vec3 n_world = normalize(vec3(-hx * ripple_strength, 1.0, -hz * ripple_strength));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	float bottom = terrain_height(p);
	float water_depth = (water_level - bottom) * water_clarity;
	if (water_depth < -0.3) {
		discard;
	}

	float depth_factor = clamp(water_depth * 0.2, 0.0, 1.0);
	vec3 base = mix(shallow_color, deep_color, depth_factor);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	base = mix(base, sky_color, fresnel * reflection_amount);
	base = mix(base, sky_color, 0.16);

	// Sun glint.
	vec3 sun_dir_view = normalize((VIEW_MATRIX * vec4(normalize(sun_direction), 0.0)).xyz);
	vec3 reflected = reflect(-sun_dir_view, NORMAL);
	float glint = pow(max(dot(reflected, VIEW), 0.0), 160.0);
	base += sun_color * glint * sun_glint;

	// Foam where the water meets the bank, broken up by a slow noise pattern.
	float edge = 1.0 - smoothstep(0.0, 0.55, water_depth);
	float ripple = 0.55 + 0.45 * sin(p.x * 2.1 + p.y * 1.6 + TIME * 1.1);
	float foam = smoothstep(0.35, 0.95, edge * ripple);
	base = mix(base, foam_color, foam * foam_strength);

	ALBEDO = base;
	ALPHA = mix(alpha_min, alpha_max, smoothstep(0.0, 0.6, water_depth));
}

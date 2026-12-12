shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Tree canopy material. Vertex sway is driven by world position so every
// MultiMesh instance moves independently. Works on the Compatibility renderer.

uniform vec3 foliage_color : source_color = vec3(0.2, 0.38, 0.16);
uniform float wind_strength = 0.16;
uniform float wind_speed = 1.1;
uniform float sway_start = 1.5;
uniform float sway_end = 7.0;
uniform float translucency = 0.35;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = world.x * 0.11 + world.z * 0.09;
	float t = TIME * wind_speed;
	float sway = sin(t + phase) + 0.45 * sin(t * 2.1 + phase * 1.7);
	float amount = smoothstep(sway_start, sway_end, VERTEX.y);
	VERTEX.x += sway * wind_strength * amount;
	VERTEX.z += cos(t * 0.8 + phase) * wind_strength * 0.7 * amount;
}

void fragment() {
	ALBEDO = foliage_color * COLOR.rgb;
	ROUGHNESS = 0.88;
	SPECULAR = 0.08;
	BACKLIGHT = foliage_color * translucency;
}

shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Alpha-tested grass / wildflower cards for MultiMesh scattering.
// Vertex colour supplies per-instance tint; UV samples the blade card.
// Double sided with a soft translucency term for sunlight through blades.

uniform sampler2D card_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind_strength = 0.22;
uniform float wind_speed = 1.35;
uniform float alpha_cutoff = 0.4;
uniform float card_height = 0.6;
uniform vec3 backlight_color : source_color = vec3(0.16, 0.2, 0.06);

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = world.x * 0.33 + world.z * 0.27;
	float t = TIME * wind_speed;
	float sway = sin(t + phase) + 0.35 * sin(t * 2.4 + phase * 1.4);
	float amount = smoothstep(0.0, card_height, VERTEX.y);
	VERTEX.x += sway * wind_strength * amount;
	VERTEX.z += cos(t * 0.75 + phase * 0.8) * wind_strength * 0.6 * amount;
}

void fragment() {
	vec4 tex = texture(card_texture, UV);
	ALBEDO = tex.rgb * COLOR.rgb;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cutoff;
	ROUGHNESS = 0.9;
	SPECULAR = 0.05;
	BACKLIGHT = backlight_color;
}

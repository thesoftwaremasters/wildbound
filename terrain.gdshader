shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// WILDBOUND terrain shader.
// Vertex colour defines the biome (grass, sand, rock, snow, trail). Two
// grayscale detail textures add close-up surface variation without the cost of
// splat maps. Designed for the Compatibility renderer: one albedo sample pass,
// no screen-space effects, no normal maps.

uniform sampler2D detail_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float detail_scale = 0.18;
uniform float rock_scale = 0.09;
uniform float macro_scale = 0.011;
uniform vec3 terrain_tint : source_color = vec3(1.0);
uniform float wetness = 0.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float rock_amount = smoothstep(0.24, 0.55, slope);
	float grass_detail = texture(detail_texture, world_position.xz * detail_scale).r;
	float rock_detail = texture(rock_texture, world_position.xz * rock_scale).r;
	float macro = texture(detail_texture, world_position.xz * macro_scale).r;
	float detail = mix(grass_detail, rock_detail, rock_amount);
	vec3 albedo = COLOR.rgb * terrain_tint * mix(vec3(0.76), vec3(1.14), detail);
	albedo *= mix(0.9, 1.06, macro);
	albedo *= mix(1.0, 0.8, wetness);
	ALBEDO = albedo;
	ROUGHNESS = mix(0.97, 0.84, rock_amount);
	SPECULAR = 0.12;
}

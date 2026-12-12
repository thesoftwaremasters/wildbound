shader_type sky;

// WILDBOUND sky.
// A single procedural sky used from dawn to dusk: gradient dome, sun disc and
// glow, drifting fbm clouds, moon and a twinkling star field. All colour
// uniforms are driven by DayNightCycle; weather adjusts cloud coverage.

uniform vec3 zenith_color : source_color = vec3(0.22, 0.45, 0.72);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.82, 0.9);
uniform vec3 ground_color : source_color = vec3(0.13, 0.14, 0.12);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.72);
uniform vec3 cloud_color : source_color = vec3(0.92, 0.94, 0.96);
uniform vec3 cloud_shadow_color : source_color = vec3(0.5, 0.56, 0.64);
uniform float sun_intensity = 1.0;
uniform float sun_glow = 1.0;
uniform float star_intensity = 0.0;
uniform float cloud_coverage = 0.3;
uniform float cloud_speed = 0.006;
uniform float cloud_sharpness = 0.55;
uniform vec3 moon_direction = vec3(0.0, 0.6, -0.8);
uniform float moon_intensity = 0.0;
uniform float horizon_glow = 0.35;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		sum += value_noise(p) * amp;
		p = rot * p * 2.03 + vec2(17.3, 9.1);
		amp *= 0.5;
	}
	return sum;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);
	float gradient = pow(up, 0.48);
	vec3 color = mix(horizon_color, zenith_color, gradient);

	// Warm band hugging the horizon.
	float band = exp(-max(dir.y, 0.0) * 9.0);
	color += horizon_color * band * horizon_glow;

	// Sun glow and disc.
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sun_dot = max(dot(dir, sun_dir), 0.0);
	color += sun_color * pow(sun_dot, 6.0) * 0.35 * sun_glow;
	color += sun_color * pow(sun_dot, 64.0) * 0.6 * sun_glow;
	float disc = smoothstep(0.9992, 0.99965, sun_dot);
	color = mix(color, sun_color * 2.6, disc * sun_intensity);

	// Stars. Twinkle is subtle to avoid distracting motion.
	if (star_intensity > 0.001 && dir.y > -0.02) {
		vec2 suv = vec2(atan(dir.z, dir.x) * 0.1591549, asin(clamp(dir.y, -1.0, 1.0)) * 0.3183099);
		vec2 cell = floor(suv * vec2(420.0, 210.0));
		vec2 f = fract(suv * vec2(420.0, 210.0));
		float rnd = hash12(cell);
		float star = step(0.996, rnd) * smoothstep(0.62, 0.0, length(f - 0.5));
		float twinkle = 0.75 + 0.25 * sin(TIME * 2.0 + rnd * 50.0);
		color += vec3(0.85, 0.9, 1.0) * star * star_intensity * 2.2 * twinkle * smoothstep(-0.02, 0.12, dir.y);
	}

	// Moon disc.
	float moon_dot = max(dot(dir, normalize(moon_direction)), 0.0);
	float moon_disc = smoothstep(0.9990, 0.9996, moon_dot);
	color = mix(color, vec3(0.9, 0.94, 1.0), moon_disc * moon_intensity);
	color += vec3(0.5, 0.6, 0.8) * pow(moon_dot, 40.0) * 0.25 * moon_intensity;

	// Clouds projected onto a plane above the camera.
	if (dir.y > 0.015) {
		vec2 cuv = dir.xz / (dir.y + 0.16) * 0.9;
		cuv += vec2(TIME * cloud_speed, TIME * cloud_speed * 0.35);
		float c = fbm(cuv);
		float threshold = 1.0 - cloud_coverage;
		float cloud = smoothstep(threshold, threshold + cloud_sharpness * 0.4, c);
		cloud *= smoothstep(0.015, 0.22, dir.y);
		float lit = smoothstep(threshold + 0.2, 1.0, c);
		vec3 cloud_tint = mix(cloud_shadow_color, cloud_color, lit);
		cloud_tint += sun_color * pow(sun_dot, 12.0) * 0.3 * sun_glow;
		color = mix(color, cloud_tint, cloud * 0.88);
	}

	// Below the horizon, fade to the distant ground haze.
	if (dir.y < 0.0) {
		color = mix(color, ground_color, smoothstep(0.0, -0.18, dir.y));
	}

	COLOR = color;
}

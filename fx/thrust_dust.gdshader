shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform float age : hint_range(0.0, 1.0) = 0.0;

float puff(vec2 point, vec2 center, vec2 radius) {
	vec2 local = (point - center) / radius;
	float edge = length(local) + sin(local.x * 12.0 + local.y * 7.0) * 0.10;
	return 1.0 - smoothstep(0.13, 1.0, edge);
}

void fragment() {
	vec2 point = UV * vec2(2.0, 1.0) - vec2(1.0, 0.0);
	float cloud = 0.0;
	for (int i = 0; i < 6; i++) {
		float seed = float(i);
		float side = mod(seed, 2.0) * 2.0 - 1.0;
		float along = 0.19 + 0.115 * seed;
		vec2 center = vec2(side * (0.34 + age * 0.36), along - age * 0.055);
		cloud = max(cloud, puff(point, center, vec2(0.21 + age * 0.11, 0.15)));
	}
	ALBEDO = vec3(0.55, 0.44, 0.33);
	ALPHA = cloud * smoothstep(0.0, 0.22, age) * (1.0 - smoothstep(0.53, 1.0, age)) * 0.65;
}

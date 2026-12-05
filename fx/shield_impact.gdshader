shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float hex = max(abs(p.x), dot(abs(p), vec2(0.5, 0.8660254)));
	float travel = sqrt(progress);
	float front = mix(0.14, 0.89, travel);
	float rim = 1.0 - smoothstep(0.012, 0.048, abs(hex - front));
	float echo = 1.0 - smoothstep(0.01, 0.028, abs(hex - front * 0.74));
	float halo = exp(-abs(hex - front) * 18.0);
	float streaks = pow(0.5 + 0.5 * cos(angle * 9.0 + 0.3), 22.0);
	streaks *= smoothstep(front * 0.47, front * 0.7, r) * (1.0 - smoothstep(front, front + 0.13, r));
	float core = exp(-r * r * 22.0) * (1.0 - smoothstep(0.0, 0.28, progress));
	ALBEDO = mix(vec3(0.21, 0.72, 1.0), vec3(1.0, 0.8, 0.44), clamp(rim + core, 0.0, 1.0));
	ALPHA = (rim * 0.9 + echo * 0.42 + halo * 0.31 + streaks * 0.72 + core)
		* pow(1.0 - progress, 1.25) * (1.0 - smoothstep(0.82, 0.99, r));
}

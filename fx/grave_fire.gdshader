shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

float filament(float x, float y, float time, float center, float width, float phase) {
	float twitch = sin(y * 16.0 - time * 16.0 + phase) * 0.10
		+ sin(y * 29.0 - time * 22.0 + phase) * 0.035;
	float path = center * (1.0 + y * 0.36) + twitch * y;
	float narrowing = width * mix(1.2, 0.19, y);
	return 1.0 - smoothstep(narrowing * 0.20, narrowing, abs(x - path));
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float height = 1.0 - UV.y;
	float stretch = mix(0.36, 1.08, smoothstep(0.0, 0.28, progress));
	float y = clamp(height / stretch, 0.0, 1.0);
	float core = filament(x, y, progress, 0.0, 0.32, 0.0);
	float tongues = max(filament(x, y, progress, -0.33, 0.25, 2.0), filament(x, y, progress, 0.29, 0.24, 4.0));
	tongues = max(tongues, 0.68 * filament(x, y, progress, -0.61, 0.17, 5.2));
	tongues = max(tongues, 0.60 * filament(x, y, progress, 0.59, 0.17, 3.1));
	float sparks = filament(x, y, progress, -0.82, 0.046, 2.2)
		+ filament(x, y, progress, 0.76, 0.04, 4.9)
		+ filament(x, y, progress, 0.51, 0.032, 1.6);
	sparks *= smoothstep(0.08, 0.26, y) * (1.0 - smoothstep(0.77, 1.0, y));
	float base = exp(-x * x * 5.5 - height * 14.0);
	float ceiling = 1.0 - smoothstep(0.52, 1.0, y);
	float shred = 0.74 + 0.26 * sin(y * 34.0 - progress * 38.0 + x * 12.0);
	float life = (1.0 - smoothstep(0.28, 1.0, progress));
	ALBEDO = mix(vec3(0.31, 0.014, 0.74), vec3(1.0, 0.66, 1.0), clamp(core * 0.82 + base + sparks, 0.0, 1.0));
	ALPHA = (max(core, tongues * 0.73) * shred * ceiling + base * 0.55 + sparks * 0.85) * life;
}

shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform vec4 thin_red : source_color = vec4(0.39, 0.105, 0.095, 1.0);
uniform vec4 pooled_red : source_color = vec4(0.19, 0.045, 0.038, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 91.18) * 43758.55);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 w = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), w.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), w.x),
		w.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float fine = grain(p * 46.0);
	float coarse = grain(p * 10.0);
	vec2 pool = (p - vec2(-0.29, 0.05 + 0.08 * sin(seed))) / vec2(0.43, 0.29);
	float radius = length(pool);
	float edge = 0.72 + (coarse - 0.5) * 0.54 + (fine - 0.5) * 0.16;
	float stain = 1.0 - smoothstep(edge - 0.11, edge + 0.025, radius);
	float depth = stain * (1.0 - smoothstep(0.2, 0.77, radius));
	for (int i = 0; i < 20; i++) {
		float n = float(i);
		float reach = hash(vec2(n, 1.0));
		float side = hash(vec2(n, 2.0)) - 0.5;
		vec2 center = vec2(mix(-0.43, 0.85, reach), side * mix(0.42, 1.35, reach));
		float size = mix(0.013, 0.115, pow(hash(vec2(n, 3.0)), 2.7)) * mix(1.0, 0.53, reach);
		vec2 shape = p - center;
		shape.y -= shape.x * side;
		shape.x *= mix(0.52, 0.86, reach);
		float drop = 1.0 - smoothstep(size * 0.69, size, length(shape) + (fine - 0.5) * 0.022);
		stain = max(stain, drop * mix(0.38, 0.94, hash(vec2(n, 4.0))));
		depth = max(depth, drop * size * 3.0);
	}
	ALBEDO = mix(thin_red.rgb, pooled_red.rgb, clamp(depth * 0.92 + (coarse - 0.4) * 0.17, 0.0, 1.0));
	ALPHA = stain * opacity * mix(0.68, 0.91, depth) * mix(0.84, 1.0, fine);
}

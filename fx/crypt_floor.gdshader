shader_type spatial;

varying vec2 floor_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 w = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), w.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), w.x), w.y);
}

void vertex() {
	floor_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = floor_pos;
	vec2 grid = p / 1.28 + vec2(0.5 + mod(floor(p.y / 1.28), 2.0) * 0.5, 0.0);
	vec2 edges = min(fract(grid), 1.0 - fract(grid));
	float seam = min(edges.x, edges.y);
	float mottling = grain(p * 3.8) * 0.52 + grain(p * 15.0) * 0.31 + grain(p * 41.0) * 0.17;
	float slab = mix(0.054, 0.096, hash(floor(grid)));
	vec3 stone = vec3(0.98, 0.87, 0.98) * (slab + (mottling - 0.5) * 0.040);
	stone *= mix(0.48, 1.0, smoothstep(0.004, 0.018, seam));
	stone += vec3(0.018, 0.014, 0.016) * (1.0 - smoothstep(0.016, 0.034, abs(seam - 0.022)));

	ALBEDO = stone;
	ROUGHNESS = 0.83;
}

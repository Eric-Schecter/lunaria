shader_type canvas_item;
render_mode unshaded;

uniform float danger : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = fract(point);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 edge_distance = min(UV, 1.0 - UV);
	float edge = min(edge_distance.x, edge_distance.y);
	float blotches = noise(UV * vec2(24.0, 15.0)) * 0.75 + noise(UV * 72.0) * 0.25;
	float feather = 1.0 - smoothstep(0.015, 0.23, edge);
	float stains = smoothstep(0.35, 0.71, blotches) * (1.0 - smoothstep(0.018, 0.16, edge));
	float corners = (1.0 - smoothstep(0.035, 0.28, edge_distance.x))
		* (1.0 - smoothstep(0.035, 0.32, edge_distance.y));
	float cycle = 0.5 + 0.5 * sin(TIME * 6.283185 / mix(1.45, 1.0, danger));
	float pulse = mix(0.35, 1.0, pow(cycle, 2.0));
	vec3 blood = mix(vec3(0.19, 0.012, 0.026), vec3(0.58, 0.022, 0.046), stains * 0.8 + pulse * 0.18);
	float opacity = (feather * 0.32 + stains * 0.45 + corners * 0.22) * pulse * danger;
	COLOR = vec4(blood, opacity);
}

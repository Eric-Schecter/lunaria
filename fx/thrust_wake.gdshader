shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float age : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float lane = UV.x * 5.0;
	float index = floor(lane);
	float offset = sin(index * 2.4) * 0.09;
	float along = UV.y + offset + age * 0.17;
	float start = 0.15 + 0.12 * cos(index * 3.2);
	float end = 0.89 - 0.14 * sin(index * 2.0);
	float taper = smoothstep(start, start + 0.19, along) * (1.0 - smoothstep(end - 0.18, end, along));
	float side = abs(fract(lane) - 0.5);
	float stroke = (1.0 - smoothstep(0.025, 0.115, side / max(taper, 0.01))) * taper;
	float fade = 1.0 - smoothstep(0.12, 0.72, age);
	ALBEDO = mix(vec3(1.0, 0.56, 0.19), vec3(1.0, 0.95, 0.77), 1.0 - smoothstep(0.01, 0.08, side));
	ALPHA = stroke * fade;
}

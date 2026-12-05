shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float phase = 0.0;

void fragment() {
	float travel = 1.0 - UV.y;
	float lane = UV.x * 8.0;
	float side = abs(fract(lane) - 0.5);
	float strand = 1.0 - smoothstep(0.045, 0.20, side);
	float tail = 1.0 - smoothstep(0.40, 1.0, travel + 0.12 * sin(floor(lane) * 3.0));
	ALBEDO = mix(vec3(0.10, 0.72, 0.44), vec3(0.78, 1.0, 0.64), 1.0 - smoothstep(0.0, 0.16, side));
	ALPHA = strand * tail * (0.78 + 0.22 * sin(travel * 12.0 - phase * 35.0));
}

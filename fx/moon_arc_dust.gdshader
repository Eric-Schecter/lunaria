shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[0].xyz *= length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX[1].xyz *= length(MODEL_MATRIX[1].xyz);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float lobes = sin(p.x * 8.0 + p.y * 4.0) * sin(p.y * 7.0 - p.x * 3.0);
	float cloud = 1.0 - smoothstep(0.34, 1.0, length(p) + 0.15 * lobes);
	ALBEDO = mix(vec3(0.22,0.15,0.12), vec3(0.66,0.52,0.38), clamp(0.58 - p.y * 0.40 + lobes * 0.14,0.0,1.0));
	ALPHA = cloud * COLOR.a * 0.67;
}

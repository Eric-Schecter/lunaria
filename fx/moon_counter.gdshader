shader_type spatial;
render_mode unshaded, cull_front;
void vertex() {
	VERTEX.xy *= 1.08;
}
void fragment() {
	ALBEDO = vec3(0.55, 0.88, 1.0);
	EMISSION = ALBEDO * 1.6;
}

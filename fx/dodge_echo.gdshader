shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float strength = 1.0;
void fragment() {
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = mix(vec3(0.50, 0.19, 0.95), vec3(0.99, 0.93, 1.0), edge);
	ALPHA = strength * (0.29 + 0.65 * edge);
}

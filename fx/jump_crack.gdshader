shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;

uniform float age = 0.0;

void fragment() {
	float front = age * 21.0;
	if (UV.x > front) {
		discard;
	}
	// Exposed chipped rim, fractured near wall, narrow bed, far wall and stone lip.
	float band = UV.y;
	vec3 stone = vec3(0.29, 0.23, 0.17);
	if (band > 0.5 && band < 1.5) {
		stone = vec3(0.095, 0.065, 0.044);
	} else if (band > 1.5 && band < 2.5) {
		stone = vec3(0.009, 0.007, 0.006);
	} else if (band > 2.5 && band < 3.5) {
		stone = vec3(0.16, 0.125, 0.09);
	}
	ALBEDO = stone;
	ALPHA = 1.0 - smoothstep(2.50, 3.25, age);
}

shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float weight = 0.0;

void fragment() {
	vec2 radial = SCREEN_UV - vec2(0.5, 0.46);
	float edge = smoothstep(0.12, 0.57, length(radial));
	vec2 streak = radial * (0.072 * edge * weight);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		float t = float(i) / 8.0;
		sum += texture(scene, SCREEN_UV - streak * t).rgb * (1.5 - t);
	}
	COLOR = vec4(sum / 9.0, 1.0);
}

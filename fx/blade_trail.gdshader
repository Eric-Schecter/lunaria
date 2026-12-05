shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.32, 0.72, 1.0, 1.0);
uniform float intensity = 1.0;

void fragment() {
	float blade = UV.x;
	float age = UV.y;
	float life = pow(max(0.0, 1.0 - age), 1.35);
	float tip = smoothstep(0.76, 0.97, blade);
	float fill = smoothstep(0.14, 0.84, blade) * 0.31;
	float filament = pow(0.5 + 0.5 * sin(blade * 53.0 + age * 8.0), 14.0);
	float grain = 0.82 + 0.18 * sin(age * 19.0 + blade * 13.0);
	vec3 ice = mix(tint.rgb, vec3(0.77, 0.93, 1.0), tip * 0.72);
	ALBEDO = ice;
	ALPHA = (fill + tip * 0.78 + filament * fill * 0.36) * life * grain * intensity;
}

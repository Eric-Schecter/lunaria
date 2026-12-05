shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float x = UV.x;
	float age = UV.y;
	float ripple = abs(fract(age * 8.0) - 0.5) * 0.15;
	float lip = 0.95 - age * 0.21 + ripple;
	float body = smoothstep(0.24 + ripple, 0.64 + ripple, x) * (1.0 - smoothstep(lip, lip + 0.035, x));
	float foam = exp(-abs(x - lip) * 54.0);
	float filament = 1.0 - smoothstep(0.01,0.09,abs(fract(x * 3.0 + abs(fract(age * 6.0)-0.5)*1.7)-0.5));
	ALBEDO = mix(vec3(0.13,0.28,0.65),vec3(0.54,0.81,1.0), x);
	ALBEDO = mix(ALBEDO,vec3(0.88,0.99,1.0),clamp(foam + filament*0.82,0.0,1.0));
	ALPHA = (body * 0.73 + foam * 0.93) * (1.0 - smoothstep(0.26,1.0,age));
}

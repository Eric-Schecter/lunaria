shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float strength;
varying vec2 ground;
void vertex() {
	ground = VERTEX.xz;
	VERTEX.y += mix(0.04, 0.27, strength * strength) * (1.0 - abs(VERTEX.x));
}
void fragment() {
	float x = abs(ground.x);
	float curve = -0.56 + 1.18 * x * x;
	float d = ground.y - curve;
	float taper = 1.0 - smoothstep(0.68, 1.0, x);
	float width = 0.018 + 0.14 * taper;
	float core = exp(-abs(d) / (width * 0.44));
	float veil = exp(-abs(d - width * 0.55) / (width * 1.45));
	float full = smoothstep(0.45, 1.0, strength);
	float echo = exp(-abs(d - 0.49 + 0.18*x*x) / 0.044) * full * (1.0 - smoothstep(0.65,0.91,x));
	float wake = exp(-abs(d - 0.23) / 0.027) * (0.33 + full * 0.66);
	float ripple = (abs(fract(ground.x * 7.0)-0.5)-0.25)*0.36;
	float sheet = smoothstep(-0.07, 0.02, d) * (1.0 - smoothstep(0.32 + ripple, 0.44 + ripple, d));
	float foam = exp(-abs(d - 0.33 - ripple) / 0.031) * taper;
	ALBEDO = mix(vec3(0.13,0.31,0.73), vec3(0.58,0.83,1.0), veil);
	ALBEDO = mix(ALBEDO, vec3(0.86,1.0,1.0), clamp(core + foam * 0.95 + echo + wake * 0.5, 0.0, 1.0));
	EMISSION = vec3(0.20,0.48,0.60) * core;
	ALPHA = clamp((core + sheet * 0.72 + foam + veil * 0.43 + wake + echo * 0.83) * taper * (0.81 + strength * 0.19), 0.0, 1.0);
}

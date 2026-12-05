shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled;
uniform float age;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	// Tilt a swept crescent across the armor. Both horns end in a fine point.
	vec2 q = vec2(dot(p, vec2(0.85,-0.53)), dot(p, vec2(0.53,0.85)));
	float u = q.x;
	float taper = max(0.0, 1.0 - u*u / 0.86);
	float d = q.y - (0.32 - 0.90*u*u);
	float width = 0.008 + 0.115 * taper;
	float core = exp(-abs(d) / (width * 0.33));
	float halo = exp(-abs(d) / width);
	float glint = exp(-abs(d + width * 1.25) / 0.018) * taper;
	float sweep = 1.0 - smoothstep(-0.06, 0.04, u - mix(-1.0, 1.12, smoothstep(0.0, 0.21, age)));
	float fade = 1.0 - smoothstep(0.32, 1.0, age);
	ALBEDO = mix(vec3(0.17,0.49,1.0), vec3(0.94,1.0,1.0), core) * 2.1;
	ALPHA = (core + halo * 0.69 + glint * 0.40) * smoothstep(0.0, 0.24, taper) * sweep * fade;
}

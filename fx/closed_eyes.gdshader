shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

uniform float closure : hint_range(0.0, 1.0);
uniform sampler2D complexion : source_color, filter_linear_mipmap;

// Coordinates follow the two rotated eye islands in Lunaria's albedo atlas.
void fragment() {
	vec2 p = (UV * 2048.0 - vec2(185.0, 776.0)) * 3.0;
	bool near_eye = p.x > 196.0;
	vec2 origin = near_eye ? vec2(307.0, 394.0) : vec2(113.0, 209.0);
	vec2 axis = normalize(near_eye ? vec2(1.0, 0.28) : vec2(0.25, 1.0));
	vec2 d = p - origin;
	vec2 q = vec2(dot(d, axis), dot(d, vec2(-axis.y, axis.x)));
	vec2 size = near_eye ? vec2(100.0, 51.0) : vec2(83.0, 41.0);
	vec2 uv_eye = q / size;
	float mask = 1.0 - smoothstep(0.88, 1.06, length(uv_eye));
	if (mask < 0.005) { discard; }
	vec2 skin = near_eye ? vec2(298.0, 327.0) : vec2(162.0, 200.0);
	vec3 color = texture(complexion, (vec2(185.0, 776.0) + skin / 3.0) / 2048.0).rgb;
	float curve = (near_eye ? 1.0 : -1.0) * (0.18 - 0.43 * uv_eye.x * uv_eye.x);
	float taper = 1.0 - smoothstep(0.65, 0.88, abs(uv_eye.x));
	float lash = (1.0 - smoothstep(0.025, 0.095, abs(uv_eye.y - curve))) * taper;
	ALBEDO = mix(color, vec3(0.037, 0.028, 0.038), lash);
	ROUGHNESS = 0.85;
	ALPHA = mask * closure;
}

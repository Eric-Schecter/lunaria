shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.51, 0.17, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool released = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float border = 1.0 - smoothstep(0.013, 0.034, abs(r - 0.965));
	float ticks = pow(max(0.0, cos(angle * 12.0)), 7.0) * (1.0 - smoothstep(0.018, 0.055, abs(r - 0.89)));
	float fill = (1.0 - smoothstep(progress - 0.10, progress, r)) * (1.0 - smoothstep(0.93, 0.98, r));
	float wave = 1.0 - smoothstep(0.018, 0.14, abs(r - mix(0.12, 1.0, sqrt(progress))));
	float arc = (1.0 - smoothstep(0.035, 0.22, abs(r - 0.84))) * (0.45 + 0.55 * cos(angle - progress * 6.283) * cos(angle - progress * 6.283));
	ALBEDO = tint.rgb;
	ALPHA = (border * 0.85 + ticks * 0.45 + fill * 0.24) * (0.70 + 0.30 * progress);
	if (released) {
		ALPHA = (wave * 0.98 + arc * 0.65) * pow(1.0 - progress, 1.6);
	}
}

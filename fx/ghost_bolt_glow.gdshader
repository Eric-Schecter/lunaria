shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float phase = 0.0;
uniform bool burst = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float electric = sin(angle * 5.0 - phase * 20.0) * 0.07 + sin(angle * 9.0 + phase * 15.0) * 0.027;
	vec3 cold_green = vec3(0.12, 0.85, 0.42);
	vec3 hot_green = vec3(0.77, 1.0, 0.57);
	float core = 1.0 - smoothstep(0.10, 0.31 + electric * 0.25, radius);
	float edge = 1.0 - smoothstep(0.018, 0.081, abs(radius - (0.44 + electric)));
	float halo = exp(-radius * radius * 5.2) * (1.0 - smoothstep(0.70, 1.0, radius));
	float rays = pow(max(0.0, cos(angle * 7.0 + phase * 12.0)), 6.0) * smoothstep(0.20, 0.42, radius);
	ALBEDO = mix(cold_green, hot_green, core + edge * 0.32);
	ALPHA = (core * 0.91 + edge * 0.68 + halo * 0.53 + rays * halo * 0.62);
	if (burst) {
		float reach = mix(0.14, 0.91, sqrt(phase));
		float rim = 1.0 - smoothstep(0.012, 0.078, abs(radius - reach - electric * 0.62));
		float echo = 1.0 - smoothstep(0.012, 0.04, abs(radius - reach * 0.70));
		float spark = pow(max(0.0, cos(angle * 9.0 + 0.7)), 10.0);
		spark *= smoothstep(reach * 0.48, reach * 0.76, radius) * (1.0 - smoothstep(reach, reach + 0.10, radius));
		float flash = exp(-radius * radius * 13.0) * (1.0 - smoothstep(0.0, 0.38, phase));
		ALBEDO = mix(cold_green, vec3(0.88, 1.0, 0.74), clamp(rim + flash, 0.0, 1.0));
		ALPHA = (flash * 0.95 + rim * 0.85 + echo * 0.31 + spark * 0.75) * pow(1.0 - phase, 1.3);
	}
}

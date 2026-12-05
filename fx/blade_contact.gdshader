shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float theta = atan(p.y, p.x);
	float rays = pow(0.5 + 0.5 * cos(theta * 7.0 + 0.3), 20.0);
	float reach = mix(0.24, 0.98, sqrt(progress));
	float sparks = rays * smoothstep(0.16, 0.42, r) * (1.0 - smoothstep(reach * 0.58, reach, r));
	float ring = 1.0 - smoothstep(0.014, 0.059, abs(r - (0.08 + progress * 0.72)));
	float core = exp(-r * r * (12.0 + progress * 45.0));
	ALBEDO = mix(vec3(0.64, 0.77, 1.0), vec3(1.0, 0.85, 0.57), clamp(rays + core, 0.0, 1.0));
	float cut = exp(-abs(p.y + 0.47*p.x)*52.0) * exp(-abs(p.x)*2.5) * (1.0-smoothstep(0.03,0.48,progress));
	ALBEDO += vec3(1.0,0.74,0.46)*cut;
	ALPHA = (core + cut + sparks * 0.9 + ring * 0.26) * pow(1.0 - progress, 1.5);
}

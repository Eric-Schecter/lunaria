shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float along = UV.y;
	float border = smoothstep(0.78, 0.93, across);
	border = max(border, 1.0 - smoothstep(0.0, 0.031, min(along, 1.0 - along)));
	float charging = 1.0 - smoothstep(progress - 0.03, progress, along);
	float front = 1.0 - smoothstep(0.012, 0.040, abs(along - progress));
	float chevron = 1.0 - smoothstep(0.014, 0.044, abs(fract(along * 6.0 - across * 0.36) - 0.47));
	chevron *= 1.0 - smoothstep(0.66, 0.82, across);
	float urgency = smoothstep(0.68, 1.0, progress);
	float hot = clamp(border * 0.80 + front + chevron * charging * 0.42, 0.0, 1.0);
	ALBEDO = mix(vec3(0.60, 0.013, 0.026), vec3(1.0, 0.23, 0.14), hot);
	ALPHA = clamp(0.16 + border * 0.51 + charging * 0.25 + front * 0.34 + chevron * 0.16 + urgency * 0.10, 0.0, 0.91);
}

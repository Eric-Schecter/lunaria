shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 tint : source_color = vec4(1.0, 0.56, 0.18, 1.0);
uniform float intensity = 1.0;

void fragment() {
	float age = UV.y;
	float life = pow(1.0 - age, 1.45);
	float width = mix(1.0, 0.60, age);
	float across = (UV.x - 0.54) / width + 0.045 * sin(age * 6.0);
	float edge = 1.0 - smoothstep(0.18, 0.43, abs(across));
	float core = (across - 0.12 + 0.08 * age) / 0.075;
	float strand = (across + 0.14 - 0.05 * sin(age * 5.0)) / 0.035;
	float main_arc = exp(-core * core);
	float thin_arc = exp(-strand * strand);
	float glow = (main_arc * 0.48 + thin_arc * 0.24 + edge * 0.10) * life * intensity;

	// The tangent is perpendicular to the screen-space gradient across the blade.
	vec2 tangent = vec2(-dFdy(UV.x), dFdx(UV.x));
	tangent /= max(length(tangent), 0.00001);
	float peak = smoothstep(0.22, 0.72, UV2.x);
	// A short exposure of the moving blade fades into the existing ribbon.
	float exposure = smoothstep(0.015, 0.07, age) * (1.0 - smoothstep(0.29, 0.72, age));
	float blade_shape = exp(-pow(abs(across - 0.06) / 0.26, 3.0));
	float afterimage = blade_shape * peak * exposure;
	glow += afterimage * (0.83 + main_arc * 0.43);
	float shutter = mix(13.0, 62.0, peak) * UV2.x * life;
	vec2 stride = tangent / VIEWPORT_SIZE * shutter;
	vec3 blur = texture(scene_color, SCREEN_UV).rgb * 0.24;
	blur += (texture(scene_color, SCREEN_UV + stride * 0.33).rgb
		+ texture(scene_color, SCREEN_UV - stride * 0.33).rgb) * 0.18;
	blur += (texture(scene_color, SCREEN_UV + stride * 0.67).rgb
		+ texture(scene_color, SCREEN_UV - stride * 0.67).rgb) * 0.13;
	blur += (texture(scene_color, SCREEN_UV + stride).rgb
		+ texture(scene_color, SCREEN_UV - stride).rgb) * 0.07;

	float blur_weight = mix(0.48, 1.10, peak) * edge * UV2.x * life + afterimage * 0.25;
	vec3 gold = mix(tint.rgb, vec3(1.0, 0.93, 0.74), clamp(main_arc * 0.75 + afterimage * 0.72, 0.0, 1.0));
	float opacity = clamp(blur_weight + glow, 0.0, 1.0);
	ALBEDO = mix(blur, gold, glow / max(blur_weight + glow, 0.001));
	ALPHA = opacity;
}

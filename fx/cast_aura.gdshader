shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform float charge;
uniform vec4 glow : source_color = vec4(0.65, 0.25, 1.0, 1.0);

void vertex() {
	float a = TAU * UV.x;
	float h = 1.0 - UV.y;
	float breath = sin(a * 3.0 + h * 4.0 - charge * 8.0);
	VERTEX.xz *= 0.73 + 0.47 * sin(h * 2.2) + 0.09 * h * breath;
}

// Each crest travels through a different curve and breaks apart near its tip.
float flame(vec2 circle, float h, float t, float phase) {
	float curl = dot(circle, vec2(1.7, 2.3)) + phase;
	float sway = 0.53 * sin(h * 8.0 - t * 8.0 + curl)
		+ 0.24 * sin(h * 14.0 - t * 14.0 + curl * 1.5);
	float theta = atan(circle.y, circle.x);
	float crest = 0.5 + 0.5 * cos(5.0 * theta + h * 3.8 + sway + curl);
	float height = (0.47 + 0.35 * sin(curl + t * 6.0) + 0.15 * sin(theta * 3.0 - t * 8.0)) * (0.67 + 0.46 * t);
	float contour = crest - (0.42 + 0.56 * h) - 1.7 * max(0.0, h - height);
	return smoothstep(-0.09, 0.12, contour) * (1.0 - smoothstep(height, height + 0.14, h));
}

void fragment() {
	float a = TAU * UV.x;
	float h = 1.0 - UV.y;
	float t = charge;
	vec2 circle = vec2(cos(a), sin(a));
	float veil = flame(circle, h, t, 0.0);
	float core = flame(circle, h * 1.42, t, 0.48);
	float beat = 0.88 + 0.12 * cos(TAU * (2.0 * t + t * t));
	float drift = a * 19.0 + dot(circle, vec2(2.0, 3.0)) + h * 1.5;
	float lane = pow(0.5 + 0.5 * cos(drift), 18.0);
	float fleck = lane * pow(0.5 + 0.5 * cos(h * 28.0 - t * 29.0 + 3.0 * sin(a * 6.0)), 10.0);
	float sparks = fleck * smoothstep(0.2, 0.48, h) * (1.0 - smoothstep(0.78, 1.0, h));
	float root = smoothstep(0.0, 0.11, h);
	float silhouette = smoothstep(0.12, 0.87, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))));
	float density = (veil * 0.40 + core * 0.57) * mix(0.38, 1.25, silhouette) + sparks;
	ALBEDO = mix(glow.rgb * vec3(1.05, 0.67, 1.15), mix(glow.rgb, vec3(1.0), 0.6), core * 0.85 + sparks * 0.15) * 1.55;
	ALPHA = clamp(root * density * beat * smoothstep(0.0, 0.13, t), 0.0, 1.0);
}

shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;
uniform float power;
uniform float age;
varying float height;
void vertex() {
	height = 1.0 - UV.y;
	float a = UV.x * TAU;
	float swell = sin(a * 3.0 + height * 13.0 - age * 0.6);
	float envelope = sin(PI * height);
	VERTEX.xz *= (0.33 + 0.72 * envelope) * (0.80 + 0.17 * swell + 0.13 * power);
}
void fragment() {
	float a = UV.x * TAU;
	float h = height;
	float facet = abs(fract(UV.x * 8.0) - 0.5);
	float front = power * 0.85 + 0.29 * facet + 0.05;
	float seam = abs(fract(h * 4.0 + facet * 2.0) - 0.5);
	float glint = 1.0 - smoothstep(0.0,0.06,seam);
	float side = step(0.5,fract(UV.x * 8.0));
	ALBEDO = mix(mix(vec3(0.21,0.41,0.8),vec3(0.61,0.83,1.0),side),vec3(0.95,0.99,1.0),glint);
	ALPHA = (0.31 + side * 0.18 + glint * 0.36) * (1.0-smoothstep(front,front+0.015,h)) * smoothstep(0.0,0.06,h);
}

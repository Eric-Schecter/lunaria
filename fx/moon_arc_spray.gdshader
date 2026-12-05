shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform float contact_glint = 0.0;
varying float crystal_height;

void vertex() {
	float seed = fract(sin(float(INSTANCE_ID) * 37.13) * 4375.2);
	// The two intermediate latitude rings form parallel hexagonal faces.
	float h = VERTEX.y / 0.195;
	crystal_height = h;
	if (abs(h) < 0.97) {
		VERTEX.xz = normalize(VERTEX.xz) * 0.063;
		VERTEX.y = h > 0.0 ? 0.095 : -0.14;
	}
	float shape = fract(seed * 19.37);
	float size = mix(0.19, 0.61, shape * shape);
	VERTEX.xz *= mix(0.7, 1.6, fract(seed * 7.1));
	VERTEX.x += VERTEX.y * (shape - 0.5) * 0.64;
	VERTEX.y *= mix(0.45, 1.05, fract(seed * 13.4));
	VERTEX *= size;
	float spin = seed * TAU + TIME * (1.0 + seed);
	VERTEX.xz = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * VERTEX.xz;
	float lean = seed * TAU + 0.61 * sin(spin * 1.7);
	VERTEX.xy = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * VERTEX.xy;
}

void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(face, VIEW) < 0.0) { face = -face; }
	vec3 key = normalize((VIEW_MATRIX * vec4(-0.65,0.62,0.42,0.0)).xyz);
	float facet = smoothstep(-0.5,0.8,dot(face,key));
	float edge = abs(fract(UV.x * 6.0 + 0.5) - 0.5);
	float ridge = 1.0 - smoothstep(0.0,0.055,edge);
	float tip = smoothstep(0.51,1.0,crystal_height);
	vec3 body = mix(vec3(0.065,0.20,0.68), vec3(0.26,0.78,0.97),facet);
	ALBEDO = mix(body, vec3(0.85,0.98,1.0),clamp(ridge*0.61 + tip*0.72,0.0,1.0));
	EMISSION = contact_glint * vec3(0.30,0.74,1.0) * (0.25 + facet*0.55 + ridge*0.4);
	ALPHA = (0.72 + 0.22 * max(ridge,tip)) * COLOR.a;
}

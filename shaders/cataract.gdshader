shader_type spatial;
// Water that runs, tips over an edge and falls, in one sheet (Cataract). UV.x: metres across it. UV.y: seconds since it left
// its source, so what drifts on it speeds up and draws out into streaks exactly where the water does.
// COLOR.r: how much it falls (0 a pond, 1 a drop), COLOR.g: foam, COLOR.b: how still it lies (a ring of foam would tear where it closes), COLOR.a: how solid it is (its edges and its last metres thin out).
render_mode cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert, specular_disabled;
global uniform sampler2D ps2_grime;
uniform vec3 deep : source_color = vec3(0.1, 0.2, 0.22);
uniform vec3 shallow : source_color = vec3(0.24, 0.42, 0.44);
uniform vec3 lo : source_color = vec3(0.4, 0.55, 0.6);
uniform vec3 hi : source_color = vec3(0.9, 0.96, 0.98);
uniform float glow = 0.0;   // light of its own, for the dark
varying float run;

void vertex() {
	run = COLOR.r;
	VERTEX += NORMAL * sin(UV.y * 5.0 - TIME * 5.0 + UV.x * 1.7) * mix(0.015, 0.07, run) * (1.0 - COLOR.b);
}

void fragment() {
	float t = UV.y - TIME;
	float a = texture(ps2_grime, vec2(UV.x * 0.19, t * 0.23)).r;
	float b = texture(ps2_grime, vec2(UV.x * 0.43 + 0.37, t * 0.61 + 0.2)).r;
	float c = texture(ps2_grime, vec2(UV.x * 1.1 + 0.11, t * 0.37)).r;
	float rip = a * 0.5 + b * 0.5;
	float strand = a * 0.35 + b * 0.35 + c * 0.45;
	vec3 still = mix(deep, shallow, smoothstep(0.1, 0.95, rip)) + hi * 0.14 * smoothstep(0.62, 0.8, rip);
	vec3 white = mix(lo, hi, smoothstep(0.36, 0.78, strand));
	float foam = clamp(COLOR.g * smoothstep(0.75 - COLOR.g * 0.6, 0.95 - COLOR.g * 0.4, strand + 0.12), 0.0, 1.0);
	vec3 col = mix(mix(still, white, smoothstep(0.05, 0.75, run)), hi, foam);
	ALBEDO = col;
	EMISSION = col * glow;
	NORMAL = normalize(NORMAL + vec3(b - 0.5, 0.0, a - 0.5) * 0.35);
	// where it thins it goes strand by strand, not evenly
	float thin = 1.0 - COLOR.a;
	float solid = pow(COLOR.a, 1.2) * mix(1.0, smoothstep(0.3, 0.68, strand * 0.75 + rip * 0.3 + COLOR.a * 0.22), smoothstep(0.0, 0.55, thin));
	ALPHA = solid * mix(0.88, 0.62 + 0.36 * smoothstep(0.35, 0.7, strand), run);
}

shader_type sky;

// PS2-style sky dome: a flat overcast gradient, two scrolling low-detail cloud layers sampled from a small
// noise texture (no per-pixel fractal noise), a dim sun smear. `storm` blends to a tribulation sky.
uniform vec3 zenith : source_color = vec3(0.36, 0.42, 0.45);
uniform vec3 horizon : source_color = vec3(0.70, 0.70, 0.64);
uniform vec3 glow : source_color = vec3(0.95, 0.78, 0.55);
uniform vec3 cloud_lit : source_color = vec3(0.78, 0.77, 0.72);
uniform vec3 cloud_shade : source_color = vec3(0.38, 0.41, 0.42);
uniform vec3 storm_top : source_color = vec3(0.05, 0.055, 0.07);
uniform vec3 storm_low : source_color = vec3(0.17, 0.18, 0.2);
uniform float storm = 0.0;
uniform float flash = 0.0;
uniform float night = 0.0;
uniform float dusk = 0.0;
uniform float cover = 0.72;
uniform float clock = 0.0;     // seconds, stepped by Atmosphere: with TIME in here the engine relights the world from the sky every frame
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;   // small tiling noise (R)

void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 sd = LIGHT0_DIRECTION;
	float sun = max(dot(d, sd), 0.0);
	vec3 col = mix(horizon, zenith, smoothstep(0.0, 0.6, y));
	col += glow * pow(sun, 12.0) * 0.35;
	// cloud layers on a flattened dome, two speeds
	vec2 p = d.xz / (y * 0.8 + 0.1);
	float t = clock * 0.006;
	float c1 = texture(clouds, p * 0.08 + vec2(t, t * 0.4)).r;
	float c2 = texture(clouds, p * 0.21 - vec2(t * 1.7, t * 0.2) + 0.37).r;
	float c = c1 * 0.65 + c2 * 0.35;
	float cov = mix(cover, 0.95, storm);
	float cl = smoothstep(1.0 - cov, 1.0 - cov + 0.25, c) * smoothstep(0.0, 0.1, y);
	vec3 cc = mix(cloud_shade, cloud_lit, clamp(c2 * 1.3 - 0.15, 0.0, 1.0)) + glow * pow(sun, 6.0) * 0.25;
	col = mix(col, cc, cl * 0.9);
	col = mix(col, horizon, exp(-y * 7.0) * 0.7);
	if (!AT_CUBEMAP_PASS && d.y < 0.0) col = mix(col, horizon * 0.85, smoothstep(0.0, -0.2, d.y));
	vec3 sc = mix(storm_low, storm_top, smoothstep(0.0, 0.6, y)) + 0.07 * c;
	col = mix(col, sc, storm);
	// dusk glow low on the horizon, then night: a deep blue sky with stars where the clouds part
	col += vec3(0.55, 0.26, 0.1) * dusk * exp(-y * 5.0) * (1.0 - cl * 0.5);
	col = mix(col, col * vec3(0.1, 0.12, 0.2) + vec3(0.01, 0.015, 0.03), night);
	if (!AT_CUBEMAP_PASS) {
		vec3 g = floor(d * 320.0);
		float hsh = fract(sin(dot(g, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float star = step(0.9975, hsh) * smoothstep(0.02, 0.2, y) * (1.0 - cl) * (1.0 - storm);
		col += vec3(0.85, 0.9, 1.0) * star * night * (0.6 + 0.4 * sin(clock * 2.0 + hsh * 50.0));
	}
	col += vec3(0.75, 0.85, 1.0) * flash;
	COLOR = col;
}

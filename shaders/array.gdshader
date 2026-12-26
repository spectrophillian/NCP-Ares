shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// Spirit array dais: engraved stone, eight trigrams, yin-yang centre, glowing rotating rune ring.
// Round (the quad is cut to a disc) and paved in the same stone, scale, tint and grime as the courtyard
// floor (Mats.court_floor), sampled in world space so the paving runs on without a seam.
global uniform sampler2D ps2_grime;
uniform sampler2D stone_d : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 stone_tint : source_color = vec3(0.81, 0.78, 0.72);
uniform float tex_scale = 3.5;
uniform float grime = 0.75;
uniform vec3 glow_col : source_color = vec3(0.45, 0.95, 0.78);
uniform float energy = 1.0;
uniform float active = 0.0;
// what the place carves into its dais: 0 trigrams and yin-yang, 1 a lotus, 2 the moon and its phases, 3 a whirlpool of blood,
// 4 the rings of an old tree, 5 ripples on still water
uniform int motif = 0;
uniform vec3 ink_dark : source_color = vec3(0.31, 0.45, 0.46);
uniform vec3 ink_light : source_color = vec3(0.94, 0.93, 0.88);

float ring(float r, float a, float w) { return smoothstep(w, 0.0, abs(r - a)); }

varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;     // -1..1 across the dais
	float r = length(p);
	if (r > 1.0) discard;
	float ang = atan(p.y, p.x);
	vec3 st = texture(stone_d, wpos.xz / tex_scale).rgb * stone_tint;
	float blot = texture(ps2_grime, wpos.xz * 0.045 + wpos.y * 0.021).r;
	st *= mix(1.0, 0.5 + 0.7 * blot, grime);
	float groove = 0.0;
	groove += ring(r, 0.96, 0.012) + ring(r, 0.9, 0.006) + ring(r, 0.62, 0.008) + ring(r, 0.34, 0.01);
	// eight trigrams between 0.66 and 0.86
	float seg = floor((ang + PI) / (TAU / 8.0));
	float local = fract((ang + PI) / (TAU / 8.0)) - 0.5;
	float tri = 0.0;
	for (int l = 0; l < 3; l++) {
		float rr = 0.7 + float(l) * 0.055;
		float bar = smoothstep(0.018, 0.012, abs(r - rr)) * smoothstep(0.36, 0.32, abs(local));
		float bit = mod(floor((seg * 37.0 + float(l) * 3.0) / 2.0), 2.0);
		bar *= mix(1.0, smoothstep(0.03, 0.06, abs(local)), bit);
		tri += bar;
	}
	float turn8 = ang * 8.0 / TAU;
	if (motif == 1) {        // a wreath of petals
		float pt = abs(fract(ang * 16.0 / TAU) - 0.5) * 2.0;
		float tip = 0.66 + 0.2 * sqrt(max(0.0, 1.0 - pt * pt));
		tri = smoothstep(0.022, 0.008, abs(r - tip)) * step(0.655, r) + 0.45 * step(0.66, r) * step(r, tip - 0.05) * smoothstep(0.55, 0.4, pt);
	} else if (motif == 2) { // the moon waxing and waning round the rim
		vec2 q = vec2((fract(turn8) - 0.5) * r * TAU / 8.0, r - 0.76);
		float ph = (floor(turn8) + 4.0) / 8.0 * 2.0 - 1.0;
		tri = smoothstep(0.082, 0.074, length(q)) * smoothstep(0.074, 0.084, length(q - vec2(ph * 0.17, 0.0))) + 0.6 * smoothstep(0.012, 0.004, abs(length(q) - 0.082));
	} else if (motif == 3) { // hooked strokes, dragged round
		float hk = fract(ang * 9.0 / TAU + (r - 0.66) * 2.4);
		tri = step(0.67, r) * step(r, 0.87) * smoothstep(0.34 * (0.9 - r) / 0.24 + 0.03, 0.02, abs(hk - 0.5));
	}
	// yin-yang
	float yy = 0.0;
	if (r < 0.3) {
		vec2 q = p / 0.3;
		float s = step(0.0, q.x);
		float top = step(length(q - vec2(0.0, 0.5)), 0.5);
		float bot = step(length(q + vec2(0.0, 0.5)), 0.5);
		s = mix(s, 1.0, top); s = mix(s, 0.0, bot);
		s = mix(s, 0.0, step(length(q - vec2(0.0, 0.5)), 0.14));
		s = mix(s, 1.0, step(length(q + vec2(0.0, 0.5)), 0.14));
		if (motif == 1) {
			float a1 = abs(cos(ang * 4.0)); float a2 = abs(sin(ang * 4.0));
			float o1 = 0.3 * (0.52 + 0.46 * pow(a1, 0.6)); float o2 = 0.2 * (0.52 + 0.46 * pow(a2, 0.6));
			s = r < o2 ? smoothstep(0.012, 0.02, abs(r - o2)) : (r < o1 ? smoothstep(0.012, 0.02, abs(r - o1)) * 0.72 : 0.0);
			if (r < 0.06) s = 0.35;
		} else if (motif == 2) {
			s = smoothstep(0.235, 0.225, r) * smoothstep(0.2, 0.21, length(p - vec2(0.085, -0.045)));
		} else if (motif == 3) {
			s = smoothstep(0.42, 0.5, abs(fract(ang * 3.0 / TAU + sqrt(r) * 3.2 - TIME * 0.06) - 0.5) + 0.14) * step(0.05, r);
		} else if (motif == 5) {
			s = 0.25 + 0.75 * smoothstep(0.3, 0.46, abs(fract(r * 14.0 - TIME * 0.22) - 0.5));
		}
		yy = s;
	}
	vec3 col = st * (1.0 - groove * 0.45 - tri * 0.4);
	if (motif == 4) {        // no inlay: the whole dais is a felled giant
		float wob = 0.05 * sin(ang * 3.0 + 0.7) + 0.02 * sin(ang * 7.0) + 0.05 * blot;
		float gr = abs(fract(r * 13.0 + wob * 9.0) - 0.5) * 2.0;
		col = st * (0.62 + 0.5 * smoothstep(0.1, 0.55, gr)) * (1.0 - tri * 0.35);
		col *= 1.0 - 0.5 * smoothstep(0.03, 0.0, abs(fract(ang * 5.0 / TAU + 0.13) - 0.5) * r) * smoothstep(0.2, 0.9, r);
	}
	else if (r < 0.3) col = mix(ink_dark, ink_light, yy);
	// rune ring glow
	float runes = ring(r, 0.93, 0.03) * (0.6 + 0.4 * sin(ang * 24.0 + TIME * 1.5));
	float pulse = 0.55 + 0.45 * sin(TIME * 2.0);
	float g = (runes + tri * 0.6 + ring(r, 0.34, 0.012)) * (0.35 + active * 0.9) * pulse;
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = glow_col * g * energy * 3.0;
}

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
		yy = s;
	}
	vec3 col = st * (1.0 - groove * 0.45 - tri * 0.4);
	if (r < 0.3) col = mix(vec3(0.08, 0.17, 0.18), vec3(0.88, 0.85, 0.76), yy);
	// rune ring glow
	float runes = ring(r, 0.93, 0.03) * (0.6 + 0.4 * sin(ang * 24.0 + TIME * 1.5));
	float pulse = 0.55 + 0.45 * sin(TIME * 2.0);
	float g = (runes + tri * 0.6 + ring(r, 0.34, 0.012)) * (0.35 + active * 0.9) * pulse;
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = glow_col * g * energy * 3.0;
}

shader_type spatial;
// MakeHuman eyes: the texture's bottom-right disc is the cornea shell; drop it so the iris shows,
// and give the eyeball a wet gloss instead.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool detailed = false;
uniform float flash = 0.0;

void fragment() {
	if (distance(UV, vec2(0.935, 0.935)) < 0.075) discard;
	vec2 uv = UV;
	float glint = 0.0;
	if (detailed) {
		// The high-poly map has two iris discs on the diagonal. Keep the
		// limbus inside the eyelids and add a small, soft catchlight.
		vec2 center = UV.x > 0.5 ? vec2(0.71, 0.30) : vec2(0.29, 0.70);
		vec2 d = UV - center;
		uv += d * 0.17 * (1.0 - smoothstep(0.12, 0.24, length(d)));
		glint = 1.0 - smoothstep(0.004, 0.019, length(d - vec2(-0.027, -0.035)));
	}
	vec3 pigment = texture(tex, uv).rgb;
	if (detailed) pigment *= mix(vec3(0.43, 0.64, 0.8), vec3(0.88), smoothstep(0.12, 0.36, pigment.g));
	ALBEDO = pigment * 0.92;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	EMISSION = vec3(1.0, 0.9, 0.85) * flash * 1.6 + vec3(0.46) * glint;
}

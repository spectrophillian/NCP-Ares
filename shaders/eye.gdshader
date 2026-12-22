shader_type spatial;
// MakeHuman eyes: the texture's bottom-right disc is the cornea shell; drop it so the iris shows,
// and give the eyeball a wet gloss instead.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float flash = 0.0;

void fragment() {
	if (distance(UV, vec2(0.935, 0.935)) < 0.075) discard;
	ALBEDO = texture(tex, UV).rgb * 0.92;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	EMISSION = vec3(1.0, 0.9, 0.85) * flash * 1.6;
}

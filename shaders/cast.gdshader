shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// The people of the valley (nc_* models): one painted sheet for body, clothes and hair.
// COLOR.r = 1 where there is cloth that may be dyed, 0 on skin, hair and shoes.
uniform sampler2D skin_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color = vec3(1.0);
uniform float dyed = 0.0;         // how much of the dye takes
uniform float glow = 0.0;         // burning cracks, eyes and runes: what is bright and strongly coloured shines
uniform float flash = 0.0;        // hit flash
uniform vec3 warn_col : source_color = vec3(1.0, 0.25, 0.1);
uniform float warn = 0.0;         // attack telegraph rim
uniform vec3 aura_col : source_color = vec3(0.5, 1.0, 0.8);
uniform float aura = 0.0;         // cultivation aura rim

void fragment() {
	vec3 c = texture(skin_tex, UV).rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, dye * lum * 2.2, dyed * COLOR.r);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(edge, 3.0);
	float top = max(c.r, max(c.g, c.b));
	float hot = smoothstep(0.32, 0.7, top) * smoothstep(0.45, 0.8, (top - min(c.r, min(c.g, c.b))) / max(top, 0.01));
	EMISSION = c * hot * glow + vec3(1.0, 0.9, 0.85) * flash * 1.6 + warn_col * warn * (0.25 + fres * 2.5) + aura_col * aura * pow(edge, 5.0) * 0.9;   // a thin edge of qi: folds and fur turn away from the eye too, and a wide one paints them over
}

shader_type spatial;
// MakeHuman hair, brows and lashes: alpha-tested strands, recoloured from the texture's luminance.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 hair_col : source_color = vec3(0.09, 0.075, 0.06);
uniform float tint = 1.0;          // 0 = keep the texture colour
uniform float cut = 0.4;
uniform float flash = 0.0;
uniform vec3 aura_col : source_color = vec3(0.5, 1.0, 0.8);
uniform float aura = 0.0;

void fragment() {
	vec4 t = texture(tex, UV);
	float lum = dot(t.rgb, vec3(0.3, 0.55, 0.15));
	ALBEDO = mix(t.rgb, hair_col * clamp(0.2 + lum * 2.4, 0.0, 1.3), tint);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ALPHA_ANTIALIASING_EDGE = cut;
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
	// strand sheen along the tangent-ish direction
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	BACKLIGHT = hair_col * 0.4;
	EMISSION = vec3(1.0, 0.9, 0.85) * flash * 1.6 + aura_col * aura * fres * 1.2;
}

shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// Mannequin body recoloured per region: COLOR.rgb = base colour, COLOR.a = 1 cloth / 0 skin.
uniform sampler2D cloth_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloth_n : hint_normal, filter_linear_mipmap, repeat_enable;
// MakeHuman bodies: real skin texture where COLOR.a = 0
uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
uniform bool use_skin_tex = false;
uniform vec3 complexion : source_color = vec3(0.0);
uniform float flash = 0.0;        // hit flash
uniform vec3 warn_col : source_color = vec3(1.0, 0.25, 0.1);
uniform float warn = 0.0;         // attack telegraph rim
uniform vec3 aura_col : source_color = vec3(0.5, 1.0, 0.8);
uniform float aura = 0.0;         // cultivation aura rim

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float cloth = COLOR.a;
	vec3 base = COLOR.rgb;
	vec2 tuv = vec2(lpos.x + lpos.z, lpos.y) * 3.0;
	vec3 tex = texture(cloth_d, tuv).rgb;
	float lum = dot(tex, vec3(0.333));
	// MakeHuman: COLOR.rgb on skin is a multiplier (white, or the hair colour on the scalp under thin hair)
	vec3 skin = base;
	if (use_skin_tex) {
		// A coarser mip keeps the painted lip and eye tones without fine skin noise.
		bool painted = complexion.r > 0.0;
		skin *= texture(skin_tex, UV, painted ? 1.6 : 0.0).rgb;
		if (painted) skin *= complexion;
	}
	vec3 c = mix(skin, base * (0.8 + (lum - 0.55) * 0.7), cloth);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(1.0, 0.9, 0.85) * flash * 1.6 + warn_col * warn * (0.25 + fres * 2.5) + aura_col * aura * fres * 1.4;
}

shader_type spatial;
#if CURRENT_RENDERER == RENDERER_MOBILE
render_mode diffuse_lambert, specular_disabled, shadows_disabled;   // (with shadows the phone renderer leaves black holes where the sun only grazes the rock)
#else
render_mode diffuse_lambert, specular_disabled;
#endif
// Crags, ledges and boulders of the mountains themselves (Landmarks.rock): the terrain's own rock and grime.
#include "mountain_rock.gdshaderinc"
uniform float snowline = 1.0;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 alb = mountain_rock(wpos, wn);
	float g1 = texture(ps2_grime, wpos.xz * 0.013).r; float g2 = texture(ps2_grime, wpos.xz * 0.09 + 0.3).r;
	alb *= 0.62 + 0.5 * g1 * (0.7 + 0.3 * g2);
	ALBEDO = alb; ROUGHNESS = 1.0; SPECULAR = 0.0;
}

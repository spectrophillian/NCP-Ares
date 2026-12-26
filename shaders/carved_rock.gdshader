shader_type spatial;
#if CURRENT_RENDERER == RENDERER_MOBILE
render_mode diffuse_lambert, specular_disabled, shadows_disabled;   // (with shadows the phone renderer leaves black holes where the sun only grazes the rock)
#else
render_mode diffuse_lambert, specular_disabled;
#endif
// Statues left standing in the mountain (Sage): the mountain's own rock, dressed smooth by the chisel. COLOR.r is how open a
// spot lies, COLOR.b how hollow (dirt and shadow gather there): baked by tools/blender/sage.py.
#include "mountain_rock.gdshaderinc"
uniform vec3 key = vec3(0.3, 0.75, 0.6);   // where the light the carver worked by came from: deepens the modelling in the shade of the bay
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 raw = mountain_rock(wpos, wn);
	float l = dot(raw, vec3(0.34));
	vec3 stone = vec3(0.47, 0.395, 0.315) * mix(0.72, 1.22, smoothstep(0.08, 0.42, l));
	float moss = smoothstep(0.55, 0.95, wn.y) * smoothstep(0.35, 0.6, texture(macro, wpos.xz / 31.0 + wpos.y / 47.0).r);
	vec3 alb = mix(mix(raw, stone, 0.74), raw * 0.9, moss * 0.7);
	// old rain: dark tongues below whatever sheds water
	float run = texture(ps2_grime, vec2((wpos.x + wpos.z * 0.83) * 0.09, wpos.y * 0.008)).g;
	alb *= mix(1.0, 0.7 + 0.45 * run, 0.3 * (1.0 - smoothstep(0.3, 0.8, abs(wn.y))));
	alb *= mix(0.24, 1.1, clamp(COLOR.r, 0.0, 1.0));
	float cut = COLOR.b > 0.995 && COLOR.r > 0.995 ? 0.5 : COLOR.b;   // (pieces built in the game carry no colours: plain white)
	alb *= mix(1.42, 0.38, smoothstep(0.12, 0.9, cut));   // edges worn pale, dirt in the grooves
	alb *= mix(0.42, 1.34, smoothstep(-0.35, 0.95, dot(normalize(wn), normalize(key))));
	float g1 = texture(ps2_grime, wpos.xz * 0.013).r;
	ALBEDO = alb * (0.78 + 0.34 * g1); ROUGHNESS = 1.0; SPECULAR = 0.0;
}

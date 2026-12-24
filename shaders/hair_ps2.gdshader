shader_type spatial;
// PS2 hair (tools/makehuman/hair.py): solid sculpted shells, strands painted along UV.v, a cel highlight
// and the baked ambient occlusion from COLOR. Two-sided for the hanging tails and panels.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;
uniform vec3 hair_col : source_color = vec3(0.09, 0.075, 0.06);
uniform sampler2D strands : filter_linear_mipmap, repeat_enable;
uniform float flash = 0.0;
uniform vec2 uv_scale = vec2(1.0);   // pelts (g_fur) use a denser, shaggier strand pattern
uniform vec3 aura_col : source_color = vec3(0.5, 1.0, 0.8);
uniform float aura = 0.0;

void fragment() {
	vec2 uv = UV * uv_scale;
	float s = texture(strands, vec2(uv.x * 3.0, uv.y * 0.15)).r;
	float s2 = texture(strands, vec2(uv.x * 7.3 + 0.37, uv.y * 0.3)).r;
	float str = mix(s, s2, 0.4);
	vec3 c = hair_col * (0.82 + 0.28 * str);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float key = dot(NORMAL, vec3(0.47, 0.53, 0.70));
	float band = smoothstep(0.73, 0.77, key + 0.06*str);
	c *= mix(0.54, 1.0, smoothstep(0.19, 0.24, key));
	c += (hair_col*0.42 + vec3(0.006,0.008,0.012))*band;
	c *= 0.6 + 0.4 * sqrt(COLOR.r);
	ALBEDO = c * mix(0.25,1.0,smoothstep(0.05,0.18,dot(NORMAL,VIEW)));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(1.0, 0.9, 0.85) * flash * 1.6 + aura_col * aura * fres * 1.2;
}

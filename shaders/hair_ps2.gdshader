shader_type spatial;
// PS2 hair (tools/makehuman/hair.py): solid sculpted shells, strands painted along UV.v, a soft shine band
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
	vec3 c = hair_col * (0.6 + 0.55 * str);
	// painted shine: a band near the crown, broken up by the strands
	float band = exp(-pow((UV.y - 0.5) * 4.0, 2.0)) * smoothstep(0.55, 0.95, str);
	c += (hair_col * 1.2 + vec3(0.025)) * band * 0.5;
	float ao = sqrt(COLOR.r);
	c *= 0.55 + 0.45 * ao;
	if (!FRONT_FACING) { c *= 0.55; NORMAL = -NORMAL; }
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(1.0, 0.9, 0.85) * flash * 1.6 + aura_col * aura * fres * 1.2;
}

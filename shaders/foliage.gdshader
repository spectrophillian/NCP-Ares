shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;

// Tree leaves/twigs, PS2-style: alpha-scissored cards, muted colour, wind sway, tint for autumn variants.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_amount = 0.0;
uniform float sway = 1.0;
uniform float wind = 1.0;
uniform float alpha_cut = 0.42;

varying float vary;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vary = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float hgt = max(VERTEX.y, 0.0);
	float ph = TIME * (1.2 + vary * 0.4) + o.x * 0.05 + o.z * 0.07;
	float big = sin(ph) * 0.5 + sin(ph * 0.47 + 1.3) * 0.5;
	float flutter = sin(TIME * 7.0 + VERTEX.x * 3.0 + VERTEX.z * 2.0 + vary * 20.0);
	float k = hgt * hgt * 0.0018 * sway * wind;
	VERTEX.x += big * k + flutter * 0.025 * wind * min(hgt * 0.1, 1.0);
	VERTEX.z += big * k * 0.6 + flutter * 0.02 * wind * min(hgt * 0.1, 1.0);
}

void fragment() {
	vec4 a = texture(albedo_tex, UV);
	// small mips average the leaf alpha away, so sparse canopies vanish at range: boost alpha per mip level
	float lod = textureQueryLod(albedo_tex, UV).y;
	a.a *= 1.0 + max(lod, 0.0) * 0.35;
	if (a.a < alpha_cut) discard;
	vec3 c = a.rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, tint * lum * 2.2, tint_amount);
	c *= 0.8 + vary * 0.2;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.7) * vec3(0.9, 0.95, 0.85);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}

// Shared PS2-style world surface (include; see ps2_surface*.gdshader). Albedo only, no normal or roughness
// maps; vertex-lit with no specular. Two cheap stand-ins for the baked lighting of the era:
//  - grime: blotchy stains, and vertical rain streaks on walls (global noise texture ps2_grime)
//  - contact shadow: surfaces darken where they meet the terrain (global height map ps2_terrain_h)
global uniform sampler2D ps2_terrain_h;
global uniform sampler2D ps2_grime;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tex_scale = 1.0;     // metres per texture repeat (triplanar)
uniform float grime = 0.55;
uniform float contact = 1.0;
uniform bool triplanar = true;

varying vec3 wpos;
varying vec3 wn;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 col;
	if (triplanar) {
		vec3 bw = pow(abs(wn), vec3(4.0)); bw /= (bw.x + bw.y + bw.z);
		vec3 p = wpos / tex_scale;
		col = texture(albedo_tex, p.zy).rgb * bw.x + texture(albedo_tex, p.xz).rgb * bw.y + texture(albedo_tex, p.xy).rgb * bw.z;
	} else {
		col = texture(albedo_tex, UV).rgb;
	}
	col *= tint.rgb;
	float blot = texture(ps2_grime, wpos.xz * 0.045 + wpos.y * 0.021).r;
	float streak = texture(ps2_grime, vec2((wpos.x + wpos.z) * 0.35, wpos.y * 0.04)).g;
	float dirt = mix(blot, streak, 1.0 - abs(wn.y));
	col *= mix(1.0, 0.5 + 0.7 * dirt, grime);
	float th = texture(ps2_terrain_h, (wpos.xz + 512.0) / 1024.0).r;
	float above = wpos.y - th;
	float floor_k = smoothstep(0.6, 0.95, wn.y);                      // floors barely darken; walls and posts do
	col *= mix(1.0, mix(mix(0.45, 0.88, floor_k), 1.0, smoothstep(-0.2, 1.8, above)), contact);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

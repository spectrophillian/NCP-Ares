// The rock of the mountains, shared by the terrain and by every crag, ledge and boulder that stands on or in it, so that the
// two never show where one ends and the other begins. World-triplanar at two scales (one alone repeats up a tall face),
// laid down in beds of lighter and darker stone, streaked by rain, green where something can hold on.
global uniform sampler2D ps2_grime;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_d : source_color, filter_linear_mipmap, repeat_enable;

vec3 mountain_rock(vec3 p, vec3 n) {
	vec3 bw = pow(abs(n), vec3(4.0)); bw /= (bw.x + bw.y + bw.z);
	vec3 q = p / 7.0; vec3 w = p.yxz / 29.0 + 0.37;
	vec3 a = texture(rock_d, q.zy).rgb * bw.x + texture(rock_d, q.xz).rgb * bw.y + texture(rock_d, q.xy).rgb * bw.z;
	vec3 b = texture(rock_d, w.xz).rgb * bw.x + texture(rock_d, w.yz).rgb * bw.y + texture(rock_d, w.xy).rgb * bw.z;
	float la = dot(a, vec3(0.33)); float lb = dot(b, vec3(0.33));
	vec3 c = mix(vec3(la), a, 0.32) * mix(0.62, 1.5, smoothstep(0.1, 0.55, lb));
	// beds: the height bent a little by the same noise that bends the ledges
	float sway = texture(macro, p.xz / 410.0).r;
	float bed = texture(ps2_grime, vec2(sway * 0.6, p.y * 0.021 + sway * 0.8)).r;
	float seam = texture(ps2_grime, vec2(0.3 + sway * 0.4, p.y * 0.11 + sway * 3.0)).r;
	c *= mix(vec3(0.74, 0.76, 0.76), vec3(1.12, 1.07, 0.98), smoothstep(0.35, 0.75, bed)) * mix(0.8, 1.08, smoothstep(0.3, 0.6, seam));
	// rain streaks and the shadow of the clefts, only on faces
	float face = 1.0 - smoothstep(0.35, 0.8, abs(n.y));
	float streak = texture(ps2_grime, vec2((p.x + p.z * 0.83) * 0.055, p.y * 0.0045 + sway)).g;
	c *= mix(1.0, 0.6 + 0.6 * streak, face * 0.5);
	// green: thick on ledges, in tufts on the faces
	float patchy = texture(macro, vec2(p.x + p.z * 0.6, p.y * 1.7 + p.z * 0.5) / 74.0).r;
	float hold = smoothstep(0.42, 0.72, patchy * 0.55 + max(n.y, 0.0) * 0.75);
	vec3 green = texture(grass_d, p.xz / 3.0 + vec2(p.y * 0.21, 0.0)).rgb * vec3(0.42, 0.5, 0.33);
	return mix(c, green, hold * 0.86);
}

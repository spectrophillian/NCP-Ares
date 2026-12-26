shader_type spatial;
// Water falling off a floating isle: streaks running down a card, thinning into mist before the foot.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
global uniform sampler2D ps2_grime;
uniform vec3 lo : source_color = vec3(0.42, 0.56, 0.62);
uniform vec3 hi : source_color = vec3(0.88, 0.95, 0.98);
uniform float foot = 0.35;   // where along its fall it starts to thin out

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float a = texture(ps2_grime, vec2(UV.x * 0.9, UV.y * 0.35 - TIME * 0.42)).g;
	float b = texture(ps2_grime, vec2(UV.x * 2.3 + 0.4, UV.y * 0.8 - TIME * 0.7)).r;
	float body = smoothstep(1.0, 0.55, across) * (1.0 - smoothstep(foot, 1.0, UV.y));
	ALBEDO = mix(lo, hi, smoothstep(0.35, 0.95, a * 0.7 + b * 0.5));
	ALPHA = clamp(body * (0.35 + 0.75 * a), 0.0, 0.9);
}

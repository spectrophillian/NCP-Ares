shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

// The brushwork rotates with the plane. Draw the circular strokes analytically
// so even a ten-metre seal has smooth edges at the player's feet.
uniform sampler2D motif : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 rim_color : source_color;
uniform bool heart = false;
uniform bool double_rim = false;
uniform float inner = 0.0;
uniform float opacity = 1.0;
// How far the ground rises under the seal, round it and outwards (Taiji._lay); a reach of nought leaves the disc flat.
uniform sampler2D ground : filter_linear, repeat_enable;
uniform float ground_reach = 0.0;

void vertex() {
	if (ground_reach > 0.0) {
		vec2 off = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - MODEL_MATRIX[3].xz;
		VERTEX.y += textureLod(ground, vec2(atan(off.y, off.x + 1e-5) / TAU, clamp(length(off) / ground_reach, 0.03, 0.97)), 0.0).r;
	}
}

// Conserve the coverage of a stroke narrower than one screen pixel.
float stroke(float d, float width, float pixel) {
	float half_span = max(width, pixel) * 0.5;
	float edge = min(width, pixel) * 0.5;
	return (1.0 - smoothstep(half_span - edge, half_span + edge, abs(d))) * min(1.0, width / pixel);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float pixel = max(fwidth(r), 0.0001);
	if (r > 1.0 || (!heart && r < 0.65)) { discard; }

	// Fit the brushwork between rims, allowing for the neighbouring
	// rings expanding and contracting out of phase.
	float edge = double_rim ? 0.937 : 0.952;
	float inset = mix(-0.032 * inner, 1.0 - edge, (r - inner) / (edge - inner));
	vec2 uv = 0.5 + 0.5 * p * (1.0 + inset / max(0.001, r));
	vec4 ink = texture(motif, uv);
	vec4 soft = textureLod(motif, uv, 3.0);
	float mask = 1.0 - smoothstep(edge, edge + 0.01, r);
	float light = max(ink.r, max(ink.g, ink.b));
	float lit = smoothstep(0.30, 0.75, light);
	// The dark backing of an emblem lets the ground show through.
	float paint = ink.a * mask * (heart ? mix(0.16, 0.55, lit) : 0.41);
	float haze = soft.a * mask * max(soft.r, max(soft.g, soft.b)) * 0.12;

	float d = r - 0.969;
	float gleam = 0.5 + 0.5 * dot(p, vec2(0.8, 0.6));
	float width = double_rim ? 0.014 : 0.010;
	float ring = stroke(d, width, pixel) * (double_rim ? 0.70 : 0.58);
	if (double_rim) {
		ring += stroke(d + 0.025, 0.0045, pixel) * 0.44;
	}
	// A tapered wash of light follows the spinning rim, even without bloom.
	float halo = exp2(-abs(d) * 53.0) * (double_rim ? 0.38 : 0.25);
	float line = (ring + halo) * (0.62 + 0.38 * gleam);
	// A trace of dark ink beside the light keeps yellow legible on sunlit stone.
	float shade = 0.20 * stroke(abs(d) - width * 0.85, 0.006, pixel);
	float alpha = paint + haze + line + shade;
	vec3 color = (ink.rgb * paint + soft.rgb * haze) * tint * 1.28 + rim_color * line * 1.85;
	ALBEDO = color / max(alpha, 0.001);
	ALPHA = min(alpha, 0.82) * opacity;
}

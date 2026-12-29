shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

// The outer rings of the cultivation seal (scripts/fx/seal_crown.gd): one mesh, each ring turning at its own steady pace.
// UV.x runs round the seal, UV.y from a ring's inner edge to its outer one. CUSTOM0: the ring's number, how often its tile
// goes round, its pace in turns a second, and the radius of the vertex in metres.
uniform sampler2DArray motifs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground : filter_linear, repeat_enable;
uniform bool inked = false;      // a path's tiles carry inks of their own
uniform int last = 0;            // the ring being laid
uniform float fill = 1.0;        // and how much of it is
uniform float reach = 10.0;
uniform int points = 0;
uniform float star_d = 10.0;     // how close to the middle the star's lines pass
uniform vec3 star_color : source_color = vec3(1.0);
uniform float open = 1.0;
uniform float beat = 0.0;

varying flat vec3 ring;
varying float shown;
varying vec2 at;

void vertex() {
	ring = CUSTOM0.xyz;
	// the rings open outward one after another, after the ten of the inner seal
	float i = ring.x + 10.0;
	shown = clamp(open * (1.0 + i * 0.3) - i * 0.3, 0.0, 1.0);
	at = VERTEX.xz;
	VERTEX.xz *= mix(0.8, 1.0, shown);
	VERTEX.y = 0.1 + textureLod(ground, vec2(UV.x, clamp(CUSTOM0.w / reach, 0.03, 0.97)), 0.0).r;
}

float stroke(float d, float width, float pixel) {
	float half_span = max(width, pixel) * 0.5;
	float edge = min(width, pixel) * 0.5;
	return (1.0 - smoothstep(half_span - edge, half_span + edge, abs(d))) * min(1.0, width / pixel);
}

void fragment() {
	float r = length(at);
	float pixel = max(fwidth(r), 0.0005);
	float a = UV.x + ring.z * beat;                   // round the turning ring, in turns
	float lit = int(ring.x) == last ? 1.0 - step(fill, fract(a)) : 1.0;
	float v = UV.y;

	// the ornament, between the rims
	vec2 uv = vec2(a * ring.y, 1.0 - clamp((v - 0.06) / 0.88, 0.0, 1.0));
	vec4 ink = texture(motifs, vec3(uv, ring.x));
	float light = max(ink.r, max(ink.g, ink.b));
	float broad = 1.0 - mod(ring.x, 2.0);             // the emblems' rings, and the narrow ones between them
	float paint = ink.a * smoothstep(0.02, 0.07, v) * (1.0 - smoothstep(0.93, 0.98, v)) * mix(0.1, 0.72, lit);
	vec3 pigment = inked ? ink.rgb : ink.rgb * COLOR.rgb;
	float haze = light * 0.04 * lit;
	float wash = broad * (0.05 + 0.07 * v) * lit;     // a breath of colour behind the emblems, deepest at the rim

	// the rims: metres from the nearest edge of the ring
	float wide = fwidth(v) / pixel;                   // rings to the metre
	float d = min(v, 1.0 - v) / max(wide, 0.001);
	float gleam = 0.5 + 0.5 * cos(TAU * (a - 0.1));
	float outer = step(0.5, v);
	float line = (stroke(d - 0.03, mix(0.03, 0.07, broad * outer), pixel) * mix(0.3, 0.62, broad * outer) + exp2(-d * 9.0) * 0.2 * broad * outer) * (0.6 + 0.4 * gleam) * mix(0.45, 1.0, lit);
	// twelve pearls on each ring, one for every realm of its order
	float twelfth = (fract(a * 12.0 + 0.5) - 0.5) / 12.0 * TAU * r;
	float pearl = 1.0 - smoothstep(0.1, 0.1 + pixel, abs(twelfth) + (1.0 - v) / max(wide, 0.001));
	line = max(line, pearl * lit);

	// the star: lines that touch the inner seal and end on the rim, tangent by tangent
	float star = 0.0;
	if (points > 0 && r > star_d) {
		float o = acos(clamp(star_d / r, -1.0, 1.0));
		float s = TAU / float(points);
		float th = atan(at.y, at.x) + beat * 0.02;
		for (int k = -1; k <= 1; k += 2) {
			float off = mod(th + float(k) * o + s * 0.5, s) - s * 0.5;
			star += stroke(r * cos(o + abs(off) * (off * float(k) > 0.0 ? -1.0 : 1.0)) - star_d, 0.09, pixel) * 0.6;
		}
	}

	// a slow wave of light runs outward through the rings, on from the inner seal's
	float pulse = 0.65 + 0.35 * (0.5 + 0.5 * sin(beat * 2.2 - (ring.x + 10.0) * 0.9));
	float alpha = paint + haze + wash + line + star;
	vec3 color = pigment * paint * 1.35 + pigment * haze + COLOR.rgb * wash + COLOR.rgb * line * 1.85 + star_color * star * 1.6;
	ALBEDO = color / max(alpha, 0.001);
	ALPHA = min(alpha * 1.2, 0.86) * shown * pulse;
}

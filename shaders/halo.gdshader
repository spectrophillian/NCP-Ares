shader_type spatial;
// Far-off light: a camera-facing glow that keeps a minimum size on screen, so settlements read as
// clusters of lights from across the map. Hidden up close, where the real lantern and its light take over
// (unless its colour has alpha 0: a beacon that glows from anywhere).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;

uniform float night = 1.0;       // 0 by day, 1 at night (set by Atmosphere)
uniform float haze = 0.0;        // fog/rain dims the far lights a little
varying float fade;

void vertex() {
	vec3 centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sc = length(MODEL_MATRIX[0].xyz);
	float d = length(centre);
	float s = sc * max(1.6, d * 0.011);
	VERTEX = centre + vec3(VERTEX.xy * s, 0.0);
	fade = mix(1.0, smoothstep(45.0, 110.0, d), COLOR.a) * (1.0 - smoothstep(2200.0, 2600.0, d)) * (1.0 - haze * smoothstep(150.0, 900.0, d) * 0.8);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float core = pow(max(0.0, 1.0 - r), 3.0);
	float glow = core * 1.6 + pow(max(0.0, 1.0 - r), 1.4) * 0.35;
	ALBEDO = COLOR.rgb * glow * fade * mix(0.1, 2.6, night);
}

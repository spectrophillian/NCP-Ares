shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// A clipped bush (Landmarks.bushes): cards of leaves over a dark heart, darker towards the ground, stirring a little.
uniform sampler2D leaves : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
varying float up;
void vertex() {
	up = clamp(VERTEX.y, 0.0, 1.0);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.4 + w.x * 1.7 + w.z) * 0.012 * up;
}
void fragment() {
	vec4 c = vec4(0.05, 0.07, 0.03, 1.0);
	if (UV.x > -0.5) c = texture(leaves, UV);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = c.rgb * tint * mix(0.5, 1.12, up);
	ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}

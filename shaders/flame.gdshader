shader_type spatial;
// Fire for bowls, beacons and candles: small faceted tongues that lean and flicker, pale at the root and the
// instance's own colour at the tip. One MultiMesh per place draws all of its flames (scripts/world/site_kit.gd).
render_mode unshaded, cull_disabled, shadows_disabled;

varying float up;

void vertex() {
	up = clamp(VERTEX.y, 0.0, 1.0);
	float k = TIME * 7.0 + MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
	VERTEX.x += (sin(k - up * 4.0) * 0.12 + sin(k * 1.7 - up * 6.0) * 0.06) * up;
	VERTEX.z += cos(k * 0.83 - up * 5.0) * 0.11 * up;
	VERTEX.y *= 1.0 + 0.14 * sin(k * 1.3);
}

void fragment() {
	vec3 pale = mix(COLOR.rgb, vec3(1.0, 0.93, 0.74), 0.5);
	ALBEDO = mix(pale, COLOR.rgb, smoothstep(0.02, 0.42, up)) * mix(1.15, 0.8, up);
}

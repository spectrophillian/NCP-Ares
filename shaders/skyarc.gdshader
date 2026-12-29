shader_type spatial;
// Lightning that jumps between the rods of the storm isle (StormIsle.arcs): every bolt is a jagged ribbon that faces the
// camera and shows for a blink now and then. COLOR.r: its own moment. UV.x: which edge of the ribbon, UV2: which way it runs.
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 tint : source_color = vec3(0.7, 0.6, 1.0);
varying float on;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void vertex() {
	float beat = floor(TIME * 9.0);
	float mine = COLOR.r * 97.0;
	on = step(0.94, hash(beat * 0.37 + mine)) * (0.55 + 0.45 * hash(beat + mine * 3.0));
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 way = normalize(vec3(UV2.x, 0.0001, UV2.y));
	vec3 across = normalize(cross(normalize(CAMERA_POSITION_WORLD - p), way) + vec3(0.0, 0.35, 0.0));
	float d = distance(CAMERA_POSITION_WORLD, p);
	VERTEX += across * (UV.x - 0.5) * (0.22 + d * 0.0035);
	if (on < 0.01) VERTEX = vec3(0.0);   // nothing to draw between two flashes
}

void fragment() {
	float core = 1.0 - abs(UV.x - 0.5) * 2.0;
	ALBEDO = mix(tint, vec3(1.0), smoothstep(0.45, 0.8, core)) * on * smoothstep(0.0, 0.7, core) * 1.6;
}

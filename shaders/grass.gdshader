shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled, skip_vertex_transform;

// PS2-style grass: clumps of two crossed alpha cards (MultiMesh) with a small generated blade texture,
// muted colour that follows the ground's dryness, a gentle sway, shrunk away at the draw radius.
uniform sampler2D clump_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 base_col : source_color = vec3(0.16, 0.2, 0.1);
uniform vec3 tip_col : source_color = vec3(0.46, 0.5, 0.3);
uniform vec3 dry_col : source_color = vec3(0.55, 0.5, 0.33);
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float wind = 1.0;
uniform vec3 player = vec3(0.0);
uniform float fade_start = 30.0;
uniform float fade_end = 44.0;

uniform vec3 snow_zone = vec3(60.0, 300.0, 0.0);   // as in terrain.gdshader; 0: no frost on the blades
uniform sampler2D lands : filter_linear, repeat_disable;   // as in terrain.gdshader: the lands behind the sects
uniform vec3 blight = vec3(0.0, 0.0, 0.0);   // as in terrain.gdshader: the grass there is dead

varying float hgt;
varying float dry;
varying float dead;
varying float rime;
varying vec4 land;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 root = MODEL_MATRIX[3].xyz;
	hgt = 1.0 - UV.y;
	float gust = sin(root.x * 0.05 + TIME * 1.3) * 0.5 + 0.5;
	w.x += hgt * (0.06 + gust * 0.1) * wind * sin(TIME * 2.0 + root.z * 0.3);
	vec3 away = w - player;
	w.xz += normalize(away.xz + 0.001) * hgt * 0.35 * smoothstep(1.0, 0.2, length(away.xz));
	float fade = 1.0 - smoothstep(fade_start, fade_end, length(root - CAMERA_POSITION_WORLD));
	w.y = mix(root.y, w.y, fade);
	dry = texture(macro, root.xz / 260.0).r;
	dead = blight.z > 0.0 ? 1.0 - smoothstep(blight.z * 0.7, blight.z, length(root.xz - blight.xy)) : 0.0;
	rime = snow_zone.z > 0.0 ? 1.0 - smoothstep(snow_zone.z * 0.6, snow_zone.z, length(root.xz - snow_zone.xy)) : 0.0;
	land = max(abs(root.x), abs(root.z)) > 690.0 ? textureLod(lands, (root.xz + 1284.0) / 2568.0, 0.0) : vec4(0.0);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	vec4 t = texture(clump_tex, UV);
	if (t.a < 0.5) discard;
	vec3 tip = mix(tip_col, dry_col, smoothstep(0.35, 0.8, dry));
	vec3 col = mix(mix(base_col, tip, hgt), mix(vec3(0.05, 0.035, 0.04), vec3(0.24, 0.18, 0.17), hgt), dead);
	col = mix(col, mix(vec3(0.3, 0.32, 0.29), vec3(0.78, 0.82, 0.86), hgt), rime * 0.85);   // frozen stiff and white with rime
	col = mix(col, vec3(dot(col, vec3(0.36))) * land.rgb / max(land.a, 0.004) * 2.2, land.a * 0.9);
	ALBEDO = col * (0.75 + 0.35 * t.r);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

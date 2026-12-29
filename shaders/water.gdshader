shader_type spatial;
// PS2-style river water: a murky translucent plane. Two copies of a small ripple texture scroll downstream
// at different speeds; a flat sky sheen fades in at grazing angles; deep water goes dark and opaque.
// NOTE: must not use depth_draw_always, or the water lands in the depth pre-pass and the depth-based
// colour/alpha below measures zero against itself.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled, unshaded;

uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform sampler2D wave_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_b : filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.32, 0.36, 0.28);
uniform vec3 deep : source_color = vec3(0.06, 0.09, 0.07);
uniform vec3 sky_col : source_color = vec3(0.6, 0.63, 0.6);
uniform float speed = 0.5;
uniform float storm = 0.0;
uniform float murk = 1.0;   // how fast it swallows what lies in it: high for ink and blood
uniform vec3 foam = vec3(0.6, 0.6, 0.55);   // the line at its banks (linear)
uniform float flecks = 1.0;   // specks of light on it
uniform bool debug_depth = false;

varying vec3 wpos;

vec2 flow_dir(float x) {   // derivative of Terrain.river_z
	float dz = 22.0 / 95.0 * cos(x / 95.0) + 8.0 / 37.0 * cos(x / 37.0 + 1.3);
	return normalize(vec2(1.0, dz));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wpos.x * 0.35 + TIME * 1.3) * cos(wpos.z * 0.29 - TIME * 1.1) * (0.03 + storm * 0.06);
}

void fragment() {
	vec2 dir = flow_dir(wpos.x);
	float r1 = texture(wave_a, wpos.xz / 9.0 - dir * TIME * speed * 0.12).r;
	float r2 = texture(wave_b, wpos.xz / 4.0 - dir * TIME * speed * 0.21 + 0.37).r;
	float rip = r1 * 0.6 + r2 * 0.4;
	float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 wp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_z = -wp.z / wp.w;
	float thick = clamp(scene_z - (-VERTEX.z), 0.0, 10.0);
	thick *= murk;
	float dk = smoothstep(0.0, 2.2, thick);
	vec3 col = mix(shallow, deep, dk) * (0.8 + rip * 0.45);
	float fres = pow(1.0 - clamp(dot(normalize(-VERTEX), mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0)) , 0.0, 1.0), 3.0);
	col = mix(col, sky_col * (0.85 + rip * 0.3), fres * 0.6);
	col += vec3(0.2) * flecks * smoothstep(0.78, 0.95, rip) * (1.0 - dk * 0.5);     // flecks of light
	col = mix(col, foam, smoothstep(0.35, 0.0, thick) * 0.6);   // grey foam line at the banks
	if (debug_depth) col = vec3(thick / 10.0);
	ALBEDO = col;
	ALPHA = mix(0.55, 0.95, dk);
}

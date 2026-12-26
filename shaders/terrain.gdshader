shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// PS2-style ground: albedo-only layers (no normal maps), splat edges broken up by noise rather than
// height-blended, triplanar rock on cliffs, darker damp banks, and grime blotches at two scales.
// Splat: R road, G forest litter, B paved stone, A river stones. Grass is the base; rock comes from slope.
global uniform sampler2D ps2_grime;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D forest_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D paved_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D river_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_d : source_color, filter_linear_mipmap, repeat_enable;

uniform float map_half = 512.0;
uniform float map_size = 1024.0;
uniform vec3 grass_tint : source_color = vec3(0.78, 0.84, 0.66);
uniform vec3 dry_tint : source_color = vec3(0.84, 0.76, 0.56);
uniform float wet = 0.0;
uniform vec3 snow_zone = vec3(60.0, 300.0, 120.0);   // x, z, radius of the Frost Pass snowfield

uniform vec4 dyes[8];                               // x, z, radius, strength of ground in a colour of its own (Sects.DYES)
uniform vec3 dye_cols[8];
uniform vec3 burns[4];                               // x, z, radius of burnt ground (Grounds); radius 0: none
uniform vec3 blight = vec3(0.0, 0.0, 0.0);           // x, z, radius of ground gone to ash (the Sunken Shrine's bowl); 0: none

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 suv = (wpos.xz + map_half) / map_size;
	vec4 s = texture(splat, suv);
	vec2 uv = wpos.xz / 3.0;
	float mac = texture(macro, wpos.xz / 260.0).r;
	float brk = texture(ps2_grime, wpos.xz * 0.11).r;          // breaks up splat edges
	s = clamp((s - 0.5 + (brk - 0.5) * 0.7) * 2.2 + 0.5, 0.0, 1.0) * step(0.02, s);
	vec3 alb = texture(grass_d, uv).rgb * mix(grass_tint, dry_tint, smoothstep(0.35, 0.8, mac));
	alb = mix(alb, texture(forest_d, uv * 0.9).rgb * 0.85, s.g);
	alb = mix(alb, texture(road_d, uv * 0.8).rgb * vec3(0.92, 0.88, 0.8), s.r);
	alb = mix(alb, texture(paved_d, uv * 0.6).rgb * 1.25, s.b);
	alb = mix(alb, texture(river_d, uv).rgb * 0.75, s.a);
	float slope = 1.0 - wnrm.y;
	float rockw = smoothstep(0.24, 0.36, slope + (brk - 0.5) * 0.15);
	if (rockw > 0.001) {
		vec3 bw = pow(abs(wnrm), vec3(4.0)); bw /= (bw.x + bw.y + bw.z);
		float sc = 1.0 / 7.0;
		vec3 ra = texture(rock_d, wpos.zy * sc).rgb * bw.x + texture(rock_d, wpos.xz * sc).rgb * bw.y + texture(rock_d, wpos.xy * sc).rgb * bw.z;
		float lr = dot(ra, vec3(0.33));
		ra = mix(vec3(lr), ra, 0.3) * vec3(0.86, 0.88, 0.86);
		float cling = smoothstep(0.5, 0.75, mac + wnrm.y * 0.6) * smoothstep(25.0, 60.0, wpos.y);
		ra = mix(ra, vec3(0.1, 0.13, 0.08), cling * 0.8);
		alb = mix(alb, ra, rockw);
	}
	// grime: big dark patches and finer mottling
	float g1 = texture(ps2_grime, wpos.xz * 0.013).r;
	float g2 = texture(ps2_grime, wpos.xz * 0.09 + 0.3).r;
	alb *= 0.62 + 0.5 * g1 * (0.7 + 0.3 * g2);
	if (blight.z > 0.0) {   // dead ground, darkest at the middle, its edge broken up like the snow's
		float bd = 1.0 - smoothstep(blight.z * 0.62, blight.z, length(wpos.xz - blight.xy) + (brk - 0.5) * 14.0);
		alb = mix(alb, vec3(dot(alb, vec3(0.34))) * mix(vec3(0.72, 0.6, 0.6), vec3(1.0, 0.72, 0.68), g2), bd * 0.93);
	}
	for (int i = 0; i < 8; i++) {   // the bare, trodden ground of the outer sects and the stone forest
		if (dyes[i].z <= 0.0) continue;
		float dd = 1.0 - smoothstep(dyes[i].z * 0.62, dyes[i].z, length(wpos.xz - dyes[i].xy) + (brk - 0.5) * 22.0);
		alb = mix(alb, vec3(dot(alb, vec3(0.38))) * dye_cols[i] * mix(0.8, 1.16, g2), dd * dyes[i].w * smoothstep(0.55, 0.85, wnrm.y));
	}
	for (int i = 0; i < 4; i++) {   // burnt ground: charcoal, with a red cast where it is still warm
		if (burns[i].z <= 0.0) continue;
		float bd = 1.0 - smoothstep(burns[i].z * 0.55, burns[i].z, length(wpos.xz - burns[i].xy) + (brk - 0.5) * 9.0);
		alb = mix(alb, vec3(dot(alb, vec3(0.34))) * mix(vec3(0.42, 0.36, 0.34), vec3(0.95, 0.74, 0.62), g2), bd * 0.95);
	}
	// snow: the Frost Pass snowfield, and caps on the highest peaks; thinner on steep rock
	float sd = length(wpos.xz - snow_zone.xy);
	float snow = 1.0 - smoothstep(snow_zone.z * 0.55, snow_zone.z, sd + (brk - 0.5) * 30.0);
	snow = max(snow, smoothstep(150.0, 185.0, wpos.y + (brk - 0.5) * 20.0));
	snow *= 1.0 - smoothstep(0.35, 0.7, slope) * 0.7;
	alb = mix(alb, vec3(0.82, 0.86, 0.92) * (0.85 + 0.25 * g2), clamp(snow, 0.0, 1.0));
	float damp = clamp(smoothstep(1.6, 0.1, wpos.y) + wet, 0.0, 1.0);
	alb *= mix(1.0, 0.5, damp);
	ALBEDO = alb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

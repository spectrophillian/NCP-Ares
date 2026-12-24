// Hanfu fabric, PS2-style (see tools/makehuman/hanfu.py, tools/gen_fabric.py). A low-res tone-on-tone damask
// and fret trim, no normal maps or sheen; worn and dirty: grime blotches, dust and mud rising from the hem,
// darker insides. Two-sided; optional gauze translucency.
global uniform sampler2D ps2_grime;
global uniform sampler2D ps2_terrain_h;
uniform vec3 color : source_color = vec3(0.4, 0.5, 0.45);
uniform vec3 motif_color : source_color = vec3(0.5, 0.6, 0.55);   // damask / border thread colour
uniform bool tunic = false;
uniform vec3 lapel : source_color;
uniform float motif = 0.0;          // 0 plain, 1 damask over the whole surface
uniform float motif_scale = 2.8;    // repeats per metre
uniform float border = 0.0;         // 1 for trims: fret band along u
uniform float sheen = 0.5;          // kept for the material setup; unused in the PS2 look
uniform float roughness = 0.62;
uniform float alpha = 1.0;          // <1 for gauze
uniform float weave_scale = 60.0;
uniform float fold_ao = 0.35;       // darken inner (back-facing) sides
uniform float dirt = 1.0;
uniform float wet = 0.0;
uniform float baked_ao = 1.0;       // strength of the AO baked into COLOR by tools/makehuman/build_chars.py
uniform sampler2D damask : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D border_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 vnrm;   // the skinned vertex normal in view space: which side we see is decided by it, not by the
                     // triangle winding (FRONT_FACING flips on meshes skinned to some of the retargeted bones)

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vnrm = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 c = color;
	if (tunic) {
		// Angle from centre front and distance down to the belt (Blender flips V).
		float a = UV.x;
		float t = 1.0 - UV.y;
		float crossing = 1.14 - 2.40*t;
		float edge = min(abs(a-crossing), max(abs(a+crossing), 2.40*t-0.93));
		float width = mix(0.27,0.19,smoothstep(0.08,0.45,t));
		float aa = max(fwidth(edge)*0.55,0.002);
		float band = 1.0-smoothstep(width-aa,width+aa,edge);
		float collar = smoothstep(0.82,0.95,abs(a)) * (1.0-smoothstep(0.10,0.115,t-0.13*max(1.35-abs(a),0.0)));
		c = mix(c,lapel,max(band,collar));
		// A mountain enclosed by a broken circular brushstroke.
		vec2 p = vec2((a-0.81)*4.6,(t-0.415)*11.0);
		float ring = max(abs(length(p)-0.84)-0.095,p.y-0.41);
		float peaks = max(abs(p.y-1.42*abs(p.x)+0.53)-0.16,p.y-0.51);
		float mark = min(ring,peaks);
		float feather = clamp(fwidth(mark)*0.55,0.01,0.42);
		c = mix(c,lapel,1.0-smoothstep(-feather,feather,mark));
	}
	float pat = 0.0;
	if (motif > 0.0) {
		vec3 d = texture(damask, UV * motif_scale).rgb;
		pat = d.r * motif + d.g * motif * 0.5;
		c = mix(c, motif_color, pat * 0.7);
	}
	if (border > 0.0) {
		vec3 b = texture(border_tex, vec2(UV.x, UV.y)).rgb;
		float m = max(b.r, b.g) * border;
		c = mix(c, motif_color, m);
	}
	// wear: blotches across the cloth, dust and mud climbing up from the ground
	float blot = texture(ps2_grime, UV * 1.7 + 0.21).r;
	c *= mix(1.0, 0.72 + 0.4 * blot, dirt * 0.7);
	float ground = texture(ps2_terrain_h, (wpos.xz + 512.0) / 1024.0).r;
	float low = 1.0 - smoothstep(0.05, 0.55, wpos.y - ground);
	c = mix(c, c * vec3(0.55, 0.5, 0.42) + vec3(0.04, 0.035, 0.025), low * dirt * (0.6 + 0.4 * blot));
	vec3 n = normalize(vnrm);
	bool inside = dot(n, VIEW) < 0.0;
	if (inside) c *= 1.0 - fold_ao;
	// Block out folds before the engine applies the scene's vertex lighting.
	float key = dot(inside ? -n : n, vec3(0.47, 0.53, 0.70));
	float band = smoothstep(0.19, 0.24, key);
	c *= mix(vec3(0.51, 0.52, 0.60), vec3(1.08), band);
	c *= mix(1.0, 0.58 + 0.42 * smoothstep(0.12, 0.36, COLOR.r), baked_ao);
	c *= mix(0.22, 1.0, smoothstep(0.06, 0.16, abs(dot(n, VIEW))));
	ALBEDO = c * (1.0 - wet * 0.35);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#ifdef GAUZE
	ALPHA = alpha * (0.75 + 0.5 * pat);
#endif
	NORMAL = inside ? -n : n;
}

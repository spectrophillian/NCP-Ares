shader_type spatial;
render_mode cull_back, specular_disabled;

uniform vec3 complexion : source_color = vec3(0.95, 0.775, 0.68);
uniform vec3 ink : source_color = vec3(0.075, 0.055, 0.088);
uniform vec3 iris : source_color = vec3(0.38, 0.20, 0.12);
uniform bool female = false;
uniform float flash = 0.0;

// Signed distance in portrait millimetres. Filter fine strokes at game distance.
float stroke(float dist, float aa) {
	return 1.0 - smoothstep(-aa, aa, dist);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(320.0, -320.0);
	float aa = clamp(fwidth(p.y)*0.55,0.22,5.0);
	float x = abs(p.x);
	float y = p.y;
	float f = female ? 1.0 : 0.0;
	float light = dot(NORMAL, vec3(0.47, 0.53, 0.70));
	float shade = smoothstep(0.22, 0.26, light) * smoothstep(0.12,0.36,COLOR.r);
	vec3 skin = complexion * mix(vec3(0.69,0.52,0.55),vec3(1.0),shade);
	// Rising outer corners, tapered lash and a narrow shadow under the brow.
	float t = (x-32.0)/21.0;
	float arch = 1.0-t*t;
	float axis = 31.0+3.8*t;
	float upper = axis+(4.25+3.5*f)*arch;
	float lower = axis-(5.2+3.2*f)*arch;
	float aperture = max(y-upper,lower-y);
	vec3 c = skin;
	float d = length(vec2(x-30.5, y-32.0));
	vec3 pigment = mix(iris,ink,smoothstep(29.0,35.0,y));
	pigment = mix(pigment,ink,stroke(d-3.9,aa));
	pigment = mix(pigment,ink,smoothstep(6.7+f,7.8+f,d));
	vec3 eye = mix(vec3(0.94),pigment,stroke(d-8.3-f,aa));
	eye = mix(eye,vec3(1.0),stroke(length(vec2(x-30.5+sign(p.x)*3.3,y-34.4))-1.55,aa));
	c = mix(c,eye,stroke(aperture,aa));
	float lash = max(abs(y-upper)-1.5-0.65*t-0.45*f,abs(t-0.04)*21.0-21.7);
	float lid = max(abs(y-lower)-0.58,abs(t)*21.0-20.8);
	float brow = 46.0+(8.5-3.5*f)*t-4.5*t*t+5.0*f;
	float brow_width = (3.4-f)*(1.0-0.55*t-0.4*t*t);
	float line = max(abs(y-brow)-brow_width,abs(t)*21.0-22.0);
	c = mix(c,ink,stroke(min(min(lash,lid),line),aa));
	// Short nose shadow, mouth and lower lip.
	float nose = max(abs(y+6.0-0.45*x)-0.72,abs(x-3.6)-2.5);
	float lip = max(abs(y+28.0+0.07*x-(0.003+0.004*f)*x*x)-1.05+0.025*x,x-19.0+f*2.0);
	c = mix(c,ink,stroke(min(nose,lip),aa)*0.9);
	c *= 1.0-0.23*stroke(max(abs(y+34.0)-1.4,x-7.0),aa);
	ALBEDO = c * smoothstep(0.0,0.15,dot(NORMAL,VIEW));
	EMISSION = c * 0.12 + vec3(1.0,0.9,0.85)*flash*1.6;
}

// Gritty PS2-era presentation, drawn under the HUD:
//  - the 3D image resampled onto a ~448-line pixel grid
//  - a muted, contrasty grade: crushed blacks, green-grey shadows, dull warm highlights
//  - animated film grain, a soft vignette and composite-style colour bleed
//  - 15-bit colour (32 levels per channel) with a 4x4 ordered dither, faint alternate-line darkening
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float lines = 448.0;
uniform float levels = 32.0;
uniform float dither = 0.8;
uniform float bleed = 0.4;
uniform float scan = 0.05;
uniform float saturation = 0.76;
uniform float contrast = 1.14;
uniform float black = 0.022;          // crushed shadows
uniform vec3 shadow_tint : source_color = vec3(0.86, 0.95, 0.88);
uniform vec3 high_tint : source_color = vec3(1.06, 1.0, 0.88);
uniform float grain = 0.075;
uniform float vignette = 0.45;
uniform float hurt = 0.0;             // red-grey wash when badly hurt (set by the game)

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 res = vec2(floor(lines * aspect + 0.5), lines);
	vec2 cell = floor(SCREEN_UV * res);
	vec2 uv = (cell + 0.5) / res;
	vec3 c = texture(screen, uv).rgb;
	// composite-style chroma bleed: neighbours' colour, this pixel's brightness
	vec3 side = (texture(screen, uv - vec2(1.0 / res.x, 0.0)).rgb + texture(screen, uv + vec2(1.0 / res.x, 0.0)).rgb) * 0.5;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 blur = mix(c, side, 0.5);
	c = mix(c, blur - vec3(dot(blur, vec3(0.299, 0.587, 0.114))) + l, bleed);
	// grade
	l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c = max(c - black, 0.0) / (1.0 - black);
	c *= mix(shadow_tint, high_tint, smoothstep(0.15, 0.75, l));
	c = mix(c, vec3(l * 1.1, l * 0.55, l * 0.5), hurt * 0.45);
	// vignette
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - vignette * dot(q * vec2(aspect * 0.75, 1.0), q * vec2(aspect * 0.75, 1.0));
	// grain, per low-res pixel, changing every frame
	float g = hash(cell + fract(TIME * 7.13) * 91.7) - 0.5;
	c += g * grain * (1.2 - l);
	// 15-bit colour with ordered dither
	int bi = int(mod(cell.x, 4.0)) + int(mod(cell.y, 4.0)) * 4;
	float d = (BAYER[bi] / 16.0 - 0.5) * dither;
	c = floor(clamp(c, 0.0, 1.0) * (levels - 1.0) + 0.5 + d) / (levels - 1.0);
	c *= 1.0 - scan * mod(cell.y, 2.0);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

shader_type canvas_item;

uniform vec4 fog_color : source_color = vec4(0.74, 0.79, 0.86, 1.0);
uniform float density = 0.55;
uniform vec2 cam_offset = vec2(0.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) { v += a * noise(p); p *= 2.0; a *= 0.5; }
	return v;
}

void fragment() {
	// quantise to the 240x160 game grid so the fog stays chunky like the art
	vec2 px = floor(SCREEN_UV * vec2(240.0, 160.0));
	vec2 world = (px + cam_offset) / 80.0;
	float n = fbm(world + vec2(TIME * 0.04, TIME * 0.012)) * 0.6
			+ fbm(world * 1.7 - vec2(TIME * 0.07, 0.0)) * 0.4;
	float a = smoothstep(0.38, 0.82, n) * density;
	COLOR = vec4(fog_color.rgb, a);
}

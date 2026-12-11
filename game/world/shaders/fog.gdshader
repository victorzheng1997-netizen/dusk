shader_type canvas_item;
// Drifting fog at full screen resolution (smooth, not on the pixel grid),
// anchored to the world so it slides with the camera.

uniform vec4 fog_color : source_color = vec4(0.70, 0.75, 0.84, 1.0);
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
	for (int k = 0; k < 5; k++) { v += a * noise(p); p *= 2.0; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 world = (SCREEN_UV * vec2(320.0, 180.0) + cam_offset) / 96.0;
	float n = fbm(world + vec2(TIME * 0.035, TIME * 0.01)) * 0.6
			+ fbm(world * 1.7 - vec2(TIME * 0.06, 0.0)) * 0.4;
	float a = smoothstep(0.40, 0.85, n) * density;
	// Keep the quay (where people walk) mostly clear; fog pools over the
	// water and drifts on the hill, as in the target.
	float wy = SCREEN_UV.y * 180.0 + cam_offset.y;
	float over_water = smoothstep(150.0, 230.0, wy);
	float on_hill = 1.0 - smoothstep(40.0, 100.0, wy);
	a *= mix(0.22, 1.0, max(over_water, on_hill * 0.7));
	COLOR = vec4(fog_color.rgb, a);
}

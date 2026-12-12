// A trodden line connects the two landings. Both textures stay anchored
// in the world so the worn edges stay still while the camera tracks Rook.
shader_type spatial;
uniform sampler2D turf : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform float density = 64.0; // texels per metre
uniform vec4 route; // west x,z and east x,z
varying vec2 metres;

void vertex() {
	metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 grass = texture(turf, metres * density / vec2(textureSize(turf, 0))).rgb;
	vec3 rock = texture(soil, metres * density / vec2(textureSize(soil, 0))).rgb;
	float t = clamp((metres.x - route.x) / (route.z - route.x), 0.0, 1.0);
	float path = mix(route.y, route.w, t) + sin(t * TAU) * 0.31;
	float width = 0.66 + cos(t * TAU) * 0.14 + 0.11 * sin(3.0 * metres.x);
	float rim = abs(path - metres.y) + clamp((grass.g - 0.1) * 2.5, -0.2, 0.28);
	float worn = 1.0 - smoothstep(width - 0.38, width + 0.34, rim);
	ALBEDO = mix(grass * vec3(0.58, 0.76, 0.66), rock * vec3(1.01, 0.66, 0.39), worn * 0.74);
	ROUGHNESS = 0.95;
}

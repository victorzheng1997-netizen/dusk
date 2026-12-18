// A trodden line connects the two landings. Both textures stay anchored
// in the world so the worn edges stay still while the camera tracks Rook.
shader_type spatial;
uniform sampler2D turf : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D bank_side : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D bank_normal : hint_normal, filter_nearest_mipmap_anisotropic, repeat_enable;
varying vec2 side_uv;
varying float is_side;
uniform float density = 64.0; // texels per metre
uniform vec4 route; // west x,z and east x,z
varying vec2 metres;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	metres = world.xz;
	is_side = 1.0 - abs(NORMAL.y);
	float along = abs(NORMAL.x) > 0.5 ? -world.z * NORMAL.x : world.x * NORMAL.z;
	side_uv = vec2(along * density / float(textureSize(bank_side, 0).x), -world.y / 0.21);
}

void fragment() {
	if (is_side > 0.5) {
		ALBEDO = texture(bank_side, side_uv).rgb;
		NORMAL_MAP = texture(bank_normal, side_uv).rgb;
	} else {
		vec3 grass = texture(turf, metres * density / vec2(textureSize(turf, 0))).rgb;
		vec3 rock = texture(soil, metres * density / vec2(textureSize(soil, 0))).rgb;
		float t = clamp((metres.x - route.x) / (route.z - route.x), 0.0, 1.0);
		float path = mix(route.y, route.w, t) + sin(t * TAU) * 0.31;
		float width = 0.66 + cos(t * TAU) * 0.14 + 0.11 * sin(3.0 * metres.x);
		float rim = abs(path - metres.y) + clamp((grass.g - 0.1) * 2.5, -0.2, 0.28);
		float worn = 1.0 - smoothstep(width - 0.38, width + 0.34, rim);
		ALBEDO = mix(grass * vec3(0.58, 0.76, 0.66), rock * vec3(1.01, 0.66, 0.39), worn * 0.74);
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	}
	ROUGHNESS = 0.95;
}

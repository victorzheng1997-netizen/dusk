shader_type spatial;
// Night harbour water. Two scrolling wave normal maps, sampled on the world
// texel grid (32 per metre) so highlights and reflections break into pixel
// glints. Low roughness lets lamps and windows reflect via SSR and specular.

uniform vec4 albedo : source_color = vec4(0.067, 0.086, 0.13, 1.0);
uniform float roughness = 0.08;
uniform float wave_speed = 0.35;
uniform float texel_density = 32.0;
uniform float wave_scale = 0.12;
uniform float normal_strength = 0.6;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap, repeat_enable;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = floor(world_xz * texel_density) / texel_density;
	vec2 uv_a = p * wave_scale + vec2(TIME * wave_speed * 0.07, TIME * wave_speed * 0.03);
	vec2 uv_b = p * wave_scale * 1.7 - vec2(TIME * wave_speed * 0.04, TIME * wave_speed * 0.06);
	vec3 n = normalize(texture(normal_a, uv_a).rgb + texture(normal_b, uv_b).rgb - 1.0);
	ALBEDO = albedo.rgb;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength;
}

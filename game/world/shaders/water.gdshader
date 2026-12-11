shader_type spatial;
// Night harbour water. Two scrolling wave normal maps, sampled on the world
// texel grid (32 per metre) so the surface breaks into pixel ripples.
//
// Lamp reflections are drawn here, not left to specular and SSR: those put
// floating patches far from their lamps and cut off at the frame edge. Each
// reflecting lamp gets a glitter column straight below it on the water, from
// the quay wall toward the viewer, brightest where its mirror image sits.

uniform vec4 albedo : source_color = vec4(0.075, 0.098, 0.145, 1.0);
uniform float roughness = 0.2;
uniform float wave_speed = 0.35;
uniform float texel_density = 32.0;
uniform float wave_scale = 0.12;
uniform float normal_strength = 0.6;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap, repeat_enable;

uniform int reflect_count = 0;
uniform vec4 reflect_pos[8];    // xyz world position, w energy
uniform vec4 reflect_color[8];
uniform float water_y = -1.6;
uniform float edge_z = 2.6;
uniform float view_pitch_deg = 32.0;
uniform float glint_strength = 1.4;
uniform float column_glow = 0.018;

// The moon's glade: a silver path of glints from the far water toward the
// viewer. The moon is at infinity, so the path keeps a fixed x offset from
// the camera. moon_sheen lifts every wave crest a little, so open water reads
// as moving water, not a black hole.
uniform float moon_offset_x = -5.0;
uniform vec4 moon_color : source_color = vec4(0.79, 0.84, 0.92, 1.0);
uniform float moon_strength = 0.0;
uniform float moon_glade_width = 2.6;
uniform float moon_sheen = 0.0;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec3 waves(vec2 p) {
	vec2 uv_a = p * wave_scale + vec2(TIME * wave_speed * 0.07, TIME * wave_speed * 0.03);
	vec2 uv_b = p * wave_scale * 1.7 - vec2(TIME * wave_speed * 0.04, TIME * wave_speed * 0.06);
	return normalize(texture(normal_a, uv_a).rgb + texture(normal_b, uv_b).rgb - 1.0);
}

void fragment() {
	float texel = 1.0 / texel_density;
	vec2 p = floor(world_xz * texel_density) * texel;
	vec3 n = waves(p);
	// Glints come in short horizontal dashes, 3 texels wide.
	vec2 dash = vec2(floor(world_xz.x * texel_density / 3.0) * 3.0 * texel, p.y);
	vec3 nd = waves(dash);
	float slope = nd.x * 0.6 + nd.y * 0.8;

	float tanp = tan(radians(view_pitch_deg));
	vec3 em = vec3(0.0);
	for (int i = 0; i < reflect_count; i++) {
		vec4 l = reflect_pos[i];
		float along = p.y - edge_z;
		if (along < 0.0) continue;
		float mirror_z = l.z + (l.y - water_y) / tanp;
		float dz = p.y - mirror_z;
		float half_w = 0.3 + 0.05 * along;
		float across = 1.0 - smoothstep(half_w * 0.35, half_w, abs(p.x - l.x));
		float lobe = exp(-dz * dz / 18.0);
		float k = across * lobe * smoothstep(0.0, 0.5, along) * l.w;
		float glint = step(0.62 - 0.3 * across * lobe, slope);
		// The soft glow shimmers with the waves so it never reads as a beam.
		float shimmer = clamp(0.5 + n.x * 1.5, 0.0, 1.0);
		em += reflect_color[i].rgb * k * (column_glow * shimmer + glint * glint_strength);
	}

	if (moon_strength > 0.0) {
		float along = p.y - edge_z;
		float gx = CAMERA_POSITION_WORLD.x + moon_offset_x;
		// Wider and sparser toward the viewer, as glades are.
		float w = moon_glade_width * (0.6 + 0.04 * max(along, 0.0));
		float across = 1.0 - smoothstep(w * 0.25, w, abs(p.x - gx));
		float near_edge = smoothstep(0.0, 1.0, along);
		float glint = step(0.40 - 0.24 * across, slope) * across;
		float shimmer = clamp(0.5 + n.x * 1.5, 0.0, 1.0);
		em += moon_color.rgb * near_edge * moon_strength * (glint * 0.9 + across * shimmer * 0.09);
		// Crests catch a little moonlight everywhere.
		em += moon_color.rgb * near_edge * moon_sheen * step(0.7, slope);
	}

	ALBEDO = albedo.rgb;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.2;
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength;
	EMISSION = em;
}

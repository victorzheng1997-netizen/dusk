// Title-only high-tide harbour water. Preserves the shared water shader's
// 64 px/m texel grid and uniform interface while adding title-specific
// atmospheric horizon depth, crisp source-anchored glints (moon, lighthouse
// beacon, Wick's tail flame, quay lamp) and a calmer right-hand surface so the
// title menu stays effortlessly readable.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(0.105, 0.159, 0.235, 1.0);
instance uniform bool fine_swell = false;
uniform float roughness = 0.2;
uniform float wave_speed = 0.24;
uniform float texel_density = 64.0;
uniform float wave_scale = 0.12;
uniform float normal_strength = 0.6;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap, repeat_enable;

uniform int reflect_count = 0;
uniform vec4 reflect_pos[8];
uniform vec4 reflect_color[8];
uniform float water_y = -1.6;
uniform float edge_z = 2.6;
uniform float view_pitch_deg = 32.0;
uniform float glint_strength = 0.52;
uniform float column_glow = 0.032;

uniform float moon_offset_x = -5.0;
uniform vec4 moon_color : source_color = vec4(0.79, 0.84, 0.92, 1.0);
uniform float moon_strength = 0.0;
uniform float moon_glade_width = 2.6;
uniform float moon_sheen = 0.0;

uniform vec3 title_flame;
uniform float flame_energy = 1.0;
// Title-specific controls: calm right-side menu water & preset scaling.
uniform float menu_calm = 1.0;
uniform float horizon_mist = 1.0;
uniform float detail_level = 1.0;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec3 waves(vec2 p, vec2 scale, vec2 base_dx, vec2 base_dy, vec2 shift_a, vec2 shift_b) {
	vec2 dx = base_dx * scale;
	vec2 dy = base_dy * scale;
	vec2 ps = p * scale * wave_scale;
	vec2 uv_a = ps + shift_a;
	vec2 uv_b = ps * 1.7 - shift_b;
	return normalize(textureGrad(normal_a, uv_a, dx, dy).rgb
			+ textureGrad(normal_b, uv_b, dx * 1.7, dy * 1.7).rgb - 1.0);
}

void fragment() {
	float texel = 1.0 / texel_density;
	vec2 p = floor(world_xz * texel_density) * texel;
	vec2 base_dx = dFdx(world_xz) * wave_scale;
	vec2 base_dy = dFdy(world_xz) * wave_scale;
	float wt = TIME * wave_speed;
	vec2 shift_a = vec2(wt * 0.07, wt * 0.03);
	vec2 shift_b = vec2(wt * 0.04, wt * 0.06);
	vec3 n = waves(p, vec2(1.0), base_dx, base_dy, shift_a, shift_b);
	// The pier view looks east. Keep 6-texel horizontal glint dashes across the waves.
	vec2 dash = vec2(p.x, floor(world_xz.y * texel_density / 6.0) * 6.0 * texel);
	vec3 nd = waves(dash, vec2(1.0), base_dx, base_dy, shift_a, shift_b);
	float slope = nd.x * 0.6 + nd.y * 0.8;
	vec3 swell = waves(p, vec2(0.37, 1.05), base_dx, base_dy, shift_a, shift_b);
	float crest = swell.y + 0.35 * n.x;
	float along = p.y - edge_z;
	float froth = 1.0 - smoothstep(0.03, 0.46, abs(along - 0.04 + swell.x * 0.65));

	vec2 eye = CAMERA_POSITION_WORLD.xz;
	vec2 ray = p - eye;
	vec2 right = INV_VIEW_MATRIX[0].xz;
	vec2 forward = vec2(right.y, -right.x);
	float depth = dot(ray, forward);
	float screen_x = dot(ray, right) / max(depth, 1.5);

	// Gently calm specular sparkle behind the right-side title menu so type pops cleanly.
	float right_calm = 1.0 - menu_calm * 0.58 * smoothstep(0.08, 0.30, screen_x);
	float near_depth = smoothstep(2.0, 12.0, depth);
	float far_depth = smoothstep(14.0, 46.0, depth);

	// Secondary subtle sparkle harmonic for living moonlit water crests.
	vec3 ripple = waves(dash, vec2(1.65, 1.35), base_dx, base_dy, shift_a, shift_b);
	float twinkle = smoothstep(0.24, 0.42, ripple.x * 0.55 + ripple.y * 0.75 + 0.12 * crest) * detail_level;

	// Layered sea colour: deeper ink beside the pier, cool slate swells in mid-water.
	vec3 em = vec3(0.015, 0.033, 0.068) * (0.14 + 1.15 * smoothstep(-0.12, 0.21, crest)) * mix(1.0, 0.76, 1.0 - right_calm);
	em += moon_color.rgb * (0.052 * smoothstep(0.14, 0.28, crest)
			+ 0.08 * froth * smoothstep(-0.06, 0.09, slope)) * right_calm;

	float shimmer = clamp(0.5 + n.x * 1.5, 0.0, 1.0);
	// Quay lamp reflections anchored straight along sightlines from each visible lamp.
	if (along >= 0.0 && reflect_count > 0) {
		float edge_fade = smoothstep(0.0, 0.5, along);
		for (int i = 0; i < reflect_count; i++) {
			vec4 l = reflect_pos[i];
			vec2 axis = normalize(l.xz - eye);
			float offset = dot(ray, vec2(axis.y, -axis.x));
			float across = 1.0 - smoothstep(0.2, 0.95, abs(offset + swell.x));
			if (across <= 0.0) continue;
			float lobe = smoothstep(0.0, 1.5, length(l.xz - eye) - depth);
			float k = across * lobe * edge_fade * l.w;
			float glint = smoothstep(0.20, 0.36, slope + 0.14 * crest + 0.18 * across * lobe) * across;
			em += reflect_color[i].rgb * k * (column_glow * shimmer + glint * glint_strength * 1.12);
		}
	}

	// Moon glade directly below the moon card, with crisp silver crest sparkles.
	if (moon_strength > 0.0 && along > 0.0) {
		float offset = dot(ray, right) - depth * moon_offset_x;
		float across = 1.0 - smoothstep(0.38, 1.35 + depth * 0.055, abs(offset + swell.x));
		float near_edge = smoothstep(0.0, 1.0, along);
		float glint = smoothstep(0.23, 0.41, slope + 0.18 * across) * across;
		float sparkle = twinkle * across * (0.35 + 0.65 * near_depth);
		em += moon_color.rgb * near_edge * moon_strength * right_calm
				* (glint * 0.68 + sparkle * 0.32 + across * shimmer * 0.13);
		em += moon_color.rgb * near_edge * moon_sheen * right_calm * smoothstep(0.26, 0.42, slope);
	}

	// Distant lighthouse beacon column, synced with title_beacon.gdshader (TIME * 0.9).
	float beacon = 0.28 + 0.72 * pow(max(cos(TIME * 0.9), 0.0), 5.0);
	float path = dot(ray, right) - depth * 0.015;
	float lamp = 1.0 - smoothstep(0.06, 0.34 + depth * 0.032, abs(path + swell.x * 0.9));
	float beacon_glint = 0.06 + smoothstep(0.10, 0.26, slope + 0.12 * twinkle) * 0.96;
	em += vec3(1.0, 0.58, 0.23) * lamp * beacon * smoothstep(7.5, 26.0, depth) * beacon_glint * 1.15;

	// Layered cool horizon mist veil along the far waterline, strongest behind the lighthouse rocks
	// and softened on the far right so menu text keeps crisp dark contrast.
	float horizon_band = smoothstep(11.0, 48.0, depth) * (0.72 + 0.28 * smoothstep(-0.25, 0.08, -screen_x));
	float mist_drift = 0.85 + 0.15 * sin(p.y * 0.45 + TIME * 0.22);
	em += vec3(0.038, 0.056, 0.088) * horizon_band * mist_drift * horizon_mist * mix(1.0, 0.62, 1.0 - right_calm);

	// Warm living reflection of Wick's tail flame right beneath the pier edge.
	vec2 source = title_flame.xz - eye;
	float t = (CAMERA_POSITION_WORLD.y - water_y) /
			max(0.01, CAMERA_POSITION_WORLD.y + title_flame.y - 2.0 * water_y);
	vec2 mirror = ray - t * source;
	float dx = dot(mirror, right) + 0.52 * swell.x;
	float dz = dot(mirror, forward);
	float band = exp(-dx * dx * 13.5 - dz * dz * 0.56);
	float flame_glint = smoothstep(0.06, 0.23, slope + crest * 0.25 + 0.10 * twinkle);
	em += vec3(1.0, 0.45, 0.13) * band * flame_energy * (0.42 + flame_glint * 3.35);

	if (fine_swell) {
		float swell_light = smoothstep(-0.12, 0.32, crest + 0.18 * ripple.y);
		em += vec3(0.018, 0.067, 0.096) * swell_light * right_calm * (1.0 - far_depth);
		float scatter = exp(-dx * dx * 3.9 - dz * dz * 0.28);
		em += vec3(1.0, 0.42, 0.095) * scatter * flame_energy * (0.12 + 0.44 * flame_glint);
	}
	ALBEDO = albedo.rgb * mix(1.0, 0.84, 1.0 - right_calm * (1.0 - far_depth * 0.4));
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.05;
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength;
	EMISSION = em;
}

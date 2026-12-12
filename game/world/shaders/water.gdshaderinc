// Night harbour water. Two scrolling wave normal maps, sampled on the world
// texel grid (64 per metre) so the surface breaks into pixel ripples.
//
// Lamp reflections are drawn here, not left to specular and SSR: those put
// floating patches far from their lamps and cut off at the frame edge. Each
// reflecting lamp gets a glitter column straight below it on the water, from
// the quay wall toward the viewer, brightest where its mirror image sits.

uniform vec4 albedo : source_color = vec4(0.105, 0.159, 0.235, 1.0);
uniform float roughness = 0.2;
uniform float wave_speed = 0.24;
uniform float texel_density = 64.0;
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
uniform float glint_strength = 0.52;
uniform float column_glow = 0.032;

// The moon's glade: a silver path of glints from the far water toward the
// viewer. The moon is at infinity, so the path keeps a fixed x offset from
// the camera. moon_sheen lifts every wave crest a little, so open water reads
// as moving water, not a black hole.
uniform float moon_offset_x = -5.0;
uniform vec4 moon_color : source_color = vec4(0.79, 0.84, 0.92, 1.0);
uniform float moon_strength = 0.0;
uniform float moon_glade_width = 2.6;
uniform float moon_sheen = 0.0;

#ifdef TITLE_VIEW
// The title camera looks across the quay. Project the glints along its
// sightlines, including the reflection of the flame just above the deck.
uniform vec3 title_flame;
uniform float flame_energy = 1.0;
#endif
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec3 waves(vec2 p, vec2 scale) {
	// Pick the mip from the continuous surface. The snapped coordinates
	// jump by a whole dash between pixels and give unstable derivatives.
	vec2 dx = dFdx(world_xz) * scale * wave_scale;
	vec2 dy = dFdy(world_xz) * scale * wave_scale;
	p *= scale;
	vec2 uv_a = p * wave_scale + vec2(TIME * wave_speed * 0.07, TIME * wave_speed * 0.03);
	vec2 uv_b = p * wave_scale * 1.7 - vec2(TIME * wave_speed * 0.04, TIME * wave_speed * 0.06);
	return normalize(textureGrad(normal_a, uv_a, dx, dy).rgb
			+ textureGrad(normal_b, uv_b, dx * 1.7, dy * 1.7).rgb - 1.0);
}

void fragment() {
	float texel = 1.0 / texel_density;
	vec2 p = floor(world_xz * texel_density) * texel;
	vec3 n = waves(p, vec2(1.0));
	// Glints come in short horizontal dashes, 6 texels wide.
#ifndef TITLE_VIEW
	vec2 dash = vec2(floor(world_xz.x * texel_density / 6.0) * 6.0 * texel, p.y);
#else
	// The pier view looks east. Keep the dashes across the waves there too.
	vec2 dash = vec2(p.x, floor(world_xz.y * texel_density / 6.0) * 6.0 * texel);
#endif
	vec3 nd = waves(dash, vec2(1.0));
	float slope = nd.x * 0.6 + nd.y * 0.8;
	// Long cross-waves break a second time on the stone lip.
	vec3 swell = waves(p, vec2(0.37, 1.05));
	float crest = swell.y + 0.35 * n.x;
	float froth = 1.0 - smoothstep(0.03, 0.46, abs(p.y - edge_z - 0.04 + swell.x * 0.65));

#ifdef TITLE_VIEW
	vec2 eye = CAMERA_POSITION_WORLD.xz;
	vec2 ray = p - eye;
	vec2 right = INV_VIEW_MATRIX[0].xz;
	vec2 forward = vec2(right.y, -right.x);
	float depth = dot(ray, forward);
#endif
	float tanp = tan(radians(view_pitch_deg));
	vec3 em = vec3(0.016, 0.034, 0.068) * (0.16 + 1.2 * smoothstep(-0.12, 0.21, crest));
	em += moon_color.rgb * (0.055 * smoothstep(0.14, 0.28, crest)
			+ 0.08 * froth * smoothstep(-0.06, 0.09, slope));
	for (int i = 0; i < reflect_count; i++) {
		vec4 l = reflect_pos[i];
		float along = p.y - edge_z;
		if (along < 0.0) continue;
#ifndef TITLE_VIEW
		float mirror_z = l.z + (l.y - water_y) / tanp;
		float dz = p.y - mirror_z;
		float half_w = 0.88 + 0.07 * along;
		float across = 1.0 - smoothstep(half_w * 0.35, half_w, abs(p.x - l.x + swell.x * 1.1));
		float lobe = 0.36 + 0.64 * exp(-dz * dz / 24.0);
#else
		vec2 axis = normalize(l.xz - eye);
		float offset = dot(ray, vec2(axis.y, -axis.x));
		float across = 1.0 - smoothstep(0.2, 0.95, abs(offset + swell.x));
		float lobe = smoothstep(0.0, 1.5, length(l.xz - eye) - depth);
#endif
		float k = across * lobe * smoothstep(0.0, 0.5, along) * l.w;
		float glint = smoothstep(0.22, 0.38, slope + 0.14 * crest + 0.18 * across * lobe) * across;
		// The soft glow shimmers with the waves so it never reads as a beam.
		float shimmer = clamp(0.5 + n.x * 1.5, 0.0, 1.0);
		em += reflect_color[i].rgb * k * (column_glow * shimmer + glint * glint_strength);
	}

	if (moon_strength > 0.0) {
		float along = p.y - edge_z;
#ifndef TITLE_VIEW
		float gx = CAMERA_POSITION_WORLD.x + moon_offset_x;
		// Wider and sparser toward the viewer, as glades are.
		float w = moon_glade_width * (0.6 + 0.04 * max(along, 0.0));
		float across = 1.0 - smoothstep(w * 0.25, w, abs(p.x - gx));
#else
		float offset = dot(ray, right) - depth * moon_offset_x;
		float across = 1.0 - smoothstep(0.4, 1.3 + depth * 0.055, abs(offset + swell.x));
#endif
		float near_edge = smoothstep(0.0, 1.0, along);
		float glint = smoothstep(0.25, 0.43, slope + 0.17 * across) * across;
		float shimmer = clamp(0.5 + n.x * 1.5, 0.0, 1.0);
		em += moon_color.rgb * near_edge * moon_strength * (glint * 0.64 + across * shimmer * 0.12);
		// Crests catch a little moonlight everywhere.
		em += moon_color.rgb * near_edge * moon_sheen * smoothstep(0.26, 0.42, slope);
	}

#ifdef TITLE_VIEW
	// The distant beacon sweeps in time with the lighthouse sky card.
	float beacon = 0.3 + 0.7 * pow(max(cos(TIME * 0.9), 0.0), 6.0);
	float path = dot(ray, right) - depth * 0.017;
	float lamp = 1.0 - smoothstep(0.06, 0.31 + depth * 0.03, abs(path + swell.x));
	em += vec3(1.0, 0.55, 0.21) * lamp * beacon * smoothstep(8.0, 27.0, depth)
			* (0.05 + smoothstep(0.12, 0.26, slope) * 0.95);
	em += vec3(0.031, 0.044, 0.073) * smoothstep(10.0, 47.0, depth);
	vec2 source = title_flame.xz - eye;
	float t = (CAMERA_POSITION_WORLD.y - water_y) /
			max(0.01, CAMERA_POSITION_WORLD.y + title_flame.y - 2.0 * water_y);
	vec2 mirror = ray - t * source;
	float dx = dot(mirror, right) + 0.55 * swell.x;
	float dz = dot(mirror, forward);
	float band = exp(-dx * dx * 14.0 - dz * dz * 0.58);
	float glint = smoothstep(0.07, 0.24, slope + crest * 0.24);
	em += vec3(1.0, 0.42, 0.11) * band * flame_energy * (0.38 + glint * 3.1);
#endif
	ALBEDO = albedo.rgb;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.05;
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength;
	EMISSION = em;
}

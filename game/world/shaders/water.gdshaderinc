// Night harbour water. Two scrolling wave normal maps, sampled on the world
// texel grid (64 per metre) so the surface breaks into pixel ripples.
//
// Lamp reflections are drawn here, not left to specular and SSR: those put
// floating patches far from their lamps and cut off at the frame edge. Each
// reflecting lamp gets a glitter column straight below it on the water, from
// the quay wall toward the viewer, brightest where its mirror image sits.

uniform vec4 albedo : source_color = vec4(0.105, 0.159, 0.235, 1.0);
uniform bool day_water = false;
uniform bool day_quay = false;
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
// Hit centre in world XZ, elapsed fraction and element. Zero is idle.
instance uniform vec4 battle_wake = vec4(0.0);
instance uniform bool fine_swell = false;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec3 waves(vec2 p, vec2 scale, vec2 base_dx, vec2 base_dy, vec2 shift_a, vec2 shift_b) {
	// Pick the mip from the continuous surface. The snapped coordinates
	// jump by a whole dash between pixels and give unstable derivatives.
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
	// Glints come in short horizontal dashes, 6 texels wide.
#ifndef TITLE_VIEW
	vec2 dash = vec2(floor(world_xz.x * texel_density / 6.0) * 6.0 * texel, p.y);
#else
	// The pier view looks east. Keep the dashes across the waves there too.
	vec2 dash = vec2(p.x, floor(world_xz.y * texel_density / 6.0) * 6.0 * texel);
#endif
	vec3 nd = waves(dash, vec2(1.0), base_dx, base_dy, shift_a, shift_b);
	float slope = nd.x * 0.6 + nd.y * 0.8;
	// Long cross-waves break a second time on the stone lip.
	vec3 swell = waves(p, vec2(0.37, 1.05), base_dx, base_dy, shift_a, shift_b);
	float crest = swell.y + 0.35 * n.x;
	// Small cross-ripples split lantern streaks along a moving wave front.
	if (fine_swell) {
		vec3 ripple = waves(dash, vec2(1.3, 2.4), base_dx, base_dy, -shift_b, shift_a);
		swell.x += ripple.y * 0.55;
		slope += 0.32 * ripple.x;
		crest += 0.19 * ripple.y;
	}
	float along = p.y - edge_z;
	float froth = 1.0 - smoothstep(0.03, 0.46, abs(along - 0.04 + swell.x * 0.65));

#ifdef TITLE_VIEW
	vec2 eye = CAMERA_POSITION_WORLD.xz;
	vec2 ray = p - eye;
	vec2 right = INV_VIEW_MATRIX[0].xz;
	vec2 forward = vec2(right.y, -right.x);
	float depth = dot(ray, forward);
#endif
	vec3 body = albedo.rgb;
	vec3 em;
	if (day_water) {
		// Break the sunlit base into bands using the existing wave samples.
		float face = crest + 0.45 * slope;
		float band = floor(clamp(face * 6.0 + 2.5, 0.0, 5.0));
		float depth_fade = 1.0;
		float contact = 1.0;
		if (day_quay) {
			// Distances to the quay, pier and moored hull in harbour_layout.
			float pier = max(abs(p.x - 4.0) - 1.0, p.y - 14.0);
			float hull = length((p - vec2(-2.0, 6.0)) * vec2(0.28, 1.0)) - 0.42;
			float shore = min(along, min(pier, hull)) + 0.32 * swell.x;
			contact = smoothstep(-0.06, 0.66, shore);
			depth_fade = 1.18 - 0.64 * smoothstep(0.4, 6.8, along + swell.y);
		}
		body *= (0.60 + 0.19 * band) * depth_fade * (0.44 + 0.56 * contact);
		em = vec3(0.038, 0.086, 0.13) * smoothstep(0.09, 0.36, face) * contact;
		float sun = 1.0 - smoothstep(0.0, 3.2, abs(p.x - CAMERA_POSITION_WORLD.x - moon_offset_x));
		float flash = smoothstep(0.32, 0.46, slope + 0.10 * sun);
		em += moon_color.rgb * flash * (0.16 + sun * 1.65) * contact;
	} else {
		em = vec3(0.016, 0.034, 0.068) * (0.16 + 1.2 * smoothstep(-0.12, 0.21, crest));
		em += moon_color.rgb * (0.055 * smoothstep(0.14, 0.28, crest)
				+ 0.08 * froth * smoothstep(-0.06, 0.09, slope));
		if (fine_swell && along >= 0.0) {
			// A breaking line pushes off the masonry and fragments as it recedes.
			float surge = 0.5 + 0.5 * sin(TIME * 1.7 + p.x * 0.82 + 2.0 * swell.y);
			float lip = 0.20 + surge * 0.46 + swell.x * 0.62;
			float foam = 1.0 - smoothstep(0.03, 0.26, abs(along - lip));
			float lace = smoothstep(-0.13, 0.18, slope + crest * 0.6);
			em += moon_color.rgb * (foam * (0.09 + 0.53 * lace) + froth * 0.21 * lace);
			em += vec3(0.022, 0.088, 0.128) * smoothstep(-0.16, 0.31, crest) * (0.55 + surge);
		}
		// The soft glow shimmers with the waves so it never reads as a beam.
		float shimmer = clamp(0.5 + n.x * 1.5, 0.0, 1.0);
		if (along >= 0.0 && reflect_count > 0) {
			float edge_fade = smoothstep(0.0, 0.5, along);
#ifndef TITLE_VIEW
			float inv_tanp = 1.0 / tan(radians(view_pitch_deg));
			float half_w = 0.88 + 0.07 * along;
			float half_w_inner = half_w * 0.35;
			float px_swell = p.x + swell.x * 1.1;
#endif
			for (int i = 0; i < reflect_count; i++) {
				vec4 l = reflect_pos[i];
#ifndef TITLE_VIEW
				float across = 1.0 - smoothstep(half_w_inner, half_w, abs(px_swell - l.x));
				if (across <= 0.0) continue;
				float mirror_z = l.z + (l.y - water_y) * inv_tanp;
				float dz = p.y - mirror_z;
				float lobe = 0.36 + 0.64 * exp(-dz * dz * (1.0 / 24.0));
#else
				vec2 axis = normalize(l.xz - eye);
				float offset = dot(ray, vec2(axis.y, -axis.x));
				float across = 1.0 - smoothstep(0.2, 0.95, abs(offset + swell.x));
				if (across <= 0.0) continue;
				float lobe = smoothstep(0.0, 1.5, length(l.xz - eye) - depth);
#endif
				float k = across * lobe * edge_fade * l.w;
				if (fine_swell) {
					float halo = exp(-1.25 * abs(swell.x)) * (0.52 + shimmer);
					em += reflect_color[i].rgb * k * (0.085 * halo + 0.18 * smoothstep(0.04, 0.32, slope));
				}
				float glint = smoothstep(0.22, 0.38, slope + 0.14 * crest + 0.18 * across * lobe) * across;
				em += reflect_color[i].rgb * k * (column_glow * shimmer + glint * glint_strength);
			}
		}

		if (moon_strength > 0.0 && along > 0.0) {
#ifndef TITLE_VIEW
			float gx = CAMERA_POSITION_WORLD.x + moon_offset_x;
			// Wider and sparser toward the viewer, as glades are.
			float w = moon_glade_width * (0.6 + 0.04 * along);
			float across = 1.0 - smoothstep(w * 0.25, w, abs(p.x - gx));
#else
			float offset = dot(ray, right) - depth * moon_offset_x;
			float across = 1.0 - smoothstep(0.4, 1.3 + depth * 0.055, abs(offset + swell.x));
#endif
			float near_edge = smoothstep(0.0, 1.0, along);
			float glint = smoothstep(0.25, 0.43, slope + 0.17 * across) * across;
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
	}
	if (fine_swell && battle_wake.w > 0.0) {
		float age = battle_wake.z;
		vec2 offset = p - battle_wake.xy;
		float fade = 1.0 - smoothstep(0.08, 1.0, age);
		float dist = length(offset);
		if (battle_wake.w == 1.0 || battle_wake.w == 5.0) {
			float band = abs(offset.x + 0.62 * swell.x);
			float reflection = (1.0 - smoothstep(0.12, 1.24, band)) * (1.0 - smoothstep(3.0, 10.0, dist));
			vec3 tint = battle_wake.w == 1.0 ? vec3(1.0, 0.32, 0.048) : vec3(0.36, 0.16, 0.7);
			em += tint * reflection * fade * (0.14 + smoothstep(-0.04, 0.28, slope));
		} else {
			float front = 1.0 - smoothstep(0.1, 0.76, abs(dist + 0.32 * crest - age * 10.0));
			em += moon_color.rgb * front * fade * smoothstep(-0.14, 0.2, slope);
		}
	}
	ALBEDO = body;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.05;
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength;
	EMISSION = em;
}

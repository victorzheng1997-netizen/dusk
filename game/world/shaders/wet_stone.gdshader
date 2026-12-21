// One world-space sample grid for the painted stone, normals and reflections.
shader_type spatial;

uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normals : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_depth;
uniform float roughness;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D variation : filter_linear_mipmap, repeat_enable;
uniform vec4 sources[8]; // x, z, energy, spread
uniform int source_count;
uniform float density;
// Hit centre in world XZ, elapsed fraction and element. Zero is idle.
instance uniform vec4 battle_wake = vec4(0.0);
instance uniform bool pools = false;
uniform float strength = 1.0;
varying vec2 surface;
varying float top;

void vertex() {
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The two quay slabs are axis-aligned boxes. Map the sides vertically.
	surface = abs(NORMAL.y) > 0.5 ? pos.xz : vec2(abs(NORMAL.x) > 0.5 ? pos.z : pos.x, -pos.y);
	top = max(NORMAL.y, 0.0);
}

void fragment() {
	vec2 p = surface;
	vec2 grid = p * density;
	// Keep pixel centres flat, blending only where the screen pixel
	// straddles a texel boundary. Fade tiny facets as the ground recedes.
	vec2 footprint = fwidth(grid);
	vec2 edge = floor(grid + 0.5);
	vec2 sample_grid = edge + clamp((grid - edge) / clamp(footprint, 0.001, 1.0), -0.5, 0.5);
	vec2 inv_size = 1.0 / vec2(textureSize(stone, 0));
	vec2 uv = sample_grid * inv_size;
	vec2 dx = dFdx(grid) * inv_size;
	vec2 dy = dFdy(grid) * inv_size;
	ALBEDO = textureGrad(stone, uv, dx, dy).rgb;
	NORMAL_MAP = textureGrad(normals, uv, dx, dy).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = roughness;
	SPECULAR = 0.32;
	if (top > 0.0) {
		float h = textureGrad(relief, uv, dx, dy).r;
		// Pool in the worn stone edges. Sample a second scale of the rock
		// texture to vary wetness across the street, including between tiles.
		float wetness = texture(variation, p * vec2(0.043, 0.083)).r;
		float facet = texture(variation, p * vec2(0.16, 0.65)).r;
		float mask = smoothstep(0.42, 0.68, wetness + 0.52 * (facet - 0.48));
		// Damp joints stay dark between the bands of reflected window light.
		ALBEDO *= 1.0 - 0.19 * mask * top;
		float shine = smoothstep(0.29, 0.42, h) * (1.0 - smoothstep(0.46, 0.61, h));
		// Footprint in texels: the fade starts about 2.7 cm per screen pixel.
		float detail = 1.0 - smoothstep(1.7, 3.6, max(footprint.x, footprint.y));
		float fleck = shine * smoothstep(0.38, 0.58, facet) * mask * detail;
		float wet_shift = (wetness - 0.46) * 1.1;
		vec3 reflection = vec3(0.0);
		for (int i = 0; i < source_count; i++) {
			vec4 s = sources[i];
			float dx_s = abs(p.x - s.x + wet_shift);
			if (dx_s >= s.w) continue;
			float dy_s = p.y - s.y;
			if (dy_s <= -1.15 || dy_s >= 5.5) continue;
			float band = 1.0 - smoothstep(0.0, s.w, dx_s);
			float falloff = smoothstep(-1.15, 0.25, dy_s) * (1.0 - smoothstep(0.5, 5.5, dy_s));
			reflection += vec3(0.92, 0.28, 0.048) * band * band * falloff * s.z;
		}
		vec3 sky = vec3(0.035, 0.065, 0.11) * (0.3 + 0.7 * smoothstep(0.15, 0.65, wetness));
		if (pools && strength > 0.0) {
			// Shallow water collects in hollows. Broad sky reflections sit
			// underneath narrow, broken trails from the actual light sources.
			if (battle_wake.w > 0.0) {
				float age = battle_wake.z;
				float radius = length(p - battle_wake.xy);
				float spread = smoothstep(0.0, 0.26, age) * 1.38;
				float fade = (1.0 - smoothstep(0.34, 1.0, age)) *
						(1.0 - smoothstep(spread, spread + 0.22, radius + facet * 0.36));
				if (battle_wake.w == 2.0) {
					ALBEDO = mix(ALBEDO, vec3(0.49, 0.76, 0.91), fade * (0.32 + 0.68 * shine));
				} else if (battle_wake.w == 3.0) {
					wetness += fade * 0.6;
					ALBEDO *= 1.0 - fade * 0.36;
				} else if (battle_wake.w == 5.0) {
					ALBEDO *= 1.0 - fade * 0.78;
					reflection *= 1.0 - fade;
				}
			}
			float rain = smoothstep(1.0, 1.65, strength);
			float pool = smoothstep(0.48 - 0.14 * rain, 0.67, wetness + 0.36 * (facet - 0.5) + 0.3 * (0.5 - h));
			ROUGHNESS = mix(roughness, 0.22, pool);
			NORMAL_MAP_DEPTH *= 1.0 - 0.64 * pool;
			float stripe = smoothstep(0.25, 0.67, facet);
			// Falling drops leave rings in the pooled patches. Keep each
			// centre fixed on the paving while the camera moves.
			vec2 cell = floor(p);
			vec2 seed = fract(vec2(dot(cell, vec2(0.31, 0.73)), dot(cell, vec2(0.81, 0.27))));
			float age = fract(TIME * (0.46 + 0.63 * rain) + seed.x + seed.y) * (3.4 - 1.9 * rain);
			vec2 drop = (floor(p * density) + 0.5) / density - cell - mix(vec2(0.3), vec2(0.7), seed);
			float ring = 1.0 - smoothstep(0.004, 0.025, abs(length(drop) - 0.27 * age));
			float ripple = ring * (1.0 - smoothstep(0.08, 1.0, age));
			reflection *= 1.18;
			sky += vec3(0.18, 0.29, 0.42) * ripple;
			EMISSION = (sky * (0.36 + 0.17 * rain) + reflection * (0.095 + 0.23 * stripe)) * pool * strength;
			EMISSION += (sky + reflection) * (0.046 * mask + 0.34 * fleck) * strength * top;
		} else {
			EMISSION = (sky + reflection) * (0.046 * mask + 0.34 * fleck) * strength * top;
		}
	}
}

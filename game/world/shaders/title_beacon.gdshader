// Title-only lighthouse beacon sweep anchored to the sky card's lantern.
// Uses ordered Bayer dithering at the sky card's exact texel scale so light
// fades in crisp hard pixels with zero soft alpha.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_opaque;

uniform vec4 beam_color : source_color = vec4(0.98, 0.76, 0.44, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.90, 0.68, 1.0);
uniform vec2 card_texels = vec2(595.0, 265.0);
uniform float pulse_speed = 0.9;
uniform float strength = 1.0;

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	const float m[16] = float[](
		0.0, 8.0, 2.0, 10.0,
		12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0,
		15.0, 7.0, 13.0, 5.0
	);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	vec2 texel = floor(UV * card_texels);
	vec2 snapped = (texel + 0.5) / card_texels;
	vec2 d = (snapped - vec2(0.5, 0.5)) * vec2(card_texels.x / card_texels.y, 1.0);
	float dist = length(d);

	// Sweep in exact phase with the lighthouse glow and water reflection (TIME * 0.9).
	float sweep = sin(TIME * pulse_speed);
	float forward = pow(max(cos(TIME * pulse_speed), 0.0), 4.0);

	// Restrain the right-hand half so the beam never competes with the DUSK title.
	float right_guard = 1.0 - 0.72 * smoothstep(0.04, 0.34, d.x);
	vec2 dir_a = normalize(vec2(-0.97, 0.13 + 0.07 * sweep));
	vec2 dir_b = normalize(vec2(0.96, 0.07 - 0.05 * sweep));

	float along_a = dot(d, dir_a);
	float perp_a = abs(dot(d, vec2(-dir_a.y, dir_a.x)));
	float width_a = 0.022 + max(along_a, 0.0) * 0.21;
	float cone_a = smoothstep(0.015, 0.075, along_a)
			* pow(1.0 - smoothstep(0.08, 0.96, along_a), 1.35)
			* (1.0 - smoothstep(width_a * 0.15, width_a, perp_a));

	float along_b = dot(d, dir_b);
	float perp_b = abs(dot(d, vec2(-dir_b.y, dir_b.x)));
	float width_b = 0.020 + max(along_b, 0.0) * 0.15;
	float cone_b = smoothstep(0.015, 0.06, along_b)
			* pow(1.0 - smoothstep(0.06, 0.42, along_b), 1.5)
			* (1.0 - smoothstep(width_b * 0.15, width_b, perp_b)) * 0.38;

	float beam_pulse = 0.36 + 0.64 * forward;
	float beam = (cone_a * (0.68 + 0.32 * max(-sweep, 0.0)) + cone_b) * beam_pulse * right_guard;

	// Warm lantern halo anchored directly at the glass.
	float halo = exp(-dist * dist * 82.0) * (0.44 + 0.56 * forward);
	float density = clamp((beam * 0.38 + halo * 0.68) * strength, 0.0, 0.94);

	if (density < bayer4(texel) + 0.04) {
		discard;
	}

	float core = clamp(halo * 1.2, 0.0, 1.0);
	vec3 col = mix(beam_color.rgb, core_color.rgb, core);
	// Keep the sweeping shaft delicate and atmospheric; only the lantern core triggers HDR glow.
	float energy = mix(0.66, 1.34, core) * (0.84 + 0.16 * forward);
	ALBEDO = col * energy;
}

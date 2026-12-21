shader_type canvas_item;
// Full-screen grade over the 3D, under the UI: Octopath's warm-cool split
// (shadows lean cold blue, lit areas lean warm), a little contrast, and a
// soft vignette that pulls the eye to the middle of the diorama.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec3 shadow_tint : source_color = vec3(0.23, 0.30, 0.45);
uniform vec3 light_tint : source_color = vec3(1.0, 0.80, 0.55);
uniform float split_tone = 0.0;
uniform float atmosphere = 0.0;
instance uniform float eclipse = 0.0;
uniform float contrast = 1.0;
uniform float vignette = 0.0;
uniform float vignette_soft = 0.55;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	// Split tone: tint by luminance, strongest at the ends.
	if (split_tone > 0.0) {
		vec3 tint = mix(shadow_tint, light_tint, smoothstep(0.05, 0.55, lum));
		c = mix(c, c * tint * 1.6, split_tone * (1.0 - abs(lum - 0.3)));
	}
	c = (c - 0.18) * contrast + 0.18;
	if (atmosphere > 0.0) {
		// Keep the blue-green bounce in the toe of the curve. Mask it out
		// of the warm practical lights and true black beyond a cutaway.
		float toe = smoothstep(0.015, 0.19, lum) * (1.0 - smoothstep(0.24, 0.51, lum));
		float cool = 1.0 - smoothstep(0.0, 0.14, c.r - c.b);
		c += atmosphere * toe * mix(vec3(0.021, 0.008, 0.006), vec3(-0.006, 0.050, 0.066), cool);
		// A lifted midtone and a gentle shoulder keep the ink in the glass.
		c += atmosphere * (c - vec3(lum)) * 0.12;
		c += atmosphere * smoothstep(0.17, 0.55, lum) * (1.0 - smoothstep(0.57, 0.95, lum)) * vec3(0.048, 0.042, 0.027);
	}
	if (vignette > 0.0) {
		vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.75);
		float v = 1.0 - smoothstep(0.05 + 0.15 * atmosphere, vignette_soft + 0.11 * atmosphere, length(d) * 1.4);
		c *= mix(1.0 - vignette, 1.0, v);
	}
	// Let the candles and the bright edges of the dark fire read through.
	// The HUD is on a later canvas layer and never darkens.
	if (eclipse > 0.0) {
		float edge = smoothstep(0.1, 0.54, length(SCREEN_UV - 0.5));
		float shade = eclipse * (0.52 + 0.36 * edge) * (1.0 - smoothstep(0.55, 0.96, lum));
		c *= mix(vec3(1.0), vec3(0.32, 0.24, 0.61), shade);
	}
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}

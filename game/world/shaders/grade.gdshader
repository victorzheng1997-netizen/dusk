shader_type canvas_item;
// Full-screen grade over the 3D, under the UI: Octopath's warm-cool split
// (shadows lean cold blue, lit areas lean warm), a little contrast, and a
// soft vignette that pulls the eye to the middle of the diorama.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec3 shadow_tint : source_color = vec3(0.23, 0.30, 0.45);
uniform vec3 light_tint : source_color = vec3(1.0, 0.80, 0.55);
uniform float split_tone = 0.0;
uniform float contrast = 1.0;
uniform float vignette = 0.0;
uniform float vignette_soft = 0.55;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	// Split tone: tint by luminance, strongest at the ends.
	vec3 tint = mix(shadow_tint, light_tint, smoothstep(0.05, 0.55, lum));
	c = mix(c, c * tint * 1.6, split_tone * (1.0 - abs(lum - 0.3)));
	c = (c - 0.18) * contrast + 0.18;
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.75);
	float v = 1.0 - smoothstep(0.05, vignette_soft, length(d) * 1.4);
	c *= mix(1.0 - vignette, 1.0, v);
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}

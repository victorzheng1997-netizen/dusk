// Sky, clouds, moon and the far lighthouse on cards hung off the camera,
// as if far away. Unlit and unfogged; drift and parallax move in whole
// texels.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
// Card metres per texel.
uniform float texel_m = 0.046;
// Above 1 the glow picks it up (the moon).
uniform float energy = 1.0;
// Texture widths per second, for drifting clouds.
uniform float scroll_speed = 0.0;
// Card metres the card slides left per metre the camera moves right
// (0 = at infinity).
uniform float parallax = 0.0;
// Texture repeats across the card.
uniform float repeat_x = 1.0;
// Lit windows, and a lighthouse beam that flares as it sweeps past.
uniform sampler2D glow : source_color, filter_nearest, hint_default_black;
uniform float glow_energy = 0.0;
uniform float pulse_speed = 0.0;

void vertex() {
	VERTEX.x -= floor(CAMERA_POSITION_WORLD.x * parallax / texel_m) * texel_m;
}

void fragment() {
	float w = float(textureSize(tex, 0).x);
	vec2 uv = vec2(UV.x * repeat_x + floor(TIME * scroll_speed * w) / w, UV.y);
	vec4 c = texture(tex, uv);
	float pulse = 1.0;
	if (pulse_speed > 0.0) {
		pulse = 0.3 + 0.7 * pow(max(cos(TIME * pulse_speed), 0.0), 6.0);
	}
	ALBEDO = c.rgb * energy + texture(glow, UV).rgb * glow_energy * pulse;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}

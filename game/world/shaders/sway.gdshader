// Wind sway for grass, flowers, wall weeds and trees, with optional
// emissive windows and a turning beam for the skyline. Replaces a
// Sprite3D's own material: the top edge leans in whole texels while the
// base stays put, so the pixel art stays crisp. Optional Y billboard as
// in WorldScale.sprite().
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_nearest;
uniform bool billboard_y = true;
// Lean of the top edge at the strongest gust, in texels.
uniform float amp_px = 1.5;
uniform float speed = 1.0;
// Lit windows: a glow layer, its strength, and how fast a lighthouse beam
// turns (0 = steady). The beam flares as it sweeps past the viewer.
uniform sampler2D glow : source_color, filter_nearest, hint_default_black;
uniform float glow_energy = 0.0;
uniform float pulse_speed = 0.0;
// Bright pixels of the sprite itself glow (lantern glass on a string).
uniform float self_glow = 0.0;
uniform float self_glow_min = 0.75;
// A lantern must not be lit again by its own point light.
uniform bool glass = false;
// Actors have a stable pixel origin and a faint moonlit upper edge.
uniform bool actor = false;
uniform bool candle = false;
uniform float candle_energy = 1.0;
uniform float hit_flash = 0.0;
uniform float dissolve = 0.0;
// Hung from the top (washing): the bottom edge swings, not the top.
uniform bool hang = false;
// Floating: bob up and down this many texels (a moored boat).
uniform float bob_px = 0.0;
const float TEXEL = 1.0 / 32.0;

void vertex() {
	if (billboard_y) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
				vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0),
				vec4(0.0, 1.0, 0.0, 0.0),
				vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
				MODEL_MATRIX[3]);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
	// Round the projected feet once for the whole sprite. Subpixel motion
	// otherwise changes which nearest texels win across the silhouette.
	// Leave the world transform and light-space shadow passes alone.
	if (actor && length(INV_VIEW_MATRIX[3].xyz - MAIN_CAM_INV_VIEW_MATRIX[3].xyz) < 0.001) {
		vec4 origin = PROJECTION_MATRIX * MODELVIEW_MATRIX[3];
		vec2 pixel = origin.xy / origin.w * (0.5 * VIEWPORT_SIZE);
		PROJECTION_MATRIX[2].xy -= (round(pixel) - pixel) * 2.0 / VIEWPORT_SIZE;
	}
	vec2 w = MODEL_MATRIX[3].xz;
	// A slow gust rolling in from the sea plus a quicker flutter.
	float gust = sin(TIME * 0.7 * speed - w.x * 0.15 + w.y * 0.1);
	float flutter = sin(TIME * 2.3 * speed + w.x * 1.7 + w.y * 2.9);
	float lean = round((0.65 * gust + 0.35 * flutter) * amp_px) * TEXEL;
	VERTEX.x += lean * (hang ? UV.y : 1.0 - UV.y);
	VERTEX.y += round(sin(TIME * 1.1 + w.x * 0.7) * bob_px) * TEXEL;
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * COLOR.rgb;
	ALPHA = c.a * COLOR.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	float pulse = 1.0;
	if (pulse_speed > 0.0) {
		pulse = 0.3 + 0.7 * pow(max(cos(TIME * pulse_speed), 0.0), 6.0);
	}
	EMISSION = texture(glow, UV).rgb * glow_energy * pulse;
	EMISSION += c.rgb * self_glow * step(self_glow_min, max(c.r, max(c.g, c.b)));
	if (glass) {
		ALBEDO = vec3(0.0);
		EMISSION = c.rgb * vec3(1.0, 0.76, 0.46) * self_glow;
	}
	if (actor) {
		vec2 px = 1.0 / vec2(textureSize(tex, 0));
		if (dissolve > 0.0) {
			vec2 cell = floor(UV / px);
			float rank = fract(dot(cell, vec2(0.375, 0.6875)));
			ALPHA *= step(dissolve, rank);
		}
		EMISSION += hit_flash * vec3(1.0, 0.68, 0.38);
		float top = 1.0 - texture(tex, UV - vec2(0.0, px.y)).a;
		float rim = top * (1.0 - smoothstep(0.32, 0.75, UV.y));
		EMISSION += rim * vec3(0.045, 0.07, 0.11);
	}
	if (candle) {
		// Wick's hot golds, excluding the cream on the muzzle and chest.
		float hot = step(0.8, c.r) * step(c.b, 0.26);
		EMISSION += vec3(4.0, 1.3, 0.16) * hot * candle_energy;
	}
}

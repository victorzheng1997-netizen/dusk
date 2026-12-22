// Wind sway for grass, flowers, wall weeds and trees, with optional
// emissive windows and a turning beam for the skyline. Replaces a
// Sprite3D's own material: the top edge leans in whole texels while the
// base stays put, so the pixel art stays crisp. Optional Y billboard as
// in WorldScale.sprite().
//
// Define STILL for things that never sway. Godot redraws a lamp's shadows every
// frame while anything near it has a shader that reads TIME, moving or not.
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_nearest;
uniform bool billboard_y = true;
// Lean of the top edge at the strongest gust, in texels.
uniform float amp_px = 3.0;
uniform float speed = 1.0;
// Lit windows: a glow layer, its strength, and how fast a lighthouse beam
// turns (0 = steady). The beam flares as it sweeps past the viewer.
uniform sampler2D glow : source_color, filter_nearest, hint_default_black;
uniform float glow_energy = 0.0;
uniform bool daylight_panes = false;
uniform float pulse_speed = 0.0;
// Bright pixels of the sprite itself glow (lantern glass on a string).
uniform float self_glow = 0.0;
uniform float self_glow_min = 0.75;
// A lantern must not be lit again by its own point light.
uniform bool day_lamp = false;
uniform bool glass = false;
// Snap actors to a stable pixel origin. Keep the painted silhouette unlit by emission.
uniform bool actor = false;
uniform bool candle = false;
uniform float candle_energy = 1.0;
// Tints Wick's painted fur. The flame below stays its own colour.
uniform vec3 coat = vec3(1.0);
uniform float hit_flash = 0.0;
uniform float dissolve = 0.0;
uniform float lantern_glow = 0.0;
uniform bool cold_lantern = false;
// Wick's flame, in texels from the texture's top left. The fur round it
// glows warm. Her flame light used to burn this orb in from a few
// centimetres away; the light cap now stops that, so it is painted here.
uniform vec2 flame_texel = vec2(-1000.0);
uniform float flame_orb = 2.2;
const float FLAME_ORB_TEXELS = 7.0;
// The glass colour in a carried lantern (Tobias), in linear light.
const vec3 LANTERN_GLASS = vec3(0.939, 0.571, 0.238);
// Hung from the top (washing): the bottom edge swings, not the top.
instance uniform bool coastal_wind = false;
uniform bool hang = false;
// Floating: bob up and down this many texels (a moored boat).
uniform float bob_px = 0.0;
const float TEXEL = 1.0 / 64.0;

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
#ifndef STILL
	if (amp_px != 0.0 || bob_px != 0.0) {
		vec2 w = MODEL_MATRIX[3].xz;
		if (amp_px != 0.0) {
			// A slow gust rolling in from the sea plus a quicker flutter.
			float gust = sin(TIME * 0.7 * speed - w.x * 0.15 + w.y * 0.1);
			float flutter = sin(TIME * 2.3 * speed + w.x * 1.7 + w.y * 2.9);
			float bend = 0.65 * gust + 0.35 * flutter;
			if (coastal_wind && !actor) {
				float squall = smoothstep(-0.4, 0.95, sin(TIME * 1.35 - w.x * 0.46 + w.y * 0.23));
				bend += squall * (1.15 + 0.42 * flutter);
			}
			float lean = round(bend * amp_px) * TEXEL;
			VERTEX.x += lean * (hang ? UV.y : 1.0 - UV.y);
		}
		if (bob_px != 0.0) {
			VERTEX.y += round(sin(TIME * 1.1 + w.x * 0.7) * bob_px) * TEXEL;
		}
	}
#endif
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALPHA = c.a * COLOR.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (ALPHA < 0.5) {
		discard;
	}
	ALBEDO = c.rgb * COLOR.rgb;
	if (day_lamp) {
		// Only the warm paint inside the frame. Keep the iron and sky flecks.
		vec2 px = floor(UV * vec2(textureSize(tex, 0)));
		if (px.y >= 30.0 && px.y < 58.0 && c.r > c.b * 1.35) {
			ALBEDO = vec3(0.21, 0.28, 0.33) * c.r;
			if (abs(px.x - 23.5) < 1.5 && px.y >= 42.0 && px.y < 48.0) {
				ALBEDO *= 0.12;
			}
		}
	}
	if (daylight_panes) {
		// Reuse the window mask so only glass reflects the cooler sky.
		float pane = smoothstep(0.015, 0.3, texture(glow, UV).r);
		ALBEDO = mix(ALBEDO, vec3(0.35, 0.48, 0.55) * (0.35 + c.r), pane * 0.87);
	}
	ROUGHNESS = 1.0;
	vec3 em = vec3(0.0);
	if (glow_energy > 0.0) {
		float pulse = 1.0;
#ifndef STILL
		if (pulse_speed > 0.0) {
			pulse = 0.3 + 0.7 * pow(max(cos(TIME * pulse_speed), 0.0), 6.0);
		}
#endif
		em = texture(glow, UV).rgb * (glow_energy * pulse);
	}
	if (self_glow > 0.0) {
		if (glass) {
			ALBEDO = vec3(0.0);
			em = c.rgb * vec3(1.0, 0.76, 0.46) * self_glow;
		} else {
			em += c.rgb * self_glow * step(self_glow_min, max(c.r, max(c.g, c.b)));
		}
	} else if (glass) {
		ALBEDO = vec3(0.0);
		em = vec3(0.0);
	}
	if (actor) {
		if (dissolve > 0.0) {
			vec2 cell = floor(UV * vec2(textureSize(tex, 0)));
			float rank = fract(dot(cell, vec2(0.375, 0.6875)));
			ALPHA *= step(dissolve, rank);
		}
		if (hit_flash > 0.0) {
			em += hit_flash * vec3(1.0, 0.68, 0.38);
		}
		// A lantern carried in the hand: its painted amber glass lights up.
		// It used to glow only from its own light, now capped like the rest.
		if ((cold_lantern || lantern_glow > 0.0) && distance(c.rgb, LANTERN_GLASS) < 0.02) {
			if (cold_lantern) {
				ALBEDO = vec3(0.18, 0.21, 0.22);
			} else {
				em += c.rgb * lantern_glow;
			}
		}
	}
	if (candle) {
		ALBEDO *= coat;
		// Wick's hot golds, excluding the cream on the muzzle and chest.
		float hot = step(0.8, c.r) * step(c.b, 0.26);
		em += vec3(4.0, 1.3, 0.16) * (hot * candle_energy);
		float d = distance(UV * vec2(textureSize(tex, 0)), flame_texel);
		float orb = 1.0 - smoothstep(1.0, FLAME_ORB_TEXELS, d);
		em += c.rgb * vec3(1.0, 0.62, 0.3) * (orb * orb * flame_orb * candle_energy);
	}
	EMISSION = em;
}

#ifdef ACTOR_LIGHT
// People and creatures: plain diffuse, but all the lights together can't
// push a sprite far past its painted colours. Standing under a street lamp
// with Wick's flame and the face fill on top keeps a face instead of burning
// it out white. Below the knee the light is untouched; above it, it rolls
// off softly towards the cap. DIFFUSE_LIGHT carries the rolled-off total
// from light to light, so undo the roll-off, add this light, then redo it.
uniform float light_knee = 1.0;
uniform float light_cap = 1.6;

vec3 roll_off(vec3 x) {
	float room = light_cap - light_knee;
	return min(x, vec3(light_knee)) + room * (vec3(1.0) - exp(-max(x - light_knee, vec3(0.0)) / room));
}

vec3 unroll(vec3 y) {
	float room = light_cap - light_knee;
	vec3 over = clamp((y - light_knee) / room, vec3(0.0), vec3(0.999));
	return min(y, vec3(light_knee)) - room * log(vec3(1.0) - over);
}

void light() {
	vec3 l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR * (1.0 / PI);
	vec3 knee = vec3(light_knee);
	vec3 base = any(greaterThan(DIFFUSE_LIGHT, knee)) ? unroll(DIFFUSE_LIGHT) : DIFFUSE_LIGHT;
	vec3 total = base + l;
	DIFFUSE_LIGHT = any(greaterThan(total, knee)) ? roll_off(total) : total;
}
#endif

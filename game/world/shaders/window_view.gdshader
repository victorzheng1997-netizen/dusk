// A curtained window (props/cottage_window.png) looking out on a different
// view, made from backdrop art the game already has. Only the painted
// view's own colours are swapped: lead lines, frame and curtains stay.
// One view texel is one world texel, so the pixel grid holds.
shader_type spatial;
render_mode unshaded, cull_disabled;

// Raw sRGB (no source_color), so the palette colours compare exactly.
uniform sampler2D tex : filter_nearest;
uniform sampler2D sky : filter_nearest;
uniform sampler2D roofs : filter_nearest;
uniform vec2 tex_size = vec2(112.0, 112.0);
// The glass in texels: x, y, width, height.
uniform vec4 glass = vec4(25.0, 14.0, 62.0, 83.0);
// Painted bits that aren't in the view's colours but belong to it: the
// lighthouse and a warm speck by the moon. Lead lines inside them stay.
uniform vec4 keep_out_a = vec4(39.0, 58.0, 4.0, 8.0);
uniform vec4 keep_out_b = vec4(70.0, 22.0, 3.0, 3.0);
// Texel of the sky (and roofs) shown at the glass's top-left corner.
uniform vec2 sky_at;
uniform vec2 roofs_at;
uniform bool use_roofs = false;
// The backdrop skies are drawn for the open air, much darker than the
// moonlit glass. Lift them to the glass's brightness so the lead lines
// still read; houses across the way stay darker than the sky behind them.
uniform float sky_gain = 2.8;
uniform float roof_shade = 0.55;

const vec3 VIEW_COLOURS[6] = vec3[](
	vec3(95.0, 120.0, 128.0), vec3(76.0, 101.0, 112.0), vec3(49.0, 70.0, 85.0),
	vec3(60.0, 85.0, 97.0), vec3(156.0, 146.0, 151.0), vec3(243.0, 229.0, 204.0));
const vec3 LEAD[3] = vec3[](vec3(36.0, 38.0, 56.0), vec3(34.0, 47.0, 65.0), vec3(20.0, 23.0, 37.0));

bool one_of_view(vec3 c) {
	for (int i = 0; i < 6; i++) {
		if (distance(c, VIEW_COLOURS[i]) < 1.5) {
			return true;
		}
	}
	return false;
}

bool lead(vec3 c) {
	for (int i = 0; i < 3; i++) {
		if (distance(c, LEAD[i]) < 1.5) {
			return true;
		}
	}
	return false;
}

bool within(vec2 t, vec4 r) {
	return t.x >= r.x && t.y >= r.y && t.x < r.x + r.z && t.y < r.y + r.w;
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void fragment() {
	vec2 t = floor(UV * tex_size);
	vec4 paint = texture(tex, UV);
	vec3 c = paint.rgb;
	vec3 c255 = floor(c * 255.0 + 0.5);
	bool painted_view = one_of_view(c255)
		|| ((within(t, keep_out_a) || within(t, keep_out_b)) && !lead(c255));
	if (within(t, glass) && painted_view) {
		vec2 q = t - glass.xy;
		c = texelFetch(sky, ivec2(sky_at + q), 0).rgb * sky_gain;
		if (use_roofs) {
			vec4 r = texelFetch(roofs, ivec2(roofs_at + q), 0);
			if (r.a > 0.5) {
				c = r.rgb * roof_shade;
			}
		}
	}
	ALBEDO = to_linear(c) * COLOR.rgb;
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}

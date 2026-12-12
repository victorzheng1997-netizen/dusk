// Light only the firebox. The stone voussoirs share the same cream as the
// coals, so a brightness cut on the whole sprite blows out the arch.
shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D tex : source_color, filter_nearest;

void fragment() {
	vec4 paint = texture(tex, UV);
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float box = step(abs(UV.x - 0.5), 0.219) * step(0.32, UV.y) * step(UV.y, 0.88);
	float hot = box * smoothstep(0.25, 0.79, paint.r) * (1.0 - smoothstep(0.26, 0.43, paint.b));
	float pulse = 0.92 + 0.11 * sin(TIME * 5.1) + 0.07 * sin(TIME * 8.7 + UV.x * 17.0);
	ALBEDO = paint.rgb * vec3(0.87, 0.71, 0.59);
	ALBEDO += paint.rgb * vec3(1.45, 0.92, 0.42) * hot * pulse;
}

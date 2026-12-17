// Only the amber glass in the painted coach moves. Keep the trim, seats
// and reflections. The two views share a horizon across the panel joins.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D body : source_color, filter_nearest;
uniform sampler2D roofs : source_color, filter_nearest, repeat_enable;
uniform sampler2D tree : source_color, filter_nearest, repeat_enable;
uniform float offset_px;
uniform bool night = false;

void fragment() {
	vec3 paint = texture(body, UV).rgb;
	vec2 px = floor(UV * vec2(textureSize(body, 0)));
	ALBEDO = paint * COLOR.rgb;
	ROUGHNESS = 0.87;
	if (px.y >= 71.0 && px.y < 101.0 && paint.r > 0.82 && paint.g > 0.34 && paint.b < 0.29) {
		float x = px.x + offset_px;
		float y = px.y - 71.0;
		vec4 slate = texture(roofs, vec2((x + TIME * 20.0) / 512.0, (y + 90.0) / 192.0));
		// A single tree passing between the road and the rooftops.
		float verge = mod(x + TIME * 97.0, 843.0);
		vec4 pine = texture(tree, vec2(verge / 192.0, (y + 35.0) / 256.0));
		pine.a *= 1.0 - step(192.0, verge);
		vec3 sky = night ? vec3(0.034, 0.092, 0.18) : vec3(1.36, 1.02, 0.67);
		vec3 dusk = night ? vec3(0.008, 0.02, 0.051) : vec3(0.33, 0.24, 0.21);
		vec3 view = mix(sky * (0.68 + y * 0.016), dusk + slate.rgb * 0.34, slate.a);
		view = mix(view, dusk * 0.46 + pine.rgb * 0.28, pine.a);
		ALBEDO *= 0.08;
		EMISSION = view;
	}
}

shader_type fog;

// Two sheets of vapour move across one another. Fade into the banks
// before the volume ends so the camera never sees a rectangular edge.
uniform vec3 gust = vec3(0.0);

void fog() {
	vec2 p = WORLD_POSITION.xz;
	vec3 edge = abs(UVW * 2.0 - 1.0);
	float envelope = (1.0 - smoothstep(0.56, 1.0, max(edge.x, edge.z)))
			* (1.0 - smoothstep(0.08, 1.0, edge.y));
	float push = sin(3.14159 * gust.z) * (1.0 - smoothstep(0.0, 8.0, distance(p, gust.xy)));
	p += vec2(1.65, 0.44) * push;
	float front = sin(p.x * 0.64 + p.y * 1.7 - TIME * 0.48);
	float back = sin(p.x * 1.19 - p.y * 0.72 - TIME * 0.31 + front);
	DENSITY = envelope * (0.018 + 0.096 * smoothstep(-0.45, 1.65, front + back));
	DENSITY *= 1.0 - 0.68 * push;
	ALBEDO = vec3(0.47, 0.61, 0.78);
	EMISSION = DENSITY * vec3(0.06, 0.12, 0.21);
}

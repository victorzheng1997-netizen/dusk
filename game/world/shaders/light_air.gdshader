shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// A small box around each pool of light. Integrate only the air between its
// front face and the first solid pixel, including the actors' cutout sprites.
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool window;
uniform bool leaded = false;
uniform vec3 extent;
uniform vec3 source;
uniform vec3 radiance;
uniform int steps = 8;
varying vec3 local;
varying vec3 eye;

void vertex() {
	local = VERTEX;
	eye = (inverse(MODELVIEW_MATRIX) * vec4(0., 0., 0., 1.)).xyz;
}

float panes_uv(vec2 uv, float pz) {
	vec2 a = abs(uv);
	vec2 edge = 1.0 - smoothstep(vec2(0.42, 0.38), vec2(0.86, 0.78), a);
	float bars = smoothstep(0.012, 0.105, a.x) * smoothstep(0.02, 0.13, a.y);
	return edge.x * edge.y * (0.29 + 0.71 * bars) * smoothstep(-0.48, 0.12, pz);
}

float panes(vec3 p) {
	// Parallel bars projected down and to the right of the sill.
	return panes_uv(p.xy + vec2(-0.43, 0.58) * p.z, p.z);
}

void fragment() {
	vec3 ray = normalize(local - eye);
	vec3 far_edge = (extent - sign(ray) * local) / max(abs(ray), vec3(0.00001));
	float span = min(far_edge.x, min(far_edge.y, far_edge.z));
	float z = texture(depth, SCREEN_UV).r;
	float hit_z = (INV_PROJECTION_MATRIX[2].z * z + INV_PROJECTION_MATRIX[3].z)
			/ (INV_PROJECTION_MATRIX[2].w * z + INV_PROJECTION_MATRIX[3].w);
	float solid = length(VERTEX) * (hit_z / VERTEX.z - 1.0);
	float stride = max(0.0, min(span, solid)) / float(steps);
	float light = 0.0;
	if (stride > 0.0) {
		vec3 step_vec = ray * stride;
		vec3 p = local - source + 0.5 * step_vec;
		if (window) {
			vec2 uv = p.xy + vec2(-0.43, 0.58) * p.z;
			vec2 uv_step = step_vec.xy + vec2(-0.43, 0.58) * step_vec.z;
			for (int i = 0; i < steps; i++) {
				light += panes_uv(uv, p.z) * (1.0 - smoothstep(0.0, 4.7, p.z));
				uv += uv_step;
				p.z += step_vec.z;
			}
		} else {
			for (int i = 0; i < steps; i++) {
				float fall = max(-p.y, 0.0);
				float radius = 0.34 + 0.49 * fall;
				float r = length(p.xz) / radius;
				light += (1.0 - smoothstep(0.0, 1.0, r)) * (1.0 - smoothstep(0.0, 0.35, p.y)) / (1.0 + fall * 1.35);
				p += step_vec;
			}
		}
		light *= stride;
	}
	if (window && solid < span) {
		vec3 surface = local + ray * solid - source;
		float floor_mask = 1.0 - smoothstep(0.09, 0.30, surface.y + source.y + extent.y);
		// The image of the casement falls across the boards. Let the
		// panes resolve more clearly here than in the suspended dust.
		vec2 uv = surface.xy + vec2(-0.43, 0.58) * surface.z;
		vec2 lead = abs(fract((uv.x + vec2(1.0, -1.0) * uv.y) * 1.85) - 0.5);
		float lattice = smoothstep(0.01, 0.095, min(lead.x, lead.y));
		light += (leaded ? mix(0.48, 1.55, lattice) : 1.0) * floor_mask * panes(surface) * smoothstep(1.3, 2.8, surface.z) * (1.0 - smoothstep(3.3, 4.65, surface.z));
	}
	ALBEDO = radiance * light;
	ALPHA = 1.0;
}

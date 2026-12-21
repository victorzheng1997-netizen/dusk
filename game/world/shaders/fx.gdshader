// Pixel particles and flipbook cards: Sol's frames on quads, hard alpha,
// unlit. Particle colour alpha fades them by an ordered dither in texels,
// so a fade never makes soft pixels.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform sampler2D f0 : source_color, filter_nearest;
uniform sampler2D f1 : source_color, filter_nearest;
uniform sampler2D f2 : source_color, filter_nearest;
uniform sampler2D f3 : source_color, filter_nearest;
uniform int frames = 1;
uniform float fps = 8.0;
uniform float energy = 1.0;
instance uniform float mist_weight = 1.0;
// 0 = none, 1 = face the camera, 2 = turn about Y only (rain, mist).
uniform int billboard = 1;
// Step frames by the particle's age (one pass per life, e.g. a splash)
// instead of looping at fps.
uniform bool by_age = false;

varying float phase;
varying float age;

void vertex() {
	phase = fract(float(INSTANCE_ID) * 0.618);
	age = INSTANCE_CUSTOM.y;
	if (billboard > 0) {
		vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		mat4 rot;
		if (billboard == 1) {
			rot = mat4(MAIN_CAM_INV_VIEW_MATRIX[0], MAIN_CAM_INV_VIEW_MATRIX[1], MAIN_CAM_INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		} else {
			rot = mat4(
					vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0),
					vec4(0.0, 1.0, 0.0, 0.0),
					vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
					MODEL_MATRIX[3]);
		}
		MODELVIEW_MATRIX = VIEW_MATRIX * rot * mat4(vec4(sc.x, 0, 0, 0), vec4(0, sc.y, 0, 0), vec4(0, 0, sc.z, 0), vec4(0, 0, 0, 1));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	const float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	int k = int(mod(floor(TIME * fps + phase * float(frames)), float(frames)));
	if (by_age) {
		k = min(int(age * float(frames)), frames - 1);
	}
	vec4 c;
	if (k == 0) { c = texture(f0, UV); }
	else if (k == 1) { c = texture(f1, UV); }
	else if (k == 2) { c = texture(f2, UV); }
	else { c = texture(f3, UV); }
	vec2 texel = floor(UV * vec2(textureSize(f0, 0)));
	if (c.a < 0.5 || COLOR.a * mist_weight < bayer4(texel)) {
		discard;
	}
	ALBEDO = c.rgb * COLOR.rgb * energy;
}

shader_type canvas_item;
// Night-water glints drawn additively over the water tiles. Rows of short
// highlights drift smoothly (sub-pixel) and fade in and out.

uniform vec4 glint : source_color = vec4(0.45, 0.55, 0.75, 1.0);
uniform float strength = 0.22;
uniform vec2 size_px = vec2(640.0, 128.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }

void fragment() {
	vec2 p = UV * size_px;
	float row = floor(p.y / 3.0);
	float in_row = 1.0 - smoothstep(0.0, 1.0, abs(p.y - row * 3.0 - 1.0));
	float dir = mod(row, 2.0) * 2.0 - 1.0;
	float x = p.x + TIME * (2.0 + hash(vec2(row, 1.0)) * 3.0) * dir;
	float cell = floor(x / 7.0);
	float on = step(0.88, hash(vec2(cell, row)));
	float fx = fract(x / 7.0);
	float dash = on * smoothstep(0.0, 0.2, fx) * (1.0 - smoothstep(0.6, 0.8, fx));
	float pulse = 0.6 + 0.4 * sin(TIME * 1.7 + cell * 1.3 + row);
	COLOR = vec4(glint.rgb, dash * in_row * pulse * strength);
}

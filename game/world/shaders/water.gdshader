shader_type canvas_item;
// Night-water shimmer overlay: thin moving highlight dashes on the 1 px
// grid. Drawn additively over the water tiles.

uniform vec4 glint : source_color = vec4(0.45, 0.55, 0.75, 1.0);
uniform float strength = 0.22;
uniform vec2 size_px = vec2(640.0, 128.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743); }

void fragment() {
	vec2 px = floor(UV * size_px);
	float row = px.y;
	float speed = 2.0 + hash(vec2(row, 1.0)) * 3.0;
	float x = px.x + floor(TIME * speed) * (mod(row, 2.0) * 2.0 - 1.0);
	float dash = step(0.93, hash(vec2(floor(x / 6.0), row)));
	float rowmask = step(0.5, mod(row, 3.0)) * (1.0 - step(2.5, mod(row, 3.0)));
	COLOR = vec4(glint.rgb, dash * rowmask * strength);
}

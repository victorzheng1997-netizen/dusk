shader_type canvas_item;

void fragment() {
	vec2 uv = UV;
	uv.x += sin(TIME * 0.9 + uv.y * 40.0) * 0.004;
	uv.y += sin(TIME * 0.6 + uv.x * 25.0) * 0.003;
	vec4 c = texture(TEXTURE, uv);
	c.rgb *= 0.78; // night water
	COLOR = c;
}

shader_type canvas_item;
uniform bool lamps;

// Lighting and reflections come from the painting. Animate just the
// bright window cores and the short glints below the quay.
void fragment() {
	vec3 base = texture(TEXTURE, UV).rgb;
	float lamp = smoothstep(0.88, 1.0, base.r) * smoothstep(0.18, 0.45, base.r - base.b);
	float flicker = sin(TIME * 3.0 + floor(UV.x * 100.0));
	float sea = smoothstep(0.81, 0.89, UV.y) * smoothstep(0.04, 0.12, base.b - base.r);
	float sparkle = sin(floor(UV.y * 420.0) * 43.1 + UV.x * 98.0 + TIME * 1.8);
	vec3 lit = base * (1.0 + (lamps ? 0.06 * lamp * flicker : 0.0));
	COLOR = vec4(lit + sea * smoothstep(0.88, 1.0, sparkle) * base.g * 0.29, 1.0);
}

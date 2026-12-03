shader_type spatial;
// The bearer's echo: his stone one slice over, a faint rim and the lines of its cuts, added to what is behind.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.45, 0.42, 0.9);
uniform float strength = 0.11;

varying float high;

void vertex() {
	high = VERTEX.y;
}

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float line = smoothstep(0.42, 0.5, abs(fract(high * 9.0) - 0.5));
	ALBEDO = tint * strength * (0.1 * rim + line * (0.3 + rim));
}

shader_type spatial;
// The bearer's echo: him one slice over, only his outline, pale and thin over what is behind.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;

uniform vec3 tint : source_color = vec3(0.62, 0.6, 0.72);
uniform float strength = 0.08;

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 6.0);
	ALBEDO = tint;
	ALPHA = strength * rim;
}

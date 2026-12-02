shader_type spatial;
// The pillar of light in the void (Vista4, direction C): a round column, bright down its middle, gone at its rim: no
// face of it shows.
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;

uniform vec3 light = vec3(1.0);

void fragment() {
	float f = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = light * (exp(-14.0 * (1.0 - f * f)) + 0.2 * exp(-4.0 * (1.0 - f * f)) * f);
}

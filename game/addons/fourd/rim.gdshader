shader_type spatial;
// The blink's rim (Blink4) over everything: UV2.x 1 a mote of dust (a soft disc over UV), 0 a flat band; COLOR, a its cover.
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

void fragment() {
	float a = COLOR.a;
	if (UV2.x > 0.5) {
		a *= 1.0 - smoothstep(0.4, 1.0, length(UV * 2.0 - 1.0));
	}
	ALBEDO = COLOR.rgb;
	ALPHA = a;
}

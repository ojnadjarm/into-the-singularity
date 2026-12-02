shader_type spatial;
// A far lamp in the void's bake (tools/void_bake.gd): a round point of one size on the picture at any distance.
render_mode unshaded, fog_disabled, cull_disabled, skip_vertex_transform, depth_test_disabled;

// The point's radius, radians.
uniform float ang = 0.002;

varying vec3 code;

void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	VERTEX = c.xyz + vec3(VERTEX.xy, 0.0) * 2.0 * ang * length(c.xyz);
	code = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	if (r > 1.0) discard;
	ALBEDO = code * (1.0 - 0.5 * r * r);
}

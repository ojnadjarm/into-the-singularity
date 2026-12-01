shader_type spatial;
// The tet cut (Tet4), unlit: tet_cut.gdshaderinc.
render_mode unshaded, cull_disabled, skip_vertex_transform;

#include "res://addons/fourd/tet_cut.gdshaderinc"

uniform vec3 tint = vec3(0.6);

void vertex() {
	vec4 own;
	VERTEX = tet_cut(MODEL_MATRIX, INSTANCE_CUSTOM, VERTEX_ID, VIEW_MATRIX, own);
}

void fragment() {
	// Unlit view: tint shaded by facing (flat normal from screen derivatives), as loft_cut.
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ALBEDO = tint * (0.3 + 0.7 * abs(n.z));
}

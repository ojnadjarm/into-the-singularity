shader_type spatial;
// The loft cut, unlit.
render_mode unshaded, cull_disabled;

#include "loft_cut.gdshaderinc"

uniform vec3 tint = vec3(0.6);

void vertex() {
	VERTEX = loft_cut(VERTEX, CUSTOM0.xy);
}

void fragment() {
	// Unlit view: tone and tint, shaded by facing (flat normal from screen derivatives).
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ALBEDO = tint * UV2.y * (0.3 + 0.7 * abs(n.z));
}

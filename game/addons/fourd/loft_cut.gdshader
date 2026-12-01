shader_type spatial;
// The loft cut, unlit.
render_mode unshaded, cull_disabled;

#include "loft_cut.gdshaderinc"

uniform vec3 tint = vec3(0.6);

varying vec3 place;
varying float gone;

void vertex() {
	float g = 0.0;
	VERTEX = twist_kind == 0 ? loft_cut(VERTEX, CUSTOM0.xy) : loft_bent(VERTEX, CUSTOM0.xy, g);
	place = VERTEX;
	gone = g;
}

void fragment() {
	if (loft_gone(place, gone)) discard;
	// Unlit view: tone and tint, shaded by facing (flat normal from screen derivatives).
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ALBEDO = tint * UV2.y * (0.3 + 0.7 * abs(n.z));
}

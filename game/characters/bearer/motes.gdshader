shader_type spatial;
// The bearer's motes (T2288): grit of him thrown loose by an event. INSTANCE_CUSTOM: xyz where on him, w its own number.
render_mode shadows_disabled, cull_disabled;
#define EVENT
#include "res://characters/bearer/phase.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.2, 0.19, 0.19);
uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.42);

varying float hot;

void vertex() {
	vec3 home = INSTANCE_CUSTOM.xyz;
	vec3 at = home;
	float r = INSTANCE_CUSTOM.w;
	hot = mote(at, r);
	vec3 axis = normalize(vec3(hash(r * 7.0), hash(r * 13.0), hash(r * 29.0)) - 0.5);
	float turn = since * (3.0 + 8.0 * r) + r * 40.0;
	vec3 v = VERTEX * hot * (0.6 + 1.2 * r);
	VERTEX = mix(axis * dot(axis, v), v, cos(turn)) + cross(axis, v) * sin(turn) + at - home;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.9;
	EMISSION = glow * 0.6 * hot;
}

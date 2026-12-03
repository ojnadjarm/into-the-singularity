shader_type spatial;
// The bearer's chips (T2285): grit of him between slices, loose only while its chunk crosses from one to the next. INSTANCE_CUSTOM: xyz where on him, w its own number.
render_mode shadows_disabled, cull_disabled;
#define ECHOES
#include "res://characters/bearer/phase.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.2, 0.19, 0.19);
uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.42);

varying float hot;

void vertex() {
	vec3 home = INSTANCE_CUSTOM.xyz;
	float r = INSTANCE_CUSTOM.w;
	vec3 d = drift(home);
	// 0 settled in a slice, 1 midway between two
	float loose = smoothstep(0.1, 0.5, abs(d.x - round(d.x)) + 0.25 * burst);
	hot = loose;
	vec3 axis = normalize(vec3(hash(r * 7.0), hash(r * 13.0), hash(r * 29.0)) - 0.5);
	float turn = clock * (2.0 + 6.0 * r) + r * 40.0;
	vec3 v = VERTEX * loose * (0.5 + r);
	v = mix(axis * dot(axis, v), v, cos(turn)) + cross(axis, v) * sin(turn);
	vec3 out_ = normalize(vec3(home.x, 0.0, home.z - 0.1) + axis * 0.6);
	VERTEX = v + ASIDE * STEP * open() * d.x + out_ * (0.05 * loose + 0.45 * burst * (0.3 + r)) + vec3(0.0, 0.05 * sin(turn * 0.3), 0.0) * loose;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.9;
	EMISSION = glow * 0.5 * hot * hot;
}

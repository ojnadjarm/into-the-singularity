shader_type spatial;
// The tet cut (Tet4): one instance a tetrahedron, corners 0-2 in the instance transform's rows, 3 in INSTANCE_CUSTOM;
// each of the 4 vertices is where the slice crosses one edge (a triangle repeats its last), as CutRef.cut.
// On a bent slice (Twist4) each corner is on a side by its own w against the slice's there, and each edge is cut where
// it meets the slice (shared edges, shared points: no cracks).
render_mode unshaded, cull_disabled, skip_vertex_transform;

#include "res://addons/fourd/twist4.gdshaderinc"

uniform vec4 slice_o;
uniform vec4 slice_n = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 slice_e0 = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 slice_e1 = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 slice_e2 = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec3 slice_pivot;
// Slice coordinates to the world (the node itself stays at identity: its transform would mix into the corners).
uniform mat4 place = mat4(1.0);
uniform vec3 tint = vec3(0.6);

void vertex() {
	vec4 p[4];
	for (int r = 0; r < 3; r++) {
		p[r] = vec4(MODEL_MATRIX[0][r], MODEL_MATRIX[1][r], MODEL_MATRIX[2][r], MODEL_MATRIX[3][r]);
	}
	p[3] = INSTANCE_CUSTOM;
	float d[4];
	int order[4];
	int c = 0;
	for (int i = 0; i < 4; i++) {
		d[i] = twist_kind == 0 ? dot(p[i] - slice_o, slice_n) : p[i].w - twist_w(p[i].xyz);
		if (d[i] >= 0.0) order[c++] = i;
	}
	int k = c;
	for (int i = 0; i < 4; i++) {
		if (d[i] < 0.0) order[k++] = i;
	}
	int v = VERTEX_ID;
	ivec2 e = c == 1 ? ivec2(0, 1 + min(v, 2)) : c == 3 ? ivec2(3, min(v, 2)) : ivec2(v < 2 ? 0 : 1, v == 0 || v == 3 ? 2 : 3);
	if (c == 0 || c == 4) {
		VERTEX = vec3(0.0);
	} else {
		int a = min(order[e.x], order[e.y]);
		int b = max(order[e.x], order[e.y]);
		float t = d[a] / (d[a] - d[b]);
		if (twist_kind != 0) {
			// regula falsi along the edge: exact in one step on a level slice
			float t0 = 0.0;
			float t1 = 1.0;
			float g0 = d[a];
			float g1 = d[b];
			for (int j = 0; j < 3; j++) {
				vec4 m = mix(p[a], p[b], t);
				float g = m.w - twist_w(m.xyz);
				if (g * g0 > 0.0) {
					t0 = t;
					g0 = g;
				} else {
					t1 = t;
					g1 = g;
				}
				t = g0 == g1 ? t0 : t0 + (t1 - t0) * g0 / (g0 - g1);
			}
		}
		vec4 q = mix(p[a], p[b], t);
		vec4 r = q - slice_o;
		vec3 s = vec3(dot(r, slice_e0), dot(r, slice_e1), dot(r, slice_e2)) + slice_pivot;
		VERTEX = (VIEW_MATRIX * place * vec4(s, 1.0)).xyz;
	}
}

void fragment() {
	// Unlit view: tint shaded by facing (flat normal from screen derivatives), as loft_cut.
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ALBEDO = tint * (0.3 + 0.7 * abs(n.z));
}

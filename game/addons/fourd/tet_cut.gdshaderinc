// The tet cut (Tet4): one instance a tetrahedron, corners 0-2 in the instance transform's rows, 3 in INSTANCE_CUSTOM;
// each of the 4 vertices is where the slice crosses one edge (a triangle repeats its last), as CutRef.cut.
// On a bent slice (Twist4) each corner is on a side by its own w against the slice's there, and each edge is cut where
// it meets the slice (shared edges, shared points: no cracks). A wheel's turn (Wheel4) turns each corner first.
#include "res://addons/fourd/twist4.gdshaderinc"

uniform vec4 slice_o;
uniform vec4 slice_n = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 slice_e0 = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 slice_e1 = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 slice_e2 = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec3 slice_pivot;
// Slice coordinates to the world (the node itself stays at identity: its transform would mix into the corners).
uniform mat4 place = mat4(1.0);
// Each corner turned about turn_o by the rotation turn before the cut.
uniform vec4 turn_o;
uniform mat4 turn = mat4(1.0);

// The view-space vertex vid of the instance's cut; local: the cut point in the body's own (unturned) frame.
vec3 tet_cut(mat4 model, vec4 custom, int vid, mat4 view, out vec4 local) {
	vec4 own[4];
	vec4 p[4];
	for (int r = 0; r < 3; r++) {
		own[r] = vec4(model[0][r], model[1][r], model[2][r], model[3][r]);
	}
	own[3] = custom;
	float d[4];
	int order[4];
	int c = 0;
	for (int i = 0; i < 4; i++) {
		p[i] = turn_o + turn * (own[i] - turn_o);
		d[i] = twist_kind == 0 ? dot(p[i] - slice_o, slice_n) : p[i].w - twist_w(p[i].xyz);
		if (d[i] >= 0.0) order[c++] = i;
	}
	int k = c;
	for (int i = 0; i < 4; i++) {
		if (d[i] < 0.0) order[k++] = i;
	}
	local = vec4(0.0);
	if (c == 0 || c == 4) {
		return vec3(0.0);
	}
	ivec2 e = c == 1 ? ivec2(0, 1 + min(vid, 2)) : c == 3 ? ivec2(3, min(vid, 2)) : ivec2(vid < 2 ? 0 : 1, vid == 0 || vid == 3 ? 2 : 3);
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
	local = mix(own[a], own[b], t);
	vec4 r = mix(p[a], p[b], t) - slice_o;
	vec3 s = vec3(dot(r, slice_e0), dot(r, slice_e1), dot(r, slice_e2)) + slice_pivot;
	return (view * place * vec4(s, 1.0)).xyz;
}

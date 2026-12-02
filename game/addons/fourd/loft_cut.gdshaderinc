// The loft cut (Loft4): each vertex mixes its two keys about the slice's w; past the span the loft is gone.
// On a bent slice (Twist4) each vertex is cut at its own w: loft_bent, and loft_gone in the fragment.
#include "res://addons/fourd/twist4.gdshaderinc"

global uniform float slice_w;
// A loose body's own shift along w (Body4): it is cut where the slice lies that far back.
instance uniform float shift = 0.0;
// Absolute key positions, texel k * n_verts + i, rows of 4096.
uniform sampler2D keys : filter_nearest;
uniform bool keyed;
uniform int n_verts;
uniform int n_stack;
uniform float ws[9];
// The key at each w; -1, -2: the first, last key's centroid (taper ends).
uniform int key_of[9];
uniform vec3 centroid_first;
uniform vec3 centroid_last;
// The fourth direction's two colours, linear (Slide4.ANA, KATA): ochre toward ana, blue toward kata.
const vec3 ANA = vec3(1.0, 0.342, 0.051);
const vec3 KATA = vec3(0.101, 0.38, 1.0);

vec3 key_at(int k, int i, vec3 own) {
	if (k == -1) return centroid_first;
	if (k == -2) return centroid_last;
	if (!keyed) return own;
	int t = k * n_verts + i;
	return texelFetch(keys, ivec2(t % 4096, t / 4096), 0).xyz;
}

// Where a vertex's path through the keys meets the bent slice (w = twist_w where it is), on the first segment it does;
// gone 1 when it never does, held where it comes nearest.
vec3 loft_bent(vec3 own, vec2 src, out float gone) {
	vec3 best = own;
	float near = 1e9;
	gone = 1.0;
	for (int i = 0; i < n_stack - 1; i++) {
		vec3 a = key_at(key_of[i], int(src.x), own);
		vec3 b = key_at(key_of[i + 1], int(src.y), own);
		float ga = twist_w(a) - shift - ws[i];
		float gb = twist_w(b) - shift - ws[i + 1];
		if (ga * gb <= 0.0) {
			// regula falsi on twist_w(mix(a, b, t)) - mix(ws[i], ws[i + 1], t): exact in one step on a level slice
			float t0 = 0.0;
			float t1 = 1.0;
			float t = ga == gb ? 0.0 : ga / (ga - gb);
			for (int j = 0; j < 4; j++) {
				float g = twist_w(mix(a, b, t)) - shift - mix(ws[i], ws[i + 1], t);
				if (g * ga > 0.0) {
					t0 = t;
					ga = g;
				} else {
					t1 = t;
					gb = g;
				}
				t = ga == gb ? t0 : t0 + (t1 - t0) * ga / (ga - gb);
			}
			gone = 0.0;
			return mix(a, b, t);
		}
		if (abs(ga) < near) {
			near = abs(ga);
			best = a;
		}
		if (abs(gb) < near) {
			near = abs(gb);
			best = b;
		}
	}
	return best;
}

// A fragment at place (the cut's own coordinates) is off the bent slice: past the span there, or on a moving loft
// between gone vertices.
bool loft_gone(vec3 place, float gone) {
	if (twist_kind == 0) return false;
	float w = twist_w(place) - shift;
	bool moves = keyed || key_of[0] < 0 || key_of[n_stack - 1] < 0;
	return w < ws[0] || w > ws[n_stack - 1] || (moves && gone > 0.5);
}

// The cut at w (its own, the shift taken off): nothing past the span.
vec3 loft_at(vec3 own, vec2 src, float w) {
	if (w < ws[0] || w > ws[n_stack - 1]) return vec3(0.0);
	int k = 0;
	for (int i = 1; i < n_stack - 1; i++) {
		if (w >= ws[i]) k = i;
	}
	float t = (w - ws[k]) / (ws[k + 1] - ws[k]);
	return mix(key_at(key_of[k], int(src.x), own), key_at(key_of[k + 1], int(src.y), own), t);
}

vec3 loft_cut(vec3 own, vec2 src) {
	if (twist_kind != 0) {
		float gone;
		return loft_bent(own, src, gone);
	}
	return loft_at(own, src, slice_w - shift);
}

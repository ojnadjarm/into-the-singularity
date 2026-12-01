shader_type spatial;
// The loft cut (Loft4): each vertex mixes its two keys about the slice's w; past the span the loft is gone.
render_mode unshaded, cull_disabled;

global uniform float slice_w;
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
uniform vec3 tint = vec3(0.6);

vec3 key_at(int k, int i, vec3 own) {
	if (k == -1) return centroid_first;
	if (k == -2) return centroid_last;
	if (!keyed) return own;
	int t = k * n_verts + i;
	return texelFetch(keys, ivec2(t % 4096, t / 4096), 0).xyz;
}

void vertex() {
	float w = slice_w;
	if (w < ws[0] || w > ws[n_stack - 1]) {
		VERTEX = vec3(0.0);
	} else {
		int k = 0;
		for (int i = 1; i < n_stack - 1; i++) {
			if (w >= ws[i]) k = i;
		}
		float t = (w - ws[k]) / (ws[k + 1] - ws[k]);
		VERTEX = mix(key_at(key_of[k], int(CUSTOM0.x), VERTEX), key_at(key_of[k + 1], int(CUSTOM0.y), VERTEX), t);
	}
}

void fragment() {
	// Unlit view: tone and tint, shaded by facing (flat normal from screen derivatives).
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ALBEDO = tint * UV2.y * (0.3 + 0.7 * abs(n.z));
}

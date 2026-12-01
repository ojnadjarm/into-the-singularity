// The loft cut (Loft4): each vertex mixes its two keys about the slice's w; past the span the loft is gone.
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

vec3 key_at(int k, int i, vec3 own) {
	if (k == -1) return centroid_first;
	if (k == -2) return centroid_last;
	if (!keyed) return own;
	int t = k * n_verts + i;
	return texelFetch(keys, ivec2(t % 4096, t / 4096), 0).xyz;
}

vec3 loft_cut(vec3 own, vec2 src) {
	float w = slice_w;
	if (w < ws[0] || w > ws[n_stack - 1]) return vec3(0.0);
	int k = 0;
	for (int i = 1; i < n_stack - 1; i++) {
		if (w >= ws[i]) k = i;
	}
	float t = (w - ws[k]) / (ws[k + 1] - ws[k]);
	return mix(key_at(key_of[k], int(src.x), own), key_at(key_of[k + 1], int(src.y), own), t);
}

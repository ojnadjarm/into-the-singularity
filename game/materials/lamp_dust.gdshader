shader_type spatial;
// What lies beside the cut, as dust his lamp finds (Lamp4): the loft cut at its nearest whole w, a faint haze with
// motes held to its place, lit by the lamp's distance; thicker where the eye grazes it.
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;

#include "res://addons/fourd/loft_cut.gdshaderinc"

// Where the loft is whole.
uniform vec2 span;
// His lamp's linear colour times its energy; where it is (world).
uniform vec3 light = vec3(0.0);
// How much of its dust the lamp finds (Lamp4.dust): the share of motes lit, and the haze.
uniform float amount = 0.0;
uniform vec3 lamp_at;
// The film's dust colour, linear (film/hall/path/scene.py DUST).
uniform vec3 tint = vec3(0.95, 0.84, 0.66);
uniform float gain = 0.5;
// The glow's share spread as haze; the rest in motes.
uniform float haze = 0.05;
// Motes a metre each way.
uniform float motes = 16.0;

varying vec3 place;

vec3 cut_at(vec3 own, vec2 src, float w) {
	int k = 0;
	for (int i = 1; i < n_stack - 1; i++) {
		if (w >= ws[i]) k = i;
	}
	float t = n_stack > 1 ? (w - ws[k]) / max(ws[k + 1] - ws[k], 1e-6) : 0.0;
	return mix(key_at(key_of[k], int(src.x), own), key_at(key_of[min(k + 1, n_stack - 1)], int(src.y), own), t);
}

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

void vertex() {
	VERTEX = cut_at(VERTEX, CUSTOM0.xy, clamp(slice_w, span.x, span.y));
	place = VERTEX;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float depth = min(1.0 / (abs(dot(n, normalize(VERTEX))) + 0.7), 1.25);
	float d = length((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - lamp_at);
	vec3 q = place * motes;
	vec3 cell = floor(q);
	vec3 h = hash3(cell);
	// one mote a cell, kept off the cell's walls so its dot is never cut
	float r = length(q - cell - 0.25 - 0.5 * h);
	float size = 0.08 + 0.12 * h.z;
	float twinkle = 0.55 + 0.45 * sin(TIME * (0.6 + h.x) + 6.2832 * h.y);
	// the nearer the lamp's w to its span, the more motes are lit
	float mote = (1.0 - smoothstep(0.25 * size, size, r)) * twinkle * step(h.x, amount);
	// under a pixel a mote would shimmer: its mean instead
	float sharp = 1.0 - smoothstep(0.2, 0.7, length(fwidth(q)));
	float m = mix(0.015 * amount, mote, sharp) * 12.0;
	ALBEDO = tint * light * gain * depth / (d * d + 1.0) * (haze * amount + (1.0 - haze) * m);
}

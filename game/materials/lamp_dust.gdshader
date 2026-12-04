shader_type spatial;
// What lies beside the cut, as dust his lamp finds (Lamp4): the loft cut where it is nearest whole, its edges drawn in
// motes on a fine glow, a step's nosing brightest, a few motes on its treads, lit by the lamp's distance, ochre past
// its ana end and blue past its kata end.
render_mode unshaded, blend_add, depth_draw_always, cull_back, fog_disabled, shadows_disabled;

#include "res://addons/fourd/loft_cut.gdshaderinc"

// Where the loft is whole.
uniform vec2 span;
// His lamp's linear colour times its energy; where it is (world).
uniform vec3 light = vec3(0.0);
// How much of its dust the lamp finds (Lamp4.dust): the glow's share and the share of motes lit.
uniform float amount = 0.0;
uniform vec3 lamp_at;
// Other lights that find it (Lamp4.found): where (world), their light by their share of its dust.
uniform int n_found = 0;
uniform vec3 found_at[4];
uniform vec3 found_light[4];
// The film's dust colour, linear (film/hall/path/scene.py DUST).
uniform vec3 tint = vec3(0.95, 0.84, 0.66);
uniform float gain = 0.5;
// How far the dust takes the colour of the end it lies past (ANA, KATA), as the seam's.
uniform float way = 0.4;
// Drawn first into depth only (Lamp4): what the body hides of itself stays hidden.
uniform bool hidden = false;
// How bright an edge, a nosing and a tread's motes are.
uniform float edge = 0.3;
uniform float nosing = 1.0;
uniform float tread = 0.35;
// Motes a metre along an edge; on a tread, a metre each way.
uniform float motes = 30.0;
uniform float tread_motes = 12.0;

varying vec3 place;
// The fragment's place in its triangle (Lamp4: CUSTOM1), its marks, its sides and twice its area (CUSTOM2).
varying vec3 corner;
varying flat float marks;
varying flat vec4 sides;

// The loft cut where it is nearest whole: where the slice meets it, else its first or last whole key; a bend moves it.
vec3 dust_cut(vec3 own, vec2 src) {
	float gone = 0.0;
	vec3 p = twist_kind == 0 ? loft_cut(own, src) : loft_bent(own, src, gone);
	float w = twist_kind == 0 ? slice_w : twist_w(p);
	if (w <= span.x) return key_at(key_of[key_of[0] < 0 ? 1 : 0], int(src.x), own);
	if (w >= span.y) return key_at(key_of[key_of[n_stack - 1] < 0 ? n_stack - 2 : n_stack - 1], int(src.y), own);
	return p;
}

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float twinkle(vec3 h, float time) {
	return 0.55 + 0.45 * sin(time * (0.6 + h.x) + 6.2832 * h.y);
}

void vertex() {
	VERTEX = dust_cut(VERTEX, CUSTOM0.xy);
	place = VERTEX;
	corner = CUSTOM1.xyz;
	marks = CUSTOM1.w;
	sides = CUSTOM2;
}

void fragment() {
	if (hidden) {
		ALBEDO = vec3(0.0);
	} else {
		// derivatives first: below, the flow is not the same across a pixel quad
		vec3 fw = fwidth(corner);
		float fq = length(fwidth(place * tread_motes));
		// on a bent slice, where the loft is whole the body shows, not its dust
		if (twist_kind != 0 && twist_w(place) > span.x && twist_w(place) < span.y) discard;
		int m = int(marks + 0.5);
		float lit = 0.0;
		for (int k = 0; k < 3; k++) {
			int level = (m >> (2 * k)) & 3;
			if (level == 0) continue;
			float b = corner[k];
			// pixels and metres off the edge facing corner k
			float px = b / max(fw[k], 1e-6);
			float off = b * sides.w / max(sides[k], 1e-6);
			// a nosing's line the widest
			float line = 1.0 - smoothstep(0.6, level == 2 ? 2.8 : 1.6, px);
			float halo = exp(-off / 0.025);
			// motes held to their place along the edge, the nearer the lamp's w the more lit
			float s = corner[(k + 1) % 3] * sides[k] * motes;
			float cell = floor(s);
			vec3 h = hash3(vec3(cell, 7.0 * float(k) + 13.0 * sides[k], 31.0 * UV2.x + 5.0 * sides.w));
			float r = 0.005 + 0.008 * h.z;
			vec2 at = vec2((s - cell - 0.15 - 0.7 * h.x) / motes, off - r * (0.3 + 2.5 * h.y * h.y));
			float sharp = 1.0 - smoothstep(0.4, 1.0, fw[k] * sides.w / max(sides[k], 1e-6) / r);
			float mote = (1.0 - smoothstep(0.3 * r, r, length(at))) * twinkle(h, TIME) * step(fract(9.7 * h.z), amount) * sharp;
			lit += (level == 2 ? nosing : edge) * (amount * (2.0 * line + 0.5 * halo) + 6.0 * mote);
		}
		if ((m & 64) != 0) {
			vec3 q = place * tread_motes;
			vec3 cell = floor(q);
			vec3 h = hash3(cell + 101.0);
			// one mote a cell, kept off the cell's walls so its dot is never cut
			float r = length(q - cell - 0.25 - 0.5 * h);
			float size = 0.08 + 0.12 * h.z;
			float mote = (1.0 - smoothstep(0.25 * size, size, r)) * twinkle(h, TIME) * step(h.x, amount);
			// under a pixel a mote would shimmer: its mean instead
			float sharp = 1.0 - smoothstep(0.2, 0.7, fq);
			lit += tread * mix(0.02 * amount, mote, sharp) * 6.0;
		}
		vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float d = length(world - lamp_at);
		vec3 lights = light / (d * d + 1.0);
		for (int k = 0; k < n_found; k++) {
			vec3 to = world - found_at[k];
			lights += found_light[k] / (dot(to, to) + 1.0);
		}
		float w = twist_kind == 0 ? slice_w : twist_w(place);
		// the end's colour as bright as the dust's own
		vec3 end = 2.0 * w > span.x + span.y ? ANA : KATA;
		const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
		ALBEDO = mix(tint, end * dot(tint, LUMA) / dot(end, LUMA), way) * lights * gain * lit;
	}
}

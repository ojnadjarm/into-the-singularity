// The paint: strokes in a surface's own anchor (its uv, its part number). A stroke is a long bar with slanted, bristled
// ends, laid end to end along the wavy tracks of its part's brush, lying over its neighbours by its own rank, with one
// tone, tint, facet and gloss; where none lies the ground shows. Strokes twice as large come in over them as the
// surface goes away, each at its own distance, so a stroke keeps its size on the picture. Rims are one pixel wide.
// Tone and facet show by the light on them: in shadow the strokes lie calm.

// 0: none.
uniform float paint = 1.0;
// Render pixels across a stroke's cell where a pixel is NEAR m of the surface, and its length by its width.
const float STROKE_PX = 19.0;
const float NEAR = 0.006;
const float STROKE_LONG = 2.8;
const float TONE = 0.26;
const float TINT = 0.07;
const float FACET = 0.3;
const float GLOSS = 0.18;
// The ground between strokes, by the base colour.
const float GROUND = 0.8;
// Tones a stop a stroke takes the light in.
const float LIGHT_STEPS = 3.0;
// Light under which the strokes' tones fade.
const float CALM = 0.06;

vec3 hash3(vec2 p, float s) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973) + s * 0.1173);
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// A triangle wave of period 1, -1..1.
vec2 wave(vec2 x) {
	return abs(fract(x) - 0.5) * 4.0 - 1.0;
}

// The top stroke over p (cells of 1, seed s; px: a pixel in cells; from >= 0: only strokes whose own distance has
// come, see painted): its cell, and how much of the pixel it covers.
void top(vec2 p, float s, float px, float from, out vec2 a, out float cover_a) {
	// the brush's tracks: rows side by side, each a little wavy, its strokes end to end at their own places
	p.y += 0.22 * wave(vec2(p.x * 0.23 + s * 0.37)).x;
	float row = floor(p.y);
	float along = fract(row * 0.7548777 + s * 0.3183);
	float i = floor(p.x - along - 0.5);
	float ra = -1.0;
	cover_a = 0.0;
	a = vec2(i, row);
	// a stroke reaches under 0.8 along its track from its centre: the two cells about p hold all that can cover it
	for (int x = 0; x <= 1; x++) {
		vec2 g = vec2(i + float(x), row);
		vec3 h = hash3(g, s);
		vec2 v = p - g - vec2(along + 0.3 + 0.4 * h.x, 0.5);
		// a brush mark: long or short, its two ends slanted and ragged by the bristles, some thinner than the track
		vec2 rag = wave(v.y * vec2(3.0, 7.5) + h.z * vec2(8.0, 14.0));
		v.x += (0.9 * h.y - 0.45) * v.y + 0.1 * rag.x + 0.05 * rag.y;
		vec2 bar = abs(v) - vec2(0.2 + 0.4 * fract(h.z * 31.3), 0.34 + 0.3 * fract(h.z * 57.1));
		float cover = clamp(0.5 - max(bar.x, bar.y) / px, 0.0, 1.0);
		if (from >= 0.0) {
			float at = 0.12 + 0.76 * fract(h.z * 91.7);
			cover *= smoothstep(at - 0.05, at + 0.05, from);
		}
		bool over = cover > 0.0 && h.z > ra;
		ra = over ? h.z : ra;
		a = over ? g : a;
		cover_a = over ? cover : cover_a;
	}
}

// What the stroke of cell g decided (cells of size m, seed s): its colour over base; its facet's lean and gloss; its
// tone (-1..1) and its h for the light.
void stroke(vec2 g, float size, float s, vec3 base, out vec3 col, out vec3 lean, out vec2 lit) {
	vec3 h = hash3(g, s + 7.0);
	col = base;
	if (band_a.z > 0.0) {
		// both layers off two warped waves, read once at the stroke
		vec2 x = (g + h.xy) * size * scale_a.xy * 0.41;
		vec2 v = 0.5 + 0.25 * (wave(x + 0.32 * wave(x.yx * 0.73 + vec2(0.0, 0.3))) + wave(x.yx * 1.31 + 0.32 * wave(x * 0.57 + vec2(0.65, 0.37))));
		col = mix(col, layer_a, band_a.z * smoothstep(band_a.x, band_a.y, v.x));
		col = mix(col, layer_b, band_b.z * smoothstep(band_b.x, band_b.y, v.y));
	}
	col *= mix(vec3(1.0 - TINT, 1.0, 1.0 + TINT), vec3(1.0 + TINT, 1.0, 1.0 - TINT), h.y);
	lean = vec3(fract(h.xy * 61.7) - 0.5, h.z - 0.5) * paint;
	// most strokes near the tone, a few well off it
	float t = 2.0 * h.x - 1.0;
	lit = vec2(paint * t * (0.5 + t * t), fract(h.z * 23.3));
}

// The paint at anchor q (along the part's brush) of part s over base: colour, the facet's lean along the anchor's
// axes and gloss, and for the light the large and the small stroke at the pixel (tone and h of each, the large one's
// share).
void painted(vec2 q, float s, vec3 base, out vec3 col, out vec3 lean, out vec4 two, out float first) {
	q.x /= STROKE_LONG;
	vec2 dx = dFdx(q);
	vec2 dy = dFdy(q);
	// anchor a pixel: nearer its short side than its long one on a surface seen edge on, never under 0.15 of the long
	float major = max(length(dx), length(dy));
	float minor = abs(dx.x * dy.y - dx.y * dy.x) / max(major, 1e-9);
	float px = max(max(pow(minor, 0.7) * pow(major, 0.3), 0.15 * major), 1e-6);
	// a stroke's cell: STROKE_PX pixels where a pixel is NEAR of anchor, some larger on the picture nearer, smaller farther
	float lod = log2(STROKE_PX * pow(px, 0.85) * pow(NEAR, 0.15));
	float level = floor(lod);
	float size = exp2(level);
	vec2 a;
	vec3 c;
	vec3 l;
	vec2 t;
	float large;
	float small = 0.0;
	top(q / (2.0 * size), s + level + 1.0, px / (2.0 * size), lod - level, a, large);
	col = vec3(0.0);
	lean = vec3(0.0);
	two = vec4(0.0);
	if (large > 0.0) {
		stroke(a, 2.0 * size, s + level + 1.0, base, c, l, t);
		two.xy = t;
		col += large * c;
		lean += large * l;
	}
	if (large < 1.0) {
		top(q / size, s + level, px / size, -1.0, a, small);
		// the small ones leave for the ground as the last large ones come
		small *= (1.0 - large) * (1.0 - smoothstep(0.88, 1.0, lod - level));
		if (small > 0.0) {
			stroke(a, size, s + level, base, c, l, t);
			two.zw = t;
			col += small * c;
			lean += small * l;
		}
		col += (1.0 - large - small) * GROUND * base;
	}
	first = large / max(large + small, 1e-4);
}

// Light e as one stroke of tone t takes it: toward one of LIGHT_STEPS tones a stop, which one by the stroke's own h.
float decided(float e, vec2 t) {
	if (e <= 0.0) return 0.0;
	float x = log2(e) * LIGHT_STEPS + t.y;
	return exp2((floor(x) + smoothstep(0.25, 0.75, fract(x)) - t.y) / LIGHT_STEPS) * (1.0 + TONE * t.x * e / (e + CALM));
}

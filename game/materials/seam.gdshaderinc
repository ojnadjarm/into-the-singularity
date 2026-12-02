// The seam: how a loft leaves the slice at a square end (a taper end, a root, thins to its tip). For SEAM_REACH of w past the
// end it is drawn held at its end shape; a lit line crosses it corner to corner (ochre at the ana end, blue at the
// kata end), whole stone before it; behind it the surface is loose strokes, each gone at its own number and thinner
// as it goes. On a bent slice the line lies where the bend leaves the body. Only discard: no alpha, no screen pass.

// 0: none.
uniform float seam = 1.0;
// The loft's box over all its keys (Loft4.build).
uniform vec3 box_at;
uniform vec3 box_size;
// The w over which the line crosses the body, and over which the strokes behind it go.
const float SEAM_SWEEP = 0.14;
const float SEAM_PEEL = 0.15;
const float SEAM_REACH = SEAM_SWEEP + SEAM_PEEL;
// The way the line crosses at the ana end; back at the kata end.
const vec3 SEAM_WAY = vec3(0.7, 0.42, 0.58);
// The line's width in drawn pixels, its light.
const float SEAM_PX = 1.7;
const float SEAM_LIGHT = 1.0;
// A stroke's own light of the end's colour as it goes.
const float SEAM_EMBER = 0.035;
// m across a loose stroke.
const float SEAM_STROKE = 0.11;
const float SEAM_GONE = 1e3;

// The loft's end (ana or kata) is square: one shape held up to it, no taper and nothing still thinning or moving.
bool seam_square(bool ana) {
	int a = key_of[ana ? n_stack - 1 : 0];
	return a >= 0 && (!keyed || a == key_of[ana ? n_stack - 2 : 1]);
}

// The level cut, held at a square end's shape for SEAM_REACH past it; a shadow has none.
vec3 seam_cut(vec3 own, vec2 src, bool shadow) {
	float w = slice_w - shift;
	float lo = ws[0];
	float hi = ws[n_stack - 1];
	if (seam > 0.0 && !shadow) {
		if (w > hi && w < hi + SEAM_REACH && seam_square(true)) w = hi;
		if (w < lo && w > lo - SEAM_REACH && seam_square(false)) w = lo;
	}
	return loft_at(own, src, w);
}

// How far past the seam's line the body is at a place, in w: under 0 whole, the line just under 0, over 0 loose strokes,
// SEAM_GONE nothing; end: 1 the ana end, -1 the kata end.
float seam_over(vec3 at, float off, out float end) {
	bool level = twist_kind == 0;
	float w = (level ? slice_w : twist_w(at)) - shift;
	float lo = ws[0];
	float hi = ws[n_stack - 1];
	end = w - lo > hi - w ? 1.0 : -1.0;
	float past = end > 0.0 ? w - hi : lo - w;
	bool square = seam_square(end > 0.0);
	if (level) {
		if (past <= 0.0) return -SEAM_GONE;
		float g = dot(at - box_at, SEAM_WAY) / max(dot(box_size, SEAM_WAY), 1e-3);
		return past - SEAM_SWEEP * clamp(end > 0.0 ? g : 1.0 - g, 0.0, 1.0);
	}
	bool moves = keyed || key_of[0] < 0 || key_of[n_stack - 1] < 0;
	if (moves && off > 0.5) return SEAM_GONE;
	if (!square || seam <= 0.0) return past > 0.0 ? SEAM_GONE : -SEAM_GONE;
	return past > 0.0 && moves ? SEAM_GONE : past;
}

// How much is left (0: none) of the loose stroke of part s over anchor q, x (0..1) of the way gone: the paint's tracks
// at SEAM_STROKE, each stroke there while its own number is over x, thinner as it goes.
float seam_stays(vec2 q, float s, float x) {
	vec2 p = q / SEAM_STROKE;
	p.x /= STROKE_LONG;
	p.y += 0.22 * wave(vec2(p.x * 0.23 + s * 0.37)).x;
	float row = floor(p.y);
	float along = fract(row * 0.7548777 + s * 0.3183);
	float i = floor(p.x - along - 0.5);
	for (int k = 0; k <= 1; k++) {
		vec2 g = vec2(i + float(k), row);
		vec3 h = hash3(g, s + 53.0);
		float life = 1.0 - x / (0.12 + 0.88 * h.x);
		if (life <= 0.0) continue;
		vec2 v = p - g - vec2(along + 0.3 + 0.4 * h.y, 0.5);
		vec2 rag = wave(v.y * vec2(3.0, 7.5) + h.z * vec2(8.0, 14.0));
		v.x += (0.9 * h.y - 0.45) * v.y + 0.1 * rag.x + 0.05 * rag.y;
		vec2 bar = abs(v) - vec2(0.3 + 0.35 * fract(h.z * 31.3), (0.3 + 0.18 * fract(h.z * 57.1)) * smoothstep(0.0, 0.5, life));
		if (max(bar.x, bar.y) < 0.0) return life;
	}
	return 0.0;
}

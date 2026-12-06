// The loft cut, lit: the film's material colour by tone, painted in strokes (paint.gdshaderinc) and drawn on
// (marks.gdshaderinc), flat faces; past a square end it leaves behind its seam (seam.gdshaderinc).
render_mode cull_disabled;

#include "res://addons/fourd/loft_cut.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.1);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float emission = 0.0;
// A layer: its colour over the base where noise at place * scale passes lo..hi, by amount (0: none).
uniform vec3 layer_a : source_color;
uniform vec3 scale_a = vec3(1.0);
uniform vec3 band_a = vec3(0.0);
uniform vec3 layer_b : source_color;
uniform vec3 scale_b = vec3(1.0);
uniform vec3 band_b = vec3(0.0);
// The rig's lamps' light baked at each vertex (CUSTOM2: their light's vector, their mean energy; film/hall/export.py
// bake) and their linear colour: one more lamp as light() takes one.
// T2367: the rock past a room's w (Look4's "dark"): on a bent slice it ends on a clean line where the slice leaves it
// and is drawn as the depth it stands under the slice, a line each PIT.x of w and a strong one each PIT.y, in the
// end's colour, gone PIT_DEEP of w down, and its mouth glows PIT_MOUTH m in from the line: a pit charted, not strokes
// peeled over metres of a shallow bowl. Its faces are
// drawn PIT_IN m inside its box: clear of the bent rooms' stones, which stand as far off their wall as the box does
// (film/hall/rooms/bent.py's OUT + PROUD) and showed through it in patches.
// T2373: a face of it is no plate: the pit goes on past it as a shaft of the box's other two sides, its walls charted
// in the same lines (a finer one each PIT_FINE of w) where his sight meets them, dimmer by PIT_FAR.x m down it, with
// PIT_FAR.y of their own light, black where it meets none; the face's own lines stay where the wall is under PIT_FACE m
// behind it.
uniform float pit = 0.0;
const float PIT_IN = 0.03;
const vec2 PIT = vec2(0.05, 0.25);
const float PIT_FINE = 0.0125;
const float PIT_DEEP = 0.9;
const vec3 PIT_LIGHT = vec3(0.1, 0.5, 0.16);
const float PIT_MOUTH = 0.22;
const vec2 PIT_FAR = vec2(5.0, 0.012);
const float PIT_FACE = 1.2;
uniform bool baked = false;
uniform vec3 lamp = vec3(0.0);

varying vec3 place;
varying float gone;
varying flat float part;
// The part's brush direction.
varying flat vec2 brush;
// The large and the small stroke at the pixel, for light(): tone and h of each, the large one's share (under 0: unpainted).
varying vec4 pair;
varying float share;
// The baked lamps' vector in view space and their mean energy.
varying vec4 lamps;
// The joints: the triangle's first corner (its planes' texels in marks.gdshaderinc); a rod's own width's share of its
// drawn one.
varying flat int tri;
varying float thin;

#include "res://materials/paint.gdshaderinc"
#include "res://materials/marks.gdshaderinc"
#include "res://materials/seam.gdshaderinc"

void vertex() {
	tri = VERTEX_ID;
	float g = 0.0;
	VERTEX = twist_kind == 0 ? seam_cut(VERTEX, CUSTOM0.xy, IN_SHADOW_PASS) : loft_bent(VERTEX, CUSTOM0.xy, g);
	thin = 1.0;
	if (marked == 2 && CUSTOM3.w > 0.0 && marks > 0.0) VERTEX = rod_wide(VERTEX, CUSTOM3.xyz, MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE, thin);
	if (pit > 0.0) VERTEX -= sign(VERTEX - box_at - 0.5 * box_size) * PIT_IN;
	place = VERTEX;
	gone = g;
	part = CUSTOM1.x;
	// along the anchor's first axis, a part a little off it
	float turn = 0.9 * fract(part * 0.61803) - 0.45;
	brush = vec2(cos(turn), sin(turn));
	lamps = baked ? vec4((MODELVIEW_MATRIX * vec4(CUSTOM2.xyz, 0.0)).xyz, CUSTOM2.w) : vec4(0.0);
}

// The w lines' light where the rock stands deep (w) under the slice: lines too near each other for the pixel fade out
// (no moire far down a steep bowl).
float pit_lines(float deep) {
	vec3 f = deep / vec3(PIT_FINE, PIT);
	vec3 px = fwidth(f);
	vec3 on = (1.0 - smoothstep(vec3(0.0), 1.5 * px, abs(fract(f + 0.5) - 0.5))) * (1.0 - smoothstep(vec3(0.25), vec3(0.6), px));
	return dot(on, vec3(0.4 * PIT_LIGHT.x, PIT_LIGHT.xy)) * exp(-deep / PIT_DEEP);
}

// A light's specular a unit of it from l (toward the light).
vec3 gloss(vec3 n, vec3 v, vec3 l, float r, vec3 albedo_, float metal_) {
	vec3 h = normalize(v + l);
	float a = r * r;
	float d = dot(n, h) * dot(n, h) * (a * a - 1.0) + 1.0;
	return mix(vec3(0.04), albedo_, metal_) * a * a / (4.0 * PI * d * d);
}

void fragment() {
	float end;
	float over = seam_over(place, gone, end);
	float line = SEAM_PX * length(vec2(dFdx(over), dFdy(over)));
#ifdef SEAM
	if (over > (pit > 0.0 && twist_kind != 0 ? 0.0 : SEAM_PEEL)) discard;
#endif
	// first, so only its one factor lives through the paint
	float drawn_on = 1.0;
	bool bare = false;
	float mpp = metres_a_pixel(VERTEX.z, PROJECTION_MATRIX, VIEWPORT_SIZE);
	if (marked == 1 && marks > 0.0 && mpp < FADE.y) {
		float d = edge_px(tri, place);
		if (d < BITE_PX && over <= -SEAM_SWEEP) bare = d < bite(place, mpp);
		drawn_on = joints(d, place, mpp);
	}
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n = dot(n, VERTEX) > 0.0 ? -n : n;
	vec3 c = albedo;
	vec3 lean = vec3(0.0);
	pair = vec4(0.0);
	share = -1.0;
	// the anchor: its uv, or without one the face's own two axes of place
	vec2 q = UV;
	float s = part;
	if (fwidth(UV.x) + fwidth(UV.y) == 0.0) {
		vec3 m = abs(cross(dFdx(place), dFdy(place))) * vec3(1.0, 1.01, 1.02);
		q = m.z >= m.x && m.z >= m.y ? place.xy : (m.y >= m.x ? place.xz : place.yz);
		s += m.z >= m.x && m.z >= m.y ? 3.0 : (m.y >= m.x ? 2.0 : 1.0);
	}
	q = vec2(dot(q, brush), dot(q, vec2(-brush.y, brush.x)));
	float left = over > 0.0 ? seam_stays(q, s, over / SEAM_PEEL) : 1.0;
#ifdef SEAM
	if (left <= 0.0) discard;
#endif
	if (paint > 0.0) {
		painted(q, s, albedo, c, lean, pair, share);
		// the anchor's axes on the face, in view space
		vec2 qx = dFdx(q);
		vec2 qy = dFdy(q);
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		float det = qx.x * qy.y - qx.y * qy.x;
		if (abs(det) > 0.0) {
			vec3 tu = normalize((px * qy.y - py * qx.y) / det);
			vec3 tv = normalize((py * qx.x - px * qy.x) / det);
			n = normalize(n + FACET * (lean.x * tu + lean.y * tv));
		}
	}
	c *= drawn_on;
	NORMAL = n;
	ALBEDO = c * UV2.y;
	ROUGHNESS = clamp(rough + GLOSS * lean.z, 0.05, 1.0);
	METALLIC = metal;
	EMISSION = albedo * emission + SEAM_EMBER * (1.0 - left) * (1.0 - left) * (end > 0.0 ? ANA : KATA);
	if (pit > 0.0 && twist_kind != 0 && over <= 0.0) {
		// m in from the line along the face
		float in_m = -over * mpp / max(length(vec2(dFdx(over), dFdy(over))), 1e-6);
		// his sight carried on past the face to the shaft's wall
		vec3 ray = normalize(place - (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz);
		vec3 face = abs(cross(dFdx(place), dFdy(place)));
		vec3 far = (box_at + PIT_IN + step(0.0, ray) * (box_size - 2.0 * PIT_IN) - place) / (ray + vec3(1e-6));
		float m = face.x >= face.y && face.x >= face.z ? min(far.y, far.z) : (face.y >= face.z ? min(far.x, far.z) : min(far.x, far.y));
		float e;
		float wall = (pit_lines(max(-seam_over(place + ray * m, gone, e), 0.0)) + PIT_FAR.y) * exp(-m / PIT_FAR.x);
		EMISSION += pit * (end > 0.0 ? ANA : KATA) * (pit_lines(-over) * exp(-m / PIT_FACE) + wall + PIT_LIGHT.z * exp(-in_m / PIT_MOUTH));
	}
	if (bare) {
		// the dark ground the brush left bare: a hole there would cost a room 5 ms
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = vec3(0.0);
	} else if (over <= 0.0 && over > -line) {
		// the seam's line: its own light and no other
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		EMISSION = SEAM_LIGHT * (end > 0.0 ? ANA : KATA);
	} else if (baked) {
		// the baked lamps as light() takes a lamp: e its light here, the strokes' decided tone of it
		float e = max(dot(n, lamps.xyz), 0.0) / max(lamps.w, 1e-6);
		if (e > 0.0) {
			if (share >= 0.0) e = decided(e, share > 0.5 ? pair.xy : pair.zw);
			vec3 c = e * lamps.w * lamp;
			EMISSION += c * ALBEDO * (1.0 - METALLIC) + c * PI * gloss(n, VIEW, normalize(lamps.xyz), ROUGHNESS, ALBEDO, METALLIC);
		}
	}
}

// Each light as the strokes take it: every stroke one decided tone of it.
void light() {
	float e = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	if (share >= 0.0) e = decided(e, share > 0.5 ? pair.xy : pair.zw);
	// a rod widened past its own width takes only its own share of the light
	e *= sqrt(thin);
	DIFFUSE_LIGHT += e * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += e * LIGHT_COLOR * gloss(NORMAL, VIEW, LIGHT, ROUGHNESS, ALBEDO, METALLIC);
}

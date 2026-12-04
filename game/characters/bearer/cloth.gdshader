shader_type spatial;
// The bearer's hood and mantle: coarse dark wool, its weave as relief, its folds' depth from COLOR.g, both sides drawn.
render_mode cull_disabled;
#ifdef PHASE
#include "res://characters/bearer/phase.gdshaderinc"
uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.42);
varying vec2 phase;
varying vec3 at;
#ifdef EVENT
varying float heat;
#endif
#endif
#include "res://characters/bearer/rig.gdshaderinc"

void vertex() {
#ifdef PHASE
	at = VERTEX;
#endif
#ifdef SHARDS
	phase = shard(VERTEX, UV2);
#endif
#ifdef EVENT
	heat = shift(vec3(UV2.x, COLOR.a * 2.4, UV2.y - 1.0), VERTEX, NORMAL);
#endif
	rig(VERTEX, NORMAL, 1.0);
}

uniform sampler2D stone_orh : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.105, 0.1, 0.098);
uniform float threads = 260.0;
uniform float relief = 0.5;

float weave(vec2 q) {
	vec2 c = floor(q);
	vec2 f = fract(q) - 0.5;
	bool over = mod(c.x + c.y, 2.0) < 1.0;
	return over ? cos(f.x * 3.14159) * (0.6 + 0.4 * cos(f.y * 6.28318)) : cos(f.y * 3.14159) * (0.6 + 0.4 * cos(f.x * 6.28318));
}

void fragment() {
#ifdef ECHOES
	vec3 dr = drift(at);
	float away = gone(dr, 0.0, texture(stone_orh, at.xy * 1.6 + at.z).b);
	if (away > 0.5) {
		discard;
	}
#endif
#ifdef POCKETS
	float wall = pocket(at);
	if (wall < 0.0) {
		discard;
	}
#endif
	vec3 n0 = NORMAL;
	vec2 q = UV * threads;
	float fine = 1.0 - smoothstep(0.25, 0.7, max(fwidth(q.x), fwidth(q.y)));
	float h = weave(q);
	vec2 d = vec2(weave(q + vec2(0.08, 0.0)) - h, weave(q + vec2(0.0, 0.08)) - h) / 0.08;
	vec3 m = NORMAL;
	vec2 qx = dFdx(UV);
	vec2 qy = dFdy(UV);
	float det = qx.x * qy.y - qx.y * qy.x;
	vec3 worn = texture(stone_orh, UV * 1.7).rgb;
	if (abs(det) > 0.0 && fine > 0.0) {
		vec3 tu = normalize((dFdx(VERTEX) * qy.y - dFdy(VERTEX) * qx.y) / det);
		vec3 tv = normalize((dFdy(VERTEX) * qx.x - dFdx(VERTEX) * qy.x) / det);
		m = normalize(m - fine * relief * 0.35 * (d.x * tu + d.y * tv));
	}
	NORMAL = m;
	float open = COLOR.g;
	float rim = pow(1.0 - abs(dot(m, normalize(VIEW))), 3.0);
	ALBEDO = tint * mix(0.18, 1.0, open * open) * (1.0 + 1.4 * COLOR.b) * (0.6 + 0.8 * worn.b) * (1.0 + 0.25 * fine * h) * (1.0 + 1.2 * rim);
	ROUGHNESS = 0.95;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
#ifdef ECHOES
	EMISSION = glow * (tear_light(dr, 0.0, away) + 2.5 * burst * burst * rim);
#endif
#ifdef EVENT
	EMISSION = glow * 0.04 * heat;
#endif
#ifdef SHARDS
	EMISSION = glow * 1.2 * shard_edge(phase);
#endif
#ifdef POCKETS
	EMISSION = glow * 0.5 * smoothstep(0.006, 0.0, wall);
#endif
	// the dark inside his hood takes none
	EMISSION += rig_rim_light(n0, VIEW, INV_VIEW_MATRIX) * step(0.001, tint.r) * (0.6 + 0.8 * worn.b);
}

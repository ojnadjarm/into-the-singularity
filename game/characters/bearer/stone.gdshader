shader_type spatial;
// The bearer's stone: the rooms' rock by its own three sides, darker; COLOR: r his light on a cut's face (deeper in, more), g how open the point is, b how proud an edge.
#ifdef PHASE
render_mode cull_disabled;
#include "res://characters/bearer/phase.gdshaderinc"
varying vec2 phase;
#endif
#ifdef EVENT
varying float heat;
#endif
#include "res://characters/bearer/rig.gdshaderinc"

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.27, 0.275, 0.295);
uniform float tile = 0.8;
uniform float relief = 0.9;
uniform vec3 glow : source_color = vec3(1.0, 0.56, 0.22);
uniform float strength = 0.3;
// T2321: his wisps' own light, and its colour (T2630: a spectre's pale cold light)
const vec3 ASH = vec3(0.4, 0.54, 0.8);
const float WISP_LIGHT = 1.0;
// T2630: m (his) down from which he is light more than stone, m where he is all light, its strength
const vec3 SPECTRE = vec3(1.0, 0.2, 1.4);

varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX / tile;
	face = NORMAL;
#ifdef SHARDS
	phase = shard(VERTEX, UV2);
#endif
#ifdef EVENT
	heat = shift(vec3(UV2.x, COLOR.a * 2.4, UV2.y - 1.0), VERTEX, NORMAL);
#endif
	rig(VERTEX, NORMAL, 0.0);
}

void fragment() {
	vec3 wisp = rig_wisp(at * tile, FRAGCOORD.xy);
	if (wisp.x < 0.5) {
		discard;
	}
#ifdef ECHOES
	vec3 d = drift(at * tile);
	float away = gone(d, 0.0, texture(stone_albedo, at.xy * 1.6 + at.z).g * 2.0);
	if (away > 0.5) {
		discard;
	}
	float torn = tear_light(d, 0.0, away);
#endif
#ifdef POCKETS
	float wall = pocket(at * tile);
	if (wall < 0.0) {
		discard;
	}
#endif
#ifdef PHASE
	// his hollow seen through a cut: his light
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.0);
		float veins = smoothstep(0.3, 0.7, texture(stone_albedo, at.xz * 3.0 + at.y).g * 2.0);
		EMISSION = glow * strength * (0.12 + 0.5 * veins);
#ifdef EVENT
		EMISSION = glow * strength * (0.1 + veins * veins) * (0.4 + 2.0 * heat);
#endif
#ifdef ECHOES
		EMISSION = glow * strength * (0.03 + veins * veins) * (0.6 + 0.8 * clamp(abs(slide) + burst, 0.0, 1.0) + torn);
#endif
	} else {
#endif
	vec3 n0 = NORMAL;
	vec3 n = normalize(face);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 rock = texture(stone_albedo, at.zy).rgb * w.x + texture(stone_albedo, at.xz).rgb * w.y + texture(stone_albedo, at.xy).rgb * w.z;
	vec2 nx = texture(stone_normal, at.zy).rg * 2.0 - 1.0;
	vec2 ny = texture(stone_normal, at.xz).rg * 2.0 - 1.0;
	vec2 nz = texture(stone_normal, at.xy).rg * 2.0 - 1.0;
	n = normalize(n + relief * (w.x * vec3(0.0, nx.y, nx.x) + w.y * vec3(ny.x, 0.0, ny.y) + w.z * vec3(nz.x, nz.y, 0.0)));
	// a posed point, a turned chunk keep their own normal, the rock's relief on it
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * (n - normalize(face))));
	float open = COLOR.g;
	float wear = COLOR.b;
	float grey = dot(rock, vec3(0.2126, 0.7152, 0.0722)) * 2.0;
	ALBEDO = tint * mix(vec3(grey), rock * 2.0, 0.4) * mix(0.5, 1.0, open) * (1.0 + 0.9 * wear) ;
	ROUGHNESS = clamp(0.9 - 0.25 * wear, 0.3, 1.0);
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
	float k = COLOR.r;
#ifdef SHARDS
	// a sawn face: dark stone, his light in its veins
	ALBEDO *= 1.0 - 0.6 * k;
	k *= 0.75 + 0.6 * smoothstep(0.35, 0.65, texture(stone_albedo, at.xz * 2.0).g * 2.0);
#endif
	EMISSION = glow * strength * 0.7 * k * k * k * (0.4 + 1.2 * grey);
#ifdef ECHOES
	EMISSION += glow * (torn + 2.5 * burst * burst * pow(1.0 - abs(dot(NORMAL, normalize(VIEW))), 2.0));
#endif
#ifdef EVENT
	// a sawn face: dark crust, his light deeper in, hotter the farther out
	ALBEDO *= 1.0 - 0.6 * k;
	EMISSION = glow * k * k * (0.06 + 1.1 * heat * heat) * (0.3 + 1.4 * grey) + glow * 0.03 * heat;
#endif
#ifdef SHARDS
	EMISSION += glow * 1.6 * shard_edge(phase);
#endif
#ifdef POCKETS
	EMISSION += glow * 0.5 * smoothstep(0.006, 0.0, wall);
#endif
	EMISSION += rig_rim_light(n0, VIEW, INV_VIEW_MATRIX) * mix(0.5, 1.0, open) * (0.7 + 0.6 * grey);
#ifdef PHASE
	}
#endif
	// a wisp goes dark toward its last threads, the sky's light on them, his own in its torn edge
	ALBEDO *= 1.0 - 0.6 * wisp.y;
	EMISSION = EMISSION * (1.0 - 0.6 * wisp.y) + rig_rim * 2.5 * wisp.y * wisp.y + glow * strength * 0.9 * wisp.z * wisp.z;
	// T2321: a pale ash light in threads down each wisp, brightest at its edge to the eye, so it stands off a dark floor; torn by the threads, never a sheet
	float side = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float thread = smoothstep(0.2, 0.9, 0.5 + 0.35 * sin(atan(at.x, at.z) * 37.0 + at.y * 6.0) + 0.25 * sin(atan(at.x, at.z) * 91.0 - at.y * 11.0));
	EMISSION += (ASH * (0.25 + side) * thread + glow * strength * 1.6 * side * wisp.z) * wisp.y * WISP_LIGHT;
	// T2630: the lower he goes the more he is light, not stone: a spectre fading into his own glow
	float dn = smoothstep(SPECTRE.x, SPECTRE.y, at.y * tile);
	ALBEDO *= 1.0 - 0.8 * dn;
	EMISSION += ASH * SPECTRE.z * dn * (0.3 + side) * (0.7 + 0.3 * thread);
}

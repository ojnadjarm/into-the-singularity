shader_type spatial;
// The loft cut, lit: the film's material colour by tone, two noise layers, flat faces.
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

varying vec3 place;
varying float gone;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	float g = 0.0;
	VERTEX = twist_kind == 0 ? loft_cut(VERTEX, CUSTOM0.xy) : loft_bent(VERTEX, CUSTOM0.xy, g);
	place = VERTEX;
	gone = g;
}

void fragment() {
	if (loft_gone(place, gone)) discard;
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(n, VERTEX) > 0.0 ? -n : n;
	vec3 c = albedo;
	if (band_a.z > 0.0) c = mix(c, layer_a, band_a.z * smoothstep(band_a.x, band_a.y, noise(place * scale_a)));
	if (band_b.z > 0.0) c = mix(c, layer_b, band_b.z * smoothstep(band_b.x, band_b.y, noise(place * scale_b)));
	ALBEDO = c * UV2.y;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = albedo * emission;
}

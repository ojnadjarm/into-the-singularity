shader_type spatial;
// The tet cut (Tet4), lit as the look's materials (loft_lit's uniforms, Look4.MATERIALS): flat faces, the noise layers
// held to the body's own 4D frame, so a turned body's grain turns with it.
render_mode cull_disabled, skip_vertex_transform;

#include "res://addons/fourd/tet_cut.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.1);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float emission = 0.0;
uniform vec3 layer_a : source_color;
uniform vec3 scale_a = vec3(1.0);
uniform vec3 band_a = vec3(0.0);
uniform vec3 layer_b : source_color;
uniform vec3 scale_b = vec3(1.0);
uniform vec3 band_b = vec3(0.0);

varying vec3 grain;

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
	vec4 own;
	VERTEX = tet_cut(MODEL_MATRIX, INSTANCE_CUSTOM, VERTEX_ID, VIEW_MATRIX, own);
	// w folded into x and y: a place in the body's 4D frame keeps its grain wherever the cut finds it
	grain = own.xyz + vec3(0.37, -0.61, 0.0) * own.w;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(n, VERTEX) > 0.0 ? -n : n;
	vec3 c = albedo;
	if (band_a.z > 0.0) c = mix(c, layer_a, band_a.z * smoothstep(band_a.x, band_a.y, noise(grain * scale_a)));
	if (band_b.z > 0.0) c = mix(c, layer_b, band_b.z * smoothstep(band_b.x, band_b.y, noise(grain * scale_b)));
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = albedo * emission;
}

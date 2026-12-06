shader_type spatial;
// The tet cut (Tet4) in the rendered look (T2362): the stone's own maps laid in the body's 4D frame (a turned body's rock turns with it), their relief on its
// flat faces, lit as the stone is (loft_render: the fill from one side, pooled, the soft key).
render_mode cull_disabled, skip_vertex_transform;

#include "res://addons/fourd/tet_cut.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.1);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_orh : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 1.3;
uniform float relief = 1.0;
uniform float grain_k = 1.0;
uniform float damp = 0.4;
uniform float hue = 0.15;
uniform vec3 fill_from = vec3(0.0, 1.0, 0.0);
uniform float fill_under = 0.3;
uniform vec3 soft_from = vec3(0.0, 1.0, 0.0);
uniform vec3 soft : source_color = vec3(0.0);
uniform float soft_light = 0.0;
uniform vec4 pool = vec4(0.0, 0.0, 0.0, 1.0);
uniform float pool_under = 1.0;
uniform float face_under = 1.0;
uniform vec3 rim : source_color = vec3(0.0);

varying vec3 grain;

void vertex() {
	vec4 own;
	VERTEX = tet_cut(MODEL_MATRIX, INSTANCE_CUSTOM, VERTEX_ID, VIEW_MATRIX, own);
	grain = own.xyz + vec3(0.37, -0.61, 0.0) * own.w;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n = dot(n, VERTEX) > 0.0 ? -n : n;
	// the face's own two axes of the body's frame
	vec3 m = abs(cross(dFdx(grain), dFdy(grain))) * vec3(1.0, 1.01, 1.02);
	vec2 q = m.z >= m.x && m.z >= m.y ? grain.xy : (m.y >= m.x ? grain.xz : grain.yz);
	vec2 t = q / tile + (m.z >= m.x && m.z >= m.y ? 0.0 : (m.y >= m.x ? 0.37 : 0.71));
	vec3 orh = texture(stone_orh, t).rgb;
	vec3 nt = texture(stone_normal, t).rgb * 2.0 - 1.0;
	vec3 rock = texture(stone_albedo, t).rgb * 2.0;
	rock = mix(vec3(dot(rock, vec3(0.2126, 0.7152, 0.0722))), rock, hue);
	vec3 c = albedo * mix(vec3(1.0), rock, grain_k);
	float r = clamp(rough + grain_k * (orh.g - 0.8), 0.05, 1.0);
	float ao = mix(1.0, orh.r, grain_k);
	if (damp > 0.0) {
		float wet = smoothstep(0.52, 0.68, texture(stone_orh, grain.xy * 0.13 + grain.z * vec2(0.031, 0.047)).b + 0.25 * (0.5 - orh.b)) * damp;
		c *= 1.0 - 0.5 * wet;
		r = mix(r, 0.3, wet);
	}
	vec2 qx = dFdx(q);
	vec2 qy = dFdy(q);
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	float det = qx.x * qy.y - qx.y * qy.x;
	if (abs(det) > 0.0) {
		vec3 tu = normalize((px * qy.y - py * qx.y) / det);
		vec3 tv = normalize((py * qx.x - px * qy.x) / det);
		n = normalize(n + relief * (nt.x * tu + nt.y * tv));
	}
	NORMAL = n;
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = metal;
	vec3 nw = mat3(INV_VIEW_MATRIX) * n;
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 off = (wp - pool.xyz) / pool.w;
	float pooled = mix(pool_under, 1.0, exp(-dot(off, off)));
	AO = ao * pooled * mix(fill_under, 1.0, 0.5 + 0.5 * dot(nw, fill_from)) * mix(1.0, face_under, max(-nw.y, 0.0));
	AO_LIGHT_AFFECT = 0.6 * (1.0 - ao) / max(1.0 - AO, 1e-4);
	EMISSION = soft * soft_light * pooled * max(dot(nw, soft_from), 0.0) * mix(1.0, ao, 0.6) * ALBEDO * (1.0 - metal);
	EMISSION += rim * ao * pow(1.0 - max(dot(n, normalize(-VERTEX)), 0.0), 4.0);
}

const float WARM_OVER = 0.12;

void light() {
	float e = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	float lum = dot(LIGHT_COLOR, vec3(0.2126, 0.7152, 0.0722));
	vec3 lc = mix(vec3(lum), LIGHT_COLOR, smoothstep(0.0, WARM_OVER, e * lum));
	DIFFUSE_LIGHT += e * lc / PI;
	if (SPECULAR_AMOUNT > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float a = ROUGHNESS * ROUGHNESS;
		float d = dot(NORMAL, h) * dot(NORMAL, h) * (a * a - 1.0) + 1.0;
		vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
		vec3 f = f0 + (1.0 - f0) * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
		SPECULAR_LIGHT += e * LIGHT_COLOR * f * a * a / (4.0 * PI * d * d);
	}
}

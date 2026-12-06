shader_type spatial;
// The dressing's props (T2319): stone, matte stuff (wood, clay, wax, bone), cloth, iron and flame by UV.x, their colour the vertex's (sRGB, alpha: the sky's share at its foot);
// lit as the stone is (its fill, soft key and pool). A 4D thing: it swells and thins about its foot as the slice passes its w, and is not drawn past its own far.
// INSTANCE_CUSTOM: its w, its reach along w, its far (whole m) + its own number (the fraction), radians a second it turns adrift (0: it stands).
render_mode cull_disabled;

#include "res://addons/fourd/twist4.gdshaderinc"

global uniform float slice_w;
uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.172, 0.173, 0.18);
uniform mat3 to_pack = mat3(1.0);
uniform vec3 fill_from = vec3(0.0, 1.0, 0.0);
uniform float fill_under = 0.35;
uniform vec3 soft_from = vec3(0.0, 1.0, 0.0);
uniform vec3 soft : source_color = vec3(0.0);
uniform float soft_light = 0.0;
uniform vec4 pool = vec4(0.0, 0.0, 0.0, 1.0);
uniform float pool_under = 1.0;
uniform float face_under = 1.0;
uniform vec3 rim : source_color = vec3(0.0);
// m a hung thing's foot swings; m a thing adrift wanders
uniform float swing = 0.035;
uniform float wander = 0.1;
// a candle flame's own light
const float FLAME = 5.0;
// cloth's share of the rim's light: all over it, and on a fold turned to where it comes from (view)
const float CLOTH_NAP = 0.06;
const float CLOTH_FOLD = 0.75;
const vec3 CLOTH_FROM = vec3(-0.64, 0.42, 0.64);

varying vec3 at;
varying vec3 face;
varying vec3 wp;

void vertex() {
	float seed = fract(INSTANCE_CUSTOM.b);
	float far = floor(INSTANCE_CUSTOM.b);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 origin = MODEL_MATRIX[3].xyz;
	at = VERTEX * size + seed * 31.0;
	face = NORMAL;
	float here = twist_kind == 0 ? slice_w : twist_w(to_pack * origin);
	float dw = (here - INSTANCE_CUSTOM.r) / INSTANCE_CUSTOM.g;
	float shown = sqrt(max(0.0, 1.0 - dw * dw)) * (1.0 - smoothstep(0.8 * far, far, length((VIEW_MATRIX * vec4(origin, 1.0)).xyz)));
	if (UV.y > 0.0) {
		// cloth and hung iron: out from the wall and back, never into it
		float t = TIME * (1.1 + 0.5 * seed) + seed * 40.0 + VERTEX.x * 2.5;
		VERTEX.y += UV.y * UV.y * swing * (0.5 + 0.35 * sin(t) + 0.15 * sin(t * 2.7 + VERTEX.z * 5.0));
		VERTEX.x += UV.y * UV.y * swing * 0.4 * sin(t * 0.7);
	}
	if (INSTANCE_CUSTOM.a != 0.0) {
		vec3 axis = normalize(vec3(fract(seed * 7.1), fract(seed * 13.3), fract(seed * 29.7)) - 0.5);
		float turn = TIME * INSTANCE_CUSTOM.a + seed * 40.0;
		VERTEX = mix(axis * dot(axis, VERTEX), VERTEX, cos(turn)) + cross(axis, VERTEX) * sin(turn);
		NORMAL = mix(axis * dot(axis, NORMAL), NORMAL, cos(turn)) + cross(axis, NORMAL) * sin(turn);
		VERTEX += wander / size * sin(TIME * (0.11 + 0.13 * fract(seed * 3.7)) + 6.2832 * vec3(seed, fract(seed * 5.3), fract(seed * 11.9)));
	}
	VERTEX *= shown;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grain(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		float h = fract(sin(dot(i + c, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		vec3 wgt = mix(1.0 - f, f, c);
		n += h * wgt.x * wgt.y * wgt.z;
	}
	return n;
}

void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	if (UV.x < 0.5) {
		vec3 n = normalize(face);
		vec3 w = pow(abs(n), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec3 rock = texture(stone_albedo, at.zy).rgb * w.x + texture(stone_albedo, at.xz).rgb * w.y + texture(stone_albedo, at.xy).rgb * w.z;
		float grey = dot(rock, vec3(0.2126, 0.7152, 0.0722)) * 2.0;
		ALBEDO = tint * col * mix(vec3(grey), rock * 2.0, 0.15);
		ROUGHNESS = 0.9;
	} else if (UV.x > 1.1 && UV.x < 1.5) {
		// cloth: its warp and weft where they are wider than a pixel, worn thin in patches, water run down it
		float fine = 1.0 - smoothstep(0.3, 1.2, fwidth(at.x + at.z) * 700.0);
		float weave = 1.0 + fine * 0.22 * sin(at.x * 2200.0) * sin(at.z * 1700.0);
		float worn = grain(at * vec3(7.0, 7.0, 5.0));
		float run = grain(at * vec3(55.0, 55.0, 2.5));
		ALBEDO = col * weave * (0.62 + 0.5 * worn + 0.22 * run) * mix(1.0, 0.55, smoothstep(0.62, 0.8, worn * 0.6 + run * 0.4));
		ROUGHNESS = 0.96;
	} else if (UV.x < 1.5) {
		float g = grain(at * vec3(60.0, 60.0, 14.0)) * 0.6 + grain(at * 9.0) * 0.4;
		ALBEDO = col * (0.72 + 0.56 * g);
		ROUGHNESS = 0.82;
	} else if (UV.x < 2.5) {
		float h = grain(at * 50.0);
		ALBEDO = col * (0.7 + 0.6 * h);
		METALLIC = 0.8;
		ROUGHNESS = 0.5 + 0.3 * h;
	} else {
		ALBEDO = vec3(0.0);
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	// the stone's own sky: the fill from one side, pooled about the room's light, and the soft key
	vec3 nw = mat3(INV_VIEW_MATRIX) * NORMAL;
	vec3 off = (wp - pool.xyz) / pool.w;
	float pooled = mix(pool_under, 1.0, exp(-dot(off, off)));
	AO = COLOR.a * pooled * mix(fill_under, 1.0, 0.5 + 0.5 * dot(nw, fill_from)) * mix(1.0, face_under, max(-nw.y, 0.0));
	AO_LIGHT_AFFECT = 0.5 * (1.0 - COLOR.a);
	EMISSION = soft * soft_light * pooled * max(dot(nw, soft_from), 0.0) * mix(1.0, COLOR.a, 0.6) * ALBEDO * (1.0 - METALLIC);
	float graze = 1.0 - abs(dot(NORMAL, normalize(-VERTEX)));
	if (UV.x > 1.1 && UV.x < 1.5) {
		// cloth: the sky's light in its nap from over his shoulder, so each fold shows its side whichever way it hangs, a little in its dye's hue
		vec3 dye = mix(vec3(1.0), col / max(dot(col, vec3(0.2126, 0.7152, 0.0722)), 1e-4), 0.2);
		float side = max(dot(NORMAL, CLOTH_FROM), 0.0);
		EMISSION += rim * COLOR.a * dye * (CLOTH_NAP + CLOTH_FOLD * side * side * side * side) * (ALBEDO / max(col, vec3(1e-4))).g;
	} else {
		EMISSION += rim * COLOR.a * pow(graze, 4.0);
	}
	if (UV.x > 2.5) EMISSION = col * FLAME;
}

const float WARM_OVER = 0.12;

// The stone's light (loft_render): warm only by the flame, its far end grey.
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

shader_type spatial;
// The dressing's marks (T2319): what lies flat on stone, a quad that only darkens or pales what is under it (no light of its own, so it is lit as its stone is).
// INSTANCE_CUSTOM: its w, its reach along w, its far (whole m) + its own number (the fraction), its kind:
// 0 a thing's shade at its foot, 1 a crack, 2 damp run down, 3 soot, 4 a prisoner's tally, 5 a pale scuff of dust, 6 lichen.
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://addons/fourd/twist4.gdshaderinc"

global uniform float slice_w;
uniform mat3 to_pack = mat3(1.0);
// The room's stain (Mood4): damp and lichen take its hue.
uniform vec3 stain : source_color = vec3(0.8, 0.72, 0.62);

varying float shown;
varying float seed;
varying flat int kind;

void vertex() {
	seed = fract(INSTANCE_CUSTOM.b);
	float far = floor(INSTANCE_CUSTOM.b);
	kind = int(INSTANCE_CUSTOM.a + 0.5);
	vec3 origin = MODEL_MATRIX[3].xyz;
	float here = twist_kind == 0 ? slice_w : twist_w(to_pack * origin);
	float dw = (here - INSTANCE_CUSTOM.r) / INSTANCE_CUSTOM.g;
	shown = sqrt(max(0.0, 1.0 - dw * dw)) * (1.0 - smoothstep(0.7 * far, far, length((VIEW_MATRIX * vec4(origin, 1.0)).xyz)));
	if (shown <= 0.0) VERTEX = vec3(0.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return 0.5 * noise(p) + 0.3 * noise(p * 2.1 + 7.0) + 0.2 * noise(p * 4.3 + 19.0);
}

void fragment() {
	vec2 uv = UV;
	vec2 c = uv - 0.5;
	float edge = 1.0 - smoothstep(0.3, 0.5, max(abs(c.x), abs(c.y)));
	float round = 1.0 - smoothstep(0.15, 0.5, length(c));
	vec2 own = uv + seed * 53.0;
	vec3 ink = vec3(1.0);
	float m = 0.0;
	if (kind == 0) {
		m = 0.62 * pow(1.0 - smoothstep(0.0, 0.5, length(c)), 1.5);
		ink = vec3(0.0);
	} else if (kind == 1) {
		// a crack: where a warped field crosses its middle, in runs
		float f = fbm(own * 3.0 + 0.6 * vec2(noise(own * 9.0), noise(own * 9.0 + 5.0)));
		float line = 1.0 - smoothstep(0.0, 0.012 + 0.02 * fwidth(f) / 0.01, abs(f - 0.5));
		float branch = 1.0 - smoothstep(0.0, 0.01, abs(fbm(own * 5.0 + 31.0) - 0.5));
		m = max(line, 0.6 * branch * step(0.55, noise(own * 2.0))) * smoothstep(0.35, 0.6, noise(own * 1.7 + 3.0) + 0.5 * round) * edge * 0.5;
		ink = vec3(0.06);
	} else if (kind == 2) {
		// damp run down from its top
		float run = fbm(vec2(own.x * 9.0, own.y * 0.9));
		float streak = smoothstep(0.45, 0.75, run) * smoothstep(0.0, 0.25, uv.y) * (1.0 - smoothstep(0.3 + 0.6 * noise(vec2(own.x * 9.0, 0.0)), 1.0, uv.y));
		m = 0.55 * streak * (1.0 - smoothstep(0.3, 0.5, abs(c.x)));
		ink = stain * 0.5;
	} else if (kind == 3) {
		// soot licked up from its foot
		float lick = 1.0 - smoothstep(0.0, 0.5 - 0.3 * (1.0 - uv.y), abs(c.x) + 0.12 * (fbm(own * 4.0) - 0.5));
		m = 0.8 * lick * (1.0 - uv.y) * (0.6 + 0.4 * fbm(own * 6.0)) * step(uv.y, 1.0) * smoothstep(1.0, 0.7, 1.0 - uv.y + 0.0);
		ink = vec3(0.03, 0.028, 0.026);
	} else if (kind == 4) {
		// strokes in fives, the fifth struck through; rows of them
		vec2 g = vec2(uv.x * 5.0, uv.y * 3.0);
		vec2 cell = floor(g);
		vec2 f = fract(g);
		float used = step(hash(cell + seed * 9.0), 0.72);
		float slot = floor(f.x * 6.0);
		float lean = (f.y - 0.5) * 0.05 * (hash(cell + slot) - 0.5) * 8.0;
		float stroke = (1.0 - smoothstep(0.012, 0.03, abs(fract(f.x * 6.0) - 0.5 + lean))) * step(1.0, slot) * step(slot, 4.0) * step(0.2, f.y) * step(f.y, 0.75 + 0.1 * hash(cell + slot * 3.0));
		float strike = (1.0 - smoothstep(0.01, 0.025, abs((f.y - 0.3) - (f.x - 0.1) * 0.5))) * step(0.12, f.x) * step(f.x, 0.88) * step(hash(cell + 2.0), 0.6);
		m = max(stroke, strike) * used * (0.6 + 0.4 * noise(own * 60.0));
		ink = vec3(1.9);
	} else if (kind == 5) {
		m = 0.5 * round * smoothstep(0.3, 0.7, fbm(own * 5.0));
		ink = vec3(1.5, 1.44, 1.32);
	} else {
		float spot = smoothstep(0.52, 0.62, fbm(own * 7.0)) * round;
		m = 0.7 * spot;
		ink = mix(vec3(1.5), stain * 1.7, 0.6);
	}
	ALBEDO = mix(vec3(1.0), ink, clamp(m, 0.0, 1.0) * shown);
}

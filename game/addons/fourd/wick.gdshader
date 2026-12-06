shader_type spatial;
// A wick's fire seen from a slice beside its own (Spell4.Fire): no stone of his slice stands before it, so it is drawn
// over all: a flame in the colour of the side it burns on, inside the turning dashed ring of a thing beside his slice;
// as it catches a ring runs out from it.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 side : source_color = vec3(0.9, 0.64, 0.3);
// How strong it shows, and the seconds since it caught.
uniform float lit = 0.0;
uniform float t = 9.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(p);
	// the flame: from its bowl 0.3 under the middle to a tip that wavers
	float h = (p.y + 0.3) / 0.62;
	float sway = (noise(vec2(p.y * 6.0 - TIME * 4.0, TIME * 1.7)) - 0.5) * 0.22 * h;
	float wide = 0.26 * sqrt(clamp(h, 0.0, 1.0)) * pow(clamp(1.0 - h, 0.0, 1.0), 0.6) * (0.9 + 0.2 * noise(vec2(TIME * 9.0, 3.0)));
	float d = abs(p.x - sway) / max(wide, 1e-3);
	float in_h = step(0.0, h) * step(h, 1.0);
	float body = (1.0 - smoothstep(0.55, 1.0, d)) * in_h;
	float heart = (1.0 - smoothstep(0.0, 0.7, d)) * in_h * (1.0 - h);
	vec3 c = mix(side, vec3(1.0, 0.92, 0.75), heart) * (body * 1.5 + heart * 2.0);
	c += side * 0.45 * exp(-dot(p - vec2(0.0, -0.05), p - vec2(0.0, -0.05)) * 9.0);
	// beside his slice: the ring, dashes turning along it
	float ang = atan(p.y, p.x);
	float dash = 0.55 + 0.45 * cos(16.0 * ang + TIME * 1.6);
	c += side * (exp(-pow((r - 0.62) * 34.0, 2.0)) * dash + 0.25 * exp(-pow((r - 0.62) * 7.0, 2.0))) * 0.9;
	// the catch: a ring runs out
	float u = clamp(t / 0.8, 0.0, 1.0);
	float out_r = mix(0.05, 0.95, sqrt(u));
	c += mix(vec3(1.0, 0.92, 0.75), side, u) * exp(-pow((r - out_r) * 16.0, 2.0)) * 3.0 * (1.0 - u) * (1.0 - u);
	ALBEDO = c * lit * (1.0 - smoothstep(0.92, 1.0, r));
}

shader_type spatial;
// A wick's fire seen from a slice beside its own (Spell4.Fire): no stone of his slice stands before it, so it is drawn
// over all: a flame in the colour of the side it burns on, inside the cut of its 4D body (a greater flame, its tongues
// torn, a nearer shell charted in it) where the stone between is burnt thin; as it catches the cut runs out to its rim.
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
	// the flame: a body from its bowl 0.32 under the middle to a tip that wavers, tongues rising up its sides
	float h = clamp((p.y + 0.32) / 0.7, 0.0, 1.0);
	float lick = noise(vec2(p.x * 7.0, p.y * 5.0 - TIME * 3.4));
	float sway = (noise(vec2(p.y * 3.0 - TIME * 2.6, TIME * 1.3)) - 0.5) * 0.3 * h * h;
	float wide = 0.44 * pow(h, 0.45) * pow(1.0 - h, 0.75) * (1.0 - 0.5 * h * lick) * (0.96 + 0.04 * sin(TIME * 23.0));
	float in_it = 1.0 - abs(p.x - sway) / max(wide, 1e-3);
	float body = smoothstep(0.0, 0.3, in_it);
	float heart = smoothstep(0.35, 1.0, in_it) * pow(1.0 - h, 1.5) * smoothstep(0.0, 0.12, h);
	vec3 c = side * body * (0.75 + 0.6 * in_it + 0.5 * lick * h) + vec3(1.0, 0.9, 0.7) * heart * 1.3;
	c += side * 0.3 * exp(-dot(p - vec2(0.0, -0.05), p - vec2(0.0, -0.05)) * 9.0);
	// beside his slice: its 4D body as his slice cuts it, a greater flame about the wick whose tongues tear loose as
	// they rise; the shells of it nearer its own w charted inside, the stone between burnt thin
	vec2 q = p + vec2(0.0, 0.12);
	float far = length(q);
	float up = smoothstep(-0.1, 0.55, q.y / max(far, 1e-3));
	float tongue = smoothstep(0.2, 0.85, noise(vec2(p.x * 4.5 - sway * 4.0, TIME * 0.9)));
	float fine = noise(vec2(p.x * 9.0 + TIME * 0.3, p.y * 4.5 - TIME * 2.3));
	float deep = far - 0.07 * (noise(q / max(far, 1e-3) * 2.6 + 7.0) - 0.5) - up * (0.06 + 0.44 * tongue + 0.2 * (fine - 0.5));
	float off = deep - 0.36;
	float ember = noise(vec2(p.x * 9.0, p.y * 9.0 - TIME * 1.4));
	float hot = ember * ember * ember;
	float rim = exp(-pow(off * 30.0, 2.0)) * (0.1 + 2.4 * hot) + 0.25 * exp(-pow((off + 0.12) * 50.0, 2.0)) * ember;
	c += mix(side, vec3(1.0, 0.9, 0.7), hot) * rim + side * 0.34 * exp(min(off, 0.0) * 9.0) * step(off, 0.0) * (0.4 + ember);
	// the catch: the cut runs out to its rim
	float u = clamp(t / 0.8, 0.0, 1.0);
	float out_r = mix(0.05, 0.7, sqrt(u));
	c += mix(vec3(1.0, 0.92, 0.75), side, u) * exp(-pow((deep - out_r) * 16.0, 2.0)) * 3.0 * (1.0 - u) * (1.0 - u);
	ALBEDO = c * lit * (1.0 - smoothstep(0.92, 1.0, r));
}

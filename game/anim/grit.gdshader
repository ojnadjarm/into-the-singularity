shader_type spatial;
// World motion (T2308): grit shed from a broken edge: grains that fall as stone falls, now and then, and dust that sinks slowly after them; each faces the eye, lit from any side.
// INSTANCE_CUSTOM: its w, its reach along w, its own number, m it falls. The node's -z is down (pack).
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

global uniform float slice_w;
uniform vec3 tint : source_color = vec3(0.42, 0.42, 0.43);
// m past which none is drawn
uniform float far = 22.0;

varying float dusty;
varying float shown;

void vertex() {
	float seed = INSTANCE_CUSTOM.b;
	float fall = INSTANCE_CUSTOM.a;
	dusty = step(fract(seed * 7.13), 0.3);
	// grains go in trickles (T2315): an edge's grains in five lots, a lot's grains a breath apart, so a fall reads as a stream
	vec3 o = MODEL_MATRIX[3].xyz;
	float lot = fract(floor(fract(seed * 1.618) * 5.0) * 0.2 + fract(sin(dot(floor(o.xz * 2.0), vec2(12.9898, 78.233))) * 43758.5));
	float period = mix(2.5 + 4.0 * lot, 7.0 + 6.0 * fract(seed * 13.7), dusty);
	float turn = TIME / period + mix(lot + fract(seed * 29.0) * 0.35 / period, seed, dusty);
	float t = fract(turn) * period;
	// most turns a lot stays on its edge
	float goes = step(mix(0.35, 0.0, dusty), fract(mix(lot, seed, dusty) * 3.3 + floor(turn) * 0.37));
	float down = dusty > 0.5 ? 0.25 * t + 0.02 * t * t : min(4.9 * t * t, 7.0 * t);
	vec3 off = vec3(0.0, 0.0, -down);
	off.xy += (dusty > 0.5 ? 0.1 : 0.012) * t * (vec2(fract(seed * 5.1), fract(seed * 9.7)) - 0.5) + dusty * 0.05 * sin(t * 0.9 + seed * 30.0 + vec2(0.0, 1.7));
	float dw = (slice_w - INSTANCE_CUSTOM.r) / INSTANCE_CUSTOM.g;
	// the basis's scale is a grain's size: its fall is in metres (T2315)
	vec3 at = (MODEL_MATRIX * vec4(off / length(MODEL_MATRIX[0].xyz), 1.0)).xyz;
	float away = length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
	shown = goes * step(down, fall) * step(abs(dw), 1.0) * (1.0 - smoothstep(0.6 * far, far, away)) * mix(1.0, smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(0.75 * fall, fall, down)), dusty);
	float size = mix(1.0 + 1.5 * fract(seed * 17.0), 6.0 + 6.0 * fract(seed * 17.0) + t, dusty);
	// a grain never under a pixel across
	float px = length(MODEL_MATRIX[0].xyz) * size * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / away;
	size *= length(MODEL_MATRIX[0].xyz) * max(1.0, mix(2.0, 1.2, dusty) / px) * step(0.001, shown);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2], vec4(at, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = tint;
	ROUGHNESS = 1.0;
	ALPHA = shown * mix(step(d, 1.0) * 0.9, (1.0 - smoothstep(0.0, 1.0, d)) * 0.32, dusty);
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * 0.6;
}

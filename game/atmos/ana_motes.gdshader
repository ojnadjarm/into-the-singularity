shader_type spatial;
// T2309: motes in an ana-light's bell (AnaLight): seen only where the slice's cut of its 4D cone holds them, brightest
// about its axis (cone.glslinc's law), a soft disc facing the eye, never under px pixels across; each drifts.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

global uniform float slice_w;
uniform vec3 tint : source_color = vec3(0.8, 0.86, 1.0);
uniform float gain = 0.5;
// The light (world), its way, tan of its half angle, its w, the lean of a bent beam.
uniform vec3 apex;
uniform vec3 axis = vec3(0.0, -1.0, 0.0);
uniform float tan_a = 0.36;
uniform float light_w = 0.0;
uniform vec3 lean = vec3(0.0);
uniform float drift = 0.12;
uniform float px = 1.5;

varying float lit;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float seed = fract(sin(dot(at, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	at += drift * sin(TIME * (0.05 + 0.08 * seed) + 6.2832 * vec3(seed, fract(seed * 7.0), fract(seed * 13.0)));
	vec3 d = at - apex;
	float h = dot(d, axis);
	vec3 off = d - axis * h - lean * h * h;
	float dw = light_w - slice_w;
	float s = h > 0.0 ? (dot(off, off) + dw * dw) / max(h * h * tan_a * tan_a, 1e-4) : 9.0;
	lit = pow(max(1.0 - s, 0.0), 1.2) * (0.35 + 0.65 * seed) * (0.6 + 0.4 * sin(TIME * (0.3 + seed) + 40.0 * seed));
	float far = length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
	lit *= smoothstep(0.4, 1.0, far) * (1.0 - smoothstep(10.0, 16.0, far));
	float shown = length(MODEL_MATRIX[0].xyz) * length(VERTEX.xy) * 1.414 * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / max(far, 1e-3);
	float size = max(1.0, px / shown);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2], vec4(at, 1.0));
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = tint * gain * lit * (1.0 - smoothstep(0.0, 1.0, r));
}

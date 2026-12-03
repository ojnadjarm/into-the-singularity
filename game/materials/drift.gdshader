shader_type spatial;
// What drifts in a room's air (Mood4.motes: dust, ash, embers, spores, rime): specks in a box that follows the eye,
// each on the room's own wind, wrapped round at the box's ends; a speck faces the eye, never under px pixels across.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.6);
uniform float gain = 0.3;
// The wind (world, m/s), m a speck wanders about its way, its flicker (Hz; 0: steady).
uniform vec3 vel = vec3(0.0);
uniform float sway = 0.3;
uniform float flicker = 0.0;
// rad/s the air turns about swirl_axis through the eye.
uniform float swirl = 0.0;
uniform vec3 swirl_axis = vec3(1.0, 0.0, 0.0);
uniform float px = 1.5;
// The box (m) and a speck's width (m).
const vec3 BOX = vec3(14.0, 9.0, 14.0);
const float SIZE = 0.012;

varying float lit;

void vertex() {
	vec3 seed = VERTEX;
	float h = fract(seed.x * 31.7 + seed.y * 17.3 + seed.z * 7.1);
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 p = (fract(seed + (vel * TIME * (0.6 + 0.8 * h) - eye) / BOX) - 0.5) * BOX;
	p += sway * sin(TIME * (0.2 + 0.3 * h) + 6.2832 * seed.yzx);
	if (swirl != 0.0) {
		float a = swirl * TIME * (0.5 + h);
		vec3 along = swirl_axis * dot(p, swirl_axis);
		vec3 off = p - along;
		p = along + off * cos(a) + cross(swirl_axis, off) * sin(a);
	}
	vec3 v = (VIEW_MATRIX * vec4(eye + p, 1.0)).xyz;
	float d = length(v);
	float across = SIZE * (0.6 + 0.8 * fract(h * 7.0));
	float shown = across * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / max(d, 1e-3);
	float size = across * max(1.0, px / shown);
	// none in his face, none speckling the far view
	lit = smoothstep(0.5, 1.2, d) * (1.0 - smoothstep(4.5, 7.0, d)) * (0.4 + 0.6 * h);
	if (flicker > 0.0) lit *= 0.35 + 0.65 * abs(sin(TIME * flicker * (0.6 + h) + 40.0 * h));
	POSITION = PROJECTION_MATRIX * vec4(v + vec3(UV * size * 0.5, 0.0), 1.0);
}

void fragment() {
	float r = length(UV);
	ALBEDO = tint * gain * lit * (1.0 - smoothstep(0.0, 1.0, r));
}

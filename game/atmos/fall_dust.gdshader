shader_type spatial;
// T2309: dust on the fall (FallDust): every speck streams toward the great hole (fall_0), slower and redder as it goes
// (time runs slow down the well) and the deeper the walk is (fall_depth), then fades and is gone; a speck is a streak
// as long as it is fast. Specks fill a box about the eye anchored in the world; tau, a speck's age, moves with w.
// T2313: lit by the room's lights as dust is (brightest looking into a light: forward scatter, shadowed as the stone
// is), glow of their own only a share of it, so dust shows in shafts and about flames and barely in the dark.
render_mode blend_add, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform, ambient_light_disabled, specular_disabled;

global uniform float slice_w;
global uniform vec4 fall_0;
global uniform float fall_depth;
uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.6);
uniform vec3 deep : source_color = vec3(0.55, 0.16, 0.08);
uniform float gain = 0.4;
// Its own glow by its lit, how much a light lights it, how forward it scatters (Henyey-Greenstein g).
uniform float glow = 0.25;
uniform float catch = 4.0;
uniform float forward = 0.5;
// Its flicker (Hz; 0: steady), the least pixels across.
uniform float flicker = 0.0;
uniform float px = 1.5;
// Lives a second at the walk's start, m a speck falls in one life, tau a w, how much of a life the streak shows.
uniform float rate = 0.06;
uniform float run = 3.0;
uniform float along_w = 0.35;
uniform float shutter = 0.012;
// The box (m), a speck's width (m), how it slows at its end.
const vec3 BOX = vec3(14.0, 9.0, 14.0);
const float SIZE = 0.016;
const float SLOW = 2.6;

varying vec3 lit;
varying float along;

// a speck's place at age tau (eye-relative, wrapped in the box)
vec3 at(vec3 seed, float tau, vec3 way, vec3 eye) {
	float u = 1.0 - pow(1.0 - tau, SLOW);
	return (fract(seed + (way * u * run - eye) / BOX) - 0.5) * BOX;
}

void vertex() {
	vec3 seed = VERTEX;
	float h = fract(seed.x * 31.7 + seed.y * 17.3 + seed.z * 7.1);
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 way = length(fall_0.xyz) > 0.0 ? normalize(fall_0.xyz) : vec3(0.0, -1.0, 0.0);
	// deeper down the walk, every life slower
	float r = rate * (0.7 + 0.6 * h) * mix(1.0, 0.3, fall_depth);
	float tau = fract(fract(h * 13.7) + TIME * r + slice_w * along_w);
	vec3 a = at(seed, tau, way, eye);
	vec3 b = at(seed, max(tau - shutter, 0.0), way, eye);
	// the wrap of the box is no streak
	if (length(a - b) > 1.0) b = a;
	a = (VIEW_MATRIX * vec4(eye + a, 1.0)).xyz;
	b = (VIEW_MATRIX * vec4(eye + b, 1.0)).xyz;
	float u = 1.0 - pow(1.0 - tau, SLOW);
	float d = length(a);
	float across = SIZE * (0.6 + 0.8 * fract(h * 7.0));
	float shown = across * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / max(d, 1e-3);
	float size = across * max(1.0, px / shown);
	vec3 s = b - a;
	vec3 side = normalize(cross(s + vec3(1e-5, 0.0, 0.0), a)) * size * 0.5;
	vec3 p = mix(a, b, UV.x * 0.5 + 0.5) + side * UV.y + normalize(s + vec3(1e-5)) * size * 0.5 * UV.x;
	along = UV.x;
	// pale where it starts, a dull red by its end (redder the deeper the walk), gone as it ends
	float red = pow(u, 1.6) * (0.35 + 0.65 * fall_depth);
	float fade = smoothstep(0.0, 0.08, tau) * (1.0 - smoothstep(0.85, 1.0, tau));
	lit = mix(tint, deep, red) * (1.0 - 0.45 * u) * fade * (0.35 + 0.65 * h);
	// none in his face, none speckling the far view; a long streak spreads its light
	lit *= smoothstep(0.5, 1.2, d) * (1.0 - smoothstep(4.5, 7.0, d)) / (1.0 + length(s) / (8.0 * size));
	if (flicker > 0.0) lit *= 0.35 + 0.65 * abs(sin(TIME * flicker * (0.6 + h) + 40.0 * h));
	VERTEX = p;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 c = lit * gain * (1.0 - smoothstep(0.0, 1.0, abs(UV.y))) * (1.0 - smoothstep(0.6, 1.0, abs(along)));
	ALBEDO = c;
	EMISSION = c * glow;
}

void light() {
	float k = dot(-LIGHT, VIEW);
	float hg = (1.0 - forward * forward) / pow(1.0 + forward * forward - 2.0 * forward * k, 1.5);
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * catch * hg / (4.0 * PI);
}

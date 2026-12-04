// The bearer's rig (T2308): no bones; his stone and cloth bend by where a point is on him (his metres, y up, he faces +z), posed by BearerRig's numbers. BearerRig.at mirrors rig_point for his stone.
// his walk's phase in radians (a turn two steps) and how much he walks (0..1)
uniform float rig_gait = 0.0;
uniform float rig_walk = 0.0;
// his lean in radians: x forward, y to his +x
uniform vec2 rig_lean = vec2(0.0);
// a turn: x his hem's lag, y his hood's lead, radians about his up
uniform vec2 rig_twist = vec2(0.0);
// his mantle's and his robe's hem left behind, his metres
uniform vec3 rig_sway = vec3(0.0);
uniform vec3 rig_hem = vec3(0.0);
// his slide along w, signed
uniform float rig_slide = 0.0;
// his breath's phase, how astir his cloth is (0..1), his own seconds
uniform float rig_breath = 0.0;
uniform float rig_stir = 0.0;
uniform float rig_time = 0.0;

const vec2 RIG_AXIS = vec2(0.03, 0.0);
const vec2 RIG_NECK = vec2(1.5, 0.02);

// a leg at phase t (turns): x its foot along his way (1 ahead, -1 behind: planted it goes back as he goes on), y its lift (0..1)
vec2 rig_foot(float t) {
	float u = fract(t);
	if (u < 0.6) {
		return vec2(1.0 - 2.0 * u / 0.6, 0.0);
	}
	float s = (u - 0.6) / 0.4;
	return vec2(-1.0 + 2.0 * s * s * (3.0 - 2.0 * s), sin(3.14159 * s));
}

// a point of him posed; cloth: 1 his mantle, 0 his stone
vec3 rig_point(vec3 p, float cloth) {
	float y = p.y;
	float hip = smoothstep(0.0, 0.9, y);
	float spine = smoothstep(0.85, 1.5, y);
	float head = smoothstep(1.42, 1.62, y);
	float low = 1.0 - smoothstep(0.05, 1.0, y);
	float robe = (1.0 - smoothstep(0.8, 1.05, y)) * (1.0 - cloth);
	float a = abs(rig_slide);
	vec3 q = p;
	// his legs under the robe: a knee pushes its side forward, the hem follows a little late
	float turns = rig_gait / 6.28319;
	float left = smoothstep(-0.07, 0.13, p.x);
	vec2 f = mix(rig_foot(turns + 0.5), rig_foot(turns), left);
	vec2 g = mix(rig_foot(turns + 0.38), rig_foot(turns - 0.12), left);
	float knee = smoothstep(0.05, 0.45, y) * (1.0 - smoothstep(0.45, 0.95, y));
	float front = smoothstep(-0.2, 0.15, p.z);
	q.z += rig_walk * robe * (0.16 * knee * f.x * mix(0.35, 1.0, f.x > 0.0 ? front : 1.0 - front) + 0.13 * low * g.x);
	q.y += rig_walk * robe * 0.014 * g.y * (1.0 - smoothstep(0.0, 0.3, y));
	q.x += rig_walk * robe * 0.02 * low * (left * 2.0 - 1.0) * g.y;
	// the robe's hem swings behind his moves; his feet hold the ground
	q += vec3(rig_hem.x, 0.0, rig_hem.z) * low * low * (1.0 - cloth);
	// breath: his chest fills, his shoulders rise
	float br = sin(rig_breath);
	float chest = smoothstep(1.0, 1.25, y) * (1.0 - smoothstep(1.45, 1.62, y));
	vec2 out2 = p.xz - RIG_AXIS;
	q.xz += out2 * 0.022 * br * chest;
	q.y += 0.004 * br * spine;
	// the mantle: free at its hem, it lags, lifts late with his step and flutters while astir
	if (cloth > 0.5) {
		float free = smoothstep(1.45, 1.05, y);
		free *= free;
		vec2 r = normalize(out2);
		vec3 lag = rig_sway;
		// never through him: most of a push inward is lost
		lag.xz -= r * min(0.0, dot(lag.xz, r)) * 0.75;
		float round_him = atan(out2.x, out2.y);
		float wave = sin(round_him * 3.0 + rig_time * 2.3 + y * 9.0) + 0.5 * sin(round_him * 7.0 - rig_time * 3.7 + y * 14.0);
		q += lag * free;
		q.xz += r * free * (0.011 * rig_stir * wave + 0.03 * a + 0.0025 * sin(rig_time * 0.9 + round_him * 2.0) + 0.02 * length(rig_twist) );
		q.y += free * (rig_walk * 0.012 * sin(2.0 * rig_gait - 1.3) + 0.02 * a + 0.004 * rig_stir * wave);
	}
	// his hood nods: with his step, low in a slide, a slow look about at rest
	float nod = (rig_walk * 0.035 * sin(2.0 * rig_gait + 0.6) + 0.24 * a + 0.02 * sin(rig_time * 0.31) * (1.0 - rig_walk)) * head;
	vec2 hn = vec2(q.y, q.z) - RIG_NECK;
	q.y = RIG_NECK.x + hn.x * cos(nod) - hn.y * sin(nod);
	q.z = RIG_NECK.y + hn.y * cos(nod) + hn.x * sin(nod);
	// a slide: he sinks into it
	q.y *= 1.0 - 0.035 * a * hip;
	// about his up: the hem lags a turn, the hood leads it; his shoulders against his hips as he walks; a slide turns his shoulders
	float ang = rig_twist.x * (1.0 - hip) + rig_twist.y * head + rig_walk * 0.1 * sin(rig_gait) * (spine - 0.6 * (1.0 - hip)) + 0.16 * rig_slide * spine
		+ 0.012 * sin(rig_time * 0.23 + 1.0) * spine * (1.0 - rig_walk);
	vec2 o = q.xz - RIG_AXIS;
	q.xz = RIG_AXIS + vec2(o.x * cos(ang) + o.y * sin(ang), o.y * cos(ang) - o.x * sin(ang));
	// his lean, from his feet: forward with his pace, to the side with his weight and into a slide
	float pitch = rig_lean.x * (0.35 * hip + 0.65 * spine);
	float roll = (rig_lean.y + 0.1 * rig_slide) * (0.4 * hip + 0.6 * spine) + rig_walk * 0.02 * sin(rig_gait) * spine;
	vec3 t = q;
	q.z = t.z * cos(pitch) + t.y * sin(pitch);
	q.y = t.y * cos(pitch) - t.z * sin(pitch);
	t = q;
	q.x = t.x * cos(roll) + t.y * sin(roll);
	q.y = t.y * cos(roll) - t.x * sin(roll);
	// his weight: down as both feet stand, up over one, across to the standing foot
	q.y += rig_walk * 0.022 * -cos(2.0 * rig_gait) * hip;
	q.x += (rig_walk * 0.025 * sin(rig_gait) + 0.004 * sin(rig_time * 0.37) * (1.0 - rig_walk)) * hip;
	return q;
}

// a vertex and its normal posed
void rig(inout vec3 v, inout vec3 n, float cloth) {
	vec3 t = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(n, t);
	vec3 p = rig_point(v, cloth);
	n = normalize(cross(rig_point(v + t * 0.004, cloth) - p, rig_point(v + b * 0.004, cloth) - p));
	v = p;
}

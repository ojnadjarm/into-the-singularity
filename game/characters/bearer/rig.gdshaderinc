// The bearer's rig (T2308): no bones; his stone and cloth bend by where a point is on him (his metres, y up, he faces +z), posed by BearerRig's numbers. BearerRig.at mirrors rig_point for his stone.
// T2317: a ghost: he hovers, his robe ends in wisps (rig_wisp) that trail his moves; no legs.
// how much he glides (0..1), m he hovers over the ground
uniform float rig_glide = 0.0;
uniform float rig_hover = 0.17;
// his lean in radians: x forward, y to his +x
uniform vec2 rig_lean = vec2(0.0);
// a turn: x his hem's lag, y his hood's lead, radians about his up
uniform vec2 rig_twist = vec2(0.0);
// his mantle's and his robe's hem left behind, his metres
uniform vec3 rig_sway = vec3(0.0);
uniform vec3 rig_hem = vec3(0.0);
// his wisps' tips left behind (his metres), and wound round him behind a turn (radians)
uniform vec3 rig_tail = vec3(0.0);
uniform float rig_wind = 0.0;
// his slide along w, signed
uniform float rig_slide = 0.0;
// his breath's phase, how astir his cloth is (0..1), his own seconds
uniform float rig_breath = 0.0;
uniform float rig_stir = 0.0;
uniform float rig_time = 0.0;
// at rest (T2315): x his slow sway to his +x (-1..1), y his hood turned to look about, z its nod, w how much he rests (0..1)
uniform vec4 rig_rest = vec4(0.0);
// the sky's light come round his edge (its colour by its strength): his back never black
uniform vec3 rig_rim = vec3(0.0);

const vec2 RIG_AXIS = vec2(0.03, 0.0);
const vec2 RIG_NECK = vec2(1.5, 0.02);
// his robe is wisps below HEM, nothing below FOOT (unposed)
const float RIG_HEM = 0.62;
const float RIG_FOOT = 0.14;
// between his wisps the robe is torn off at about TORN
const float RIG_TORN = 0.44;
// the way one slice over shows in ours
const vec3 RIG_ASIDE = vec3(0.906, 0.0, -0.423);
// his wisps: the way each hangs round him (radians from ahead), its half width, its tip's height
const vec3 RIG_WISPS[5] = vec3[](vec3(3.14159, 0.75, 0.14), vec3(2.0, 0.6, 0.21), vec3(-2.1, 0.65, 0.17), vec3(0.8, 0.6, 0.31), vec3(-0.75, 0.55, 0.27));

// how far down his wisps a height is (0 at the hem, 1 at the lowest tip)
float rig_down(float y) {
	return clamp((RIG_HEM - y) / (RIG_HEM - RIG_FOOT), 0.0, 1.0);
}

// what is left of him at p (unposed) on pixel px: x 1 there, 0 gone (dithered thin toward a wisp's edge), y how far gone to the void (0 whole, 1 the last of a wisp), z how near a torn edge
vec3 rig_wisp(vec3 p, vec2 px) {
	if (p.y > RIG_HEM + 0.08) {
		return vec3(1.0, 0.0, 0.0);
	}
	vec2 o = p.xz - RIG_AXIS;
	float th = atan(o.x, o.y);
	float torn = RIG_TORN + 0.05 * sin(th * 3.0 + 1.0);
	float edge = torn;
	for (int i = 0; i < 5; i++) {
		float d = abs(mod(th - RIG_WISPS[i].x + 3.14159, 6.28319) - 3.14159) / RIG_WISPS[i].y;
		if (d < 1.0) {
			edge = min(edge, mix(RIG_WISPS[i].z, torn, d));
		}
	}
	// its fibres: the edge runs ragged down the wisp
	edge += 0.025 * sin(th * 23.0 + p.y * 17.0) + 0.012 * sin(th * 61.0 - p.y * 31.0);
	float down = rig_down(p.y);
	float left = smoothstep(edge, edge + mix(0.03, 0.08, down), p.y);
	float dither = fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715))));
	return vec3(step(dither, left - 0.02), max(1.0 - left, 0.4 * down * down), 1.0 - left);
}

// a point of him posed; cloth: 1 his mantle, 0 his stone
vec3 rig_point(vec3 p, float cloth) {
	float y = p.y;
	float hip = smoothstep(0.0, 0.9, y);
	float spine = smoothstep(0.85, 1.5, y);
	float head = smoothstep(1.42, 1.62, y);
	float low = 1.0 - smoothstep(0.05, 1.0, y);
	float a = abs(rig_slide);
	vec3 q = p;
	vec2 out2 = p.xz - RIG_AXIS;
	float round_him = atan(out2.x, out2.y);
	// his wisps: drawn in and long, hung a little behind him, each waving down its length; their roots go with his hem, their tips trail
	float down = rig_down(y) * (1.0 - cloth);
	float d2 = down * down;
	q.xz = RIG_AXIS + out2 * (1.0 - 0.36 * d2);
	q.y -= 0.12 * d2;
	q.z -= 0.06 * d2;
	float wave = sin(rig_time * 1.7 - down * 4.5 + round_him * 1.7) + 0.5 * sin(rig_time * 2.9 - down * 8.0 - round_him * 2.3);
	q.xz += vec2(cos(round_him * 2.0 + rig_time * 0.4), sin(round_him * 2.0 + rig_time * 0.4)) * 0.03 * d2 * wave * (1.0 + rig_stir);
	q += mix(rig_hem, rig_tail, down) * down * (1.0 - cloth);
	// T2321: in a glide they fan out and stream up behind him, a shape that reads from behind too
	q.xz += out2 * 0.3 * rig_glide * d2;
	q.y += (0.5 * length(rig_tail.xz) + 0.012 * wave) * d2;
	// a slide: his tips smear back along w
	q -= RIG_ASIDE * 0.3 * rig_slide * d2;
	// the robe's hem swings behind his moves
	q += vec3(rig_hem.x, 0.0, rig_hem.z) * low * low * (1.0 - cloth) * (1.0 - down);
	// at rest he sways, slow
	q.x += rig_rest.x * (0.03 * hip - 0.012 * spine);
	// breath: his chest fills, his shoulders rise
	float br = sin(rig_breath);
	float chest = smoothstep(1.0, 1.25, y) * (1.0 - smoothstep(1.45, 1.62, y));
	float shoulder = smoothstep(1.15, 1.4, y) * (1.0 - smoothstep(1.48, 1.6, y));
	q.xz += out2 * 0.03 * br * chest;
	q.y += 0.004 * br * spine + 0.008 * br * shoulder;
	// the mantle: free at its hem, it lags and flutters while astir
	if (cloth > 0.5) {
		float free = smoothstep(1.45, 1.05, y);
		free *= free;
		vec2 r = normalize(out2);
		vec3 lag = rig_sway;
		// never through him: most of a push inward is lost
		lag.xz -= r * min(0.0, dot(lag.xz, r)) * 0.75;
		float flap = sin(round_him * 3.0 + rig_time * 2.3 + y * 9.0) + 0.5 * sin(round_him * 7.0 - rig_time * 3.7 + y * 14.0);
		q += lag * free;
		// at rest the air in the cell still stirs his hem, slow
		float air = max(rig_stir, 0.4 * rig_rest.w);
		float breeze = sin(rig_time * 0.7 + round_him * 2.0) * (0.6 + 0.4 * sin(rig_time * 0.23 + 1.0));
		q.xz += r * free * (0.012 * air * flap + 0.03 * a + 0.007 * breeze + 0.02 * length(rig_twist));
		q.y += free * (0.02 * a + 0.004 * air * flap + 0.25 * length(rig_sway.xz));
	}
	// his hood nods: low in a slide, a slow look about at rest
	float nod = (0.24 * a + rig_rest.z) * head;
	vec2 hn = vec2(q.y, q.z) - RIG_NECK;
	q.y = RIG_NECK.x + hn.x * cos(nod) - hn.y * sin(nod);
	q.z = RIG_NECK.y + hn.y * cos(nod) + hn.x * sin(nod);
	// about his up: the hem lags a turn, his tips wind round behind it, the hood leads; a slide turns his shoulders
	float ang = rig_twist.x * (1.0 - hip) + rig_wind * d2 + rig_twist.y * head + 0.16 * rig_slide * spine
		+ 0.012 * sin(rig_time * 0.23 + 1.0) * spine * (1.0 - rig_glide) + rig_rest.y * (head + 0.3 * spine);
	vec2 o = q.xz - RIG_AXIS;
	q.xz = RIG_AXIS + vec2(o.x * cos(ang) + o.y * sin(ang), o.y * cos(ang) - o.x * sin(ang));
	// his lean: forward with his pace, to the side into a turn and a slide
	float pitch = rig_lean.x * (0.35 * hip + 0.65 * spine);
	float roll = (rig_lean.y + 0.1 * rig_slide) * (0.4 * hip + 0.6 * spine) - 0.012 * rig_rest.x * spine;
	vec3 t = q;
	q.z = t.z * cos(pitch) + t.y * sin(pitch);
	q.y = t.y * cos(pitch) - t.z * sin(pitch);
	t = q;
	q.x = t.x * cos(roll) + t.y * sin(roll);
	q.y = t.y * cos(roll) - t.x * sin(roll);
	// he hovers, dipping into a slide
	q.y += rig_hover - 0.05 * a;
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

// the sky's light come round his edge, brightest on what faces up; n and view in view space
vec3 rig_rim_light(vec3 n, vec3 view, mat4 inv_view) {
	float edge = pow(1.0 - clamp(abs(dot(n, view)), 0.0, 1.0), 2.5);
	float up = (mat3(inv_view) * n).y;
	return rig_rim * edge * (0.45 + 0.55 * clamp(0.5 + 0.7 * up, 0.0, 1.0));
}

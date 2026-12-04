// The bearer's phasing (T2283): his body unsteady across w. One slice over shows in ours as a step ASIDE; SHARDS and POCKETS: an event opens each PERIOD and lasts 1 s.
uniform float clock = 0.0;
uniform float unrest = 1.0;

const float PERIOD = 3.0;
const vec3 UP = vec3(0.0995, 0.995, 0.0398);
const vec3 ASIDE = vec3(0.324, 0.0, -0.151);

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// seconds into the event
float event() {
	return mod(clock, PERIOD);
}

#ifdef ECHOES
// T2285: he is cut in chunks, each adrift in w alone; a chunk out of our slice stands in the slice it went to (the echoes)
uniform float slide = 0.0;
uniform float burst = 0.0;

float hash3(vec3 c) {
	return fract(sin(dot(c, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// a point of him (his metres): x his chunk's place in w (slices from ours), y metres to the chunk's wall, z the chunk's own number
vec3 drift(vec3 p) {
	vec3 a = vec3(dot(p, vec3(4.1, 2.3, 1.2)), dot(p, vec3(-1.8, 4.4, -1.6)), dot(p, vec3(-1.5, 0.9, 4.6))) * 0.7;
	vec3 b = vec3(dot(p, vec3(2.1, -1.9, 1.4)), dot(p, vec3(1.6, 2.4, -1.2)), dot(p, vec3(-1.3, 0.6, 2.9))) * 0.7;
	vec3 fa = 0.5 - abs(fract(a) - 0.5);
	vec3 fb = 0.5 - abs(fract(b) - 0.5);
	float wall = min(min(fa.x, min(fa.y, fa.z)) / 3.4, min(fb.x, min(fb.y, fb.z)) / 2.24);
	float h = hash3(floor(a) + 17.0 * floor(b));
	float g = hash(h * 91.0 + 3.0);
	float k = hash(h * 37.0 + 1.0);
	// at rest a chunk now and then slips a slice over and comes back
	float n = sin(clock * (0.7 + 1.3 * g) + h * 6.283) * sin(clock * 0.43 * (1.0 + k) + g * 6.283);
	float w = unrest * 2.0 * n * n * n;
	// in a slide his chunks trail behind him, some one slice, some two, churning; his hood holds to ours longest
	float held = 1.0 - 0.85 * smoothstep(1.42, 1.62, p.y);
	w += slide * held * (0.2 + 2.1 * k * k * k * (0.65 + 0.35 * sin(clock * 5.0 * (0.5 + g) + h * 40.0)));
	// the snap back: they slam home and rattle
	w += burst * 1.3 * step(0.45, g) * sin(burst * 14.0 + h * 6.283);
	return vec3(w, wall, h);
}

// a slice's step aside at full open, in ASIDEs: in a slide his echoes stand clear of him
const float STEP = 1.35;

// how far the slices stand open beside ours (0 shut, 1 a full step)
float open() {
	return clamp(unrest * (0.36 + 0.05 * sin(clock * 1.3)) + 0.7 * abs(slide) + 0.5 * burst, 0.0, 1.0);
}

// how gone from slice k a point is, its edge eaten along the grain: over 0.5 it is not there; near it, it burns
float gone(vec3 d, float k, float grain) {
	return abs(d.x - k) + (grain - 0.5) * 0.4;
}

// his light on an eaten edge and in a loose chunk's cracks
float tear_light(vec3 d, float k, float away) {
	float edge = smoothstep(0.4, 0.5, away);
	float loose = smoothstep(0.12, 0.45, abs(d.x - k));
	return edge * edge * 1.7 + loose * smoothstep(0.006, 0.0, d.y) * 0.6;
}

// where slice k shows beside ours: a step aside, thrown wide in a snap; drag: in a slide it leans back toward him in slow waves up its height
vec3 echo_at(vec3 v, vec3 n, float k, float drag) {
	float wave = 0.5 + 0.5 * sin(v.y * 7.0 - clock * 5.0 + k * 2.0);
	return v + ASIDE * STEP * k * open() * (1.0 - drag * abs(slide) * wave) + n * burst * 0.025 * abs(k);
}
#endif

#ifdef SHARDS
// a band's place in w (slices): a wave up the body throws it out, it falls back
float band_w(vec2 band) {
	float h = hash(band.x * 37.0);
	float g = hash(band.x * 91.0 + 3.0);
	float start = 0.02 + 0.55 * clamp((band.x + 0.1) / 1.9, 0.0, 1.0) + 0.08 * h;
	float u = clamp((event() - start) / (0.22 + 0.12 * g), 0.0, 1.0);
	float away = u < 0.72 ? 1.0 - pow(1.0 - u / 0.72, 3.0) : 1.0 - pow((u - 0.72) / 0.28, 2.0);
	float far = g > 0.7 ? 1.0 : (g > 0.35 ? 0.45 : 0.1);
	return unrest * (0.035 * sin(clock * 1.7 + h * 6.283) + away * far * (h > 0.5 ? 1.0 : -1.0));
}

// a band moved to its place in w, thinner the farther (a 4D body's section); gives (w, where across the band -1..1)
vec2 shard(inout vec3 v, vec2 band) {
	float w = band_w(band);
	float rel = dot(v, UP) - band.x;
	v += UP * rel * (sqrt(max(0.0, 1.0 - w * w / 1.44)) - 1.0) + ASIDE * w;
	return vec2(w, rel / band.y);
}

// his light on a shard's sawn edges, more the farther out
float shard_edge(vec2 p) {
	return smoothstep(0.5, 1.0, abs(p.y)) * min(1.0, abs(p.x) * 5.0);
}
#endif

#ifdef POCKETS
// pockets of another slice passing through ours, where he is not: balls that open from a point and close, the last all of him (xyz in his metres, w radius; when, how long)
const vec4 BALLS[6] = vec4[](vec4(0.2, 1.36, 0.05, 0.24), vec4(-0.14, 0.75, 0.05, 0.3), vec4(0.0, 1.74, 0.1, 0.2),
	vec4(0.12, 0.3, 0.0, 0.27), vec4(-0.2, 1.22, 0.05, 0.26), vec4(0.0, 1.05, 0.05, 1.7));
const vec2 SPANS[6] = vec2[](vec2(0.2, 0.18), vec2(0.3, 0.22), vec2(0.42, 0.16), vec2(0.5, 0.22), vec2(0.58, 0.18), vec2(0.86, 0.11));

// distance to the nearest pocket's wall, negative inside
float pocket(vec3 p) {
	float e = event();
	float turn = floor(clock / PERIOD);
	float d = 1e3;
	for (int i = 0; i < 6; i++) {
		float k = float(i);
		vec3 c = BALLS[i].xyz + (i < 5 ? 0.16 : 0.0) * (vec3(hash(turn + k * 7.1), hash(turn * 1.3 + k * 3.7), hash(turn * 2.1 + k)) - 0.5);
		float t = (e - SPANS[i].x) / SPANS[i].y;
		d = min(d, length(p - c) - BALLS[i].w * unrest * sqrt(max(0.0, 1.0 - t * t)));
	}
	return d;
}
#endif

#ifdef EVENT
// T2288: he is whole until an event: kind plays once from since = 0 s, then he is whole again. His solid chunks (a chunk's middle c) each move in w alone.
// T2289: an event has a cause and so a way it goes: aim (xyz in his frame, w the side of w); a chunk w slices from ours stands a STEP along aim and is thinner, as a 4D body's section is.
uniform int kind = 0;
uniform float since = 0.0;
uniform float power = 1.0;
uniform float seed = 0.0;
uniform vec4 aim = vec4(0.906, 0.0, -0.423, 1.0);
// the stutter: where all of him stands this step, a step ago, two ago (his metres)
uniform vec3 hops[3];
// the tear: the normal of the fault he slips along (it holds aim)
uniform vec3 fault = vec3(0.0, 1.0, 0.0);

const int TEAR = 1, SCATTER = 2, STUTTER = 3, DRIFT = 4, BURST = 5, FOLD = 6, SWEEP = 7, SHIVER = 8;
const float STEP = 0.2;
// his half thickness in w, slices
const float THICK = 2.3;
const vec3 HEART = vec3(0.03, 0.95, 0.0);

float hash3(vec3 c) {
	return fract(sin(dot(c, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float out_cubic(float x) {
	x = 1.0 - clamp(x, 0.0, 1.0);
	return 1.0 - x * x * x;
}

// a way square to aim
vec3 across() {
	return normalize(cross(aim.xyz, abs(aim.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
}

// the tear: how far he has slipped (0..1; the seam lights first, he knocks home past 0)
float tear_open() {
	float shut = smoothstep(0.74, 0.98, since);
	return out_cubic((since - 0.14) / 0.26) * (1.0 - shut) - 0.1 * sin(3.14159 * clamp((since - 0.94) / 0.16, 0.0, 1.0));
}

// a point's signed metres from the fault he slips along
float tear_side(vec3 c) {
	return dot(c - HEART - fault * (hash(seed * 13.0) - 0.5) * 0.3, fault);
}

// the scatter: a blow along aim, the struck side first; x how far out a point is (0..1), and the way it is thrown
float scatter_out(vec3 c, float h) {
	float first = 0.1 * clamp(dot(c - HEART, aim.xyz) / 0.7 + 0.5, 0.0, 1.0);
	float back = 0.95 - 3.5 * first + 0.1 * h;
	return out_cubic((since - first) / 0.2) * (1.0 - smoothstep(back, back + 0.34, since));
}

// the drift: how much a point is of the part that lags (seed: hood, his lantern side, his robe's foot) and how far it is behind (0..1, caught up past 0)
float drift_part(vec3 c) {
	float part = floor(seed * 3.0);
	return part < 1.0 ? smoothstep(1.22, 1.5, c.y) : (part < 2.0 ? smoothstep(-0.02, 0.16, c.x) * smoothstep(0.75, 1.0, c.y) : smoothstep(0.78, 0.5, c.y));
}

float drift_out(float lag) {
	float x = clamp(since / 1.9 * 1.15 - 0.15 * lag, 0.0, 1.0);
	return smoothstep(0.0, 0.45, x) * (1.0 - smoothstep(0.7, 0.88, x)) - 0.15 * sin(3.14159 * clamp((x - 0.86) / 0.14, 0.0, 1.0));
}

// the burst: where the blow lands
vec3 burst_from() {
	return HEART - aim.xyz * 0.25;
}

// the fold: his width about his own axis at t s as he winds out of our slice (a breath wider, a thread, a pop past 1, whole)
float fold_width(float t) {
	float thin = mix(1.0, 0.035, smoothstep(0.06, 0.26, t) * smoothstep(0.06, 0.26, t)) + 0.06 * sin(3.14159 * clamp(t / 0.1, 0.0, 1.0));
	float pop = clamp((t - 0.42) / 0.07, 0.0, 1.0);
	return mix(thin, 1.0, pop) + 0.16 * sin(clamp((t - 0.42) / 0.3, 0.0, 1.0) * 6.283) * exp(-(t - 0.42) * 9.0) * step(0.42, t);
}

// the fold on a point: drawn in to his axis and wound about it, the side the fold comes from first; gives how far gone it is (0..1)
float fold(inout vec3 v, inout vec3 n) {
	float wide = fold_width(since - 0.06 * dot(v - HEART, aim.xyz) - 0.04);
	float turn = (1.0 - wide) * 2.4 * aim.w;
	vec2 o = (v.xz - HEART.xz) * wide;
	v.xz = HEART.xz + vec2(o.x * cos(turn) + o.y * sin(turn), o.y * cos(turn) - o.x * sin(turn));
	n.xz = vec2(n.x * cos(turn) + n.z * sin(turn), n.z * cos(turn) - n.x * sin(turn));
	return 1.0 - min(1.0, wide);
}

// a chunk's vertex and normal moved for the event; gives its heat (0 home, 1 far out or crossing)
float shift(vec3 c, inout vec3 v, inout vec3 n) {
	float h = hash3(c * 7.0 + seed);
	float g = hash(h * 91.0 + 3.0);
	float k = hash(h * 37.0 + 1.0);
	vec3 A = aim.xyz;
	// its place in w (TEAR: it stands that many STEPs along aim), metres moved in our slice, its tumble, its heat
	float w = 0.0;
	vec3 off = vec3(0.0);
	float ang = 0.0;
	float heat = 0.0;
	bool stand = false;
	bool thins = true;
	vec3 away = normalize(c - HEART + (vec3(h, g, k) - 0.5) * 0.7);
	if (kind == TEAR) {
		// a fault: his halves slip past each other along aim, the gap between them a hair
		float d = tear_side(c);
		float open = tear_open();
		// the chunks along the seam hang between the halves, turning
		float seam = smoothstep(0.07, 0.02, abs(d)) * step(0.68, g) * (0.4 + 0.6 * k);
		w = sign(d) * aim.w * 1.3 * open * (1.0 - 0.9 * seam);
		off = fault * sign(d) * 0.05 * open * (1.0 - seam);
		ang = open * seam * 1.6;
		heat = max(open * (0.12 + seam), smoothstep(0.2, 0.0, abs(d)) * smoothstep(0.0, 0.14, since) * (1.0 - smoothstep(0.74, 1.0, since)));
		stand = true;
	} else if (kind == SCATTER) {
		// knocked loose along the blow, most a hand's width, hanging, the last struck home first
		float amt = scatter_out(c, h);
		off = normalize(away + A * 1.3) * (0.05 + 0.26 * g * g) * amt * (1.0 + 0.15 * since) + A * 0.03 * out_cubic(since / 0.06) * (1.0 - smoothstep(0.9, 1.4, since));
		w = (h * 2.0 - 1.0) * 1.4 * amt;
		ang = amt * (0.8 + 2.5 * k) + 0.8 * since * amt;
		heat = amt;
	} else if (kind == STUTTER) {
		// bands of him square to aim a step behind the rest
		float q = floor(since * 16.0);
		float r = hash(floor(dot(c, cross(A, across())) * 5.0 + hash(q + seed) * 5.0) * 3.1 + q * 1.7 + seed * 13.0);
		float live = step(since, 0.5);
		off = hops[0] + across() * (r > 0.8 ? 0.07 : (r < 0.16 ? -0.07 : 0.0)) * live;
		// a band now and then is not in our slice at all
		w = (r > 0.42 && r < 0.54 ? 2.15 : 0.0) * live;
		heat = max(min(1.0, length(off) / STEP) * 0.5, w * 0.4);
	} else if (kind == DRIFT) {
		// he leans into the move, the part is left behind and above, then caught up; the vertex's own share: no gap at the joint
		float part = mix(drift_part(v), drift_part(c), 0.3);
		float e = drift_out(1.0 - part + 0.15 * h);
		w = part * e * aim.w * 1.7;
		off = A * 0.04 * sin(3.14159 * clamp(since / 0.3, 0.0, 1.0)) * c.y / 1.8 - A * 0.36 * part * e + UP * 0.06 * part * sin(3.14159 * clamp(e, 0.0, 1.0));
		ang = 0.5 * part * e * (k - 0.5);
		heat = abs(e) * (0.5 * part + 3.2 * part * (1.0 - part));
	} else if (kind == BURST) {
		// drawn in to where the blow lands, then thrown out from there
		vec3 from = burst_from();
		vec3 to = normalize(c - from + (vec3(h, g, k) - 0.5) * 0.5);
		v = mix(v, from, 0.07 * sin(3.14159 * clamp(since / 0.06, 0.0, 1.0)));
		float flash = exp(-since * 3.5);
		if (h > 0.42) {
			// blown out of our slice, then growing back in place as its section does
			float home = 0.5 + 0.6 * g;
			float grow = smoothstep(home, home + 0.3, since);
			float e = out_cubic((since - 0.05) / 0.24);
			if (since < home) {
				off = to * (0.1 + 0.24 * k * k) * e;
				w = (THICK - 0.02) * e * e;
				ang = e * (1.0 + 3.0 * k);
			} else {
				w = THICK * (1.0 - grow) * 0.98;
			}
			heat = max(flash, 1.0 - grow);
		} else {
			off = to * 0.04 * out_cubic(since / 0.08) * exp(-since * 6.0);
			heat = flash;
		}
	} else if (kind == FOLD) {
		heat = fold(v, n);
		thins = false;
	} else if (kind == SWEEP) {
		// a gap passing through him along aim: the band in it out of our slice, back as it passes
		float len = 0.35 + 0.6 * abs(A.y);
		float d = (dot(c - HEART, A) + 0.1 * (h - 0.5) - mix(-len - 0.25, len + 0.25, smoothstep(0.0, 1.0, since / 1.05))) / (0.4 + 0.6 * abs(A.y));
		float live = step(since, 1.05);
		float b = (1.0 - smoothstep(0.17, 0.38, abs(d))) * live;
		w = b * THICK;
		// ahead of the gap he swells from it and rides on; either side of it he stands out of true, turned about the gap's way
		vec3 round = away - A * dot(away, A);
		float near = (1.0 - smoothstep(0.3, 0.75, abs(d))) * live;
		off = (round * 0.15 * smoothstep(0.22, 0.4, d) * smoothstep(0.75, 0.42, d) + A * 0.05 * smoothstep(0.0, 0.3, d) * sin(3.14159 * clamp(since / 1.05, 0.0, 1.0))) * live
			+ across() * 0.05 * sign(d) * near;
		vec3 from = c - HEART - A * dot(c - HEART, A);
		off += (cross(A, from) * sin(0.7 * near * sign(d)) + from * (cos(0.7 * near) - 1.0));
		heat = max(b, (1.0 - smoothstep(0.3, 0.8, abs(d))) * live);
	} else if (kind == SHIVER) {
		// a ripple through him from one spot: the chunks it passes start from his skin
		float on = (1.0 - smoothstep(0.08, 0.4, abs(length(c - HEART - A * 0.3 - UP * (hash(seed * 7.0) - 0.5)) - since * 3.0))) * (0.3 + 0.7 * h);
		off = away * 0.13 * on;
		w = on * 2.0;
		ang = on * (k - 0.5) * 2.5;
		heat = on;
	}
	w *= power;
	ang *= power;
	// whole within a slice of ours, then thinning to nothing at his edge in w
	float thin = mix(1.0, sqrt(max(0.0, 1.0 - w * w / (THICK * THICK))), thins ? smoothstep(0.8, 1.5, abs(w)) : 0.0);
	vec3 axis = normalize(vec3(h, g, k) - 0.5);
	vec3 r = v - c;
	r = mix(axis * dot(axis, r), r, cos(ang)) + cross(axis, r) * sin(ang);
	n = mix(axis * dot(axis, n), n, cos(ang)) + cross(axis, n) * sin(ang);
	v = c + r * thin + off * power + A * STEP * (stand ? w : 0.0);
	return clamp(heat, 0.0, 1.0);
}

// his outline in slice slot (the wake an event leaves): where it stands; gives how plain it is
float wake(inout vec3 v, vec3 n, float slot) {
	float far = abs(slot);
	if (kind == TEAR) {
		// all of him, faint, where each half went
		float open = tear_open();
		v += aim.xyz * STEP * slot * open * power;
		return far < 1.5 ? 0.2 * max(0.0, open) : 0.0;
	} else if (kind == STUTTER) {
		// where he was a step and two ago, nearer and farther than he is
		int i = int(far);
		v = HEART + (v - HEART) * (1.0 + 0.07 * far * (hash(seed * 3.0 + floor(since * 16.0)) > 0.5 ? 1.0 : -1.0)) + hops[i] * power;
		return since < 0.5 + 0.0625 * far && slot > 0.0 && hops[i] != hops[0] ? 0.9 / far : 0.0;
	} else if (kind == BURST) {
		// the shock: four shells of him swelling from where the blow landed, the far side ahead, fading
		float e = out_cubic((since - 0.04) / 0.55);
		float shell = far - (slot < 0.0 ? 0.5 : 0.0);
		vec3 from = burst_from();
		v = from + (v - from) * (1.0 + 0.085 * shell * e * power) + aim.xyz * 0.03 * shell * e * power + n * 0.015 * e;
		return step(0.04, since) * (1.0 - smoothstep(0.12, 0.75, since)) * 0.8 / (0.5 + shell);
	} else if (kind == FOLD) {
		// the pop: one ring of him out from his axis, one in to it
		float e = out_cubic((since - 0.42) / 0.33);
		v.xz = HEART.xz + (v.xz - HEART.xz) * (1.0 + 0.3 * slot * e * power);
		return far < 1.5 && since > 0.42 ? 1.2 * (1.0 - e) : 0.0;
	}
	return 0.0;
}

// a chip of grit (home on his skin, r its own number): where it flies; gives its size (0 none)
float mote(inout vec3 at, float r) {
	vec3 away = normalize(at - HEART + (vec3(hash(r * 7.0), hash(r * 13.0), hash(r * 29.0)) - 0.5) * 1.2);
	if (kind == TEAR) {
		// ground out of the seam, dragged each way along the slip
		float open = max(0.0, tear_open());
		float near = smoothstep(0.12, 0.02, abs(tear_side(at)));
		at += (aim.xyz * STEP * (r * 2.0 - 1.0) + fault * 0.05 * sin(since * 5.0 + r * 40.0)) * open * power;
		return near * open;
	} else if (kind == SCATTER) {
		float amt = scatter_out(at, r);
		at += normalize(away + aim.xyz * 1.3) * (0.08 + 0.3 * r * r) * amt * (1.0 + 0.15 * since) * power;
		return amt;
	} else if (kind == BURST) {
		float e = out_cubic((since - 0.05) / 0.5);
		at += normalize(at - burst_from() + away * 0.6) * (0.12 + 0.32 * r * r) * e * power;
		return step(0.05, since) * (1.0 - smoothstep(0.25, 0.9, since));
	}
	return 0.0;
}
#endif

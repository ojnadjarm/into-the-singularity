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
// T2288: he is whole until an event: kind plays once from since = 0 s, then he is whole again. His solid chunks (a chunk's middle c) each move in w alone:
// a chunk w slices from ours stands a step ASIDE and is thinner, as a 4D body's section is.
uniform int kind = 0;
uniform float since = 0.0;
uniform float power = 1.0;
uniform float seed = 0.0;

const int TEAR = 1, SCATTER = 2, STUTTER = 3, DRIFT = 4, BURST = 5, FOLD = 6, SWEEP = 7, SHIVER = 8;
const float STEP = 1.35;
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

// the tear: how open (0..1), and a point's signed metres from the plane he splits along
float tear_open() {
	float shut = clamp((since - 0.72) / 0.3, 0.0, 1.0);
	return out_cubic(since / 0.3) * (1.0 - shut * shut * (3.0 - 2.0 * shut));
}

float tear_side(vec3 c) {
	vec3 m = normalize(normalize(ASIDE) + UP * (hash(seed * 5.0) - 0.5) * 1.3 + vec3(0.0, 0.0, 1.0) * (hash(seed * 9.0) - 0.5) * 0.5);
	return dot(c - HEART - UP * (hash(seed * 3.0) - 0.5) * 0.4 - normalize(ASIDE) * (hash(seed * 13.0) - 0.5) * 0.12, m);
}

// the stutter: all of him in slice whole(q) at step q (16 a second)
float skip(float q) {
	float r = hash(q * 7.3 + seed * 91.0);
	return r < 0.25 ? 0.0 : (r < 0.47 ? 1.0 : (r < 0.69 ? -1.0 : (r < 0.85 ? 2.0 : -2.0)));
}

// the drift: how much a point is of the part that lags (seed: hood, his lantern side, his robe's foot) and how far it is out (0..1)
float drift_part(vec3 c) {
	float part = floor(seed * 3.0);
	return part < 1.0 ? smoothstep(1.22, 1.5, c.y) : (part < 2.0 ? smoothstep(-0.02, 0.16, c.x) * smoothstep(0.75, 1.0, c.y) : smoothstep(0.78, 0.5, c.y));
}

float drift_out(float lag) {
	float x = sin(3.14159 * clamp(since / 1.9 * 1.15 - 0.15 * lag, 0.0, 1.0));
	return x * x;
}

// the fold: his width left as he turns out of our slice (1 whole, a sliver, a pop past 1, whole)
float fold_width() {
	float thin = mix(1.0, 0.035, smoothstep(0.0, 0.24, since) * smoothstep(0.0, 0.24, since));
	float pop = clamp((since - 0.42) / 0.07, 0.0, 1.0);
	return mix(thin, 1.0, pop) + 0.16 * sin(clamp((since - 0.42) / 0.3, 0.0, 1.0) * 6.283) * exp(-(since - 0.42) * 9.0) * step(0.42, since);
}

// the sweep: the height of the gap passing up him
float sweep_at() {
	return mix(-0.25, 2.1, smoothstep(0.0, 1.0, since / 1.05));
}

// a chunk's vertex and normal moved for the event; gives its heat (0 home, 1 far out or crossing)
float shift(vec3 c, inout vec3 v, inout vec3 n) {
	float h = hash3(c * 7.0 + seed);
	float g = hash(h * 91.0 + 3.0);
	float k = hash(h * 37.0 + 1.0);
	// its place in w, the step aside it shows at, metres moved in our slice, its tumble, its heat
	float w = 0.0;
	float side = 0.0;
	vec3 off = vec3(0.0);
	float ang = 0.0;
	float heat = 0.0;
	bool stand = true;
	bool thins = true;
	vec3 away = normalize(c - HEART + (vec3(h, g, k) - 0.5) * 0.7);
	if (kind == TEAR) {
		float d = tear_side(c);
		float open = tear_open();
		// the chunks along the seam hang between the halves, turning
		float seam = smoothstep(0.07, 0.02, abs(d)) * step(0.68, g) * (0.4 + 0.6 * k);
		w = sign(d) * open * (1.0 - 0.9 * seam);
		ang = open * seam * 1.6;
		heat = open * (0.12 + seam);
	} else if (kind == SCATTER) {
		// thrown out at once, hanging, then home feet first
		float back = 0.62 + 0.42 * clamp(c.y / 1.8, 0.0, 1.0) + 0.1 * h;
		float amt = out_cubic(since / 0.2) * (1.0 - smoothstep(back, back + 0.34, since));
		off = away * (0.16 + 0.42 * g) * amt * (1.0 + 0.35 * since);
		w = (h * 2.0 - 1.0) * 1.9 * amt;
		ang = amt * (1.5 + 4.0 * k) + 1.2 * since * amt;
		heat = amt;
	} else if (kind == STUTTER) {
		float q = floor(since * 16.0);
		float row = floor(c.y * 5.0 + hash(q + seed) * 5.0);
		float r = hash(row * 3.1 + q * 1.7 + seed * 13.0);
		w = since < 0.5 ? (skip(q) + (r > 0.8 ? 0.6 : (r < 0.16 ? -0.6 : 0.0))) * 0.8 : 0.0;
		heat = min(1.0, abs(w)) * 0.5;
		thins = false;
	} else if (kind == DRIFT) {
		float part = drift_part(c);
		float e = drift_out(1.0 - part + 0.5 * h);
		w = part * e * 1.3 * (hash(seed * 17.0) > 0.5 ? 1.0 : -1.0);
		off = UP * 0.05 * part * e;
		heat = e * (0.25 * part + 2.4 * part * (1.0 - part));
	} else if (kind == BURST) {
		float squeeze = 0.07 * sin(3.14159 * clamp(since / 0.06, 0.0, 1.0));
		v = mix(v, vec3(HEART.x, v.y, HEART.z), squeeze);
		float flash = exp(-since * 3.5);
		if (h > 0.42) {
			// blown out of our slice, then growing back in place as its section does
			float home = 0.5 + 0.6 * g;
			float grow = smoothstep(home, home + 0.3, since);
			float e = out_cubic((since - 0.05) / 0.24);
			if (since < home) {
				off = away * (0.45 + 0.7 * k) * e;
				w = (k > 0.5 ? 1.0 : -1.0) * (THICK - 0.02) * e * e;
				ang = e * (1.0 + 3.0 * k);
			} else {
				w = THICK * (1.0 - grow) * 0.98;
				stand = false;
			}
			heat = max(flash, 1.0 - grow);
		} else {
			off = away * 0.04 * out_cubic(since / 0.08) * exp(-since * 6.0);
			heat = flash;
		}
	} else if (kind == FOLD) {
		heat = 1.0 - min(1.0, fold_width());
	} else if (kind == SWEEP) {
		float gap = sweep_at();
		float d = c.y + 0.12 * (h - 0.5) - gap;
		// the band in the gap is out of our slice: gone where it stands, back as the gap passes
		float b = (1.0 - smoothstep(0.12, 0.3, abs(d))) * step(since, 1.05);
		w = b * THICK;
		stand = false;
		// what is above the gap rides up a little
		off = UP * 0.06 * smoothstep(0.0, 0.2, d) * sin(3.14159 * clamp(since / 1.05, 0.0, 1.0));
		heat = max(b, 0.8 * (1.0 - smoothstep(0.2, 0.5, abs(d))) * step(since, 1.05));
	} else if (kind == SHIVER) {
		float q = floor(since * 14.0);
		bool on = hash3(c * 3.0 + seed * 5.0) < 0.16 && hash(q * 3.3 + h * 31.0) > 0.35 && since < 0.32;
		w = on ? (g > 0.5 ? 0.9 : -0.9) : 0.0;
		heat = abs(w) * 0.5;
	}
	w *= power;
	ang *= power;
	side = stand ? w : 0.0;
	// whole within a slice of ours, then thinning to nothing at his edge in w
	float thin = mix(1.0, sqrt(max(0.0, 1.0 - w * w / (THICK * THICK))), thins ? smoothstep(0.8, 1.5, abs(w)) : 0.0);
	vec3 axis = normalize(vec3(h, g, k) - 0.5);
	vec3 r = v - c;
	r = mix(axis * dot(axis, r), r, cos(ang)) + cross(axis, r) * sin(ang);
	n = mix(axis * dot(axis, n), n, cos(ang)) + cross(axis, n) * sin(ang);
	v = c + r * thin + off * power + ASIDE * STEP * side;
	return clamp(heat, 0.0, 1.0);
}

// his outline in slice slot (the wake an event leaves): where it stands; gives how plain it is
float wake(inout vec3 v, vec3 n, float slot) {
	float far = abs(slot);
	if (kind == TEAR) {
		// all of him, faint, where each half went
		float open = tear_open();
		v += ASIDE * STEP * slot * open;
		return far < 1.5 ? 0.2 * open : 0.0;
	} else if (kind == STUTTER) {
		// where he was a step and two ago
		float q = floor(since * 16.0);
		v += ASIDE * STEP * skip(q - far) * 0.8 * power;
		return since < 0.5 + 0.0625 * far && slot > 0.0 && skip(q - far) != (since < 0.5 ? skip(q) : 0.0) ? 0.9 / far : 0.0;
	} else if (kind == BURST) {
		// the shock: his outlines thrown out both ways, swelling, fading
		float e = out_cubic((since - 0.04) / 0.55);
		v = HEART + (v - HEART) * (1.0 + 0.1 * far * e) + ASIDE * STEP * slot * e * 1.15 * power + n * 0.02 * e;
		return step(0.04, since) * (1.0 - smoothstep(0.12, 0.75, since)) * 1.2 / far;
	} else if (kind == FOLD) {
		// the pop: one ring of him each way
		float e = out_cubic((since - 0.42) / 0.33);
		v += ASIDE * STEP * slot * e * 0.55 * power;
		return far < 1.5 && since > 0.42 ? 1.2 * (1.0 - e) : 0.0;
	}
	return 0.0;
}

// a chip of grit (home on his skin, r its own number): where it flies; gives its size (0 none)
float mote(inout vec3 at, float r) {
	vec3 away = normalize(at - HEART + (vec3(hash(r * 7.0), hash(r * 13.0), hash(r * 29.0)) - 0.5) * 1.2);
	if (kind == TEAR) {
		// strewn across the gap from the seam
		float open = tear_open();
		float near = smoothstep(0.12, 0.02, abs(tear_side(at)));
		at += ASIDE * STEP * (r * 2.0 - 1.0) * open + UP * 0.05 * sin(since * 5.0 + r * 40.0) * open;
		return near * open;
	} else if (kind == SCATTER) {
		float amt = out_cubic(since / 0.25) * (1.0 - smoothstep(0.7, 1.3, since));
		at += away * (0.25 + 0.6 * r) * amt * (1.0 + 0.3 * since) + ASIDE * (hash(r * 51.0) - 0.5) * 2.0 * amt;
		return amt;
	} else if (kind == BURST) {
		float e = out_cubic((since - 0.05) / 0.5);
		at += away * (0.4 + 1.1 * r) * e + ASIDE * (hash(r * 51.0) - 0.5) * 2.5 * e;
		return step(0.05, since) * (1.0 - smoothstep(0.25, 0.9, since));
	}
	return 0.0;
}
#endif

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

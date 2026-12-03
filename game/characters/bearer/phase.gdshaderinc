// The bearer's phasing (T2283): his body unsteady across w. One slice over shows in ours as a step ASIDE; an event opens each PERIOD and lasts 1 s.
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
// his edge lit as the echoes fall back into him
float flare() {
	float e = event() - 0.66;
	return e > 0.0 ? unrest * exp(-e * 8.0) : 0.0;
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

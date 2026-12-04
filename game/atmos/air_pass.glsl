#[compute]
#version 450
// T2309: the air's light along each ray at a half (or a quarter) of the frame's size: every term AirPass holds summed
// (the cones of cone.glslinc), with the ray's m kept in alpha for air_up.glsl; a texel's depth is the nearest of the
// texels it covers on even texels, the farthest on odd ones, so the upsample finds both sides of an edge.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image2D lit;
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(std430, set = 0, binding = 2) restrict readonly buffer Air {
	vec4 v[];
} air;

// air_pass.gd's layout: the eye's basis (world), eye.xyz and the slice's w, the projection (P00, P11, P22, P32),
// px (frame w, h, this w, h), misc (terms, steps, scale, s), the rect (this px), then the terms and their boxes
#define EYE 3
#define PROJ 4
#define SIZE 5
#define MISC 6
#define RECT 7
#define TERMS 8
#define VECS 6
#define BOXES (TERMS + 8 * VECS)
// m a ray into the sky is drawn out to
#define SKY 60.0

#include "cone.glslinc"

float metres(ivec2 px) {
	float d = texelFetch(depth, px, 0).r;
	if (d <= 1e-7) return 0.0;
	return air.v[PROJ].w / (d + air.v[PROJ].z);
}

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy) + ivec2(air.v[RECT].xy);
	if (at.x >= int(air.v[RECT].z) || at.y >= int(air.v[RECT].w)) return;
	int scale = int(air.v[MISC].z);
	ivec2 full = ivec2(air.v[SIZE].xy);
	vec3 eye = air.v[EYE].xyz;
	int terms = int(air.v[MISC].x);
	// the texel's middle ray first: no term met, no depth read
	vec2 n = (vec2(at) + 0.5) * float(scale) / vec2(full) * 2.0 - 1.0;
	vec3 vv = normalize(vec3(n.x / air.v[PROJ].x, n.y / air.v[PROJ].y, -1.0));
	vec3 v = normalize(air.v[0].xyz * vv.x + air.v[1].xyz * vv.y + air.v[2].xyz * vv.z);
	bool met = false;
	for (int i = 0; i < terms && !met; i++) {
		int t = TERMS + VECS * i;
		if (int(air.v[t].w) == 1) met = cone_met(t, eye, v);
	}
	if (!met) {
		imageStore(lit, at, vec4(0.0));
		return;
	}
	ivec2 base = at * scale;
	bool odd = ((at.x + at.y) & 1) == 1;
	float m = odd ? -1.0 : 1e9;
	ivec2 px = base;
	for (int j = 0; j < 2; j++) {
		for (int i = 0; i < 2; i++) {
			ivec2 q = min(base + ivec2(i, j) * (scale - 1), full - 1);
			float mq = metres(q);
			float key = mq == 0.0 ? 1e6 : mq;
			if (odd ? key > m : key < m) {
				m = key;
				px = q;
			}
		}
	}
	vec2 uv = (vec2(px) + 0.5) / vec2(full);
	n = uv * 2.0 - 1.0;
	vv = normalize(vec3(n.x / air.v[PROJ].x, n.y / air.v[PROJ].y, -1.0));
	v = normalize(air.v[0].xyz * vv.x + air.v[1].xyz * vv.y + air.v[2].xyz * vv.z);
	float far = m >= 1e6 ? SKY : m / -vv.z;
	// interleaved gradient noise: the steps' start, a different one each texel
	float jit = fract(52.9829189 * fract(dot(vec2(at), vec2(0.06711056, 0.00583715))));
	int steps = int(air.v[MISC].y);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < terms; i++) {
		int t = TERMS + VECS * i;
		int kind = int(air.v[t].w);
		if (kind == 1) sum += cone_light(t, eye, v, far, jit, steps);
	}
	imageStore(lit, at, vec4(sum, m >= 1e6 ? 0.0 : m));
}

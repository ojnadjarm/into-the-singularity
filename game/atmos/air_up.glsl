#[compute]
#version 450
// T2309: the air (air_pass.glsl, smaller) added to the frame: each pixel takes its four nearest air texels, weighed by
// place and by how near their m is to its own (bilateral), so no light crosses a depth edge; none alike: the nearest m.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict image2D color;
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(rgba16f, set = 0, binding = 2) uniform restrict readonly image2D lit;

layout(push_constant, std430) uniform Up {
	vec4 proj; // P00, P11, P22, P32
	vec4 rect; // px of the frame: x0, y0, x1, y1
	vec4 size; // the air's w, h, its scale, the debug view (1: the air alone)
} p;

float metres(ivec2 px) {
	float d = texelFetch(depth, px, 0).r;
	if (d <= 1e-7) return 0.0;
	return p.proj.w / (d + p.proj.z);
}

// the air texels a group's 8 x 8 pixels read (6 x 6 holds a half's 5 x 5 and a quarter's 3 x 3), loaded once
shared vec4 tile[36];
shared float lit_any;

void main() {
	float scale = p.size.z;
	ivec2 hi = ivec2(p.size.xy) - 1;
	ivec2 g0 = ivec2(gl_WorkGroupID.xy) * 8 + ivec2(p.rect.xy);
	ivec2 t0 = ivec2(floor((vec2(g0) + 0.5) / scale - 0.5));
	uint k = gl_LocalInvocationIndex;
	if (k == 0u) lit_any = 0.0;
	barrier();
	if (k < 36u) {
		tile[k] = imageLoad(lit, clamp(t0 + ivec2(int(k) % 6, int(k) / 6), ivec2(0), hi));
		if (dot(tile[k].rgb, vec3(1.0)) > 0.0) lit_any = 1.0;
	}
	barrier();
	// no air about the group: the frame as it is
	if (lit_any == 0.0 && p.size.w == 0.0) return;
	ivec2 px = ivec2(gl_GlobalInvocationID.xy) + ivec2(p.rect.xy);
	if (px.x >= int(p.rect.z) || px.y >= int(p.rect.w)) return;
	vec2 h = (vec2(px) + 0.5) / scale - 0.5;
	ivec2 i0 = ivec2(floor(h));
	vec2 f = h - vec2(i0);
	ivec2 o = i0 - t0;
	vec4 a4[4];
	for (int q = 0; q < 4; q++) a4[q] = tile[(o.y + (q >> 1)) * 6 + o.x + (q & 1)];
	float m = metres(px);
	// m alike: within 4 % and 5 cm (the sky alike only with the sky)
	float tol = 0.04 * m + 0.05;
	vec3 sum = vec3(0.0);
	float wsum = 0.0;
	vec3 best = vec3(0.0);
	float bestd = 1e9;
	for (int j = 0; j < 2; j++) {
		for (int i = 0; i < 2; i++) {
			vec4 a = a4[i + 2 * j];
			float bil = (i == 0 ? 1.0 - f.x : f.x) * (j == 0 ? 1.0 - f.y : f.y);
			float d = (m == 0.0) == (a.a == 0.0) ? abs(a.a - m) : 1e6;
			float x = d / tol;
			float wt = bil * exp(-x * x) + 1e-5 * bil;
			sum += a.rgb * wt;
			wsum += wt;
			if (d < bestd) {
				bestd = d;
				best = a.rgb;
			}
		}
	}
	vec3 air = wsum > 1e-3 ? sum / wsum : best;
	vec4 was = imageLoad(color, px);
	imageStore(color, px, vec4(p.size.w > 0.0 ? air : was.rgb + air, was.a));
}

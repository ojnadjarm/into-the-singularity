#[compute]
#version 450
// T2630: the great hole's light streaming past what stands before it, at a part of the frame's size: from each texel
// toward the hole, the sky met on the way (its light, the nearer the hole the more) summed, each step a little less;
// what stands between leaves its shadow in the stream.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image2D rays;
layout(set = 0, binding = 1) uniform sampler2D frame;
layout(set = 0, binding = 2) uniform sampler2D depth;

layout(push_constant, std430) uniform Ray {
	vec4 hole; // xyz the way to the hole (view), w how far about it the sky shines into the stream (rad)
	vec4 cam;  // P00, P11, the hole's place on the frame (uv)
	vec4 size; // the stream's w, h; steps; the share of the way to the hole a ray reaches
	vec4 k;    // each step's decay; the sky's light under which it streams nothing
} p;

vec3 ray(vec2 uv) {
	vec2 n = uv * 2.0 - 1.0;
	return normalize(vec3(n.x / p.cam.x, n.y / p.cam.y, -1.0));
}

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy);
	if (px.x >= int(p.size.x) || px.y >= int(p.size.y)) return;
	vec2 uv = (vec2(px) + 0.5) / p.size.xy;
	int steps = int(p.size.z);
	vec2 step_uv = (p.cam.zw - uv) * p.size.w / float(steps);
	// a step's share shifted texel by texel, so the steps leave no bands (the read up smooths it)
	vec2 q = uv + step_uv * fract(52.9829189 * fract(dot(vec2(px), vec2(0.06711056, 0.00583715))));
	vec3 sum = vec3(0.0);
	float fall = 1.0;
	for (int i = 0; i < steps; i++) {
		if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) break;
		if (textureLod(depth, q, 0.0).r <= 1e-7) {
			float off = acos(clamp(dot(ray(q), p.hole.xyz), -1.0, 1.0));
			sum += max(min(textureLod(frame, q, 0.0).rgb, vec3(4.0)) - p.k.y, vec3(0.0)) * exp(-off / p.hole.w) * fall;
		}
		fall *= p.k.x;
		q += step_uv;
	}
	imageStore(rays, px, vec4(sum / float(steps), 1.0));
}

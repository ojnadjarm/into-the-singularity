#[compute]
#version 450
// T2290: the holes bend what stands between: the drawn frame read again along light's bent way (a point lens: seen at
// angle t from a hole, the light came from t - e^2 / t): a pixel past the near field shows what the bent way meets, near
// stone wrapped about a ring too; nothing nearer (his hand, the near field) bent nor read; the sky's own bending
// (void.gdshader) kept where the bent way still meets the sky.

// rings out (by the reach) past which a hole bends nothing: under a pixel there (lens_pass.gd's CUT)
#define CUT 2.0
// rings out where near stone stops wrapping (from, to): a wrap about the ring, never a doubled edge in the weak tail
#define WRAP vec2(1.0, 1.6)
// rings out where a hole's shadow (the sky's own dark disc) ends (from, to)
#define SHADOW vec2(0.55, 0.8)

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image2D color;
layout(set = 0, binding = 1) uniform sampler2D frame;
layout(set = 0, binding = 2) uniform sampler2D depth;

layout(push_constant, std430) uniform Lens {
	vec4 hole[3]; // xyz the way to a hole (view), w its ring (rad; 0: none)
	vec4 cam;     // the projection's P00, P11, P22, P32 (reverse z, y down)
	vec4 lens;    // bend, reach (rings), near (m: none bent nearer), far (m: all bent past)
	vec4 size;    // px wide, high; the check's mask (1: by depth, 2: what the lens writes)
	vec4 hand;    // m: nothing nearer is read, all past y is; m: stone nearer never opens onto the sky, all past w may
	vec4 rect;    // px: the part of the frame bent and copied (x0, y0, x1, y1)
} p;

vec3 ray(vec2 uv) {
	vec2 n = uv * 2.0 - 1.0;
	return normalize(vec3(n.x / p.cam.x, n.y / p.cam.y, -1.0));
}

vec2 seen(vec3 v) {
	vec2 n = vec2(p.cam.x * v.x, p.cam.y * v.y) / max(-v.z, 1e-4);
	return n * 0.5 + 0.5;
}

// m from the eye along -z; 0: the sky
float metres(vec2 uv) {
	float d = texture(depth, uv).r;
	if (d <= 1e-7) return 0.0;
	return p.cam.w / (d + p.cam.z);
}

// the bent way of the ray through uv; near a ring (strong: near stone wraps there, not in the weak tail, where it would
// only stand doubled); inside a hole's shadow (the sky's own dark disc kept); rings out from the nearest hole
vec3 bent(vec2 uv, out float strong, out float shadow, out float ring) {
	vec3 v = ray(uv);
	vec3 o = v;
	strong = 0.0;
	shadow = 0.0;
	ring = CUT;
	for (int i = 0; i < 3; i++) {
		float e = p.hole[i].w;
		if (e <= 0.0) continue;
		vec3 hd = p.hole[i].xyz;
		float c = dot(v, hd);
		float t = acos(clamp(c, -1.0, 1.0));
		float x = t / (p.lens.y * e);
		if (x > CUT) continue;
		ring = min(ring, t / e);
		strong = max(strong, 1.0 - smoothstep(WRAP.x, WRAP.y, t / e));
		shadow = max(shadow, 1.0 - smoothstep(SHADOW.x, SHADOW.y, t / e));
		float defl = p.lens.x * e * e / max(t, 0.3 * e) * exp(-x * x);
		o -= normalize(v - hd * c + vec3(1e-6)) * tan(min(defl, 1.2));
	}
	return o;
}

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy) + ivec2(p.rect.xy);
	if (px.x >= int(p.rect.z) || px.y >= int(p.rect.w)) return;
	vec2 uv = (vec2(px) + 0.5) / p.size.xy;
	if (p.size.z == 2.0) {
		// the check's mask: white where the lens writes
		imageStore(color, px, vec4(0.0, 0.0, 0.0, 1.0));
	} else if (p.size.z > 0.0) {
		// the check's mask: the sky red, the near field (never bent) black, the rest white
		float m = metres(uv);
		imageStore(color, px, m == 0.0 ? vec4(1.0, 0.0, 0.0, 1.0) : vec4(vec3(m < p.lens.z ? 0.0 : 1.0), 1.0));
		return;
	}
	float strong, shadow, ring;
	vec3 o = bent(uv, strong, shadow, ring);
	float here = metres(uv);
	// the sky past the wrap keeps its own bending (no stone wraps there)
	if (here == 0.0 && ring >= WRAP.y) return;
	vec2 to = seen(o);
	if (o.z >= 0.0 || dot(abs((to - uv) * p.size.xy), vec2(1.0)) < 0.25) return;
	float k = here == 0.0 ? 1.0 : smoothstep(p.lens.z, p.lens.w, here);
	if (k <= 0.0) return;
	// only the rect was copied
	vec2 lo = (p.rect.xy + 0.5) / p.size.xy;
	vec2 hi = (p.rect.zw - 0.5) / p.size.xy;
	vec2 at = clamp(to, lo, hi);
	float there = metres(at);
	vec2 whole = to;
	// near stone is bent the whole way only near a ring; off it, eased back to where it stands (never shown twice)
	float s = there == 0.0 ? 1.0 : max(smoothstep(p.lens.z, p.lens.w, there), strong);
	if (s < 1.0) {
		to = mix(uv, to, s);
		at = clamp(to, lo, hi);
		there = metres(at);
	}
	vec3 got = texture(frame, at).rgb;
	if (here == 0.0) {
		// the sky seen the bent way is the sky's own (bent already); stone by its share of the pixel's bent footprint,
		// its edge as soft as the footprint is wide, never a hard rim
		float a, b, c;
		vec2 dx = (seen(bent(uv + vec2(1.0, 0.0) / p.size.xy, a, b, c)) - whole) * s;
		vec2 dy = (seen(bent(uv + vec2(0.0, 1.0) / p.size.xy, a, b, c)) - whole) * s;
		float most = 24.0 / p.size.y;
		dx *= min(1.0, most / max(length(dx), 1e-6));
		dy *= min(1.0, most / max(length(dy), 1e-6));
		float n = 0.0;
		float m = 0.0;
		got = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			vec2 q = clamp(at + dx * (float(i & 1) - 0.5) + dy * (float(i >> 1) - 0.5), lo, hi);
			float d = metres(q);
			if (d == 0.0) continue;
			n += 1.0;
			m += d;
			got += texture(frame, q).rgb;
		}
		if (n == 0.0) return;
		got /= n;
		there = m / n;
		// fading from the shadow's edge to the wrap's end: a soft halo of stone about the disc, no ball with a rim
		k *= n / 4.0 * (1.0 - smoothstep(SHADOW.y, WRAP.y, ring));
	}
	k *= there == 0.0 ? 1.0 : smoothstep(p.hand.x, p.hand.y, there);
	// stone opens onto the sky only far off (the Well's far fragments), never a wall with the sky through it
	k *= here > 0.0 && there == 0.0 ? smoothstep(p.hand.z, p.hand.w, here) : 1.0;
	k *= here == 0.0 ? 1.0 - shadow : 1.0;
	// off the frame: what lies there was never drawn
	vec2 in_frame = min(to - lo, hi - to);
	k *= smoothstep(0.0, 0.03, min(in_frame.x, in_frame.y));
	if (k <= 0.0) return;
	vec4 was = texelFetch(frame, px, 0);
	imageStore(color, px, p.size.z == 2.0 ? vec4(1.0) : mix(was, vec4(got, was.a), k));
}

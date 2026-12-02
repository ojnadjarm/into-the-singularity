// The marks: lines drawn on the surfaces as a hand draws them (Loft4 builds their data). A joint is a dark line along
// each edge of a stone's face, a pale lip inside it where the arris takes the light; its width wavers and breaks along
// the edge and fades as the stones grow small on the picture. A rod, chain or bar is drawn no thinner than ROD_PX, its
// light thinned as it is widened.

// 0: none.
uniform float marks = 1.0;
// Loft4.marked: 0 none, 1 joints, 2 rods.
uniform int marked = 0;
// Two of each triangle's barycentrics as planes, texels 2i, 2i + 1 for its first corner i, rows of 4096 (Loft4._edges).
uniform sampler2D joint_planes : filter_nearest;
// Half a joint (one stone's side of it) in m, and its least in pixels.
const float JOINT_M = 0.006;
const float JOINT_PX = 1.0;
// The lip inside it.
const float LIP_M = 0.012;
const float LIP_PX = 1.0;
// How dark the joint, how pale the lip (a tread's nosing: paler, Look4).
const float CORE = 0.85;
uniform float lip = 0.45;
// m a pixel over which the joints fade out (a 0.45 m course at 11 px, then 4.5 px).
const vec2 FADE = vec2(0.04, 0.1);
// The most a face ends short of its edge, in pixels and in m, and a dab's length along the edge in pixels.
const float BITE_PX = 6.0;
const float BITE_M = 0.12;
const float BITE_LONG = 24.0;
// A rod's least width on the picture.
const float ROD_PX = 1.5;

// m a pixel at view-space depth z.
float metres_a_pixel(float z, mat4 projection, vec2 viewport) {
	return (projection[3][3] == 1.0 ? 2.0 : 2.0 * abs(z)) / abs(projection[1][1] * viewport.y);
}

// A rod's vertex, its offset from the rod's axis off, widened to ROD_PX at its distance; share_: its own width's share.
vec3 rod_wide(vec3 v, vec3 off, mat4 modelview, mat4 projection, vec2 viewport, out float share_) {
	float r = length(off);
	float mpp = metres_a_pixel((modelview * vec4(v, 1.0)).z, projection, viewport);
	float want = max(r, 0.5 * ROD_PX * mpp);
	share_ = r / want;
	return v + off * (want / max(r, 1e-9) - 1.0);
}

// Pixels from at to the nearer drawn edge of its triangle (i its first corner).
float edge_px(int i, vec3 at) {
	vec4 a = texelFetch(joint_planes, ivec2((2 * i) % 4096, (2 * i) / 4096), 0);
	vec4 b = texelFetch(joint_planes, ivec2((2 * i + 1) % 4096, (2 * i + 1) / 4096), 0);
	vec3 ax = dFdx(at);
	vec3 ay = dFdy(at);
	vec2 e = vec2(dot(a.xyz, at) + a.w, dot(b.xyz, at) + b.w);
	vec2 ga = vec2(dot(a.xyz, ax), dot(a.xyz, ay));
	vec2 gb = vec2(dot(b.xyz, ax), dot(b.xyz, ay));
	return min(e.x / max(length(ga), 1e-7), e.y / max(length(gb), 1e-7));
}

// How deep (0..1) the dab at s along an edge ends the face short of it: half the dabs none, each its own length, lifting in and out.
float dab(float s) {
	vec3 h = hash3(vec2(floor(s), 7.0), 3.0);
	float f = fract(s) / (0.45 + 0.55 * h.z);
	return h.x < 0.5 ? 0.0 : (0.3 + 0.7 * h.y) * smoothstep(0.0, 0.3, f) * (1.0 - smoothstep(0.6, 1.0, f));
}

// Pixels the brush left a face short of its edge at at, its dark ground bare: dabs BITE_LONG pixels long by the
// place along the edge, the same on both faces of it.
float bite(vec3 at, float mpp) {
	float lf = log2(BITE_LONG * mpp);
	float l = floor(lf);
	float s = dot(at, vec3(0.79, 1.0, 1.17)) * exp2(-l);
	return marks * min(BITE_PX, BITE_M / mpp) * mix(dab(s), dab(s * 0.5 + 0.37), smoothstep(0.75, 1.0, lf - l));
}

// The joints d pixels from a drawn edge, as a factor on the colour at at; mpp: m a pixel at its distance.
float joints(float d, vec3 at, float mpp) {
	float fade = marks * (1.0 - smoothstep(FADE.x, FADE.y, mpp));
	if (fade <= 0.0 || d > 12.0) return 1.0;
	// the hand: the width wavers along the edge and now and then lifts
	float s = dot(at, vec3(2.9, 3.7, 4.3));
	vec2 w1 = wave(vec2(s * 0.83 + 0.17, s * 2.41 + 0.61));
	vec2 w2 = wave(vec2(s * 0.37 + 0.43, s * 5.3 + 0.29));
	float hand = (0.75 + 0.25 * w1.x + 0.12 * w1.y) * smoothstep(-0.92, -0.7, w2.x);
	float hw = max(JOINT_PX, JOINT_M / mpp) * hand;
	float lw = max(LIP_PX, LIP_M / mpp) * (0.8 + 0.2 * w2.y);
	float core = clamp(hw - d + 0.5, 0.0, 1.0);
	float pale = clamp(hw + lw - d + 0.5, 0.0, 1.0) - core;
	return (1.0 - CORE * core * fade) * (1.0 + lip * pale * fade);
}

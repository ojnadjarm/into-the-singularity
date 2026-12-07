#[compute]
#version 450
// T2314: space bent by a mechanic's move: the drawn frame read again through shells of bent space that stand in the
// world (a sphere growing from a place, a plane sweeping the room: the cut), each met by depth, so stone bends where the
// shell crosses it and the light gathers on its crest; rings about a place, one each share of a unit of w the slice
// stands off there (a slide: a train running outward ana, inward kata; a bowl or a bend: its contours, standing); his
// whole view bulged or pinched as a lens (a bowl tipped, a blink drawn, a refusal); a refusal shuts it between two slabs
// of the stone that refused him, a slit left along the cut's way, their edges lit in the end's colour (T2367); at a beat
// space is bent about the great hole and let go (T2466: Fall4.pull): the hole swells, the stone round it is drawn in, most
// a hand's breadth off its ring, none far round it (T2476); the frame's edge stands.

// m from their middle the rings start and are whole
#define RING_NEAR vec2(0.5, 1.4)
// the share a trough darkens, the light a crest gathers
#define TROUGH 0.38
#define CREST 2.6
// the luminance past which lit stone takes less of a crest's gain: a lamp's pool is not washed pale
#define KNEE 0.06
// a shell lying along the stone it meets gathers no light there (1 - cos² of the two, from, whole): a line, never a pool
#define GRAZE vec2(0.15, 0.6)
// m from the eye inside which no shell bends: his hand, his lantern
#define HAND vec2(0.6, 0.9)
// the ends' colours (Slide4.CHALK_ANA, CHALK_KATA), the light they add on a crest
const vec3 ANA = vec3(0.35, 0.283, 0.219);
const vec3 KATA = vec3(0.246, 0.3, 0.364);
// the share of the stone's own light a crest adds in its end's colour: light is gathered, never made (no pale pool on
// a lamp's glow or the dust beside the cut)
#define EMBER 7.0
// the slabs: the way they shut (the frame, y down), half the slit open and shut (the frame's half height), the depth of
// their edge's teeth and teeth a half height, the share of the frame's light a slab keeps, its edge's width and light
const vec2 SLAM_WAY = vec2(0.82, 0.572);
#define SLAM vec2(2.15, 0.3)
#define TEETH vec2(0.05, 2.3)
#define SLAB 0.035
#define LIP vec2(0.014, 0.3)
// the edge's light at the ana end and the kata end (the seam's ochre and blue): it stands for the stone under it
const vec3 LIP_ANA = vec3(1.0, 0.36, 0.05);
const vec3 LIP_KATA = vec3(0.12, 0.4, 1.0);
// the Fall's warp by 1 - cos of the angle off the hole: where it turns from out to in, how soon it thins, its gain, how
// far round it dies (a third of it at this, none a right angle off: space far round stands)
#define WARP vec4(0.06, 0.2, 10.0, 0.15)
// a bent sample is let go as the stone it meets stands this share of the pixel's depth nearer or farther (from, whole)
#define EDGE vec2(0.2, 0.45)

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image2D color;
layout(set = 0, binding = 1) uniform sampler2D frame;
layout(set = 0, binding = 2) uniform sampler2D depth;

layout(push_constant, std430) uniform Shock {
	vec4 a[3]; // a sphere: its middle (view), its radius; a plane: its normal (view), how far it is from the eye along it;
	           // a[2] while rings stand: their middle (view), m where they end
	vec4 b[3]; // m wide (0: none), bend (a share of its width), light, the end (1 ana, -1 kata, 0 none) + 4: a plane;
	           // b[2] while rings stand: rad a m, the round middle (m), m where they start to end, their light
	vec4 cam;  // the projection's P00, P11, P22, P32 (reverse z, y down)
	vec4 term; // bulge (under 0 a pinch), the rings' height (m), their phase (rad), the slam (signed by the end)
} p;

layout(set = 0, binding = 3, std140) uniform Fall {
	vec4 hole; // the way to the great hole (view), the rad space is bent to it (under 0: from it)
} fall;

// the stone at a place of the frame (view)
vec3 stone(vec2 uv) {
	vec2 n = uv * 2.0 - 1.0;
	return vec3(n.x / p.cam.x, n.y / p.cam.y, -1.0) * (p.cam.w / (max(texture(depth, uv).r, 1e-7) + p.cam.z));
}

vec2 seen(vec3 v) {
	return vec2(p.cam.x * v.x, p.cam.y * v.y) / max(-v.z, 1e-4) * 0.5 + 0.5;
}

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy);
	vec2 size = vec2(imageSize(color));
	if (any(greaterThanEqual(vec2(px), size))) return;
	vec2 uv = (vec2(px) + 0.5) / size;
	vec2 n = uv * 2.0 - 1.0;
	// the lens over his whole view: every sample inside the frame
	float r2 = dot(n, n);
	float k = p.term.x;
	vec2 at = 0.5 + 0.5 * n * (k > 0.0 ? 1.0 - 0.5 * k * (2.0 - r2) : 1.0 + 0.5 * k * r2);
	if (fall.hole.w != 0.0) {
		vec3 v = normalize(vec3(n.x / p.cam.x, n.y / p.cam.y, -1.0));
		float u = 1.0 - dot(v, fall.hole.xyz);
		vec3 o = v + (fall.hole.xyz - v * (1.0 - u)) * (fall.hole.w * WARP.z * (WARP.x - u) * exp(-u / WARP.w) / ((u + WARP.y) * (u + WARP.y)));
		// none at the frame's edge: nothing folded in
		if (o.z < -0.05) at += (seen(o) - uv) * (1.0 - n.x * n.x) * (1.0 - n.y * n.y);
	}
	float d = texture(depth, uv).r;
	vec2 off = vec2(0.0);
	float gain = 0.0;
	vec3 ember = vec3(0.0);
	float dark = 0.0;
	if (d > 1e-7) {
		float m = p.cam.w / (d + p.cam.z);
		vec3 v = vec3(n.x / p.cam.x, n.y / p.cam.y, -1.0) * m;
		float far = smoothstep(HAND.x, HAND.y, m);
		vec3 face = normalize(cross(stone(uv + vec2(1.0 / size.x, 0.0)) - v, stone(uv + vec2(0.0, 1.0 / size.y)) - v));
		for (int i = 0; i < 3; i++) {
			float wide = p.b[i].x;
			if (wide <= 0.0 || (i == 2 && p.term.y != 0.0)) continue;
			bool plane = p.b[i].w > 2.0;
			float end = p.b[i].w - (plane ? 4.0 : 0.0);
			vec3 out_ = plane ? p.a[i].xyz : v - p.a[i].xyz;
			float l = plane ? dot(v, out_) : length(out_);
			if (!plane) out_ /= max(l, 1e-4);
			float s = (l - p.a[i].w) / wide;
			if (abs(s) > 3.0) continue;
			float crest = exp(-s * s);
			// the stone seen through the shell stands a little along its normal
			vec3 q = v - out_ * (p.b[i].y * wide * 0.8 * s * crest * far);
			if (q.z < -0.05) off += seen(q) - uv;
			// the light gathered on its crest, a line a third of its width
			float along = dot(face, out_);
			float line = exp(-9.0 * s * s) * p.b[i].z * far * smoothstep(GRAZE.x, GRAZE.y, 1.0 - along * along);
			gain += 4.0 * line;
			ember += (end > 0.5 ? ANA : end < -0.5 ? KATA : vec3(0.29, 0.31, 0.35)) * line;
		}
		if (p.term.y != 0.0) {
			vec3 feet = v - p.a[2].xyz;
			float l = length(feet);
			float w = smoothstep(RING_NEAR.x, RING_NEAR.y, l) * (1.0 - smoothstep(p.b[2].z, p.a[2].w, l)) * far;
			float ph = p.b[2].x * (sqrt(l * l + p.b[2].y * p.b[2].y) - p.b[2].y) - p.term.z;
			vec3 q = v - feet / max(l, 1e-4) * (p.term.y * sin(ph) * w);
			if (q.z < -0.05) off += seen(q) - uv;
			float on = w * p.b[2].w;
			float line = pow(max(cos(ph), 0.0), 12.0) * on;
			gain += CREST * line;
			ember += (p.term.y > 0.0 ? ANA : KATA) * 0.6 * line;
			dark += TROUGH * pow(max(-cos(ph), 0.0), 2.0) * on;
		}
	}
	off = clamp(off, vec2(-0.09), vec2(0.09));
	if (off != vec2(0.0)) {
		// no silhouette doubled: what the bent way meets must stand about as deep
		float d2 = texture(depth, uv + off).r;
		float m1 = p.cam.w / (d + p.cam.z);
		off *= d2 > 1e-7 ? 1.0 - smoothstep(EDGE.x, EDGE.y, abs(p.cam.w / (d2 + p.cam.z) - m1) / m1) : 0.0;
	}
	// past the frame's edge the frame folded back, never its last pixel drawn out
	vec3 c = textureLod(frame, 1.0 - abs(1.0 - abs(at + off)), 0.0).rgb;
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = c * (1.0 - dark) * (1.0 + gain * KNEE / (KNEE + lum)) + ember * (EMBER * lum * KNEE / (KNEE + lum));
	if (p.term.w != 0.0) {
		vec2 m = vec2(n.x * size.x / size.y, n.y);
		float along = dot(m, vec2(-SLAM_WAY.y, SLAM_WAY.x));
		float side = dot(m, SLAM_WAY);
		// each slab's edge broken in teeth, the two out of step
		float gap = mix(SLAM.x, SLAM.y, abs(p.term.w)) + TEETH.x * (abs(fract(along * TEETH.y + (side > 0.0 ? 0.37 : 0.0)) - 0.5) + 0.4 * abs(fract(along * TEETH.y * 3.7 + (side > 0.0 ? 0.11 : 0.6)) - 0.5));
		float past = (abs(side) - gap) / LIP.x;
		c = mix(mix(c, c * SLAB, smoothstep(0.0, 0.5, past)), (p.term.w > 0.0 ? LIP_ANA : LIP_KATA) * LIP.y, abs(p.term.w) * exp(-past * past));
	}
	imageStore(color, px, vec4(c, 1.0));
}

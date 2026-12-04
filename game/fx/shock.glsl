#[compute]
#version 450
// T2314: space bent by a mechanic's move: the drawn frame read again through shells of bent space that stand in the
// world (a sphere growing from a place, a plane sweeping the room: the cut), each met by depth, so stone bends where the
// shell crosses it and the light gathers on its crest; a train of small shells about his feet while his slice moves
// along w (outward ana, inward kata); his whole view bulged or pinched as a lens (a bowl tipped, a blink drawn).

// m between the crests of the train, where from his feet it starts and is whole, where it ends
#define WAVE 1.6
#define WAVE_NEAR vec2(0.6, 1.8)
#define WAVE_FAR vec2(9.0, 18.0)
// m from the eye inside which no shell bends: his hand, his lantern
#define HAND vec2(0.6, 0.9)
// the ends' colours (Slide4.CHALK_ANA, CHALK_KATA), the light they add on a crest
const vec3 ANA = vec3(0.35, 0.283, 0.219);
const vec3 KATA = vec3(0.246, 0.3, 0.364);
#define EMBER 0.5
// the luminance at which stone takes the whole of it: light is gathered, never made (dust beside the cut holds depth too)
#define LIT 0.012
// a bent sample is let go as the stone it meets stands this share of the pixel's depth nearer or farther (from, whole)
#define EDGE vec2(0.2, 0.45)

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image2D color;
layout(set = 0, binding = 1) uniform sampler2D frame;
layout(set = 0, binding = 2) uniform sampler2D depth;

layout(push_constant, std430) uniform Shock {
	vec4 a[3]; // a sphere: its middle (view), its radius; a plane: its normal (view), how far it is from the eye along it;
	           // a[2] while the train runs: his feet (view)
	vec4 b[3]; // m wide (0: none), bend (a share of its width), light, the end (1 ana, -1 kata, 0 none) + 4: a plane
	vec4 cam;  // the projection's P00, P11, P22, P32 (reverse z, y down)
	vec4 term; // bulge (under 0 a pinch), the train's height (m), its phase (rad)
} p;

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
	float d = texture(depth, uv).r;
	vec2 off = vec2(0.0);
	float gain = 0.0;
	vec3 ember = vec3(0.0);
	if (d > 1e-7) {
		float m = p.cam.w / (d + p.cam.z);
		vec3 v = vec3(n.x / p.cam.x, n.y / p.cam.y, -1.0) * m;
		float far = smoothstep(HAND.x, HAND.y, m);
		for (int i = 0; i < 3; i++) {
			float wide = p.b[i].x;
			if (wide <= 0.0) continue;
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
			float line = exp(-9.0 * s * s) * p.b[i].z * far;
			gain += 2.5 * line;
			ember += (end > 0.5 ? ANA : end < -0.5 ? KATA : vec3(0.29, 0.31, 0.35)) * line;
		}
		if (p.term.y != 0.0) {
			vec3 feet = v - p.a[2].xyz;
			float l = length(feet);
			float w = smoothstep(WAVE_NEAR.x, WAVE_NEAR.y, l) * (1.0 - smoothstep(WAVE_FAR.x, WAVE_FAR.y, l)) * far;
			float ph = l * 6.2831853 / WAVE - p.term.z;
			vec3 q = v - feet / max(l, 1e-4) * (p.term.y * sin(ph) * w);
			if (q.z < -0.05) off += seen(q) - uv;
			float line = pow(max(cos(ph), 0.0), 8.0) * w * min(abs(p.term.y) * 8.0, 1.0);
			gain += 2.0 * line;
			ember += (p.term.y > 0.0 ? ANA : KATA) * 0.35 * line;
		}
	}
	off = clamp(off, vec2(-0.06), vec2(0.06));
	if (off != vec2(0.0)) {
		// no silhouette doubled: what the bent way meets must stand about as deep
		float d2 = texture(depth, uv + off).r;
		float m1 = p.cam.w / (d + p.cam.z);
		off *= d2 > 1e-7 ? 1.0 - smoothstep(EDGE.x, EDGE.y, abs(p.cam.w / (d2 + p.cam.z) - m1) / m1) : 0.0;
	}
	// past the frame's edge the frame folded back, never its last pixel drawn out
	vec3 c = textureLod(frame, 1.0 - abs(1.0 - abs(at + off)), 0.0).rgb;
	imageStore(color, px, vec4(c * (1.0 + gain) + ember * (EMBER * min(dot(c, vec3(0.2126, 0.7152, 0.0722)) / LIT, 1.0)), 1.0));
}

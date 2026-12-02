shader_type spatial;
// A moth (Moth4.mesh) in four flat tones (pale wing, light and warm grey, dark body): its half toward the light it flies
// to a tone lighter, all of it dimmer far from that light; wings stepping between three poses (up, mid, down).
render_mode unshaded, cull_disabled;

// The light it flies to, world.
uniform vec3 aim;

// INSTANCE_CUSTOM: phase (0..TAU), pose steps a second, the share of it the slice cuts.
varying float kind;
varying float out_;
varying vec2 at;
varying vec3 world;
varying vec3 middle;

const vec3 PALE = vec3(0.42, 0.37, 0.28);
const vec3 GREY = vec3(0.2, 0.175, 0.14);
const vec3 WARM = vec3(0.085, 0.074, 0.06);
const vec3 DARK = vec3(0.018, 0.015, 0.012);
const float POSES[4] = float[4](0.95, 0.2, -0.45, 0.2);

void vertex() {
	kind = UV.x;
	out_ = UV.y;
	at = UV2;
	if (kind > 0.5 && kind < 2.5) {
		int n = int(floor(TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x * 0.6366198)) % 4;
		float a = POSES[n] * (kind > 1.5 ? 0.85 : 1.0);
		float x = abs(VERTEX.x);
		float s = sign(VERTEX.x);
		VERTEX.y += x * sin(a);
		VERTEX.x = s * x * cos(a);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	middle = MODEL_MATRIX[3].xyz;
}

void fragment() {
	bool lit = dot(world - middle, aim - middle) > 0.0;
	vec3 c = DARK;
	if (kind > 0.5 && kind < 1.5) {
		// a wavy crossline and a dusky margin on the forewing
		bool mark = abs(at.x - 0.48 - 0.05 * sin(at.y * 18.0)) < 0.035 || out_ > 0.9;
		c = lit && !mark ? PALE : WARM;
	} else if (kind < 2.5 && kind > 1.5) {
		c = lit ? GREY : WARM;
	}
	ALBEDO = c * mix(0.3, 1.0, exp(-0.6 * length(aim - middle)));
}

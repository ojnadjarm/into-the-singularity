shader_type spatial;
// A painted flame on a card that faces the eye about its own up: five strokes, each one tone (a blue root, three
// orange tongues, a white core), new shapes 8 times a second; the card's foot is its origin.
render_mode unshaded, cull_disabled, fog_disabled, skip_vertex_transform;

// Strokes a second.
uniform float rate = 8.0;
// The card's width over its height.
uniform float aspect = 0.6;
// Pixels high it never falls under.
uniform float least = 5.0;
uniform vec3 core : source_color = vec3(1.0, 0.97, 0.86);
uniform vec3 body : source_color = vec3(0.96, 0.56, 0.14);
uniform vec3 flank : source_color = vec3(0.82, 0.3, 0.07);
uniform vec3 root : source_color = vec3(0.2, 0.4, 0.86);
// Over 1 the core burns past white.
uniform float gain = 1.6;
instance uniform float seed = 0.0;

varying flat float beat;

float rnd(float n) {
	return fract(sin(n * 127.1 + beat * 311.7) * 43758.5453);
}

// A brush dab from its foot at o: h high, w half across (side: its left's share of that), leaning, with a kink half
// way up; its outline is flats, not a curve.
float stroke(vec2 p, vec2 o, float h, float w, float side, float lean, float kink) {
	float t = (p.y - o.y) / h;
	float x = p.x - o.x - lean * t - kink * max(t - 0.45, 0.0);
	float half = w * min(t / 0.14, 1.0) * (t < 0.5 ? 1.0 - 0.5 * t : 1.5 * (1.0 - t));
	return step(0.0, t) * step(t, 1.0) * step(-half * side, x) * step(x, half * (2.0 - side));
}

void vertex() {
	float own = seed + fract(float(INSTANCE_ID) * 0.6180340);
	beat = floor(TIME * rate + own * 8.0) + own * 57.0;
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 up = MODEL_MATRIX[1].xyz / size;
	vec3 eye = INV_VIEW_MATRIX[3].xyz - at;
	vec3 right = normalize(cross(up, eye));
	float px = size * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / length(eye);
	size *= max(1.0, least / px);
	// a little toward the eye: before its own glow, behind its cage's near bars
	VERTEX = (VIEW_MATRIX * vec4(at + (right * VERTEX.x + up * VERTEX.y) * size + normalize(eye) * 0.03 * size, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(normalize(eye), 0.0)).xyz;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * aspect, 1.0 - UV.y);
	float lean = (rnd(1.0) - 0.5) * 0.22;
	float kink = (rnd(2.0) - 0.5) * 0.4;
	float high = 0.7 + 0.24 * rnd(3.0);
	float side = 0.7 + 0.6 * rnd(13.0);
	vec3 c;
	if (stroke(p, vec2(lean * 0.3, 0.14), high * (0.4 + 0.16 * rnd(4.0)), 0.034, side, lean * 0.7, kink * 0.5) > 0.5) {
		c = core * gain;
	} else if (stroke(p, vec2(0.0, 0.05), high, 0.075, side, lean, kink) > 0.5) {
		c = body;
	} else if (stroke(p, vec2(-0.09, 0.04), 0.34 + 0.3 * rnd(5.0), 0.045, 1.3, -0.04 + (rnd(6.0) - 0.5) * 0.14, (rnd(7.0) - 0.5) * 0.3)
			+ stroke(p, vec2(0.09, 0.04), 0.32 + 0.32 * rnd(8.0), 0.045, 0.7, 0.04 + (rnd(9.0) - 0.5) * 0.14, (rnd(10.0) - 0.5) * 0.3) > 0.5) {
		c = flank;
	} else if (stroke(p, vec2((rnd(11.0) - 0.5) * 0.03, 0.0), 0.24 + 0.07 * rnd(12.0), 0.1, 1.0, 0.0, 0.0) > 0.5) {
		c = root;
	} else {
		discard;
	}
	ALBEDO = c;
}

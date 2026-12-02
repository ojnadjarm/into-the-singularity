shader_type spatial;
// A shaft of light laid in as paint: one card through a spot's axis (the light's own -z), turned about it to face the
// eye, its strokes dragged down the rays, each of one tone and hue, loaded at its head and dry at its tail; unshaded:
// its light's colour and falloff are given.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

// Tangent of the cone's half angle.
uniform float spread = 0.5;
// Rays across the beam; a stroke's length by the beam's width where it lies.
uniform float rays = 16.0;
uniform float long = 6.0;
uniform float gain = 1.0;
// Its light: linear colour times energy, its falloff's power, its share at the slice's w.
uniform vec3 light = vec3(1.0);
uniform float decay = 1.0;
uniform float here = 1.0;
// m down the beam under which its strokes thin out toward the light.
uniform float reach = 3.0;
// How far a stroke leaves the light's colour for violet or for green-blue.
uniform float hue = 0.5;

varying vec2 at;
varying float seen;

vec3 hash3(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

void vertex() {
	at = vec2(VERTEX.x, -VERTEX.z);
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec2 n = normalize(eye.xy);
	VERTEX = vec3(-n.y * VERTEX.x, n.x * VERTEX.x, VERTEX.z);
	// seen down its own axis it is no card
	seen = smoothstep(0.2, 0.5, length(eye.xy) / length(eye - VERTEX));
}

void fragment() {
	float u = at.x / (at.y * spread);
	// a stroke's cell: a ray, and along it a length that grows with the beam
	float v = log2(at.y) / log2(1.0 + long * spread * 2.0 / rays);
	float x = (u * 0.5 + 0.5) * rays;
	// the brush wavers as it is dragged
	x += 0.35 * (abs(fract(v * 0.31 + floor(x) * 0.37) - 0.5) - 0.25);
	float ray = floor(x);
	v += hash3(vec2(ray, 3.0)).x;
	vec3 h = hash3(vec2(ray, floor(v)));
	vec2 in_ = vec2(fract(x), fract(v)) - 0.5;
	// a stroke: loaded where the brush came down, dragged dry to its tail, where its bristles part
	float t = fract(v);
	vec3 b = hash3(vec2(floor(in_.x * 11.0 + 5.5) + ray * 11.0, floor(v) + 11.0));
	float body = mix(1.0, 0.25 + 0.75 * step(t * t, b.x), smoothstep(0.25, 0.7, t)) * (1.0 - 0.75 * t);
	float cover = (1.0 - smoothstep(0.34 + 0.12 * h.y, 0.5, abs(in_.x))) * smoothstep(0.0, 0.05 + 0.1 * b.y, t);
	// fewer toward the beam's edge: it breaks up, it is not cut
	float kept = step(0.4 + 0.6 * u * u, h.x);
	vec3 tint = mix(vec3(1.0), h.z > 0.5 ? vec3(0.75, 0.6, 1.5) : vec3(0.55, 1.1, 1.2), hue * abs(2.0 * h.z - 1.0));
	// near the eye a card is a wall
	float near = smoothstep(1.0, 4.0, length(VERTEX));
	ALBEDO = light * here * (1.0 - u * u) * pow(at.y, -decay) * tint * gain * cover * kept * body * (0.3 + 0.7 * h.y) * seen * near * at.y * at.y / (at.y * at.y + reach * reach);
}

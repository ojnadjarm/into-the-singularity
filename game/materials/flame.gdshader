shader_type spatial;
// A painted flame on two cards that face the eye about their own up: a warm white heart in an amber body laid in four
// soft-edged tones, tongues rising through it, and before it its glow, which lies over its cage's iron; UV: flame
// heights from the foot, at the cards' origin; UV2.x: 1 the glow's card.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, skip_vertex_transform;

// m high the flame, and the glow's card over it.
uniform float tall = 0.15;
uniform float card = 3.0;
// Pixels high the flame never falls under.
uniform float least = 5.0;
// m before the flame its glow stands: over its own cage.
uniform float before = 0.11;
uniform vec3 heart : source_color = vec3(1.0, 0.95, 0.82);
uniform vec3 pale : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 body : source_color = vec3(1.0, 0.68, 0.3);
uniform vec3 rim : source_color = vec3(0.82, 0.4, 0.13);
uniform vec3 air : source_color = vec3(0.9, 0.58, 0.26);
// Over 1 the heart burns past white.
uniform float gain = 1.5;
// The glow's light at the flame.
uniform float halo = 0.4;
// Flame heights a second its tongues rise.
uniform float rise = 1.5;
instance uniform float seed = 0.0;

varying flat float own;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	own = (seed + fract(float(INSTANCE_ID) * 0.6180340)) * 61.0;
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 up = MODEL_MATRIX[1].xyz / size;
	vec3 eye = INV_VIEW_MATRIX[3].xyz - at;
	vec3 right = normalize(cross(up, eye));
	float px = size * tall * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / length(eye);
	float grown = size * max(1.0, least / px);
	VERTEX = (VIEW_MATRIX * vec4(at + (right * VERTEX.x + up * VERTEX.y) * grown + normalize(eye) * (UV2.x > 0.5 ? before : 0.03 * tall) * size, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(normalize(eye), 0.0)).xyz;
}

// How far inside a drop p is (1 its axis, 0 its edge, under 0 outside): foot at 0, tip at 1, half across at its widest.
float drop(vec2 p, float across) {
	float up = clamp(p.y, 0.0, 1.0);
	float wide = across * 2.05 * pow(up, 0.6) * pow(1.0 - up, 0.8);
	return p.y < 0.0 || p.y > 1.0 ? -1.0 : max(1.0 - abs(p.x) / max(wide, 1e-4), -1.0);
}

void fragment() {
	// flame heights: x from its axis, y from its foot
	vec2 p = UV;
	float t = TIME;
	// its breath: slow, never the same twice
	float high = 0.8 + 0.09 * sin(t * 1.7 + own) + 0.05 * sin(t * 4.3 + own * 1.7) + 0.12 * (noise(vec2(t * 2.2, own)) - 0.5);
	float up = clamp(p.y / high, 0.0, 1.0);
	float lean = (0.1 * sin(t * 1.1 + own * 2.3) + 0.05 * sin(t * 2.9 + own)) * up * up;
	if (UV2.x > 0.5) {
		vec2 g = (p - vec2(lean * 0.4, 0.4 * high)) / vec2(1.0, 1.3);
		float r = dot(g, g);
		ALBEDO = air * halo * (0.9 + 0.1 * high / 0.8) * (0.7 * exp(-r * 14.0) + 0.3 * exp(-r * 3.0)) * smoothstep(0.5 * card, 0.3 * card, length(p - vec2(0.0, 0.5)));
		ALPHA = 0.0;
	} else {
		// tongues rising through it bend it more the higher
		vec2 flow = vec2(p.x * 4.0 + own, p.y * 2.2 - t * rise);
		float lick = noise(flow) - 0.5 + 0.5 * (noise(flow * 2.3 + 3.0) - 0.5);
		float x = p.x - lean - lick * 0.2 * up;
		// the brush: long dabs that rise with it
		float dab = noise(vec2(p.x * 26.0 + own, p.y * 6.0 - t * rise * 0.7)) - 0.5;
		float f = drop(vec2(x, p.y / high), 0.19);
		// a second tongue beside the first, coming and going
		float side = sin(t * 0.7 + own) > 0.0 ? 1.0 : -1.0;
		float second = 0.45 + 0.3 * noise(vec2(t * 1.3, own + 9.0));
		f = max(f, drop(vec2(x - side * (0.02 + 0.07 * up + 0.1 * lick * up), p.y / (high * second)), 0.13) - 0.12);
		f += (noise(flow * vec2(1.7, 1.4) + 7.0) - 0.5) * 0.65 * up + dab * 0.2 * step(-0.9, f);
		// hot low about the wick, cooler up the tongues and out to the edge
		float heat = f * (1.0 - 0.62 * up) * smoothstep(-0.02, 0.16, up) + dab * 0.06;
		float e = min(fwidth(heat), 0.1) + 0.03;
		vec3 c = mix(rim, body, smoothstep(0.1 - e, 0.1 + e, heat));
		c = mix(c, pale, smoothstep(0.26 - e, 0.26 + e, heat));
		c = mix(c, heart * gain, smoothstep(0.45 - e, 0.45 + 3.0 * e, heat));
		float a = smoothstep(-0.12, 0.1, f) * smoothstep(0.0, 0.12, up);
		// thin at the foot, where the wick shows
		a *= 0.5 + 0.5 * smoothstep(0.0, 0.25, up);
		ALBEDO = c * a;
		ALPHA = a;
	}
}

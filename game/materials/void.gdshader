shader_type sky;
// The void (Void4): where nothing is drawn, the rest of the Well far off (tools/void_bake.gd's faces, a cube a baked
// w, one giving way to the next as the slice's w goes) under a false night sky laid in strokes: indigo and violet, a
// pale band across it, star points, a cold glow from far below; its lamps steady points.

// A cube a baked w; rgb the far stone's light times exposure, a what the haze lets through of it.
uniform samplerCubeArray far : source_color, filter_linear;
// w between two cubes.
uniform float every = 2.0;
uniform float exposure = 4.0;
// Over the room's own haze.
uniform float gain = 1.0;
// The sky's two darks and its band's two colours; the glow from below; their light: the darks', the band's, far below.
uniform vec3 indigo : source_color = vec3(0.1, 0.16, 0.6);
uniform vec3 violet : source_color = vec3(0.36, 0.14, 0.62);
uniform vec3 pale : source_color = vec3(0.3, 0.62, 0.85);
uniform vec3 rose : source_color = vec3(0.7, 0.35, 0.75);
uniform vec3 haze : source_color = vec3(0.16, 0.42, 0.62);
uniform float level = 0.0035;
uniform float band = 0.02;
uniform float deep = 0.02;
// The band's pole, and stars a quarter turn of sky.
const vec3 POLE = vec3(0.34, 0.5, 0.8);
const float STARS = 150.0;
// A lamp: codes over lamp_lo are flame, brighter by lamp at full code.
uniform float lamp_lo = 0.5;
uniform float lamp = 6.0;
global uniform float slice_w;

vec3 hash3(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// A direction on a square, whole and without a pole (an octahedron unfolded).
vec2 square(vec3 d) {
	d /= abs(d.x) + abs(d.y) + abs(d.z);
	return d.y >= 0.0 ? d.xz : (1.0 - abs(d.zx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.z >= 0.0 ? 1.0 : -1.0);
}

// The night at d: a stroke's one tone of the dark, of the band where it crosses, of the glow below; over it the stars.
vec3 night(vec3 d) {
	vec2 o = square(d);
	vec2 q = vec2(o.x + 0.6 * o.y, o.y - 0.6 * o.x) * vec2(9.0, 26.0);
	float row = floor(q.y);
	q.x += fract(row * 0.7548777);
	vec3 h = hash3(vec2(floor(q.x), row));
	vec2 in_ = fract(q) - 0.5;
	vec2 bar = abs(in_) - vec2(0.44 - 0.1 * abs(fract(in_.y * 4.0 + h.z * 9.0) - 0.5), 0.3 + 0.2 * h.y);
	float cover = clamp(0.5 - max(bar.x / (fwidth(q.x) + 1e-5), bar.y / (fwidth(q.y) + 1e-5)), 0.0, 1.0);
	float across = dot(d, normalize(POLE)) + 0.2 * (h.x - 0.5);
	float in_band = exp(-across * across / 0.03) * step(0.35, h.y);
	float down = clamp(0.2 - 0.8 * d.y, 0.0, 1.0);
	vec3 c = mix(indigo, violet, h.z) * level * (0.6 + 0.8 * h.x) + mix(pale, rose, h.x) * band * in_band * h.z
		+ haze * deep * down * down * down * (0.5 + h.y);
	c *= mix(0.55, 1.0, cover);
	// a star: a round dab at its own place in its cell, most faint, a few bright
	vec2 s = o * STARS;
	vec3 k = hash3(floor(s) + 17.0);
	float r = length(s - floor(s) - 0.2 - 0.6 * k.xy);
	float size = 0.05 + 0.09 * k.z * k.z;
	// never under 3 px across: a thinner point shimmers; its light kept
	float px = fwidth(s.x);
	float wide = max(size, 1.5 * px);
	float star = (1.0 - smoothstep(wide - px, wide + px, r)) * step(0.88, k.x) * size * size / (wide * wide);
	return c + star * mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.85, 0.7), step(0.9, k.y)) * (0.008 + 0.24 * k.z * k.z * k.z);
}

void sky() {
	float k = slice_w / every;
	float i = mod(floor(k), 3.0);
	// a baked w holds a while, then gives way to the next
	float t = smoothstep(0.3, 0.7, fract(k));
	vec4 c = textureLod(far, vec4(EYEDIR, t < 1.0 ? i : mod(i + 1.0, 3.0)), 0.0);
	if (t > 0.0 && t < 1.0) {
		c = mix(c, textureLod(far, vec4(EYEDIR, mod(i + 1.0, 3.0)), 0.0), t);
	}
	float flame = clamp((max(c.r, max(c.g, c.b)) - lamp_lo) / (1.0 - lamp_lo), 0.0, 1.0);
	// a grain under one code against the dark's steps
	float grain = 0.98 + 0.04 * fract(dot(FRAGCOORD.xy, vec2(0.7548777, 0.5698403)));
	COLOR = gain * (c.rgb / exposure * (1.0 + lamp * flame) + night(EYEDIR) * grain * (1.0 - c.a));
}

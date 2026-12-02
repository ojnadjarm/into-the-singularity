shader_type spatial;
// A far place in the void (Vista4): flat faces in decided tones under the pillar's light, its own lamp's warm pool,
// the void's air over it by distance; it closes to nothing as the slice leaves its w.
render_mode unshaded, cull_disabled, fog_disabled;

global uniform float slice_w;
// The pillar's light; xyz a point on its upright axis (world), w the m its light halves in.
uniform vec3 key = vec3(0.0);
uniform vec4 column = vec4(0.0, 0.0, 0.0, 200.0);
// Light from below and from above, a lamp's, the air's colour and the m it takes over in.
uniform vec3 below = vec3(0.0);
uniform vec3 above = vec3(0.0);
uniform vec3 warm = vec3(0.0);
uniform vec3 air = vec3(0.0);
uniform float air_m = 600.0;
// m a lamp's pool reaches, by its place's size.
uniform float pool = 9.0;

varying vec3 at;
varying vec4 lamp;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// Smooth value noise: a tone that wanders, no cell shows.
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	// UV: its w and half its thickness along w; CUSTOM0 its middle; CUSTOM1 its lamp and the lamp's strength
	float t = clamp(abs(slice_w - UV.x) / UV.y, 0.0, 1.0);
	float s = sqrt(1.0 - t * t * t * t);
	VERTEX = CUSTOM0.xyz + (VERTEX - CUSTOM0.xyz) * s;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lamp = vec4((MODEL_MATRIX * vec4(CUSTOM0.xyz + (CUSTOM1.xyz - CUSTOM0.xyz) * s, 1.0)).xyz, CUSTOM1.w * s);
}

void fragment() {
	vec3 n = cross(dFdx(at), dFdy(at));
	n = normalize(n + vec3(0.0, 1e-9, 0.0));
	vec3 eye = CAMERA_POSITION_WORLD - at;
	if (dot(n, eye) < 0.0) {
		n = -n;
	}
	vec2 d = column.xz - at.xz;
	float fall = column.w / (column.w + length(d));
	fall *= fall;
	// a pillar lights from all its height: a tread's top and underside take some
	float l = dot(n, normalize(vec3(d.x, 0.0, d.y))) + 0.3 * abs(n.y);
	// a face is in the light, turned from it, or in shadow: three tones, no ramp
	float tone = l > 0.5 ? 1.0 : (l > 0.05 ? 0.42 : 0.0);
	vec3 light = key * tone * fall + mix(below, above, n.y * 0.5 + 0.5);
	vec3 to_lamp = lamp.xyz - at;
	float d2 = dot(to_lamp, to_lamp);
	float r = pool * lamp.w + 1e-4;
	light += warm * step(1e-3, lamp.w) * (0.25 + 0.75 * max(dot(n, to_lamp) * inversesqrt(d2 + 1e-4), 0.0)) / (1.0 + d2 / (r * r));
	float a = noise(at * 0.13);
	float b = noise(at * 0.37 + 9.0);
	vec3 c = COLOR.rgb * light * (0.78 + 0.44 * a) * mix(vec3(1.1, 0.97, 0.88), vec3(0.88, 0.98, 1.14), b);
	c += COLOR.rgb * COLOR.a * 2.5;
	ALBEDO = mix(air, c, exp(-length(eye) / air_m));
}

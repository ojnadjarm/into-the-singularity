shader_type spatial;
// The light spell's ball as his slice cuts it (Spell4): a ball of light in 4D, lit all through. The cut shows the
// part of it his slice holds: through its middle a heart past white inside turning filaments; off its middle (dw)
// only its outer shells, thinner and in the colour of the side it lies on; a crisp limb.
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 tint = vec3(1.0, 0.8, 0.5);
// The cut's w off the ball's middle, a share of its radius (-1..1).
uniform float dw = 0.0;
// The colours of w's two ways: a filament takes the one of the side it has turned to.
uniform vec3 ana : source_color = vec3(0.9, 0.64, 0.3);
uniform vec3 kata : source_color = vec3(0.3, 0.55, 0.95);

const int STEPS = 6;

varying vec3 own;
varying vec3 eye;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	own = VERTEX;
	eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(own - eye);
	// the chord of the cut the eye's line runs, in the ball's own radius
	float cut = sqrt(max(0.0, 1.0 - dw * dw));
	float chord = max(0.0, -2.0 * dot(own, d));
	float c = cos(TIME * 0.7);
	float s = sin(TIME * 0.7);
	vec3 light = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		vec3 q = (own + d * chord * (float(i) + 0.5) / float(STEPS)) * cut;
		// its place in the 4D ball: how deep it lies, whichever way
		float deep = sqrt(dot(q, q) + dw * dw);
		// the filaments turn in the plane of x and w, so a cut off the middle shows other ones
		float turned = q.x * s + dw * c;
		vec3 p = vec3(q.x * c - dw * s, q.y, q.z) * 3.4 + vec3(0.0, TIME * 0.5, turned * 3.4);
		vec3 hue = mix(tint, mix(kata, ana, smoothstep(-0.45, 0.45, turned)), 0.6);
		float n = noise(p);
		float vein = pow(1.0 - abs(2.0 * n - 1.0), 6.0);
		float heart = exp(-deep * deep * 44.0);
		float mid = exp(-pow((deep - 0.5) * 4.5, 2.0));
		float skin = exp(-pow((deep - 0.9) * 9.0, 2.0));
		light += vec3(1.0, 0.97, 0.92) * heart * 14.0 + hue * vein * (mid * 3.6 + skin * 2.0) + hue * hue * skin * 0.3;
	}
	light *= chord * cut / float(STEPS);
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// the limb: a thin bright line where the cut ends
	float limb = pow(1.0 - face, 4.0) * 1.6 + smoothstep(0.32, 0.0, face) * 0.9;
	ALBEDO = (pow(tint, vec3(3.0)) * 0.05 + light + tint * limb) * (0.94 + 0.06 * sin(TIME * 31.0));
}

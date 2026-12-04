shader_type spatial;
// The light spell's ball as his slice cuts it (Spell4): a white heart past white, its limb in the colour of the side
// it lies on, veins of light turning over it.
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 tint = vec3(1.0, 0.8, 0.5);
// Over 1 it burns past white.
uniform float heat = 2.0;

varying vec3 own;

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
}

void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float vein = noise(own * 3.5 + vec3(0.0, TIME * 1.7, TIME * 0.9)) * noise(own * 7.0 - vec3(TIME * 2.3, 0.0, TIME));
	vein = smoothstep(0.1, 0.4, vein);
	// light all through: filaments over a bright body, a heart past white, its limb deep in its colour
	float heart = smoothstep(0.35, 1.0, face);
	vec3 deep = pow(tint, vec3(3.0)) * 1.3;
	vec3 c = mix(tint * (0.8 + 1.3 * vein), deep, pow(1.0 - face, 1.5)) + vec3(1.0, 0.98, 0.95) * heat * heart * heart;
	ALBEDO = c * (0.9 + 0.1 * sin(TIME * 31.0));
}

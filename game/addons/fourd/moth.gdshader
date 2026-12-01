shader_type spatial;
// A moth (Moth4.mesh): wings beat about its body; pale dusty scales mottled darker, a dark crossline and a kidney spot
// on each forewing, a dusky margin; light through the wings from behind; a faint glow of its own, brighter while it
// is a speck (its cut small).
render_mode cull_disabled, diffuse_lambert_wrap;

// INSTANCE_CUSTOM: phase, beats a second, the share of it the slice cuts.
varying float kind;
varying float out_;
varying float share;
varying vec2 at;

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
	kind = UV.x;
	out_ = UV.y;
	at = UV2;
	share = INSTANCE_CUSTOM.z;
	if (kind > 0.5 && kind < 2.5) {
		float lag = kind > 1.5 ? 0.35 : 0.0;
		float a = sin(TIME * INSTANCE_CUSTOM.y * 6.2831853 + INSTANCE_CUSTOM.x - lag) * 0.85 + 0.25;
		float x = abs(VERTEX.x);
		float s = sign(VERTEX.x);
		VERTEX.y += x * sin(a);
		VERTEX.x = s * x * cos(a);
		NORMAL = normalize(vec3(-s * sin(a), cos(a), 0.0));
	}
}

void fragment() {
	vec3 pale = vec3(0.32, 0.3, 0.26);
	vec3 dusk = vec3(0.085, 0.075, 0.062);
	vec3 c = pale;
	if (kind < 0.5) {
		c = mix(dusk, pale, 0.45);
	} else if (kind < 2.5) {
		float m = noise(at * 9.0) * 0.6 + noise(at * 23.0) * 0.4;
		c = mix(pale, dusk, smoothstep(0.45, 0.9, m) * 0.5);
		if (kind < 1.5) {
			// a wavy crossline, a kidney spot, a dusky outer margin
			float line = 1.0 - smoothstep(0.0, 0.035, abs(at.x - 0.48 - 0.05 * sin(at.y * 18.0)));
			float spot = 1.0 - smoothstep(0.05, 0.08, length((at - vec2(0.66, 0.1)) * vec2(1.0, 1.6)));
			float edge = smoothstep(0.8, 0.98, out_);
			c = mix(c, dusk, max(max(line * 0.7, spot * 0.6), edge * 0.45));
		} else {
			c = mix(c * 1.05, dusk, smoothstep(0.45, 0.6, length(at)) * 0.35);
		}
		c *= mix(0.7, 1.0, smoothstep(0.05, 0.3, out_));
	} else {
		c = dusk * 1.4;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	BACKLIGHT = kind > 0.5 && kind < 2.5 ? c * 0.7 : vec3(0.0);
	EMISSION = pale * (0.01 + 0.8 * (1.0 - share) * (1.0 - share));
}

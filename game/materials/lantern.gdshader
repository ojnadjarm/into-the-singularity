shader_type spatial;
// A lantern's iron: lit by the world as any iron, and by its own flame (at its origin) in three flat tones; a bar is a
// dragged brush line, wider and thinner by turns, here and there lifted (UV: across it, m along it).
render_mode cull_disabled;

uniform vec3 albedo : source_color = vec3(0.03, 0.03, 0.034);
uniform vec3 warm : source_color = vec3(1.0, 0.56, 0.2);
// The flame's light on it: 0 hooded.
instance uniform float lit = 1.0;
// m from the flame at which its light on the iron is whole.
uniform float near = 0.08;
// 0: the rendered look, plain iron: no dabs, no flat tones.
uniform float painted = 1.0;

varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = NORMAL;
}

void fragment() {
	// dabs along the bar, each its own width; one in twelve the brush left out
	vec3 d = floor(vec3(UV.y * 140.0, at.x * 55.0, at.z * 55.0));
	float w = fract(sin(dot(d, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	if (painted > 0.0 && abs(UV.x) > (w < 0.08 ? 0.0 : 0.6 + 0.4 * w)) discard;
	vec3 n = FRONT_FACING ? face : -face;
	float k = max(dot(normalize(n), normalize(-at)), 0.0) * min(1.0, near * near / dot(at, at));
	// dabs a centimetre wide, three long, along the iron: each takes the flame its own way and its own warmth
	vec3 g = floor(at * vec3(90.0, 30.0, 90.0));
	float h = fract(sin(dot(g, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	h = painted > 0.0 ? h : 0.5;
	k *= 0.55 + 0.9 * h;
	float tone = painted > 0.0 ? (k > 0.55 ? 1.0 : (k > 0.2 ? 0.35 : (k > 0.04 ? 0.08 : 0.0))) : min(k, 1.0);
	ALBEDO = albedo * (0.7 + 0.6 * h);
	EMISSION = warm * vec3(1.0, 0.8 + 0.4 * h, 0.6 + 0.8 * h) * lit * tone * 0.32;
}

// The world's light on it never burns it out beside its flame.
void light() {
	DIFFUSE_LIGHT += min(LIGHT_COLOR * ATTENUATION, vec3(4.0)) * max(dot(NORMAL, LIGHT), 0.0) / PI;
	// its faces toward a light in one flat tone, so dark iron still reads
	SPECULAR_LIGHT += min(LIGHT_COLOR * ATTENUATION, vec3(1.0)) * step(0.5, dot(NORMAL, LIGHT)) * 0.05;
}

shader_type spatial;
// A lantern's iron: lit by the world as any iron, and by its own flame (at its origin) in three flat tones.
render_mode cull_disabled;

uniform vec3 albedo : source_color = vec3(0.03, 0.03, 0.034);
uniform vec3 warm : source_color = vec3(1.0, 0.56, 0.2);
// The flame's light on it: 0 hooded.
instance uniform float lit = 1.0;
// m from the flame at which its light on the iron is whole.
uniform float near = 0.08;

varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec3 n = FRONT_FACING ? face : -face;
	float k = max(dot(normalize(n), normalize(-at)), 0.0) * min(1.0, near * near / dot(at, at));
	float tone = k > 0.55 ? 1.0 : (k > 0.2 ? 0.35 : (k > 0.04 ? 0.08 : 0.0));
	ALBEDO = albedo;
	EMISSION = warm * lit * tone * 0.32;
}

// The world's light on it never burns it out beside its flame.
void light() {
	DIFFUSE_LIGHT += min(LIGHT_COLOR * ATTENUATION, vec3(4.0)) * max(dot(NORMAL, LIGHT), 0.0) / PI;
	// its faces toward a light in one flat tone, so dark iron still reads
	SPECULAR_LIGHT += min(LIGHT_COLOR * ATTENUATION, vec3(1.0)) * step(0.5, dot(NORMAL, LIGHT)) * 0.05;
}

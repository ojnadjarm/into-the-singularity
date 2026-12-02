shader_type spatial;
// A mote of lit dust, or a flame's glow: a soft warm disc that faces the eye; a mote drifts.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.42);
uniform float gain = 0.35;
// m a mote wanders; 0: it stays and is the same for all.
uniform float drift = 0.25;
// How fast the disc falls off from its middle.
uniform float soft = 1.0;

// m past which a mote is not drawn, fading over the half before it: none speckles the far view.
uniform float far = 14.0;

varying float seed;
varying float near;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = drift > 0.0 ? fract(sin(dot(at, vec3(12.9898, 78.233, 37.719))) * 43758.5453) : 1.0;
	at += drift * sin(TIME * (0.07 + 0.1 * seed) + 6.2832 * vec3(seed, fract(seed * 7.0), fract(seed * 13.0)));
	// never under a pixel and a half across
	float px = length(MODEL_MATRIX[0].xyz) * 2.0 * length(VERTEX.xy) * 0.707 * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
	float size = max(1.0, 1.5 / px);
	near = drift > 0.0 ? 1.0 - smoothstep(0.5 * far, far, length((VIEW_MATRIX * vec4(at, 1.0)).xyz)) : 1.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2], vec4(at, 1.0));
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = tint * gain * (0.4 + 0.6 * seed) * pow(1.0 - smoothstep(0.0, 1.0, d), soft) * near;
}

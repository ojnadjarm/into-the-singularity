shader_type spatial;
// The slide cue's chalk (Slide4): a stroke whose edges break and wander, skipping in places, the floor's tooth showing
// through. UV: x m along the stroke, y across (-1..1); UV2.x the stroke's seed; COLOR: its chalk (linear), a its fade.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(vec2(i, 0.0)), hash(vec2(i + 1.0, 0.0)), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = UV.x;
	float seed = UV2.x;
	if (abs(UV.y) > 0.5 + 0.5 * noise(along * 90.0 + seed)) discard;
	if (along > 0.04 && noise(along * 20.0 + seed * 3.1) < 0.05) discard;
	// wrapped: sin() of the hash loses itself past ~1e6 on the Iris Xe and drops whole strokes
	vec3 t = mod(floor(world * 220.0), 289.0);
	vec2 tooth = vec2(dot(t, vec3(1.0, 57.0, 113.0)), t.y);
	if (hash(tooth + seed) < 0.22) discard;
	ALBEDO = COLOR.rgb * (0.8 + 0.2 * hash(tooth * 1.37));
	ALPHA = COLOR.a;
}

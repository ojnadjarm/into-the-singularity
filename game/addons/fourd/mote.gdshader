shader_type spatial;
// A moth's mote or a moth too thin to draw (Moth4.View): a disc facing the eye, never under its least pixels across. A
// mote hangs HANG s where it was shed, sinking and fading, cut by the slice as a moth is and tinted lightly ochre ana of
// the slice, blue kata. COLOR: its light; INSTANCE_CUSTOM: least pixels across, when shed, its w, 1 for a point.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

global uniform float slice_w;
// The View's clock (s).
uniform float now;
const float HANG = 0.3;
const float SINK = 0.06;
const float REACH = 0.3;
const vec3 ANA = vec3(1.0, 0.342, 0.051);
const vec3 KATA = vec3(0.101, 0.38, 1.0);
const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);

varying vec3 light;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	light = COLOR.rgb;
	if (INSTANCE_CUSTOM.w < 0.5) {
		float age = now - INSTANCE_CUSTOM.y;
		float dw = (INSTANCE_CUSTOM.z - slice_w) / REACH;
		float left = age >= 0.0 && age < HANG && abs(dw) < 1.0 ? (1.0 - age / HANG) * sqrt(1.0 - dw * dw) : 0.0;
		vec3 side = dw > 0.0 ? ANA : KATA;
		light = mix(light, side * dot(light, LUM) / dot(side, LUM), 0.35 * clamp(abs(dw) * 3.0, 0.0, 1.0)) * left;
		at.y -= SINK * min(age, HANG);
	}
	// a hidden one has no scale (length() of a zero vector can be NaN here)
	float r2 = dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	float r = r2 > 1e-12 ? sqrt(r2) : 0.0;
	float px = 2.0 * r * PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * 0.5 / length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
	float size = r > 0.0 ? max(1.0, INSTANCE_CUSTOM.x / px) : 0.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * r * size, INV_VIEW_MATRIX[1] * r * size, INV_VIEW_MATRIX[2], vec4(at, 1.0));
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = light * (1.0 - smoothstep(0.5, 1.0, d));
}

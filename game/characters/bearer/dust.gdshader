shader_type spatial;
// The bearer's dust (T2315): puffs kicked from the floor by his steps and grains of his stone that fall off him, each landing in a little puff; each faces the eye.
// Instance (world): origin its start, its basis his (x his side, y his up, z ahead) by m it falls (a grain; a puff 1); INSTANCE_CUSTOM: born (s on now's clock),
// kind (1 a grain; a puff: 0 off his +x foot, -0.5 off his -x foot), its own number, s it lasts.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float now = 0.0;
uniform vec3 tint : source_color = vec3(0.3, 0.285, 0.265);
// the sky's light it keeps in the dark, as his rim
uniform vec3 fill = vec3(0.0);

varying float cover;
varying float grain;

void vertex() {
	float t = now - INSTANCE_CUSTOM.r;
	float life = INSTANCE_CUSTOM.a;
	float seed = INSTANCE_CUSTOM.b;
	grain = step(0.75, INSTANCE_CUSTOM.g);
	float side = INSTANCE_CUSTOM.g < -0.25 ? -1.0 : 1.0;
	vec3 o = MODEL_MATRIX[3].xyz;
	float drop = length(MODEL_MATRIX[1].xyz);
	mat3 b = mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz) / drop;
	vec3 up = b[1];
	// a puff kicked out ahead and to its foot's side; a grain drifts a little as it falls
	float a = (fract(seed * 3.7) - 0.5) * 2.4;
	vec3 v = grain > 0.5 ? b * (vec3(fract(seed * 5.3), 0.0, fract(seed * 8.9)) - 0.5) * 0.2 : b * vec3(side * 0.6 + sin(a) * 0.5, 0.0, 0.7 + cos(a) * 0.3) * mix(0.25, 0.6, fract(seed * 11.1));
	float alive = step(0.0, t) * step(t, life);
	vec3 at;
	float size;
	if (grain > 0.5) {
		float land = sqrt(drop / 4.9);
		float fall = min(4.9 * t * t, drop);
		at = o - up * fall + v * min(t, land);
		float after = t - land;
		// in the air a chip of stone, on the floor a puff of its dust
		grain = step(after, 0.0);
		size = after < 0.0 ? 0.014 : mix(0.03, 0.14, 1.0 - exp(-4.0 * after));
		cover = after < 0.0 ? 0.95 : 0.4 * (1.0 - smoothstep(0.0, 0.9, after));
	} else {
		float s = (1.0 - exp(-3.2 * t)) / 3.2;
		at = o + v * s + up * (0.06 * t + 0.03 * sin(t * 2.0 + seed * 20.0));
		size = mix(0.06, 0.36, 1.0 - exp(-2.2 * t)) * (0.7 + 0.6 * fract(seed * 7.3));
		cover = 0.3 * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.2 * life, life, t));
	}
	float away = length((VIEW_MATRIX * vec4(at, 1.0)).xyz);
	// never under a pixel and a half across
	float px = size * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / max(away, 0.01);
	size *= max(1.0, 1.5 / max(px, 1e-4)) * alive;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2], vec4(at, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = tint * (grain > 0.5 ? 0.45 : 1.0);
	ROUGHNESS = 1.0;
	EMISSION = fill * (grain > 0.5 ? 1.0 : 1.6);
	ALPHA = cover * (grain > 0.5 ? step(d, 1.0) : (1.0 - smoothstep(0.0, 1.0, d)) * (0.75 + 0.25 * sin(UV.x * 9.0 + UV.y * 7.0)));
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * 0.7;
}

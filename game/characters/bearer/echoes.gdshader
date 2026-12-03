shader_type spatial;
// The bearer's echoes (T2283): him in the slices beside ours (slot), peeling off, his top trailing, then snapping back; stone crumbling the farther out.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
#define ECHOES
#include "res://characters/bearer/phase.gdshaderinc"

uniform sampler2D stone_orh : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 0.76, 0.52);
uniform float strength = 0.2;
uniform float slot = 1.0;

varying float away;
varying vec3 at;

void vertex() {
	at = VERTEX;
	float far = abs(slot);
	float e = event() - 0.07 * VERTEX.y * far;
	float o = 1.0 - pow(1.0 - clamp(e / 0.45, 0.0, 1.0), 3.0);
	away = o * (1.0 - smoothstep(0.62, 0.68, e));
	float rest = 0.08 + 0.03 * sin(clock * 1.3 + slot * 2.0);
	float shake = 0.04 * sin(clock * 37.0 + slot * 2.0 + VERTEX.y * 6.0);
	VERTEX += ASIDE * slot * 0.5 * unrest * (rest + away * (0.92 + shake));
}

void fragment() {
	float far = abs(slot) * 0.5;
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	float grain = texture(stone_orh, at.xy * 1.3 + at.z).b;
	float gone = mix(0.25, 0.62, away * far);
	ALBEDO = tint;
	ALPHA = strength * (0.05 + 0.95 * rim) * smoothstep(gone, gone + 0.12, grain) * mix(0.35, 1.0, away) * (1.25 - 0.5 * far);
}

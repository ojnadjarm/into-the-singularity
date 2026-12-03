shader_type spatial;
// The bearer's ghost (T2285): all of him in a slice beside ours, a pale outline of him, eaten away the farther in w; plain in a slide, bright in a snap.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
#define ECHOES
#include "res://characters/bearer/phase.gdshaderinc"

uniform sampler2D stone_orh : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.62);
uniform float slot = 1.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX = echo_at(VERTEX, NORMAL, slot, 0.3);
}

void fragment() {
	float far = abs(slot);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 5.0);
	float grain = texture(stone_orh, at.xy * 1.3 + at.z).b;
	// only the slices he trails into show whole, the nearer the plainer
	float side = slide * slot >= 0.0 ? 1.0 : 0.3;
	float level = side * (0.2 * unrest + 0.3 * abs(slide) + 0.9 * burst) * (1.4 - 0.4 * far);
	ALBEDO = tint;
	ALPHA = (0.012 + 1.6 * rim) * smoothstep(0.12 * far, 0.12 * far + 0.25, grain) * level;
}

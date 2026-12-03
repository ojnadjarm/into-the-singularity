shader_type spatial;
// The lantern's light smeared through w (T2285): a streak from its flame toward the slices beside ours, long on the side he trails into, wide in a snap.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
#define ECHOES
#include "res://characters/bearer/phase.gdshaderinc"

uniform vec3 glow : source_color = vec3(1.0, 0.56, 0.2);
uniform float side = 1.0;

varying float level;

void vertex() {
	float trail = slide * side >= 0.0 ? 1.0 : 0.25;
	level = 0.12 * unrest + trail * 0.8 * abs(slide) + 0.9 * burst;
	float reach = 1.5 * open() * (0.4 + 0.6 * trail);
	// the quad from the flame out: x 0..1 along the streak
	VERTEX = ASIDE * side * (UV.x * reach) + vec3(0.0, (0.5 - UV.y) * (0.11 + 0.1 * burst), 0.0);
}

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float streak = 0.6 + 0.4 * sin(UV.y * 40.0 + clock * 11.0) * sin(UV.x * 9.0 - clock * 6.0);
	ALBEDO = glow;
	ALPHA = level * across * across * (1.0 - UV.x) * (1.0 - UV.x) * streak;
}

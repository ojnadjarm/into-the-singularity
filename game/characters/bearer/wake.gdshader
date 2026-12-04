shader_type spatial;
// The bearer's wake (T2288): his outline in a slice beside ours (slot), left by an event.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
#define EVENT
#include "res://characters/bearer/phase.gdshaderinc"
#include "res://characters/bearer/rig.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.62);
uniform float slot = 1.0;

varying vec3 at;
varying float level;

void vertex() {
	at = VERTEX;
	level = wake(VERTEX, NORMAL, slot);
	float down = rig_down(VERTEX.y);
	float low = smoothstep(RIG_HEM + 0.1, RIG_HEM - 0.1, VERTEX.y);
	rig(VERTEX, NORMAL, 0.0);
	// T2317: in a slide his wisps stand in the slices beside ours too, fanned out along w, the far ones fainter
	// T2321: stronger and close to him, phasing out of his own body rather than standing apart
	if (level == 0.0) {
		level = abs(rig_slide) * 1.1 / (abs(slot) * abs(slot)) * low;
		VERTEX += RIG_ASIDE * sign(slot) * abs(rig_slide) * (0.03 + 0.05 * abs(slot)) * (0.5 + down);
	}
}

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0);
	// no texture read: four of him blended over the frame is his dearest moment
	float grain = 0.5 + 0.5 * sin(at.y * 23.0 + at.x * 17.0) * sin(at.z * 19.0 - at.y * 7.0);
	ALBEDO = tint;
	ALPHA = (0.06 + 1.5 * rim) * (0.5 + grain) * level * rig_wisp(at, FRAGCOORD.xy).x;
}

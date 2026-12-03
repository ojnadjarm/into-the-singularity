shader_type spatial;
// The bearer's echoes (T2285): him in a slice beside ours (slot): only the chunks of him that went there, stone with burning eaten edges.
render_mode cull_back;
#define ECHOES
#include "res://characters/bearer/phase.gdshaderinc"

uniform sampler2D stone_orh : filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.15, 0.145, 0.15);
uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.42);
uniform float slot = 1.0;

varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX;
	face = NORMAL;
	VERTEX = echo_at(VERTEX, NORMAL, slot, 0.0);
}

void fragment() {
	vec3 d = drift(at);
	float grain = texture(stone_orh, at.xy * 1.6 + at.z).b;
	float away = gone(d, slot, grain);
	if (away > 0.5) {
		discard;
	}
	// farther in w, paler and thinner
	float far = abs(slot) - 1.0;
	ALBEDO = tint * (0.6 + 0.8 * grain) * (1.0 + 0.5 * far);
	ROUGHNESS = 0.95;
	// the rock's relief on his coarse shape
	vec3 n = normalize(face);
	vec2 r = (abs(n.y) > 0.6 ? texture(stone_normal, at.xz * 1.25).rg : texture(stone_normal, vec2(at.x + at.z, at.y) * 1.25).rg) * 2.0 - 1.0;
	NORMAL = normalize(NORMAL + 0.8 * (mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * vec3(r.x, r.y * (1.0 - abs(n.y)), r.y * abs(n.y)))));
	EMISSION = glow * tear_light(d, slot, away);
}

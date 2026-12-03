shader_type spatial;
// The bearer's light inside a cut: a warm section seen through the gap, dim at its edge (COLOR.r).
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 glow : source_color = vec3(1.0, 0.56, 0.22);
uniform float strength = 0.6;
uniform sampler2D stone_orh : filter_linear_mipmap, repeat_enable;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float veins = texture(stone_orh, at.xz * 6.0 + at.y).b;
	ALBEDO = glow * strength * (0.04 + 0.96 * COLOR.r * COLOR.r * COLOR.r) * (0.35 + 0.65 * smoothstep(0.3, 0.7, veins));
}

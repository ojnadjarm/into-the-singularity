shader_type spatial;
// The bearer's stone: the rooms' stone by its own three sides, his light leaking about each cut (COLOR: 1 at a cut's rim).

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.42, 0.43, 0.47);
uniform float tile = 1.4;
uniform vec3 glow : source_color = vec3(0.55, 0.72, 1.0);
uniform float strength = 0.5;

varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX * tile;
	face = abs(NORMAL);
}

void fragment() {
	vec3 w = pow(face, vec3(4.0));
	w /= w.x + w.y + w.z;
	ALBEDO = tint * (texture(stone_albedo, at.zy).rgb * w.x + texture(stone_albedo, at.xz).rgb * w.y + texture(stone_albedo, at.xy).rgb * w.z);
	ROUGHNESS = 0.85;
	EMISSION = glow * strength * COLOR.r * COLOR.r * COLOR.r;
}

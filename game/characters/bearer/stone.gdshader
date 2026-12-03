shader_type spatial;
// The bearer's stone: the rooms' rock by its own three sides, darker; COLOR: r his light on a cut's face (deeper in, more), g how open the point is, b how proud an edge.

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.27, 0.275, 0.295);
uniform float tile = 0.8;
uniform float relief = 0.9;
uniform vec3 glow : source_color = vec3(1.0, 0.56, 0.22);
uniform float strength = 0.3;

varying vec3 at;
varying vec3 face;

void vertex() {
	at = VERTEX / tile;
	face = NORMAL;
}

void fragment() {
	vec3 n = normalize(face);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 rock = texture(stone_albedo, at.zy).rgb * w.x + texture(stone_albedo, at.xz).rgb * w.y + texture(stone_albedo, at.xy).rgb * w.z;
	vec2 nx = texture(stone_normal, at.zy).rg * 2.0 - 1.0;
	vec2 ny = texture(stone_normal, at.xz).rg * 2.0 - 1.0;
	vec2 nz = texture(stone_normal, at.xy).rg * 2.0 - 1.0;
	n = normalize(n + relief * (w.x * vec3(0.0, nx.y, nx.x) + w.y * vec3(ny.x, 0.0, ny.y) + w.z * vec3(nz.x, nz.y, 0.0)));
	NORMAL = normalize(mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * n));
	float open = COLOR.g;
	float wear = COLOR.b;
	float grey = dot(rock, vec3(0.2126, 0.7152, 0.0722)) * 2.0;
	ALBEDO = tint * mix(vec3(grey), rock * 2.0, 0.4) * mix(0.5, 1.0, open) * (1.0 + 0.9 * wear) ;
	ROUGHNESS = clamp(0.9 - 0.25 * wear, 0.3, 1.0);
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
	float k = COLOR.r;
	EMISSION = glow * strength * 0.7 * k * k * k * (0.4 + 1.2 * grey);
}

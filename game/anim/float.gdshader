shader_type spatial;
// World motion (T2308): a fragment of stone adrift: it turns slowly about its own axis and wanders a hand's width; a 4D shard, it swells and thins as the slice passes its w.
// INSTANCE_CUSTOM: its w, its reach along w, its own number, radians a second it turns.
render_mode shadows_disabled;

global uniform float slice_w;
uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.172, 0.173, 0.18);
// m it wanders
uniform float wander = 0.12;

varying vec3 at;
varying vec3 face;

void vertex() {
	float seed = INSTANCE_CUSTOM.b;
	float size = length(MODEL_MATRIX[0].xyz);
	at = VERTEX * size + seed * 31.0;
	face = NORMAL;
	float dw = (slice_w - INSTANCE_CUSTOM.r) / INSTANCE_CUSTOM.g;
	float section = sqrt(max(0.0, 1.0 - dw * dw));
	vec3 axis = normalize(vec3(fract(seed * 7.1), fract(seed * 13.3), fract(seed * 29.7)) - 0.5);
	float turn = TIME * INSTANCE_CUSTOM.a + seed * 40.0;
	VERTEX = (mix(axis * dot(axis, VERTEX), VERTEX, cos(turn)) + cross(axis, VERTEX) * sin(turn)) * section;
	NORMAL = mix(axis * dot(axis, NORMAL), NORMAL, cos(turn)) + cross(axis, NORMAL) * sin(turn);
	VERTEX += wander / size * sin(TIME * (0.11 + 0.13 * fract(seed * 3.7)) + 6.2832 * vec3(seed, fract(seed * 5.3), fract(seed * 11.9)));
}

void fragment() {
	vec3 n = normalize(face);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 rock = texture(stone_albedo, at.zy).rgb * w.x + texture(stone_albedo, at.xz).rgb * w.y + texture(stone_albedo, at.xy).rgb * w.z;
	vec2 nx = texture(stone_normal, at.zy).rg * 2.0 - 1.0;
	vec2 ny = texture(stone_normal, at.xz).rg * 2.0 - 1.0;
	vec2 nz = texture(stone_normal, at.xy).rg * 2.0 - 1.0;
	vec3 relief = w.x * vec3(0.0, nx.y, nx.x) + w.y * vec3(ny.x, 0.0, ny.y) + w.z * vec3(nz.x, nz.y, 0.0);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * relief));
	float grey = dot(rock, vec3(0.2126, 0.7152, 0.0722)) * 2.0;
	ALBEDO = tint * mix(vec3(grey), rock * 2.0, 0.15);
	ROUGHNESS = 0.88;
}

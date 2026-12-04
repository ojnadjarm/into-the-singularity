shader_type spatial;
// World motion (T2308): a chain hung from its top (the mesh's origin, down its -y), swaying as a pendulum of its own length, its foot a little behind its top.
// UV.x: 1 the piece at its foot. INSTANCE_CUSTOM: its w, its reach along w, its own number, m long.
render_mode shadows_disabled;

global uniform float slice_w;
uniform vec3 albedo : source_color = vec3(0.05, 0.045, 0.042);
// radians it swings each way
uniform float swing = 0.07;

varying vec3 at;

void vertex() {
	float seed = INSTANCE_CUSTOM.b;
	float len = INSTANCE_CUSTOM.a;
	at = VERTEX * 40.0 + seed;
	if (UV.x > 0.5) {
		VERTEX.y -= len;
	} else if (-VERTEX.y > len) {
		VERTEX = vec3(0.0, -len, 0.0);
	}
	float d = -VERTEX.y;
	float dw = (slice_w - INSTANCE_CUSTOM.r) / INSTANCE_CUSTOM.g;
	VERTEX.xz *= sqrt(max(0.0, 1.0 - dw * dw));
	float rate = sqrt(9.81 / len);
	float gust = 0.6 + 0.4 * sin(TIME * 0.13 + seed * 9.0);
	float lag = 0.8 * d / len;
	float turn = seed * 6.2832;
	vec2 way = vec2(cos(turn), sin(turn));
	vec2 off = d * swing * gust * (way * sin(TIME * rate + seed * 17.0 - lag) + vec2(-way.y, way.x) * 0.4 * sin(TIME * rate * 1.31 + seed * 5.0 - lag));
	VERTEX.xz += off;
	VERTEX.y += 0.5 * dot(off, off) / max(d, 0.05);
}

void fragment() {
	float h = fract(sin(dot(floor(at), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	ALBEDO = albedo * (0.7 + 0.6 * h);
	METALLIC = 0.8;
	ROUGHNESS = 0.5 + 0.3 * h;
}

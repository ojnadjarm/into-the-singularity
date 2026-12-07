shader_type spatial;
// The light spell's light in the air and on stone (Spell4's multimesh): INSTANCE_CUSTOM.x the kind (0 a glow, 1 a
// spark, 2 a mote, 4 a ball's corona, 5 its whole outline: cards facing the eye; 3 a mark and 7 a landing's light in
// its stone's cracks, lying on their stone; 6 a tail along its line; 8 the frame of a door gone beside his slice, on
// its plane), y its seed, z its light, w its age's share (a glow's: its heart's share; a tail's: its head's width, its
// end's in COLOR.a; a door's: its way's share).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

varying flat vec4 own;
varying flat vec3 col;
varying flat float end;
varying flat vec2 ext;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	own = INSTANCE_CUSTOM;
	col = COLOR.rgb;
	end = COLOR.a;
	ext = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	if (own.x > 5.5 && own.x < 6.5) {
		// a tail: along its line, turned about it to face the eye
		vec3 o = MODEL_MATRIX[3].xyz;
		vec3 along = MODEL_MATRIX[0].xyz;
		vec3 side = normalize(cross(along, INV_VIEW_MATRIX[3].xyz - o)) * length(MODEL_MATRIX[1].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(along, 0.0), vec4(side, 0.0), vec4(cross(normalize(along), side), 0.0), vec4(o, 1.0));
	} else if (own.x < 2.5 || (own.x > 3.5 && own.x < 5.5)) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	} else if (own.x < 7.5) {
		// a mark, a ring: drawn 6 cm nearer the eye, over their stone's relief
		float k = 1.0 - 0.06 / length(MODELVIEW_MATRIX[3].xyz);
		MODELVIEW_MATRIX = mat4(vec4(k, 0.0, 0.0, 0.0), vec4(0.0, k, 0.0, 0.0), vec4(0.0, 0.0, k, 0.0), vec4(0.0, 0.0, 0.0, 1.0)) * MODELVIEW_MATRIX;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	vec3 c = col;
	if (own.x > 7.5) {
		// a door's outline, in m off its edge: its frame a fine cut line, tool marks along it, lit a hand's width in, its
		// two bands, a veil that thins as it goes
		vec2 q = abs(p);
		vec2 in_m = (1.0 - q) * ext;
		float d = min(in_m.x, in_m.y);
		float tool = 0.3 + 0.7 * noise(vec2((in_m.x < in_m.y ? p.y * ext.y : p.x * ext.x) * 28.0, own.y));
		float band = exp(-pow((q.y - 0.565) * ext.y * 16.0, 2.0));
		a = 0.6 * exp(-pow((d - 0.05) * 90.0, 2.0)) * tool + 0.14 * exp(-max(d - 0.05, 0.0) * 9.0) * step(0.05, d);
		a += (0.16 * band + 0.02 + 0.06 * own.w * (1.0 - own.w)) * step(0.05, d);
		c = mix(col, vec3(1.0, 0.84, 0.66), 0.2);
	} else if (own.x < 0.5) {
		// a glow: a tight heart in a wide soft fall, six faint rays turning; a flash: a hard point, thin long rays
		float ang = atan(p.y, p.x) + own.y * 6.2832;
		float rays = 0.5 + 0.5 * cos(6.0 * ang + TIME * 0.8);
		float thin = pow(0.5 + 0.5 * cos(6.0 * ang), 24.0) + 0.5 * pow(0.5 + 0.5 * cos(10.0 * ang + 1.0), 40.0);
		a = own.w * exp(-r * r * mix(26.0, 200.0, own.w)) * (1.0 + own.w) + 0.3 * exp(-r * 3.4) * mix(0.85 + 0.15 * rays, 0.03 + 8.0 * thin, own.w);
		a *= 1.0 - smoothstep(0.75, 1.0, r);
	} else if (own.x < 1.5) {
		// a spark: a hard point that cools from white to its colour as it ages
		a = 1.0 - smoothstep(0.25, 1.0, r);
		c = mix(vec3(1.0, 0.95, 0.85), col, own.w);
		a *= 1.0 - own.w * own.w;
	} else if (own.x < 2.5) {
		// a mote hanging where the ball went by: it twinkles and goes out
		a = (1.0 - smoothstep(0.2, 1.0, r)) * (0.55 + 0.45 * sin(TIME * (5.0 + 9.0 * own.y) + 40.0 * own.y));
		a *= 1.0 - smoothstep(0.5, 1.0, own.w);
	} else if (own.x > 3.5 && own.x < 4.5) {
		// a ball's corona: nothing over its cut (the card is 3 of its radius), a tight fall off its limb, two fans
		// of thin rays turning against each other
		float off = max(r * 3.0 - 1.0, 0.0);
		float ang = atan(p.y, p.x);
		float rays = pow(0.5 + 0.5 * cos(7.0 * ang + own.y * 6.2832 + TIME * 0.9), 6.0) + 0.6 * pow(0.5 + 0.5 * cos(11.0 * ang - TIME * 1.3), 10.0);
		a = step(1.0, r * 3.0) * (0.55 * exp(-off * 5.0) + 0.5 * rays * exp(-off * 2.2) + 0.12 * exp(-off * 1.1));
		a *= 1.0 - smoothstep(0.8, 1.0, r);
	} else if (own.x > 4.5 && own.x < 5.5 || own.x > 6.5) {
		// the whole ball's outline about its cut (what of it lies beside his slice): a thin line,
		// dashes turning along it
		float ang = atan(p.y, p.x);
		float dash = 0.55 + 0.45 * cos(16.0 * ang + TIME * 1.6 + own.y * 6.2832);
		a = exp(-pow((r - 0.9) * 34.0, 2.0)) * dash + 0.25 * exp(-pow((r - 0.9) * 7.0, 2.0));
		// a landing's: no line, its light in the stone's cracks as it runs out, hard and thin, hottest where it met it
		if (own.x > 6.5) {
			vec2 way = p / max(r, 1e-3);
			float vein = pow(1.0 - abs(2.0 * noise(way * 5.0 + own.y * 31.0 + r * 0.5) - 1.0), 24.0);
			a = 2.5 * vein * pow(max(1.0 - r / 0.9, 0.0), 3.0);
			a *= 1.0 - own.w;
		}
		a *= 1.0 - own.w;
	} else if (own.x > 5.5) {
		// a tail: its head's width at one end, its end's at the other; light runs down it
		float u = UV.x;
		float wide = max(mix(end, own.w, u), 1e-3);
		float y = abs(p.y) / wide;
		float run = 0.6 + 0.4 * noise(vec2(u * 9.0 + TIME * 7.0, p.y * 4.0 + own.y * 9.0));
		a = (exp(-y * y * 3.0) * 0.5 + exp(-y * y * 40.0)) * step(y, 1.6) * u * u * run;
	} else {
		// a mark: a white heart that cools to embers in the stone's cracks, a ring where the ball met it
		float ang = atan(p.y, p.x);
		float crack = noise(vec2(ang * 2.6 + own.y * 17.0, r * 2.2)) * noise(vec2(ang * 5.3 - own.y * 9.0, r * 5.0 + 3.0));
		crack = smoothstep(0.1, 0.3, crack);
		float heart = exp(-r * r * 40.0);
		float vein = pow(1.0 - abs(2.0 * noise(vec2(ang * 4.0 + own.y * 31.0, r * 3.0)) - 1.0), 8.0) * exp(-r * 4.0);
		float ring = exp(-pow((r - 0.62) * 9.0, 2.0));
		float cool = own.w;
		float breath = 0.8 + 0.2 * sin(TIME * 2.6 + own.y * 6.2832) * noise(p * 4.0 + TIME * 0.7);
		a = (heart * (1.6 - 1.2 * cool) + ring * (0.45 - 0.25 * cool) * crack + 0.2 * crack * (1.0 - r) + vein * (1.2 - cool)) * breath;
		a *= (1.0 - smoothstep(0.8, 1.0, r)) * (1.0 - smoothstep(0.7, 1.0, cool));
		c = mix(vec3(1.0, 0.93, 0.8), col, clamp(cool * 3.0 + r * 0.8, 0.0, 1.0));
	}
	ALBEDO = c * a * own.z;
}

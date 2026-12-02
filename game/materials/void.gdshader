shader_type sky;
// The void (Void4): where nothing is drawn, the rest of the Well far off (tools/void_bake.gd's faces, a cube a baked
// w, one giving way to the next as the slice's w goes) in a quiet dark with a cold glow from far below; its lamps steady
// points.

// A cube a baked w; rgb the far stone's light times exposure, a what the haze lets through of it.
uniform samplerCubeArray far : source_color, filter_linear;
// w between two cubes.
uniform float every = 2.0;
uniform float exposure = 4.0;
// The far stone's light raised: it reads across the void.
uniform float lift = 14.0;
// Over the room's own haze.
uniform float gain = 1.0;
// The void's dark and the glow from far below; their light.
uniform vec3 indigo : source_color = vec3(0.1, 0.16, 0.6);
uniform vec3 haze : source_color = vec3(0.16, 0.42, 0.62);
uniform float level = 0.0025;
uniform float deep = 0.02;
// A far view's mist in veils about the level (Vista4); none: black.
uniform vec3 mist = vec3(0.0);
// A far view's round breach of cold light in a roof far above, the Well's mouth: xy its middle and z its radius, by
// the roof's height; w its light; none: 0.
uniform vec4 mouth = vec4(0.0);
// A lamp: codes over lamp_lo are flame, at lamp of its light, not lifted.
uniform float lamp_lo = 0.5;
uniform float lamp = 1.0;
global uniform float slice_w;

// The void at d: one quiet dark, a cold glow from far below; nothing drawn on it.
vec3 night(vec3 d) {
	float down = clamp(0.2 - 0.8 * d.y, 0.0, 1.0);
	vec3 c = indigo * level + haze * deep * down * down * down;
	if (mist.g > 0.0) {
		float az = atan(d.z, d.x);
		float veil = 0.5 + 0.5 * sin(d.y * 11.0 + 1.6 * sin(az * 2.0 + 1.0) + 0.8 * sin(az * 3.0));
		float low = (d.y + 0.1) / 0.3;
		c += mist * exp(-low * low) * mix(0.72, 1.0, veil);
	}
	if (mouth.w > 0.0 && d.y > 0.02) {
		// a round hole in a roof far above, seen from under and aside: where the ray meets the roof, by its height
		float r = length(d.xz / d.y - mouth.xy) / mouth.z;
		c += vec3(0.5, 0.68, 1.0) * mouth.w * (1.0 - smoothstep(0.94, 1.04, r) + 0.16 * exp(-r / 1.6));
	}
	return c;
}

void sky() {
	float k = slice_w / every;
	float i = mod(floor(k), 3.0);
	// a baked w holds a while, then gives way to the next
	float t = smoothstep(0.3, 0.7, fract(k));
	vec4 c = textureLod(far, vec4(EYEDIR, t < 1.0 ? i : mod(i + 1.0, 3.0)), 0.0);
	if (t > 0.0 && t < 1.0) {
		c = mix(c, textureLod(far, vec4(EYEDIR, mod(i + 1.0, 3.0)), 0.0), t);
	}
	float flame = clamp((max(c.r, max(c.g, c.b)) - lamp_lo) / (1.0 - lamp_lo), 0.0, 1.0);
	// a grain under one code against the dark's steps
	float grain = 0.98 + 0.04 * fract(dot(FRAGCOORD.xy, vec2(0.7548777, 0.5698403)));
	COLOR = gain * (c.rgb / exposure * mix(lift, lamp, flame) + night(EYEDIR) * grain * (1.0 - c.a));
}

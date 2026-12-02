shader_type sky;
// The void (Void4): where nothing is drawn, the rest of the Well far off (tools/void_bake.gd's faces, a cube a baked
// w, one giving way to the next as the slice's w goes) in a quiet dark with a cold glow from far below; its lamps steady
// points.

// A cube a baked w; rgb the far stone's light in its haze times exposure, a where stone is.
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
// A far view's painted sky (tools/sky_paint.py): a whole sphere in two halves, each from inside by xz / (1 + y) over
// dome_reach, about an axis leaning by LEAN (its cos and sin); its light; none: 0.
uniform sampler2D dome : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform sampler2D dome_under : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform float dome_reach = 2.3835;
uniform float dome_level = 0.0;
// Texels of a half's middle a pixel covers (1080p at the 0.75 scale).
uniform float dome_px = 1.2;
const vec2 LEAN = vec2(0.5817, 0.8134);
// Its veils (tools/sky_paint.py; rgb light, a what they hide), the near one and the far one, each a sphere about hub of
// veil_r m, sliding veil_drift m along drift a w of the slice: they shift against the stars as he moves.
uniform sampler2D veil_near : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform sampler2D veil_near_under : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform sampler2D veil_far : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform sampler2D veil_far_under : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform vec3 hub = vec3(0.0);
uniform vec2 veil_r = vec2(200.0, 450.0);
uniform vec2 veil_drift = vec2(25.0, 10.0);
uniform vec3 drift = vec3(0.8, 0.0, 0.6);
// Its nearer stars (tools/sky_paint.py): a shell a channel, r the farthest, each a sphere about hub of star_r m sliding
// star_drift m a w of the slice along a way of its own: the near shift against the far as he moves and slides.
uniform sampler2D stars : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D stars_under : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec3 star_r = vec3(260.0, 105.0, 44.0);
uniform vec3 star_drift = vec3(16.0, 11.0, 7.0);
const vec3 STAR_WAY[3] = {vec3(-0.6, 0.64, 0.48), vec3(0.3, -0.5, 0.81), vec3(0.7, 0.6, -0.39)};
const vec3 STAR_TINT[3] = {vec3(0.7, 0.82, 1.0), vec3(0.86, 0.92, 1.0), vec3(1.0, 0.9, 0.76)};
// Its black holes (tools/sky_paint.py's canvas: light, a what it hides): hole_at the way to each and the half of its
// canvas in radians, hole_x the canvas's x on the sky and the cos of how far its bending reaches (none: 2).
uniform sampler2D hole : source_color, hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform vec4 hole_at[3];
uniform vec4 hole_x[3];
uniform float hole_level = 2.2;
// A hole by the half of its canvas: its shadow's edge, how far the light about it bends, how far that reaches.
const float SHADOW = 0.1732;
const float LENS = 0.7;
const float REACH = 2.5;
// The eye (Void4.follow, each frame).
uniform vec3 eye = vec3(0.0);
// Spots that light the haze (Void4.follow): apex and the m down it its lit beam starts, axis and the tan of the half
// angle, light in the haze and the m its lit beam ends; how much of the sky a unit of that light hides.
uniform vec4 beam_at[4];
uniform vec4 beam_way[4];
uniform vec2 beam_light[4];
uniform float veil_hide = 0.02;
// m of the room's haze (its volumetric fog length).
const float AIR = 64.0;
// A far view's round breach of cold light in a roof far above, the Well's mouth: xy its middle and z its radius, by
// the roof's height; w its light; none: 0.
uniform vec4 mouth = vec4(0.0);
// A lamp: codes over lamp_lo are flame, at lamp of its light, not lifted.
uniform float lamp_lo = 0.5;
uniform float lamp = 1.0;
global uniform float slice_w;

// A painted sphere's halves at the direction d (the sphere's lean taken), at lod.
vec4 painted(sampler2D over, sampler2D under, vec3 d, float px, float coarser) {
	vec3 s = vec3(d.x, LEAN.x * d.y + LEAN.y * d.z, LEAN.x * d.z - LEAN.y * d.y);
	// the halves meet along a wandering line
	float up = s.y + 0.07 * s.x * s.z > 0.0 ? s.y : -s.y;
	vec2 uv = 0.5 + s.xz / ((1.0 + up) * dome_reach);
	// a half's canvas is finer toward its rim: a level up as a pixel comes to cover two texels
	float lod = clamp(px * 2.0 / (1.0 + up) - 1.5, 0.0, 1.0) + coarser;
	return up == s.y ? textureLod(over, uv, lod) : textureLod(under, uv, lod);
}

// Where the ray along d meets a sphere of r m about hub, slid by slide: its direction from hub.
vec3 veil_at(vec3 d, float r, vec3 slide) {
	vec3 o = eye - hub - slide;
	float b = dot(o, d);
	return normalize(o + d * (sqrt(max(b * b - dot(o, o) + r * r, 0.0)) - b));
}

// The sky's share seen through the lit haze of the shafts along d: the light hides it.
float clear(vec3 d) {
	float lit = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 u = beam_way[i].xyz;
		vec3 o = eye - beam_at[i].xyz;
		float b = dot(d, u);
		float sn = sqrt(max(1.0 - b * b, 1e-4));
		// the ray's nearest to the shaft's axis, within the haze: how far down the shaft, how far off it
		float t = clamp((b * dot(u, o) - dot(d, o)) / (sn * sn), 0.0, AIR);
		vec3 p = o + d * t;
		float s = dot(p, u);
		// its glow in the haze reaches past the cone's edge
		float r = max(1.5 * s * beam_way[i].w, 0.05);
		vec3 off = p - u * s;
		float q = max(1.0 - dot(off, off) / (r * r), 0.0) * step(beam_at[i].w, s) * step(s, beam_light[i].y);
		lit += beam_light[i].x * q * min(2.0 * r * sqrt(q) / sn, AIR) / max(s * s, 1.0);
	}
	return exp(-veil_hide * lit);
}

// A star's light by its dab's paint v: the brightest over white.
float shine(float v) {
	v *= v;
	return v * (1.0 + 6.0 * max(v - 0.5, 0.0));
}

// The void at d: one quiet dark, a cold glow from far below; a far view's painted sphere, its veils in front, or its
// mist over it.
vec3 night(vec3 d) {
	float down = clamp(0.2 - 0.8 * d.y, 0.0, 1.0);
	vec3 c = indigo * level + haze * deep * down * down * down;
	if (dome_level > 0.0) {
		// a hole bends the light that passes it: what lies along d is seen along b, the closer the more crowded
		vec3 b = d;
		vec4 h = vec4(0.0);
		float crowd = 0.0;
		for (int i = 0; i < 3; i++) {
			vec3 at = hole_at[i].xyz;
			float ext = hole_at[i].w;
			float c = dot(d, at);
			if (c > hole_x[i].w) {
				float th = acos(min(c, 1.0));
				vec3 t = (d - at * c) / max(sqrt(1.0 - c * c), 1e-4);
				float tc = SHADOW * ext;
				float x = max(th, 1.03 * tc);
				float fade = 1.0 - smoothstep(0.5 * REACH, REACH, th / ext);
				float be = th + LENS * ext * log(1.0 - tc / x) * fade;
				b = at * cos(be) + t * sin(be);
				crowd = log2(1.0 + fade * LENS * ext * tc / (x * (x - tc)));
				if (th < 1.42 * ext) {
					vec2 uv = 0.5 + th * vec2(dot(t, hole_x[i].xyz), dot(t, cross(at, hole_x[i].xyz))) / (2.0 * ext);
					h = textureLod(hole, uv, max(-log2(ext) - 0.3, 0.0));
				}
			}
		}
		vec3 p = painted(dome, dome_under, b, dome_px, crowd).rgb;
		// a star's dab is light, the paint about it is not; the farthest a little dimmer and colder
		p *= vec3(0.86, 0.9, 1.0) * (1.0 + 6.0 * max(dot(p, vec3(0.33)) - 0.5, 0.0));
		vec4 v = painted(veil_far, veil_far_under, veil_at(b, veil_r.y, drift * veil_drift.y * slice_w), 0.0, crowd);
		p = p * (1.0 - v.a) + v.rgb;
		vec3 far_stars = painted(stars, stars_under, veil_at(b, star_r.x, STAR_WAY[0] * star_drift.x * slice_w), 0.0, crowd).rgb;
		p += STAR_TINT[0] * shine(far_stars.r);
		v = painted(veil_near, veil_near_under, veil_at(b, veil_r.x, drift * veil_drift.x * slice_w), 0.0, crowd);
		p = p * (1.0 - v.a) + v.rgb;
		p += STAR_TINT[1] * shine(painted(stars, stars_under, veil_at(b, star_r.y, STAR_WAY[1] * star_drift.y * slice_w), 0.0, crowd).g);
		p += STAR_TINT[2] * shine(painted(stars, stars_under, veil_at(b, star_r.z, STAR_WAY[2] * star_drift.z * slice_w), 0.0, crowd).b);
		// the hole before them all: its disk's light, the hottest over white
		p = p * (1.0 - h.a) + h.rgb * hole_level * (1.0 + 3.0 * max(dot(h.rgb, vec3(0.33)) - 0.45, 0.0));
		c += p * dome_level * clear(d);
	}
	if (mist.g > 0.0) {
		// about the level by its bearing az (h its cos and sin): 1.6 sin(2 az + 1) + 0.8 sin(3 az)
		vec2 h = d.xz * inversesqrt(dot(d.xz, d.xz) + 1e-9);
		float veil = 0.5 + 0.5 * sin(d.y * 11.0 + 1.729 * h.x * h.y + 1.346 * (h.x * h.x - h.y * h.y) + 0.8 * h.y * (3.0 - 4.0 * h.y * h.y));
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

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
// Its stars (T2245): crisp points, the brightest with a soft glow, each twinkling of its own, laid where
// tools/sky_paint.py's density says they crowd (r: 0..2 as 0..1); two layers at the sky's own distance and one on a
// sphere about hub of star_r m sliding star_drift m a w of the slice along STAR_WAY: a drift as he slides through w.
uniform sampler2D stars : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D stars_under : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float star_r = 260.0;
uniform float star_drift = 16.0;
const vec3 STAR_WAY = vec3(-0.6, 0.64, 0.48);
// A layer: cells along a cube face's edge, stars a cell where they crowd most, the light of its faintest and brightest;
// and its cube's turn (so no two layers share a seam).
const vec4 STAR_LAYER[3] = {vec4(256.0, 0.5, 0.1, 0.55), vec4(64.0, 0.32, 0.45, 2.6), vec4(144.0, 0.4, 0.12, 0.7)};
const mat3 STAR_TURN[3] = {mat3(vec3(-0.1562, -0.7486, -0.6444), vec3(-0.2739, -0.5940, 0.7564), vec3(-0.9490, 0.2947, -0.1123)),
	mat3(vec3(-0.2222, 0.8543, -0.4700), vec3(-0.5536, 0.2862, 0.7821), vec3(0.8026, 0.4340, 0.4093)),
	mat3(vec3(-0.0238, -0.7636, 0.6452), vec3(0.9413, 0.2003, 0.2717), vec3(-0.3367, 0.6138, 0.7140))};
// cold blue, warm white, blue-white, rose, amber
const vec3 STAR_TINT[5] = {vec3(0.72, 0.83, 1.0), vec3(1.0, 0.92, 0.8), vec3(0.88, 0.92, 1.0), vec3(1.0, 0.75, 0.85), vec3(1.0, 0.82, 0.6)};
// The gas's flow (s a cycle of two shifted reads, each fading out as it shifts most), its swirls about the blooms
// (way, rad a s) and about a hole (rad a s at its rim, as the disk turns).
const float GAS_CYCLE = 14.0;
const vec4 SWIRL[5] = {vec4(0.334, 0.387, -0.859, 0.019), vec4(-0.702, -0.551, 0.451, -0.016), vec4(0.199, 0.845, 0.497, 0.015),
	vec4(-0.242, 0.167, 0.956, -0.018), vec4(0.756, -0.605, -0.252, 0.016)};
const float PULL = 0.011;
// Its black holes (tools/sky_paint.py's canvases, a layer each: light, a what it hides; T2246: all three hung, a the
// halo, b the maelstrom, c the gyre): hole_at the way to each and the half of its canvas in radians, hole_x the
// canvas's x on the sky and the cos of how far its bending reaches (none: 2).
const int HOLES = 3;
uniform sampler2DArray hole : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 hole_at[HOLES];
uniform vec4 hole_x[HOLES];
// How its disk moves on the canvas (rg: 0.5 + canvas widths a s / 2 FLOW; tools/sky_paint.py), read over a cycle of
// HOLE_CYCLE s as the gas's.
uniform sampler2DArray hole_flow : filter_linear, repeat_disable;
const float FLOW = 0.03;
const float HOLE_CYCLE = 5.0;
uniform float hole_level = 2.2;
// Soft noise, four tiling fields (grain.png): the gas's billows and the wisps a hole draws in.
uniform sampler2D noise : hint_default_black, filter_linear_mipmap, repeat_enable;
// A hole by the half of its canvas: its shadow's edge, how far the light about it bends (T2246: strong, the sky's
// ring wide of its disk), how far that reaches.
const float SHADOW = 0.1732;
const float LENS = 1.3;
const float REACH = 2.5;
// T2630: the gas deeper: what is dimmer than x sinks, what is brighter glows, by y, within z and w.
const vec4 DEEP_GAS = vec4(0.12, 0.6, 0.3, 1.8);
// The stars' sphere turns (rad a s, about STAR_AXIS): they pass behind the holes.
const float STAR_TURNING = 0.003;
const vec3 STAR_AXIS = vec3(0.48, 0.6, -0.64);
// A far light falls across the sky every FALL s, for FALL_S of them.
const float FALL = 21.0;
const float FALL_S = 3.5;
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

// A unit hash of p, four of them.
vec4 hash4(vec3 p) {
	vec4 q = fract(p.xyzx * vec4(0.1031, 0.103, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

// Layer k's stars about q (a unit direction), qx and qy its step a pixel across and down (fp the longer), dens how they
// crowd there: their light, each star round on the screen; by a hole (arc: 0..1, px the sky's own angle a pixel) drawn
// out along its lens into an arc.
vec3 star_layer(int k, vec3 q, vec3 qx, vec3 qy, float fp, float dens, float arc, float px) {
	vec4 l = STAR_LAYER[k];
	q = STAR_TURN[k] * q;
	qx = STAR_TURN[k] * qx;
	qy = STAR_TURN[k] * qy;
	// a way on the sky as pixels across and down
	float gxx = dot(qx, qx);
	float gxy = dot(qx, qy);
	float gyy = dot(qy, qy);
	mat2 to_px = inverse(mat2(vec2(gxx, gxy), vec2(gxy, gyy)) + mat2(1e-12));
	vec3 a = abs(q);
	float f = a.x >= a.y && a.x >= a.z ? (q.x > 0.0 ? 0.0 : 1.0) : (a.y >= a.z ? (q.y > 0.0 ? 2.0 : 3.0) : (q.z > 0.0 ? 4.0 : 5.0));
	vec2 uv = f < 2.0 ? q.yz / a.x : (f < 4.0 ? q.xz / a.y : q.xy / a.z);
	// cells of near one angle over the face
	vec2 x = (atan(uv) * (2.0 / PI) + 0.5) * l.x;
	float cell = 0.5 * PI / l.x;
	// a cell wider than a few pixels, or none: its stars fade rather than break
	float fade = 1.0 - smoothstep(0.3, 0.6, fp / cell);
	vec3 light = vec3(0.0);
	if (fade <= 0.0) {
		return light;
	}
	float sg = mod(f, 2.0) < 0.5 ? 1.0 : -1.0;
	vec2 base = floor(x - 0.5);
	for (int i = 0; i < 4; i++) {
		vec2 c = base + vec2(float(i & 1), float(i >> 1));
		if (c.x < 0.0 || c.y < 0.0 || c.x >= l.x || c.y >= l.x) {
			continue;
		}
		vec4 h = hash4(vec3(c, f * 1013.0 + float(k) * 7919.0));
		float take = clamp((l.y * dens - h.z) * 40.0 + 0.5, 0.0, 1.0);
		if (take <= 0.0) {
			continue;
		}
		vec2 t = tan(((c + 0.15 + 0.7 * h.xy) / l.x - 0.5) * (0.5 * PI));
		vec3 s = normalize(f < 2.0 ? vec3(sg, t) : (f < 4.0 ? vec3(t.x, sg, t.y) : vec3(t, sg)));
		vec3 off = q - s;
		vec2 o = to_px * vec2(dot(off, qx), dot(off, qy));
		float r2 = dot(o, o);
		r2 = mix(r2, min(r2, dot(off, off) / (px * px)), arc);
		vec4 e = hash4(vec3(c, f * 1013.0 + float(k) * 7919.0 + 0.5));
		// most small and faint, a few large and bright
		float rare = e.x * e.x * e.x * e.x;
		// in pixels
		float size = max(0.6, rare * cell * (k == 1 ? 0.07 : 0.0) / fp);
		float core = exp(-0.5 * r2 / (size * size)) * 0.36 / (size * size);
		float gw = max(2.5, 3.0 * size);
		float glow = k == 1 ? 0.12 * rare * exp(-0.5 * r2 / (gw * gw)) : 0.0;
		// twinkling, slow and of its own
		float w = 0.7 + 2.0 * e.z;
		float ph = 6.2832 * e.w;
		float tw = 1.0 + (0.2 + 0.35 * e.y) * (0.6 * sin(TIME * w + ph) + 0.4 * sin(TIME * w * 1.73 + 2.0 * ph));
		// a few far ones swell and sink, slow
		float beat = max(sin(TIME * 0.35 * w + ph), 0.0);
		tw += k == 1 && e.y > 0.9 ? 2.5 * beat * beat * beat * beat : 0.0;
		vec3 tint = h.w < 0.4 ? STAR_TINT[0] : (h.w < 0.7 ? STAR_TINT[1] : (h.w < 0.85 ? STAR_TINT[2] : (h.w < 0.94 ? STAR_TINT[3] : STAR_TINT[4])));
		light += tint * mix(l.z, l.w, rare) * tw * take * (core + glow);
	}
	return light * fade;
}

// The gas's way at b, radians a s: slow swirls about the blooms, and about each hole a whirl falling in.
vec3 gas(vec3 b) {
	vec3 v = vec3(0.0);
	for (int k = 0; k < 5; k++) {
		vec3 c = SWIRL[k].xyz;
		v += SWIRL[k].w * exp((dot(b, c) - 1.0) * 6.0) * cross(c, b);
	}
	for (int i = 0; i < HOLES; i++) {
		vec3 at = hole_at[i].xyz;
		float ext = hole_at[i].w;
		vec3 off = b - at * dot(b, at);
		float sn = max(length(off), 1e-4);
		float pull = PULL * ext / 0.6 * (1.0 - smoothstep(0.2 * ext, 1.8 * ext, sn)) * step(hole_x[i].w, 1.5);
		v += pull * (cross(at, b) / sn - 0.35 * off / sn);
	}
	return v;
}

// The gas at b flowing: two reads of the painted sphere shifted along its way, each faded out as it shifts most, their
// cycles staggered over the sky so it never breathes as one.
vec3 flowing(vec3 b, float crowd) {
	vec3 v = gas(b) * GAS_CYCLE;
	float ph = TIME / GAS_CYCLE + 0.5 * sin(2.3 * b.x + 1.1) * sin(1.9 * b.y + 0.3) + 0.25 * sin(1.7 * b.z + 2.0);
	float p0 = fract(ph);
	float p1 = fract(ph + 0.5);
	vec3 a = painted(dome, dome_under, normalize(b - v * (p0 - 0.5)), dome_px, crowd).rgb;
	vec3 c = painted(dome, dome_under, normalize(b - v * (p1 - 0.5)), dome_px, crowd).rgb;
	// billows drifting through it, two fields crossing
	vec3 n = b * b;
	float t = 0.004 * TIME;
	float fine = n.z * textureLod(noise, b.xy * 0.9 + vec2(t, -t), 1.0).r * textureLod(noise, b.yx * 1.3 - vec2(0.7 * t, t), 1.0).g
		+ n.x * textureLod(noise, b.yz * 0.9 + vec2(-t, t), 1.0).g * textureLod(noise, b.zy * 1.3 + vec2(t, 0.7 * t), 1.0).r
		+ n.y * textureLod(noise, b.zx * 0.9 + vec2(t, t), 1.0).r * textureLod(noise, b.xz * 1.3 - vec2(t, 0.7 * t), 1.0).g;
	return mix(c, a, 1.0 - abs(2.0 * p0 - 1.0)) * (0.55 + 1.8 * fine);
}

// A far light falling slowly across the sky along b, now and then: its head and the trail behind it.
float falling(vec3 b) {
	float n = floor(TIME / FALL);
	float t = TIME - n * FALL;
	if (t > FALL_S) {
		return 0.0;
	}
	vec4 h = hash4(vec3(n, 17.0, 3.0));
	vec3 from = normalize(h.xyz * 2.0 - 1.0 + vec3(0.0, 0.6, 0.0));
	vec3 way = normalize(cross(from, vec3(h.w - 0.5, 0.4, h.z - 0.5)));
	vec3 off = b - normalize(from + way * 0.11 * t);
	float back = -dot(off, way);
	float side = dot(off, off) - back * back;
	return exp(-side / 1.2e-6) * step(0.0, back) * exp(-back / 0.035) * smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(FALL_S - 1.2, FALL_S, t));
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
		float arc = 0.0;
		float wisp = 0.0;
		// the light from close by its edge comes dim and red
		vec3 dim = vec3(1.0);
		float px = length(dFdx(d));
		for (int i = 0; i < HOLES; i++) {
			vec3 at = hole_at[i].xyz;
			float c = dot(d, at);
			if (c > hole_x[i].w) {
				float ext = hole_at[i].w;
				float th = acos(min(c, 1.0));
				vec3 t = (d - at * c) / max(sqrt(1.0 - c * c), 1e-4);
				float tc = SHADOW * ext;
				float x = max(th, 1.03 * tc);
				float fade = 1.0 - smoothstep(0.5 * REACH, REACH, th / ext);
				float bend = LENS * ext * log(1.0 - tc / x) * fade;
				b = at * cos(th + bend) + t * sin(th + bend);
				crowd = log2(1.0 + fade * LENS * ext * tc / (x * (x - tc)));
				arc = fade;
				vec2 on = vec2(dot(t, hole_x[i].xyz), dot(t, cross(at, hole_x[i].xyz)));
				dim = mix(vec3(0.35, 0.16, 0.1), vec3(1.0), smoothstep(1.0, 2.2, th / tc));
				// the gas it draws in: wisps winding down to it
				float lt = log(th / ext);
				float in_ = textureLod(noise, vec2(atan(on.y, on.x) * 0.4775 + 0.5 * lt, 0.35 * lt + 0.012 * TIME), 1.0).b;
				wisp = fade * smoothstep(0.25, 0.6, th / ext) * in_ * in_ * in_;
				if (th < 1.42 * ext) {
					vec2 uv = 0.5 + 0.5 * th * on / ext;
					// its disk turns and falls in: two reads along its flow, as the gas's
					vec2 f = (textureLod(hole_flow, vec3(uv, float(i)), 0.0).rg * 2.0 - 1.0) * FLOW * HOLE_CYCLE;
					float p0 = fract(TIME / HOLE_CYCLE);
					float lod = max(-log2(ext) - 0.3, 0.0);
					h = mix(textureLod(hole, vec3(uv - f * (fract(p0 + 0.5) - 0.5), float(i)), lod), textureLod(hole, vec3(uv - f * (p0 - 0.5), float(i)), lod),
						1.0 - abs(2.0 * p0 - 1.0));
				}
			}
		}
		// the stars' size against a pixel's, by how the light is bent
		vec3 bx = dFdx(b);
		vec3 by = dFdy(b);
		float fp = max(length(bx), length(by));
		vec3 p = flowing(b, crowd);
		if (arc > 0.0) {
			p *= (1.0 + 2.5 * wisp) * dim;
		}
		float dens = 2.0 * painted(stars, stars_under, b, 0.0, 0.0).r;
		// the stars' sphere turning
		float turned = STAR_TURNING * TIME;
		vec3 far_star = b * cos(turned) + cross(STAR_AXIS, b) * sin(turned) + STAR_AXIS * dot(STAR_AXIS, b) * (1.0 - cos(turned));
		p += (star_layer(0, far_star, bx, by, fp, dens, arc, px) + star_layer(1, far_star, bx, by, fp, dens, arc, px)) * dim * (1.0 + arc);
		p += vec3(0.85, 0.93, 1.0) * 2.5 * falling(b);
		vec4 v = painted(veil_far, veil_far_under, veil_at(b, veil_r.y, drift * veil_drift.y * slice_w), 0.0, crowd);
		p = p * (1.0 - v.a) + v.rgb;
		vec3 q = veil_at(b, star_r, STAR_WAY * star_drift * slice_w);
		p += star_layer(2, q, bx, by, fp, 2.0 * painted(stars, stars_under, q, 0.0, 0.0).r, arc, px) * dim * (1.0 + arc);
		v = painted(veil_near, veil_near_under, veil_at(b, veil_r.x, drift * veil_drift.x * slice_w), 0.0, crowd);
		p = p * (1.0 - v.a) + v.rgb;
		// the gas deeper (DEEP_GAS)
		p *= clamp(pow(max(dot(p, vec3(0.3, 0.55, 0.15)), 1e-5) / DEEP_GAS.x, DEEP_GAS.y), DEEP_GAS.z, DEEP_GAS.w);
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

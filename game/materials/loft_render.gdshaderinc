// The loft cut, rendered (T2248): real stone from three maps laid in each stone's own anchor (its uv, its part number:
// every block its own piece of rock), its arrises worn round and its joints sunk (the marks' edge planes), damp in
// patches, Godot's own light on it; past a square end it crumbles away behind its seam's line, deepest stone last.
render_mode cull_disabled;

#include "res://addons/fourd/loft_cut.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.1);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float emission = 0.0;
// The oil look's layers: unused here, paint.gdshaderinc names them.
uniform vec3 layer_a : source_color;
uniform vec3 scale_a = vec3(1.0);
uniform vec3 band_a = vec3(0.0);
uniform vec3 layer_b : source_color;
uniform vec3 scale_b = vec3(1.0);
uniform vec3 band_b = vec3(0.0);
uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Occlusion, roughness, height.
uniform sampler2D stone_orh : filter_linear_mipmap_anisotropic, repeat_enable;
// m a repeat of the maps, how deep their relief, how much of their tone and roughness the material takes.
uniform float tile = 1.6;
uniform float relief = 1.0;
uniform float grain = 1.0;
// Damp: its colour by the stone's, its roughness, how much of the stone it takes.
uniform float damp = 0.5;
// Cracks through the stone: 0 none.
uniform float cracks = 0.0;
// How much of the maps' own hue the material keeps: 0 their tone only.
uniform float hue = 1.0;
// How much of the pack's tone (uv2.y) the material keeps, as a power: under 1 the bent rooms' pale bands (T2205,
// up to 13 to 1 for the painted look) soften to a hint, the stone's own maps carrying the rest.
uniform float tone = 1.0;
// Wood: the way its grain runs (place), zero for none.
uniform vec3 fibre = vec3(0.0);
// The rig's lamps' light baked at each vertex, as loft_lit.gdshader's.
// The fill's form (T2272): the way its light comes from (world), and the share of it a face turned away keeps.
uniform vec3 fill_from = vec3(0.0, 1.0, 0.0);
uniform float fill_under = 0.3;
// The soft key: the way it comes from (world), its colour, its strength.
uniform vec3 soft_from = vec3(0.0, 1.0, 0.0);
uniform vec3 soft : source_color = vec3(0.0);
uniform float soft_light = 0.0;
// A face's edges: shaded this deep over EDGE m (stone meeting stone), an arris this much paler (worn, it catches the light).
uniform float edge_shade = 0.3;
uniform float edge_pale = 0.3;
// The room's story on its stone (T2281, Mood4; 0: none): its patches stained stain_k toward stain, grime in its hollows,
// damp run down its walls, moss (low and on what faces up), soot (high and under what faces down), frost on what faces up.
uniform vec3 stain : source_color = vec3(1.0);
uniform float stain_k = 0.0;
uniform float grime = 0.0;
uniform float streak = 0.0;
uniform vec3 moss : source_color = vec3(0.0);
uniform float moss_k = 0.0;
uniform float soot = 0.0;
// Dust lying dust deep on what faces dust_from (world: where the room's fall drops it from).
uniform float dust = 0.0;
uniform vec3 dust_from = vec3(0.0, 1.0, 0.0);
uniform float frost = 0.0;
// The room's floor and ceiling (world y); where its light pools (world, m about it) and the fill's share far off.
uniform vec2 storey = vec2(0.0, 4.0);
uniform vec4 pool = vec4(0.0, 0.0, 0.0, 1.0);
uniform float pool_under = 1.0;
// The dark (T2362): the share of the fill a face looking down keeps (the sky is over it); the sky's light along the stone's edge against the dark.
uniform float face_under = 1.0;
uniform vec3 rim : source_color = vec3(0.0);
uniform bool baked = false;
uniform vec3 lamp = vec3(0.0);
#ifdef VOID
// T2630: the void's own air on what floats in it (no room's fog): its colour, m over which it takes most of it, the most.
uniform vec3 void_haze : source_color = vec3(0.0);
uniform vec2 void_reach = vec2(150.0, 0.0);
#endif

varying vec3 place;
varying float gone;
varying flat float part;
varying flat int tri;
varying float thin;
varying vec4 lamps;
varying vec3 world;

#include "res://materials/paint.gdshaderinc"
#include "res://materials/marks.gdshaderinc"
#include "res://materials/seam.gdshaderinc"

// An arris worn round over this many m, a joint this wide and its shade this far.
const float ARRIS = 0.022;
const float JOINT = 0.007;
const float SHADE = 0.05;
const float EDGE = 0.45;
// A crack: m wide, the rock's height it runs along.
const float CRACK = 0.006;
const float CRACK_AT = 0.5;

void vertex() {
	tri = VERTEX_ID;
	float g = 0.0;
	VERTEX = twist_kind == 0 ? seam_cut(VERTEX, CUSTOM0.xy, IN_SHADOW_PASS) : loft_bent(VERTEX, CUSTOM0.xy, g);
	thin = 1.0;
	if (marked == 2 && CUSTOM3.w > 0.0 && marks > 0.0) VERTEX = rod_wide(VERTEX, CUSTOM3.xyz, MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE, thin);
	place = VERTEX;
	gone = g;
	part = CUSTOM1.x;
	lamps = baked ? vec4((MODELVIEW_MATRIX * vec4(CUSTOM2.xyz, 0.0)).xyz, CUSTOM2.w) : vec4(0.0);
}

// m from at to the nearer drawn edge of its triangle (i its first corner) and the way in from it.
float edge_m(int i, vec3 at, out vec3 way) {
	vec4 a = texelFetch(joint_planes, ivec2((2 * i) % 4096, (2 * i) / 4096), 0);
	vec4 b = texelFetch(joint_planes, ivec2((2 * i + 1) % 4096, (2 * i + 1) / 4096), 0);
	float la = length(a.xyz);
	float lb = length(b.xyz);
	float da = la > 0.0 ? (dot(a.xyz, at) + a.w) / la : 1e3;
	float db = lb > 0.0 ? (dot(b.xyz, at) + b.w) / lb : 1e3;
	way = da < db ? a.xyz / max(la, 1e-9) : b.xyz / max(lb, 1e-9);
	return min(da, db);
}

void fragment() {
	float end;
	float over = seam_over(place, gone, end);
	float line = SEAM_PX * length(vec2(dFdx(over), dFdy(over)));
#ifdef SEAM
	if (over > SEAM_PEEL) discard;
#endif
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n = dot(n, VERTEX) > 0.0 ? -n : n;
	// the anchor: its uv, or without one the face's own two axes of place
	vec2 q = UV;
	float s = part;
	if (fwidth(UV.x) + fwidth(UV.y) == 0.0) {
		vec3 m = abs(cross(dFdx(place), dFdy(place))) * vec3(1.0, 1.01, 1.02);
		q = m.z >= m.x && m.z >= m.y ? place.xy : (m.y >= m.x ? place.xz : place.yz);
		s += m.z >= m.x && m.z >= m.y ? 3.0 : (m.y >= m.x ? 2.0 : 1.0);
	}
	// each part its own piece of the rock
	vec3 own = hash3(vec2(s, 1.0), 5.0);
	vec2 t = q / tile + own.xy * 17.0;
	vec3 orh = texture(stone_orh, t).rgb;
#ifdef SEAM
	if (over > 0.0 && orh.b * 0.8 + 0.2 * own.z < over / SEAM_PEEL) discard;
#endif
	vec3 nt = texture(stone_normal, t).rgb * 2.0 - 1.0;
	vec3 rock = texture(stone_albedo, t).rgb * 2.0;
	rock = mix(vec3(dot(rock, vec3(0.2126, 0.7152, 0.0722))), rock, hue);
	vec3 c = albedo * mix(vec3(1.0), rock, grain) * (0.85 + 0.3 * own.z);
	float r = clamp(rough + grain * (orh.g - 0.8), 0.05, 1.0);
	float ao = mix(1.0, orh.r, grain);
	if (fibre != vec3(0.0)) {
		// the rock's height drawn out along the grain: broad figure, fine lines, a check here and there, darker at an end
		float along = dot(place, fibre);
		float across = dot(place - fibre * along, vec3(1.0, 1.31, 1.73));
		vec2 g = vec2(along * 0.05, across) + own.xy * 3.0;
		float figure = (texture(stone_orh, g * vec2(1.0, 0.9)).b - 0.36) / 0.42;
		float lines = (texture(stone_orh, g * vec2(2.3, 9.0)).b - 0.36) / 0.42;
		float check = smoothstep(0.66, 0.8, (texture(stone_orh, g * vec2(0.6, 4.0) + 0.37).b - 0.36) / 0.42);
		float butt = abs(dot(normalize(cross(dFdx(place), dFdy(place))), fibre));
		c *= (0.3 + 0.75 * figure) * (0.6 + 0.6 * lines) * (1.0 - 0.85 * check) * (1.0 - 0.45 * butt);
		r = mix(r, 1.0, check);
		ao *= 1.0 - 0.6 * check;
	}
	// the rock a size up, by where the stone stands: its damp patches (the stone's hollows first) and its cracks, which
	// run on from block to block along one height of it, here and there
	vec2 big = place.xy * 0.13 + place.z * vec2(0.031, 0.047);
	float lay = texture(stone_orh, big).b;
	float mpp = metres_a_pixel(VERTEX.z, PROJECTION_MATRIX, VIEWPORT_SIZE);
	float fine = 1.0 - smoothstep(FADE.x, FADE.y, mpp);
	if (damp > 0.0) {
		float wet = smoothstep(0.52, 0.68, lay + 0.25 * (0.5 - orh.b)) * damp;
		c *= 1.0 - 0.5 * wet;
		r = mix(r, 0.3, wet);
	}
	float crack = 0.0;
	if (cracks > 0.0 && fine > 0.0) {
		// the rock's broad shape (its fine grain would speckle), the stone's own grain to break the line
		float run = textureLod(stone_orh, big, 3.0).b + 0.012 * (orh.b - 0.5);
		float here = smoothstep(0.55, 0.66, textureLod(stone_orh, big.yx * 0.37 + 0.31, 3.0).b);
		float px = abs(run - CRACK_AT) / max(fwidth(run), 1e-6);
		crack = cracks * fine * here * (1.0 - smoothstep(0.5, 1.0, px / max(1.0, CRACK * (0.4 + 1.2 * orh.b) / mpp)));
		c *= 1.0 - 0.85 * crack;
		ao *= 1.0 - 0.7 * crack;
		r = mix(r, 1.0, crack);
	}
	// the room's story, by where the stone stands and the way its face looks
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world = wp;
	vec3 face_w = mat3(INV_VIEW_MATRIX) * n;
	float up = face_w.y;
	float high = clamp((wp.y - storey.x) / max(storey.y - storey.x, 0.1), 0.0, 1.0);
	// the height map's own spread (0.36 to 0.78) as 0..1: the stone's hollows, its lie, its patches a stride across (a
	// set mip: no anisotropic taps, 0.3 ms a room on the Iris Xe)
	float hollow = (0.78 - orh.b) / 0.42;
	float lie = (lay - 0.36) / 0.42;
	float mid = (textureLod(stone_orh, place.xy * 0.37 + place.z * vec2(0.21, 0.29) + 0.43, 2.0).b - 0.36) / 0.42;
	c = mix(c, c * stain, stain_k * smoothstep(0.38, 0.62, 0.5 * (lie + 1.0 - mid)));
	c *= 1.0 - grime * smoothstep(0.45, 0.9, hollow + 0.5 * (mid - 0.5));
	if (streak > 0.0) {
		float run = (textureLod(stone_orh, vec2(dot(wp.xz, vec2(0.92, 0.39)) * 1.3, wp.y * 0.05), 2.0).b - 0.36) / 0.42;
		run = streak * smoothstep(0.5, 0.8, run + 0.4 * (high - 0.5)) * (1.0 - abs(up));
		c *= 1.0 - 0.55 * run;
		r = mix(r, 0.4, 0.5 * run);
	}
	if (soot > 0.0) {
		float black = soot * smoothstep(0.4, 1.0, high + 0.5 * (lie - 0.5) + 0.35 * max(-up, 0.0));
		c *= 1.0 - 0.7 * black;
		r = mix(r, 1.0, black);
	}
	float soft_face = 0.0;
	if (moss_k > 0.0) {
		// moss_k of the stone at most: in patches, first on what faces up and low on the walls
		float share = min(moss_k * (0.5 + 0.9 * max(up, 0.0) + 0.4 * (1.0 - high) * (1.0 - high)), 0.9);
		float from = 0.5 + 0.55 * (0.5 - share);
		float g = smoothstep(from, from + 0.05, 0.4 * lie + 0.25 * mid + 0.35 * hollow);
		// its cushions: pale tips over a dark bed, the stone's own grain still under it
		c = mix(c, moss * vec3(0.9, 1.25, 0.8) * (0.5 + 5.0 * orh.b * orh.b) * (0.3 + 1.2 * c / max(albedo, vec3(1e-4))).g, g);
		r = mix(r, 0.95, g);
		soft_face = g;
	}
	if (dust > 0.0) {
		// banked in the hollows of a face turned to its fall, thin on the proud stone
		float turned = max(dot(face_w, dust_from), 0.0);
		float from = 0.5 + 0.55 * (0.5 - dust * (0.45 + 0.55 * turned));
		float d = smoothstep(from, from + 0.3, 0.5 * hollow + 0.3 * lie + 0.2 * mid) * (0.55 + 0.45 * turned);
		c = mix(c, vec3(0.5, 0.47, 0.41), 0.7 * d);
		r = mix(r, 1.0, d);
		soft_face = max(soft_face, 0.7 * d);
	}
	if (frost > 0.0) {
		float f = frost * smoothstep(0.5, 0.75, 0.45 * max(up, 0.0) + 0.45 * orh.b + 0.25 * lay);
		c = mix(c, vec3(0.34, 0.37, 0.42), f);
		r = mix(r, 0.22, f);
	}
	// the map's relief on the face, along the anchor's axes in view space
	vec2 qx = dFdx(q);
	vec2 qy = dFdy(q);
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	float det = qx.x * qy.y - qx.y * qy.x;
	if (abs(det) > 0.0) {
		vec3 tu = normalize((px * qy.y - py * qx.y) / det);
		vec3 tv = normalize((py * qx.x - px * qy.x) / det);
		n = normalize(n + relief * (1.0 - 0.35 * soft_face) * (nt.x * tu + nt.y * tv));
	}
	if (marked == 1 && marks > 0.0) {
		vec3 way;
		float d = edge_m(tri, place, way);
		// chipped here, sharp there
		float worn = ARRIS * (0.35 + 1.3 * texture(stone_orh, place.xy * 0.9 + place.z * vec2(0.7, 0.4)).b);
		float fade = fine;
		float k = 1.0 - smoothstep(0.0, worn, d);
		n = normalize(n - fade * 0.9 * k * k * mat3(VIEW_MATRIX * MODEL_MATRIX) * way);
		float sunk = 1.0 - smoothstep(0.5 * JOINT, max(JOINT, 1.5 * mpp), d);
		ao *= mix(1.0, (0.7 + 0.3 * smoothstep(0.0, SHADE, d)) * (1.0 - 0.5 * sunk), fade);
		float near = 1.0 - smoothstep(0.0, EDGE, d);
		ao *= 1.0 - edge_shade * near * near;
		c *= 1.0 + edge_pale * k * (1.0 - sunk) * fade;
		c *= 1.0 - 0.3 * sunk * fade;
		r = mix(r, 1.0, sunk * fade);
	}
	NORMAL = n;
	ALBEDO = c * pow(max(UV2.y, 0.0), tone);
	ROUGHNESS = r;
	METALLIC = metal;
	// lit from one side of the sky: a face turned away keeps fill_under of it
	vec3 nw = mat3(INV_VIEW_MATRIX) * n;
	// the fill pools about the room's light
	vec3 off = (wp - pool.xyz) / pool.w;
	float pooled = mix(pool_under, 1.0, exp(-dot(off, off)));
	AO = ao * pooled * mix(fill_under, 1.0, 0.5 + 0.5 * dot(nw, fill_from)) * mix(1.0, face_under, max(-nw.y, 0.0));
	// a lamp's or the key's own light takes the stone's occlusion only, not the fill's side
	AO_LIGHT_AFFECT = 0.6 * (1.0 - ao) / max(1.0 - AO, 1e-4);
	EMISSION = albedo * emission;
	if (over <= 0.0 && over > -line) {
		// the seam's line: its own light and no other
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		EMISSION = SEAM_LIGHT * (end > 0.0 ? ANA : KATA);
	} else {
		EMISSION += soft * soft_light * pooled * max(dot(nw, soft_from), 0.0) * mix(1.0, ao, 0.6) * ALBEDO * (1.0 - metal);
		EMISSION += rim * ao * pow(1.0 - max(dot(n, normalize(-VERTEX)), 0.0), 4.0);
		if (baked) {
			float e = max(dot(n, lamps.xyz), 0.0);
			EMISSION += e * lamp * ALBEDO * (1.0 - metal);
		}
	}
#ifdef VOID
	// the farther a mass floats, the deeper it sinks into the void's air: layer behind layer, never a black cut-out
	FOG = vec4(void_haze, void_reach.y * (1.0 - exp(-length(VERTEX) / void_reach.x)));
#endif
}

// Light (its luminance on the face) under which a light's own colour fades to grey.
const float WARM_OVER = 0.12;
// T2630: the great hole's light comes through the far masses between: in patches GOBO.x m across, GOBO.y of it in
// their shade, the patches' edge from GOBO.z of the rock's spread to GOBO.w.
const vec4 GOBO = vec4(13.0, 0.1, 0.5, 0.62);

// The key's share at p (world) coming along l (world, toward the light).
float gobo(vec3 p, vec3 l) {
	vec3 u = normalize(cross(l, abs(l.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec2 q = vec2(dot(p, u), dot(p, cross(l, u))) / GOBO.x;
	float n = (0.6 * textureLod(stone_orh, q, 6.0).b + 0.4 * textureLod(stone_orh, q * 2.3 + 0.37, 5.0).b - 0.36) / 0.42;
	return mix(GOBO.y, 1.0, smoothstep(GOBO.z, GOBO.w, n));
}

// A rod widened past its own width takes only its own share of the light.
void light() {
	// out in the void (rooms/fortress.gdshader) no room's lamp reaches it
#ifndef VOID
	float e = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * sqrt(thin);
	if (LIGHT_IS_DIRECTIONAL) {
		e *= gobo(world, mat3(INV_VIEW_MATRIX) * LIGHT);
	}
	// warm only by the flame: its light's far end falls grey
	float lum = dot(LIGHT_COLOR, vec3(0.2126, 0.7152, 0.0722));
	vec3 lc = mix(vec3(lum), LIGHT_COLOR, smoothstep(0.0, WARM_OVER, e * lum));
	DIFFUSE_LIGHT += e * lc / PI;
	// a light off stone (a bounce, a wash) glints on nothing
	if (SPECULAR_AMOUNT > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float a = ROUGHNESS * ROUGHNESS;
		float d = dot(NORMAL, h) * dot(NORMAL, h) * (a * a - 1.0) + 1.0;
		// Schlick's fresnel: damp stone and worn iron glint at a grazing light
		vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
		vec3 f = f0 + (1.0 - f0) * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
		SPECULAR_LIGHT += e * LIGHT_COLOR * f * a * a / (4.0 * PI * d * d);
	}
#endif
}

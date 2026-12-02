shader_type sky;
// The void (Void4): where nothing is drawn, the rest of the Well far off (tools/void_bake.gd's faces, a cube a baked
// w, one giving way to the next as the slice's w goes) in an ochre haze that thickens downward; its lamps steady points.

// A cube a baked w; rgb the far stone's light times exposure, a what the haze lets through of it.
uniform samplerCubeArray far : source_color, filter_linear;
// w between two cubes.
uniform float every = 2.0;
uniform float exposure = 4.0;
// Over the room's own haze.
uniform float gain = 1.0;
// The haze's colour, its light level with him and far below.
uniform vec3 haze : source_color = vec3(1.0, 0.56, 0.2);
uniform float level = 0.006;
uniform float deep = 0.026;
// A lamp: codes over lamp_lo are flame, brighter by lamp at full code.
uniform float lamp_lo = 0.5;
uniform float lamp = 6.0;
global uniform float slice_w;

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
	float down = clamp(0.2 - 0.8 * EYEDIR.y, 0.0, 1.0);
	// a grain under one code against the dark's steps
	float grain = 0.98 + 0.04 * fract(dot(FRAGCOORD.xy, vec2(0.7548777, 0.5698403)));
	vec3 air = haze * mix(level, deep, down * down * down) * clamp(1.1 - 1.1 * EYEDIR.y, 0.0, 1.0) * grain;
	COLOR = gain * (c.rgb / exposure * (1.0 + lamp * flame) + air * (1.0 - c.a));
}

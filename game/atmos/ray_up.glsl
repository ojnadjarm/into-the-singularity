#[compute]
#version 450
// T2630: the great hole's stream (ray.glsl, smaller) added to the frame, read smooth (8 taps over 10x10 of its texels), in its light's colour.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict image2D color;
layout(set = 0, binding = 1) uniform sampler2D rays;

layout(push_constant, std430) uniform Up {
	vec4 light; // rgb its colour by its strength; w the frame's w
	vec4 size;  // the frame's h
} p;

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy);
	if (px.x >= int(p.light.w) || px.y >= int(p.size.x)) return;
	vec2 uv = (vec2(px) + 0.5) / vec2(p.light.w, p.size.x);
	vec4 c = imageLoad(color, px);
	vec2 t = 1.5 / vec2(textureSize(rays, 0));
	vec3 r = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		// a ring of 4 diagonal taps, a wider ring of 4 straight ones
		vec2 o = i < 4 ? vec2(i & 1, i >> 1) * 2.0 - 1.0 : 2.4 * vec2(i == 4 ? 1.0 : i == 5 ? -1.0 : 0.0, i == 6 ? 1.0 : i == 7 ? -1.0 : 0.0);
		r += textureLod(rays, uv + o * t, 0.0).rgb;
	}
	imageStore(color, px, vec4(c.rgb + 0.125 * r * p.light.rgb, c.a));
}

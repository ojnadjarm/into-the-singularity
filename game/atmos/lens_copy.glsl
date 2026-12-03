#[compute]
#version 450
// T2290: the drawn frame (its rect) copied for lens.glsl to read while it writes (the frame cannot be copied from).

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict readonly image2D color;
layout(rgba16f, set = 0, binding = 1) uniform restrict writeonly image2D copy;
layout(push_constant, std430) uniform Rect {
	vec4 rect; // px: x0, y0, x1, y1
} p;

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy) + ivec2(p.rect.xy);
	if (any(greaterThanEqual(px, ivec2(p.rect.zw)))) return;
	imageStore(copy, px, imageLoad(color, px));
}

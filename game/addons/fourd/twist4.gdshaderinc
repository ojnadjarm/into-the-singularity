// The bent slice (Twist4.Bent): w over the floor plan of twist_up, radial about twist_c (pack xyz, its w).
// twist_kind 0: level (the flat cut), 1: a tent (twist_p: the rest's w from the reach on, the reach), 2: a bowl (its slope far out, its round middle).
global uniform int twist_kind;
global uniform vec4 twist_c;
global uniform vec2 twist_p;
global uniform vec3 twist_up;

float twist_w(vec3 p) {
	vec3 d = p - twist_c.xyz;
	float r = length(d - twist_up * dot(d, twist_up));
	if (twist_kind == 1) return twist_c.w + (twist_p.x - twist_c.w) * min(1.0, r / twist_p.y);
	if (twist_kind == 2) return twist_c.w + twist_p.x * (sqrt(r * r + twist_p.y * twist_p.y) - twist_p.y);
	return twist_c.w;
}

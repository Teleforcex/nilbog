shader_type spatial;
// First light through the front door: a patch on the floor with shapes that walk past outside, and shafts in the air.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform bool shaft = false;

float person(vec2 p, float x, float tall) {   // a head, shoulders, and a hat on some
	vec2 q = p - vec2(x, 0.0);
	float body = smoothstep(0.09, 0.06, abs(q.x) - 0.03 * (1.0 - q.y)) * step(q.y, tall - 0.1);
	float head = smoothstep(0.075, 0.055, length((q - vec2(0.0, tall)) * vec2(1.0, 0.55)));
	return max(body, head);
}

void fragment() {
	vec2 p = vec2(UV.x, UV.y);
	float a;
	if (shaft) {
		a = smoothstep(0.0, 0.5, p.x) * smoothstep(1.0, 0.5, p.x) * smoothstep(1.0, 0.3, p.y) * smoothstep(0.0, 0.15, p.y) * (0.15 + 0.03 * sin(TIME * 0.5 + p.y * 5.0 + NODE_POSITION_WORLD.x * 3.0));
	} else {
		float far = 1.0 - p.y;   // 0 at the door, 1 deep in the house
		far = 1.0 - far;
		a = smoothstep(0.0, 0.12, p.x) * smoothstep(1.0, 0.88, p.x) * smoothstep(0.0, 0.75, p.y) * 0.42;
		vec2 q = vec2(p.x, (1.0 - p.y) * 1.25);
		float walk = fract(TIME * 0.045) * 2.4 - 0.5;
		float back = 1.4 - fract(TIME * 0.031 + 0.4) * 2.6;
		float dark = max(person(q, walk, 0.62), max(person(q, walk - 0.3, 0.5), person(q, back, 0.72)));
		a *= 1.0 - 0.85 * dark;
	}
	ALBEDO = vec3(1.0, 0.80, 0.50);
	ALPHA = a;
}

shader_type spatial;
// Spots, stripes and war paint on a goblin. Where a point sits on him at rest comes along as its colour, so paint stays put when he moves.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 paint : source_color = vec3(0.1, 0.2, 0.05);
uniform int kind = 0;
uniform sampler2D skin : hint_default_white, filter_linear_mipmap;
varying vec3 rest;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float dots(vec3 p, float size, float many) {   // round spots, each of its own size
	vec3 c = floor(p);
	float near = 9.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 o = c + vec3(float(x), float(y), float(z));
		if (hash(o) > many) continue;
		vec3 at = o + vec3(hash(o + 1.7), hash(o + 4.1), hash(o + 9.3));
		near = min(near, distance(p, at) - size * (0.5 + hash(o + 2.9)));
	}
	return smoothstep(0.06, -0.06, near);
}
float wave(vec3 p) { return sin(p.x * 2.1 + p.z * 1.3) * 0.35 + sin(p.x * 4.7 - p.z * 3.1) * 0.15; }

void vertex() {
	rest = COLOR.rgb * 16.0 - vec3(8.0, 1.0, 8.0);
	VERTEX += NORMAL * 0.03;   // a coat of paint lies on top
}

void fragment() {
	vec3 p = rest;
	float a = 0.0;
	float w = wave(p);
	if (kind == 1) a = dots(p * 0.8, 0.5, 0.6) * smoothstep(3.4, 1.8, p.z - (p.y > 9.0 ? 1.5 : 0.0));                     // frog spots, not in front
	else if (kind == 2) a = smoothstep(0.35, 0.6, sin(p.y * 3.2 + abs(p.x) * 1.6 + w * 2.0)) * smoothstep(2.2, 0.6, p.z - (p.y > 9.0 ? 1.6 : 0.0));   // tiger
	else if (kind == 3) a = smoothstep(0.75, 0.6, abs(p.y - 10.95 + w * 0.4)) * smoothstep(0.4, 1.4, p.z);                 // a robber's mask
	else if (kind == 4) a = max(smoothstep(0.16, 0.1, abs(p.y - 10.0 + abs(p.x) * 0.5)), smoothstep(0.16, 0.1, abs(p.y - 9.45 + abs(p.x) * 0.5))) * step(0.5, abs(p.x)) * step(0.5, p.z);   // war paint
	else if (kind == 5) a = smoothstep(-0.05, 0.05, p.x + w * 0.5);                                                       // half and half
	else if (kind == 6) a = max(smoothstep(1.9, 1.5, p.y + w * 0.6), smoothstep(3.1, 3.5, abs(p.x) + w * 0.4) * step(p.y, 9.0));   // dipped in something
	else if (kind == 7) a = smoothstep(0.3, 0.55, sin(p.y * 4.2)) * (p.y < 4.2 ? 1.0 : 0.0) + smoothstep(0.3, 0.55, sin(abs(p.x) * 4.6)) * step(2.2, abs(p.x));   // rings
	else if (kind == 8) {                                                                                                 // a skull on his face
		float face_ = smoothstep(0.9, 1.5, p.z) * smoothstep(8.6, 8.9, p.y) * smoothstep(1.75, 1.45, abs(p.x));
		float eye = smoothstep(0.62, 0.78, distance(vec2(abs(p.x), p.y), vec2(0.72, 10.9)));
		float teeth = mix(1.0, step(0.25, fract(p.x * 2.6)), step(p.y, 9.3));
		a = face_ * eye * teeth * step(p.y, 12.0 + w * 0.3);
	}
	else if (kind == 9) a = smoothstep(0.55 + w * 0.5, 0.35 + w * 0.5, abs(p.x)) * (p.y > 11.6 ? 1.0 : smoothstep(0.6, -0.2, p.z));   // down his back
	else if (kind == 10) a = dots(p * 2.6, 0.2, 0.55) * smoothstep(0.5, 1.5, p.z) * step(8.8, p.y) * step(p.y, 11.8);     // freckles
	else if (kind == 11) a = smoothstep(0.3, 1.3, p.z + w * 0.3) * smoothstep(5.0, 5.6, p.y) * smoothstep(9.9, 9.1, p.y) * smoothstep(1.9, 1.3, abs(p.x));   // belly and throat
	float grain = dot(texture(skin, UV).rgb, vec3(0.34));
	ALBEDO = paint * clamp(0.55 + grain * 1.3, 0.5, 1.25);
	ROUGHNESS = 0.75;
	ALPHA = clamp(a, 0.0, 1.0) * 0.88;
}

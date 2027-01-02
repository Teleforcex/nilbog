shader_type canvas_item;
// A picture turned into brush strokes: every spot takes the calmest of the four patches round it (Kuwahara's way).
uniform float hurt = 0.0;    // 0 well, 1 nearly done for
uniform float out_cold = 0.0;
uniform float struck = 0.0;  // a moment after a blow
const int R = 3;

void fragment() {
	vec3 best = vec3(0.0);
	float least = 9.0;
	float there = 0.0;
	for (int q = 0; q < 4; q++) {
		ivec2 way = ivec2(q % 2 * 2 - 1, q / 2 * 2 - 1);
		vec3 sum = vec3(0.0);
		vec3 squares = vec3(0.0);
		float solid = 0.0;
		for (int x = 0; x <= R; x++) {
			for (int y = 0; y <= R; y++) {
				vec4 c = texture(TEXTURE, UV + vec2(ivec2(x, y) * way) * TEXTURE_PIXEL_SIZE);
				sum += c.rgb;
				squares += c.rgb * c.rgb;
				solid += c.a;
			}
		}
		float n = float((R + 1) * (R + 1));
		vec3 mean = sum / n;
		float wild = dot(squares / n - mean * mean, vec3(1.0));
		if (wild < least) {
			least = wild;
			best = mean;
			there = solid / n;
		}
	}
	// Behind him: a dark, warm wall, lighter at his shoulder, in broad strokes
	vec2 p = UV - vec2(0.68, 0.38);
	float strokes = sin(UV.x * 21.0 + UV.y * 34.0 + sin(UV.y * 13.0) * 1.7) * 0.5 + 0.5;
	vec3 wall = mix(vec3(0.50, 0.27, 0.10), vec3(0.045, 0.03, 0.035), smoothstep(0.0, 0.75, length(p))) * (0.86 + 0.14 * strokes);
	vec3 c = mix(wall, best / max(there, 0.001) * smoothstep(0.0, 1.0, there) + wall * (1.0 - there) * 0.0, smoothstep(0.15, 0.85, there));
	// The sharp lines come back through the paint (eyes, teeth, buckles), then deep darks and a thread of canvas
	vec4 sharp = texture(TEXTURE, UV);
	c = mix(c, sharp.rgb / max(sharp.a, 0.001), 0.38 * step(0.95, sharp.a) * step(0.95, there));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.16);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.45);
	c *= 0.97 + 0.03 * sin(UV.x * 410.0) * sin(UV.y * 500.0);
	c *= 1.0 - 0.55 * smoothstep(0.35, 0.78, length(UV - vec2(0.5, 0.45)));
	float edge = smoothstep(0.62 - 0.3 * hurt, 0.95, length((UV - 0.5) * vec2(1.25, 1.1)) + 0.05 * strokes);
	c = mix(c, vec3(0.42, 0.01, 0.0), edge * hurt * 0.9);
	c = mix(c, vec3(0.75, 0.05, 0.02), struck * 0.45);
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(grey * 0.7, grey * 0.75, grey * 0.9), out_cold);
	COLOR = vec4(c, 1.0);
}

shader_type spatial;
// Stone blocks, planks or plain rough colour, placed by world position so every wall lines up.
uniform vec3 base : source_color = vec3(0.4);
uniform int kind = 0; // 0 stone, 1 planks, 2 plain
varying vec3 at;
varying vec3 face;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec3 n = abs(normalize(face));
	vec2 uv = n.y > 0.6 ? at.xz : (n.x > 0.6 ? at.zy : at.xy);
	float grain = noise(uv * 9.0) * 0.6 + noise(uv * 31.0) * 0.4;
	float tone = 1.0, gap = 1.0;
	if (kind == 0) {
		vec2 size = n.y > 0.6 ? vec2(0.9) : vec2(0.8, 0.4);
		vec2 g = uv / size;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		g += (noise(uv * 4.0) - 0.5) * 0.07;
		vec2 e = min(fract(g), 1.0 - fract(g)) * size;
		gap = smoothstep(0.008, 0.035, min(e.x, e.y));
		tone = 0.78 + 0.4 * hash(floor(g));
	} else if (kind == 1) {
		float row = uv.y / 0.19;
		float e = min(fract(row), 1.0 - fract(row)) * 0.19;
		gap = smoothstep(0.002, 0.01, e);
		tone = 0.82 + 0.3 * hash(vec2(floor(row), 3.0));
		grain = noise(vec2(uv.x * 3.0, uv.y * 60.0)) * 0.7 + noise(vec2(uv.x * 9.0, uv.y * 120.0)) * 0.3;
	}
	ALBEDO = base * tone * (0.7 + 0.5 * grain) * mix(0.3, 1.0, gap);
	ROUGHNESS = 0.95 - 0.2 * grain;
	AO = mix(0.5, 1.0, gap);
}

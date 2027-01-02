shader_type spatial;
// A thin sheet of mist just above the floor. It takes its colour from the fires around it.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform vec2 drift = vec2(0.05, 0.03);
uniform float thick = 0.3;
varying vec2 place;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	vec2 p = place * 0.55 + TIME * drift * 2.0;
	float n = noise(p) * 0.55 + noise(p * 2.1 - TIME * drift) * 0.3 + noise(p * 4.3 + 7.0) * 0.15;
	ALBEDO = vec3(0.62, 0.68, 0.72);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = smoothstep(0.42, 0.85, n) * thick;
}

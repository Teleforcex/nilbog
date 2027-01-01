shader_type spatial;
// Dirt below, rock on the sides, darkness on top.
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_rough : repeat_enable, filter_linear_mipmap;
varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(up);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 stone = texture(rock, place.zy * 0.45).rgb * w.x + texture(rock, place.xz * 0.45).rgb * w.y + texture(rock, place.xy * 0.45).rgb * w.z;
	vec3 earth = texture(dirt, place.xz * 0.3).rgb;
	float big = texture(dirt, place.xz * 0.05).g;   // large stains break the repetition
	float side = clamp(smoothstep(0.03, 0.35, place.y) + smoothstep(0.85, 0.6, n.y), 0.0, 1.0);
	ALBEDO = mix(earth * vec3(0.82, 0.8, 0.74), stone * vec3(0.66, 0.62, 0.58), side) * (0.55 + big * 1.3);
	ALBEDO *= 1.0 - 0.93 * smoothstep(0.75, 1.45, place.y);
	ROUGHNESS = mix(0.95, texture(rock_rough, place.xz * 0.45).g, side * 0.6);
	NORMAL_MAP = mix(texture(dirt_normal, place.xz * 0.3).rgb, vec3(0.5, 0.5, 1.0), side);
	NORMAL_MAP_DEPTH = 1.2;
}

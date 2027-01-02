shader_type spatial;
// Out of doors: a muddy road after rain, and autumn grass on both sides of it. Steep ground is earth and stone.
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 place;
varying vec3 up;

void vertex() {
	place = VERTEX;
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 earth = texture(dirt, place.xz * 0.3).rgb;
	float big = texture(dirt, place.xz * 0.043 + vec2(0.3, 0.1)).g;
	float fine = texture(dirt, place.xz * 0.9).g;
	float off = abs(place.z + 0.35 * sin(place.x * 0.31)) + (big - 0.35) * 3.0 + (fine - 0.35) * 1.2;
	float grass = smoothstep(2.3, 3.3, off);
	vec3 green = mix(vec3(0.05, 0.065, 0.016), vec3(0.17, 0.13, 0.035), clamp(big * 2.2 - 0.2, 0.0, 1.0)) * (0.45 + fine * 1.7);
	float rut = smoothstep(0.16, 0.0, abs(abs(place.z + 0.08 * sin(place.x * 0.7)) - 0.78));
	float wet = (1.0 - grass) * clamp(smoothstep(0.4, 0.26, big) + rut * 0.55, 0.0, 1.0);
	float side = smoothstep(0.86, 0.6, normalize(up).y);
	vec3 stone = texture(rock, place.xy * 0.4).rgb * 0.5 + texture(rock, place.zy * 0.4).rgb * 0.3;
	vec3 mud = earth * vec3(0.95, 0.82, 0.66) * (0.34 + big * 0.85) * (1.0 - 0.5 * wet);
	ALBEDO = mix(mix(mud, green, grass), stone * vec3(0.7, 0.62, 0.52), side);
	ROUGHNESS = mix(0.95, 0.16, wet * (1.0 - side));
	SPECULAR = 0.5;
	NORMAL_MAP = mix(texture(dirt_normal, place.xz * 0.3).rgb, vec3(0.5, 0.5, 1.0), max(side, wet * 0.8));
	NORMAL_MAP_DEPTH = 1.1;
}

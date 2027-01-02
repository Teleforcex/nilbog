shader_type canvas_item;
// The wall behind the big pages: rock in the light of two torches that are just out of sight.
uniform sampler2D rock : repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 wide = vec2(1.78, 1.0);
	vec2 at = UV * wide;
	vec3 wall = texture(rock, at * 0.9).rgb * 0.75 + texture(rock, at.yx * 0.37 + 0.2).rgb * 0.25;
	wall *= 0.5 + 1.1 * texture(dirt, at * 0.21).g;
	float one = sin(TIME * 7.0) * 0.02 + sin(TIME * 11.3) * 0.015 + sin(TIME * 2.1) * 0.03;
	float left = exp(-3.2 * distance(at, vec2(-0.08, 0.18))) * (1.0 + one);
	float right = exp(-3.2 * distance(at, vec2(1.86, 0.86))) * (1.0 - one);
	vec3 lit = vec3(0.13, 0.105, 0.09) + vec3(1.0, 0.5, 0.18) * (left * 0.95 + right * 0.7);
	COLOR = vec4(wall * lit * 0.95 + vec3(0.018, 0.011, 0.008), 1.0);
}

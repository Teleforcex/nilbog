shader_type spatial;
// A ring of signs on the floor, breathing. Shared by every magic trap of the same rank; each breathes in its own time.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D signs : hint_default_black, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.7, 0.4, 1.0);
uniform float strength = 0.9;
varying float own;

void vertex() {
	own = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.61) * 6.28;
}

void fragment() {
	vec2 p = UV - 0.5;
	float a = own + TIME * 0.06;
	p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	float lit = texture(signs, p + 0.5).r * step(length(p), 0.5);
	float around = atan(p.y, p.x);
	float wave = 0.62 + 0.38 * sin(around * 2.0 - TIME * 1.6 + own);   // a light that walks round
	ALBEDO = mix(color, vec3(1.0), lit * lit * 0.35) * lit * wave * strength;
}

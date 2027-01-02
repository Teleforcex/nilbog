shader_type spatial;
render_mode cull_disabled;
// A cape. The mesh is a flat sheet, x from -0.5 to 0.5 and UV.y from the shoulders to the hem; here it gets its cut, its folds and the wind.
// The node stands at the shoulders: y up, z the way he looks.
uniform vec4 color : source_color = vec4(1.0);
uniform sampler2D weave : source_color, hint_default_white, repeat_enable, filter_linear_mipmap;
uniform float top = 0.8;
uniform float hem = 1.5;
uniform float long = 2.4;
uniform float seed = 0.0;
uniform float slope = 0.1;     // of his back
instance uniform float bent = 0.0;      // how far his back leans forward
instance uniform float trail = 0.0;     // how far the cloth flies behind him
instance uniform float aside = 0.0;
instance uniform float wind = 0.3;

vec3 cloth(vec2 at, float time) {
	float t = at.y;
	float u = at.x * 2.0;
	float on_back = min(t, 0.42);
	float free = t - on_back;
	float away = trail * (0.25 * t + free * 1.5);
	float half_ = mix(top, hem, pow(t, 0.8)) * 0.5;
	vec3 p;
	p.x = u * half_ + aside * free * long;
	p.y = -long * (cos(bent + slope) * on_back + cos(min(away, 1.35)) * free);
	p.z = -long * (sin(bent + slope) * on_back) - long * sin(min(away, 1.35)) * free - 0.05 * t * long;
	p.z += 0.42 * top * u * u * (1.0 - 0.45 * t);                                   // round the shoulders
	p.z += sin(u * 7.5 + seed + sin(t * 2.0 + seed) * 0.8) * 0.055 * long * smoothstep(0.02, 1.0, t) * 0.8;   // folds
	p.z += sin(time * 5.0 - t * 6.0 + u * 2.0 + seed) * 0.05 * long * t * wind;     // and it never hangs quite still
	p.x += sin(time * 3.1 - t * 4.0 + seed) * 0.02 * long * t * wind;
	p.y += (1.0 - cos(u * 7.5 + seed)) * 0.006 * long * t;
	return p;
}

varying float deep;

void vertex() {
	vec3 p = cloth(UV, TIME);
	vec3 a = cloth(UV + vec2(0.02, 0.0), TIME) - p;
	vec3 b = cloth(UV + vec2(0.0, 0.03), TIME) - p;
	NORMAL = normalize(cross(a, b));
	VERTEX = p;
	deep = sin(UV.x * 15.0 + seed + sin(UV.y * 2.0 + seed) * 0.8);
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.y = max(world.y, 0.03 + 0.03 * UV.y);      // it lies on the floor, not in it
	VERTEX = (inverse(MODEL_MATRIX) * world).xyz;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 c = color.rgb * texture(weave, vec2(UV.x + 0.5, UV.y)).rgb;
	c *= 0.72 + 0.28 * smoothstep(-0.9, 0.5, deep);
	c *= mix(1.0, 0.55, smoothstep(0.8, 1.0, UV.y));        // mud on the hem
	ALBEDO = FRONT_FACING ? c : c * 0.6;
	ROUGHNESS = 0.92;
	RIM = 0.35;
	RIM_TINT = 0.5;
}

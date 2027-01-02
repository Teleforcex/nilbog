shader_type spatial;
// Dirt below, rock on the sides, darkness on top.
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D tracks : repeat_disable, filter_linear;   // red: trodden, green: damp, blue: old paving
uniform vec4 reach = vec4(0.0, 0.0, 1.0, 1.0);              // the corner of that picture, and its size
varying vec3 place;
varying vec3 up;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

vec2 two(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Stones laid side by side: how far from the gap, which stone, and which way it leans.
vec4 paving(vec2 p) {
	vec2 home = floor(p);
	vec2 f = p - home;
	float near = 9.0;
	float next = 9.0;
	vec2 mine = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + 0.5 + (two(home + o) - 0.5) * 0.62 - f;
			float d = max(abs(r.x), abs(r.y)) * 0.55 + length(r) * 0.45;
			if (d < near) {
				next = near;
				near = d;
				mine = home + o;
			} else if (d < next) {
				next = d;
			}
		}
	}
	vec2 lean = two(mine + 7.0);
	return vec4(next - near, lean.x, lean - 0.5);
}

void fragment() {
	vec3 n = normalize(up);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 stone = texture(rock, place.zy * 0.45).rgb * w.x + texture(rock, place.xz * 0.45).rgb * w.y + texture(rock, place.xy * 0.45).rgb * w.z;
	vec3 earth = texture(dirt, place.xz * 0.3).rgb;
	float big = texture(dirt, place.xz * 0.05).g;   // large stains break the repetition
	float side = clamp(smoothstep(0.03, 0.35, place.y) + smoothstep(0.85, 0.6, n.y), 0.0, 1.0);
	vec3 was = texture(tracks, (place.xz - reach.xy) / reach.zw).rgb;
	float rag = texture(dirt, place.xz * 0.16 + 0.37).g;       // nothing down here has a clean edge
	float trod = smoothstep(0.25, 0.75, was.r + rag - 0.35) * (1.0 - side);
	float damp = smoothstep(0.35, 0.85, was.g + rag - 0.3) * (1.0 - side);
	vec4 slab = paving(place.xz * 1.7);
	float laid = smoothstep(0.42, 0.5, was.b + (slab.y - 0.5) * 0.7) * (1.0 - side);
	float flat_ = laid * smoothstep(0.03, 0.11, slab.x);
	earth = mix(earth, vec3(dot(earth, vec3(0.33))) * vec3(1.32, 1.08, 0.82) + 0.035, trod * 0.6);
	earth = mix(earth, texture(rock, place.xz * 0.6 + slab.yz).rgb * mix(0.62, 1.0, slab.y) * vec3(1.0, 0.95, 0.88), flat_ * 0.85);
	earth *= 1.0 - 0.5 * laid * (1.0 - smoothstep(0.0, 0.08, slab.x));
	earth *= mix(vec3(1.0), vec3(0.42, 0.46, 0.44), damp);
	ALBEDO = mix(earth * vec3(0.82, 0.8, 0.74), stone * vec3(0.66, 0.62, 0.58), side) * (0.55 + big * 1.3);
	ALBEDO *= 1.0 - 0.93 * smoothstep(0.75, 1.45, place.y);
	ROUGHNESS = mix(0.95, texture(rock_rough, place.xz * 0.45).g, side * 0.6);
	ROUGHNESS = mix(ROUGHNESS, 0.28, damp * (0.55 + 0.45 * smoothstep(0.35, 0.55, rag)));
	SPECULAR = mix(0.5, 0.65, damp);
	vec3 bumps = texture(dirt_normal, place.xz * 0.3).rgb;
	bumps = mix(bumps, vec3(0.5, 0.5, 1.0), max(trod * 0.55, damp * 0.6));
	bumps = mix(bumps, vec3(0.5 + slab.zw * 0.16, 1.0), flat_);
	NORMAL_MAP = mix(bumps, vec3(0.5, 0.5, 1.0), side);
	NORMAL_MAP_DEPTH = 1.2;
}

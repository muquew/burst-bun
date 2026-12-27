shader_type canvas_item;
// 地面上会动的那一小块：冰粉的水纹、回转带的履带。整张地面只画一次，动的只有这里。
uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D tile : repeat_enable, filter_linear;
uniform int kind = 3;
uniform vec2 size = vec2(1600.0, 900.0);
uniform float time = 0.0;
uniform float dir = 1.0;

float st(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(noise, (i + f + 0.5) / 256.0, 0.0).r;
}

void fragment() {
	vec2 p = UV * size;
	if (kind == 3) {
		COLOR = vec4(1.0, 1.0, 1.0,
			st(0.05, 0.0, abs(n2(p * 0.012 + time * 0.05 + 20.0) - 0.5)) * 0.75
				* st(10.0, 70.0, min(min(p.x, size.x - p.x), min(p.y, size.y - p.y))));
	} else {
		float x = dir > 0.0 ? p.x - time * 150.0 : -p.x - time * 150.0;
		vec3 c = textureLod(tile, vec2(x / 480.0, UV.y), 0.0).rgb;
		COLOR = vec4(c * mix(0.68, 1.0, st(0.0, 70.0, min(p.x, size.x - p.x))), 1.0);
	}
}

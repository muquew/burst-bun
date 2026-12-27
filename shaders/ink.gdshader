shader_type canvas_item;
// 所有小图形（圆点、圆环、线、影子、面团、溅开的馅）都用这一个着色器画。
// 种类和参数藏在 UV 的整数部分，这样几百个图形能合成一次绘制，手机才跑得动。对应的 GDScript 在 scripts/stage/ink.gd。
varying flat vec3 k; // 种类，参数一，参数二
varying vec2 u; // -1 ~ 1

// 自带的 smoothstep 不许 a 大于 b
float sst(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

void vertex() {
	vec2 b = floor(UV);
	k = vec3(mod(b.x, 16.0), floor(b.x / 16.0), b.y);
	u = (UV - b - 0.5) * 4.0;
}

void fragment() {
	vec4 c = COLOR;
	float l = length(u);
	float w = max(fwidth(l), 1e-4);
	int t = int(k.x + 0.5);
	// 圆点
	if (t == 0) {
		c.a *= clamp((1.0 - l) / w, 0.0, 1.0);
	} else if (t == 1) { // 圆环、圆弧：参数一是粗细占半径的几分之几，参数二是半张角
		c.a *= clamp((1.0 - l) / w, 0.0, 1.0) * clamp((l - 1.0 + k.y / 250.0) / w + 0.5, 0.0, 1.0);
		if (k.z < 179.5) {
			c.a *= clamp((radians(k.z) - abs(atan(u.y, u.x))) * l / w + 0.5, 0.0, 1.0);
		}
	} else if (t == 2) { // 方块、直线
		vec2 e = (1.0 - abs(u)) / max(fwidth(u), vec2(1e-4));
		c.a *= clamp(min(e.x, e.y), 0.0, 1.0);
	} else if (t == 3) { // 软影子
		c.a *= l < 0.55 ? mix(1.0, 0.764, l / 0.55) : clamp(0.764 * (1.0 - l) / 0.45, 0.0, 1.0);
	} else if (t == 4) { // 带墨边的小粒
		float q = length(u + 0.1) / 0.8;
		c.rgb *= mix(0.6, 1.0, clamp((1.0 - q) / w, 0.0, 1.0));
		c.a *= clamp((1.0 - l) / w, 0.0, 1.0);
	} else if (t == 5) { // 小面团
		vec2 q = u * 1.1;
		l *= 1.1;
		w *= 1.1;
		float z = sqrt(max(0.0, 1.0 - l * l));
		vec3 n = normalize(vec3(q, z * 0.85 + 0.1));
		vec3 L = vec3(-0.4148, -0.6716, 0.7111);
		float d = clamp(dot(n, L) * 0.55 + 0.5, 0.0, 1.0);
		vec3 o = c.rgb;
		c.rgb = o * mix(vec3(0.80, 0.58, 0.44), vec3(1.06, 1.04, 1.0), sst(0.12, 0.85, d))
				+ o * (1.0 - z) * (1.0 - z) * (1.0 - z) * 0.25;
		float s = max(dot(n, vec3(-0.2243, -0.3631, 0.9043)), 0.0);
		s *= s;
		s *= s;
		s *= s;
		s *= s * s;
		c.rgb += s * s * 0.55;
		c.rgb = mix(c.rgb, o * vec3(0.36, 0.20, 0.16), sst(0.84 - w, 0.86 + w, l) * 0.85);
		c.a *= sst(1.0, 1.0 - w * 1.6, l);
	} else if (t == 6) { // 一摊馅：圆头的瓣、尖的谷，参数一是长相，参数二为 1 时带高光
		float n = 8.0 + mod(k.y, 5.0);
		float q = fract(atan(u.y, u.x) / 6.28318 + k.y * 0.37) * n;
		float i = floor(q);
		float h = fract(sin(i * 12.9898 + k.y * 78.233) * 43758.5453);
		float R = mix(0.8, h < 0.6 ? 0.92 + h * 0.27 : 1.15 + (h - 0.6) * 0.75,
					  pow(max(sin((q - i) * 3.14159), 0.0), 0.55))
				  / 1.47;
		c.rgb *= mix(0.68, 1.0, clamp((R * 0.9 - length(u + vec2(0.016, 0.026))) / w, 0.0, 1.0));
		if (k.z > 0.5) {
			c.rgb = mix(
				c.rgb, vec3(1.0), 0.4 * clamp((0.09 - length(u + vec2(0.2, 0.26))) / w, 0.0, 1.0));
		}
		c.a *= clamp((R - l) / w, 0.0, 1.0);
	} else { // 飞行的尾巴；三角
		float x = (u.x + 1.0) * 0.5;
		c.a *= (t == 7 ? x : 1.0) * clamp((x - abs(u.y)) / max(fwidth(u.y), 1e-4), 0.0, 1.0);
	}
	COLOR = c;
}

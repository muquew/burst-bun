shader_type canvas_item;
// 团子本体。越胖皮越薄，里面的馅越透出来。
uniform vec4 skin : source_color = vec4(1.0);
uniform vec4 fillc : source_color = vec4(0.6, 0.1, 0.1, 1.0);
uniform vec4 wob = vec4(0.0); // 2~5 阶晃动幅度
uniform vec4 wph = vec4(0.0);
uniform vec2 sq = vec2(0.0); // 拉伸方向乘幅度
uniform float fat = 0.0;
uniform float over = 0.0; // 憋着的程度
uniform float flash = 0.0;
uniform int pat = 0;
uniform float px = 100.0;
uniform float time = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D noise : repeat_enable, filter_linear;

// 自带的 smoothstep 不许 a 大于 b，有的手机会画错
float sst(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// 查表代替现算，手机上省一大半
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(noise, (i + f + 0.5) / 256.0, 0.0).r;
}

void fragment() {
	vec2 p = (UV - 0.5) * 3.0;
	float s = length(sq);
	vec2 d = s > 0.001 ? sq / s : vec2(1, 0);
	vec2 q = vec2(dot(p, d) / (1.0 + s), dot(p, vec2(-d.y, d.x)) * (1.0 + s * 0.7));
	q = q.x * d + q.y * vec2(-d.y, d.x);
	float a = atan(q.y, q.x);
	float R = 1.0 + wob.x * sin(2.0 * a + wph.x) + wob.y * sin(3.0 * a + wph.y)
			  + wob.z * sin(4.0 * a + wph.z) + wob.w * sin(5.0 * a + wph.w);
	R += over * 0.018 * sin(a * 9.0 + time * 31.0);
	float l = length(q) / R;
	vec2 u = q / R;
	if (l > 1.0) {
		COLOR = vec4(0.0);
	} else {
		float aa = 3.2 / px;
		float z = sqrt(max(0.0, 1.0 - l * l));
		vec3 n = normalize(vec3(u * 0.95, z * 0.85 + 0.12));
		vec3 L = normalize(vec3(-0.42, -0.68, 0.72));
		float dif = clamp(dot(n, L) * 0.55 + 0.5, 0.0, 1.0);
		vec3 c = skin.rgb;
		float gloss = 0.35;
		float grain = n2(u * 26.0) * 0.5 + n2(u * 9.0) * 0.5;
		c *= 0.965 + grain * 0.06;
		if (pat == 1) {
			gloss = 0.9;
		} else if (pat == 2) { // 包子褶
			float k = abs(sin(a * 9.0 + l * 3.4));
			float m = sst(0.62, 0.12, l);
			c *= 1.0 - m * sst(0.45, 0.0, k) * 0.34;
			c = mix(c, c * 0.72, sst(0.13, 0.05, l) * 0.6);
		} else if (pat == 3) { // 章鱼烧：酱汁和美乃滋
			c = mix(c, vec3(0.62, 0.3, 0.1), n2(u * 6.0) * 0.55);
			float w = u.y + sin(u.x * 9.0) * 0.05 + 0.5;
			c = mix(c, vec3(0.27, 0.1, 0.06), sst(0.2, 0.02, abs(w)) * step(abs(u.x), 0.8) * 0.85);
			float m = abs(u.y + 0.5 + sin(u.x * 15.0) * 0.09);
			c = mix(c, vec3(1.0, 0.95, 0.78), sst(0.05, 0.025, m) * step(abs(u.x), 0.66));
			gloss = 0.6;
		} else if (pat == 4) {
			c = mix(c, c * 0.7, sst(0.5, 0.75, n2(u * 13.0)) * 0.35);
			gloss = 0.7;
		} else if (pat == 5) { // 芝麻
			vec2 g = u * 7.0;
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5;
			float r = h(id) * 6.28;
			f += (vec2(h(id + 3.0), h(id + 7.0)) - 0.5) * 0.45;
			f = vec2(f.x * cos(r) - f.y * sin(r), f.x * sin(r) + f.y * cos(r));
			c = mix(c, vec3(1.0, 0.93, 0.74),
				sst(0.2, 0.14, length(f * vec2(1.0, 1.9))) * step(0.18, h(id + 11.0)));
		} else if (pat == 6) {
			float k = sin(u.y * 34.0 + n2(u * 5.0) * 5.0);
			c = mix(c, vec3(0.77, 0.52, 0.17), sst(0.55, 1.0, k) * 0.5);
		} else if (pat == 7) {
			c = mix(c, vec3(1.0, 0.33, 0.42), sst(-0.1, -1.0, u.y) * 0.85 * (1.0 - 0.2 * grain));
			c = mix(
				c, c * 0.8, sst(0.045, 0.0, abs(u.x + u.y * u.y * 0.12)) * step(u.y, -0.05) * 0.5);
		}
		// 透出来的馅：不匀，会流动
		float swirl =
			n2(u * 3.2 + vec2(time * 0.16, -time * 0.11)) * 0.5 + n2(u * 7.0 - time * 0.08) * 0.25;
		float core = sst(mix(0.12, 1.12, fat), mix(-0.3, 0.42, fat), l - swirl * 0.22)
					 * sst(0.12, 0.62, fat);
		vec3 inner = fillc.rgb * (0.78 + swirl * 0.75);
		c = mix(c, inner, core * mix(0.55, 0.93, fat));
		c = mix(c, fillc.rgb * 1.15 + 0.08, over * 0.25 * (0.5 + 0.5 * sin(time * 18.0)));
		vec3 col = c * mix(vec3(0.74, 0.54, 0.46), vec3(1.07, 1.05, 1.0), sst(0.1, 0.9, dif));
		col += c * pow(1.0 - z, 3.0) * vec3(0.30, 0.16, 0.10); // 边上透光
		vec3 H = normalize(L + vec3(0, 0, 1));
		float sp = pow(max(dot(n, H), 0.0), mix(26.0, 90.0, gloss + fat * 0.4));
		col += sp * (gloss + fat * 0.55);
		// 快撑破时的裂纹
		float cr = abs(n2(u * 4.5 + 3.0) - 0.5) + abs(n2(u * 11.0) - 0.5) * 0.4;
		col = mix(col, fillc.rgb * 1.25 + 0.1, sst(0.045, 0.0, cr) * sst(0.72, 1.0, fat) * 0.85);
		col = mix(col, vec3(1.0), flash * 0.55);
		col = mix(col, c * vec3(0.34, 0.19, 0.16),
			sst(1.0 - 5.5 / px - aa, 1.0 - 5.5 / px + aa, l) * 0.85);
		COLOR = vec4(col * tint.rgb, sst(1.0, 1.0 - aa * 2.0, l) * COLOR.a);
	}
}

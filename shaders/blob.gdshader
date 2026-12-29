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

// 一条线：离线心 d，半宽 w，边上糊 e
float ln(float d, float w, float e) {
	return clamp((w - abs(d)) / e + 0.5, 0.0, 1.0) * min(1.0, w * 2.0 / e); // 收尖的地方一直细到没有
}

void fragment() {
	vec2 p = (UV - 0.5) * 3.0;
	float e = 3.0 * fwidth(UV.x); // 屏幕上一个像素有多宽
	float s = length(sq);
	vec2 d = s > 0.001 ? sq / s : vec2(1, 0);
	vec2 q = vec2(dot(p, d) / (1.0 + s), dot(p, vec2(-d.y, d.x)) * (1.0 + s * 0.7));
	q = q.x * d + q.y * vec2(-d.y, d.x);
	float a = atan(q.y, q.x);
	// 手画的圆不会正圆，隔一会儿重描一遍，线就活了
	float beat = floor(time * 4.0) * 2.4;
	float R = 1.0 + wob.x * sin(2.0 * a + wph.x) + wob.y * sin(3.0 * a + wph.y)
			  + wob.z * sin(4.0 * a + wph.z) + wob.w * sin(5.0 * a + wph.w);
	R += over * 0.018 * sin(a * 9.0 + time * 31.0);
	// 各有各的身形，远远看个影子也认得出。up 是离头顶偏了多少
	float up = a + 1.5708;
	up -= 6.2832 * step(3.1416, up);
	float low = max(q.y, 0.0) / max(length(q), 0.001); // 底下是 1，上半身是 0
	if (pat == 0) { // 白团子：软塌塌，坐得扁
		R += 0.05 * low * (1.0 - low) * 4.0 - 0.055 * pow(low, 5.0);
	} else if (pat == 1) { // 汤圆：头顶捏出来一个尖，往一边歪
		R += 0.15 * exp(-(up - 0.1) * (up - 0.1) / 0.022) + 0.03 * exp(-(up - 0.42) * (up - 0.42) / 0.03);
	} else if (pat == 2) { // 肉包：上头一个揪，下头宽
		R += 0.17 * exp(-up * up / 0.016) - 0.045 * exp(-(abs(up) - 0.4) * (abs(up) - 0.4) / 0.025) + 0.06 * low * (1.0 - low) * 4.0 - 0.05 * pow(low, 6.0);
	} else if (pat == 4) { // 青团：矮墩墩
		R += 0.045 * cos(2.0 * a) + 0.02;
	} else if (pat == 5) { // 麻球：满身芝麻，边上也是疙瘩
		R += 0.009 * sin(a * 17.0 + 3.0 * sin(a * 3.0)) + 0.007 * sin(a * 29.0 + 1.0);
	} else if (pat == 6) { // 榴莲酥：一圈刺
		float t = abs(fract(a * 2.7058 + 0.25) - 0.5) * 2.0;
		R += 0.12 * t * t * (0.75 + 0.25 * sin(a * 5.0 + 1.0)) - 0.03;
	} else if (pat == 7) { // 寿桃：桃尖，两边鼓
		R += 0.21 * exp(-abs(up - 0.05) * 5.2) - 0.05 * exp(-(abs(up) - 0.62) * (abs(up) - 0.62) / 0.05) + 0.035 * abs(cos(a));
	}
	R += 0.008 * sin(3.0 * a + 1.0 + beat) + 0.006 * sin(7.0 * a + beat * 1.7);
	float l = length(q) / R;
	vec2 u = q / R;
	if (l > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec3 dk = vec3(0.23, 0.075, 0.07); // 墨
		vec3 c = skin.rgb;
		// 马克笔：一道一道，纸的毛糙
		float grain = n2(vec2(u.x * 21.0 + u.y * 9.0, u.y * 21.0 - u.x * 9.0));
		c *= 0.965 + 0.032 * grain + 0.035 * n2(vec2(u.x * 1.6 + u.y * 1.1, u.y * 7.0 - u.x * 4.8));
		vec3 deep = mix(c, vec3(0.42, 0.12, 0.08), 0.5);
		if (pat == 2) { // 包子褶：从顶上那个揪往下
			vec2 v = u + vec2(0.0, 1.0);
			float n = length(v);
			float k = atan(v.x, v.y) / 0.36;
			k = abs(k - floor(k + 0.5)) * 0.36 * n;
			c = mix(c, deep, ln(k, 0.034 * sst(0.92, 0.2, n), e) * step(0.17, n) * 0.85);
			c = mix(c, deep, ln(n - 0.17, 0.02, e) * 0.8);
		} else if (pat == 3) { // 章鱼烧：酱汁和美乃滋
			float y = u.y + 0.2 - 0.09 * sin(u.x * 8.0 + 1.0) - 0.05 * sin(u.x * 15.0);
			float sauce = clamp(-y / e, 0.0, 1.0) * clamp((0.86 - l) / e, 0.0, 1.0);
			c = mix(c, vec3(0.42, 0.17, 0.09) * (0.92 + 0.14 * grain), sauce);
			c = mix(c, dk, ln(y, 0.018, e) * clamp((0.86 - l) / e, 0.0, 1.0) * 0.8);
			vec2 g = u * 9.0; // 海苔碎
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5 + (vec2(h(id + 3.0), h(id + 7.0)) - 0.5) * 0.5;
			c = mix(c, vec3(0.24, 0.47, 0.17), sst(0.24, 0.17, length(f * vec2(1.0, 1.7))) * step(0.62, h(id)) * sauce);
			float m = u.y + 0.52 + 0.085 * (abs(fract(u.x * 2.6) - 0.5) * 4.0 - 1.0);
			c = mix(c, vec3(1.0, 0.95, 0.78), ln(m, 0.036, e) * step(abs(u.x), 0.62));
		} else if (pat == 4) { // 艾草碎
			vec2 g = u * 5.5;
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5 + (vec2(h(id + 3.0), h(id + 7.0)) - 0.5) * 0.5;
			f = vec2(f.x + f.y * 0.7, f.y - f.x * 0.7);
			c = mix(c, deep, sst(0.16, 0.1, length(f * vec2(0.6, 2.2))) * step(0.45, h(id)) * 0.6);
			// 底下垫一片箬叶
			float y = u.y - 0.6 + 0.07 * sin(u.x * 4.0 + 0.8) + 0.12 * u.x * u.x;
			vec3 leaf = vec3(0.77, 0.72, 0.36) * (0.92 + 0.12 * grain);
			c = mix(c, leaf, clamp(y / e, 0.0, 1.0));
			c = mix(c, leaf * 0.7, ln(fract(u.x * 4.5 + u.y * 1.2) - 0.5, 0.05, e * 4.5) * clamp(y / e, 0.0, 1.0) * 0.7);
			c = mix(c, dk, ln(y, 0.018, e) * 0.85);
		} else if (pat == 5) { // 芝麻，一粒一粒描了边
			c = mix(c, vec3(0.62, 0.32, 0.13), sst(0.1, 1.0, u.y + 0.25 * u.x) * 0.45); // 底下炸得深
			vec2 g = u * 5.2;
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5;
			float r = h(id) * 6.28;
			f += (vec2(h(id + 3.0), h(id + 7.0)) - 0.5) * 0.4;
			f = vec2(f.x * cos(r) - f.y * sin(r), f.x * sin(r) + f.y * cos(r));
			float k = length(f * vec2(1.0, 1.8));
			float on = step(0.3, h(id + 11.0));
			c = mix(c, deep, sst(0.33, 0.28, k) * on);
			c = mix(c, vec3(1.0, 0.94, 0.77), sst(0.25, 0.2, k) * on);
		} else if (pat == 6) { // 一层一层的酥皮
			float k = u.y * 5.2 + 0.5 * sin(u.x * 3.2 + 0.6) + 0.22 * sin(u.x * 8.0);
			float i = floor(k + 0.5);
			float w = 0.021 * sst(0.0, 0.35, n2(vec2(u.x * 2.4 + i * 5.3, i)) - 0.22);
			c = mix(c, deep, ln((k - i) / 5.2, w, e) * 0.8);
		} else if (pat == 7) { // 寿桃：上半边抹红，底边是一道道的笔触
			float k = u.y + 0.16 * sin(u.x * 3.0) + 0.17 * abs(fract((u.x + u.y * 0.35) * 5.0) - 0.5);
			c = mix(c, vec3(1.0, 0.42, 0.47) * (0.95 + 0.08 * grain), clamp((-0.24 - k) / e, 0.0, 1.0) * 0.85);
			c = mix(c, vec3(0.75, 0.18, 0.26), ln(u.x + u.y * u.y * 0.14, 0.02 * sst(-0.02, -0.4, u.y), e));
		}
		// 透出来的馅：一团，边是抖的，会流动
		if (fat > 0.12) {
			float swirl = n2(u * 3.2 + vec2(time * 0.16, -time * 0.11)) * 0.62
						  + n2(u * 7.0 - time * 0.08) * 0.38;
			float rim = mix(-0.12, 0.86, sqrt(sst(0.1, 1.05, fat))) - l + (swirl - 0.5) * 0.3;
			vec3 inner = fillc.rgb * (0.94 + 0.1 * grain);
			inner = mix(inner, inner * 0.72, clamp((swirl - 0.56) / e * 0.12, 0.0, 1.0)); // 深一块浅一块
			float k = fract((u.x - u.y) * 7.0) - 0.5;
			c = mix(c, mix(c, inner, 0.6), clamp((rim + 0.12) / e, 0.0, 1.0) * clamp((0.22 - abs(k)) / (e * 7.0), 0.0, 1.0));
			c = mix(c, inner, clamp(rim / e, 0.0, 1.0) * mix(0.72, 0.96, fat));
			c = mix(c, inner * 0.5, ln(rim, 0.012, e) * 0.7);
		}
		c = mix(c, fillc.rgb * 1.15 + 0.08, over * 0.25 * (0.5 + 0.5 * sin(time * 18.0)));
		// 右下一牙影子，排线画的
		float m = length(u + vec2(0.15, 0.17)) + 0.012 * sin(a * 6.0);
		float sh = clamp((m - 0.985) / e, 0.0, 1.0);
		float ht = fract((u.x * 0.73 + u.y * 0.68) * 9.5 + 0.25 * n2(u * 2.0)) - 0.5;
		deep = mix(c, vec3(0.30, 0.07, 0.07), 0.5);
		c = mix(c, deep, sh * 0.3);
		c = mix(c, deep, sh * clamp((0.14 + 0.5 * (m - 1.0) - abs(ht)) / (e * 9.5) + 0.5, 0.0, 1.0) * 0.75);
		// 左上一道白，后头跟一个点
		float w = a + 2.32;
		float lr = pat == 5 || pat == 6 ? length(q) * 1.02 : l; // 边上带刺的，高光别跟着折
		c = mix(c, vec3(1.0), ln(lr - 0.76, 0.042 * sqrt(max(0.0, 1.0 - w * w * 5.2)), e) * 0.92);
		c = mix(c, vec3(1.0), clamp((0.036 - length(u - vec2(-0.21, -0.74))) / e, 0.0, 1.0) * 0.92);
		if (pat == 1) { // 尖上渗出来的黑芝麻，往下淌了两道
			float x = u.x - 0.07;
			float y = u.y + 0.79 - 0.1 * cos(x * 21.0) + 1.6 * x * x;
			c = mix(c, fillc.rgb * (0.95 + 0.12 * grain), clamp(-y / e, 0.0, 1.0));
			c = mix(c, dk, ln(y, 0.014, e) * step(abs(x), 0.36) * 0.8);
			c = mix(c, vec3(1.0), clamp((0.03 - length(vec2(x + 0.05, u.y + 0.89))) / e, 0.0, 1.0) * 0.6);
		}
		if (pat == 1) { // 汤圆是糯的，多一块亮
			c = mix(c, vec3(1.0), clamp((0.09 - length((u - vec2(-0.33, -0.47)) * vec2(0.8, 1.1))) / e, 0.0, 1.0) * 0.8);
		}
		// 快撑破时的裂纹
		if (fat > 0.7) {
			float cr = abs(n2(u * 4.5 + 3.0) - 0.5) + abs(n2(u * 11.0) - 0.5) * 0.4;
			float k = 0.05 * sst(0.72, 1.0, fat);
			c = mix(c, dk, clamp((k + 0.012 - cr) / (e * 3.0), 0.0, 1.0) * 0.55);
			c = mix(c, fillc.rgb * 1.3 + 0.12, clamp((k - 0.012 - cr) / (e * 3.0), 0.0, 1.0));
		}
		c = mix(c, vec3(1.0), flash * 0.55);
		// 墨边，有粗有细
		float edge = (1.0 + 0.27 * sin(a * 2.0 + 0.7) + 0.16 * sin(a * 5.0 + beat)) * max(5.4 / px, 0.052);
		c = mix(c, dk, clamp((l - 1.0 + edge) / e + 0.5, 0.0, 1.0));
		COLOR = vec4(c * tint.rgb, clamp((1.0 - l) / e, 0.0, 1.0) * COLOR.a);
	}
}

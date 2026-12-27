shader_type canvas_item;
uniform vec2 size = vec2(1600, 900);
uniform int kind = 0;
uniform bool portrait = false;
uniform int part = 0; // 0 整张地面，1 单画转盘，2 单画一截履带
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 view = vec4(0.0, 0.0, 1600.0, 900.0); // 这张贴图盖住场地的哪一块

float h(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.3);
}

float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(noise, (i + f + 0.5) / 256.0, 0.0).r;
}

float fb(vec2 p) {
	return n2(p) * 0.5 + n2(p * 2.1 + 7.0) * 0.3 + n2(p * 4.3 + 3.0) * 0.2;
}

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// 自带的 smoothstep 不许 a 大于 b，有的手机会画错
float st(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

vec3 wood(vec2 p, vec3 a, vec3 b) {
	float g = fb(vec2(p.x * 0.004, p.y * 0.05));
	float r = sin(p.y * 0.09 + g * 13.0) * 0.5 + 0.5;
	return mix(a, b, r * 0.45 + n2(vec2(p.x * 0.02, p.y * 0.7)) * 0.35);
}

vec3 weave(vec2 p, vec3 a, vec3 b) {
	vec2 g = p / 46.0;
	vec2 i = floor(g), f = fract(g);
	bool hz = mod(i.x + i.y, 2.0) < 1.0;
	float u = hz ? f.y : f.x;
	float v = hz ? f.x : f.y;
	float s = sin(u * 3.1416);
	float e = st(0.0, 0.1, u) * st(1.0, 0.9, u);
	vec3 c = mix(a, b, 0.35 + 0.5 * s * (0.72 + 0.28 * sin(v * 3.1416)));
	c *= 0.9 + 0.16 * n2(hz ? vec2(p.x * 0.03, p.y * 0.5) : vec2(p.x * 0.5, p.y * 0.03));
	return c * mix(0.6, 1.0, e);
}

float ring(float d, float r, float t) {
	return st(t, t * 0.4, abs(d - r));
}

vec3 disc(vec2 q, float r) { // 转盘
	float an = atan(q.y, q.x);
	vec3 g = mix(vec3(0.74, 0.16, 0.12), vec3(0.86, 0.25, 0.16),
		0.5 + 0.5 * sin(an * 12.0) * st(120.0, 260.0, r));
	g = mix(
		g, vec3(1.0, 0.80, 0.36), ring(r, 262.0, 9.0) + ring(r, 120.0, 6.0) + ring(r, 60.0, 5.0));
	return mix(g, vec3(1.0, 0.82, 0.4), st(12.0, 8.0, abs(r - 190.0 - 26.0 * sin(an * 8.0))) * 0.9);
}

vec3 belt(float x, float yy) { // 履带，x 每 120 一个花样
	vec3 f = vec3(0.21, 0.25, 0.29) * (0.92 + 0.1 * n2(vec2(x, yy * 900.0) * 0.3));
	float ch = fract((x + abs(yy) * 900.0) / 120.0);
	f = mix(f, vec3(0.98, 0.74, 0.24), st(0.03, 0.0, abs(ch - 0.5) - 0.09) * 0.65);
	return f * (1.0 - 0.35 * st(0.10, 0.12, abs(yy)));
}

void fragment() {
	if (part == 1) {
		vec2 q = (UV - 0.5) * 560.0;
		float r = length(q);
		COLOR = vec4(disc(q, r), st(272.0, 269.0, r));
	} else if (part == 2) {
		COLOR = vec4(belt(UV.x * 480.0, (UV.y - 0.5) * 0.24), 1.0);
	} else {
		vec2 w = view.xy + UV * view.zw;
		vec2 c = size * 0.5;
		vec2 p = w - c;
		float d = box(p, c + 6.0, 54.0);
		vec2 q = portrait ? p.yx : p; // 横屏坐标下的图案
		vec3 f = vec3(0.9), o = vec3(0.6), rim = vec3(0.75, 0.52, 0.26);
		if (kind == 0) {
			f = weave(q, vec3(0.72, 0.53, 0.28), vec3(0.98, 0.85, 0.56));
			float pr = length(q * vec2(0.62, 1.0));
			f = mix(f, vec3(0.99, 0.95, 0.85) * (0.96 + 0.05 * n2(q * 0.05)),
				st(398.0, 392.0, pr) * 0.72);
			f *= 1.0 - ring(pr, 395.0, 5.0) * 0.25;
			o = vec3(0.70, 0.13, 0.09);
			vec2 g = abs(fract(w / 130.0) - 0.5);
			o *= 1.0 - 0.22 * st(0.035, 0.015, abs(abs(g.x - g.y) - 0.12))
				 - 0.18 * st(0.03, 0.012, abs(max(g.x, g.y) - 0.44));
		} else if (kind == 1) {
			f = wood(q, vec3(0.80, 0.56, 0.31), vec3(0.95, 0.76, 0.49));
			f = mix(f, vec3(1.0, 0.97, 0.91), st(0.52, 0.8, fb(q * 0.006 + 4.0)) * 0.75);
			for (int i = 0; i < 7; i++) {
				vec2 a = vec2(h(vec2(float(i), 2.0)) - 0.5, h(vec2(float(i), 9.0)) - 0.5)
						 * vec2(1300, 700);
				vec2 r = q - a;
				float an = h(vec2(float(i), 5.0)) * 1.2 - 0.6;
				r = vec2(r.x * cos(an) + r.y * sin(an), -r.x * sin(an) + r.y * cos(an));
				f *= 1.0 - 0.28 * st(2.2, 0.6, abs(r.y)) * st(130.0, 90.0, abs(r.x));
			}
			vec2 t = abs(fract(w / 150.0) - 0.5);
			o = mix(vec3(0.12, 0.48, 0.42), vec3(0.17, 0.60, 0.52), h(floor(w / 150.0)));
			o = mix(vec3(0.88, 0.92, 0.85), o, st(0.485, 0.47, max(t.x, t.y)));
			o += 0.10 * st(0.2, 0.0, length(fract(w / 150.0) - vec2(0.25, 0.22)));
			rim = vec3(0.55, 0.33, 0.16);
		} else if (kind == 2) {
			f = vec3(0.96, 0.96, 0.93);
			float r = length(q);
			float b = 0.0;
			b += ring(abs(box(q, c - 34.0, 40.0)), 0.0, 4.0);
			f = mix(f, vec3(0.10, 0.27, 0.62), b);
			vec2 g = fract(q / 160.0) - 0.5;
			float fl = length(g);
			float pa = atan(g.y, g.x);
			f = mix(f, vec3(0.34, 0.50, 0.80),
				st(0.02, 0.0, abs(fl - 0.20 - 0.06 * cos(pa * 6.0))) * 0.5 * st(300.0, 330.0, r));
			f *= 1.0 - 0.28 * st(300.0, 268.0, r) * step(269.0, r);
			o = mix(vec3(0.38, 0.06, 0.12), vec3(0.47, 0.09, 0.15),
				step(0.5, fract((w.x + w.y) / 120.0)));
			rim = vec3(0.55, 0.13, 0.10);
		} else if (kind == 3) {
			float k = fb(q * 0.009);
			f = mix(vec3(0.60, 0.86, 0.95), vec3(0.90, 0.98, 1.0), k);
			vec2 g = q / 118.0;
			vec2 i = floor(g);
			vec2 s = fract(g) - 0.5 + (vec2(h(i), h(i + 4.0)) - 0.5) * 0.5;
			float hh = h(i + 9.0);
			vec3 fc = hh < 0.33	  ? vec3(0.82, 0.16, 0.18)
					  : hh < 0.66 ? vec3(0.98, 0.72, 0.18)
								  : vec3(0.45, 0.25, 0.52);
			f = mix(f, mix(fc, f, 0.32),
				st(0.13, 0.115, length(s) + 0.02 * sin(atan(s.y, s.x) * 5.0))
					* step(0.3, h(i + 2.0)));
			o = mix(vec3(1.0, 0.76, 0.15), vec3(1.0, 0.84, 0.32), step(0.5, fract(w.y / 110.0)));
			rim = vec3(0.96, 0.98, 1.0);
		} else if (kind == 4) {
			f = mix(
				vec3(0.93, 0.80, 0.60), vec3(0.86, 0.69, 0.47), n2(vec2(q.x * 0.008, q.y * 0.16)));
			o = wood(w.yx, vec3(0.28, 0.13, 0.09), vec3(0.42, 0.21, 0.13));
			rim = vec3(0.18, 0.20, 0.24);
		} else if (kind == 5) {
			vec2 g = q / 120.0;
			g.x += step(1.0, mod(g.y, 2.0)) * 0.5;
			vec2 s = fract(g) - 0.5;
			f = mix(vec3(1.0, 0.80, 0.82), vec3(1.0, 0.93, 0.86), st(0.29, 0.27, length(s)));
			f += 0.05 * n2(q * 0.02);
			o = mix(vec3(0.33, 0.76, 0.66), vec3(0.42, 0.83, 0.73),
				step(0.5, fract((w.x - w.y) / 140.0)));
			rim = vec3(1.0, 0.97, 0.90);
		} else if (kind == 6) {
			f = vec3(0.30, 0.30, 0.33) * (0.86 + 0.22 * n2(vec2(q.x * 0.012, q.y * 0.5)));
			vec2 a = abs(q);
			vec2 v = a - vec2(300, 180);
			float r = 1e4;
			if (q.x * q.y > 0.0 || true) {
				r = length(v);
			}
			f = mix(f, vec3(0.15, 0.15, 0.17), st(136.0, 130.0, r));
			for (int i = 1; i < 4; i++) {
				f = mix(f, vec3(0.44, 0.44, 0.47), ring(r, 34.0 * float(i), 6.0));
			}
			f = mix(f, vec3(1.0, 0.52, 0.14), st(26.0, 4.0, r) * 0.6);
			vec2 t = fract(w / vec2(170, 90) + vec2(step(1.0, mod(w.y / 90.0, 2.0)) * 0.5, 0));
			o = mix(vec3(0.93, 0.46, 0.20), vec3(0.86, 0.37, 0.15), h(floor(w / vec2(170, 90))));
			o = mix(vec3(0.98, 0.85, 0.68), o,
				st(0.0, 0.03, min(t.x, 1.0 - t.x)) * st(0.0, 0.055, min(t.y, 1.0 - t.y)));
			rim = vec3(0.62, 0.63, 0.66);
		} else {
			vec2 g = fract(q / 220.0) - 0.5;
			float r = length(g);
			f = vec3(0.80, 0.15, 0.11);
			f = mix(f, vec3(0.98, 0.74, 0.30), (ring(r, 0.36, 0.014) + ring(r, 0.31, 0.008)) * 0.8);
			float pa = atan(g.y, g.x);
			f = mix(f, vec3(0.98, 0.74, 0.30),
				st(0.018, 0.0, abs(r - 0.17 - 0.05 * cos(pa * 5.0))) * 0.8);
			vec2 k = abs(fract(q / 220.0 + 0.5) - 0.5);
			f = mix(f, vec3(0.98, 0.74, 0.30), st(0.02, 0.008, abs(k.x + k.y - 0.13)) * 0.8);
			f = mix(f, vec3(1.0, 0.82, 0.42), ring(abs(box(q, c - 30.0, 40.0)), 0.0, 6.0));
			o = vec3(0.36, 0.05, 0.05) * (1.0 + 0.3 * step(0.5, fract(w.x / 90.0)));
			rim = vec3(0.98, 0.76, 0.34);
		}
		float wd = 40.0;
		vec3 col;
		if (d < 0.0) {
			col = f;
			col *= mix(0.68, 1.0, st(0.0, -70.0, d + (p.x + p.y) * 0.012));
		} else if (d < wd) {
			float u = d / wd;
			float bv = sin(u * 3.1416);
			vec2 dir = normalize(p / c);
			float li = dot(dir, vec2(-0.5, -0.8)) * (u - 0.5) * -1.4;
			col = rim * (0.74 + 0.34 * bv + li * 0.35);
			if (kind == 0) {
				float an = p.x + p.y;
				col *= 0.88 + 0.16 * step(0.12, fract(an / 210.0));
				col *= 0.93 + 0.1 * n2(vec2(d * 0.6, (p.x - p.y) * 0.01));
			}
		} else {
			col = o;
			float s = box(p - vec2(16, 34), c + 46.0, 90.0);
			col *= mix(0.45, 1.0, st(-10.0, 70.0, s));
		}
		col *= 1.0 - 0.30 * st(700.0, 1700.0, length(p));
		COLOR = vec4(col, 1.0);
	}
}

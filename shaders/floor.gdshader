shader_type canvas_item;
uniform vec2 size = vec2(1600, 900);
uniform int kind = 0;
uniform bool portrait = false;
uniform float spin = 0.0;
uniform float time = 0.0;
uniform vec4 view = vec4(0.0, 0.0, 1600.0, 900.0); // 这张贴图盖住场地的哪一块
float h(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.3); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { return n2(p) * .5 + n2(p * 2.1 + 7.0) * .3 + n2(p * 4.3 + 3.0) * .2; }
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float st(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); } // 自带的 smoothstep 不许 a 大于 b，有的手机会画错
vec3 wood(vec2 p, vec3 a, vec3 b) { float g = fb(vec2(p.x * .004, p.y * .05)); float r = sin(p.y * .09 + g * 13.0) * .5 + .5; return mix(a, b, r * .45 + n2(vec2(p.x * .02, p.y * .7)) * .35); }
vec3 weave(vec2 p, vec3 a, vec3 b) { vec2 g = p / 46.0; vec2 i = floor(g), f = fract(g); bool hz = mod(i.x + i.y, 2.0) < 1.0; float u = hz ? f.y : f.x; float v = hz ? f.x : f.y; float s = sin(u * 3.1416); float e = st(.0, .1, u) * st(1.0, .9, u); vec3 c = mix(a, b, .35 + .5 * s * (.72 + .28 * sin(v * 3.1416))); c *= .9 + .16 * n2(hz ? vec2(p.x * .03, p.y * .5) : vec2(p.x * .5, p.y * .03)); return c * mix(.6, 1.0, e); }
float ring(float d, float r, float t) { return st(t, t * .4, abs(d - r)); }
void fragment() {
	vec2 w = view.xy + UV * view.zw;
	vec2 c = size * .5; vec2 p = w - c; float d = box(p, c + 6.0, 54.0);
	vec2 q = portrait ? p.yx : p; // 横屏坐标下的图案
	vec3 f = vec3(.9), o = vec3(.6), rim = vec3(.75, .52, .26);
	if (kind == 0) {
		f = weave(q, vec3(.72, .53, .28), vec3(.98, .85, .56)); float pr = length(q * vec2(.62, 1.0)); f = mix(f, vec3(.99, .95, .85) * (.96 + .05 * n2(q * .05)), st(398.0, 392.0, pr) * .72); f *= 1.0 - ring(pr, 395.0, 5.0) * .25;
		o = vec3(.70, .13, .09); vec2 g = abs(fract(w / 130.0) - .5); o *= 1.0 - .22 * st(.035, .015, abs(abs(g.x - g.y) - .12)) - .18 * st(.03, .012, abs(max(g.x, g.y) - .44));
	} else if (kind == 1) {
		f = wood(q, vec3(.80, .56, .31), vec3(.95, .76, .49)); f = mix(f, vec3(1.0, .97, .91), st(.52, .8, fb(q * .006 + 4.0)) * .75);
		for (int i = 0; i < 7; i++) { vec2 a = vec2(h(vec2(float(i), 2.0)) - .5, h(vec2(float(i), 9.0)) - .5) * vec2(1300, 700); vec2 r = q - a; float an = h(vec2(float(i), 5.0)) * 1.2 - .6; r = vec2(r.x * cos(an) + r.y * sin(an), -r.x * sin(an) + r.y * cos(an)); f *= 1.0 - .28 * st(2.2, .6, abs(r.y)) * st(130.0, 90.0, abs(r.x)); }
		vec2 t = abs(fract(w / 150.0) - .5); o = mix(vec3(.12, .48, .42), vec3(.17, .60, .52), h(floor(w / 150.0))); o = mix(vec3(.88, .92, .85), o, st(.485, .47, max(t.x, t.y))); o += .10 * st(.2, .0, length(fract(w / 150.0) - vec2(.25, .22))); rim = vec3(.55, .33, .16);
	} else if (kind == 2) {
		f = vec3(.96, .96, .93); float r = length(q); float b = 0.0; b += ring(abs(box(q, c - 34.0, 40.0)), .0, 4.0); f = mix(f, vec3(.10, .27, .62), b);
		vec2 g = fract(q / 160.0) - .5; float fl = length(g); float pa = atan(g.y, g.x); f = mix(f, vec3(.34, .50, .80), st(.02, .0, abs(fl - .20 - .06 * cos(pa * 6.0))) * .5 * st(300.0, 330.0, r));
		float an = atan(q.y, q.x) - spin * (portrait ? -1.0 : 1.0); vec3 g2 = mix(vec3(.74, .16, .12), vec3(.86, .25, .16), .5 + .5 * sin(an * 12.0) * st(120.0, 260.0, r)); g2 = mix(g2, vec3(1.0, .80, .36), ring(r, 262.0, 9.0) + ring(r, 120.0, 6.0) + ring(r, 60.0, 5.0)); g2 = mix(g2, vec3(1.0, .82, .4), st(12.0, 8.0, abs(r - 190.0 - 26.0 * sin(an * 8.0))) * .9); f = mix(f, g2, st(271.0, 268.0, r)); f *= 1.0 - .28 * st(300.0, 268.0, r) * step(269.0, r);
		o = mix(vec3(.38, .06, .12), vec3(.47, .09, .15), step(.5, fract((w.x + w.y) / 120.0))); rim = vec3(.55, .13, .10);
	} else if (kind == 3) {
		float k = fb(q * .009 + vec2(time * .03, 0)); f = mix(vec3(.60, .86, .95), vec3(.90, .98, 1.0), k); f += st(.05, .0, abs(n2(q * .012 + time * .05) - .5)) * .16;
		vec2 g = q / 118.0; vec2 i = floor(g); vec2 s = fract(g) - .5 + (vec2(h(i), h(i + 4.0)) - .5) * .5; float hh = h(i + 9.0); vec3 fc = hh < .33 ? vec3(.82, .16, .18) : hh < .66 ? vec3(.98, .72, .18) : vec3(.45, .25, .52); f = mix(f, mix(fc, f, .32), st(.13, .115, length(s) + .02 * sin(atan(s.y, s.x) * 5.0)) * step(.3, h(i + 2.0)));
		o = mix(vec3(1.0, .76, .15), vec3(1.0, .84, .32), step(.5, fract(w.y / 110.0))); rim = vec3(.96, .98, 1.0);
	} else if (kind == 4) {
		f = mix(vec3(.93, .80, .60), vec3(.86, .69, .47), n2(vec2(q.x * .008, q.y * .16))); float y = q.y / 900.0 + .5; float up = step(.12, y) * step(y, .36); float dn = step(.64, y) * step(y, .88); float s = up - dn;
		if (abs(s) > .5) { float yy = up > .5 ? (y - .24) : (y - .76); float x = q.x - s * time * 150.0; f = vec3(.21, .25, .29) * (.92 + .1 * n2(q * .3)); float ch = fract((x * s - abs(yy) * 900.0 * -1.0 * 1.0) / 120.0); f = mix(f, vec3(.98, .74, .24), st(.03, .0, abs(ch - .5) - .09) * .65); f *= 1.0 - .35 * st(.10, .12, abs(yy)); }
		o = wood(w.yx, vec3(.28, .13, .09), vec3(.42, .21, .13)); rim = vec3(.18, .20, .24);
	} else if (kind == 5) {
		vec2 g = q / 120.0; g.x += step(1.0, mod(g.y, 2.0)) * .5; vec2 s = fract(g) - .5; f = mix(vec3(1.0, .80, .82), vec3(1.0, .93, .86), st(.29, .27, length(s))); f += .05 * n2(q * .02);
		o = mix(vec3(.33, .76, .66), vec3(.42, .83, .73), step(.5, fract((w.x - w.y) / 140.0))); rim = vec3(1.0, .97, .90);
	} else if (kind == 6) {
		f = vec3(.30, .30, .33) * (.86 + .22 * n2(vec2(q.x * .012, q.y * .5))); vec2 a = abs(q); vec2 v = a - vec2(300, 180); float r = 1e4; if (q.x * q.y > 0.0 || true) r = length(v); f = mix(f, vec3(.15, .15, .17), st(136.0, 130.0, r)); for (int i = 1; i < 4; i++) f = mix(f, vec3(.44, .44, .47), ring(r, 34.0 * float(i), 6.0)); f = mix(f, vec3(1.0, .52, .14), st(26.0, 4.0, r) * (.75 + .25 * sin(time * 7.0)));
		vec2 t = fract(w / vec2(170, 90) + vec2(step(1.0, mod(w.y / 90.0, 2.0)) * .5, 0)) ; o = mix(vec3(.93, .46, .20), vec3(.86, .37, .15), h(floor(w / vec2(170, 90)))); o = mix(vec3(.98, .85, .68), o, st(.0, .03, min(t.x, 1.0 - t.x)) * st(.0, .055, min(t.y, 1.0 - t.y))); rim = vec3(.62, .63, .66);
	} else {
		vec2 g = fract(q / 220.0) - .5; float r = length(g); f = vec3(.80, .15, .11); f = mix(f, vec3(.98, .74, .30), (ring(r, .36, .014) + ring(r, .31, .008)) * .8); float pa = atan(g.y, g.x); f = mix(f, vec3(.98, .74, .30), st(.018, .0, abs(r - .17 - .05 * cos(pa * 5.0))) * .8); vec2 k = abs(fract(q / 220.0 + .5) - .5); f = mix(f, vec3(.98, .74, .30), st(.02, .008, abs(k.x + k.y - .13)) * .8);
		f = mix(f, vec3(1.0, .82, .42), ring(abs(box(q, c - 30.0, 40.0)), .0, 6.0)); o = vec3(.36, .05, .05) * (1.0 + .3 * step(.5, fract(w.x / 90.0))); rim = vec3(.98, .76, .34);
	}
	float wd = 40.0; vec3 col;
	if (d < 0.0) { col = f; col *= mix(.68, 1.0, st(0.0, -70.0, d + (p.x + p.y) * .012)); }
	else if (d < wd) { float u = d / wd; float bv = sin(u * 3.1416); vec2 dir = normalize(p / c); float li = dot(dir, vec2(-.5, -.8)) * (u - .5) * -1.4; col = rim * (.74 + .34 * bv + li * .35); if (kind == 0) { float an = p.x + p.y; col *= .88 + .16 * step(.12, fract(an / 210.0)); col *= .93 + .1 * n2(vec2(d * .6, (p.x - p.y) * .01)); } }
	else { col = o; float s = box(p - vec2(16, 34), c + 46.0, 90.0); col *= mix(.45, 1.0, st(-10.0, 70.0, s)); }
	col *= 1.0 - .30 * st(700.0, 1700.0, length(p));
	COLOR = vec4(col, 1.0);
}

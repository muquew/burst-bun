shader_type canvas_item;
// 一次画很多小面团，颜色从顶点色传进来
varying vec4 tint;
float sst(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); } // 自带的 smoothstep 不许 a 大于 b，有的手机会画错
void vertex() { tint = COLOR; }
void fragment() {
	vec2 u = (UV - .5) * 2.2; float l = length(u); float z = sqrt(max(0.0, 1.0 - l * l));
	vec3 n = normalize(vec3(u, z * .85 + .1)); vec3 L = normalize(vec3(-.42, -.68, .72)); float d = clamp(dot(n, L) * .55 + .5, 0.0, 1.0);
	vec3 c = tint.rgb * mix(vec3(.80, .58, .44), vec3(1.06, 1.04, 1.0), sst(.12, .85, d)); c += tint.rgb * pow(1.0 - z, 3.0) * .25;
	c += pow(max(dot(n, normalize(L + vec3(0, 0, 1))), 0.0), 40.0) * .55; float w = fwidth(l);
	c = mix(c, tint.rgb * vec3(.36, .20, .16), sst(.84 - w, .86 + w, l) * .85);
	COLOR = vec4(c, sst(1.0, 1.0 - w * 1.6, l) * tint.a);
}

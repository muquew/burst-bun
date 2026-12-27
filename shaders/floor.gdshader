shader_type canvas_item;
// 地面：桌布一小块铺满，上面压一张台面，图都是画好的（tools/art/tables.py）。只在换场地、换屏幕大小时画一次。
uniform sampler2D table : filter_linear_mipmap, repeat_disable;
uniform sampler2D cloth : filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(1600.0, 900.0);
uniform float side = 340.0; // 桌布一块多大
uniform bool portrait = false;
uniform vec4 view = vec4(0.0, 0.0, 1600.0, 900.0); // 这张贴图盖住场地的哪一块

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// 自带的 smoothstep 不许 a 大于 b，有的手机会画错
float st(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

void fragment() {
	vec2 w = view.xy + UV * view.zw;
	vec2 p = w - size * 0.5;
	vec3 col = texture(cloth, p / side).rgb;
	// 桌子投在桌布上的影子
	col *= mix(0.42, 1.0, st(-10.0, 60.0, box(p - vec2(14.0, 30.0), size * 0.5 + 44.0, 90.0)));
	// 竖屏把台面转过来，左上来的光还是左上
	vec4 t = texture(table, (portrait ? p.yx : p) / vec2(1748.0, 1048.0) + 0.5);
	col = mix(col, t.rgb, t.a);
	COLOR = vec4(col * (1.0 - 0.28 * st(750.0, 1700.0, length(p))), 1.0);
}

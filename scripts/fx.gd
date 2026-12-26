class_name Fx
extends Node2D
# 粒子、飞溅、飘字。图形都画在舞台给的 canvas 上（一次画完），自己只写字。

var parts: Array = []
var cap := 260                # 流畅优先时少放点
var rings: Array = []
var texts: Array = []
var eyes: Array = []          # 爆掉以后滚出来的两只眼珠
var canvas: Node2D
var fresh := false            # 有新溅上去的，等舞台补画
var shown := 0
var drawn := 0
var splats: Array = []
var font: Font
var size := Vector2(1600, 900)

func p(pos: Vector2, vel: Vector2, r: float, c: Color, life: float, kind := 0, grav := 0.0, drag := 2.0) -> void:
	if parts.size() < cap: parts.append([pos, vel, r, c, life, life, kind, grav, drag, randf() * TAU, randf_range(-9, 9)])

func burst_dots(pos: Vector2, dir: Vector2, n: int, sp: float, c: Color, spread := .6, r := 7.0, life := .5) -> void:
	for i in n: p(pos, dir.rotated(randfn(0, spread)) * sp * randf_range(.3, 1.1), r * randf_range(.5, 1.3), c.lightened(randf() * .15), life * randf_range(.6, 1.3))

func ring(pos: Vector2, r0: float, r1: float, c: Color, life := .4, w := 10.0) -> void: rings.append([pos, r0, r1, c, life, life, w])

func say(pos: Vector2, s: String, c: Color, sz := 40, life := .9, flip := false) -> void:
	if not s.begins_with("+") and not flip: # 几句话挤在一处时往上摞，别互相压着
		for i in range(texts.size() - 1, -1, -1):
			var q: Array = texts[i]
			if not q[1].begins_with("+") and absf(q[0].x - pos.x) < 190 and absf(q[0].y - pos.y) < 52: pos.y = q[0].y - 54 if q[0].y > 170 else q[0].y + 54
	var ww := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * sz / 48.0; var w := ww * .5 + 20; texts.append([Vector2(clampf(pos.x, w, size.x - w), clampf(pos.y, sz + 50.0 * life, size.y - 20)), s, c, sz, life, life, ww, flip])

func splat(pos: Vector2, r: float, c: Color) -> void:
	splats.append([pos, r, c, randi() % 250])
	if splats.size() > 220: splats = splats.slice(60); shown = maxi(0, shown - 60)
	fresh = true

func clear_all() -> void: parts.clear(); rings.clear(); texts.clear(); eyes.clear(); splats.clear(); shown = 0; fresh = true

func draw_splats(n: Node2D, k: float) -> void: # 从第 drawn 个起补画
	for i in range(drawn, splats.size()): var s: Array = splats[i]; var r: float = s[1] * 1.47 * k; Ink.put(n, Rect2(s[0] * k - Vector2(r, r), Vector2(r, r) * 2), Ink.GOO, s[2], s[3], 1 if s[1] > 14 else 0)

func pop(b: Sim.Blob) -> void:
	var c: Color = b.ch.fillc; var R := b.r()
	for i in 34:
		var a := randf() * TAU; var d := R * (.2 + pow(randf(), 1.6) * 4.6); splat((b.pos + Vector2.from_angle(a) * d).clamp(Vector2.ONE * 8, size - Vector2.ONE * 8), randf_range(9, 46) * (1.25 - d / R * .15), c.lightened(randf_range(-.05, .1)))
	splat(b.pos, R * .95, c)
	for i in mini(90, cap / 2): p(b.pos + Vector2.from_angle(randf() * TAU) * R * randf() * .7, Vector2.from_angle(randf() * TAU) * randf_range(250, 1500), randf_range(5, 21), c.lightened(randf() * .2), randf_range(.5, 1.25), 0, 900.0, 1.6)
	for i in 26: p(b.pos + Vector2.from_angle(TAU * i / 26) * R * .8, Vector2.from_angle(TAU * i / 26 + randf() * .2) * randf_range(420, 1050), randf_range(15, 34), b.ch.skin, randf_range(.9, 1.7), 1, 500.0, 1.7)
	ring(b.pos, R * .5, R * 6, Color(1, 1, 1, .9), .5, 34); ring(b.pos, R * .3, R * 4, Color(c, .9), .7, 24)
	for k in [-1, 1]: eyes.append([b.pos + Vector2(k * R * .3, -10), Vector2(k * randf_range(160, 330), randf_range(-420, -230)), R * .17, 0.0, 0.0, randf() * TAU])

func tick(dt: float) -> void:
	var k := []
	for a in parts:
		a[4] -= dt
		if a[4] <= 0: continue
		a[1] = a[1] * exp(-a[8] * dt) + Vector2(0, a[7] * dt); a[0] += a[1] * dt; a[9] += a[10] * dt; k.append(a)
	parts = k; k = []
	for a in rings: a[4] -= dt; if a[4] > 0: k.append(a)
	rings = k; k = []
	for a in texts: a[4] -= dt; a[0].y -= 60 * dt * (-1 if a[7] else 1); if a[4] > 0: k.append(a)
	texts = k
	for e in eyes: # 眼珠：弹两下再滚走
		e[4] += 1500 * dt; e[3] -= e[4] * dt; 
		if e[3] < 0: e[3] = 0; e[4] = -absf(e[4]) * .55 if absf(e[4]) > 120 else 0.0
		e[1] *= exp(-1.1 * dt); e[0] += e[1] * dt; e[5] += e[1].x * dt * .03
		if e[0].x < 30 or e[0].x > size.x - 30: e[1].x *= -1
		if e[0].y < 30 or e[0].y > size.y - 30: e[1].y *= -1
		e[0] = e[0].clamp(Vector2(30, 30), size - Vector2(30, 30))
	if texts.size() or had or warm > 0: had = texts.size() > 0; queue_redraw()

var had := false
func draw_bits(n: Node2D) -> void:
	for a in rings: var t: float = 1.0 - a[4] / a[5]; var e := 1 - pow(1 - t, 3); Ink.ring(n, a[0], lerpf(a[1], a[2], e), a[6] * (1 - t) + 1, Color(a[3], a[3].a * (1 - t)))
	for a in parts:
		var t: float = a[4] / a[5]; var r: float = a[2] * minf(1, t * 2.2); var q: Vector2 = a[0]
		if a[6] == 0: Ink.put(n, Rect2(q.x - r, q.y - r, r * 2, r * 2), Ink.BEAD, a[3])
		elif a[6] == 1: # 皮的碎片，翻着跟头
			var fl := cos(a[9] * 1.7); fl = signf(fl + .001) * maxf(absf(fl), .22); n.draw_set_transform(q, a[9], Vector2(1, fl)); Ink.put(n, Rect2(-r, -r * .5, r * 2, r), Ink.TRI, a[3].darkened(.12 + .18 * absf(fl))); n.draw_set_transform(Vector2.ZERO)
		else: Ink.dot(n, q, r * (2 - t), Color(a[3], a[3].a * t * .6))
	for e in eyes:
		var q: Vector2 = e[0] - Vector2(0, e[3]); Ink.dot(n, e[0] + Vector2(3, 6), e[2] * .9, Color(0, 0, 0, .28)); Ink.dot(n, q, e[2] + 2.5, Color("2b1412")); Ink.dot(n, q, e[2], Color.WHITE); Ink.dot(n, q + Vector2.from_angle(e[5]) * e[2] * .45, e[2] * .42, Color("2b1412"))

# 字只用两种字号，大小靠缩放。每换一个字号，引擎都要重新描一遍字形，一放大缩小就卡
static func size_for(sz: float) -> int: return 48 if sz <= 60 else 120

func _draw() -> void:
	for a in texts:
		var t: float = a[4] / a[5]; var z := size_for(a[3]); var s: float = a[3] * (1.0 + .5 * maxf(0, t - .8) * 5) / z; var w: float = a[6] / a[3] * z; var al := minf(1, t * 3)
		draw_set_transform(a[0], PI if a[7] else 0.0, Vector2(s, s)); var q := Vector2(-w * .5, 0); draw_string_outline(font, q, a[1], HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * .28), Color(.2, .05, .04, al)); draw_string(font, q, a[1], HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(a[2], al))
	draw_set_transform(Vector2.ZERO)
	if warm > 0: # 亮相时先把会用到的字描好，免得炸开那一下才描
		warm -= 1
		for z in [48, 120]:
			draw_string_outline(font, Vector2(0, -999), WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * .28), Color.WHITE); draw_string(font, Vector2(0, -999), WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color.WHITE)
		for k in Hud.TIPS: draw_string(font, Vector2(0, -999), Hud.TIPS[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color.WHITE)

const WORDS := "+0123456789没肉了还给你接住！糖壳挡了加火越打越撑发飙了憋住快吐撑不住了憋回去了撑爆开打不等了全光再别按太早又揉好啊呜吃久一点来人松手滋第波跑得飞快还没完进连铛被裂菜上齐赢输客走最后"
var warm := 0

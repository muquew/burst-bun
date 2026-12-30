class_name Fx
extends Node2D

# 粒子、飞溅、飘字。图形都画在舞台给的 canvas 上（一次画完），自己只写字。

# 爆法：攒成就换来的，见 Feats.BOOMS
enum { PLAIN, PETAL, COIN, CORN, SUMI, SPARK, ALL }

const PINK := [Color("ffb3c7"), Color("ff7a9c"), Color("fff0f4"), Color("e8425f")]
const LAMP := [
	Color("ffd84d"),
	Color("ff6a3d"),
	Color("8fe3ff"),
	Color("9be37a"),
	Color("ff7ad0"),
	Color("b79bff"),
]
const BLOOM := [1.5, 2.1, 1.4]  # 三种样子各开多久

var parts: Array = []
var cap := 260  # 画质选流畅时少放点
var rings: Array = []
var pops: Array = []  # 漫画里“砰”的尖角：[在哪, 放大几倍, 哪张图, 转多少, 还剩多久, 一共多久]
var texts: Array = []
var eyes: Array = []  # 爆掉以后滚出来的两只眼珠
var canvas: Node2D
var fresh := false  # 有新溅上去的，等舞台补画
var shown := 0
var drawn := 0
var splats: Array = []
var font: Font
var size := Vector2(1600, 900)
var later: Array = []  # 还没轮到放的烟花：[还等多久, 在哪, 颜色]
var shells: Array = []  # 正开着的烟花：[在哪, 颜色, 开了多久, 样子, 多大]
var night := 0.0  # 放烟花时天黑一会儿，1 到 0
var seals: Array = []  # 墨宝盖的红印
var shot := 0
var had := false
var idle: Array[Word] = []  # 飘完的字，下一句接着用
var warm := 0
var names := ""


func p(
	pos: Vector2, vel: Vector2, r: float, c: Color, life: float, kind := 0, grav := 0.0, drag := 2.0
) -> void:
	if parts.size() < cap:
		parts.append(
			[pos, vel, r, c, life, life, kind, grav, drag, randf() * TAU, randf_range(-9, 9)]
		)


func burst_dots(
	pos: Vector2, dir: Vector2, n: int, sp: float, c: Color, spread := 0.6, r := 7.0, life := 0.5
) -> void:
	for i in n:
		p(
			pos,
			dir.rotated(randfn(0, spread)) * sp * randf_range(0.3, 1.1),
			r * randf_range(0.5, 1.3),
			c.lightened(randf() * 0.15),
			life * randf_range(0.6, 1.3)
		)


func pow_at(pos: Vector2, r: float, big: bool) -> void:
	var t := 0.34 if big else 0.2
	stamp(pos, r, "things_pow" if big else "things_whack", 150.0 if big else 72.0, t)


# 盖一张炸开的图，own 是图上原来的半径
func stamp(pos: Vector2, r: float, pic: String, own: float, t: float) -> void:
	pops.append([pos, r / own, pic, randf() * TAU, t, t])


func draw_pops(n: Node2D) -> void:
	for a in pops:
		var u: float = 1 - a[4] / a[5]
		# 猛地撑开，停一下，再缩没
		var k := 0.5 + 0.62 * sst(u / 0.22) - 0.12 * sst((u - 0.22) / 0.2)
		k *= 1 - sst((u - 0.7) / 0.3)
		Bits.spin(n, a[2], a[0], a[3] + u * 0.12, a[1] * k)


static func sst(x: float) -> float:
	return smoothstep(0, 1, x)


func ring(pos: Vector2, r0: float, r1: float, c: Color, life := 0.4, w := 10.0) -> void:
	rings.append([pos, r0, r1, c, life, life, w])


func say(pos: Vector2, s: String, c: Color, sz := 40, life := 0.9, flip := false) -> void:
	if not s.begins_with("+") and not flip:  # 几句话挤在一处时往上摞，别互相压着
		for i in range(texts.size() - 1, -1, -1):
			var q: Array = texts[i]
			if (
				not q[1].begins_with("+")
				and absf(q[0].x - pos.x) < 190
				and absf(q[0].y - pos.y) < 52
			):
				pos.y = q[0].y - 54 if q[0].y > 170 else q[0].y + 54
	var ww := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * sz / 48.0
	var room := size.x - 30
	# 窄屏上太长的话缩一缩，别切掉两头
	if ww > room:
		sz = int(sz * room / ww)
		ww = room
	var w := minf(ww * (0.5 if sz < 100 else 0.66) + 20, size.x * 0.5)
	texts.append(
		[
			Vector2(clampf(pos.x, w, size.x - w), clampf(pos.y, sz + 50.0 * life, size.y - 20)),
			s,
			c,
			sz,
			life,
			life,
			ww,
			flip,
			_word(s, c, size_for(sz), ww / sz)
		]
	)


func _word(s: String, c: Color, z: int, w: float) -> Word:
	var n: Word = idle.pop_back() if idle.size() else null
	if n == null:
		n = Word.new()
		n.font = font
		add_child(n)
	else:
		move_child(n, -1)  # 后说的压在上面
	n.visible = false  # 等 tick 摆好位置再露面
	n.s = s
	n.c = Color(c, 1)
	n.z = z
	n.w = w * z
	n.queue_redraw()
	return n


func _hush(n: Word) -> void:
	n.visible = false
	idle.append(n)


# 这句已经不作数了，收掉，别和新的一句叠成一团
func unsay(s: String) -> void:
	for i in range(texts.size() - 1, -1, -1):
		if texts[i][1] == s:
			_hush(texts[i][8])
			texts.remove_at(i)


# 正飘着的字都收掉，给要紧的那句让地方
func mum() -> void:
	for a in texts:
		_hush(a[8])
	texts.clear()


func splat(pos: Vector2, r: float, c: Color) -> void:
	splats.append([pos, r, c, randi() % 250])
	if splats.size() > 220:
		splats = splats.slice(60)
		shown = maxi(0, shown - 60)
	fresh = true


func clear_all() -> void:
	later.clear()
	shells.clear()
	seals.clear()
	night = 0.0
	parts.clear()
	rings.clear()
	pops.clear()
	mum()
	eyes.clear()
	splats.clear()
	shown = 0
	fresh = true


# 从第 drawn 个起补画
func draw_splats(n: Node2D, k: float) -> void:
	for i in range(drawn, splats.size()):
		var s: Array = splats[i]
		var r: float = s[1] * 1.47 * k
		Ink.put(
			n,
			Rect2(s[0] * k - Vector2(r, r), Vector2(r, r) * 2),
			Ink.GOO,
			s[2],
			s[3],
			1 if s[1] > 14 else 0
		)


# 溅出来的是什么色
func gut(b: Sim.Blob, style := 0) -> Color:
	return Color("1d1a22") if style == SUMI else Color("ffe9a8") if style == CORN else b.ch.fillc


func _boom(q: Vector2, rad: float, style: int) -> void:
	var most := cap
	cap += 120
	if style in [PETAL, ALL]:
		for i in 84 if style == PETAL else 24:
			p(
				q + Vector2.from_angle(randf() * TAU) * rad * 0.5,
				Vector2.from_angle(randf_range(-PI, 0)) * randf_range(200, 1450),
				randf_range(18, 34),
				PINK[i % 4],
				randf_range(1.5, 2.9),
				3,
				260.0,
				1.5
			)
	if style in [COIN, ALL]:
		for i in 48 if style == COIN else 16:
			p(
				q,
				Vector2.from_angle(randf_range(-PI * 0.95, -PI * 0.05)) * randf_range(500, 1700),
				randf_range(20, 32),
				Color("ffc62e"),
				randf_range(1.2, 2.1),
				4,
				1700.0,
				0.7
			)
	if style == CORN:
		for i in 60:
			p(
				q,
				Vector2.from_angle(randf() * TAU) * randf_range(350, 1700),
				randf_range(22, 40),
				Color("fffbe8") if i % 3 else Color("ffe08a"),
				randf_range(1.1, 2.0),
				5,
				900.0,
				1.5
			)
	if style in [SPARK, ALL]:
		night = 1.0
	if style in [SPARK, ALL]:
		for i in 9 if style == SPARK else 6:
			var at := q
			if i > 0:
				at += Vector2.from_angle(i * 2.4) * randf_range(200, 560)
			at = at.clamp(Vector2(90, 90), size - Vector2(90, 90))
			later.append([0.05 + i * 0.17, at, LAMP[i % 6]])
	if style == SUMI:
		seals.append(
			[
				(q + Vector2(rad * 1.5, rad * 1.2)).clamp(Vector2(90, 90), size - Vector2(90, 90)),
				3.0
			]
		)
	cap = most


func _shell(q: Vector2, c: Color) -> void:
	shells.append([q, c, 0.0, shot % 3, randf_range(240, 330) * (1.25 if shot % 3 == 1 else 1.0)])
	shot += 1
	ring(q, 4, 120, Color(1, 1, 1, 0.9), 0.25, 40)


# 一朵烟花：菊花、垂柳、套圈。不走粒子，按时刻直接算每条火星在哪
func _bloom(n: Node2D, s: Array) -> void:
	var q: Vector2 = s[0]
	var age: float = s[2]
	var kind: int = s[3]
	var rad: float = s[4]
	var c: Color = s[1] if kind != 1 else Color("ffcf5a")
	var t: float = age / BLOOM[kind]
	var fade := smoothstep(1.0, 0.55, t)
	var few := cap < 120
	Ink.put(
		n,
		Rect2(q - Vector2(rad, rad) * 1.25, Vector2(rad, rad) * 2.5),
		Ink.SOFT,
		Color(c, 0.46 * pow(1 - t, 2))
	)
	var drop := 330.0 if kind == 1 else 90.0
	var back := maxf(0, age - (0.42 if kind == 1 else 0.17))
	var g1 := 1 - exp(-5.0 * age)
	var g0 := 1 - exp(-5.0 * back)
	var f1 := drop * age * age
	var f0 := drop * back * back
	for lay in 2:
		var m: int = [[22, 12], [18, 9], [20, 12]][kind][lay]
		var k: float = [[1.0, 0.55], [1.0, 0.6], [1.0, 0.5]][kind][lay]
		var hue: Color = (
			c if lay == 0 else LAMP[(LAMP.find(s[1]) + 2) % 6] if kind == 2 else c.lightened(0.6)
		)
		if few:
			m = m * 2 / 3
		for i in m:
			var d := (
				Vector2.from_angle(TAU * (i + 0.5 * lay) / m + q.x)
				* rad
				* k
				* (1.0 if kind == 2 else 0.9 + 0.2 * fposmod(i * 0.618, 1.0))
			)
			var a := q + d * g0 + Vector2(0, f0)
			var b := q + d * g1 + Vector2(0, f1)
			var v := b - a
			var al := fade * (1.0 if t < 0.5 else 0.55 + 0.45 * sin(age * 46 + i * 2.4))
			n.draw_set_transform(b, v.angle())
			var w := (18.0 if lay == 0 else 12.0) * (1 - t * 0.5)
			Ink.put(
				n,
				Rect2(-v.length() - 8, -w * 0.5, v.length() + 8, w),
				Ink.TAIL,
				Color(hue.lerp(Color.WHITE, maxf(0, 0.8 - age * 4)), al)
			)
			if lay == 0:
				Ink.dot(n, Vector2.ZERO, w * (0.52 if kind != 1 else 0.4), Color(1, 1, 0.94, al))
	n.draw_set_transform(Vector2.ZERO)


func pop(b: Sim.Blob, style := 0) -> void:
	var c := gut(b, style)
	var rad := b.r()
	if style > 0:
		_boom(b.pos, rad, style)
	for i in 34:
		var a := randf() * TAU
		var d := rad * (0.2 + pow(randf(), 1.6) * 4.6)
		splat(
			(b.pos + Vector2.from_angle(a) * d).clamp(Vector2.ONE * 8, size - Vector2.ONE * 8),
			randf_range(9, 46) * (1.25 - d / rad * 0.15) * (1.35 if style == SUMI else 1.0),
			c.lightened(randf_range(-0.05, 0.1)) if style != ALL else LAMP[i % 6]
		)
	splat(b.pos, rad * 0.95, c)
	for i in mini(90, cap / 2):
		p(
			b.pos + Vector2.from_angle(randf() * TAU) * rad * randf() * 0.7,
			Vector2.from_angle(randf() * TAU) * randf_range(250, 1500),
			randf_range(5, 21),
			c.lightened(randf() * 0.2),
			randf_range(0.5, 1.25),
			0,
			900.0,
			1.6
		)
	for i in 26:
		p(
			b.pos + Vector2.from_angle(TAU * i / 26) * rad * 0.8,
			Vector2.from_angle(TAU * i / 26 + randf() * 0.2) * randf_range(420, 1050),
			randf_range(15, 34),
			b.ch.skin,
			randf_range(0.9, 1.7),
			1,
			500.0,
			1.7
		)
	ring(b.pos, rad * 0.5, rad * 6, Color(1, 1, 1, 0.9), 0.5, 34)
	ring(b.pos, rad * 0.3, rad * 4, Color(c, 0.9), 0.7, 24)
	for k in [-1, 1]:
		eyes.append(
			[
				b.pos + Vector2(k * rad * 0.3, -10),
				Vector2(k * randf_range(160, 330), randf_range(-420, -230)),
				rad * 0.17,
				0.0,
				0.0,
				randf() * TAU
			]
		)


func tick(dt: float, real := 0.0) -> void:
	var k := []
	for a in parts:
		a[4] -= dt
		if a[4] <= 0:
			continue
		a[1] = a[1] * exp(-a[8] * dt) + Vector2(0, a[7] * dt)
		a[0] += a[1] * dt
		a[9] += a[10] * dt
		k.append(a)
	parts = k
	k = []
	if later.size():  # 烟花一朵接一朵
		for a in later:
			a[0] -= maxf(real, dt)
			if a[0] <= 0:
				_shell(a[1], a[2])
				Snd.play("pop", randf_range(0.6, 0.9), -4)
		later = later.filter(func(a): return a[0] > 0)
	if shells.size():
		for s in shells:
			s[2] += maxf(dt, real * 0.7)
		shells = shells.filter(func(s): return s[2] < BLOOM[s[3]])
	if night > 0:
		night = maxf(0, night - maxf(real, dt) / 3.0)
	if seals.size():
		for a in seals:
			a[1] -= dt
	if seals.size() and seals[0][1] <= 0:
		seals.clear()
	for a in rings:
		a[4] -= dt
		if a[4] > 0:
			k.append(a)
	rings = k
	k = []
	for a in pops:
		a[4] -= dt
		if a[4] > 0:
			k.append(a)
	pops = k
	k = []
	for a in texts:
		a[4] -= dt
		a[0].y -= 60 * dt * (-1 if a[7] else 1)
		if a[4] <= 0:
			_hush(a[8])
			continue
		k.append(a)
		var t: float = a[4] / a[5]
		var n: Word = a[8]
		n.position = a[0]
		n.rotation = PI if a[7] else 0.0
		n.scale = Vector2.ONE * a[3] * (1.0 + 0.5 * maxf(0, t - 0.8) * 5) / n.z
		n.modulate.a = minf(1, t * 3)
		n.visible = true
	texts = k
	for e in eyes:  # 眼珠：弹两下再滚走
		e[4] += 1500 * dt
		e[3] -= e[4] * dt
		if e[3] < 0:
			e[3] = 0
			e[4] = -absf(e[4]) * 0.55 if absf(e[4]) > 120 else 0.0
		e[1] *= exp(-1.1 * dt)
		e[0] += e[1] * dt
		e[5] += e[1].x * dt * 0.03
		if e[0].x < 30 or e[0].x > size.x - 30:
			e[1].x *= -1
		if e[0].y < 30 or e[0].y > size.y - 30:
			e[1].y *= -1
		e[0] = e[0].clamp(Vector2(30, 30), size - Vector2(30, 30))
	if seals.size() or had or warm > 0:
		had = seals.size() > 0
		queue_redraw()


func draw_bits(n: Node2D) -> void:
	if night > 0:
		Ink.put(
			n,
			Rect2(-1200, -1200, size.x + 2400, size.y + 2400),
			Ink.BOX,
			Color(
				0.04, 0.015, 0.12, 0.84 * smoothstep(0, 0.25, night) * smoothstep(1.0, 0.93, night)
			)
		)
	for s in shells:
		_bloom(n, s)
	for a in rings:
		var t: float = 1.0 - a[4] / a[5]
		var e := 1 - pow(1 - t, 3)
		Ink.ring(n, a[0], lerpf(a[1], a[2], e), a[6] * (1 - t) + 1, Color(a[3], a[3].a * (1 - t)))
	for a in parts:
		var t: float = a[4] / a[5]
		var r: float = a[2] * minf(1, t * 2.2)
		var q: Vector2 = a[0]
		if a[6] == 0:
			Ink.put(n, Rect2(q.x - r, q.y - r, r * 2, r * 2), Ink.BEAD, a[3])
		elif a[6] == 1:  # 皮的碎片，翻着跟头
			var fl := cos(a[9] * 1.7)
			fl = signf(fl + 0.001) * maxf(absf(fl), 0.22)
			n.draw_set_transform(q, a[9], Vector2(1, fl))
			Ink.put(
				n, Rect2(-r, -r * 0.5, r * 2, r), Ink.TRI, a[3].darkened(0.12 + 0.18 * absf(fl))
			)
			n.draw_set_transform(Vector2.ZERO)
		elif a[6] == 2:
			Ink.dot(n, q, r * (2 - t), Color(a[3], a[3].a * t * 0.6))
		elif a[6] == 3:
			var fl := maxf(0.25, absf(cos(a[9] * 0.9)))
			n.draw_set_transform(
				q + Vector2(sin(a[9] * 0.7) * 26, 0), a[9] * 0.5, Vector2(1, 0.62 * fl)
			)
			Ink.dot(n, Vector2.ZERO, r + 3, Color(0.32, 0.07, 0.12, 0.5))
			Ink.dot(n, Vector2.ZERO, r, a[3].darkened(0.12 * (1 - fl)))
			n.draw_set_transform(Vector2.ZERO)
		elif a[6] == 4:
			var fl := maxf(0.14, absf(cos(a[9] * 1.3)))
			n.draw_set_transform(q, 0, Vector2(fl, 1))
			Ink.dot(n, Vector2.ZERO, r + 4, Color("3a1712"))
			Ink.dot(n, Vector2.ZERO, r, a[3].lightened(0.35 * float(fl > 0.8)))
			Ink.ring(n, Vector2.ZERO, r * 0.76, r * 0.1, Color("c8801a"))
			Ink.put(n, Rect2(-r * 0.3, -r * 0.3, r * 0.6, r * 0.6), Ink.BOX, Color("3a1712"))
			n.draw_set_transform(Vector2.ZERO)
		elif a[6] == 5:
			Ink.dot(n, q, r * 1.12, Color(0.35, 0.18, 0.06, 0.35))
			for j in 3:
				var o := q + Vector2.from_angle(a[9] + j * 2.1) * r * 0.46
				Ink.put(
					n,
					Rect2(o.x - r * 0.62, o.y - r * 0.62, r * 1.24, r * 1.24),
					Ink.BEAD,
					a[3].darkened(0.05 * j)
				)
	for e in eyes:
		var q: Vector2 = e[0] - Vector2(0, e[3])
		Ink.dot(n, e[0] + Vector2(3, 6), e[2] * 0.9, Color(0, 0, 0, 0.28))
		Ink.dot(n, q, e[2] + 2.5, Color("2b1412"))
		Ink.dot(n, q, e[2], Color.WHITE)
		Ink.dot(n, q + Vector2.from_angle(e[5]) * e[2] * 0.45, e[2] * 0.42, Color("2b1412"))


# 字只用两种字号，大小靠缩放。每换一个字号，引擎都要重新描一遍字形，一放大缩小就卡
static func size_for(sz: float) -> int:
	return 48 if sz <= 60 else 120


func _draw() -> void:
	for a in seals:  # 红印章
		var t := clampf((3.0 - a[1]) * 7, 0, 1)
		var h := 58.0 * lerpf(1.9, 1.0, t)
		draw_set_transform(a[0], -0.12)
		draw_rect(Rect2(-h, -h, h * 2, h * 2), Color(0.80, 0.13, 0.10, t))
		draw_rect(
			Rect2(-h * 0.86, -h * 0.86, h * 1.72, h * 1.72), Color(1, 0.93, 0.86, t), false, 5
		)
		draw_set_transform(a[0], -0.12, Vector2.ONE * h / 58.0 * 0.78)
		draw_string(
			font, Vector2(-60, 44), "爆", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(1, 0.93, 0.86, t)
		)
		draw_set_transform(Vector2.ZERO)
	if warm > 0:  # 亮相时先把会用到的字描好，免得炸开那一下才描
		warm -= 1
		var words := Lang.glyphs("say.") + "+0123456789"
		for q in [[48, words + Lang.glyphs("learn.")], [120, words]]:  # 教学的字只有小的
			draw_string_outline(
				font,
				Vector2(0, -9999),
				q[1],
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				q[0],
				int(q[0] * 0.28),
				Color.WHITE
			)
			draw_string(
				font, Vector2(0, -9999), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, q[0], Color.WHITE
			)
		# 绝活的招名，字号跟 cutin.gd 一致
		draw_string_outline(
			font, Vector2(0, -1999), names, HORIZONTAL_ALIGNMENT_LEFT, -1, 170, 34, Color.WHITE
		)
		draw_string(font, Vector2(0, -1999), names, HORIZONTAL_ALIGNMENT_LEFT, -1, 170, Color.WHITE)
		draw_string(
			font,
			Vector2(0, -9999),
			Lang.glyphs("tip."),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			46,
			Color.WHITE
		)


# 飘出来的一句话。字只写一次，往上飘、放大、变淡都靠挪动节点，不用每帧重写
class Word:
	extends Node2D
	var font: Font
	var s := ""
	var c := Color.WHITE
	var z := 48
	var w := 0.0

	func _draw() -> void:
		var q := Vector2(-w * 0.5, 0)
		var ink := Color(0.2, 0.05, 0.04)
		draw_string_outline(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * 0.28), ink)
		draw_string(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)

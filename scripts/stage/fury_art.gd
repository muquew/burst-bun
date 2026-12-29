class_name FuryArt
# 掌柜发飙的画面，规则在 rules/fury.gd。图在 tools/art/fury.py。
# 分四层画，都由舞台来叫：mark 地上的预告，rug 贴着桌面的，trap 人脚边的，tall 比人高的

const RED := Color(1, 0.3, 0.15)


# 预告，画在 Ink 的节点上
static func mark(n: Node2D, s: Sim, time: float) -> void:
	for q in s.props:
		if q.k == "leg" and q.up < 0 and q.wait <= 0:  # 圈越收越紧，收拢就钻出来
			var u: float = clampf(q.t / Fury.LEG_WAIT, 0, 1)
			var r := Fury.LEG_HIT + 14
			Ink.dot(n, q.pos, r, Color(RED, 0.2))
			Ink.dot(n, q.pos, r * (1 - u), Color(RED, 0.4))
			Ink.ring(n, q.pos, r, 8, RED)
		elif q.k == "noodle" and q.wait > 0 and q.wait < 1.1:  # 要从哪边来、口子在哪
			_gap(n, s, q, time)
	for z in s.zones:
		if z.has("goo") and z.fly > 0:
			var u: float = z.fly / z.fly0
			Ink.dot(n, z.pos, z.r * (1 - u), Color(0.45, 0.7, 0.2, 0.3))
			Ink.ring(n, z.pos, z.r, 7, Color(0.5, 0.75, 0.25, 0.9))
	if s.dash.is_empty():
		return
	if s.fury == "tilt":
		_slope(n, s, time)
	elif s.dash.p == 0:
		_lane(n, s, time)


# 看家炮。瞄你的时候身上一圈圈金光往里收，收拢就打出来
static func gild(n: Node2D, s: Sim, time: float) -> void:
	var b := s.blobs[1]
	var u: float = 1 - s.gold.aim / Fury.GOLD_AIM
	var r := b.r()
	Ink.dot(n, b.pos, r + 34 + 10 * sin(time * 30), Color(1, 0.8, 0.2, 0.25 + 0.3 * u))
	for k in 3:
		var t := fposmod(u * 2.4 + k / 3.0, 1.0)
		Ink.ring(n, b.pos, r + 16 + 190 * (1 - t), 11, Color(1, 0.84, 0.25, t))
	var to := s.blobs[0].pos
	var way := (to - b.pos).normalized()
	var l := b.pos.distance_to(to) - r - s.blobs[0].r() - 40
	var x := fposmod(time * 420, 56.0)
	while x < l:
		Ink.dot(n, b.pos + way * (r + 20 + x), 9, Color(1, 0.82, 0.25, 0.35 + 0.6 * u))
		x += 56


# 被自己的金炮打懵，头上转星星
static func daze(n: Node2D, s: Sim, at: Vector2, rd: float, time: float) -> void:
	var a := clampf(s.gold.daze * 4, 0, 1) as float
	for k in 4:
		var w := time * 5.5 + k * TAU / 4
		var p := at + Vector2(cos(w) * rd * 1.05, sin(w) * rd * 0.34 - rd * 0.95)
		Bits.spin(n, "things_star1", p, time * 3 + k, 0.36, Color(1, 1, 1, a))


# 冲撞的道儿：方向定死了才变实
static func _lane(n: Node2D, s: Sim, time: float) -> void:
	var b := s.blobs[1]
	var fixed: bool = s.dash.t < Fury.DASH_LOCK
	var l := 1500.0
	for k in 40:  # 到墙为止
		var p: Vector2 = b.pos + s.dash.dir * (k + 1) * 40
		if p.x < 0 or p.y < 0 or p.x > s.size.x or p.y > s.size.y:
			l = (k + 1) * 40.0
			break
	var w := b.r() * 2 + 16
	var a := 0.42 if fixed and fmod(time, 0.14) < 0.09 else 0.24
	n.draw_set_transform(b.pos, s.dash.dir.angle())
	Ink.put(n, Rect2(0, -w * 0.5, l, w), Ink.BOX, Color(RED, a))
	for k in [-0.5, 0.5]:
		Ink.put(n, Rect2(0, k * w - 3.5, l, 7), Ink.BOX, Color(RED, 0.9 if fixed else 0.5))
	var x := fposmod(time * (900.0 if fixed else 380.0), 130.0)
	while x < l - 30:
		if x > b.r():
			Ink.put(n, Rect2(x + 30, -34, -60, 68), Ink.TRI, Color(1, 0.85, 0.6, 0.8))
		x += 130
	n.draw_set_transform(Vector2.ZERO)


# 桌子往哪边歪：箭头一排排往那边淌
static func _slope(n: Node2D, s: Sim, time: float) -> void:
	var a := clampf(s.dash.t * 2.5, 0, 1) * clampf((Fury.TILT - s.dash.t) * 2.5, 0, 1)
	var d: Vector2 = s.dash.dir
	var o := d.orthogonal()
	var c := s.size * 0.5
	var big := s.size.length() * 0.5
	for i in range(-3, 4):
		for j in range(-4, 5):
			var p := (
				c
				+ o * (i * 250.0 + (125.0 if j % 2 else 0.0))
				+ d * (j * 230.0 + fposmod(time * 420, 460.0) - 230)
			)
			if p.x < 50 or p.y < 50 or p.x > s.size.x - 50 or p.y > s.size.y - 50:
				continue
			var k := 1 - absf((p - c).dot(d)) / big
			_arrow(n, p, d.angle(), Vector2(1.5, 0.66), Color(1, 0.85, 0.45, a * (0.25 + 0.6 * k)))
	n.draw_set_transform(Vector2.ZERO)


# 面条要来了：边上先探个头，绿箭头指着口子
static func _gap(n: Node2D, s: Sim, q: Dictionary, time: float) -> void:
	var side := 0.0 if q.dir > 0 else 1600.0
	for k in 3:
		var u := fposmod(time * 1.6 + k / 3.0, 1.0)
		var p := s.gate(side + q.dir * (30 + u * 230), q.y)
		_arrow(n, p, _way(s, q), Vector2(1.3, 1), Color(0.61, 0.95, 0.42, 1 - u * 0.8))


static func _way(s: Sim, q: Dictionary) -> float:
	return (s.gate(q.dir, 0) - s.gate(0, 0)).angle()


# 三角本来朝左
static func _arrow(n: Node2D, p: Vector2, a: float, k: Vector2, c: Color) -> void:
	n.draw_set_transform(p, a + PI, k)
	Ink.put(n, Rect2(-34, -40, 68, 80), Ink.TRI, Color(0.23, 0.09, 0.07, c.a))
	Ink.put(n, Rect2(-24, -28, 47, 56), Ink.TRI, c)


static func rug(n: Node2D, s: Sim, time: float) -> void:
	for z in s.zones:
		if z.has("goo") and z.fly <= 0:
			var a := clampf(z.t * 2, 0, 1)
			var k: float = z.r / 125.0 * (1 + 0.015 * sin(time * 3 + z.goo))
			Bits.put(n, "fury_goo%d" % (z.goo % 2), z.pos, k, Color(1, 1, 1, a))
	for q in s.props:
		if q.k == "leg" and q.up > 0:
			Bits.put(n, "fury_hole", q.pos, minf(1, (Fury.LEG_UP - q.t) * 12) * 0.95)


static func trap(n: Node2D, s: Sim) -> void:
	for q in s.props:
		if q.k == "spike" and q.fly <= 0:
			if q.t < 2 and fmod(q.t, 0.24) < 0.1:  # 快没了就闪
				continue
			Bits.spin(n, "fury_spike", q.pos, q.turn, 1.0 + 0.25 * maxf(0, q.cd - 0.8))


static func tall(n: Node2D, s: Sim, time: float) -> void:
	for q in s.props:
		match q.k:
			"leg":
				if q.up > 0:
					var up: float = clampf((Fury.LEG_UP - q.t) * 7, 0, 1)
					up *= clampf(q.t * 5, 0, 1)
					var sq := up * (1 + 0.18 * exp(-(Fury.LEG_UP - q.t) * 5))
					var hit: float = q.post.hit * sin(q.post.hit * 14) * 0.2 if q.post else 0.0
					n.draw_set_transform(
						q.pos + Vector2(0, 4),
						sin(time * 2.6 + q.pos.x) * 0.09 + hit,
						Vector2(0.86 + 0.14 * up, sq) * 0.88
					)
					Bits.put(n, "fury_leg%d" % (int(q.pos.x) % 2), Vector2.ZERO)
			"spike":
				if q.fly > 0:
					var u: float = 1 - q.fly / 0.6
					var p: Vector2 = q.from.lerp(q.pos, u) - Vector2(0, sin(u * PI) * 190)
					Bits.spin(n, "fury_spike", p, q.turn + time * 11)
			"noodle":
				if q.wait <= 0 or q.wait < 1.1 and fmod(time, 0.24) < 0.15:
					_noodle(n, s, q, time)
	n.draw_set_transform(Vector2.ZERO)
	for z in s.zones:
		if z.has("goo") and z.fly > 0:
			var u: float = 1 - z.fly / z.fly0
			var p: Vector2 = s.blobs[1].pos.lerp(z.pos, u) - Vector2(0, sin(u * PI) * 240)
			Bits.spin(n, "fury_blob", p, time * 7, 1.1)


# 一道面条，中间留个口子
static func _noodle(n: Node2D, s: Sim, q: Dictionary, time: float) -> void:
	var way := s.gate(q.x, 0).direction_to(s.gate(q.x, 900)).angle()
	var from: float = q.y - Fury.HOLE
	var to: float = q.y + Fury.HOLE
	var c := Color(1, 1, 1, 0.55) if q.hit else Color.WHITE
	for r in [[-40.0, from], [to, 940.0]]:
		if r[1] - r[0] < 40:
			continue
		n.draw_set_transform(s.gate(q.x + sin(time * 9 + r[0]) * 5, r[0]), way)
		Bits.strip(n, "fury_noodle", Rect2(0, -39, r[1] - r[0], 78), c)
	n.draw_set_transform(Vector2.ZERO)


# 掌柜头上：气着的青筋，撞晕了的圈
# 影子的分身不冒青筋，真假就看这个
static func mood(n: Node2D, s: Sim, v: BlobView, time: float) -> void:
	var b := s.blobs[1]
	if b.dead or not s.raged:
		return
	var k := v.rd / 62
	if s.dash.get("p", -1) == 2:
		for i in 3:
			var a := time * 4 + TAU * i / 3
			var p := v.position + Vector2(cos(a) * 0.8, sin(a) * 0.26 - 1.12) * v.rd
			Bits.spin(n, "fury_swirl", p, time * 6 + i, 0.62 * k)
		return
	var beat := 0.62 + 0.1 * absf(sin(time * 7))
	Bits.put(n, "fury_vein", v.position + Vector2(0.66, -0.72) * v.rd - Vector2(0, v.hop), beat * k)

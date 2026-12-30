class_name ShotsArt
# 八种炮的画面。飞着的才换样子，落了地都是一块面团：花哨的打人，圆的能吃，一眼分得开。
# 图是 tools/art/shots.py 画的。规则在 scripts/rules/shots.gd。

const JUICE := [  # 打中时溅出来的颜色
	Color("fffaf0"),
	Color("2b2430"),
	Color("e8892c"),
	Color("7a2f1c"),
	Color("ffab1f"),
	Color("fff2cf"),
	Color("e4e36a"),
	Color("ff9fb0"),
]
const PITCH := [1.0, 1.12, 0.8, 1.16, 1.0, 1.05, 0.9, 1.0]  # 开炮那一声各是高是低
const TAILS := [0, 2, 3, 5, 6]  # 身后拖着东西的
const STUCK := [2.6, 3.9, 5.2, 1.5, 0.4]  # 粘上的几块各在哪边

static var past := {}  # 汤圆淌着芝麻，走过的路要记着：编号 -> 最近几个位置


# 是不是画成自己的样子
static func fancy(d: Sim.Dough) -> bool:
	return d.look >= 0 and not d.gold and (d.hot or d.z > 0)


static func size(d: Sim.Dough) -> float:
	return d.r() * 1.13 / (21.0 if d.look == 3 else 30.0)


# 换了花色的，炮跟着换。原来的颜色乘多少才是现在的
static func tint(b: Sim.Blob) -> Color:
	var a: Color = Data.chars[Shots.LOOK[b.ch.id]].skin
	var c: Color = b.ch.skin
	if a == c:
		return Color.WHITE
	return Color(
		clampf(c.r / a.r, 0.3, 1.5), clampf(c.g / a.g, 0.3, 1.5), clampf(c.b / a.b, 0.3, 1.5)
	)


# 每帧记一下汤圆的炮走到哪了
static func track(s: Sim) -> void:
	var now := {}
	for d in s.doughs:
		if d.look == 1 and d.hot and not d.gold:
			var l: PackedVector2Array = past.get(d.uid, PackedVector2Array())
			if l.is_empty() or l[-1].distance_squared_to(d.pos) > 100:
				l.append(d.pos)
			now[d.uid] = l if l.size() < 15 else l.slice(l.size() - 14)
	past = now


# 贴着桌面的：淌出来的芝麻、要砸在哪
static func under(n: Node2D, s: Sim, list: Array[Sim.Dough], team: Callable) -> void:
	for d in list:
		if d.fly > 0 and d.hot:
			var at := d.pos + d.vel * d.fly
			var u := d.fly / d.span
			var c: Color = team.call(d)
			Ink.dot(n, at, d.r() * 1.2, Color(c, 0.16 + 0.2 * (1 - u)))
			Ink.ring(n, at, d.r() * 1.25 + 46 * u, 6, Color(Color("3a1712"), 0.55))
			Ink.ring(n, at, d.r() * 1.25 + 46 * u, 3.5, c)
		elif past.has(d.uid):
			var l: PackedVector2Array = past[d.uid]
			var c: Color = s.blobs[d.own].ch.fillc
			var w := d.r() * 0.95
			for i in range(1, l.size()):
				var k := float(i) / l.size()
				Ink.line(n, l[i - 1], l[i], w * k, Color(c, 0.85))
				Ink.dot(n, l[i], w * k * 0.5, Color(c, 0.85))


# 飞着的。up 是抛在半空的那些
static func draw(n: Node2D, s: Sim, list: Array[Sim.Dough], time: float, up: bool) -> void:
	for d in list:
		if up or not d.look in TAILS or not d.hot or not fancy(d) or d.z > 0:
			continue
		var sp := d.vel.length()
		if sp < 260:
			continue
		var k := size(d)
		n.draw_set_transform(d.pos, d.vel.angle(), Vector2(1, 1 + 0.1 * sin(time * 26 + d.uid)))
		var c := Color(1, 1, 1, clampf((sp - 260) / 300, 0, 1))
		Bits.put(n, "shots_tail%d" % d.look, Vector2.ZERO, k, c)
	n.draw_set_transform(Vector2.ZERO)
	for d in list:
		if fancy(d) and (d.z > 0) == up:
			_one(n, s, d, time)
	n.draw_set_transform(Vector2.ZERO)


static func _one(n: Node2D, s: Sim, d: Sim.Dough, time: float) -> void:
	var k := size(d)
	var at := d.pos - Vector2(0, d.z)
	var way := 1.0 if d.vel.x >= 0 else -1.0
	var name := "shots_%d" % d.look
	var a := 0.0
	match d.look:
		0, 1:
			a = d.vel.angle()
		2:
			a = sin(time * 9 + d.uid) * 0.22
		3, 4, 5, 6:
			a = time * [9, 5, 8, 7][d.look - 3] * way + d.uid
		7:
			k *= 1.1 + d.z / 1100
			a = ((0.5 - d.fly / d.span) * 0.9 * way if d.fly > 0 else sin(time * 5 + d.uid) * 0.2)
		Shots.SEED:
			name = "shots_grain"
			a = time * 11 * way + d.uid
			k = d.r() / 13.0
	if d.look == 4:
		if d.magic:
			k *= 1.35 + 0.1 * sin(time * 20)
			name = "shots_4b"
		elif d.bounced > 0 and s.blobs[d.own].ch.shot == "bounce":
			name = "shots_4a" if d.bounced == 1 else "shots_4b"
	n.draw_set_transform(at, a)
	Bits.put(
		n, name, Vector2.ZERO, k, tint(s.blobs[d.own]) if d.look != Shots.SEED else Color.WHITE
	)
	for i in mini(d.load, STUCK.size()):
		Bits.put(n, "shots_lump", Vector2.from_angle(STUCK[i]) * 38 * k, k * (1.0 - 0.07 * i))


# 现在松手炮会走哪条路。c 是蓄了多少
static func aim(n: Node2D, s: Sim, b: Sim.Blob, time: float) -> void:
	var c := maxf(b.charge, 0)
	var l := 150 + c * 430
	var lob: bool = b.ch.shot == "lob" and not b.golden and s.rally.is_empty()
	var from := b.pos + b.aim * (b.r() + 18)
	var tall := 0.0
	if lob:
		var to := Shots.trace(s, b, 1, l)
		tall = 110 + 190 * Shots.time(b, to.distance_to(b.pos))
		var r := 26 + 7 * c + 3 * sin(time * 8)
		Ink.ring(n, to, r, 7, Color(Color("3a1712"), 0.35 + 0.3 * c))
		Ink.ring(n, to, r, 4, Color(1, 1, 1, 0.5 + c * 0.45))
	for k in 14:
		var t := (k + fposmod(time * 3, 1)) / 14.0
		var p := from + b.aim * l * t
		if s.rally.is_empty():
			p = Shots.trace(s, b, t, l) - Vector2(0, tall * 4 * t * (1 - t))
		var w := lerpf(8, 3, t) * (1 + c * 0.5) if not lob else 6.5 * (1 + c * 0.4)
		var fade := 1 - t if not lob else 0.75
		Ink.dot(n, p, w, Color(1, 1, 1, fade * (0.45 + c * 0.5)))


# ---- 打中、溅开、落地 ----
static func hit(st: Node, e: Dictionary, big: float) -> void:
	var fx: Fx = st.fx
	# 绝活一喷几十粒，个个都盖大图、都留一摊，画面又乱又卡：小的画小点，挤在一起就只溅点子
	if big > 0.25 or fx.pops.size() < 3:
		var r := lerpf(26, 64, smoothstep(0.08, 0.3, big)) + 46 * big
		fx.stamp(e.pos, r, "shots_hit%d" % e.look, 50.0, 0.22 + 0.14 * big)
	fx.burst_dots(e.pos, -e.dir, 5 + int(big * 9), 460, JUICE[e.look], 1.1, 6 + big * 5, 0.5)
	if big > 0.25 and e.look in [1, 2, 3]:  # 汤汤水水的，桌上留一摊
		fx.splat(e.pos + e.dir * 20, 12 + 22 * big, JUICE[e.look])


static func event(st: Node, e: Dictionary) -> void:
	var fx: Fx = st.fx
	match e.k:
		"smack":  # 打在小怪身上
			fx.stamp(e.pos, 34 + minf(e.m, 40), "shots_hit%d" % e.look, 50.0, 0.22)
		"soup":
			fx.stamp(e.pos, e.r * 0.62, "shots_hit2", 50.0, 0.32)
			fx.ring(e.pos, e.r * 0.4, e.r * 1.25, Color("ffd9a0"), 0.32, 16)
			fx.splat(e.pos, e.r * 0.34, JUICE[2])
			fx.burst_dots(e.pos, Vector2.UP, 12, 520, JUICE[2], 3, 8, 0.5)
			st._snd("soup", randf_range(0.92, 1.08))
			st.shake = maxf(st.shake, 6)
		"seeds":
			fx.ring(e.pos, 8, 60, Color("fff2cf"), 0.2, 7)
			st._snd("seeds", randf_range(0.9, 1.15), -3)
		"roll":
			fx.ring(e.pos, 30, 12, Color("fff3d8"), 0.16, 7)
			st._snd("roll", 0.9 + 0.12 * e.n, -2)
		"thud":  # 寿桃砸在桌上
			fx.stamp(e.pos, 46 + e.m * 1.2, "shots_hit7", 50.0, 0.28)
			fx.ring(e.pos, 20, 70 + e.m * 3, Color(1, 1, 1, 0.9), 0.3, 11)
			fx.burst_dots(e.pos, Vector2.UP, 8, 360, JUICE[7], 2.4, 7, 0.45)
			st._snd("thud", 1.15 - e.m * 0.008)
			st.shake = maxf(st.shake, 4 + e.m * 0.2)
		"ding":  # 青团弹了一下，更撑人了
			fx.ring(e.pos, 14, 70 + 24 * e.n, Color("ffd24a"), 0.28, 9 + 2 * e.n)
			fx.burst_dots(e.pos, Vector2.UP, 5 + e.n * 2, 380, Color("ffb01f"), 3, 6, 0.35)
			st._snd("ding", [0.9, 1.0, 1.2, 1.35][mini(e.n, 3)], -2)

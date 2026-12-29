class_name GamesArt
# 压秤、传炮仗、滚锅、馋猫这几样的画面和声音，规则在 rules/games.gd 和 rules/horde.gd

const TIP := 0.42  # 秤杆最多歪这么多
const BIG := 1.9  # 秤画多大


# 汤里咕嘟咕嘟冒泡。泡冒在哪由序号算出来，不用记
static func soup(n: Node2D, s: Sim, time: float) -> void:
	var c := s.size * 0.5
	for k in 16:
		var u := time * 0.55 + k * 0.377
		var t := fposmod(u, 1.0)
		var seed_v := floori(u) * 16 + k
		var p := Vector2(rand_from_seed(seed_v)[0] % 1000, rand_from_seed(seed_v + 7777)[0] % 1000)
		p = p / 1000.0 * (s.size - Vector2(90, 90)) + Vector2(45, 45)
		if p.distance_to(c) < s.lid + 34:
			continue
		var r := lerpf(6, 25, t)
		Ink.dot(n, p, r, Color(1, 0.62, 0.3, 0.5 * (1 - t * t)))
		Ink.ring(n, p, r, 4, Color(1, 0.83, 0.55, 0.9 * (1 - t * t)))
	if s.round_t > 2.2 and s.rest <= 0 and s.lid > Games.LID_MIN + 2:  # 正在缩，边上一圈提醒
		Ink.ring(n, c, s.lid + 5, 6, Color(1, 0.92, 0.6, 0.35 + 0.35 * sin(time * 8)))
	_hole(n, s, time)


# 锅盖当中的气孔。平时冒几缕白气，要喷了先亮一圈红的，越收越紧
static func _hole(n: Node2D, s: Sim, time: float) -> void:
	var c := s.size * 0.5
	var p := s.puff
	Ink.dot(n, c, 30, Color(0.25, 0.12, 0.07, 0.85))
	for k in 5:
		Ink.dot(n, c + Vector2.from_angle(k * TAU / 5 + 0.3) * 17, 6, Color(0.08, 0.03, 0.02))
	var near := 1 - clampf(p.t / Games.PUFF_WARN, 0, 1) as float
	for k in 4:
		var t := fposmod(time * (0.5 + 1.6 * near) + k * 0.25, 1.0)
		var at := c + Vector2(sin(time * 2 + k * 1.7) * 14 * t, -90 * t)
		var r := lerpf(14, 40, t) * (1 + near * 0.7)
		var a := (0.22 + 0.4 * near) * (1 - t)
		Ink.put(n, Rect2(at - Vector2(r, r), Vector2(r, r) * 2), Ink.SOFT, Color(1, 1, 1, a))
	if near > 0 and s.rest <= 0:
		Ink.dot(n, c, p.r, Color(1, 0.3, 0.15, 0.1 + 0.16 * near))
		Ink.ring(n, c, p.r, 8, Color(1, 0.35, 0.2, 0.95))
		Ink.ring(n, c, lerpf(p.r, 34, near), 6, Color(1, 0.75, 0.5, 0.9))


# 打来回：桌子当中横一根长筷子，谁也过不去
static func net(n: Node2D, s: Sim) -> void:
	var a := s.gate(800, 6)
	var b := s.gate(800, 894)
	var u := (b - a).normalized()
	for z in [[34, UI.INK], [20, Color("c4683a")]]:
		Ink.line(n, a, b, z[0], z[1])
	Ink.line(n, a + u * 40, b - u * 40, 5, Color(1, 0.86, 0.66, 0.5))
	for k in 5:  # 花纹都在两头
		for e in [a + u * (60 + k * 26), b - u * (60 + k * 26)]:
			Ink.line(n, e - u * 5, e + u * 5, 20, Color("ffc62e") if k % 2 == 0 else UI.INK)


# 含在嘴里的还能含多久
static func mouthful(n: Node2D, s: Sim, at: Vector2, r: float, time: float) -> void:
	var u := clampf(s.rally.hold / Rally.HOLD, 0, 1) as float
	var c := Color("ffd84d").lerp(Color("ff3a22"), smoothstep(0.6, 0.1, u))
	if u < 0.3 and fmod(time, 0.14) < 0.07:
		c = Color.WHITE
	Ink.arc(n, at, r + 26, -PI / 2, -PI / 2 + TAU, 12, Color(UI.INK, 0.35))
	Ink.arc(n, at, r + 26, -PI / 2, -PI / 2 + TAU * u, 12, c)


# 炮仗在谁那，谁脚下一圈红
static func danger(n: Node2D, s: Sim, time: float) -> void:
	var b := s.blobs[s.bomb.on]
	if b.dead or s.rest > 0:
		return
	var k: float = 1 - clampf(s.bomb.t / 9.0, 0, 1)
	var u := fposmod(time * (1.2 + 3.0 * k), 1.0)
	var r := b.r() + 26
	Ink.dot(n, b.pos, r + 20, Color(1, 0.2, 0.1, 0.16 + 0.12 * k))
	Ink.ring(n, b.pos, r + 60 * (1 - u), 9, Color(1, 0.25, 0.12, u))
	Ink.ring(n, b.pos, r, 7, Color(1, 0.3, 0.14, 0.9))


# 顶在头上的炮仗。at 由舞台记着，传的时候是飞过去的
static func bomb(n: Node2D, s: Sim, at: Vector2, time: float) -> void:
	var k: float = 1 - clampf(s.bomb.t / 9.0, 0, 1)
	var w := sin(time * (9 + 30 * k)) * (0.05 + 0.12 * k)
	var hot := k > 0.62 and fmod(time, 0.18) < 0.09
	Bits.spin(
		n,
		"things_bomb",
		at,
		w,
		0.92 + 0.1 * k * (1 + sin(time * 22)),
		Color(1.35, 1.1, 0.9) if hot else Color.WHITE
	)


static func spark(n: Node2D, s: Sim, at: Vector2, time: float) -> void:
	var p := at + Vector2(32, -56)
	var r := 15.0 + 6 * sin(time * 41)
	Ink.dot(n, p, r + 9, Color(1, 0.55, 0.15, 0.45))
	Ink.dot(n, p, r * 0.75, Color(1, 0.9, 0.45))
	for i in 6:
		var a := i * TAU / 6 + time * 13
		var l := r + 6 + 9 * absf(sin(time * 31 + i * 2.1))
		Ink.line(
			n,
			p + Vector2.from_angle(a) * r * 0.6,
			p + Vector2.from_angle(a) * l,
			4,
			Color(1, 0.95, 0.6)
		)
	if s.bomb.lock > 0:  # 刚传来，这会儿还传不走
		Ink.arc(
			n, at, 62, -PI / 2, -PI / 2 + TAU * s.bomb.lock / Games.HOLD, 8, Color(1, 1, 1, 0.8)
		)


# 客人有脾气的，脑袋边上挂个牌子
static func taste(n: Node2D, q: Sim.Mob, at: Vector2, time: float) -> void:
	Bits.put(
		n,
		"things_taste_" + q.taste,
		at + Vector2(38, -40 + 4 * sin(time * 5 + q.uid)),
		0.66 * (1 + 0.35 * maxf(0, q.flash))
	)


static func cat(n: CanvasItem, q: Sim.Mob, time: float) -> void:
	var f := 1 if q.numb > 0 else 2 if q.fuse > 0 else 0
	var go := clampf(q.vel.length() / 150, 0, 1)
	var hop := absf(sin(q.t * 11)) * 9 * go
	var sq := 1 + 0.08 * sin(q.t * 22) * go
	if q.fuse > 0:  # 埋头猛吃
		sq = 1 + 0.07 * sin(time * 26)
	var k := q.r() * 1.18 / 60
	n.draw_set_transform(
		q.pos - Vector2(0, hop), clampf(q.vel.x / 1500, -0.3, 0.3), Vector2(sq * k, (2 - sq) * k)
	)
	Bits.put(n, "things_mob_mao%d" % f, Vector2.ZERO, 1.0, Color.WHITE.lightened(q.flash * 0.5))
	n.draw_set_transform(Vector2.ZERO)


# 压秤的大秤画在桌面正中，人从上面踩过去。杆往重的那头沉，盘子碰到底下的垫子就赢。
# 面对面坐时横着放，各人那头朝着自己
static func scale(n: Node2D, s: Sim, side: bool) -> void:
	var tr := Transform2D(-PI / 2 if side else 0.0, s.size * 0.5 - Vector2(0, 40))
	var a := -s.scale.at * TIP as float
	var w := 170 * BIG
	var c := Color(1, 1, 1, 0.66)  # 淡一点，别和场上的人混在一起
	for i in 2:
		var x := cos(TIP) * w * (i * 2 - 1)
		var y := sin(TIP) * w + 88 * BIG
		var near: float = clampf(s.scale.at * (1 - i * 2), 0, 1)  # 快到底了就亮起来
		n.draw_set_transform_matrix(tr * Transform2D(0, Vector2(1, 0.3), 0, Vector2(x, y)))
		n.draw_circle(Vector2.ZERO, 74 * BIG, Color(UI.INK, 0.85))
		n.draw_circle(
			Vector2.ZERO,
			66 * BIG,
			Color(Color("b8322a").lerp(Color("ffd84d"), near), 0.55 + 0.4 * near)
		)
	n.draw_set_transform_matrix(tr)
	var foot := Vector2(0, sin(TIP) * w + 84 * BIG)
	var half := Vector2(46, 0) * BIG
	n.draw_line(Vector2.ZERO, foot, Color(UI.INK, 0.9), 19 * BIG)
	n.draw_line(foot - half, foot + half, Color(UI.INK, 0.9), 22 * BIG)
	n.draw_line(Vector2.ZERO, foot, Color("b5813c"), 11 * BIG)
	n.draw_line(foot - half * 0.92, foot + half * 0.92, Color("b5813c"), 13 * BIG)
	n.draw_set_transform_matrix(tr * Transform2D(a, Vector2.ZERO))
	Bits.put(n, "things_beam", Vector2.ZERO, BIG, c)
	for i in 2:
		var p := Vector2.from_angle(a) * w * (i * 2 - 1)
		n.draw_set_transform_matrix(tr * Transform2D(0, p))
		Bits.put(n, "things_pan", Vector2.ZERO, BIG * 1.2, c)
		var skin: Color = s.blobs[i].ch.skin
		Bits.put(n, "things_bun", Vector2(0, 42) * BIG, BIG * 0.52, Color(skin, c.a))
		Bits.put(n, "things_bunface", Vector2(0, 42) * BIG, BIG * 0.52, c)
	n.draw_set_transform(Vector2.ZERO)


# 舞台每收到一件这几种玩法里的事，就来这儿演
static func play(st: Stage, e: Dictionary) -> void:
	var s := st.sim
	var fx := st.fx
	match e.k:
		"drum":
			st._snd("drum", 1.0 + 0.35 * clampf(1 - e.left / 9.0, 0, 1), -2)
		"pass":
			var mine: bool = not st.brains[e.b]
			if e.b == 1:
				st.stats.passed += 1
			st._snd("angry" if mine else "back", 1.3)
			st._snd("fuse", 1.2)
			st.shake = maxf(st.shake, 9)
			fx.ring(e.pos, 20, 170, Color("ff6a3d"), 0.35, 16)
			fx.say(
				e.pos - Vector2(0, s.blobs[e.b].r() + 110),
				Lang.t("say.pass" if mine else "say.yours"),
				Color("ff6a4a") if mine else Color("ffd84d"),
				58,
				0.8
			)
			st.crowd.cheer(0.5)
			if mine:
				st._buzz(40, 0.6)
		"point":
			_point(st, e)
		"deal":
			fx.ring(e.pos, 80, 20, Color("ffb52e"), 0.35, 14)
			st._snd("eat", 0.8)
		"burn":
			_burn(st, e)
		"hiss":
			st._snd("vent", 1.7, -7)
		"fall":
			st.sink[e.b] = 0.0
			st.shake = 22
			st.focus = e.pos
			st.zoom = maxf(st.zoom, 0.08)
			st._snd("splash")
			fx.ring(e.pos, 30, 210, Color("ffb06a"), 0.5, 22)
			fx.ring(e.pos, 10, 120, Color("fff0c8"), 0.4, 12)
			fx.say(e.pos - Vector2(0, 70), Lang.t("say.splash"), Color("ffd84d"), 90, 1.1)
			for i in 26:
				var w := Vector2.from_angle(randf_range(-PI, 0))
				fx.p(
					e.pos + Vector2(randf_range(-40, 40), 0),
					w * randf_range(200, 760),
					randf_range(8, 20),
					Color("e8622e") if i % 3 else Color("ffb648"),
					0.9,
					1,
					1100
				)
			if not st.brains[e.b]:
				st._buzz(160, 0.9)
		"plop":
			fx.ring(e.pos, 6, 50, Color("ffb06a"), 0.35, 7)
			st._snd("land", 1.4, -8)
		_:
			_table(st, e)


# 打来回没接住
static func _burn(st: Stage, e: Dictionary) -> void:
	var b := st.sim.blobs[e.b]
	var v := st.views[e.b]
	var on: bool = e.why == "burn"
	v.ouch = 1
	st.shake = maxf(st.shake, 16)
	st.stop = maxf(st.stop, 0.06)
	st._snd("hit_big" if on else "wall", 0.9)
	st.fx.pow_at(e.pos, 80, false)
	st.fx.ring(e.pos, 20, 190, Color("ffb06a"), 0.4, 18)
	st.fx.burst_dots(
		e.pos, (st.sim.size * 0.5 - e.pos).normalized(), 18, 620, Color("ffb52e"), 1.4, 9
	)
	st.fx.say(
		b.pos - Vector2(0, b.r() + 80),
		Lang.t("say.hot" if on else "say.past"),
		Color("ff8a4a"),
		60,
		1.0
	)
	if not st.brains[e.b]:
		st._buzz(70, 0.8)


static func _point(st: Stage, e: Dictionary) -> void:
	st._snd("goal")
	st.crowd.cheer(1.5)
	if e.by == 1:
		st.stats.against += 1
	else:
		st._snd("cheer")
	var alone: bool = st.brains[1] == null and not st.facing()
	st._call_out(
		"say.point" if e.by == 0 or alone else "say.lost",
		"say.point" if e.by == 1 else "say.lost",
		130,
		1.3
	)


# 上菜那边的
static func _table(st: Stage, e: Dictionary) -> void:
	var fx := st.fx
	match e.k:
		"cat":
			st.hint.emit("cat")
			st._snd("meow")
			fx.say(
				e.pos.clamp(Vector2(90, 90), st.sim.size - Vector2(90, 90)),
				Lang.t("say.cat"),
				Color("ffb84d"),
				58,
				1.0
			)
		"purr":
			st._snd("meow", 0.7)
			st._snd("gift", 1.2, -4)
			st.crowd.cheer(0.5)
			fx.say(e.pos - Vector2(0, 40), Lang.t("say.purr"), Color("ffd84d"), 54, 1.0)
			fx.ring(e.pos, 20, 140, Color("ffd84d"), 0.4, 12)
			for i in 9:
				fx.p(
					e.pos,
					Vector2.from_angle(randf() * TAU) * randf_range(140, 420),
					randf_range(8, 15),
					Color("f7ad55") if i % 2 else Color("fff3dc"),
					0.7,
					1,
					300
				)
		"refuse":
			st._snd("empty", 0.9)
			fx.say(e.pos - Vector2(0, 60), Lang.t("say.refuse"), Color("ff8a4a"), 44, 0.8)
		"heart":
			st._snd("gift", 1.4)
			fx.say(e.pos + Vector2(0, 50), Lang.t("say.heart"), Color("ff7a8a"), 54, 1.2)
		"lastcall":
			st._snd("go", 1.1)
			fx.say(
				st.sim.size * 0.5 - Vector2(0, 120),
				Lang.t("say.lastcall"),
				Color("ffd84d"),
				100,
				1.4
			)

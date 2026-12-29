class_name Fury
# 掌柜发飙：半饱以后来一回，之后隔一阵再来。八个摊子八招，都先给个预告，都躲得开。
# 只管规则，画面在 stage/fury_art.gd。用哪招写在 data.gd 每个掌柜那一关的 fury 里。

const EVERY := {
	guard = 10.0,
	tilt = 9.0,
	legs = 7.0,
	goo = 8.5,
	dash = 9.0,
	shed = 9.0,
	twins = 11.0,
	noodle = 8.5,
}  # 隔几秒再来一回
const TILT := 3.9  # 桌子歪多久，头 0.7 秒是慢慢歪过去
const SLIDE := 235.0
const LEG_WAIT := 0.9  # 红圈亮多久才钻出来
const LEG_UP := 5.0
const LEG_R := 46.0
const LEG_HIT := 64.0
const STICKY := 125.0
const DASH_AIM := 0.95
const DASH_LOCK := 0.5  # 最后这么久方向不再变
const DASH_V := 1250.0
const DIZZY := 1.15
const SPIKE_R := 40.0
const NOODLE_V := 470.0
const HOLE := 160.0  # 面条的缺口，半宽
const GOLD_AIM := 1.0  # 金炮瞄多久
const GOLD_V := 700.0
const GOLD_TURN := 2.6  # 一秒能拐多少弯
const GOLD_G := 2.1
const DAZE := 1.6


# 发飙那一下
static func start(s: Sim) -> void:
	s.fury_t = 0.7
	if s.fury == "shed":  # 壳掉了，皮就薄了，跑得也快了
		var b := s.blobs[1]
		b.limit -= 14.0
		b.speed *= 1.25


# 爆了一回重新来，或者这局完了
static func clear(s: Sim) -> void:
	for p in s.props:
		if p.k == "leg" and p.post:
			s.posts.erase(p.post)
	s.props.clear()
	s.zones = s.zones.filter(func(z): return not z.has("goo"))
	s.tilt = Vector2.ZERO
	s.dash = {}
	if s.gold.size():
		s.gold.aim = 0.0
		s.gold.t = maxf(s.gold.t, 4.0)
	for q in s.mobs:
		if q.kind == "ying" and not q.dead:
			q.dead = true
			s.events.append({k = "poof", pos = q.pos})
		q.guard = -1.0


static func step(s: Sim, dt: float) -> void:
	var b := s.blobs[1]
	var p := s.blobs[0]
	if b.dead:
		return
	if s.gold.size():
		_gold(s, b, p, dt)
	if (
		s.raged
		and not aiming(s)
		and s.dash.is_empty()
		and b.ult_t <= 0
		and b.air <= 0
		and b.over <= 0
	):
		s.fury_t -= dt
		if s.fury_t <= 0:
			s.fury_t = EVERY[s.fury] * s.fury_k
			_go(s, b, p)
			s.events.append({k = "fury", id = s.fury, b = 1, pos = b.pos})
	if s.dash.size():
		if s.fury == "tilt":
			_tilt(s, b, p, dt)
		else:
			_dash(s, b, p, dt)
	var stuck := false
	for z in s.zones:
		if z.has("goo"):
			if z.fly > 0:
				z.fly -= dt
				if z.fly <= 0:
					s.events.append({k = "splat", pos = z.pos})
			elif p.air <= 0 and p.pos.distance_to(z.pos) < z.r + p.r() * 0.2:
				stuck = true
	p.stuck = stuck
	if s.props.size():
		for q in s.props:
			q.t -= dt
			match q.k:
				"leg":
					_leg(s, p, q, dt)
				"spike":
					_spike(s, b, p, q, dt)
				"noodle":
					_noodle(s, p, q, dt)
		s.props = s.props.filter(func(q): return q.t > 0)


# 掌柜的看家炮：金的，先瞄你一秒，出来以后追着你拐弯。躲不掉，但是慢，看得清，正好接
static func _gold(s: Sim, b: Sim.Blob, p: Sim.Blob, dt: float) -> void:
	var q := s.gold
	q.daze -= dt
	if q.aim > 0:
		b.aim = (p.pos - b.pos).normalized()
		q.aim -= dt
		if p.dead or b.air > 0 or b.ult_t > 0:
			q.aim = 0.0
		elif q.aim <= 0:
			var d := Ult._shot(s, b, b.aim, q.m, GOLD_G, GOLD_V)
			d.gold = true
			b.vel -= b.aim * 300
			s.events.append({k = "golden", pos = d.pos, dir = b.aim, b = 1})
		return
	q.t -= dt
	var busy: bool = s.dash.size() > 0 or b.ult_t > 0 or b.air > 0 or b.over > 0 or q.daze > 0
	if q.t > 0 or busy or p.dead or p.air > 0:
		return
	q.t = q.every * s.fury_k
	q.aim = GOLD_AIM
	b.charge = -1.0
	s.events.append({k = "gild", b = 1, pos = b.pos})


static func aiming(s: Sim) -> bool:
	return s.gold.size() > 0 and s.gold.aim > 0


static func dazed(s: Sim) -> bool:
	return s.gold.size() > 0 and s.gold.daze > 0


static func chase(s: Sim, d: Sim.Dough, dt: float) -> void:
	var p := s.blobs[0]
	if d.age > 5.0 or p.dead:
		d.gold = false
		return
	if p.air > 0:
		return
	var v := d.vel.length()
	var a := d.vel.angle_to(p.pos - d.pos)
	d.vel = (d.vel / maxf(v, 1)).rotated(clampf(a, -GOLD_TURN * dt, GOLD_TURN * dt)) * GOLD_V


# 自己的金炮被还回来：晕头转向，什么都干不了
static func daze(s: Sim) -> void:
	if dazed(s) or s.gold.is_empty():
		return
	var b := s.blobs[1]
	b.charge = -1.0
	s.gold.daze = DAZE
	s.gold.aim = 0.0
	s.fury_t = maxf(s.fury_t, 2.5)
	s.dash = {}
	s.tilt = Vector2.ZERO
	s.events.append({k = "daze", b = 1, pos = b.pos})


static func _go(s: Sim, b: Sim.Blob, p: Sim.Blob) -> void:
	var g := s.rng
	match s.fury:
		"guard":  # 三个小汤圆绕着他转，替他挡炮
			var have := s.mobs.filter(func(q): return q.guard >= 0 and not q.dead).size()
			for i in 3 - have:
				var q := Horde.spawn(s, "tang", b.pos)
				q.limit = 54.0
				q.guard = 0.01
				q.came = true
				q.cool = 0.5
			var n := 0
			for q in s.mobs:
				if q.guard >= 0:
					q.guard = 0.01
					q.ang = s.t * 1.5 + TAU * n / 3
					n += 1
		"tilt":  # 桌子往他那边歪，谁都往他嘴边滑
			s.dash = {t = 0.0, dir = (b.pos - p.pos).normalized(), cd = 0.0}
		"legs":  # 桌子底下钻章鱼腿，专挑你脚下
			for i in 4:
				var q := {
					k = "leg", pos = Vector2.ZERO, t = 99.0, wait = 0.02 + 0.45 * i, up = -1.0
				}
				q.post = null
				s.props.append(q)
		"goo":  # 甩三坨黏的，踩上去走不动
			for i in 3:
				var at := p.pos + p.vel * 0.5
				if i:
					at += Vector2.from_angle(g.randf() * TAU) * g.randf_range(190, 330)
				var z := {
					pos = s._wall(at, 90), r = STICKY, t = 7.2, own = 1, goo = g.randi() % 200
				}
				z.merge({fly = 0.75 + i * 0.12, fly0 = 0.75 + i * 0.12})
				s.zones.append(z)
		"dash":  # 盯住你，一头撞过去；撞了墙就晕
			s.dash = {p = 0, t = DASH_AIM, dir = b.aim, n = 2}
		"shed":  # 壳炸开，满地是刺。刺能用炮顶着走，也能顶回他身上
			var a := g.randf() * TAU
			var have := s.props.size()
			for i in mini(4, 8 - have):
				var to := Vector2.ZERO
				for k in 6:
					to = s._wall(
						b.pos + Vector2.from_angle(a + TAU * i / 4 + k) * g.randf_range(240, 480),
						70
					)
					if to.distance_to(p.pos) > 170 and to.distance_to(b.pos) > 170:
						break
				var q := {k = "spike", pos = to, from = b.pos, vel = Vector2.ZERO, t = 15.0}
				q.merge({fly = 0.6, cd = 0.0, turn = g.randf() * TAU})
				s.props.append(q)
		"twins":  # 三个影子一起冒出来，只有一个是真的
			for q in s.mobs:
				if q.kind == "ying":
					q.dead = true
			var a := (b.pos - p.pos).angle()
			var at := []
			for i in 3:
				var to := p.pos + Vector2.from_angle(a + (i - 1) * 1.15) * 520
				if to != s._wall(to, 90):  # 那边没地方了，就换到场子中间那头
					to = p.pos + (s.size * 0.5 - p.pos).normalized().rotated((i - 1) * 0.9) * 460
				at.append(s._wall(to, 90))
			for i in range(2, 0, -1):
				var j := g.randi() % (i + 1)
				var x: Vector2 = at[i]
				at[i] = at[j]
				at[j] = x
			s.events.append({k = "poof", pos = b.pos})
			b.pos = at[0]
			b.vel = Vector2.ZERO
			for i in 2:
				var q := Horde.spawn(s, "ying", at[i + 1])
				q.ch = b.ch
				q.came = true
				q.cool = g.randf_range(0.8, 1.8)
				q.aim = (p.pos - q.pos).normalized()
			for q in at:
				s.events.append({k = "poof", pos = q})
		"noodle":  # 长寿面一道道扫过来，从缺口钻
			var side := b.pos.y < s.size.y * 0.5 if s.portrait else b.pos.x > 800
			var y := s.rng.randf_range(200, 700)
			for i in 2 if b.lives > 1 else 3:
				var q := {k = "noodle", x = 1640.0, dir = -1.0, y = y, t = 99.0, hit = false}
				if not side:
					q.merge({x = -40.0, dir = 1.0}, true)
				q.wait = 0.6 + 1.7 * i
				s.props.append(q)
				y += g.randf_range(210, 380) * (1 if y < 450 else -1)


# 歪桌子：t 是歪了多久
static func _tilt(s: Sim, b: Sim.Blob, p: Sim.Blob, dt: float) -> void:
	var d := s.dash
	d.t += dt
	d.cd -= dt
	if d.t >= TILT:
		s.dash = {}
		s.tilt = Vector2.ZERO
		return
	var k := smoothstep(0.0, 0.9, d.t) * smoothstep(TILT, TILT - 0.4, d.t)
	s.tilt = d.dir * k
	if d.t < 0.7:
		return
	if p.air <= 0 and not Ult.rolling(p):
		p.pos += s.tilt * SLIDE * dt
	for q in s.doughs:
		if not q.hot and q.z <= 0:
			q.vel += s.tilt * 1500 * dt
	if d.cd <= 0 and p.air <= 0 and p.pos.distance_to(b.pos) < p.r() + b.r() + 8:  # 滑到嘴边了
		d.cd = 1.1
		var n: Vector2 = (p.pos - b.pos).normalized()
		p.vel = n * 1250
		_sock(s, p, 20.0, p.pos - n * p.r(), n)
		s.events.append({k = "chomp", pos = b.pos + n * b.r()})


# 冲撞：p 是 0 瞄准、1 冲、2 晕
static func _dash(s: Sim, b: Sim.Blob, p: Sim.Blob, dt: float) -> void:
	var d := s.dash
	d.t -= dt
	match d.p:
		0:
			if d.t > DASH_LOCK:  # 之后方向就定了，这时闪得开
				d.dir = (p.pos - b.pos).normalized()
			if d.t <= 0:
				d.p = 1
				d.t = 1.5
				s.events.append({k = "dash", pos = b.pos, dir = d.dir})
		1:
			b.vel = d.dir * DASH_V
			var n: Vector2 = (p.pos - b.pos).normalized()
			if p.air <= 0 and not p.dead and p.pos.distance_to(b.pos) < p.r() + b.r() + 8:
				p.vel += n * 1000
				_sock(s, p, 19.0, p.pos - n * p.r(), n)
				_stop(s, 0.7)
				return
			var to: Vector2 = b.pos + d.dir * 6
			var q := s._wall(to, b.r())
			if absf(q.x - to.x) > 1.5 or absf(q.y - to.y) > 1.5:
				s.events.append({k = "crash", pos = b.pos + d.dir * b.r()})
				b.vel = d.dir * -260
				_stop(s, DIZZY)
			elif d.t <= 0:
				_stop(s, 0.4)
		2:
			if d.t <= 0:
				d.n -= 1
				if d.n > 0:
					d.p = 0
					d.t = DASH_AIM
				else:
					s.dash = {}


static func _sock(s: Sim, p: Sim.Blob, g: float, at: Vector2, n: Vector2) -> void:
	s.events.append({k = "sock", pos = at})
	s._gain(p, g, 1, at, n)


static func _stop(s: Sim, t: float) -> void:
	s.dash.p = 2
	s.dash.t = t


static func _leg(s: Sim, p: Sim.Blob, q: Dictionary, dt: float) -> void:
	if q.wait > 0:  # 还没轮到，轮到了再看你在哪
		q.wait -= dt
		if q.wait <= 0:
			q.pos = s._wall(p.pos + p.vel * 0.3, 60)
			q.t = LEG_WAIT
			s.events.append({k = "mark", pos = q.pos})
	elif q.up < 0 and q.t <= 0.02:
		q.up = 1.0
		q.t = LEG_UP
		q.post = {pos = q.pos, r = LEG_R, k = 0.75, hit = 0.0, leg = true}
		s.posts.append(q.post)
		s.events.append({k = "leg", pos = q.pos})
		if p.air <= 0 and p.pos.distance_to(q.pos) < LEG_HIT + p.r() * 0.45:
			var n: Vector2 = (p.pos - q.pos).normalized() if p.pos != q.pos else Vector2.RIGHT
			p.vel += n * 700
			_sock(s, p, 13.0, p.pos - n * p.r(), n)
	elif q.up > 0 and q.t <= 0:
		s.posts.erase(q.post)


static func _spike(s: Sim, b: Sim.Blob, p: Sim.Blob, q: Dictionary, dt: float) -> void:
	if q.fly > 0:
		q.fly -= dt
		if q.fly <= 0:
			s.events.append({k = "stick", pos = q.pos})
		return
	q.cd -= dt
	if s.arena.id == "sushi":
		q.pos += s._belt(q.pos) * dt
	var v: float = q.vel.length()
	q.pos += q.vel * dt
	q.vel *= exp(-1.9 * dt)
	q.turn += v * dt * 0.01
	var c := s._wall(q.pos, SPIKE_R)
	if c.x != q.pos.x:
		q.vel.x *= -0.7
	if c.y != q.pos.y:
		q.vel.y *= -0.7
	q.pos = c
	for d in s.doughs:
		if d.hot and d.own == 0 and d.z <= 0 and d.pos.distance_to(q.pos) < SPIKE_R + d.r():
			var n: Vector2 = (d.pos - q.pos).normalized()
			q.vel = (q.vel + d.vel * (0.35 + d.m * 0.045)).limit_length(1300)
			d.vel = d.vel.bounce(n) * 0.3
			d.pos = q.pos + n * (SPIKE_R + d.r() + 1)
			d.hot = false
			d.magic = false
			d.age = 0.0
			s.events.append({k = "clang", pos = d.pos})
	if v > 240 and b.air <= 0 and b.pos.distance_to(q.pos) < b.r() + SPIKE_R:  # 顶回他自己身上了
		q.t = 0.0
		s._gain(b, 14.0, 0, q.pos, q.vel.normalized())
		s.events.append({k = "prick", b = 1, pos = q.pos})
	elif q.cd <= 0 and p.air <= 0 and p.pos.distance_to(q.pos) < p.r() + SPIKE_R * 0.8:
		q.cd = 1.0
		var n: Vector2 = (p.pos - q.pos).normalized()
		p.vel += n * 620
		_sock(s, p, 8.0, q.pos, n)
		s.events.append({k = "prick", b = 0, pos = q.pos})


static func _noodle(s: Sim, p: Sim.Blob, q: Dictionary, dt: float) -> void:
	if q.wait > 0:
		q.wait -= dt
		return
	q.x += q.dir * NOODLE_V * dt
	if q.x < -60 or q.x > 1660:
		q.t = 0.0
		return
	var at := s.gate(q.x, q.y)
	var v := p.pos - at
	var along := absf(v.y if s.portrait else v.x)
	var side := absf(v.x if s.portrait else v.y)
	if q.hit or p.air > 0 or along > p.r() * 0.75 + 14 or side < HOLE - p.r() * 0.35:
		return
	q.hit = true
	var n := (s.gate(q.x + q.dir, q.y) - at).normalized()
	p.vel += n * 620
	_sock(s, p, 14.0, p.pos - n * p.r(), n)


# 绕着掌柜转的小汤圆
static func orbit(s: Sim, q: Sim.Mob, dt: float) -> void:
	var b := s.blobs[1]
	q.flash = maxf(0, q.flash - dt * 4)
	q.t += dt
	q.cool -= dt
	if q.doom > 0 or q.m >= q.limit:
		q.doom -= dt
		if q.doom <= 0:
			Horde.pop(s, q)
		return
	q.fat = clampf((q.m - q.m0) / (q.limit - q.m0), 0, 1)
	q.guard = minf(1, q.guard + dt * 2)
	q.ang += dt * 1.5
	var at := b.pos + Vector2.from_angle(q.ang) * (b.r() + q.r() + 34) * q.guard
	q.vel = (at - q.pos).limit_length(900)
	q.pos = q.pos.lerp(at, 1 - exp(-14 * dt))
	var p := s.blobs[0]
	var n: Vector2 = (p.pos - q.pos).normalized()
	if Ult.rolling(p) and p.pos.distance_to(q.pos) < q.r() + p.r():
		Horde.feed(s, q, 60, -n)
	elif q.cool <= 0 and p.air <= 0 and p.pos.distance_to(q.pos) < q.r() + p.r() * 0.92:
		q.cool = 0.8
		p.vel += n * 560
		_sock(s, p, 8.0, q.pos, n)


# 掌柜这会儿自己做不了主：冲撞、发晕、压着桌子
static func grip(s: Sim, inp: Dictionary) -> Dictionary:
	if aiming(s):
		return {move = inp.move * 0.25, aim = s.blobs[1].aim, hold = false}
	if dazed(s):
		return {move = Vector2.ZERO, aim = inp.aim, hold = s.blobs[1].over > 0 and inp.hold}
	if s.dash.is_empty():
		return inp
	if s.fury == "tilt" or s.dash.p != 1 and s.blobs[1].over > 0:  # 快撑爆了总得让他吐
		return {move = Vector2.ZERO, aim = inp.aim, hold = inp.hold}
	return {
		move = Vector2.ZERO,
		aim = s.dash.dir if s.dash.p < 2 else inp.aim,
		hold = false,
	}


static func rushing(s: Sim, b: Sim.Blob) -> bool:
	return b.id == 1 and s.dash.get("p", -1) == 1


# 给电脑用：玩家这边该往哪躲。返回要加上去的方向
static func dodge(s: Sim, b: Sim.Blob, skill: float) -> Vector2:
	var v := Vector2.ZERO
	var k := 0.3 + skill
	var r := b.r()
	for q in s.props:
		match q.k:
			"leg":
				if q.up < 0 and q.wait <= 0:
					var w: Vector2 = b.pos - q.pos
					if w.length() < LEG_HIT + r + 20:
						v += (w.normalized() if w.length() > 4 else Vector2.UP) * 3.0 * k
			"spike":
				var w: Vector2 = b.pos - q.pos
				if w.length() < SPIKE_R + r + 50:
					v += w.normalized() * 2.0 * k
			"noodle":
				var at := s.gate(q.x, q.y)
				var to := at - b.pos
				var gap := to.y if s.portrait else to.x
				var ahead := (s.gate(q.x + q.dir, q.y) - at).dot(-to) > -r
				if q.wait < 0.5 and not q.hit and ahead and absf(gap) < 900:
					var side := to.x if s.portrait else to.y
					var go := clampf(side / 60, -1, 1) * 3.2 * k
					v += Vector2(go, 0) if s.portrait else Vector2(0, go)
	if s.dash.size():
		if s.fury == "tilt":  # 往两边让，别正对着他滑
			var d: Vector2 = s.dash.dir
			var w := b.pos - s.blobs[1].pos
			var side := d.orthogonal() * signf(w.dot(d.orthogonal()) + 0.01)
			v += (side * 1.6 - d * 2.0) * k
		elif s.dash.p < 2:
			var d: Vector2 = s.dash.dir
			var w := b.pos - s.blobs[1].pos
			var off := w.dot(d.orthogonal())
			var near := w.dot(d) > 0 and absf(off) < r + s.blobs[1].r() + 40
			if near and (s.dash.p == 1 or s.dash.t < DASH_LOCK + 0.1):
				v += d.orthogonal() * (1 if off >= 0 else -1) * 3.6 * k
	for q in s.mobs:
		if q.guard >= 0:
			var w := b.pos - q.pos
			if w.length() < r + q.r() + 60:
				v += w.normalized() * 1.5 * k
	return v

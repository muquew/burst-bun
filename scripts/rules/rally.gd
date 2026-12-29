class_name Rally
# 打来回：桌子中间一道线，一块烫手面团飞来飞去，越飞越快。自己的面团吐不出来，只能接住他的再还回去。
# 没接住、漏到身后，都丢一分，还得把它吞下去，人就胖一圈。先蓄着力再收下来接的，还回去更快。

const WIN := 5
const V0 := 620.0
const UP := 1.055  # 每接一下，快这么多
const TOP := 1450.0
const SMASH := 1.25  # 收炮接住的，这一下快多少
const HOLD := 1.3  # 最多在嘴里含这么久，烫
const SERVE := 2.4  # 发球可以多含一会儿
const MASS := 14.0
const MID := 26.0  # 离中线多近就过不去了


static func setup(s: Sim, o: Dictionary) -> void:
	s.goals = o.get("goals", WIN)
	s.calm = true  # 不会越打越狠
	s.dish_t = INF  # 天上什么都不掉
	s.rally = {n = 0, v = V0, on = -1, hold = 0.0, fast = 1.0, turn = 1}
	s.rest = 0.9


# 横屏时离自己碗那头多远、偏多少；竖屏时自己在下面。和 Sim.gate 反着来
static func flat(s: Sim, p: Vector2) -> Vector2:
	return Vector2(1600 - p.y, p.x) if s.portrait else p


static func step(s: Sim, dt: float) -> void:
	var q := s.rally
	for b in s.blobs:
		b.heat = 0.0
		var p := flat(s, b.pos)
		var lo := b.r() if b.id == 0 else 800 + MID + b.r()
		var hi := 800 - MID - b.r() if b.id == 0 else 1600 - b.r()
		if p.x < lo or p.x > hi:
			b.pos = s.gate(clampf(p.x, lo, hi), p.y)
	if s.rest > 0:
		for b in s.blobs:
			b.pos = b.pos.lerp(s.seat(b.id, 2), 1 - exp(-5 * dt))
			b.vel = Vector2.ZERO
		return
	if q.on < 0 and s.doughs.is_empty():  # 该谁发球，谁嘴里就有了
		_take(s, s.blobs[q.turn], SERVE)
		s.events.append({k = "deal", b = q.turn, pos = s.blobs[q.turn].pos})
	if q.on >= 0:
		q.hold -= dt
		if q.hold <= 0:  # 含不住了
			var b := s.blobs[q.on]
			b.charge = -1.0
			b.tucked = true  # 手还按着，松开之前别又张嘴
			shoot(s, b)
	for d in s.doughs:
		d.vel = d.vel.normalized() * q.v * q.fast
		d.age = minf(d.age, 1.0)
		var x := flat(s, d.pos).x
		if x < d.r() + 26 or x > 1600 - d.r() - 26:
			miss(s, s.blobs[0 if x < 800 else 1], d.pos, "past")
			return


static func _take(s: Sim, b: Sim.Blob, t: float) -> void:
	b.caught = true
	b.ammo = MASS
	s.rally.on = b.id
	s.rally.hold = t


# 接住了
static func got(s: Sim, b: Sim.Blob, tuck: bool) -> void:
	var q := s.rally
	q.n += 1
	q.v = minf(TOP, q.v * UP)
	q.fast = SMASH if tuck else 1.0
	s.top = maxi(s.top, q.n)
	_take(s, b, HOLD)
	b.charge = maxf(b.charge, 0.0)


# 松手。嘴里没有的话，什么也吐不出来
static func shoot(s: Sim, b: Sim.Blob) -> void:
	var q := s.rally
	b.cool = 0.12
	if q.on != b.id:
		return
	b.caught = false
	b.ammo = 0.0
	q.on = -1
	# 只能往对面打，太歪了就扳回来一些，不然在自己这边弹个没完
	var a := flat(s, b.pos + b.aim) - flat(s, b.pos)
	var to := 1.0 if b.id == 0 else -1.0
	a.x = maxf(a.x * to, 0.42) * to
	a = a.normalized()
	var dir := s.gate(800 + a.x, 450 + a.y) - s.gate(800, 450)
	var d := Sim.Dough.new()
	s.uid += 1
	d.uid = s.uid
	d.own = b.id
	d.m = MASS
	d.maxb = 99
	d.back = q.n > 0
	d.pos = b.pos + dir * (b.r() + d.r())
	d.vel = dir * q.v * q.fast
	s.doughs.append(d)
	b.vel -= dir * 160
	s.events.append(
		{
			k = "shoot",
			b = b.id,
			back = q.n > 0,
			c = clampf((q.v * q.fast - V0) / 700.0, 0.1, 1.0),
			m = MASS,
			pos = b.pos + dir * b.r(),
			dir = dir
		}
	)


# 丢一分。why：past 漏到身后了，burn 砸在身上没接住
static func miss(s: Sim, b: Sim.Blob, at: Vector2, why: String) -> void:
	var q := s.rally
	s.doughs.clear()
	b.m += (b.limit - Sim.START - 3) / s.goals
	b.flash = 1.0
	s.score[1 - b.id] += 1
	s.slips[b.id] += 1
	s.events.append({k = "burn", b = b.id, pos = at, why = why, n = q.n})
	s.events.append({k = "point", by = 1 - b.id, pos = at, score = s.score.duplicate()})
	q.n = 0
	q.v = V0 + 26.0 * (s.score[0] + s.score[1])  # 一球比一球起得快
	q.fast = 1.0
	q.on = -1
	q.turn = b.id
	for o in s.blobs:
		o.charge = -1.0
		o.caught = false
		o.ammo = 0.0
		o.gape = 0.0
	if s.score[1 - b.id] >= s.goals:
		s.over = true
		s.winner = 1 - b.id
		b.dead = true
		s.events.append({k = "burst", b = b.id, pos = b.pos, r = b.r()})
		return
	s.rest = 1.2


# 面团飞到 x 那么远时偏在哪儿，两边的墙会弹
static func reach(s: Sim, d: Sim.Dough, x: float) -> float:
	var p := flat(s, d.pos)
	var v := flat(s, d.pos + d.vel) - p
	if absf(v.x) < 1:
		return p.y
	var lo := d.r()
	var w := 900.0 - lo * 2
	var y := fposmod(p.y + v.y * maxf(0, (x - p.x) / v.x) - lo, w * 2)
	return lo + (y if y <= w else w * 2 - y)


# 不自己瞄的话，往他够不着的那边打
static func gap(s: Sim, b: Sim.Blob) -> Vector2:
	var f := flat(s, s.blobs[1 - b.id].pos)
	return s.gate(1500 if b.id == 0 else 100, 150 if f.y > 450 else 750)

class_name Games
# 三种不靠撑爆定输赢的玩法。撑爆还是会吃亏，只是不会一下子就输。
# 压秤：谁重，秤就往谁那边沉，沉到底就赢。可是越重越容易爆。
# 传炮仗：炮仗在谁头上，谁得打中对面才能传过去。炸在谁手里谁丢一分。
# 滚锅：在锅盖上打，掉进汤里丢一分。瘦了轻，一碰就飞。锅盖正中有个气孔，隔一阵喷一回，占着中间不动会被顶出去。

const LID := 430.0  # 锅盖开始多大
const LID_MIN := 215.0  # 最小缩到这么大
const SLIM := 60.0  # 压秤时撑爆了，揉回来只剩这么重
const DROP := 0.4  # 撑爆一回，秤往对面沉这么多
const HOLD := 0.7  # 刚传过来，这么久以内传不回去
const PUFF := 6.0  # 锅盖正中的气孔隔多久喷一回
const PUFF_WARN := 1.2  # 喷之前响多久
const PUFF_V := 1050.0
const BOIL := 1.6  # 掉进汤里的面团煮多久弹回来


static func setup(s: Sim, o: Dictionary) -> void:
	match o.get("mode", ""):
		"scale":
			s.scale = {at = 0.0}
			s.rain = o.get("rain", 2.0)
		"bomb":
			s.goals = o.get("goals", 3)
			s.soft = 0.55
			_light(s, s.rng.randi() % 2)
		"ring":
			s.goals = o.get("goals", 3)
			s.soft = 0.38
			s.heat_k *= 0.6  # 绝活一放多半就有人下锅，来得慢一点
			s.lid = LID
			s.puff = {t = PUFF, on = 0.0, r = LID * 0.3}
	s.fixed = true


# 一场定不了输赢、要攒分的
static func scored(s: Sim) -> bool:
	return s.ball != null or s.bomb.size() > 0 or s.lid > 0 or s.rally.size() > 0


static func step(s: Sim, dt: float) -> void:
	if s.rest > 0:  # 得分以后各回各的位子，走回去，不瞬移
		for b in s.blobs:
			if not b.dead:
				b.pos = b.pos.lerp(s.seat(b.id, 2), 1 - exp(-5 * dt))
				b.vel = Vector2.ZERO
		if s.lid > 0:
			s.lid = lerpf(s.lid, LID, 1 - exp(-4 * dt))
			s.puff.t = PUFF
		return
	if s.scale.size():
		_scale(s, dt)
	elif s.bomb.size():
		_bomb(s, dt)
	elif s.lid > 0:
		_lid(s, dt)


# 谁丢了一分。why 是怎么丢的：burst 自己撑爆，boom 炸在手里，fell 掉锅里
static func lose(s: Sim, b: Sim.Blob, why: String, wait := 1.3) -> void:
	s.fate = why
	s.slips[b.id] += int(why != "burst")
	b.dead = true
	b.over = 0.0
	b.charge = -1.0
	b.ult_t = 0.0
	b.air = 0.0
	b.back_t = wait
	if s.scale.size():  # 秤上没人了，对面一头沉下去
		s.scale.at += DROP if b.id == 1 else -DROP
		return
	s.score[1 - b.id] += 1
	s.events.append({k = "point", by = 1 - b.id, pos = b.pos, score = s.score.duplicate()})
	if s.score[1 - b.id] >= s.goals:
		s.over = true
		s.winner = 1 - b.id
		s.events.append({k = "clear"})
		return
	s.rest = wait + 0.25
	s.round_t = 0.0
	for d in s.doughs:  # 还在飞的都落下来，不然一回来就挨一炮
		if d.hot:
			d.hot = false
			d.magic = false
			d.age = 0.0
			d.vel *= 0.3
	for o in s.blobs:
		o.charge = -1.0
		o.ult_t = 0.0
		o.air = 0.0
		o.over = 0.0
		if o != b:
			o.m = lerpf(o.m, Sim.START, 0.6)
	if s.bomb.size():
		_light(s, 1 - b.id)


static func _scale(s: Sim, dt: float) -> void:
	var w := []
	for b in s.blobs:
		w.append(0.0 if b.dead else b.m)
	var v := clampf((w[0] - w[1]) / 50.0, -1, 1)
	s.scale.at = clampf(s.scale.at + v * 0.036 * (1 + s.t * 0.012) * dt, -1, 1)
	if absf(s.scale.at) >= 1:
		s.over = true
		s.winner = 0 if s.scale.at > 0 else 1
		s.events.append({k = "clear"})


# 点一个新的，先给这个人拿着
static func _light(s: Sim, who: int) -> void:
	var full := maxf(6.5, s.rng.randf_range(10.0, 14.0) - (s.score[0] + s.score[1]) * 0.8)
	s.bomb = {on = who, t = full, full = full, lock = HOLD, tick = 0.0, gasp = 1.2}


static func _bomb(s: Sim, dt: float) -> void:
	var q := s.bomb
	q.lock -= dt
	q.t -= dt
	q.tick -= dt
	var b := s.blobs[q.on]
	if q.tick <= 0:  # 越到后面敲得越急
		q.tick = lerpf(0.13, 0.75, clampf(q.t / 9.0, 0, 1))
		s.events.append({k = "drum", pos = b.pos, left = q.t})
	if q.t <= 0 and not b.dead:
		s.events.append({k = "boom", b = b.id, pos = b.pos, r = 230.0, big = true})
		for o in s.blobs:
			if o != b and not o.dead:
				o.vel += (o.pos - b.pos).normalized() * 700
		lose(s, b, "boom")


# 传给对面
static func hand(s: Sim, from: int) -> void:
	var q := s.bomb
	if q.is_empty() or q.on != from or q.lock > 0 or s.blobs[1 - from].dead:
		return
	q.on = 1 - from
	q.lock = HOLD
	if q.t < q.gasp:  # 最后一刻传过去的，也给人留口气。一回比一回短，不然能传到天亮
		q.t = q.gasp
		q.gasp *= 0.75
	s.events.append({k = "pass", b = q.on, pos = s.blobs[q.on].pos})


static func _lid(s: Sim, dt: float) -> void:
	s.round_t += dt
	s.lid = maxf(LID_MIN, LID - maxf(0, s.round_t - 3) * 8)
	var c := s.size * 0.5
	for b in s.blobs:
		if b.dead or b.air > 0:
			continue
		var v := b.pos - c
		var l := v.length()
		if Ult.rolling(b) and l > s.lid - 20:  # 滚着的会沿着边弹回来
			b.vel = b.vel.bounce(-v / l)
			b.pos = c + v / l * (s.lid - 21)
			continue
		if l > s.lid + 4:
			s.events.append({k = "fall", b = b.id, pos = b.pos})
			lose(s, b, "fell")
			return
	# 掉进汤里的面团就没了
	var sunk := false
	for d in s.doughs:
		if not d.hot and d.z <= 0 and d.pos.distance_to(c) > s.lid + 10:
			d.off = true
			sunk = true
			s.soup.append([BOIL, d.m])
			s.events.append({k = "plop", pos = d.pos})
	if sunk:
		s.doughs.assign(s.doughs.filter(func(d: Sim.Dough) -> bool: return not d.off))
	# 煮一会儿又弹回锅盖上。不然往汤里吐几炮，两边就都没肉可打了
	for q in s.soup:
		q[0] -= dt
		if q[0] <= 0:
			var at := Vector2.from_angle(s.rng.randf() * TAU) * s.rng.randf_range(0.4, 0.8) * s.lid
			s.add_dough(c + at, q[1], 420.0)
	s.soup = s.soup.filter(func(q): return q[0] > 0)
	_puff(s, dt)


# 气孔：先响一阵，再把中间的人和面团都往外顶。锅盖越小，它也越小
static func _puff(s: Sim, dt: float) -> void:
	var p := s.puff
	var c := s.size * 0.5
	var was: float = p.t
	p.t -= dt
	p.on = maxf(0, p.on - dt)
	p.r = s.lid * 0.3
	if was > PUFF_WARN and p.t <= PUFF_WARN:
		s.events.append({k = "hiss", pos = c})
	if p.t > 0:
		return
	p.t = PUFF
	p.on = 0.5
	s.events.append({k = "vent", pos = c, big = true})
	for b in s.blobs:
		var q := b.pos - c
		if b.dead or b.air > 0 or q.length() > p.r + b.r() * 0.5:
			continue
		# 正站在孔上，往哪边都一样，就顺着他自己的劲
		var n := q.normalized() if q.length() > 6 else Vector2.from_angle(s.rng.randf() * TAU)
		b.vel += n * PUFF_V * pow(100.0 / b.m, 0.4)
	for d in s.doughs:
		var q := d.pos - c
		if not d.hot and d.z <= 0 and q.length() < p.r + 20:
			d.vel = (q.normalized() if q.length() > 1 else Vector2.RIGHT) * 520

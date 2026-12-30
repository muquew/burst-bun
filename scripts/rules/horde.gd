class_name Horde
# 小怪和客人。小怪也是一喂就胖、胖了就爆，爆开会溅到旁边的，所以挤在一起时能一串全炸。

const COST := {xiao = 1.0, dou = 1.6, pao = 1.4, gai = 2.2, gao = 4.0}  # 一只有多难缠
const RUN := 4.5  # 隔这么久以内再上一道，算连着上
const PICKY := 1.4  # 挑嘴的只收蓄过力的，蓄到四成多才有这个数

# m 开局多重，top 撑到多重会爆，r 多大，v 跑多快
const K := {
	xiao = {m = 26.0, top = 54.0, r = 31.0, v = 240.0},  # 小笼包：扑到你身上，你就胖
	dou = {m = 22.0, top = 40.0, r = 28.0, v = 150.0},  # 花生：躲远处吐你
	pao = {m = 22.0, top = 34.0, r = 29.0, v = 180.0},  # 爆竹：凑近了自己炸；先打爆它能炸翻一片
	gao = {m = 80.0, top = 150.0, r = 58.0, v = 95.0},  # 年糕：又大又慢，爆了掉出三个小笼包
	gai = {m = 34.0, top = 62.0, r = 36.0, v = 155.0},  # 锅盖兵：正面打不动，绕过去或者打大炮
	tang = {m = 40.0, top = 68.0, r = 42.0, v = 265.0},  # 汤圆掌柜裂出来的
	ying = {m = 30.0, top = 31.0, r = 62.0, v = 250.0},  # 影子掌柜的分身，一碰就散
	ke = {m = 1.0, top = 24.0, r = 54.0, v = 0.0},  # 客人的盘子：装满就算上了一道菜
	mao = {m = 24.0, top = 42.0, r = 40.0, v = 230.0},  # 馋猫：专偷盘子里的，喂饱了才肯走
}


static func spawn(s: Sim, kind: String, p: Vector2) -> Sim.Mob:
	var c: Dictionary = K[kind]
	var q := Sim.Mob.new()
	s.uid += 1
	q.uid = s.uid
	q.kind = kind
	q.m = c.m
	q.m0 = c.m
	q.r0 = c.r
	q.limit = c.top * s.tough
	q.speed = c.v
	q.pos = p
	q.cool = s.rng.randf_range(0.8, 2.2)
	q.id = 9
	s.mobs.append(q)
	return q


# 从四边挑一个离人远的地方进场
static func edge(s: Sim) -> Vector2:
	var best := Vector2.ZERO
	var far := -1.0
	for k in 3:
		var u := s.rng.randf_range(0.1, 0.9)
		var p := Vector2.ZERO
		match s.rng.randi() % 4:
			0:
				p = Vector2(u * s.size.x, -46)
			1:
				p = Vector2(u * s.size.x, s.size.y + 46)
			2:
				p = Vector2(-46, u * s.size.y)
			3:
				p = Vector2(s.size.x + 46, u * s.size.y)
		var l := INF
		for b in s.blobs:
			if not b.dead:
				l = minf(l, b.pos.distance_to(p))
		if l > far:
			far = l
			best = p
	return best


# 没完没了时第 n 波来什么
static func wave(n: int, g: RandomNumberGenerator) -> Dictionary:
	var pts := 4.0 + n * 2.4 + n * n * 0.1
	var out := {}
	var from := {xiao = 0, pao = 1, dou = 2, gai = 4, gao = 5}
	while pts >= 1:
		var ids := COST.keys().filter(func(k): return from[k] <= n and COST[k] <= pts)
		var id: String = ids[g.randi() % ids.size()] if g.randf() < 0.6 else "xiao"
		out[id] = int(out.get(id, 0)) + 1
		pts -= COST[id]
	return out


static func step(s: Sim, dt: float) -> void:
	s.combo_t -= dt
	if s.combo_t <= 0:
		s.combo = 0
	_waves(s, dt)
	if s.serve.size():
		_serve(s, dt)
	if s.helper.size():  # 掌柜隔一阵喊帮手
		s.help_t -= dt
		if s.help_t <= 0 and not s.blobs[1].dead:
			s.help_t = s.helper.every
			if s.mobs.size() < 7:
				for k in s.helper.n:
					spawn(s, s.helper.kinds[s.rng.randi() % s.helper.kinds.size()], edge(s))
				s.events.append({k = "help", b = 1, pos = s.blobs[1].pos})
	var dead := false
	for q in s.mobs:
		if q.guard >= 0:
			Fury.orbit(s, q, dt)
		elif q.kind == "mao":
			q.flash = maxf(0, q.flash - dt * 4)
			q.t += dt
			_cat(s, q, dt)
		else:
			_one(s, q, dt)
		dead = dead or q.dead
	if dead:
		s.mobs = s.mobs.filter(func(q): return not q.dead)
	if s.newborn.size():
		for a in s.newborn:
			spawn(s, a[0], a[1]).cool = 0.5
	s.newborn.clear()
	if (
		s.hunt
		and s.mobs.is_empty()
		and s.queue.is_empty()
		and s.wave >= s.waves.size()
		and not s.endless
		and not s.over
	):
		s.over = true
		s.winner = 0
		s.events.append({k = "clear"})


# 客人不算
static func _foes(s: Sim) -> int:
	var n := 0
	for q in s.mobs:
		n += int(q.kind != "ke" and q.kind != "mao")
	return n


# 他站着不动，就都扑上来
static func _camp(s: Sim) -> float:
	var c := 9.0
	for b in s.blobs:
		if not b.dead:
			c = minf(c, b.still)
	return clampf((c - 0.8) / 1.6, 0, 1)


static func _waves(s: Sim, dt: float) -> void:
	if s.queue.size():
		s.gap -= dt
		if s.gap <= 0:
			s.gap = 0.34 - 0.2 * _camp(s)
			spawn(s, s.queue.pop_back(), edge(s))
	elif (
		(s.wave < s.waves.size() or s.endless)
		and _foes(s) <= (1 if not s.endless else 1 + s.wave / 3)
	):
		s.gap -= dt
		if s.gap <= 0:
			if s.endless and s.wave >= s.waves.size():
				s.waves.append(wave(s.wave, s.rng))
			var w: Dictionary = s.waves[s.wave]
			s.wave += 1
			for k in w:
				for i in w[k]:
					s.queue.append(k)
			for i in range(s.queue.size() - 1, 0, -1):
				var j := s.rng.randi() % (i + 1)
				var x: String = s.queue[i]
				s.queue[i] = s.queue[j]
				s.queue[j] = x
			# 一波比一波快，皮也越来越厚
			if s.endless:
				s.pace = 1.0 + s.wave * 0.025
				s.tough = 1.0 + s.wave * 0.03
			s.gap = 1.1 if s.serve.is_empty() else 8.0
			s.events.append({k = "wave", n = s.wave, all = 0 if s.endless else s.waves.size()})
	else:
		s.gap = maxf(s.gap, 0.9)


static func _one(s: Sim, q: Sim.Mob, dt: float) -> void:
	q.flash = maxf(0, q.flash - dt * 4)
	q.t += dt
	q.cool -= dt
	if q.kind == "ke":  # 滚过去也能往盘子里蹭一块
		for b in s.blobs:
			if Ult.rolling(b) and q.cool <= 0 and b.pos.distance_to(q.pos) < q.r() + b.r():
				q.cool = 0.5
				s.events.append({k = "plate", pos = q.pos, m = 12.0})
				plate(s, q, 14.0)
		return
	if q.doom > 0:
		q.doom -= dt
		if q.doom <= 0:
			pop(s, q)
			return
	if q.m >= q.limit and q.doom <= 0:
		q.doom = 0.07
	q.fat = clampf((q.m - q.m0) / (q.limit - q.m0), 0, 1)
	var r := q.r()
	var f: Sim.Blob = null
	var l := INF
	for b in s.blobs:
		if b.id == 1 and s.raging:  # 帮手不打自己掌柜
			continue
		if not b.dead and b.pos.distance_to(q.pos) < l:
			l = b.pos.distance_to(q.pos)
			f = b
	if f == null:
		return
	var to := (f.pos - q.pos) / maxf(l, 1)
	if (s.tick + q.uid) % 5 == 0:  # 想事情不用每一步都想
		var v := to
		match q.kind:
			"dou", "ying":
				v = (
					to * clampf((l - 430) / 120, -1, 1)
					+ to.orthogonal() * (0.7 if q.uid % 2 else -0.7)
				)
			"xiao":  # 远处左右晃，近了直扑
				v = to.rotated(sin(q.t * 3.1 + q.uid) * (1.0 if l > 240 else 0.3))
			"gai", "tang":
				v = to.rotated(sin(q.t * 2.3 + q.uid) * 0.5)
		if q.kind == "pao" and q.fuse > 0:
			v = to * 0.4
		for o in s.mobs:
			if o == q or o.kind == "ke":
				continue
			var w := q.pos - o.pos
			var d := w.length()
			var need := r + o.r() + 6
			if d < need:
				v += w / maxf(d, 1) * 1.6
		for p in s.posts:
			var w: Vector2 = q.pos - p.pos
			if w.length() < p.r + r + 26:
				v += w.normalized() * 1.5
		q.want = v.limit_length(1)
		q.aim = q.aim.slerp(to, 0.25) if q.aim.dot(to) > -0.99 else to
	q.vel = q.vel.lerp(
		(
			q.want
			* q.speed
			* (1 - 0.35 * q.fat)
			* (0.45 if q.numb > 0 else 1.0)
			* s.pace
			* (1 + 0.8 * clampf((f.still - 0.8) / 1.6, 0, 1))
		),
		1 - exp(-6 * dt)
	)
	q.pos += q.vel * dt
	q.numb = maxf(0, q.numb - dt)
	var inside := Rect2(Vector2(r, r), s.size - Vector2(r, r) * 2)
	if inside.has_point(q.pos):
		q.came = true
	elif q.came:
		q.pos = s._wall(q.pos, r)
	else:
		q.vel = (s.size * 0.5 - q.pos).normalized() * 260
	match q.kind:
		"dou", "ying":
			if q.cool <= 0.45 and q.charge < 0 and q.came:
				q.charge = 0.0
			if q.charge >= 0:
				q.charge = minf(1, q.charge + dt * 2.2)
				q.cool = minf(q.cool, 0.9) if f.still > 1.0 else q.cool
			if q.cool <= 0 and q.came:
				var camp := f.still > 1.0
				q.cool = s.rng.randf_range(2.0, 3.0) * (0.3 if camp else 1.0)
				q.charge = -1.0
				var d := Sim.Dough.new()
				s.uid += 1
				d.uid = s.uid
				d.own = -2 if q.kind == "dou" else 1
				d.m = (4.5 if not camp else 9.0) * (1.0 if q.kind == "dou" else 0.75)
				d.g = 1.5
				d.pos = q.pos + to * (r + 10)
				d.vel = (f.pos + f.vel * l / 700.0 * 0.6 - q.pos).normalized() * 620
				s._spawn.append(d)
				s.events.append({k = "pea", pos = d.pos, dir = to})
		"pao":
			if q.fuse <= 0 and l < 190:
				q.fuse = 0.95
				s.events.append({k = "fuse", pos = q.pos})
			elif q.fuse > 0:
				q.fuse -= dt
				if q.fuse <= 0:
					boom(s, q)
					return
	if f.air > 0 or l > r + f.r() * 0.92:
		return
	if Ult.rolling(f):
		feed(s, q, 60, to * -1)
		return
	match q.kind:
		"xiao", "gai":
			q.dead = true
			f.vel += to * 220
			s._gain(f, 10.0, -2, q.pos, to)
			s.events.append({k = "bite", b = f.id, pos = q.pos})
		"tang", "gao":
			q.vel = -to * 420
			q.pos -= to * (r + f.r() * 0.92 - l)
			if q.cool <= 0:
				q.cool = 0.8
				f.vel += to * 520
				s._gain(f, 12.0, -2, q.pos, to)


# 馋猫：盯着最满的那盘，坐下就吃。挨了喂先蹦开，喂饱了才走
static func _cat(s: Sim, q: Sim.Mob, dt: float) -> void:
	q.fat = clampf((q.m - q.m0) / (q.limit - q.m0), 0, 1)
	var goal: Sim.Mob = null
	var top := -INF
	for o in s.mobs:
		if o.kind == "ke" and not o.dead:
			var w := o.m * 14 - o.pos.distance_to(q.pos) * 0.4
			if w > top:
				top = w
				goal = o
	if q.m >= q.limit:  # 臭气也能把它熏饱
		pop(s, q)
		return
	q.fuse = 0.0  # >0 就是正在吃
	var want := Vector2.ZERO
	if goal:
		var to := goal.pos - q.pos
		var l := to.length()
		q.aim = to / maxf(l, 1)
		if l > goal.r0 + q.r0 * 0.75:
			want = q.aim.rotated(sin(q.t * 2.6) * 0.35 * float(l > 220))
		elif goal.m > 0 and q.flash <= 0:
			var n := minf(goal.m, 6.0 * dt)
			goal.m -= n
			q.wait = minf(12, q.wait + n)
			q.fuse = 1.0
		elif q.flash <= 0:  # 盘子空了就在那喵喵叫，客人更着急
			goal.wait -= dt * 0.5
			q.fuse = 1.0
	if q.numb <= 0:
		q.vel = q.vel.lerp(want * q.speed * s.pace, 1 - exp(-6 * dt))
	else:
		q.vel *= exp(-3 * dt)
	q.numb = maxf(0, q.numb - dt)
	q.pos += q.vel * dt
	if Rect2(Vector2.ZERO, s.size).grow(-q.r()).has_point(q.pos):
		q.came = true
	elif q.came:
		q.pos = s._wall(q.pos, q.r())
	for b in s.blobs:  # 撞它一下也会吓跑
		if not b.dead and b.air <= 0 and b.pos.distance_to(q.pos) < b.r() + q.r() and q.numb <= 0:
			q.vel = (q.pos - b.pos).normalized() * 700
			q.numb = 0.5


# 爆竹自己炸了
static func boom(s: Sim, q: Sim.Mob) -> void:
	q.dead = true
	s.events.append({k = "boom", pos = q.pos, r = 190.0})
	for b in s.blobs:
		if not b.dead and b.air <= 0 and b.pos.distance_to(q.pos) < 190 + b.r() * 0.5:
			var n := (b.pos - q.pos).normalized()
			b.vel += n * 700
			s._gain(b, 17.0, -2, b.pos - n * b.r(), n)
	for o in s.mobs:
		if o != q and not o.dead and o.kind != "ke" and o.pos.distance_to(q.pos) < 190 + o.r():
			feed(s, o, 30, (o.pos - q.pos).normalized())


# 喂它几克；够胖就爆
static func feed(s: Sim, q: Sim.Mob, g: float, dir: Vector2) -> void:
	if q.dead or q.kind == "ke":
		return
	q.m += g
	q.flash = 1.0
	q.vel += dir * minf(700, g * 260 / q.m0)
	if q.kind == "mao":
		q.numb = 0.45
	if q.m >= q.limit:
		pop(s, q)
	else:
		s.events.append({k = "feed", pos = q.pos, m = g})


static func pop(s: Sim, q: Sim.Mob) -> void:
	if q.dead:
		return
	q.dead = true
	if q.kind == "ying":
		s.events.append({k = "poof", pos = q.pos, fake = true})
		return
	if q.kind == "mao":  # 吃饱了，打着滚走了，偷来的也吐出来
		s.events.append({k = "purr", pos = q.pos})
		var d := s.add_dough(q.pos, 8.0 + q.wait)
		d.vel = (s.size * 0.5 - q.pos).normalized() * 300
		d.age = 0.0
		for b in s.blobs:
			b.heat = minf(1, b.heat + 0.06 * s.heat_k)
		return
	s.combo += 1
	s.combo_t = 1.4
	s.pops += 1
	s.top = maxi(s.top, s.combo)
	s.events.append({k = "pop", pos = q.pos, kind = q.kind, n = s.combo, r = q.r()})
	for b in s.blobs:
		b.heat = minf(1, b.heat + 0.06 * s.heat_k)
	var n := 3 if q.kind == "gao" else 1
	for i in n:
		var d := s.add_dough(
			q.pos + Vector2.from_angle(s.rng.randf() * TAU) * 8 * n, 10.0 if n == 1 else 9.0
		)
		d.vel = Vector2.from_angle(s.rng.randf() * TAU) * 260
		d.age = 0.0
	if q.kind == "gao":
		for i in 3:
			s.newborn.append(["xiao", q.pos + Vector2.from_angle(TAU * i / 3) * 40])
	var reach := 250.0 if q.kind == "pao" else 155.0
	var g := 36.0 if q.kind == "pao" else 15.0
	for o in s.mobs:
		if o == q or o.dead or o.kind in ["ke", "mao"] or o.pos.distance_to(q.pos) > reach + o.r():
			continue
		if o.guard >= 0:  # 护着掌柜的要一个个打，不连着爆
			continue
		# 够胖的过一眨眼也爆，一个接一个才好听
		o.m += g
		o.flash = 1.0
		o.vel += (o.pos - q.pos).normalized() * 320
		if o.m >= o.limit and o.doom <= 0:
			o.doom = 0.09


# 面团撞上小怪。返回真就是面团用完了
static func hit(s: Sim, q: Sim.Mob, d: Sim.Dough) -> bool:
	if q.kind == "ke":
		if q.taste == "picky" and d.g < PICKY and d.z <= 0:  # 没蓄过力的，推回来
			d.vel = (s.size * 0.5 - q.pos).normalized() * 420
			d.hot = false
			d.age = 0.0
			q.flash = 0.6
			s.events.append({k = "refuse", pos = q.pos})
			return false
		s.events.append({k = "plate", pos = q.pos, m = d.m})
		plate(s, q, d.m * 1.1)
		return true
	var dir := d.vel.normalized()
	if (
		q.kind == "gai"
		and d.bounced == 0
		and maxf(d.m, d.all) < 14
		and not d.magic
		and d.way != "lob"  # 从头顶砸下来的，锅盖挡不着
		and q.aim.dot(dir) < -0.45
	):
		d.vel = d.vel.bounce(-dir.rotated(s.rng.randf_range(-0.5, 0.5))) * 0.45
		d.hot = false
		d.age = 0.0
		q.vel += dir * 160
		s.events.append({k = "clang", pos = q.pos + q.aim * q.r()})
		return false
	if q.kind == "ying":
		Shots.done(s, d, q, dir)
		pop(s, q)
		return true
	var need := (q.limit - q.m) / d.g
	# 一炮太大，穿过去接着飞
	if d.m > need + 2.5:
		d.m -= maxf(need, 1.0)
		pop(s, q)
		return false
	if d.look in range(8) and d.m > 3:
		s.events.append({k = "smack", pos = d.pos, look = d.look, m = d.m * d.g})
	Shots.done(s, d, q, dir)
	feed(s, q, d.m * d.g, dir)
	return true


# ---- 上菜 ----
# 往盘子里装
static func plate(s: Sim, q: Sim.Mob, m: float) -> void:
	if q.dead:
		return
	q.m += m
	q.flash = 1.0
	if q.m >= q.limit:
		q.dead = true
		var v: Dictionary = s.serve
		v.done += 2 if q.taste == "big" else 1
		v.run = v.run + 1 if v.run_t > 0 else 1  # 接连上了几道
		v.run_t = RUN
		s.events.append(
			{k = "served", pos = q.pos, n = mini(v.done, v.need), run = v.run, taste = q.taste}
		)
		_tip(s, q)


# 吃饱的客人往场子里回赠一团，喂得越快越有得喂。难伺候的给得多
static func _tip(s: Sim, q: Sim.Mob) -> void:
	var v: Dictionary = s.serve
	for b in s.blobs:
		b.heat = minf(1, b.heat + (0.07 + 0.03 * mini(v.run, 5)) * s.heat_k)
	var to := (s.size * 0.5 - q.pos).normalized()
	for k in 2 if q.taste == "rush" else 1:
		var d := s.add_dough(q.pos + to * 70, 15.0)
		d.vel = to.rotated(s.rng.randf_range(-0.4, 0.4)) * 560
		d.age = 0.0
	if q.taste == "big" and s.dishes.size() < 3:  # 大胃王端一碟谢礼上来
		s.dishes.append(
			{
				id = Sim.DISH[s.rng.randi() % Sim.DISH.size()],
				pos = q.pos + to * 210,
				z = 120.0,
				t = 12.0
			}
		)
	if q.taste == "picky" and v.miss > 0:  # 挑嘴的满意了，把丢的心补回来一颗
		v.miss -= 1
		s.events.append({k = "heart", pos = q.pos})
	if v.run % 3 == 0:  # 连上三道，别的客人看着也高兴，都肯多等一会儿
		for o in s.mobs:
			if o.kind == "ke" and not o.dead:
				o.wait = minf(o.wait0, o.wait + 3.0)


# 客人坐的位子：盘子在桌边，人在桌外
static func slots(s: Sim) -> Array:
	var out := []
	for p in [
		[330, 96],
		[800, 96],
		[1270, 96],
		[330, 804],
		[800, 804],
		[1270, 804],
		[96, 260],
		[96, 640],
		[1504, 260],
		[1504, 640],
	]:
		out.append(s.spot(p[0], p[1]))
	return out


static func _serve(s: Sim, dt: float) -> void:
	var v: Dictionary = s.serve
	v.gap -= dt
	v.run_t -= dt
	if v.cat > 0:
		v.cat_t -= dt
		if v.cat_t <= 0:
			v.cat_t = v.cat * s.rng.randf_range(0.8, 1.2)
			if s.mobs.all(func(q): return q.kind != "mao"):
				var c := spawn(s, "mao", edge(s))
				c.wait = 0.0
				s.events.append({k = "cat", pos = c.pos})
	# 最后几道，客人一起拥上来
	if not v.last and v.need > 5 and v.need - v.done <= 3:
		v.last = true
		v.live += 1
		v.gap = 0.0
		v.every *= 0.5
		s.events.append({k = "lastcall"})
	var here := s.mobs.filter(func(q): return q.kind == "ke")
	for q in here:
		q.wait -= dt * s.pace
		if q.wait <= 0 and not q.dead:  # 等急了：把盘子掀你脸上
			q.dead = true
			v.miss += 1
			s.events.append({k = "angry", pos = q.pos, left = v.hearts - v.miss})
			for b in s.blobs:
				if not b.dead:
					for i in 3:
						var d := Sim.Dough.new()
						s.uid += 1
						d.uid = s.uid
						d.own = -2
						d.m = 5.0
						d.g = 1.6
						d.pos = q.pos
						d.vel = (b.pos - q.pos).normalized().rotated((i - 1) * 0.22) * 640
						s._spawn.append(d)
			if v.miss >= v.hearts and not s.over:
				s.over = true
				s.winner = 1
				s.events.append({k = "fail"})
	if v.done >= v.need and not s.over:
		s.over = true
		s.winner = 0
		s.events.append({k = "clear"})
	if v.gap <= 0 and here.size() < v.live and v.done + here.size() < v.need + 1:
		var free := slots(s).filter(
			func(p):
				return (
					here.all(func(q): return q.pos.distance_to(p) > 60)
					and s.blobs.all(func(b): return b.pos.distance_to(p) > 150)
				)
		)
		if free.size():
			var q := spawn(s, "ke", free[s.rng.randi() % free.size()])
			q.m = 0.0
			q.limit = s.rng.randf_range(v.lo, v.hi)
			q.wait = v.wait
			v.sat += 1
			# 每隔一位来个不一样的，一样只坐一个
			if v.taste.size() and v.sat % 2 == 0:
				var x: String = v.taste[(v.sat / 2 - 1) % v.taste.size()]
				if here.all(func(q): return q.taste != x):
					q.taste = x
			match q.taste:
				"rush":
					q.wait *= 0.6
					q.limit *= 0.75
				"big":
					q.wait *= 1.7
					q.limit *= 2.1
				"picky":
					q.wait *= 1.2
					q.limit = maxf(q.limit, 15.0)
			q.wait0 = q.wait
			q.came = true
			q.cool = 0.0
			q.look = s.rng.randi() % 8
			s.events.append({k = "sit", pos = q.pos, taste = q.taste})
		v.gap = v.every

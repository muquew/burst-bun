class_name Brain
extends RefCounted
# 电脑玩家。跑多快、蓄多久和人一样，不同的是它直接知道场上每样东西在哪。
# skill 0~1：多久想一次、手有多歪、看不看得见飞来的炮、会不会算提前量。1 是最强的一档。
# 每次想的时候分两步：先想好想去哪（_wish），再把十来个方向都往后推半秒，挑最不挨打的走（_step）。

const DIRS := 12
const AHEAD := [0.08, 0.17, 0.27, 0.38, 0.5, 0.64]  # 往后看这么几个时刻
const NEAR_ULT := {takoyaki = 330.0, maqiu = 300.0, tangyuan = 760.0, tuanzi = 820.0}  # 绝活够得着多远

var skill := 0.5
var base := 0.5  # 平时的本事。对面站着不动时会打得更准更狠
var me := 0
var want_c := 0.4
var strafe := 1.0
var flip := 0.0
var err := 0.0
var think := 0.0
var move := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var wait := 0.0
var seen := -1  # 上一块想过要不要接的面团
var take := -1  # 打定主意要接的那块，不躲它
var press := 0.0  # 决定要接了，再等这么久张嘴
var guard := 0.0  # 先闭着嘴等他打过来
var foe_c := -1.0
var ripe := 0.0  # 蓄够了还没松手，在等好时机
var habit := ""  # 只给测试用：强迫电脑用某种死板打法
var trick := [-1, 0.0]  # 测试用的打法记的事：盯着哪一炮、多近才动手


func _init(id: int, s: float, seed_v := 0) -> void:
	me = id
	skill = s
	base = s
	if seed_v:
		rng.seed = seed_v
	else:
		rng.randomize()


func act(s: Sim, dt: float) -> Dictionary:
	var b := s.blobs[me]
	var f := _target(s, b)
	var to := f.pos - b.pos
	var dist := to.length()
	var camp := clampf((f.still - 0.8) / 1.8, 0, 1) if not f.mob() else 0.0
	skill = maxf(base, lerpf(base, minf(0.95, base + 0.3 + base), camp))
	flip -= dt
	think -= dt
	wait -= dt
	guard -= dt
	if s.ball:
		return _kick(s, b, dt)
	if s.rally.size():
		return _volley(s, b, dt)
	var st: Dictionary = b.ch.get("style", {})
	# 他在憋大的，留着嘴接
	if f.charge > 0.45 and foe_c <= 0.45 and rng.randf() < skill * 0.28:
		guard = 0.8
	foe_c = f.charge
	if flip <= 0:
		flip = rng.randf_range(0.5, 1.5)
		strafe = -strafe if rng.randf() < 0.6 else strafe
	if think <= 0:
		think = lerpf(0.3, 0.05, skill)
		err = rng.randfn(0, lerpf(0.3, 0.03, skill))
		move = _step(s, b, _wish(s, b, f, to, dist))
	var lead := _lead(s, b, f)
	var aim := (lead - b.pos).normalized().rotated(err)
	# 青团爱打墙
	if st.has("bank") and int(s.t * 0.7) % 2 == 0 and s.lid <= 0:
		aim = _bank(s, b, lead).rotated(err * 0.5)
	var hold := b.charge >= 0
	# 只有存心去接才算接，不让电脑瞎猫碰上死耗子
	var urgent := b.over > 0
	var bite := false
	var tuck := false
	if hold and not urgent and s.can_tuck(b):  # 正蓄着，大炮来了：收回来接
		if press > 0:
			press -= dt
			tuck = press <= 0
		else:
			var d := _incoming(s, b)
			if d and d.m > 9 and d.uid != seen:
				seen = d.uid
				if habit != "notuck" and rng.randf() < skill * (0.9 if d.gold else 0.45):
					take = d.uid
					press = maxf(
						0.001, _eta(b, d) - b.window * 0.5 + rng.randfn(0, lerpf(0.13, 0.04, skill))
					)
	elif hold:
		press = 0.0
	if not hold and b.cool <= 0 and b.idle >= Sim.REST:
		if press > 0:
			press -= dt
			if press <= 0:
				hold = true
				bite = true
				want_c = maxf(want_c, 0.8)
		else:
			var d := _incoming(s, b)
			if d and d.m > 7 and d.uid != seen:  # 小块不值得，挨了也不胖
				seen = d.uid
				if rng.randf() < skill * (1.3 if d.gold else 0.75):
					take = d.uid
					press = maxf(
						0.001,
						_eta(b, d) - b.window * 0.5 + rng.randfn(0, lerpf(0.12, 0.035, skill))
					)
	if not hold and b.cool <= 0 and wait <= 0 and press <= 0 and (guard <= 0 or urgent):
		if b.m > Sim.MINM + 6 and (urgent or _worth(s, b, f, dist)):
			hold = true
			want_c = _load(s, b, f, dist, camp)
	elif hold and press <= 0 and not tuck:
		if urgent:
			want_c = minf(want_c, 0.75 if b.over < 0.7 else 0.0)
		elif f.over > 0 and rng.randf() < skill:  # 他撑过头了，随便挨一下就爆，别憋了
			want_c = 0.0
		if b.charge >= want_c:
			ripe += dt
			if urgent or _ready(s, b, f, lead, dist) or ripe > lerpf(0.15, 0.7, skill):
				hold = false
		if not hold:
			ripe = 0.0
			wait = lerpf(0.9, 0.04, skill) * rng.randf_range(0.5, 1.3) * (0.3 if urgent else 1.0)
	match habit:
		"nocatch":
			bite = false
			tuck = false
		"spam":
			hold = b.charge < 0 and b.cool <= 0
		"full":
			hold = b.charge < 1.0
		"mid":
			hold = b.charge < 0.5
		"plain", "rough", "close":  # 像一般人那样玩：站中间距离，自动瞄准，每炮都蓄满，不接炮。rough 是自己瞄，手不准；close 是贴上去打
			var speed := Sim.SHOT_V * (1.12 - 0.36 * maxf(b.charge, 0))
			aim = (f.pos + f.vel * dist / speed * 0.55 - b.pos).normalized()
			if habit != "plain":
				aim = aim.rotated(err)
			hold = b.charge < 1.0 if b.over <= 0 else b.charge < 0.3
			bite = false
			tuck = false
		"hide":
			hold = false
			move = (Vector2(90, 90) - b.pos).limit_length(1.0)
		"noeat":
			pass
		"parry", "lure":  # 从来不先开炮，专等着接他的。lure 是憋着等，再收炮接。手不会那么准，也有看漏的
			var d := _incoming(s, b)
			if d and d.uid != trick[0]:
				trick = [d.uid, b.window * 0.5 + rng.randfn(0, 0.05) if rng.randf() < 0.8 else -1.0]
			var now: bool = d != null and _eta(b, d) < trick[1]
			hold = b.charge >= 0 and not b.caught or now
			bite = now
			if habit == "lure":
				hold = not b.caught and not b.tucked
				tuck = hold and now
		"mash":  # 一蓄就收，嘴一张一合碰运气
			hold = not b.caught and not b.tucked
			tuck = hold
	return {move = move, aim = aim, hold = hold, mum = not bite, tuck = tuck}


# ---- 打谁、什么时候打 ----
func _target(s: Sim, b: Sim.Blob) -> Sim.Blob:
	return s.foe(b) if s.serve.is_empty() else _guest(s, b)


# 上菜时先顾快等不及的，再顾近的；小怪贴脸了先打小怪，馋猫在吃也得管
func _guest(s: Sim, b: Sim.Blob) -> Sim.Blob:
	var best: Sim.Blob = s.ghost
	var low := INF
	for q in s.mobs:
		if q.dead:
			continue
		var l := q.pos.distance_to(b.pos)
		var c := l * 0.5 + q.wait * 45.0 - q.m * 14.0 if q.kind == "ke" else l * 1.6
		if q.kind == "mao":
			c = l * 0.7 + (0.0 if q.fuse > 0 else 500.0)
		if c < low:
			low = c
			best = q
	return best


# 瞄他等会儿会在的地方。本事越大越按炮飞过去的时间算，还扣掉自己跑动带歪的
func _lead(s: Sim, b: Sim.Blob, f: Sim.Blob) -> Vector2:
	var v := (
		Sim.SHOT_V
		* (1.12 - 0.36 * maxf(b.charge, 0))
		* b.shot_v
		* (1.3 if b.caught else 1.0)
		* (0.94 if b.ch.shot == "heavy" else 1.0)
	)
	var k := lerpf(0, 1.0, minf(1, skill * 1.15))
	var p := f.pos
	var t := 0.0
	for i in 3:
		t = maxf(0, p.distance_to(b.pos) - b.r() - f.r() * 0.5) / v
		p = f.pos + f.vel * t * k
	if not f.mob():
		p = s._wall(p, f.r() * 0.8)
	return p - b.vel * 0.15 * t * k


# 这会儿该不该开炮。玩法不同，算盘不一样
func _worth(s: Sim, b: Sim.Blob, f: Sim.Blob, dist: float) -> bool:
	if b.heat >= 1 or f.over > 0 or b.caught:
		return true
	if s.scale.size():  # 开炮自己变轻、他变重，秤就往他那边沉。所以要么快撑爆他，要么自己太胖
		if f.fat > lerpf(0.42, 0.55, skill) or b.fat > 0.72 or f.dead:
			return not f.dead
		return rng.randf() < 0.02 + 0.05 * (1 - skill)
	if s.bomb.size():
		return s.bomb.on == me or dist < 520 or rng.randf() < 0.05
	# 没肉了先去捡，捡够了再打
	if b.m < 44 and skill > 0.3 and not f.mob() and _food(s, b) != Vector2.INF:
		return rng.randf() < 0.05
	return not f.dead


# 这一炮蓄多少。胖就憋大炮，瘦就省着打
func _load(s: Sim, b: Sim.Blob, f: Sim.Blob, dist: float, camp: float) -> float:
	var st: Dictionary = b.ch.get("style", {})
	# 火候到了，憋到底放绝活
	if b.heat >= 1 and rng.randf() < 0.12 + skill * 0.9:
		return 1.0
	if s.bomb.size() and s.bomb.on == me:  # 要的是打中，不是打疼
		return rng.randf_range(0.0, 0.3)
	if f.mob() and f.kind == "ke" and f.taste == "picky":
		return rng.randf_range(0.5, 0.75)
	if not f.mob() and f.fat > 0.55 and rng.randf() < skill:
		return _enough(b, f)
	var c := (
		rng.randf_range(0.05, 0.5)
		+ b.fat * 0.5
		+ (0.25 if f.fat > 0.6 else 0.0)
		+ 0.35 * camp
		+ float(st.get("big", 0.0))
	)
	if not f.mob():
		# 蓄得越满越划算，会打的多憋一会儿；离得远就早点松手，大炮飞得慢
		c += skill * 0.45 - clampf((dist - 560) / 900, 0, 0.35) * skill
		if s.lid > 0:  # 滚锅里越重的炮顶得越远
			c += 0.25
	return clampf(c, 0.03, 1.0)


# 他快满了：刚好够撑过头的那么一炮，后面补一下就爆
func _enough(b: Sim.Blob, f: Sim.Blob) -> float:
	for i in 11:
		var x := i * 0.1
		var m := b.m * lerpf(0.055, 0.235, x)
		if m * lerpf(Sim.GAIN_TAP, Sim.GAIN_FULL, x) * f.gain > f.limit - f.m:
			return minf(1, x + 0.05)
	return 0.0 if f.over > 0 else 1.0


# 蓄够了，这一下能不能中
func _ready(s: Sim, b: Sim.Blob, f: Sim.Blob, lead: Vector2, dist: float) -> bool:
	var st: Dictionary = b.ch.get("style", {})
	if b.charge >= 1 and b.heat >= 1:
		return dist < NEAR_ULT.get(b.ch.id, 9999.0) and f.air <= 0 or skill < 0.2
	if not st.has("bank") and not _clear(s, b.pos, lead):
		return false
	if f.air > 0:
		return false
	if f.mob() or skill < 0.35:
		return true
	if s.lid > 0:  # 从里往外推，才掉得下去
		var out := (f.pos - s.size * 0.5) / s.lid
		return out.dot((f.pos - b.pos).normalized()) > 0.15 or ripe > 0.35
	# 近、正蓄力、被麻住、贴着墙：都躲不开
	var wall := minf(minf(f.pos.x, s.size.x - f.pos.x), minf(f.pos.y, s.size.y - f.pos.y))
	# 刚收了个空的，接不了也打不了
	var sit := f.tucked and f.gape <= 0
	return (
		sit
		or dist < 460
		or f.charge > 0.2
		or f.numb > 0
		or wall < f.r() + 60
		or f.vel.length() < 140
	)


static func _eta(b: Sim.Blob, d: Sim.Dough) -> float:
	return maxf(0, (b.pos.distance_to(d.pos) - b.r() - d.r() * 0.55) / maxf(d.vel.length(), 1))


# 正朝我飞来、马上就到的那块。画面上的提示圈也用它
static func _incoming(s: Sim, b: Sim.Blob, within := 0.3) -> Sim.Dough:
	var best: Sim.Dough = null
	var at := within
	for d in s.doughs:
		if not d.hot or d.own == b.id or d.z > 0 or s.coop and d.own >= 0:
			continue
		var q := b.pos - d.pos
		var sp := d.vel.length()
		if sp < 200 or q.dot(d.vel) <= 0 or absf(q.cross(d.vel / sp)) > b.r() + d.r() * 0.4:
			continue
		var e := _eta(b, d)
		if e < at:
			at = e
			best = d
	return best


func _clear(s: Sim, a: Vector2, b: Vector2) -> bool:
	for p in s.posts:
		if Geometry2D.get_closest_point_to_segment(p.pos, a, b).distance_to(p.pos) < p.r + 14:
			return false
	return true


# ---- 往哪走 ----
# 最划算的一块面团在哪，没有就是 INF
func _food(s: Sim, b: Sim.Blob) -> Vector2:
	var best := Vector2.INF
	var top := 0.0
	for d in s.doughs:
		if d.hot or d.z > 260:
			continue
		# 滚锅时锅盖边上的捡不得
		if s.lid > 0 and d.pos.distance_to(s.size * 0.5) > s.lid * 0.85:
			continue
		var w := (d.m + 3) / (d.pos.distance_to(b.pos) + 90)
		if w > top:
			top = w
			best = d.pos
	return best


# 不管挨不挨打，先想好想去哪
func _wish(s: Sim, b: Sim.Blob, f: Sim.Blob, to: Vector2, dist: float) -> Vector2:
	var n := to / maxf(dist, 1)
	var v := Vector2(-n.y, n.x) * strafe * 0.75
	var st: Dictionary = b.ch.get("style", {})
	var like := (
		lerpf(420.0, 500.0, skill)
		+ b.fat * 160.0
		- f.fat * 130.0 * skill
		+ (
			-240.0
			if habit == "close"
			else 0.0 if habit in ["plain", "rough"] else float(st.get("near", 0.0))
		)
	)
	var thin := b.m < 55.0 + float(st.get("eat", 0.0)) + 14 * skill
	var full := b.fat > 0.3
	if s.bomb.size():
		like = 60.0 if s.bomb.on == me else 760.0
	elif s.lid > 0:
		like = 260.0
		thin = b.m < 105
	elif s.scale.size():
		thin = b.fat < 0.62
		full = b.fat > 0.8
		like = 560.0
	# 绝活要贴近了放的，满了就凑上去
	if b.heat >= 1 and skill > 0.3:
		like = minf(like, NEAR_ULT.get(b.ch.id, like) * 0.8)
	v += n * clampf((dist - like) / 180.0, -1, 1) * (1.6 if s.bomb.size() else 1.0)
	if thin:
		var at := _food(s, b)
		if at != Vector2.INF:
			var w := at - b.pos
			if b.m < 44:  # 没肉可打了，别的先放一放，不然几头一拉就站住不动
				v *= 0.3
			v += w.normalized() * (1.8 if s.scale.size() or w.length() < 260 else 1.0)
	for z in s.zones:
		var q: Vector2 = b.pos - z.pos
		if z.own != me and q.length() < z.r + b.r():
			v += q.normalized() * 2.6 * (0.3 + skill)
	for q in s.dishes:
		var w: Vector2 = q.pos - b.pos
		if q.z <= 0 and w.length() < 460:
			v += w.normalized() * 1.3 * skill
	# 他跳起来了，快躲开落点
	if f.air > 0:
		var w := b.pos - f.land
		if w.length() < 330:
			v += w.normalized() * 2.4 * skill
	if Ult.rolling(f):
		v += (b.pos - f.pos).normalized().rotated(0.9 * strafe) * 1.6 * skill
	for q in s.mobs:
		if q.kind in ["ke", "mao"] or me == 1 and not s.coop:
			continue
		var w := b.pos - q.pos
		var l := w.length() - q.r() - b.r()
		if l < 130:
			v += w.normalized() * (1 - l / 130) * 2.2 * (0.3 + skill)
	for d in s.doughs:
		if d.hot:
			continue
		var q := d.pos - b.pos
		var l := maxf(q.length() - b.r(), 1.0)
		if d.z > 0:
			if d.z < 420 and l < 90 and not thin:
				v -= q.normalized() * 1.6 * skill
		elif full and l < 90:
			v -= q.normalized() * (1.0 - l / 90.0) * 2.0 * skill * b.fat
	if s.raged and me == 0:
		v += Fury.dodge(s, b, skill)
	for p in s.posts:
		var q: Vector2 = b.pos - p.pos
		var l: float = q.length() - p.r - b.r()
		if l < 60:
			v += q.normalized() * 1.2
		# 他憋着大炮，就近躲到酒坛子后面
		if f.charge > 0.5 and skill > 0.35 and p.k < 1:
			var back: Vector2 = p.pos + (p.pos - f.pos).normalized() * (p.r + b.r() + 16)
			if back.distance_to(b.pos) < 240:
				v += (back - b.pos) / 60 * skill
	for p in s.vents:
		var q: Vector2 = b.pos - p.pos
		if p.t < 1.0 and q.length() < 190:
			v += q.normalized() * 2.0 * skill
	if s.lid > 0:  # 离边远点，越靠外越急着往里走
		var q := s.size * 0.5 - b.pos
		var k := q.length() / s.lid
		v += q.normalized() * maxf(0, k - 0.35) * lerpf(2.0, 6.0, skill)
		# 气孔响了，从中间让开
		if s.puff.t < Games.PUFF_WARN and q.length() < s.puff.r + b.r() * 0.5 + 24:
			v -= q.normalized() * lerpf(1.0, 5.0, skill)
	var e := b.r() + 110
	v += (
		Vector2(
			clampf((e - b.pos.x) / 110, 0, 1) - clampf((b.pos.x - s.size.x + e) / 110, 0, 1),
			clampf((e - b.pos.y) / 110, 0, 1) - clampf((b.pos.y - s.size.y + e) / 110, 0, 1)
		)
		* 1.7
	)
	return v.limit_length(1.0)


# 把每个方向都往后推半秒，看会不会撞上飞着的炮，挑又近心意又不挨打的
func _step(s: Sim, b: Sim.Blob, wish: Vector2) -> Vector2:
	var hot := []  # [位置, 速度, 碰到算多近, 挨一下多疼]
	var ache := 6.0 if b.over > 0 else 1.0 + b.fat
	for d in s.doughs:
		if not d.hot or d.own == me or d.z > 0 or d.uid == take and press > 0:
			continue
		if s.coop and d.own >= 0:
			continue
		var q := b.pos - d.pos
		if q.length_squared() > 640000 or q.dot(d.vel) < 0:
			continue
		# 有的炮就是没看见；看见了也要愣一下
		if d.age < lerpf(0.24, 0.03, skill) or absi(hash(d.uid * 31 + me)) % 100 > 15 + 85 * skill:
			continue
		hot.append([d.pos, d.vel, b.r() + d.r() + 16, clampf(d.m * d.g / 16, 0.25, 2.5) * ache])
		if hot.size() >= 5:
			break
	if hot.is_empty() and s.lid <= 0:
		return wish
	var g := s.grip_of(b)
	var top := s.top_speed(b)
	var a := []  # 惯性带着走多远、使劲能走多远
	for t in AHEAD:
		var x := (1 - exp(-g * t)) / g
		a.append([t, x, (t - x) * top])
	var best := wish
	var most := -INF
	for i in DIRS + 2:
		var dir := (
			wish if i == DIRS else Vector2.ZERO if i > DIRS else Vector2.from_angle(TAU * i / DIRS)
		)
		var sum := dir.dot(wish) + dir.dot(move) * 0.12
		if s.lid > 0:  # 往这边走到下回想主意，再刹车，要是刹不住会滑下去就不能走
			var p: Vector2 = b.pos + b.vel / g + dir * top * (0.08 + lerpf(0.3, 0.05, skill))
			sum -= maxf(0, p.distance_to(s.size * 0.5) - s.lid + 60) / 30 * skill
		for h in hot:
			for k in a:
				var p: Vector2 = s._wall(b.pos + b.vel * k[1] + dir * k[2], b.r())
				var l: float = p.distance_to(h[0] + h[1] * k[0])
				if l < h[2]:
					sum -= (
						h[3]
						* (2.2 - k[0] * 1.6)
						* (0.4 + 0.6 * (1 - l / h[2]))
						* (0.5 + skill * 1.6)
					)
					break
		if sum > most:
			most = sum
			best = dir
	return best


# 借一次墙：把目标照到墙那边去瞄
func _bank(s: Sim, b: Sim.Blob, at: Vector2) -> Vector2:
	var a := (
		Vector2(at.x, -at.y) if b.pos.y < s.size.y * 0.5 else Vector2(at.x, s.size.y * 2 - at.y)
	)
	if s.portrait:
		a = Vector2(-at.x, at.y) if b.pos.x < s.size.x * 0.5 else Vector2(s.size.x * 2 - at.x, at.y)
	return (a - b.pos).normalized()


# 打来回：先算好面团会飞到哪，跑过去等着，到嘴边那一下张嘴。飞得越快，手越容易不准。
# trick 记着这一块：[编号, 离多近张嘴, 跑偏多少, 要不要蓄着等]
func _volley(s: Sim, b: Sim.Blob, dt: float) -> Dictionary:
	var out := {move = Vector2.ZERO, aim = Vector2.ZERO, hold = false, mum = true, tuck = false}
	var here := Rally.flat(s, b.pos)
	var home := Vector2(330 if me == 0 else 1270, 450)
	var to := home
	var q := s.rally
	if q.on == me:  # 含着呢，挑个空当还回去
		if wait <= 0:
			wait = rng.randf_range(0.12, lerpf(0.8, 0.35, skill))
			var f := Rally.flat(s, s.blobs[1 - me].pos)
			var far := 130.0 if f.y > 450 else 770.0
			var y := far if rng.randf() < 0.25 + skill * 0.65 else rng.randf_range(100, 800)
			if rng.randf() < 0.2:  # 借一下墙
				y = -y if y < 450 else 1800 - y
			strafe = y
		wait -= dt
		out.hold = wait > 0.02
		var goal := s.gate(1540 if me == 0 else 60, strafe)
		out.aim = goal - b.pos
	else:
		wait = 0.0
	for d in s.doughs:
		if d.own == me:
			continue
		if d.uid != trick[0]:
			var k := pow(q.v * q.fast / Rally.V0, 1.3)
			trick = [
				d.uid,
				b.window * 0.5 + rng.randfn(0, lerpf(0.085, 0.019, skill) * k),
				rng.randfn(0, lerpf(52, 12, skill)),
				rng.randf() < skill * 0.5
			]
		to = Vector2(home.x, Rally.reach(s, d, here.x) + trick[2])
		var eta := _eta(b, d)
		var near := absf(to.y - here.y) < 60
		var go: bool = eta < trick[1]
		if b.tucked or b.gape > 0:
			out.hold = true
		elif b.charge >= 0:
			out.hold = true
			out.tuck = go
		elif trick[3] and near and eta > 0.4:
			out.hold = true
		elif go:
			out.hold = true
			out.mum = false
	var w := (to - here) / 45.0
	out.move = (s.gate(800 + w.x, 450 + w.y) - s.gate(800, 450)).limit_length(1.0)
	return out


# 抢丸子：绕到丸子后面，挑一个能把它送进碗的角度打。
# 炮打在丸子上，丸子就顺着炮的方向走，所以瞄偏一点能修正原来的跑动
func _kick(s: Sim, b: Sim.Blob, dt: float) -> Dictionary:
	var o := s.ball
	var goal := s.gate(1640 if me == 0 else -40, 450)
	var mine := s.gate(-40 if me == 0 else 1640, 450)
	var f := s.foe(b)
	var dist := o.pos.distance_to(b.pos)
	var ball := o.pos + o.vel * dist / 1000.0 * skill
	var danger := ball.distance_to(mine)
	if think <= 0:
		think = lerpf(0.28, 0.05, skill)
		err = rng.randfn(0, lerpf(0.24, 0.02, skill))
		move = _chase(s, b, ball, goal, mine) * clampf(0.6 + skill * 0.6, 0, 1)
	var hold := b.charge >= 0
	var plan := _boot(s, b, ball, goal, mine, want_c if hold else 0.5)
	var aim := (ball - b.pos).normalized().rotated(plan.x)
	var good := plan.y > 0
	# 踢不出好球就喂他，把他喂爆了，这一会儿就没人守了
	var feed := not good and danger > 420 and not f.dead and f.pos.distance_to(b.pos) < 760
	if feed or f.fat > 0.75 and not f.dead and danger > 420:
		aim = (_lead(s, b, f) - b.pos).normalized()
	aim = aim.rotated(err)
	if not hold and b.cool <= 0 and wait <= 0 and b.m > Sim.MINM + 6:
		if good or feed or rng.randf() > skill * 1.6:  # 手生的不管好坏都打
			hold = true
			want_c = clampf(rng.randf_range(0.1, 0.55) + b.fat * 0.5, 0.05, 1)
			if b.heat >= 1 and rng.randf() < skill:
				want_c = 1.0
			elif plan.y >= 2 and rng.randf() < skill:
				want_c = maxf(want_c, 0.6)
	elif hold and b.charge >= (minf(want_c, 0.6) if b.over > 0 else want_c):
		ripe += dt
		if good or feed or b.over > 0 or ripe > lerpf(0.0, 0.5, skill):
			hold = false
			ripe = 0.0
			wait = lerpf(1.2, 0.02, sqrt(skill)) * rng.randf_range(0.5, 1.3)
	return {move = move, aim = aim, hold = hold, mum = true}


# 往哪跑：丸子的后头。快进我的碗了就挡在中间，没肉了先捡
func _chase(s: Sim, b: Sim.Blob, ball: Vector2, goal: Vector2, mine: Vector2) -> Vector2:
	var r := s.ball.r + b.r()
	var go := (goal - ball).normalized()
	var to := ball - b.pos
	var side := to.normalized().dot(go)
	var at := ball - go * (r + lerpf(60, 110, skill))
	if side < 0.2:  # 在前面就绕过去，别一头撞上把它往回顶
		at += go.orthogonal() * (1 if to.cross(go) > 0 else -1) * -(r + 70)
	if ball.distance_to(mine) < 520 and side < 0.5:
		at = ball.lerp(mine, 0.35)
	var v := (at - b.pos) / 90.0
	if b.m < 60:
		var best := 420.0
		for d in s.doughs:
			if not d.hot and d.z <= 0 and d.pos.distance_to(b.pos) < best:
				best = d.pos.distance_to(b.pos)
				v = (d.pos - b.pos).normalized()
	for q in s.dishes:
		if q.z <= 0 and q.pos.distance_to(b.pos) < 300:
			v = (q.pos - b.pos).normalized()
	return v.limit_length(1)


# 试几个角度。返回 (偏多少, 有多好)：2 以上是能进的，大于 0 是往前走的，不到 0 就是帮倒忙
func _boot(s: Sim, b: Sim.Blob, ball: Vector2, goal: Vector2, mine: Vector2, c: float) -> Vector2:
	var to := ball - b.pos
	var wide := asin(clampf(s.ball.r * 0.75 / maxf(to.length(), 1), 0, 1))
	var push := Sim.SHOT_V * (1.12 - 0.36 * c) * (b.m * lerpf(0.055, 0.235, c)) / 17.0
	var line := (goal - mine).normalized()
	var best := Vector2(0, -9)
	var n := 1 if skill < 0.2 else 5
	for i in n:
		var off := 0.0 if n == 1 else wide * (i - 2) * 0.5
		var v: Vector2 = (
			s.ball.vel * exp(-0.6 * to.length() / 1000.0) + to.normalized().rotated(off) * push
		)
		var go := v.normalized()
		var fwd := go.dot(line)
		var score := fwd - absf(off) * 0.1
		if ball.distance_to(mine) < 520:  # 家门口，能离远点就行
			score = maxf(score, go.dot((ball - mine).normalized()) - 0.25)
		if fwd > 0.05:
			var hit := ball + go * ((goal - ball).dot(line) / fwd)
			var miss := absf((hit - goal).cross(line))
			if miss < s.mouth - s.ball.r * 0.6:
				score += 2.0 - miss / s.mouth * 0.5
		if score > best.y:
			best = Vector2(off, score)
	return best - Vector2(0, 0.15)

class_name Brain
extends RefCounted
# 电脑玩家。skill 0~1：反应、准头、会不会躲、懂不懂该胖还是该瘦。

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
var press := 0.0  # 决定要接了，再等这么久张嘴
var guard := 0.0  # 先闭着嘴等他打过来
var foe_c := -1.0
var lazy := false  # 教学里的木头人
var habit := ""  # 只给测试用：强迫电脑用某种死板打法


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
	var f := s.foe(b) if s.serve.is_empty() else _guest(s, b)
	var to := f.pos - b.pos
	var dist := to.length()
	var camp := clampf((f.still - 0.8) / 1.8, 0, 1) if not f.mob() else 0.0
	skill = lerpf(base, minf(0.95, base + 0.3 + base), camp)
	flip -= dt
	think -= dt
	wait -= dt
	guard -= dt
	if s.ball:
		return _kick(s, b)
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
		err = rng.randfn(0, lerpf(0.3, 0.035, skill))
		move = _steer(s, b, f, to, dist)
	var lead := (
		f.pos
		+ f.vel * (dist / (Sim.SHOT_V * (1.12 - 0.36 * maxf(b.charge, 0)))) * lerpf(0, 0.95, skill)
	)
	var aim := (lead - b.pos).normalized().rotated(err)
	# 青团爱打墙
	if st.has("bank") and int(s.t * 0.7) % 2 == 0:
		aim = _bank(s, b, lead).rotated(err * 0.5)
	var hold := b.charge >= 0
	# 只有存心去接才算接，不让电脑瞎猫碰上死耗子
	var urgent := b.over > 0
	var bite := false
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
				if rng.randf() < skill * 0.8:
					press = maxf(
						0.001,
						_eta(b, d) - b.window * 0.5 + rng.randfn(0, lerpf(0.12, 0.035, skill))
					)
	if not hold and b.cool <= 0 and wait <= 0 and press <= 0 and (guard <= 0 or urgent):
		if b.m > Sim.MINM + 6:
			hold = true
			# 胖就憋大炮，瘦就省着打
			want_c = clampf(
				(
					rng.randf_range(0.05, 0.5)
					+ b.fat * 0.5
					+ (0.25 if f.fat > 0.6 else 0.0)
					+ 0.35 * camp
					+ float(st.get("big", 0.0))
				),
				0.03,
				1.0
			)
			# 火候到了，憋到底放绝活
			if b.heat >= 1 and rng.randf() < 0.12 + skill * 0.9:
				want_c = 1.0
	elif hold:
		var clear := _clear(s, b.pos, lead) or b.heat >= 1 or st.has("bank")
		if urgent:
			want_c = minf(want_c, 0.75 if b.over < 0.7 else 0.0)
		if b.charge >= want_c and (clear or urgent or b.charge >= 1.0 and rng.randf() < dt * 3):
			hold = false
			wait = lerpf(0.9, 0.04, skill) * rng.randf_range(0.5, 1.3) * (0.3 if urgent else 1.0)
	match habit:
		"nocatch":
			bite = false
		"spam":
			hold = b.charge < 0 and b.cool <= 0
		"full":
			hold = b.charge < 1.0
		"mid":
			hold = b.charge < 0.5
		"hide":
			hold = false
			move = (Vector2(90, 90) - b.pos).limit_length(1.0)
		"noeat":
			pass
	return {move = move, aim = aim, hold = hold, mum = not bite}


# 上菜时先顾快等不及的，再顾近的；小怪贴脸了先打小怪
func _guest(s: Sim, b: Sim.Blob) -> Sim.Blob:
	var best: Sim.Blob = s.ghost
	var low := INF
	for q in s.mobs:
		if q.dead:
			continue
		var l := q.pos.distance_to(b.pos)
		var c := l * 0.5 + q.wait * 45.0 - q.m * 14.0 if q.kind == "ke" else l * 1.6
		if c < low:
			low = c
			best = q
	return best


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


func _steer(s: Sim, b: Sim.Blob, f: Sim.Blob, to: Vector2, dist: float) -> Vector2:
	var n := to / maxf(dist, 1)
	var v := Vector2(-n.y, n.x) * strafe * 0.75
	var st: Dictionary = b.ch.get("style", {})
	var like := (
		lerpf(420.0, 520.0, skill)
		+ b.fat * 160.0
		- f.fat * 130.0 * skill
		+ float(st.get("near", 0.0))
	)
	v += n * clampf((dist - like) / 180.0, -1, 1)
	var thin := b.m < 55.0 + float(st.get("eat", 0.0))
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
		if q.kind != "ke" and me == 0 or s.coop:
			var w := b.pos - q.pos
			var l := w.length() - q.r() - b.r()
			if l < 130 and not q.kind == "ke":
				v += w.normalized() * (1 - l / 130) * 2.2 * (0.3 + skill)
	for d in s.doughs:
		var q := d.pos - b.pos
		var l := maxf(q.length() - b.r(), 1.0)
		if d.hot and d.own != me:
			var sp := d.vel.length()
			var dir := d.vel / maxf(sp, 1)
			var along := -q.dot(dir)
			if along > 0 and along < 700:
				var miss := q + dir * along
				var need := b.r() + d.r() + 26
				if miss.length() < need and rng.randf() < 0.15 + skill * 0.85:
					var side := (
						-miss.normalized() if miss.length() > 4 else Vector2(-dir.y, dir.x) * strafe
					)
					v += side * 3.2 * skill
		elif not d.hot:
			if d.z > 0:
				if d.z < 420 and l < 90:
					v -= q.normalized() * 1.6 * skill
			elif thin and l < 480:
				v += q.normalized() * (1.5 if l < 240 else 0.8)
			elif b.fat > 0.3 and l < 90:
				v -= q.normalized() * (1.0 - l / 90.0) * 2.0 * skill * b.fat
	if s.raged and me == 0:
		v += Fury.dodge(s, b, skill)
	for p in s.posts:
		var q: Vector2 = b.pos - p.pos
		var l: float = q.length() - p.r - b.r()
		if l < 60:
			v += q.normalized() * 1.2
	for p in s.vents:
		var q: Vector2 = b.pos - p.pos
		if p.t < 1.0 and q.length() < 190:
			v += q.normalized() * 2.0 * skill
	var e := b.r() + 110
	v += (
		Vector2(
			clampf((e - b.pos.x) / 110, 0, 1) - clampf((b.pos.x - s.size.x + e) / 110, 0, 1),
			clampf((e - b.pos.y) / 110, 0, 1) - clampf((b.pos.y - s.size.y + e) / 110, 0, 1)
		)
		* 1.7
	)
	return v.limit_length(1.0)


# 借一次墙：把目标照到墙那边去瞄
func _bank(s: Sim, b: Sim.Blob, at: Vector2) -> Vector2:
	var a := (
		Vector2(at.x, -at.y) if b.pos.y < s.size.y * 0.5 else Vector2(at.x, s.size.y * 2 - at.y)
	)
	if s.portrait:
		a = Vector2(-at.x, at.y) if b.pos.x < s.size.x * 0.5 else Vector2(s.size.x * 2 - at.x, at.y)
	return (a - b.pos).normalized()


# 抢丸子：绕到丸子后面，朝他的碗顶
func _kick(s: Sim, b: Sim.Blob) -> Dictionary:
	var o := s.ball
	var goal := s.gate(1640 if me == 0 else -40, 450)
	var mine := s.gate(-40 if me == 0 else 1640, 450)
	var f := s.foe(b)
	# 1 是正在丸子后面
	var go := (goal - o.pos).normalized()
	var to := o.pos - b.pos
	var dist := to.length()
	var side := to.normalized().dot(go)
	if think <= 0:
		think = lerpf(0.28, 0.05, skill)
		err = rng.randfn(0, lerpf(0.26, 0.04, skill))
		var at := o.pos - go * (o.r + b.r() + lerpf(60, 130, skill))
		# 在前面就绕过去
		if side < 0.2:
			at += go.orthogonal() * (1 if to.cross(go) > 0 else -1) * -(o.r + b.r() + 70)
		if o.pos.distance_to(mine) < 520:
			at = o.pos.lerp(mine, 0.35)
		var v := (at - b.pos) / 90.0
		if b.m < 60:  # 没肉了先捡
			var best := 420.0
			for d in s.doughs:
				if not d.hot and d.z <= 0 and d.pos.distance_to(b.pos) < best:
					best = d.pos.distance_to(b.pos)
					v = (d.pos - b.pos).normalized()
		for q in s.dishes:
			if q.z <= 0 and q.pos.distance_to(b.pos) < 300:
				v = (q.pos - b.pos).normalized()
		move = v.limit_length(1) * clampf(0.55 + skill * 1.1, 0, 1)
	var aim := (o.pos + o.vel * dist / 1000.0 * skill - b.pos).normalized().rotated(err)
	var hold := b.charge >= 0
	var far := side < 0.1 and o.pos.distance_to(mine) > 420
	if far or f.fat > 0.75 and not f.dead:
		var lead: Vector2 = f.pos + f.vel * f.pos.distance_to(b.pos) / 1000.0 * skill - b.pos
		aim = lead.normalized().rotated(err)
	if not hold and b.cool <= 0 and wait <= 0 and b.m > Sim.MINM + 6:
		hold = true
		want_c = (
			1.0
			if b.heat >= 1 and rng.randf() < skill
			else clampf(rng.randf_range(0.1, 0.55) + b.fat * 0.5, 0.05, 1)
		)
	elif hold and b.charge >= (minf(want_c, 0.6) if b.over > 0 else want_c):
		hold = false
		wait = lerpf(0.8, 0.05, skill) * rng.randf_range(0.5, 1.3)
	return {move = move, aim = aim, hold = hold, mum = true}

class_name Shots
# 八个点心的炮。肉还是自己身上的肉，不一样的是怎么飞、到头了怎么样：
# plain 直直的，快一点  curl 边跑边打会拐弯  splash 又大又慢，到头溅一圈汤把人推开  triple 一炮三颗
# bounce 能弹三次，越弹越撑人  seed 打中、撞墙都崩芝麻  snow 一路粘上地上的面团  lob 高高抛过去，砸在他站的地方
# 接住的金炮再还回去，谁打都是直的。只管规则，画面在 stage.gd。

const V := {plain = 1.03, triple = 1.07, splash = 0.86, snow = 0.96}  # 飞得快慢，没写的是 1
const BIG := {splash = 1.12}  # 花的肉多几成
const BEND := 0.7  # 跑满速时，炮往旁边偏出去多少再拐回来
const NEAR := 0.42  # 瞄的方向偏这么多以内，算是瞄着他
const REACH := Vector2(130, 1050)  # 抛最近、最远
const QUAKE := 62.0  # 寿桃砸空了，离落点这么近的也震一下
const SOUP := 95.0  # 溅开多大，炮越重越大
const GRAIN := 1.1  # 一粒芝麻多重
const LUMP := 34.0  # 最多滚到这么重
const STICKY := 5  # 最多粘几块
const LOOK := {
	tuanzi = 0,
	tangyuan = 1,
	baozi = 2,
	takoyaki = 3,
	qingtuan = 4,
	maqiu = 5,
	liulian = 6,
	shoutao = 7,
}  # 飞着的时候各是什么样
const SEED := 8  # 一粒芝麻


# 这一炮出膛多快
static func speed(b: Sim.Blob, c: float, back := false) -> float:
	return (
		Sim.SHOT_V
		* (1.12 - 0.36 * c)
		* (1.3 if back else 1.0)
		* float(V.get(b.ch.shot, 1.0))
		* b.shot_v
	)


# 飞这么远要多久。抛起来的要慢一点
static func time(b: Sim.Blob, l: float) -> float:
	var t := l / speed(b, maxf(b.charge, 0), b.caught)
	return t if b.ch.shot != "lob" or b.golden else clampf(t * 0.95 + 0.05, 0.16, 1.1)


# 瞄的那个离我多远。没瞄着谁，就看蓄了多少
static func reach(s: Sim, b: Sim.Blob) -> float:
	var best := INF
	var out := lerpf(380, 820, maxf(b.charge, 0))
	var l: Array = s.rivals(b) if s.serve.is_empty() else s.mobs
	if s.ball:
		l.append(s.ball)
	for q in l:
		var v: Vector2 = q.pos + q.vel * time(b, q.pos.distance_to(b.pos)) * 0.7 - b.pos
		var off := absf(b.aim.angle_to(v))
		if off < NEAR and v.length() * (1 + off) < best:
			best = v.length() * (1 + off)
			out = v.dot(b.aim)
	return clampf(out, REACH.x, REACH.y)


# 往旁边偏多少出去：跑着打才有，站着打是直的。蓄着力跑得慢，跑到头就算跑满
static func lean(s: Sim, b: Sim.Blob) -> float:
	var side := b.vel.dot(Vector2(-b.aim.y, b.aim.x)) / maxf(s.top_speed(b) * 0.85, 60)
	return clampf(side, -1, 1) * BEND if absf(side) > 0.15 else 0.0


# 刚打出去的一颗，照各自的脾气改一改
static func launch(s: Sim, b: Sim.Blob, d: Sim.Dough) -> void:
	d.look = LOOK[b.ch.id]
	if d.gold:
		return
	d.way = b.ch.shot
	match d.way:
		"curl":
			var a := lean(s, b)
			d.left = reach(s, b)
			d.curl = -2 * a / d.left
			d.vel = d.vel.rotated(a)
		"lob":
			var to := s._wall(b.pos + b.aim * reach(s, b), d.r())
			d.span = time(b, to.distance_to(d.pos))
			d.fly = d.span
			d.vel = (to - d.pos) / d.span


# 拐弯。打过的路上每走一截拐一点，所以快慢不影响弯成什么样
static func steer(d: Sim.Dough, dt: float) -> void:
	var l := minf(d.vel.length() * dt, d.left)
	d.vel = d.vel.rotated(d.curl * l)
	d.left -= l
	if d.left <= 0:
		d.curl = 0.0


# 抛在半空有多高
static func height(d: Sim.Dough) -> float:
	var u := 1 - d.fly / d.span
	return maxf(1.0, (110 + 190 * d.span) * 4 * u * (1 - u))


# 滚着的榴莲：路上躺着的粘上来，越滚越重。返回粘到了没有
static func roll(s: Sim, d: Sim.Dough) -> bool:
	var any := false
	for e in s.doughs:
		if d.load >= STICKY or d.m >= LUMP:
			break
		if e.hot or e.off or e.z > 0 or e.age < 0.15:
			continue
		if e.pos.distance_to(d.pos) > d.r() + e.r() + 22:
			continue
		d.m = minf(LUMP, d.m + e.m)
		d.all = d.m
		d.load += 1
		d.vel *= 0.97
		e.off = true
		any = true
		s.events.append({k = "roll", b = d.own, pos = e.pos, m = d.m, n = d.load})
	return any


# 炮到头了：打中了谁（at 是他），或者撞墙、飞不动了（at 是空的）。n 是往哪边溅
static func done(s: Sim, d: Sim.Dough, at: Sim.Blob, n: Vector2) -> void:
	var way := d.way
	d.way = ""
	if way == "splash":
		_soup(s, d, at)
	elif way == "seed":
		_seeds(s, d, at, n)


# 一圈汤：把旁边的都推开，挨着的也胖一点点
static func _soup(s: Sim, d: Sim.Dough, at: Sim.Blob) -> void:
	var r := SOUP + d.m * 2.6
	s.events.append({k = "soup", pos = d.pos, r = r, b = d.own})
	var k := 1.0 if s.lid <= 0 else 0.45  # 锅盖那么小，照原样推谁都得下锅
	for o in s.rivals(s.blobs[d.own]) if d.own >= 0 else []:
		var v: Vector2 = o.pos - d.pos
		var l := maxf(0, v.length() - o.r())
		if o.air > 0 or l > r:
			continue
		var n := v.normalized() if v.length() > 1 else Vector2.RIGHT
		o.vel += n * 430 * k * (1 - 0.6 * l / r) * pow(100 / maxf(o.m, 40), 0.4)
		if o != at:
			s._gain(o, 1.5 + d.m * 0.16, d.own, o.pos - n * o.r(), n, false, 0, d.volley)
	for e in s.doughs:
		var v := e.pos - d.pos
		if e != d and not e.hot and e.z <= 0 and v.length() < r:
			e.vel += v.normalized() * 260
	if s.ball and s.ball.pos.distance_to(d.pos) < r + s.ball.r:
		s.ball.vel += (s.ball.pos - d.pos).normalized() * 280


# 寿桃砸空了：旁边的震一下，胖一点
static func quake(s: Sim, d: Sim.Dough) -> void:
	for o in s.rivals(s.blobs[d.own]):
		var v: Vector2 = o.pos - d.pos
		var l: float = v.length() - o.r() - d.r() * 0.5 - 10
		if o.air > 0 or l > QUAKE:
			continue
		var n := v.normalized() if v.length() > 1 else Vector2.RIGHT
		o.vel += n * 260 * (1.0 if s.lid <= 0 else 0.5)
		s._gain(o, d.m * d.g * 0.4, d.own, o.pos - n * o.r(), n, false, 0, d.volley)


# 崩芝麻：打中人往四面崩，撞墙往回崩一片。撞墙的还要接着飞，肉从这一炮里扣
static func _seeds(s: Sim, d: Sim.Dough, at: Sim.Blob, n: Vector2) -> void:
	var many := clampi(roundi(d.m * 0.26), 2, 5)
	if at == null:
		d.m = maxf(1.0, d.m - many * GRAIN * 0.5)
	s.events.append({k = "seeds", pos = d.pos, n = many, b = d.own})
	for i in many:
		var a := TAU * i / many + 0.4 if at else ((i + 0.5) / many - 0.5) * 2.2
		var dir := n.rotated(a)
		var e := grain(s, d.own, dir)
		e.pos = at.pos + dir * (at.r() + 10) if at else d.pos + dir * (d.r() + 4)
		e.volley = d.volley
		s._spawn.append(e)


# 一粒芝麻
static func grain(s: Sim, own: int, dir: Vector2) -> Sim.Dough:
	var e := Sim.Dough.new()
	s.uid += 1
	e.uid = s.uid
	e.own = own
	e.m = GRAIN
	e.g = 1.3
	e.look = SEED
	e.vel = dir * 700
	return e


# ---- 给电脑和瞄准线用的 ----
# t 秒以后飞到哪
static func where(d: Sim.Dough, t: float) -> Vector2:
	if d.fly > 0:
		return d.pos + d.vel * minf(t, d.fly)
	var v := d.vel.length()
	return d.pos + bow(d.vel / maxf(v, 1), d.curl, minf(v * t, d.left), v * t)


# 沿着弧走 bent 这么远，剩下的直着走，一共 l
static func bow(dir: Vector2, curl: float, bent: float, l: float) -> Vector2:
	var a := curl * bent * 0.5
	if absf(a) < 0.001:
		return dir * l
	return dir.rotated(a) * bent * sin(a) / a + dir.rotated(a * 2) * (l - bent)


# 冲着我来的话，还有多久到。不是冲我来的就是 INF
static func eta(b: Sim.Blob, d: Sim.Dough) -> float:
	if d.fly > 0:
		var at := d.pos + d.vel * d.fly
		return d.fly if at.distance_to(b.pos) < b.r() + d.r() * 0.5 + 14 else INF
	var q := b.pos - d.pos
	var sp := d.vel.length()
	var l := q.length()
	var dir := d.vel.rotated(d.curl * minf(l, d.left) * 0.5) / maxf(sp, 1)
	if sp < 200 or q.dot(dir) <= 0 or absf(q.cross(dir)) > b.r() + d.r() * 0.4:
		return INF
	return maxf(0, (l - b.r() - d.r() * 0.55) / sp)


# 现在松手，炮会走的路上第 u 处（0 是嘴边，1 是最远）。l 是画多长，抛起来的一直画到落点
static func trace(s: Sim, b: Sim.Blob, u: float, l: float) -> Vector2:
	var from := b.r() + 18
	if b.golden or not b.ch.shot in ["curl", "lob"]:
		return b.pos + b.aim * (from + l * u)
	var far := reach(s, b)
	if b.ch.shot == "lob":
		return b.pos.lerp(s._wall(b.pos + b.aim * far, 30), u)
	var a := lean(s, b)
	var go := from + maxf(l, far * 0.85) * u
	return b.pos + bow(b.aim.rotated(a), -2 * a / far, minf(go, far), go)


# 路上有没有东西挡着
static func open(s: Sim, b: Sim.Blob, to: Vector2) -> bool:
	if s.posts.is_empty() or b.ch.shot == "lob" and not b.golden:
		return true
	var bent: bool = b.ch.shot == "curl" and not b.golden and lean(s, b) != 0
	var l := b.pos.distance_to(to)
	var from := b.pos
	for i in 6 if bent else 1:
		var p := trace(s, b, (i + 1) / 6.0, l) if bent else to
		for q in s.posts:
			var c := Geometry2D.get_closest_point_to_segment(q.pos, from, p)
			if c.distance_to(q.pos) < q.r + 14:
				return false
		from = p
	return true

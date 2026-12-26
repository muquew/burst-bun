class_name Sim
extends RefCounted
# 整局规则。不碰任何画面，所以能在命令行里成千上万局地跑。

const START := 100.0
const MINM := 22.0            # 再瘦就没肉可打了
const GAIN_TAP := .92        # 点射打进去几乎不发胖
const GAIN_FULL := 2.0        # 蓄满的大炮打进去胖得厉害，总重量越打越多
const CHARGE := .85           # 蓄满要多久
const HOLD_T := 1.0           # 超重后还能憋多久
const SKIN_LOSS := 12.0       # 每憋回去一次，皮松一点
const SHOT_V := 1080.0
const GAPE := .14              # 张嘴头这么一会儿，飞来的面团能接住
const REST := .42              # 嘴得先闭上这么久，连点不算

class Blob:
	var id := 0
	var ch: Dictionary
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var m := START
	var limit := 170.0
	var aim := Vector2.RIGHT
	var charge := -1.0        # <0 没在蓄力
	var cool := 0.0
	var over := 0.0           # 超重计时
	var dead := false
	var stomp := 6.0
	var flash := 0.0
	var saves := 0
	var ammo := 0.0           # 榴莲酥蓄力时吸进嘴里、还没吐出去的
	var fat := 0.0            # 0~1，离撑爆多近
	var gape := 0.0           # >0 时正张着嘴，能接
	var idle := 1.0           # 闭着嘴多久了
	var caught := false       # 嘴里是刚接住的，下一炮几乎不费自己的肉
	var numb := 0.0
	var shell := false
	# 角色底子加配料，开局由 dress() 算好
	var adds := {}
	var speed := 1.0
	var charge_t := 1.0
	var gain := 1.0
	var power := 1.0
	var shot_v := 1.0
	var hold_t := HOLD_T
	var loss := SKIN_LOSS
	var window := GAPE
	var digest := 0.0
	var bounce := 1
	var bank := false         # 弹过墙的更撑人
	var side := false
	var thorns := false
	var vacuum := false
	var pepper := false
	func r() -> float: return 62.0 * pow(m / 100.0, .8)

class Dough:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var m := 8.0
	var g := 1.0              # 打进身体后胖几倍
	var hot := true           # 还在飞，会打疼人
	var own := 0
	var bounced := 0
	var maxb := 0
	var age := 0.0
	var z := 0.0              # 从天上掉下来的高度
	var uid := 0
	var back := false         # 接住后还回来的
	func r() -> float: return 9.0 + 4.4 * sqrt(m)

var size := Vector2(1600, 900)
var arena := {}
var portrait := false
var blobs: Array[Blob] = []
var doughs: Array[Dough] = []
var posts: Array = []         # {pos, r, k} k=反弹力度
var vents: Array = []         # {pos, t}
var t := 0.0
var sky := 14.0
var over := false
var winner := -1
var events: Array = []        # 交给画面和音效
var rng := RandomNumberGenerator.new()
var uid := 0
var spin := 0.0
var boss := false             # 最后一关的寿桃跺脚管大半场
var calm := false             # 教学用：天上不掉东西，也不会越打越狠
var lit := false              # 加火了没有
var raged := false            # 寿桃半饱以后会发一次飙

# 场地用横屏坐标写，竖屏时整体转置
func P(x: float, y: float) -> Vector2: return Vector2(y, x) if portrait else Vector2(x, y)

func dress(b: Blob) -> void:
	var c := b.ch; var n := func(k: String) -> float: return float(b.adds.get(k, 0))
	b.limit = c.limit + 18.0 * n.call("yeast"); b.speed = c.speed * (1.0 + .11 * n.call("chili")); b.charge_t = pow(.76, n.call("fire")); b.gain = pow(.87, n.call("vinegar")); b.power = 1.0 + .16 * n.call("leaven")
	b.shot_v = 1.0 + .17 * n.call("sugar"); b.hold_t = HOLD_T + .5 * n.call("mint"); b.digest = 1.0 * n.call("haw"); b.loss = 0.0 if n.call("lard") > 0 else SKIN_LOSS
	b.bounce = (3 if c.shot == "bounce" else 1) + int(n.call("tapioca")); b.bank = n.call("tapioca") > 0; b.side = n.call("scallion") > 0; b.thorns = c.get("thorns", false) or n.call("sesame") > 0; b.vacuum = c.get("vacuum", false) or n.call("malt") > 0
	b.window = GAPE * c.get("window", 1.0) * (1.8 if n.call("osmanthus") > 0 else 1.0); b.pepper = n.call("pepper") > 0; b.shell = n.call("shell") > 0

func setup(a: int, c: Array, port := false, seed_v := 0, adds: Array = [{}, {}]) -> void:
	arena = Data.ARENAS[a]; portrait = port; size = Vector2(900, 1600) if port else Vector2(1600, 900)
	if seed_v: rng.seed = seed_v
	else: rng.randomize()
	for i in c.size():
		var b := Blob.new(); b.id = i; b.ch = Data.CHARS[c[i]]; b.adds = adds[i]; dress(b)
		b.pos = P(340 if i == 0 else 1260, 450)
		# 竖屏时自己在下面
		if port: b.pos = Vector2(450, 1260 if i == 0 else 340)
		blobs.append(b)
	for b in blobs: b.aim = (foe(b).pos - b.pos).normalized()
	match arena.id:
		"board":
			for p in [[560, 250], [1040, 250], [560, 650], [1040, 650]]: posts.append({ pos = P(p[0], p[1]), r = 58.0, k = .75, hit = 0.0 })
		"jelly":
			for p in [[800, 200], [800, 700], [480, 450], [1120, 450]]: posts.append({ pos = P(p[0], p[1]), r = 66.0, k = 1.9, hit = 0.0 })
		"stove":
			for p in [[500, 270], [1100, 630], [1100, 270], [500, 630]]: vents.append({ pos = P(p[0], p[1]), t = 3.0 + vents.size() * 1.3, on = 0.0 })
	for i in 4: # 开局地上就有几块，先给手感
		add_dough(P(800, 170 + i * 187), 7.0)

func foe(b: Blob) -> Blob: return blobs[1 - b.id]

func add_dough(p: Vector2, m: float, z := 0.0) -> Dough:
	var d := Dough.new(); d.pos = p; d.m = m; d.hot = false; d.own = -1; d.z = z; d.age = 1.0; uid += 1; d.uid = uid; doughs.append(d); return d

func shoot(b: Blob, c: float) -> void:
	var big: float = 1.15 if b.ch.shot == "heavy" else 1.0
	var mass: float = minf(b.m * lerpf(.055, .235, c) * big * (.35 if b.caught else 1.0), b.m - MINM)
	var back := b.caught; b.caught = false # 接住再还回去的，又快又撑人
	if mass + b.ammo < 1.5:
		events.append({ k = "empty", b = b.id }); b.cool = .18; return
	b.m -= mass; b.cool = .2 + .12 * c; mass += b.ammo; b.ammo = 0.0
	var n := 3 if b.ch.shot == "triple" else 1
	for i in n:
		var d := Dough.new(); uid += 1; d.uid = uid; d.own = b.id; d.m = mass / n; d.g = lerpf(GAIN_TAP, GAIN_FULL * b.power, c) * (1.2 if back else 1.0); d.back = back
		var dir := b.aim.rotated((i - (n - 1) * .5) * .2)
		d.pos = b.pos + dir * (b.r() + d.r() * .6); d.vel = dir * SHOT_V * (1.12 - .36 * c) * (1.3 if back else 1.0) * (.94 if b.ch.shot == "heavy" else 1.0) * b.shot_v + b.vel * .15
		d.maxb = b.bounce
		doughs.append(d)
	if b.side and c > .25: # 葱花：两边各带一粒，不花自己的肉
		for k in [-1, 1]:
			var d := Dough.new(); uid += 1; d.uid = uid; d.own = b.id; d.m = .8 + c; var dir := b.aim.rotated(k * .3); d.pos = b.pos + dir * (b.r() + 12); d.vel = dir * SHOT_V * b.shot_v; d.maxb = 0; doughs.append(d)
	b.vel -= b.aim * mass / b.m * 900.0
	events.append({ k = "shoot", b = b.id, back = back, c = c, m = mass, pos = b.pos + b.aim * b.r(), dir = b.aim })

# inputs: 每人一份 {move:Vector2, aim:Vector2, hold:bool}
func step(dt: float, inputs: Array) -> void:
	if over: return
	t += dt; spin += dt * .55
	for i in blobs.size(): _blob(blobs[i], inputs[i], dt)
	_bodies()
	_doughs(dt)
	_arena(dt)
	for b in blobs:
		b.fat = clampf((b.m - START) / (b.limit - START), 0, 1)
		if boss and not raged and b.id == 1 and b.fat > .55: # 一圈寿桃炸开，之后跺得更勤
			raged = true; b.m -= 16; b.stomp = 2.4; events.append({ k = "rage", b = 1, pos = b.pos })
			for i in 14:
				var d := Dough.new(); uid += 1; d.uid = uid; d.own = 1; d.m = 4.0; d.g = 1.3; d.vel = Vector2.from_angle(TAU * i / 14) * 640; d.pos = b.pos + d.vel.normalized() * (b.r() + 14); d.maxb = 1; _spawn.append(d)
		if b.m >= b.limit:
			if b.over <= 0.0: events.append({ k = "over", b = b.id })
			b.over += dt
			if b.over >= b.hold_t: _burst(b)
		elif b.over > 0.0:
			b.over = 0.0; b.saves += 1; b.limit = maxf(b.limit - b.loss, 116.0); events.append({ k = "saved", b = b.id, pos = b.pos })
		if over: return

func _burst(b: Blob) -> void:
	if over: return
	b.dead = true; over = true; winner = 1 - b.id; events.append({ k = "burst", b = b.id, pos = b.pos, r = b.r() })

func _blob(b: Blob, inp: Dictionary, dt: float) -> void:
	b.cool -= dt; b.flash = maxf(0, b.flash - dt * 4); b.gape = maxf(0, b.gape - dt); b.numb = maxf(0, b.numb - dt)
	if b.charge < 0: b.idle += dt
	if b.digest > 0 and b.fat > .2: b.m -= b.digest * dt
	if inp.aim.length_squared() > .01: b.aim = inp.aim.normalized()
	var hold: bool = inp.hold
	if hold and b.charge < 0 and b.cool <= 0:
		b.charge = 0.0; b.gape = b.window if b.idle >= REST and not inp.get("mum", false) else 0.0; b.idle = 0.0; events.append({ k = "charge", b = b.id })
	elif hold and b.charge >= 0:
		b.charge = minf(1.0, b.charge + dt / (CHARGE * b.charge_t))
	elif not hold and b.charge >= 0:
		var c := b.charge; b.charge = -1.0; shoot(b, c)
	var slow := 1.0 - .52 * maxf(b.charge, 0)
	var top: float = 430.0 * pow(100.0 / b.m, .42) * b.speed * slow * (.5 if b.numb > 0 else 1.0)
	var grip := 8.5 * pow(100.0 / b.m, .5)
	if arena.id == "ice": grip *= .2
	var want: Vector2 = inp.move.limit_length(1.0) * top
	b.vel = b.vel.lerp(want, 1.0 - exp(-grip * dt))
	b.pos += b.vel * dt
	if b.vacuum and b.charge > .15:
		for d in doughs:
			if not d.hot and d.z <= 0:
				var v := b.pos - d.pos; var l := v.length()
				if l < 420: d.vel += v / l * 1500.0 * dt * b.charge
	if b.ch.get("stomp", false):
		b.stomp -= dt
		if b.stomp <= 0:
			b.stomp = 5.5 if raged else 9.0 if boss else 10.0; events.append({ k = "stomp", b = b.id, pos = b.pos })
			for d in doughs:
				if not d.hot and d.z <= 0 and d.pos.distance_to(b.pos) < (620 if boss else 300):
					var v := foe(b).pos - d.pos; d.vel = v.normalized().rotated(rng.randf_range(-.3, .3)) * 700.0; d.hot = true; d.own = b.id; d.g = .6; d.bounced = 0; d.maxb = 0; d.age = 0.0

func _wall(p: Vector2, r: float) -> Vector2: return Vector2(clampf(p.x, r, size.x - r), clampf(p.y, r, size.y - r))

func _bodies() -> void:
	var a := blobs[0]; var b := blobs[1]; var v := b.pos - a.pos; var l := v.length(); var rr := a.r() + b.r()
	if l < rr and l > .01:
		var n := v / l; var push := rr - l; var wa := b.m / (a.m + b.m)
		a.pos -= n * push * wa; b.pos += n * push * (1.0 - wa)
		var rel := (b.vel - a.vel).dot(n)
		if rel < 0:
			a.vel += n * rel * 1.5 * wa; b.vel -= n * rel * 1.5 * (1.0 - wa)
			if rel < -260: events.append({ k = "bump", pos = a.pos + n * a.r(), v = -rel })
	for o in blobs:
		for p in posts:
			var d: Vector2 = o.pos - p.pos; var dl := d.length(); var m: float = o.r() + p.r
			if dl < m and dl > .01:
				var n := d / dl; o.pos = p.pos + n * m; var vn := o.vel.dot(n)
				if p.k > 1.0: o.vel += n * (maxf(-vn, 0) * 1.0 + 620.0); p.hit = 1.0; events.append({ k = "boing", pos = p.pos + n * p.r })
				elif vn < 0: o.vel -= n * vn * 1.2
		var c := _wall(o.pos, o.r())
		if c.x != o.pos.x: o.vel.x *= -.35
		if c.y != o.pos.y: o.vel.y *= -.35
		o.pos = c

func _doughs(dt: float) -> void: # 一秒跑 120 遍，所以半径先算好存着，躺着不动的面团走近路
	var keep: Array[Dough] = []; var br := [blobs[0].r(), blobs[1].r()]; var hot_k := exp(-.55 * dt); var cold_k := exp(-3.2 * dt); var open := posts.is_empty(); var w := size.x; var h := size.y
	for d in doughs:
		d.age += dt
		if d.z > 0:
			d.z -= dt * 620.0
			if d.z <= 0:
				d.z = 0; events.append({ k = "land", pos = d.pos, m = d.m })
				for b in blobs:
					if b.pos.distance_to(d.pos) < b.r() + d.r() * .5: _hit(b, d, Vector2.ZERO); d.m = 0; br = [blobs[0].r(), blobs[1].r()]
			if d.m > 0: keep.append(d)
			continue
		d.vel *= hot_k if d.hot else cold_k
		# 飞得快时分几小步走，免得穿过去
		var n := maxi(1, ceili(d.vel.length() * dt / 14.0)); var gone := false; var dr := d.r()
		for s in n:
			var q := d.pos + d.vel * dt / n
			if q.x < dr or q.y < dr or q.x > w - dr or q.y > h - dr:
				var c := _wall(q, dr); d.pos = c
				if c.x != q.x: d.vel.x *= -1
				if c.y != q.y: d.vel.y *= -1
				if c != q and d.hot: _bounce(d, .8)
				q = c
			else: d.pos = q
			if not open:
				for p in posts:
					var v: Vector2 = d.pos - p.pos; var l := v.length()
					if l < p.r + dr and l > .01:
						var nn := v / l; d.pos = p.pos + nn * (p.r + dr + .5)
						if not d.hot and d.vel.length() < 90: continue # 躺着的面团只挪开，不弹
						d.vel = d.vel.bounce(nn)
						if p.k > 1.0: d.vel = d.vel.normalized() * maxf(d.vel.length() * 1.05, 700.0); d.hot = true; p.hit = 1.0; d.age = 0.0; events.append({ k = "boing", pos = d.pos })
						elif d.hot: _bounce(d, .85)
				q = d.pos
			for i in 2:
				var b := blobs[i]
				if b.pos.distance_to(q) >= br[i] + dr * .55: continue
				if i == d.own and d.bounced == 0 and d.age < .5 and d.hot: continue
				if d.hot and d.own == b.id and b.ch.shot == "bounce": # 会玩弹墙的，自己的弹回来就吃回去
					b.m += d.m; events.append({ k = "eat", b = b.id, m = d.m, pos = d.pos })
				elif d.hot: _hit(b, d, d.vel)
				elif d.age > .3:
					if b.vacuum and b.charge > .15 and b.ammo < 40: b.ammo += d.m
					else: b.m += d.m
					events.append({ k = "eat", b = b.id, m = d.m, pos = d.pos })
				else: continue
				gone = true; br = [blobs[0].r(), blobs[1].r()]; break
			if gone: break
		if gone: continue
		if d.hot and d.vel.length() < 330: d.hot = false; d.age = 0.0
		keep.append(d)
	doughs = keep
	# 地上太多了就让最早的那块干掉，不然满地碎渣
	var cold := 0; var old: Dough = null
	for d in doughs:
		if not d.hot and d.z <= 0:
			cold += 1
			if old == null or d.uid < old.uid: old = d
	if cold > 20:
		old.m -= dt * 12
		if old.m < .6: doughs.erase(old)
	doughs.append_array(_spawn); _spawn.clear()

var _spawn: Array[Dough] = []

func _bounce(d: Dough, k: float) -> void:
	d.bounced += 1
	events.append({ k = "wall", pos = d.pos, m = d.m })
	if d.bounced > d.maxb: d.vel *= .3; d.hot = false; d.age = 0.0
	else: d.vel *= 1.0 if d.maxb > 1 else k

func _hit(b: Blob, d: Dough, v: Vector2) -> void:
	if b.gape > 0 and d.own != b.id: # 接住了：不长肉，含在嘴里，下一炮连本带利顶回去
		b.gape = 0; b.caught = true; b.ammo = minf(b.ammo + d.m, 60.0); b.charge = maxf(b.charge, .8); events.append({ k = "catch", b = b.id, m = d.m, pos = d.pos }); return
	if b.shell and d.m > 3: b.shell = false; events.append({ k = "shell", b = b.id, pos = d.pos }); return
	if d.own >= 0 and d.own != b.id and blobs[d.own].pepper: b.numb = .5
	var g := d.m * (1.5 if d.own >= 0 and d.own != b.id and d.bounced > 0 and blobs[d.own].bank else 1.0) * (d.g + (0.0 if calm else t * .016)) * b.gain; b.m += g; b.flash = 1.0; b.vel += v * d.m / b.m * 2.2
	events.append({ k = "hit", b = b.id, by = d.own, back = d.back, m = g, pos = d.pos, dir = v.normalized(), bounced = d.bounced })
	if b.over > 0: _burst(b) # 憋着的时候再挨一下，直接爆
	if b.thorns and d.m > 5 and not over:
		b.m -= 6 if b.ch.get("thorns", false) else 3
		for i in 6:
			var s := Dough.new(); uid += 1; s.uid = uid; s.own = b.id; s.m = 1.0; s.vel = Vector2.from_angle(TAU * i / 6 + t) * 720; s.pos = b.pos + s.vel.normalized() * (b.r() + 8); s.maxb = 0; _spawn.append(s)

func _arena(dt: float) -> void:
	for p in posts: p.hit = maxf(0, p.hit - dt * 3)
	# 打得越久，天上掉的越多，不会没完没了
	if not calm: sky -= dt
	if t > 30 and not lit and not calm: lit = true; events.append({ k = "fire" })
	if sky <= 0:
		sky = clampf(4.6 - t * .085, .7, 4.0)
		if arena.id == "feast": sky *= .6
		add_dough(Vector2(rng.randf_range(.18, .82) * size.x, rng.randf_range(.18, .82) * size.y), 11.0 + minf(t, 80.0) * .2, 720.0)
	var c := size * .5
	match arena.id:
		"susan":
			for b in blobs:
				var v := b.pos - c
				if v.length() < 270: b.pos += Vector2(-v.y, v.x) * .55 * dt
			for d in doughs:
				var v := d.pos - c
				if not d.hot and d.z <= 0 and v.length() < 270: d.pos = c + v.rotated(.55 * dt)
		"sushi":
			for o in blobs: o.pos += _belt(o.pos) * dt
			for d in doughs:
				if not d.hot and d.z <= 0: d.pos += _belt(d.pos) * dt
		"stove":
			for v in vents:
				v.t -= dt; v.on = maxf(0, v.on - dt)
				if v.t <= 0:
					v.t = 5.2; v.on = .5; events.append({ k = "vent", pos = v.pos })
					for b in blobs:
						var q: Vector2 = b.pos - v.pos
						if q.length() < 130 + b.r() * .5: b.vel += q.normalized() * 1150.0 * pow(100.0 / b.m, .4)
					for d in doughs:
						var q: Vector2 = d.pos - v.pos
						if not d.hot and d.z <= 0 and q.length() < 140: d.vel = (q.normalized() if q.length() > 1 else Vector2.RIGHT) * 900.0; d.hot = true; d.own = -1; d.bounced = 0; d.maxb = 1; d.age = 0.0

func _belt(p: Vector2) -> Vector2:
	var k := (p.x if portrait else p.y) / 900.0
	var v := 0.0
	if k > .12 and k < .36: v = 150.0
	elif k > .64 and k < .88: v = -150.0
	return Vector2(0, v) if portrait else Vector2(v, 0)

# 手机中途转向：整个场面跟着转 90 度，接着打
func turn() -> void:
	portrait = not portrait
	var w := size.x; var h := size.y; size = Vector2(h, w)
	var f := func(p: Vector2) -> Vector2: return Vector2(p.y, w - p.x) if portrait else Vector2(h - p.y, p.x)
	var g := func(v: Vector2) -> Vector2: return Vector2(v.y, -v.x) if portrait else Vector2(-v.y, v.x)
	for b in blobs: b.pos = f.call(b.pos); b.vel = g.call(b.vel); b.aim = g.call(b.aim)
	for d in doughs: d.pos = f.call(d.pos); d.vel = g.call(d.vel)
	for p in posts: p.pos = f.call(p.pos)
	for v in vents: v.pos = f.call(v.pos)

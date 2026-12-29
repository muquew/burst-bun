class_name Ult
# 绝活：火候攒满以后，憋到底再松手就放。八个角色八招，都要花掉自己一点肉，所以快撑爆时也能救命。
# 只管规则，画面在 stage.gd。

const T := {
	tuanzi = 0.95,
	tangyuan = 1.25,
	baozi = 0.95,
	takoyaki = 1.2,
	qingtuan = 0.2,
	maqiu = 0.95,
	liulian = 0.3,
	shoutao = 1.5,
}  # 各放多久
const ROLL := 1300.0
const SLAM := 250.0


static func rolling(b: Sim.Blob) -> bool:
	return b.ult_t > 0 and b.ch.id == "tangyuan"


static func mouth(b: Sim.Blob) -> bool:
	return b.ult_t > 0 and b.ch.id == "tuanzi"


static func _shot(
	s: Sim, b: Sim.Blob, dir: Vector2, m: float, g: float, v: float, maxb := 0
) -> Sim.Dough:
	var d := Sim.Dough.new()
	s.uid += 1
	d.uid = s.uid
	d.own = b.id
	d.m = m
	d.g = g
	d.maxb = maxb
	d.pos = b.pos + dir * (b.r() + d.r() * 0.6)
	d.vel = dir * v
	if s.lid > 0:  # 滚锅里比的是谁先掉下去，喷小颗粒的绝活也得顶得动人
		d.kick = {takoyaki = 6.0, maqiu = 6.0, qingtuan = 2.5}.get(b.ch.id, 1.0)
	s._spawn.append(d)
	return d


static func fire(s: Sim, b: Sim.Blob) -> void:
	var id: String = b.ch.id
	b.heat = 0.0
	b.charge = -1.0
	b.ult_t = T[id]
	b.ult_n = 0
	b.ult_c = 0.0
	b.cool = 0.3
	b.m -= (b.m - Sim.MINM) * 0.14
	b.caught = false
	b.golden = false
	s.events.append({k = "ult", b = b.id, pos = b.pos})
	var f := s.foe(b)
	match id:
		"tangyuan":
			b.vel = b.aim * ROLL
		"baozi":
			b.land = f.pos
		"qingtuan":
			var d := _shot(s, b, b.aim, 13.0, 1.9, 980.0, 8)
			d.magic = true
		"liulian":
			s.zones.append({pos = s._wall(f.pos + f.vel * 0.3, 90), r = 210.0, t = 4.2, own = b.id})


static func tick(s: Sim, b: Sim.Blob, dt: float) -> void:
	var id: String = b.ch.id
	b.ult_t -= dt
	b.ult_c -= dt
	var f := s.foe(b)
	var end := b.ult_t <= 0
	match id:
		"tuanzi":  # 一口闷：四周的面团全往嘴里吸，再一口吐回去
			for d in s.doughs:
				if d.z > 0 or d.hot and d.own == b.id:
					continue
				var v := b.pos - d.pos
				var l := maxf(v.length(), 1)
				if l < 620:
					d.vel = d.vel.lerp(v / l * 1300, 1 - exp(-9 * dt))
					d.age = maxf(d.age, 0.4)
			if end:
				var m := clampf(16 + b.ammo * 0.5, 16, 34)
				b.ammo = 0.0
				var d := _shot(s, b, b.aim, m, 1.7, 1250, 1)
				d.back = true
				b.vel -= b.aim * 420
				s.events.append(
					{
						k = "shoot",
						ult = true,
						b = b.id,
						back = true,
						c = 1.0,
						m = m,
						pos = b.pos + b.aim * b.r(),
						dir = b.aim
					}
				)
		"tangyuan":  # 滚元宵：撞墙会弹，瞄哪往哪拐
			var dir := b.vel.normalized() if b.vel.length() > 1 else b.aim
			var a := dir.angle_to(b.aim)
			b.vel = dir.rotated(clampf(a, -2.6 * dt, 2.6 * dt)) * ROLL
			if end:
				b.vel *= 0.3
		"baozi":  # 泰山压顶：前半截跟着他走，后半截落点就定了，躲得开
			var p := 1 - maxf(b.ult_t, 0) / T.baozi
			if p < 0.6:
				b.land = b.land.lerp(f.pos, 1 - exp(-8 * dt))
			b.pos = b.pos.lerp(b.land, 1 - exp(-9 * dt))
			b.vel = Vector2.ZERO
			b.air = maxf(0.01, sin(p * PI))
			if end:
				b.air = 0.0
				b.pos = s._wall(b.land, b.r())
				s.events.append({k = "slam", b = b.id, pos = b.pos})
				for o in s.rivals(b):
					var v: Vector2 = o.pos - b.pos
					var l := maxf(0, v.length() - o.r() * 0.6)
					if l < SLAM:
						var n: Vector2 = v.normalized() if v.length() > 1 else Vector2.RIGHT
						o.vel += n * 900 * pow(100 / o.m, 0.4)
						s._gain(o, lerpf(24, 6, l / SLAM), b.id, o.pos - n * o.r(), n)
				for d in s.doughs:
					var v := d.pos - b.pos
					if not d.hot and d.z <= 0 and v.length() < 430:
						d.vel = v.normalized() * 820
						d.hot = true
						d.own = b.id
						d.g = 0.8
						d.bounced = 0
						d.maxb = 0
						d.age = 0.0
		"takoyaki":  # 八爪乱打
			while b.ult_n < 12 and b.ult_t < T.takoyaki - b.ult_n * 0.1:
				for k in 4:
					_shot(
						s,
						b,
						Vector2.from_angle(b.ult_n * 0.37 + k * PI / 2 + b.aim.angle()),
						2.3,
						2.1,
						760
					)
				b.ult_n += 1
				s.events.append({k = "spray", b = b.id, pos = b.pos})
		"maqiu":  # 炸开锅：三圈芝麻
			while b.ult_n < 3 and b.ult_t < T.maqiu - b.ult_n * 0.3 - 0.05:
				for k in 15:
					_shot(
						s,
						b,
						Vector2.from_angle(TAU * (k + 0.5 * (b.ult_n % 2)) / 15),
						1.5,
						1.7,
						820,
						1
					)
				if b.m > 45:
					b.m -= 5
				b.ult_n += 1
				s.events.append({k = "crack", b = b.id, pos = b.pos})
		"shoutao":  # 天降寿桃：三个里头有一个正对着脑袋
			while b.ult_n < 10 and b.ult_t < T.shoutao - b.ult_n * 0.14:
				var d := s.add_dough(
					s._wall(
						(
							f.pos
							+ f.vel * 0.5
							+ (
								Vector2.from_angle(s.rng.randf() * TAU)
								* (s.rng.randf_range(0, 70) if b.ult_n % 3 else 0.0)
							)
						),
						40
					),
					9.5,
					560.0
				)
				d.own = b.id
				d.g = 1.7
				d.peach = true
				b.ult_n += 1

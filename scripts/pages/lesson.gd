class_name Lesson
extends RefCounted

# 边玩边学：走、打、捡、接、收炮再接、吐、绝活、撑爆。每一步都要真做到才往下走，做错了就再来，不会输。

var m: Node
var step := -1
var n := 0
var rest := 0.0
var foe: Dummy
var late := 0.0  # 刚挨了一炮：这时才按就是按晚了
var beat := 0  # 接炮那步连着挨了几下
var tucked := 0.0  # 刚收过炮：这时挨打就是收早了
var nag := 0.0  # 收完一直不松手，多久提醒一回
var idle := 0.0  # 多久没进展了
var to := [0.0, 0.0]  # 换步骤时两个人各该变到多重，慢慢变过去；0 是不用变
var way := [0.0, 0.0]


class Dummy:
	extends Brain  # 陪练：站着，或者隔一会儿慢慢吐一炮。被打退了就自己走回原位
	var lob := false
	var bait := false  # 等他蓄上力才吐，好让他练收炮
	var gap := 1.2

	func act(s: Sim, dt: float) -> Dictionary:
		var b := s.blobs[me]
		var home := s.seat(me, 2) - b.pos
		gap -= dt
		if bait and b.charge < 0 and s.foe(b).charge < Sim.TUCK:
			gap = maxf(gap, 0.2)
		var hold := lob and gap <= 0
		if hold and b.charge >= 0.6:
			hold = false
			gap = 1.7
		return {
			move = (home / 60.0).limit_length(1.0) if home.length() > 6 else Vector2.ZERO,
			aim = s.foe(b).pos - b.pos,
			hold = hold,
			mum = true,
		}


func _init(main: Node) -> void:
	m = main


func start() -> void:
	m.stage.quiet = false
	m.stage.start(
		{
			arena = 0,
			chars = [0, 2],
			ai = [-1.0, 0.0],
			portrait = m.port(),
			calm = true,
			hats = [Save.d.hat, ""]
		}
	)
	foe = Dummy.new(1, 0)
	m.stage.brains[1] = foe
	m.stage.sim.blobs[1].nibble = 0.0  # 吃了面团也不长肉，只有挨了炮才会爆
	m.stage.go()
	m.ctl.enabled = true
	_go(maxi(step, 0))


func _touch() -> bool:
	return m.ctl.by_hand


func _text() -> Array:
	var move := "l" if not Save.d.swap else "r"
	var fire := "r" if not Save.d.swap else "l"
	if m.ctl.pad_used:
		move = "pad"
		fire = "pad"
	elif not _touch():
		move = "key"
		fire = "key"
	var k: Array = [
		["move." + move, 3],
		["fire." + fire, 2],
		["eat", 4],
		["catch", 2],
		["tuck." + ("pad" if fire == "pad" else "key" if fire == "key" else "hand"), 1],
		["over", 1],
		["ult", 1],
		["burst", 1],
	][step]
	return [Lang.t("learn." + k[0]), k[1]]


func _go(k: int) -> void:
	step = k
	n = 0
	rest = 0
	late = 0
	beat = 0
	idle = 0
	to = [0.0, 0.0]
	var s: Sim = m.stage.sim
	var a := s.blobs[0]
	var b := s.blobs[1]
	m.stage.marks.clear()
	foe.lob = false
	foe.bait = false
	b.limit = b.ch.limit
	match step:
		0:
			for p in [Vector2(520, 220), Vector2(420, 690), Vector2(760, 450)]:
				m.stage.marks.append(p if not s.portrait else Vector2(p.y, 1600 - p.x))
		2:
			a.m = minf(a.m, 62)
		3:
			foe.lob = true
			foe.gap = 1.6
			a.window = 0.24
		4:
			foe.lob = true
			foe.bait = true
			foe.gap = 0.6
			a.window = 0.24
		5:
			to = [a.limit + 3, minf(b.m, 80)]
			a.hold_t = 2.6
		6:
			to = [100.0, 60.0]
			a.heat = 1.0
			for i in 7:
				s.add_dough(a.pos + Vector2.from_angle(TAU * i / 7) * 210, 6.0, 300.0)
		7:
			a.heat = 0.0
			s.doughs.assign(s.doughs.filter(func(d): return not d.hot))
			to = [minf(a.m, 110), b.limit * 0.93]
	for i in 2:
		way[i] = signf(to[i] - s.blobs[i].m)
	var t := _text()
	m.hud.task = {s = t[0], n = 0, need = t[1]}


# 舞台把每件事都告诉我一声
func event(e: Dictionary) -> void:
	match step:
		1:
			if e.k == "hit" and e.b == 1 and e.by == 0:
				if e.m > 9:
					_tick()
				else:
					var q: Vector2 = m.stage.sim.blobs[1].pos - Vector2(0, 130)
					m.stage.fx.say(q, Lang.t("learn.longer"), Color("ffd84d"), 46)
		2:
			if e.k == "eat" and e.b == 0:
				_tick()
		3:
			if e.k == "catch" and e.b == 0:
				_tick()
			elif e.k == "hit" and e.b == 0:  # 早了、晚了、没按，说的话不一样；老接不住就放宽一点
				var a: Sim.Blob = m.stage.sim.blobs[0]
				var early := a.charge >= 0 or a.idle < 0.5
				beat += 1
				late = 0.0 if early else 0.45
				_tell(Lang.t("learn.early" if early else "learn.late"))
				if beat >= 3:
					a.window = minf(0.42, 0.24 + 0.06 * (beat - 2))
			elif e.k == "charge" and e.b == 0 and late > 0:
				late = 0
				_tell(Lang.t("learn.close"))
		4:
			if rest > 0:
				return
			var a: Sim.Blob = m.stage.sim.blobs[0]
			if e.k == "catch" and e.b == 0:
				if e.tuck:
					_tick()
				else:
					_tell(Lang.t("learn.tuck.first"))
			elif e.k == "tuck" and e.b == 0:
				tucked = 1.5
				nag = 0.9
			elif e.k == "shoot" and e.b == 0 and not e.back:  # 没等到他的炮就松手了
				_tell(Lang.t("learn.tuck.first"))
			elif e.k == "hit" and e.b == 0:
				beat += 1
				var why := "early" if tucked > 0 else "late" if a.charge >= 0 else "first"
				_tell(Lang.t("learn.tuck." + why))
				if beat >= 3:
					a.window = minf(0.42, 0.24 + 0.06 * (beat - 2))
				if beat >= 6:  # 这一招难，学不会也不拦着
					_tell(Lang.t("learn.tuck.later"))
					_tick()
		5:
			if e.k == "over" and e.b == 0:  # 鼓到头了，再往后全看他自己
				to[0] = 0.0
				m.stage.sim.blobs[0].m += 3
			elif e.k == "saved" and e.b == 0:
				_tick()
		6:
			if e.k == "ult" and e.b == 0:
				_tick()
				rest = 2.2
			elif e.k == "shoot" and e.b == 0 and n == 0:
				m.stage.fx.say(
					m.stage.sim.blobs[0].pos - Vector2(0, 130),
					Lang.t("learn.full"),
					Color("ffd84d"),
					46
				)


func _tell(s: String) -> void:
	m.stage.fx.say(m.stage.sim.blobs[0].pos - Vector2(0, 205), s, Color("ffd84d"), 46, 1.5)


func _tick() -> void:
	n += 1
	idle = 0
	m.hud.task.n = n
	Snd.play("full", 1.0 + n * 0.12)
	if n >= m.hud.task.need and rest <= 0:
		rest = 0.9
		Snd.play("saved")


func tick(dt: float) -> void:
	var s: Sim = m.stage.sim
	if m.stage.state != "fight":
		return
	m.stage._back()  # 画面为了顺滑把人往前挪过一点，先放回原处，不然下面摆的位置会被它盖掉
	var a := s.blobs[0]
	var b := s.blobs[1]
	late -= dt
	tucked -= dt
	idle += dt
	m.hud.task.s = _text()[0]
	_swell(dt)
	_demo()
	# 学保命时，上一步还在飞的炮不算
	if step == 5 or step in [3, 4] and rest > 0:
		s.doughs.assign(s.doughs.filter(func(d): return not d.hot or d.own != 1))
	if rest > 0:
		rest -= dt
		if rest <= 0:
			_go(step + 1)
		return
	match step:
		0:
			for i in range(m.stage.marks.size() - 1, -1, -1):
				if a.pos.distance_to(m.stage.marks[i]) < 66 + a.r() * 0.4:
					m.stage.marks.remove_at(i)
					_tick()
		2:
			if s.doughs.filter(func(d): return not d.hot).size() < 3:
				s.add_dough(
					(
						s.spot(s.rng.randf_range(300, 900), s.rng.randf_range(180, 720))
						if not s.portrait
						else Vector2(s.rng.randf_range(180, 720), s.rng.randf_range(700, 1300))
					),
					8.0,
					500.0
				)
		3, 4, 6, 7:
			if a.m > 135:
				a.m -= dt * 40
	if step == 4 and a.tucked and a.cool <= 0:  # 收空了还按着，是蓄不了力的，陪练也在等他
		nag -= dt
		if nag <= 0:
			nag = 2.0
			_tell(Lang.t("learn.tuck.again"))
	if step == 6:
		a.heat = 1.0 if n == 0 else a.heat
	# 没教到最后一步，先不许他爆
	if step != 7 and b.m > 112:
		b.m = minf(b.m - dt * 60, 130)
	if step in [1, 4, 6, 7]:
		if a.m < 45:
			a.m += dt * 12
	if step == 7 and to[1] == 0 and b.fat < 0.85:
		b.m += dt * 10


# 胖瘦慢慢变，不一下跳过去。中途挨了炮、吐了肉，已经过了头就不往回拽
func _swell(dt: float) -> void:
	for i in 2:
		if to[i] == 0:
			continue
		var b: Sim.Blob = m.stage.sim.blobs[i]
		if (to[i] - b.m) * way[i] <= 0:
			to[i] = 0.0
		else:
			b.m = move_toward(b.m, to[i], dt * 110)


# 用手指玩的，头两步比划给他看；后面哪一步卡住了再比划
func _demo() -> void:
	var walk := step == 0
	var stuck := idle > 6 and step != 2 and step != 3
	var show: bool = _touch() and rest <= 0 and (n == 0 and step in [0, 1, 4] or stuck)
	if m.ctl.stick(0 if walk else 1) != null:
		show = false
	m.hud.demo = -1 if not show else 0 if walk else 2 if step == 4 else 1
	if walk and m.stage.marks.size():
		m.hud.demo_to = (m.stage.marks[0] - m.stage.sim.blobs[0].pos).normalized()


# 撑爆他就毕业；自己爆了就从这一步重来
func over(w: int) -> bool:
	if w == 0 and step >= 5:
		return true
	start()
	return false

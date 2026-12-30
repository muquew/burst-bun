class_name Lesson
extends RefCounted

# 边玩边学，每一步都要真做到才往下走，做错了就再来，不会输。
# 电脑、手机、手柄的按法不一样，话和小图都跟着眼下在用的那样换。

# 走、开炮、换一种瞄法、捡、空手接、收炮、收炮接、保命、绝活、撑爆
const STEPS := ["move", "fire", "aim", "eat", "catch", "drop", "tuck", "over", "ult", "burst"]
const NEED := {move = 3, fire = 2, aim = 1, eat = 4, catch = 2}
# 键盘鼠标和手柄，每步该按什么
const KEYS := {
	key =
	{
		move = ["wasd", "", "arrows"],
		fire = ["mouse1"],
		aim = ["Space"],
		catch = ["mouse1", "", "Space"],
		drop = ["mouse2", "", "E"],
		tuck = ["mouse2", "", "E"],
		over = ["mouse1", "", "Space"],
		ult = ["mouse1", "", "Space"],
		burst = ["mouse1", "", "Space"],
	},
	pad =
	{
		move = ["L"],
		fire = ["A"],
		aim = ["R"],
		catch = ["A"],
		drop = ["B", "", "LB"],
		tuck = ["B", "", "LB"],
		over = ["A"],
		ult = ["A"],
		burst = ["A"],
	},
}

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
var told := 0.0  # 离上回提醒多久了
var aimed := -1  # 这一步里刚打出去那炮：1 自己瞄的，0 替他瞄的，-1 还没打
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


# 眼下是第几步，叫什么
func at() -> String:
	return STEPS[step]


# 该说的话、该按的键
func _text() -> Array:
	var dev: String = m.ctl.way()
	var id := at()
	var k := "learn." + id
	if id in ["move", "fire"]:  # 手机要说清是哪只手
		k += "." + (dev if dev != "hand" else "l" if (id == "move") != Save.d.swap else "r")
	elif id in ["aim", "drop", "tuck"]:
		k += "." + dev
	return [Lang.t(k), KEYS[dev].get(id, []) if KEYS.has(dev) else []]


func _go(k: int) -> void:
	step = k
	n = 0
	rest = 0
	late = 0
	beat = 0
	idle = 0
	aimed = -1
	to = [0.0, 0.0]
	var s: Sim = m.stage.sim
	var a := s.blobs[0]
	var b := s.blobs[1]
	m.stage.marks.clear()
	foe.lob = false
	foe.bait = false
	b.limit = b.ch.limit
	match at():
		"move":
			for p in [Vector2(520, 220), Vector2(420, 690), Vector2(760, 450)]:
				m.stage.marks.append(p if not s.portrait else Vector2(p.y, 1600 - p.x))
		"eat":
			a.m = minf(a.m, 62)
		"catch":
			foe.lob = true
			foe.gap = 2.0
			a.window = 0.24
		"tuck":
			foe.lob = true
			foe.bait = true
			foe.gap = 0.6
			a.window = 0.24
		"over":
			to = [a.limit + 3, minf(b.m, 80)]
			a.hold_t = 2.6
		"ult":
			to = [100.0, 60.0]
			a.heat = 1.0
			for i in 7:
				s.add_dough(a.pos + Vector2.from_angle(TAU * i / 7) * 210, 6.0, 300.0)
		"burst":
			a.heat = 0.0
			s.doughs.assign(s.doughs.filter(func(d): return not d.hot))
			to = [minf(a.m, 110), b.limit * 0.93]
	for i in 2:
		way[i] = signf(to[i] - s.blobs[i].m)
	var t := _text()
	m.hud.task = {
		s = t[0], keys = t[1], n = 0, need = NEED.get(at(), 1), at = "%d/%d" % [k + 1, STEPS.size()]
	}
	told = 0
	m.hud.deal()


# 舞台把每件事都告诉我一声
func event(e: Dictionary) -> void:
	if e.k == "shoot" and e.b == 0:
		aimed = int(m.ctl.own)
	match at():
		"fire":
			if e.k == "hit" and e.b == 1 and e.by == 0:
				if e.m > 9:
					_tick()
				else:
					_above(1, Lang.t("learn.longer"))
		"aim":  # 电脑上学的是空格自动瞄，手机和手柄学的是自己瞄
			var dev: String = m.ctl.way()
			var want := int(dev != "key")
			if e.k == "shoot" and e.b == 0 and aimed != want:
				_tell(Lang.t("learn.aim.no." + dev))
			elif e.k == "hit" and e.b == 1 and e.by == 0 and aimed == want:
				_tick()
		"eat":
			if e.k == "eat" and e.b == 0:
				_tick()
		"catch":
			if e.k == "catch" and e.b == 0:
				_tell(Lang.t("learn.back"))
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
		"drop":
			if e.k == "tuck" and e.b == 0:
				_tell(Lang.t("learn.drop.yes"))
				_tick()
			elif e.k == "shoot" and e.b == 0 and n == 0:
				_tell(Lang.t("learn.drop.no"))
		"tuck":
			if rest > 0:
				return
			var a: Sim.Blob = m.stage.sim.blobs[0]
			if e.k == "catch" and e.b == 0:
				if e.tuck:
					_tell(Lang.t("learn.back2"))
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
		"over":
			if e.k == "over" and e.b == 0:  # 鼓到头了，再往后全看他自己
				to[0] = 0.0
				m.stage.sim.blobs[0].m += 3
			elif e.k == "saved" and e.b == 0:
				_tick()
		"ult":
			if e.k == "ult" and e.b == 0:
				_tick()
				rest = 2.2
			elif e.k == "shoot" and e.b == 0 and n == 0:
				_above(0, Lang.t("learn.full"))


# 在谁头上冒一句
func _above(who: int, s: String) -> void:
	m.stage.fx.say(m.stage.sim.blobs[who].pos - Vector2(0, 130), s, Color("ffd84d"), 46)


func _tell(s: String) -> void:
	m.stage.fx.say(m.stage.sim.blobs[0].pos - Vector2(0, 205), s, Color("ffd84d"), 46, 1.5)


func _tick() -> void:
	n += 1
	idle = 0
	m.hud.task.n = n
	m.hud.nudge()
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
	var id := at()
	var say := _text()
	m.hud.task.s = say[0]
	m.hud.task.keys = say[1]
	if m.hud.card_t > 0.9:  # 先让他看清牌子上写的，再胖起来
		_swell(dt)
	if m.shut > 0.4 and m.hud.card_t < 0.3:  # 换场的圈还没打开，先别亮相
		m.hud.card_t = 0.0
	_demo()
	_point()
	_remind(dt)
	# 学保命时，上一步还在飞的炮不算
	if id in ["drop", "over"] or id in ["catch", "tuck"] and rest > 0:
		s.doughs.assign(s.doughs.filter(func(d): return not d.hot or d.own != 1))
	if rest > 0:
		rest -= dt
		if rest <= 0:
			_go(step + 1)
		return
	match id:
		"move":
			for i in range(m.stage.marks.size() - 1, -1, -1):
				if a.pos.distance_to(m.stage.marks[i]) < 66 + a.r() * 0.4:
					m.stage.marks.remove_at(i)
					_tick()
		"eat":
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
		"catch", "drop", "tuck", "ult", "burst":
			if a.m > 135:
				a.m -= dt * 40
	if id == "tuck" and a.tucked and a.cool <= 0:  # 收空了还按着，是蓄不了力的，陪练也在等他
		nag -= dt
		if nag <= 0:
			nag = 2.0
			_tell(Lang.t("learn.tuck.again"))
	if id == "ult":
		a.heat = 1.0 if n == 0 else a.heat
	# 没教到最后一步，先不许他爆
	if id != "burst" and b.m > 112:
		b.m = minf(b.m - dt * 60, 130)
	if id in ["fire", "aim", "drop", "tuck", "ult", "burst"]:
		if a.m < 45:
			a.m += dt * 12
	if id == "burst" and to[1] == 0 and b.fat < 0.85:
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


# 该冲着谁去，头上给个箭头
func _point() -> void:
	var s: Sim = m.stage.sim
	var l := []
	if rest <= 0:
		match at():
			"fire", "aim", "burst":
				l.append(s.blobs[1].pos - Vector2(0, s.blobs[1].r() + 16))
			"eat":
				var me := s.blobs[0].pos  # 只指最近的一个，满地箭头反而不知道看哪
				var near: Sim.Dough = null
				for d in s.doughs:
					var closer := (
						near == null or me.distance_to(d.pos) < me.distance_to(near.pos) - 20
					)
					if not d.hot and closer:
						near = d
				if near:
					l.append(near.pos - Vector2(0, near.r() + 12))
	m.stage.pins = l


# 半天没做到，多半是没看见牌子：再亮一回相。打得正热闹的几步不挡视线，原地抖一抖
func _remind(dt: float) -> void:
	told += dt
	if rest > 0 or idle < 7 or told < 7:
		return
	told = 0
	if at() in ["catch", "tuck", "over"]:
		m.hud.nudge()
	else:
		m.hud.deal()


# 用手指玩的，新动作先比划给他看；后面哪一步卡住了再比划
func _demo() -> void:
	var id := at()
	var walk := id == "move"
	var stuck := idle > 6 and id != "eat" and id != "catch"
	var new := n == 0 and id in ["move", "fire", "aim", "drop", "tuck"]
	var show: bool = m.ctl.way() == "hand" and rest <= 0 and (new or stuck)
	if m.ctl.stick(0 if walk else 1) != null:
		show = false
	var kind := 0 if walk else 2 if id in ["drop", "tuck"] else 3 if id == "aim" else 1
	m.hud.demo = kind if show else -1
	# 用键盘鼠标和手柄的，把按键画在他自己旁边
	m.hud.coaching = m.ctl.way() != "hand" and rest <= 0 and (n == 0 or stuck)
	m.hud.holding = id in ["fire", "aim", "over", "ult", "burst"]
	var bs: Array = m.stage.sim.blobs
	if walk and m.stage.marks.size():
		m.hud.demo_to = (m.stage.marks[0] - bs[0].pos).normalized()
	elif id == "aim":
		m.hud.demo_to = (bs[1].pos - bs[0].pos).normalized()


# 撑爆他就毕业；自己爆了就从这一步重来
func over(w: int) -> bool:
	if w == 0 and step >= STEPS.find("over"):
		return true
	start()
	return false

extends SceneTree
# 让电脑把整个游戏真玩一遍，不画面，尽快跑。一次跑全部：tests/run.sh
#   godot --headless --fixed-fps 60 --path . -s tests/play.gd -- <场景> [参数]
# 场景：fury 八个掌柜发飙  learn 教学  nav 方向键走遍菜单  save 存档  feats 成就  abuse 乱点乱转  text 两种语言每页都摆得下
#       hands 手指怎么翻译成走和打，松手停不停得住
#       versus 切磋页和流水席  games 三种新玩法的死角
#       street 水平 从 到 [hot] 夜市  run 水平 次数 [种子 最多几桌] 流水席  combo 角色 双人组合  spar 次数 切磋打电脑
#       wake 一起扛揉回来以后  net 联机的房间  pair 联机两边走得一不一样
#       cut 换场的圈  secret 秘技和后厨  rules 八个角色的炮弹规矩  gold 金炮、对打、滚锅的蒸汽、没子弹了怎么办
# 每条结果“过”或“没过”开头；有一条没过，退出码就是 1
const PER := 5  # 一摊几关

var m: Node
var save: Node
var code := 0
# 一秒几帧，跟着 --fixed-fps 走。要等多久一律用 secs() 按秒说，别数帧：换个帧率就不对了
var rate := 60


func secs(t: float) -> int:
	return roundi(t * rate)


func _initialize() -> void:
	go.call_deferred()


# 最多等 most 秒
func until(f: Callable, most := 400.0) -> bool:
	for i in secs(most):
		if f.call():
			return true
		await process_frame
	return false


# 一路打下来攒了哪些成就、哪些数
func tell() -> void:
	save.feats()
	print(
		(
			"成就 %d 个：%s"
			% [save.d.feats.size(), " ".join(save.d.feats.map(func(f): return Feats.of(f).name))]
		)
	)
	print("计数 ", save.d.n)


# 直接写 UI 会在自动加载之前就去编译它，编不过
func ui_kit() -> Variant:
	return load("res://scripts/pages/ui.gd")


# 收炮的规则：什么留着、什么没了、接得住接不住
func tuck() -> Array:
	var ok := []
	var s := Sim.new()
	var b: Sim.Blob
	var inp := func(hold: bool, t := false) -> void:
		s._blob(
			s.blobs[0], {move = Vector2.ZERO, aim = Vector2.RIGHT, hold = hold, tuck = t}, 1 / 120.0
		)
	var ready := func(sec: float) -> void:
		s.blobs.clear()
		s.setup(0, [0, 1], false, 1, [{}, {}], {mode = "duel"})
		s.doughs.clear()
		s.blobs[0].heat = 1.0
		for i in int(sec * 120):
			inp.call(true)
	var shot := func() -> void:
		var d := Sim.Dough.new()
		d.own = 1
		d.m = 14.0
		d.g = 2.0
		d.hot = true
		d.pos = s.blobs[0].pos
		s._hit(s.blobs[0], d, Vector2.LEFT * 900)

	ready.call(1.2)
	b = s.blobs[0]
	var m0: float = b.m
	inp.call(true, true)
	ok.append(["收炮不掉肉、不开炮", b.m == m0 and s.doughs.is_empty() and b.charge < 0])
	ok.append(["收炮留得住绝活", b.heat >= 1 and b.ult_t <= 0])
	shot.call()
	ok.append(["收的那一下接得住", b.m == m0 and b.charge >= 0.8 and b.ammo == 14])
	inp.call(true, true)
	ok.append(["键还按着，不会又收一回", b.charge >= 0.8])
	inp.call(false)
	ok.append(["接住后松手就还回去", s.doughs.size() == 1 and s.doughs[0].back and s.doughs[0].m > 14])
	ready.call(0.6)
	b = s.blobs[0]
	inp.call(true, true)
	for i in 60:
		inp.call(true)
	ok.append(["收了不松手，不会自己又蓄", b.charge < 0 and b.gape <= 0])
	shot.call()
	ok.append(["收晚了照样挨打", b.m > m0])
	inp.call(false)
	inp.call(true)
	ok.append(["松开再按，重新蓄", b.charge >= 0])
	ready.call(0.6)
	b = s.blobs[0]
	inp.call(true, true)
	inp.call(false)
	for i in 30:
		inp.call(true)
	ok.append(["收空了，半秒里蓄不了", b.charge < 0])
	ready.call(0.05)
	b = s.blobs[0]
	inp.call(true, true)
	ok.append(["刚按下，还收不了", b.charge >= 0])
	ready.call(0.6)
	b = s.blobs[0]
	b.over = 0.2
	inp.call(true, true)
	ok.append(["快撑爆时不让收", b.charge >= 0])
	ready.call(0)
	b = s.blobs[0]
	for i in 60:
		inp.call(true, true)
	inp.call(false, true)
	ok.append(["先按着“收”再开炮，炮照样打得出去", s.doughs.size() == 1])
	ready.call(0)
	b = s.blobs[0]
	inp.call(true, true)
	shot.call()
	for i in 20:
		inp.call(true, true)
	ok.append(["按着“收”接住的，不会马上又收掉", b.charge >= 0.8])
	ready.call(0.6)
	b = s.blobs[0]
	inp.call(true, true)
	for i in 60:
		inp.call(true)
	b.m = b.limit + 5
	for i in 40:
		s.step(1 / 120.0, [{move = Vector2.ZERO, aim = Vector2.RIGHT, hold = true}, Sim.STILL])
	ok.append(["收空了又撑过头，按着就能蓄力保命", b.over > 0 and b.charge > 0.2])
	return ok


# 每一条都从一双干净的手开始。远近按手指的真实大小说，n 根手指各按各的编号
func hands(port: bool) -> Array:
	var ok := []
	var c := Controls.new()
	root.add_child(c)
	c.portrait = port
	c.set_process_input(false)
	c.set_process_unhandled_input(false)
	var v := root.get_visible_rect().size
	var u := c.unit
	var s := Sim.new()
	s.setup(0, [0, 1], false, 1, [{}, {}], {mode = "duel"})
	var foe := (s.blobs[1].pos - s.blobs[0].pos).normalized()
	var put := func(id: int, at: Vector2, on := true):
		var e := InputEventScreenTouch.new()
		e.index = id
		e.position = at
		e.pressed = on
		c._input(e)
		c._unhandled_input(e)
	var pull := func(id: int, at: Vector2):
		var e := InputEventScreenDrag.new()
		e.index = id
		e.position = at
		c._unhandled_input(e)
	var look := func(): return c.read(0, s, Transform2D())
	var clean := func():
		c.reset()
		c.enabled = true
		s.blobs[0].charge = -1.0
		look.call()
	var l := Vector2(v.x * 0.2, v.y * 0.7)
	var r := Vector2(v.x * 0.8, v.y * 0.7)

	clean.call()
	put.call(1, l)
	pull.call(1, l + Vector2(6, 3) * u)
	ok.append(["拇指搁着抖一抖，人不动", look.call().move == Vector2.ZERO])
	pull.call(1, l + Vector2(12, 0) * u)
	var slow: float = look.call().move.x
	pull.call(1, l + Vector2(40, 0) * u)
	ok.append(["推得越远走得越快", slow > 0.3 and slow < 0.7 and look.call().move.x > 0.99])
	pull.call(1, l + Vector2(7, 0) * u)
	ok.append(["走起来以后缩回一点还在走", look.call().move.x > 0.2])
	pull.call(1, l + Vector2(3, 0) * u)
	ok.append(["缩回中间就停", look.call().move == Vector2.ZERO])
	pull.call(1, l + Vector2(200, 0) * u)
	pull.call(1, l + Vector2(150, 0) * u)
	ok.append(["拖远了再往回带，马上掉头", look.call().move.x < 0.99])
	put.call(1, l, false)
	ok.append(["松手就停", look.call().move == Vector2.ZERO])

	clean.call()
	put.call(2, r)
	pull.call(2, r - foe * 16 * u)
	var o: Dictionary = look.call()
	ok.append(["蓄力时拇指滚一点，还是自动瞄", o.hold and o.aim.normalized().dot(foe) > 0.9])
	pull.call(2, r - foe * 45 * u)
	ok.append(["真拖出去就听手指的", look.call().aim.normalized().dot(foe) < -0.99])
	OS.delay_msec(70)
	look.call()
	s.blobs[0].charge = 0.5
	pull.call(2, r - foe.rotated(0.25) * 38 * u)
	look.call()
	put.call(2, r, false)
	o = look.call()
	ok.append(["抬手时滚一下，不带偏方向", not o.hold and o.aim.normalized().dot(foe) < -0.99])
	clean.call()
	put.call(2, r)
	look.call()
	s.blobs[0].charge = 0.2
	pull.call(2, r - foe * 60 * u)
	look.call()
	put.call(2, r, false)
	ok.append(["一甩就放，按甩的方向打", look.call().aim.normalized().dot(foe) < -0.99])
	clean.call()
	put.call(2, r)
	pull.call(2, r + foe.rotated(0.1) * 45 * u)
	ok.append(["瞄得差一点点，帮着对准", look.call().aim.normalized().dot(foe) > 0.995])

	clean.call()
	put.call(1, l)
	pull.call(1, l + Vector2(0, -40) * u)
	put.call(3, Vector2(v.x * 0.04, v.y * 0.9))
	o = look.call()
	ok.append(["手掌边碰到屏幕，照样往上走", o.move.y < -0.99 and not o.hold])
	put.call(3, Vector2.ZERO, false)
	put.call(1, l, false)
	o = look.call()
	ok.append(["都抬起来就都停", o.move == Vector2.ZERO and not o.hold])
	clean.call()
	put.call(1, l)
	pull.call(1, l + Vector2(0, -40) * u)
	put.call(2, Vector2(v.x * 0.46, v.y * 0.7))
	o = look.call()
	ok.append(["右手按过了中线，还是走归走打归打", o.move.y < -0.99 and o.hold])
	clean.call()
	put.call(2, Vector2(v.x * 0.46, v.y * 0.7))
	put.call(1, l)
	pull.call(1, l + Vector2(0, -40) * u)
	o = look.call()
	ok.append(["右手先按过中线，左手一按各归各位", o.move.y < -0.99 and o.hold])

	put.call(3, Vector2(v.x * 0.97, v.y * 0.6))
	o = look.call()
	ok.append(["两只手都在忙，手掌边插不进来", o.move.y < -0.99 and o.hold and c.stick(1).at.x < v.x * 0.5])
	clean.call()
	put.call(1, l)
	pull.call(1, l + Vector2(0, -40) * u)
	put.call(1, l + Vector2(5, 5))
	pull.call(1, l + Vector2(5, 45) * u)
	ok.append(["上回没收到抬手，同一根再按，听新的", look.call().move.y > 0.9])
	clean.call()
	c.stick_mode = Controls.FIXED
	put.call(2, Vector2(v.x * 0.46, v.y * 0.7))
	put.call(1, l)
	ok.append(["固定的摇杆，各归各位以后还在原地", c.stick(0).start == c.home(0)])
	c.stick_mode = Controls.FOLLOW

	# 收炮：拇指往上推到“收”
	clean.call()
	put.call(2, r)
	s.blobs[0].charge = 0.5
	var way := (c.tuck_spot() - r).normalized()
	pull.call(2, r + way * 60 * u)
	ok.append(["朝“收”那边瞄准，拖满了也碰不着", not look.call().tuck and look.call().hold])
	ok.append(["竖屏时“收”不在正上方", not port or absf(way.x) > 0.9])
	pull.call(2, c.tuck_spot())
	o = look.call()
	ok.append(["推到“收”上就收，不算瞄准", o.tuck and o.hold and o.aim.normalized().dot(foe) > 0.9])
	s.blobs[0].charge = 0.8
	put.call(2, r, false)
	o = look.call()
	ok.append(["接住再抬手，朝对手还回去", not o.tuck and o.aim.normalized().dot(foe) > 0.9])
	clean.call()
	put.call(2, Vector2(v.x * 0.98, 60))
	var at := c.tuck_spot()
	var in_view := Rect2(Vector2.ZERO, v).grow(-20).has_point(at)
	ok.append(["按在角上，“收”还在屏幕里", in_view and at.distance_to(r) > 60 * u])
	clean.call()
	ok.append(["没按着就没有“收”", c.tuck_spot() == Vector2.INF])
	for q in [KEY_E, KEY_SHIFT]:
		c.down = {q: 1}
		ok.append(["键盘收炮 %s" % OS.get_keycode_string(q), look.call().tuck])
	c.down = {}
	# 点得比一帧还快，也算收
	for q in [KEY_E, KEY_SHIFT]:
		for on in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = q
			e.pressed = on
			c._input(e)
		ok.append(
			["快点一下 %s 也收" % OS.get_keycode_string(q), look.call().tuck and not look.call().tuck]
		)
	for on in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = on
		c._touch_ms = -9999
		c._unhandled_input(e)
	ok.append(["快点一下右键也收", look.call().tuck and not look.call().tuck])
	s.blobs[0].charge = 0.5
	put.call(2, r)
	put.call(2, c.tuck_spot(), false)
	o = look.call()
	ok.append(["推到“收”上马上抬手，也收", o.tuck and not o.hold])
	clean.call()
	s.blobs[0].charge = 0.5
	put.call(2, r)
	pull.call(2, r + (c.tuck_spot() - r) * 1.45)
	ok.append(["甩得快、冲过了头，也收，只收一回", look.call().tuck and not look.call().tuck])
	clean.call()
	s.blobs[0].charge = 0.5
	put.call(2, r)
	look.call()
	put.call(3, c.tuck_spot())
	o = look.call()
	ok.append(["拿另一根手指点“收”，也收", o.tuck and o.hold and not look.call().tuck])
	clean.call()
	s.blobs[0].charge = 0.5
	# 接住以后拇指还搁在“收”边上：抖一抖不能又收一回
	put.call(2, r)
	pull.call(2, c.tuck_spot() + Vector2(24, 0) * u)
	var held := true
	for x in [24, 29, 34, 28, 22, 30]:
		pull.call(2, c.tuck_spot() + Vector2(x, 0) * u)
		held = held and look.call().tuck
	ok.append(["拇指在“收”边上抖，不算又推一回", held])
	pull.call(2, c.tuck_spot() + Vector2(60, 0) * u)
	ok.append(["真退出来了才算离开", not look.call().tuck])
	pull.call(2, c.tuck_spot())
	ok.append(["离开过再推上去，又能收", look.call().tuck])
	clean.call()
	s.blobs[0].charge = 0.5
	# “收”还没亮，手指已经拖到那儿了：那是在瞄准
	s.blobs[0].charge = 0.05
	put.call(2, r)
	pull.call(2, c.tuck_spot())
	var no: bool = not look.call().tuck
	s.blobs[0].charge = 0.6
	no = no and not look.call().tuck
	put.call(2, c.tuck_spot(), false)
	ok.append(["一上来就拖到那儿瞄准的，不收", no and not look.call().tuck])
	clean.call()
	s.blobs[0].charge = 0.5
	put.call(2, r)
	pull.call(2, c.tuck_spot())
	look.call()
	put.call(2, c.tuck_spot(), false)
	ok.append(["收过了再抬手，不会又收一回", not look.call().tuck])
	clean.call()
	ok.append_array(tuck())

	# 松手停得住，挨了炮照样飞出去
	var b := s.blobs[0]
	var idle := {move = Vector2.ZERO, aim = Vector2.UP, hold = false}
	var go2 := {move = Vector2.RIGHT, aim = Vector2.UP, hold = false}
	var slide := func(kick: float) -> float:
		s.setup(0, [0, 1], false, 1, [{}, {}], {mode = "duel"})
		b = s.blobs[0]
		b.pos = s.size * Vector2(0.3, 0.5)
		s.blobs[1].pos = s.size * Vector2(0.9, 0.1)
		s.doughs.clear()
		for i in 60 if kick == 0 else 1:
			s._blob(b, go2 if kick == 0 else idle, 1 / 120.0)
		b.vel.x += kick
		var from := b.pos.x
		for i in 120:
			s._blob(b, idle, 1 / 120.0)
		return b.pos.x - from
	var stop: float = slide.call(0.0)
	ok.append(["松手滑不到半个身子（%d）" % stop, stop > 5 and stop < b.r() * 0.6])
	var fly: float = slide.call(900.0)
	ok.append(["被打飞照样飞得远（%d）" % fly, fly > stop * 4])
	c.queue_free()
	return ok


# 皮磨到最薄、怪围了一圈时爆掉，揉回来得站得住：皮是新的，落在空处，头两秒谁也撑不着他
func coop_wake() -> Array:
	var ok := []
	var thin := []
	var soon := 0
	var near := 0
	var times := 0
	for n in 12:
		var s := Sim.new()
		var o := {mode = "wave", coop = true, endless = true, dishes = true}
		s.setup(n % 8, [n % 8, (n + 3) % 8], false, 70 + n, [{}, {}], o)
		var skin := s.blobs[0].limit
		var brains := [Brain.new(0, 0.4, n), Brain.new(1, 0.7, 40 + n)]
		var inp := [{}, {}]
		var up := -1.0
		for t in 120 * 90:
			if s.over:
				break
			if t % (120 * 28) == 120 * 27 and not s.blobs[0].dead:
				s.blobs[0].limit = 116.0
				s.blobs[0].m = 180.0
			if t % 2 == 0:
				for i in 2:
					inp[i] = brains[i].act(s, Pair.BEAT)
			s.step(1.0 / 120, inp)
			for e in s.events:
				if e.k == "back" and e.b == 0:
					up = s.t
					times += 1
					thin.append(s.blobs[0].limit < skin)
					for q in s.mobs:
						near += int(not q.dead and q.pos.distance_to(e.pos) < q.r() + 70)
				elif e.k == "bust" and e.b == 0 and up >= 0:
					soon += int(s.t - up < 3.5)
			s.events.clear()
	ok.append(["揉回来 %d 回，皮都是新的" % times, times > 15 and not true in thin])
	ok.append(["落地时没踩在怪身上", near == 0])
	ok.append(["三秒半之内没再爆", soon == 0])
	return ok


# 一条假的线，两头各一个 Wire，这头说的那头收
class Wire:
	var far: Wire
	var got: Array = []
	var shut := false

	func host(_back := false) -> void:
		got.append("rK7Q3")

	func join(_room: String) -> void:
		got.append("o1")
		far.got.append("o0")

	func say(s: String) -> void:
		if not shut:
			far.got.append("t" + s)

	func put(s: String) -> void:
		if not shut:
			far.got.append("p" + s)

	func leave() -> void:
		pass

	func take() -> String:
		var s := "\n".join(got)
		got = []
		return s


func net_pals(v := "1") -> Array:
	var two := []
	for i in 2:
		var n := Net.new()
		n.wire = Wire.new()
		n.me = {v = "1" if i == 0 else v, who = 2 + i, wear = i, hat = "bow"}
		var log := []
		n.set_meta("log", log)
		n.begin.connect(func(go: Dictionary): log.append(go))
		n.gone.connect(func(w: String): log.append(w))
		two.append(n)
	two[0].wire.far = two[1].wire
	two[1].wire.far = two[0].wire
	two[0].pick = {duo = 3, arena = -1}
	two[0].open()
	two[0].tick(0.02)
	two[1].join("k7q3")
	return two


func net_go(two: Array, t: float) -> void:
	for i in roundi(t * 60):
		for n in two:
			n.tick(1.0 / 60)


func net_room() -> Array:
	var ok := []
	var two := net_pals()
	var a: Net = two[0]
	var b: Net = two[1]
	ok.append(["开出房号", a.state == Net.WAITING and a.code == "K7Q3"])
	net_go(two, 1)
	var both := a.state == Net.LINKED and b.state == Net.LINKED
	ok.append(["接上了，各有各的座位", both and a.seat == 0 and b.seat == 1])
	ok.append(["知道对面是谁、穿什么", a.them == b.me and b.them == a.me])
	ok.append(["玩法听开房的", b.pick.duo == 3 and b.pick.arena == -1])
	ok.append(["量出延迟", a.rtt > 0 and a.rtt < 0.1])
	a.agree(true)
	net_go(two, 0.2)
	ok.append(["只有一边按，开不了", a.get_meta("log").is_empty() and b.ready[0]])
	a.agree(false)
	b.agree(true)
	a.agree(true)
	net_go(two, 0.2)
	var la: Array = a.get_meta("log")
	var lb: Array = b.get_meta("log")
	var one := la.size() == 1 and lb.size() == 1
	ok.append(["两边都按才开", one])
	ok.append(["拿到的一模一样", one and str(la[0]) == str(lb[0])])
	ok.append(["随便挑的场地也说定了", la[0].arena >= 0 and la[0].arena < 8])
	ok.append(["开打以后要重新按", a.ready == [false, false] and b.ready == [false, false]])
	# 对面先开打，操作先到，等我这边开了还在
	a.pair(1).feed({move = Vector2.RIGHT, aim = Vector2.ZERO, hold = true})
	net_go(two, 0.2)
	var mine := b.pair(1)
	var got := []
	for i in 9:
		if mine.hungry():
			mine.feed({move = Vector2.ZERO, aim = Vector2.ZERO, hold = false})
		if mine.step():
			got.append(mine.now[0].hold)
	ok.append(["先到的操作留着", got.size() > 0 and got[-1] == true])
	for s in [  # 乱来的
		"t",
		"t{",
		"t[]",
		't{"me":3}',
		't{"me":{"v":"1","who":99,"wear":-4,"hat":7}}',
		't{"me":{"v":"1","who":[7],"wear":{},"hat":[]}}',
		't{"me":{"v":"1","who":99,"wear":-4,"hat":7}}',
		't{"pick":{"duo":99}}',
		't{"go":{"duo":-3}}',
		"p",
		"p!!!",
		"pAQ==",
		"pAQEBAQEBAQEBAQEB",
		"z",
	]:
		a.wire.got.append(s)
	net_go(two, 0.2)
	ok.append(["乱来的话弄不崩", a.state == Net.LINKED and a.them.who == 7 and a.them.wear == 0])
	ok.append(["进房的改不了玩法，也喊不了开始", a.pick.duo == 3 and la.size() == 1])
	ok.append(["认不得的行头不戴", a.them.hat == "" and b.them.hat == "bow"])
	b.wire.shut = true
	net_go([a], Net.QUIET + 0.5)
	ok.append(["对面没动静，先等着", a.state == Net.LINKED and a.heard > Net.QUIET])
	b.wire.shut = false
	net_go(two, 0.3)
	ok.append(["又有动静了，接着打", a.state == Net.LINKED and a.heard < 0.1])
	a._told({away = true})
	b.wire.shut = true
	net_go([a], Net.DEAD + 5)
	ok.append(["说了是切出去的，多等他一会儿", a.state == Net.LINKED and a.away])
	a._told({part = 40})
	ok.append(["知道他还在下载", a.part == 40])
	a._told({part = -1})
	a._told({away = false})
	b.wire.shut = false
	net_go(two, 0.3)
	b.wire.shut = true
	net_go([a], Net.DEAD + 1)
	ok.append(["一直没动静，就散了", a.state == Net.OFF and str(la[-1]) == "left"])
	two = net_pals("2")
	net_go(two, 0.5)
	for n in two:
		ok.append(["版本不一样，说清楚", n.get_meta("log") == ["version"] and n.state == Net.OFF])
	# 这一张拿别的软件认过，认出来就是这个网址
	ok.append(["二维码", hash(str(Qr.make("https://bun.muquew.com/#K7Q3"))) == 3692145246])
	return ok


# 两台假设备隔着一条假的网对打。delay 单程几毫秒，jitter 忽快忽慢多少，loss 丢几成，fps 两边各多少帧
func net_run(
	o: Dictionary, delay: float, jitter: float, loss: float, fps: Array, lag := 3, sour := false
) -> Dictionary:
	var g := RandomNumberGenerator.new()
	g.seed = hash([o.mode, delay, loss])
	var sims := []
	var pairs := []
	var brains := []
	for i in 2:
		var s := Sim.new()
		s.setup(3, [o.get("a", 0), o.get("b", 4)], false, 99, [{}, {}], o.duplicate(true))
		sims.append(s)
		pairs.append(Pair.new(i, lag))
		brains.append(Brain.new(i, 0.8, 7 + i))
	var air := [[], []]  # 路上的包：[几时到, 内容]
	var acc := [0.0, 0.0]
	var due := [0.0, 0.0]
	var t := 0.0
	var held := [0.0, 0.0]
	var ends := [0.0, 0.0]
	var bytes := 0
	var most: float = 40000 if o.has("coop") else 120000  # 一起扛没有尽头，扛一会儿就行
	while t < most and not (sims[0].over and sims[1].over):
		t += 1.0
		for i in 2:
			var p: Pair = pairs[i]
			var s: Sim = sims[i]
			for q in air[i].filter(func(q): return q[0] <= t):
				p.unpack(q[1], delay / 1000 / Pair.BEAT)
			air[i] = air[i].filter(func(q): return q[0] > t)
			if t < due[i]:
				continue
			due[i] += 1000.0 / fps[i]
			acc[i] += minf(1.0 / fps[i], 0.05) * p.pace
			while acc[i] >= Pair.BEAT and not s.over:
				if p.hungry():
					p.feed(brains[i].act(s, Pair.BEAT))
				if not p.step():
					held[i] += 1000.0 / fps[i]
					acc[i] = Pair.BEAT
					break
				acc[i] -= Pair.BEAT
				for k in 2:
					if not s.over:
						s.step(1.0 / 120, p.now)
						s.events.clear()
				if sour and i == 1 and p.beat == 200:
					s.blobs[0].m += 1
				p.check(s)
				if s.over:
					ends[i] = t
			var b := p.pack()
			bytes += b.size()
			if g.randf() >= loss:
				air[1 - i].append([t + delay + g.randf() * jitter, b])
	var both: Array = pairs[0]._sums.keys().filter(func(n): return pairs[1]._sums.has(n))
	return {
		same =
		(
			Pair.digest(sims[0]) == Pair.digest(sims[1])
			if sims[0].over
			else (
				both.size() > 50
				and both.all(func(n): return pairs[0]._sums[n] == pairs[1]._sums[n])
			)
		),
		over = sims[0].over and sims[1].over,
		torn = pairs[0].torn or pairs[1].torn,
		held = maxf(held[0], held[1]) / maxf(1, t),
		apart = absf(ends[0] - ends[1]),
		rate = bytes / maxf(1, t) * 1000 / 2,
		t = t / 1000,
	}


func net_duel() -> Array:
	var ok := []
	for o in [
		{mode = "duel"},
		{mode = "ball", goals = 3, a = 2, b = 5},
		{mode = "scale", goals = 3, a = 3, b = 6},
		{mode = "bomb", goals = 3, a = 1, b = 7},
		{mode = "ring", goals = 3, a = 4, b = 4},
		{mode = "rally", goals = 5},
		{mode = "wave", coop = true, endless = true, a = 6, b = 2},
	]:
		o.dishes = true
		var r := net_run(o, 16, 8, 0.02, [60, 60])
		ok.append(
			[
				(
					"%s：两边一样，打了 %d 秒，等了 %.1f%%"
					% ["一起扛" if o.has("coop") else o.mode, r.t, r.held * 100]
				),
				r.same and not r.torn and r.held < 0.02
			]
		)
	for q in [
		["60 帧对 144 帧", 16, 8, 0.02, [60, 144], 3, 0.03],
		["30 帧对 120 帧", 20, 8, 0.02, [30, 120], 4, 0.06],
		["丢三成", 25, 10, 0.3, [60, 60], 4, 0.2],
		["单程 80 毫秒", 80, 20, 0.05, [60, 60], 8, 0.05],
		["单程 180 毫秒、忽快忽慢", 180, 80, 0.1, [60, 60], 14, 0.4],
	]:
		var r := net_run({mode = "duel", dishes = true}, q[1], q[2], q[3], q[4], q[5])
		ok.append(
			[
				(
					"%s：还是一样，等了 %.1f%%，差 %d 毫秒打完，一秒 %.1f KB"
					% [q[0], r.held * 100, r.apart, r.rate / 1024]
				),
				r.same and not r.torn and r.held < q[6]
			]
		)
	var bad := net_run({mode = "duel"}, 16, 8, 0.02, [60, 60], 3, true)
	ok.append(["有一边算岔了，马上发现", bad.torn])
	var odd := {move = Vector2(0.333, -0.777), aim = Vector2(-3, 0.01), hold = true, tuck = true}
	var once := Pair._at(Pair.press(odd), 0)
	ok.append(["压一回和压两回一个样", Pair.press(once) == Pair.press(odd)])
	ok.append(
		[
			"压过还是那个意思",
			(
				once.move.distance_to(odd.move) < 0.01
				and once.aim.distance_to(odd.aim.normalized()) < 0.001
				and once.hold
				and once.tuck
			)
		]
	)
	var p := Pair.new(0, 3)
	for junk in [
		PackedByteArray(),
		PackedByteArray([1, 2, 3]),
		PackedByteArray(range(18)),
		PackedByteArray(range(200))
	]:
		p.unpack(junk)
	ok.append(["乱七八糟的包不会弄崩它", not p.step()])
	return ok


func show(ok: Array) -> void:
	for x in ok:
		print("过  " if x[1] else "没过 ", x[0])
	if ok.any(func(x): return not x[1]):
		code = 1


func go() -> void:
	await process_frame
	rate = roundi(1 / root.get_process_delta_time())
	var a := OS.get_cmdline_user_args()
	save = root.get_node("/root/Save")
	save.disk = false
	save.d = save.fresh()
	save.d.seen["learn"] = true
	save.d.seen["open"] = true
	save.d.lang = OS.get_environment("BUN_LANG") if OS.get_environment("BUN_LANG") else "zh"
	if a[0] in ["nav", "abuse"]:
		for k in 7:
			save.d.seen["join%d" % k] = true
			save.d.seen["end"] = true
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	match a[0]:
		"street":  # 从第几摊打到第几摊，看每关要几次。street 水平 从 到 [hot]。剧情也照常点过去
			var sk := float(a[1])
			var hot := a.size() > 4
			var from := int(a[2])
			var to := int(a[3])
			var line := ""
			var t0 := 0.0
			var all := 0
			var died := ""
			for i in 8 * PER if hot else from * PER:
				save.d.map["%d-%d" % [i / PER, i % PER]] = 1
			if hot:
				save.d.spicy = true
				for i in from * PER:
					save.d.hot["%d-%d" % [i / PER, i % PER]] = 1
			m.at = Vector2i(from, 0)
			m.market()
			var tries := 0
			while m.at.x < to:
				save.d.who = (
					(m.at.x * PER + m.at.y + tries) % 8
					if save.has_char((m.at.x * PER + m.at.y + tries) % 8)
					else 0
				)
				m._go_solo()
				m.skip = true
				if not await until(func(): return m.stage.state == "fight"):
					died = "开不了局"
					break
				m.stage.brains[0] = Brain.new(0, sk)
				if not await until(func(): return m.screen == "result", 300):
					died = "打不完"
					break
				tries += 1
				t0 += m.log.t
				all += 1
				if m.last_result.w == 1:
					if tries >= 12:
						died = "12 次没过"
						break
					m._home()
					continue
				line += (
					"%d-%d:%d次%d星 " % [m.at.x + 1, m.at.y + 1, tries, save.count(m.last_result.got)]
				)
				tries = 0
				var was: Vector2i = m.at
				if m.last_result.scene != "":
					m._scene_next()
					for k in 60:
						if m.screen == "story" and m.story.card:
							m.story._done()
						elif m.screen == "story":
							m.story.tap()
						await process_frame
				if was == Vector2i(7, 3):
					break
				if m.at == was:
					m._step_on()
					m.market()
				await process_frame
			tell()
			print(
				(
					"水平 %.2f%s：%s%s  共 %d 场，净打 %.0f 秒，铜板 %d，停在 %s"
					% [
						sk,
						"辣" if hot else "",
						line,
						"【%s %s】" % [m.at, died] if died else "",
						all,
						t0,
						save.d.coin,
						m.screen,
					]
				)
			)
		"run":  # 流水席一直吃到散席
			var sk := float(a[1])
			var out := []
			var secs := 0.0
			var tables := 0
			for k in int(a[2]):
				m.pages.day = ""
				save.d.run = Feast.open(k % 8, 100 + k + (int(a[3]) if a.size() > 3 else 0) * 50)
				m.pages.pick()
				var r: Dictionary = save.d.run
				while true:
					var of := Feast.offers(r)
					if of.size():
						Feast.take(r, of[k % of.size()].id)
					var over := false
					while true:
						m.pages.fight()
						m.skip = true
						if not await until(func(): return m.stage.state == "fight"):
							print("卡住")
							quit(1)
							return
						m.stage.brains[0] = Brain.new(0, sk)
						if not await until(func(): return m.screen == "result"):
							print("打不完")
							quit(1)
							return
						secs += m.log.t
						tables += 1
						if m.last_result.w == 0:
							break
						if m.last_result.eaten == "":
							over = true
							break
					if over or r.n >= (int(a[4]) if a.size() > 4 else 40):
						break
				out.append(r.n)
			tell()
			print("水平 %.2f 吃到第几桌散席：%s  每桌 %.0f 秒" % [sk, out, secs / tables])
		"combo":  # 每个角色对每个角色，六种双人玩法轮着来，顺便带上各种配料
			var n := 0
			var i := int(a[1])
			var bad := 0
			for j in 8:
				save.d.duo = j % 6
				save.d.p1 = i
				save.d.p2 = j
				save.d.arena = (i * 3 + j) % 8
				m._go_duo()
				m.opt.adds = [
					{Data.adds[i * 2].id: 1, Data.adds[j].id: 1}, {Data.adds[8 + j].id: 1}
				]
				m.skip = true
				var n0 := n
				while m.screen != "result":
					if m.stage.state == "fight" and m.stage.brains[0] == null:
						m.stage.brains = [Brain.new(0, 0.6), Brain.new(1, 0.6)]
					n += 1
					await process_frame
					if n - n0 > secs(480):
						print("超时 %d 对 %d 玩法 %d 比分 %s" % [i, j, save.d.duo, m.stage.sim.score])
						bad += 1
						break
				m.stage.state = "off"
				m.versus()
			print("组合 %s 跑完，%.0f 分钟游戏时间，超时 %d" % [a[1], n / 3600.0, bad])
		"learn":  # 机器人照着提示把教学走完。learn [hand|key|pad] 是假装用什么在玩
			var dev: String = a[1] if a.size() > 1 else "hand"
			save.d.seen.clear()
			m._first(m.pages.feast)
			var seen := []
			var at := [null]
			var hop := []
			var show := []
			var glow := []
			var again := [0]
			var fat := [0.0, 0.0]
			m.ctl.by_hand = dev == "hand"
			m.ctl.pad_used = dev == "pad"
			var wrong := [0]  # 换一种瞄法那步，用老办法打的不算
			var calm := [0]
			var burst := [false]
			var bite := [0]  # 上一回挨打、接炮、吃东西、开炮是第几帧，那时胖瘦变一截是应该的
			var dealt := {}  # 哪一步的牌子在中间亮过几回相
			var beside := [false]  # 按键有没有画到人旁边
			var last := [99.0]
			m.stage.event.connect(
				func(e: Dictionary):
					if e.k in ["hit", "catch", "eat", "shoot"]:
						bite[0] = Engine.get_process_frames()
			)
			var coach := func():
				if m.study == null:
					return true
				var study = m.study
				var s: Sim = m.stage.sim
				var b := s.blobs[0]
				var f := s.blobs[1]
				# 换步骤时胖瘦也不许一下跳过去
				if not study.step in seen:
					seen.append(study.step)
					for i in 2:
						var jump: bool = fat[i] > 0 and absf(s.blobs[i].m - fat[i]) > 12
						if jump and Engine.get_process_frames() - bite[0] > 2:
							hop.append("换到第 %d 步体重跳了" % study.step)
				fat[0] = b.m
				fat[1] = f.m
				if study.at() == "ult" and study.n == 0 and b.heat >= 1 and f.heat < 1:  # 哪根手指该变橙
					glow.clear()
					for w in [[false, false], [true, false], [true, true]]:
						m.hud.duo = w[0]
						m.ctl.both = w[1]
						glow.append(range(4).filter(m.hud._hot_hand))
					m.hud.duo = false
					m.ctl.both = false
				if m.hud.card.visible and last[0] < 0.3 and m.hud.card_t >= 0.3 and m.shut < 0.4:
					var up: bool = absf(m.hud.card.position.y / m.view.y - 0.42) < 0.06
					if up:
						dealt[study.step] = dealt.get(study.step, 0) + 1
				last[0] = m.hud.card_t
				beside[0] = beside[0] or m.hud.coach.visible
				if m.hud.demo >= 0 and not m.hud.demo in show:
					show.append(m.hud.demo)
				# 陪练不许瞬移：一帧最多挪他自己走得出来的那点路
				if at[0] and at[0].distance_to(f.pos) > 60:
					hop.append("第 %d 步 %.0f" % [study.step, at[0].distance_to(f.pos)])
				at[0] = f.pos
				# 最后一步先一炮不打，还往他脚下扔面团：没人打他就不许爆
				if study.at() == "burst" and m.stage.state == "fight" and calm[0] < secs(10):
					calm[0] += 1
					if calm[0] % secs(1) == secs(0.5):
						s.add_dough(f.pos, 9.0, 0.0)
					if f.over > 0 or f.dead:
						burst[0] = true
					if calm[0] == secs(10) and f.pos.distance_to(s.seat(1, 2)) > 20:
						hop.append("被打退了没走回来")
					m.stage.brains[0] = Puppet.new(
						{move = Vector2.ZERO, aim = Vector2.UP, hold = false}
					)
					return false
				if study.at() == "over" and b.dead:
					again[0] = 1
				elif study.at() == "over" and again[0] == 1 and m.stage.state == "fight":
					again[0] = 2
				if m.stage.state != "fight":
					return false
				if study.at() == "over" and again[0] == 0:  # 头一回故意不吐，爆给他看
					m.stage.brains[0] = Puppet.new(
						{move = Vector2.ZERO, aim = Vector2.UP, hold = false}
					)
					return false
				var o := {move = Vector2.ZERO, aim = f.pos - b.pos, hold = false}
				match study.at():
					"move":
						if m.stage.marks.size():
							o.move = (m.stage.marks[0] - b.pos).normalized()
					"fire", "burst":
						o.hold = b.charge < 0.8
					"aim":
						o.hold = b.charge < 0.8
						if o.hold:  # 头一炮故意用错的瞄法
							m.ctl.own = (dev != "key") == (wrong[0] > 0)
						elif study.n == 0 and wrong[0] == 0:
							wrong[0] = 1
						elif study.n and not m.ctl.own == (dev != "key"):
							wrong[0] = 2
					"drop":
						o.hold = true
						o.tuck = b.charge > 0.4
					"ult":
						o.hold = b.charge < 1.0
					"eat":
						for d in s.doughs:
							if not d.hot:
								o.move = (d.pos - b.pos).normalized()
					"catch":
						var d := Brain._incoming(s, b)
						o.hold = (
							b.charge >= 0 and b.charge < 0.95
							or d != null and Brain._eta(b, d) < 0.1
						)
					"tuck":
						var d := Brain._incoming(s, b)
						o.hold = not b.caught and not b.tucked
						o.tuck = d != null and Brain._eta(b, d) < 0.12
					"over":
						o.hold = b.charge < 0.3
				m.ctl.enabled = false
				m.stage.brains[0] = Puppet.new(o)
				return false
			var ok := await until(coach, 120)
			await create_timer(0.3).timeout
			print("过   陪练没有瞬移" if hop.is_empty() else "没过 陪练瞬移了 ", hop)
			print("过   没吐出来就从这一步重来" if again[0] == 2 else "没过 没从这一步重来")
			var lit := glow == [[1], [0], [2]]
			print("过   绝活满了，开炮那根手指变橙" if lit else "没过 手指没变橙 ", glow)
			var card: bool = (
				dealt.size() == 10 and dealt.get(9, 0) > 1 and beside[0] == (dev != "hand")
			)
			print("过   每一步的牌子都在中间亮过相，没动静会再亮" if card else "没过 牌子没亮相 ", dealt, beside)
			var hands: bool = (
				show == ([0, 1, 3, 2] if dev == "hand" else []) and again[0] == 2 and lit
			)
			print("过   该比划的手势都比划过" if hands else "没过 没比划手势 ", show)
			var fine: bool = calm[0] >= secs(10) and not burst[0]
			print("过   没人打他就不会爆" if fine else "没过 没人打他就爆了 %d" % calm[0])
			print("过   换瞄法那步要真换了才算" if wrong[0] == 1 else "没过 换瞄法那步没管")
			code = 0 if ok and hop.is_empty() and fine and hands and card and wrong[0] == 1 else 1
			print("过   教学走完 " if ok else "没过 教学卡住 ", seen, " 到了 ", m.screen, " 行头 ", save.d.hats)
		"nav":  # 只用方向键和回车走遍菜单
			var key := func(k: int) -> void:
				var e := InputEventKey.new()
				e.physical_keycode = k
				e.pressed = true
				root.push_input(e)
				await process_frame
				await process_frame
			for i in 9:
				save.d.map["%d-%d" % [i / PER, i % PER]] = 1
			m.at = Vector2i(2, 1)
			m.title()
			var ok := []
			var go := func(l: Array) -> void:
				for k in l:
					await key.call(k)
			# 背后的街走两圈：摊子只许在屏幕外头出来、收走，一个挨一个，不许断
			var st: Control = m.street
			var see := {}
			var bad := ""
			for i in 4400:
				st._step(0.05)
				var on := []
				for k in 8:
					var n: Control = st.stalls[k].node
					var x: float = n.position.x + st.row.position.x
					if n.visible:
						on.append(x)
					if (
						see.has(k)
						and see[k] != n.visible
						and x > -355 * st.k
						and x < st.size.x + 355 * st.k
					):
						bad = "第 %d 个在 %d 处闪了一下" % [k, x]
					see[k] = n.visible
				on.sort()
				for k in range(1, on.size()):
					if absf(on[k] - on[k - 1] - st.gap) > 1:
						bad = "摊子之间断开了"
			ok.append(["首页的街走了 %.1f 圈，没有闪 %s" % [st.cam / 8, bad], bad == "" and st.cam > 12])
			await go.call([KEY_RIGHT, KEY_ENTER])
			ok.append(["回车进夜市", m.screen == "market"])
			await go.call([KEY_RIGHT])
			m.at = Vector2i(2, 1)
			m.market()
			await go.call([KEY_UP])
			var over: float = m.hand_at.y
			ok.append(["从开打往上，先到关卡那排", over > m.view.y * 0.3 and over < m.view.y * 0.85])
			await go.call([KEY_ENTER])
			ok.append(["方向键能换关", m.screen == "market" and m.at != Vector2i(2, 1)])
			var p0: int = save.d.who
			for q in m._buttons():
				if q.global_position.y > m.view.y * 0.7 and q.size.x < 100:
					m.hand = q
					m.hand_at = m._mid_of(q)
					break
			await go.call([KEY_ENTER])
			ok.append(["选到换角色的箭头", save.d.who != p0])
			await go.call([KEY_ESCAPE])
			ok.append(["返回标题", m.screen == "title"])
			for t in [["流水席", "feast"], ["切磋", "versus"], ["点心谱", "book"]]:
				m.title()
				m.hand = null
				for k in ["feast", "versus", "book"].find(t[1]) + 1:
					await key.call(KEY_RIGHT)
				await go.call([KEY_ENTER])
				ok.append([t[0], m.screen == t[1]])
				await go.call([KEY_ESCAPE])
				ok.append([t[0] + "返回", m.screen == "title"])
			m.pages.from = "title"
			m.pages.book()
			m.pages.closet()
			await go.call([KEY_ESCAPE])
			ok.append(["行头退回标题", m.screen == "title"])
			m.story.play("join1", m.market)
			for k in 12:
				if m.screen == "story":
					await key.call(KEY_ENTER)
			ok.append(["剧情完了回到地图", m.screen == "market"])
			m.title()
			m.wall.open()
			ok.append(["翻到成就", m.screen == "wall"])
			await go.call([KEY_ESCAPE])
			ok.append(["成就返回", m.screen == "title"])
			m.about.show()
			await go.call([KEY_ESCAPE])
			ok.append(["作者页返回", m.screen == "title"])
			m.pages.move()
			await go.call([KEY_ESCAPE])
			ok.append(["搬家退回设置", m.screen == "options"])
			for pg in [
				"title",
				"wall",
				"nums",
				"about",
				"options",
				"move",
				"versus",
				"feast",
				"book",
				"closet",
				"market",
			]:  # 每一页从头一个按钮出发，方向键要够得着所有按钮
				m.title()
				await process_frame
				match pg:
					"wall":
						m.wall.open()
					"nums":
						m.wall.open()
						m.wall.nums = true
						m.wall.show()
					"about":
						m.about.show()
					"options":
						m.pages.options()
					"move":
						m.pages.move()
					"versus":
						m.versus()
					"feast":
						m.pages.feast()
					"book":
						m.pages.book()
					"closet":
						m.pages.book()
						m.pages.closet()
					"market":
						m.market()
				await process_frame
				await process_frame
				for b in m._buttons():  # 就地调的那几样，当它们都调到头了，按一下就挪走
					if b.has_meta("nudge"):
						b.remove_meta("nudge")
				var seen := [m._hand()]
				var qi := 0
				while qi < seen.size():
					for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
						m.hand = seen[qi]
						m.hand_at = m._mid_of(m.hand)
						m._move_hand(d)
						if not m.hand in seen:
							seen.append(m.hand)
					qi += 1
				var lost: Array = m._buttons().filter(func(b): return not b in seen)
				var where := func(b):
					return (
						"%s@%s"
						% [b.text if b is Button else b.get_meta("k", "?"), b.global_position]
					)
				ok.append(
					[
						"%s 页 %d 个按钮都够得着 %s" % [pg, m._buttons().size(), " ".join(lost.map(where))],
						lost.is_empty()
					]
				)
				# Tab 走一圈：每个按钮正好停一回，再回到出发的地方；Shift+Tab 倒着走一样
				m.hand = null
				m.nav = false
				await key.call(KEY_TAB)
				var from: Control = m.hand
				ok.append([pg + " 页头一下 Tab 只亮出光标", m.nav and from == m._hand()])
				ok.append([pg + " 页不停在返回上", from == null or from.get_meta("k", "") != "back"])
				for back in [false, true]:
					var ring := []
					for k in m._buttons().size():
						ring.append(m._hand())
						var e := InputEventKey.new()
						e.physical_keycode = KEY_TAB
						e.shift_pressed = back
						e.pressed = true
						root.push_input(e)
					var once := ring.all(func(b): return ring.count(b) == 1)
					var home: bool = m._hand() == ring[0]
					ok.append(
						[pg + (" 页 Shift+Tab" if back else " 页 Tab") + " 走一圈不重不漏", once and home]
					)
			# 音量、档位：左右键就地调，到头了才挪走
			var pad := func(k: int) -> void:
				var e := InputEventJoypadButton.new()
				e.button_index = k
				e.pressed = true
				root.push_input(e)
				await process_frame
				await process_frame
			m.pages.options()
			await process_frame
			m.nav = true
			var knobs: Array = m._buttons().filter(func(b): return b.has_meta("nudge"))
			var vol: Control = knobs.filter(func(b): return b.get_meta("v") == 4)[0]
			m.hand = vol
			await go.call([KEY_LEFT, KEY_LEFT])
			ok.append(["左键把音量调小两格", m._hand() == vol and vol.get_meta("v") == 2])
			await go.call([KEY_RIGHT, KEY_RIGHT, KEY_RIGHT])
			ok.append(["右键调到最大", m._hand() == vol and vol.get_meta("v") == 5])
			await go.call([KEY_RIGHT])
			ok.append(["到头了再按就挪到旁边", m._hand() != vol])
			m.hand = null
			var tongue: int = Lang.now  # 有时从英文那头跑
			await go.call([KEY_LEFT if tongue else KEY_RIGHT])
			var other := 1 - tongue
			ok.append(["语言也能左右换", Lang.now == other and m._hand().get_meta("v") == other])
			await go.call([KEY_RIGHT if tongue else KEY_LEFT])
			ok.append(["换回来，光标还在语言上", Lang.now == tongue and m._hand().get_meta("v") == tongue])
			# 手柄 LB、RB 和 PageUp、PageDown 翻页签、换摊
			m.title()
			m.pages.book()
			await pad.call(JOY_BUTTON_RIGHT_SHOULDER)
			ok.append(["RB 翻到行头", m.screen == "closet"])
			await go.call([KEY_PAGEDOWN])
			ok.append(["PageDown 翻到成就", m.screen == "wall"])
			await pad.call(JOY_BUTTON_LEFT_SHOULDER)
			await pad.call(JOY_BUTTON_LEFT_SHOULDER)
			await pad.call(JOY_BUTTON_LEFT_SHOULDER)
			ok.append(["LB 翻过头，绕到战绩", m.screen == "wall" and m.wall.nums])
			m.at = Vector2i(1, 0)
			m.market()
			await pad.call(JOY_BUTTON_LEFT_SHOULDER)
			ok.append(["夜市里 LB 换摊", m.at.x == 0])
			show(ok)
		"text":  # 每种语言、每种屏幕、每一页：字没有画出屏幕、没有撑出按钮、也没有缩到看不清
			# 直接写类名会赶在自动加载之前编译，编不过
			var ok := []
			var ui: Variant = ui_kit()
			for wh in [
				Vector2i(1600, 900), Vector2i(1200, 900), Vector2i(900, 1600), Vector2i(900, 1200)
			]:
				root.size = wh
				await process_frame
				await process_frame
				for lang in Lang.codes:
					var over := {}
					var pages := [0]
					ui.tiny = {}
					var look := func(at: String) -> void:
						await process_frame
						await process_frame
						pages[0] += 1
						var q: Array = [m.root]
						while q.size():
							var c: Node = q.pop_back()
							q.append_array(c.get_children())
							if not c is Control or not c.is_visible_in_tree():
								continue
							var r: Rect2 = c.get_global_rect()
							var word: String = c.text if c is Label or c is Button else ""
							if word == "":
								continue
							var room: float = c.size.x - 20 if c is Button else 1e9
							var z: int = c.get_theme_font_size("font_size")
							var mid := HORIZONTAL_ALIGNMENT_CENTER
							var need: Vector2 = ui.font.get_multiline_string_size(word, mid, -1, z)
							if r.position.x < -1 or r.end.x > m.view.x + 1 or need.x > room:
								over["%s “%s”" % [at, word.replace("\n", " ")]] = 1
					m.speak(lang)
					m.title(true)
					await look.call("标题")
					m.pages.options()
					await look.call("设置")
					m.pages.move()
					await look.call("搬家")
					for i in 8 * PER:
						save.d.map["%d-%d" % [i / PER, i % PER]] = 7
					for hot in [false, true]:
						save.d.spicy = hot
						for i in 8 * PER:
							m.at = Vector2i(i / PER, i % PER)
							m.market()
							await look.call("夜市 %d-%d" % [i / PER + 1, i % PER + 1])
					save.d.spicy = false
					m.at = Vector2i.ZERO
					for k in 6:
						save.d.duo = k
						for j in 8:
							save.d.p1 = j
							save.d.p2 = 7 - j
							save.d.arena = j
							save.d.versus = j % 5
							m.spar.tab = j % 4
							m.versus()
							await look.call("切磋")
					m.spar.tab = 0
					for j in 8:
						m.pages.see = j
						m.pages.book()
						await look.call("点心谱")
						m.pages.closet()
						await look.call("行头")
					save.d.run = {
						seed = 5,
						who = 0,
						n = 4,
						picks = 5,
						adds = ["chili", "fire", "yeast"],
						taken = {},
						day = "",
						pick = true,
						lost = 1,
						bet = false,
						more = 0,
					}
					m.pages.feast()
					await look.call("流水席")
					m.pages.pick()
					await look.call("挑配料")
					save.d.run = {}
					for g in 10:
						m.wall.nums = false
						m.wall.group = g
						m.wall.show()
						await look.call("成就")
					m.wall.nums = true
					m.wall.show()
					await look.call("战绩")
					m.about.show()
					await look.call("作者")
					m.host = "itch"
					m.about.show()
					await look.call("作者，平台版")
					m.host = ""
					m.wall.nums = false
					for id in load("res://scripts/pages/story.gd").S:
						m.story.play(id, m.market, true)
						for k in 14:
							if m.screen != "story":
								break
							await look.call("故事 " + id)
							if m.story.card:
								m.story._done()
								break
							m.story.tap()
							m.story.tap()
					for q in Lang.rows:  # 打的时候冒出来的提示不好一条条等，直接按宽度量
						if q.begins_with("tip.") or q.begins_with("learn."):
							ui.fit(
								Lang.t(q),
								46,
								m.view.x - 110 - (180 if q.begins_with("learn.") else 0)
							)
					for q in ui.tiny:
						over["%s 缩太小 %s" % [q, ui.tiny[q]]] = 1
					save.d.map.clear()
					ok.append(
						[
							(
								"%s %dx%d 看了 %d 页，字%s"
								% [
									lang,
									wh.x,
									wh.y,
									pages[0],
									(
										"都摆得下"
										if over.is_empty()
										else "没摆好：" + "、".join(over.keys().slice(0, 12))
									)
								]
							),
							over.is_empty()
						]
					)
			show(ok)
		"save":  # 旧存档搬过来、坏存档、花色
			var ok := []
			var c := {stars = [3, 2, 1, 0, 0, 0, 0, 0]}
			save.d = save.fresh()
			save._old(c)
			save.mend()
			ok.append(
				[
					"旧版打过三笼，三个摊都算过",
					(
						save.reached() == 3
						and save.has_char(3)
						and not save.has_char(4)
						and save.at() == Vector2i(3, 0)
					)
				]
			)
			c.stars = [1, 1, 1, 1, 1, 1, 1, 1]
			save.d = save.fresh()
			save._old(c)
			save.mend()
			ok.append(["旧版通关的还是通关", save.reached() == 8 and save.has_char(7)])
			m.at = save.at()
			m.market()
			ok.append(["能开加辣", m.screen == "market"])
			c.stars = "坏的"
			save.d = save.fresh()
			save._old(c)
			save.d.wear = [9, 0]
			save.d.at = "a-b"
			save.d.coin = -5
			save.mend()
			ok.append(
				[
					"坏存档不会崩",
					save.at() == Vector2i.ZERO and save.d.wear.size() == 8 and save.d.coin == 0
				]
			)
			save.d.coin = 70
			m.pages.from = "title"
			m.pages.see = 0
			m.pages.book()
			m.pages._skin(0, 1)
			ok.append(["买花色扣铜板", save.d.coin == 10 and save.d.wear[0] == 1 and save.own_skin(0, 1)])
			m.pages._skin(0, 2)
			ok.append(["钱不够买不了", save.d.coin == 10 and save.d.wear[0] == 1])
			m.pages._skin(0, 0)
			m.pages._skin(0, 1)
			ok.append(["买过的随便换", save.d.coin == 10])
			var pic := []
			for was in [[true, {}], [false, {}], [true, {lite = true}], [null, {}]]:
				c = {lite = was[0]}
				save.d = save.fresh()
				save.d.seen = was[1]
				save._old(c)
				pic.append(save.d.pic)
			ok.append(["流畅优先搬成画质", pic == [0, 1, 1, 1]])
			save.d.pic = 9
			save.d.stick = -3
			save.d.spot = [0.2, "坏的", 0.3, 0.4]
			save.mend()
			ok.append(
				[
					"画质和摇杆坏了用默认的",
					save.d.pic == 2 and save.d.stick == 0 and save.d.spot == Array(Controls.SPOT)
				]
			)
			ok.append(["影子花色要先和好", not save.own_skin(0, 4)])
			save.d.map["6-3"] = 1
			ok.append(["和好了就有", save.own_skin(0, 4)])
			show(ok + _files())
		"feats":  # 成就：每个都能达成、能领，存档搬得走；再造几局特别的，看认不认得
			var ok := []
			var alone := func(f):
				return (
					(Feats.list.filter(func(h): return h.id == f.id or h.name == f.name).size())
					== 1
				)
			ok.append(
				[
					"八十个，十组各八个，名字不重",
					(
						Feats.list.size() == 80
						and range(10).all(
							func(g): return Feats.list.filter(func(f): return f.g == g).size() == 8
						)
						and Feats.list.all(alone)
					),
				]
			)
			ok.append(
				[
					"二十三件行头都有成就",
					Data.feats.all(func(h): return Feats.list.any(func(f): return f.hat == h.hat)),
				]
			)
			ok.append(["新存档一个都没有", save.feats().is_empty()])
			m.at = Vector2i.ZERO
			# 开一局，摆好局面，等它收场
			var play := func(f: Callable) -> void:
				m.skip = true
				await until(func(): return m.stage.state == "fight")
				f.call(m.stage.sim, m.stage)
				await until(func(): return m.screen == "result", 60)
			var has := func(id: String, s: String) -> void: ok.append([s, save.d.feats.has(id)])
			m._go_solo()
			await play.call(
				func(s: Sim, g: Node) -> void:
					g.brains[1] = null
					s.blobs[1].m = 120.0
					s.blobs[1].limit = 121.0
					s._gain(s.blobs[1], 400.0, 0, s.blobs[1].pos, Vector2.RIGHT, true)
			)
			has.call("backko", "接住还回去撑爆")
			has.call("clean", "一炮没挨")
			has.call("first", "赢下第一局")
			has.call("peace", "一炮没开")
			m._go_solo()
			await play.call(
				func(s: Sim, g: Node) -> void:
					g.brains[1] = null
					s._gain(s.blobs[1], 900.0, 0, s.blobs[1].pos, Vector2.RIGHT, false, 1)
			)
			has.call("bankko", "弹墙撑爆")
			has.call("fast", "二十秒内")
			m._go_solo()
			await play.call(
				func(s: Sim, g: Node) -> void:
					g.brains[1] = null
					g.stats.ult[0] = 1
					g.stats.ult_t = s.t
					s.blobs[0].limit = 300.0
					s.blobs[0].m = 205.0
					s._gain(s.blobs[1], 900.0, 0, s.blobs[1].pos)
			)
			has.call("ultko", "绝活撑爆")
			has.call("heavy", "胖到两百克还赢")
			m._go_solo()
			await play.call(
				func(s: Sim, g: Node) -> void:
					g.brains[1] = null
					s.blobs[0].m = 400.0
			)
			ok.append(["自己撑死不算别的", not save.d.feats.has("greedy")])
			m.mercy = 5
			m.mercy_at = m.at
			m._go_solo()
			await play.call(
				func(s: Sim, g: Node) -> void:
					g.brains[1] = null
					s.blobs[0].m = 44.0
					s._gain(s.blobs[1], 900.0, 0, s.blobs[1].pos)
			)
			has.call("slim", "瘦成皮包骨")
			has.call("grit", "连输五场后打过")
			save.d.duo = 1
			save.d.versus = 2
			m._go_duo()
			await play.call(
				func(s: Sim, _g: Node) -> void:
					s.score = [2, 0]
					s.rest = 0.0
					s.ball.pos = s.gate(1580, 450)
					s.ball.vel = Vector2(900, 0) if not s.portrait else Vector2(0, -900)
			)
			has.call("shut", "三比零")
			m.title()
			await process_frame
			var logo: Control = m.root.get_children().filter(func(c): return c.has_signal("poked"))[0]
			for i in 5:
				for down in [true, false]:
					var e := InputEventMouseButton.new()
					e.button_index = MOUSE_BUTTON_LEFT
					e.pressed = down
					e.position = (
						root.get_final_transform()
						* (logo.get_global_position() + Vector2(logo.sz * 0.54, 0))
					)
					e.global_position = e.position
					root.push_input(e)
					await process_frame
			has.call("poke", "把标题戳爆")
			save.d.versus = 3
			save.d.duo = 2
			save.d.coop = 0
			save.d.n.pops = 0
			var c1: int = save.d.coin
			m._go_duo()
			await play.call(
				func(s: Sim, g: Node) -> void:
					s.wave = 9
					s.top = 30
					s.pops = 50
					for b in s.blobs:
						s._burst(b)
			)
			ok.append(
				[
					"光看搭档打，不记功也不发钱",
					(
						save.d.coop == 0
						and save.num("pops") == 0
						and save.d.coin == c1
						and not save.d.feats.has("coop3")
					)
				]
			)
			m._go_solo()
			await play.call(
				func(s: Sim, g: Node) -> void:
					g.brains[1] = null
					s.zones.append({own = 1, pos = s.blobs[0].pos, r = 200.0, t = 3.0})
					s.blobs[0].m = s.blobs[0].limit + 1
					g.stats.ate_t = s.t
					g.stats.hurt = -9.0
			)
			ok.append(["被臭气熏爆不算撑死自己", not save.d.feats.has("greedy")])
			save.d.coin = 999
			m.pages.from = "title"
			m.pages.see = 0
			m.pages.book()
			for i in 4:
				m.pages._skin(i, 1)
			var due := Feats.list.filter(func(f): return f.key == "skins" and f.need <= 4)
			var paid := due.all(func(f): return save.d.feats.has(f.id))
			ok.append(["花色买够当场就给", save.d.feats.has("skins4") or paid])
			for i in 30:
				m.toast("", "同一句话")
			ok.append(["同一句话不重复排", m.queue.filter(func(q): return q[1] == "同一句话").size() == 1])
			m.queue.clear()
			for f in Feats.list:  # 挨个凑够数，看给不给
				if save.d.feats.has(f.id):
					continue
				match f.key:
					"stars", "full", "ladder":
						for i in 8 * PER:
							save.d.map["%d-%d" % [i / PER, i % PER]] = 7
					"hot", "hotstars":
						for i in 8 * PER:
							save.d.hot["%d-%d" % [i / PER, i % PER]] = 7
					"cast":
						save.d.cast = range(8)
					"skins":
						save.d.skins = {}
						for i in 8:
							save.d.skins[i] = [1, 2, 3]
					"ults", "main":
						for i in 8:
							save.d.by[i] = [30, 26, 3]
					"coop":
						save.d.coop = 20
					"hats":
						pass
					_:
						save.top(f.key, f.need)
			save.feats()
			save.feats()
			ok.append(["八十个都拿得到", save.d.feats.size() == 80])
			ok.append(["七种爆法全开", Feats.booms(save.d.feats.size()) == Feats.BOOMS.size()])
			ok.append(["行头二十三件", save.d.hats.size() == 23])
			var c0: int = save.d.coin
			m.wall.open()
			var sum := 0
			for f in save.due():
				sum += f.pay
			for g in 10:
				m.wall.group = g
				m.wall._take()
			ok.append(["一共能领 %d，领完就空了" % sum, save.d.coin == c0 + sum and save.due().is_empty()])
			m.wall._take()
			ok.append(["不能领两回", save.d.coin == c0 + sum])
			save.d.sfx = false
			var code: String = save.pack()
			var full: Dictionary = save.d.duplicate(true)
			print("存档码 %d 个字" % code.length())
			save.d = save.fresh()
			save.d.sfx = true
			ok.append(
				[
					"先看后换",
					save.peek(code) == {stars = save.count(7) * 80, feats = 80, coin = c0 + sum}
				]
			)
			ok.append(
				[
					"搬过来一样",
					(
						save.unpack(code.insert(20, "\n"))
						and save.d.map == full.map
						and save.d.feats == full.feats
						and save.d.by == full.by
						and save.d.coin == full.coin
					)
				]
			)
			ok.append(["声音设置不跟着搬", save.d.sfx == true])
			var bad := 0
			for s in [
				"",
				"BUN1",
				"BUN1.99.zzzz.1",
				code.substr(0, code.length() - 9),
				code.replace("A", "B"),
				"你好",
				code.replace("BUN1", "BUN2"),
				"BUN1.9999999.AAAA.1",
				(
					"BUN1.40.%s.%d"
					% [
						Marshalls.raw_to_base64("abcdefgh".to_utf8_buffer()),
						hash("abcdefgh".to_utf8_buffer()) & 0xffffff,
					]
				),
			]:
				bad += int(save.peek(s).is_empty() and not save.unpack(s))
			ok.append(["坏码一律不认，存档没动", bad == 9 and save.d.map == full.map])
			var tail := 0
			for z in [".1", "\n12:30", "\n2026-12-27", "\n3条新消息", " 你收到了吗", "👍"]:
				tail += int(not save.peek(code + z).is_empty())
			ok.append(["码后面多粘了东西也认", tail == 6])
			save.d.n["last_day"] = "2026-12-27"
			save._sane()
			ok.append(["读档查一遍，今日席哪天来过还记得", save.d.n.get("last_day") == "2026-12-27"])
			save.d.run = {n = 1}
			save.d.skins = {0: 5, 1: [1, 9]}
			save.d.by = {3: "x"}
			save.d.map = {"0-0": "z", "9-9": 7, "0-1": 7}
			save.d.hats = ["没有这个", "chef"]
			save.d.daily = {day = 3}
			save.d.cast = ["a", 2]
			save.mend()
			save.feats()
			ok.append(
				[
					"里层坏了的存档能救回来",
					(
						save.d.run.is_empty()
						and save.d.skins.get(1) == [1]
						and not save.d.skins.has(0)
						and save.d.by.is_empty()
						and save.d.map == {"0-1": 7}
						and save.d.hats.has("chef")
						and not save.d.hats.has("没有这个")
						and save.d.daily.is_empty()
						and save.d.cast == [2]
					)
				]
			)
			var good := Feast.open(2, 77)
			Feast.take(good, Feast.offers(good)[0].id)
			Feast.won(good)
			save.d.run = good.duplicate(true)
			save.mend()
			ok.append(["好的席面原样留着", save.d.run == good])
			show(ok)
		"pair":  # 联机的两边走得一不一样：模拟各种烂网络，画面快慢也不一样
			show(net_duel())
		"wake":  # 一起扛：揉回来以后不许马上又爆
			show(coop_wake())
		"net":  # 联机的房间：两边说的话都对得上，乱来的不认
			show(net_room())
		"cut":  # 换场的圈：该放的地方放，页签和菜单之间不放；合着的时候乱点乱按都不出岔子
			var ok := []
			m.plain = false
			var open := func() -> bool: return m.shut <= 0 and not m._next.is_valid()
			# 圈合过一回、停在 to 那一页、又打开了
			var via := func(what: String, go: Callable, to: String) -> void:
				var top := 0.0
				go.call()
				for i in secs(4):
					await process_frame
					top = maxf(top, m.shut)
					if m.screen == to and open.call():
						break
				ok.append([what, top >= 1 and m.screen == to and open.call()])
			var bare := func(what: String, go: Callable, to: String) -> void:
				go.call()
				ok.append(
					[what + "，直接换", m.screen == to and m.shut <= 0 and not m._next.is_valid()]
				)
				await process_frame
			for q in [
				["设置", m.pages.options, "options"],
				["回标题", m.title.bind(true), "title"],
				["怎么玩", m.show_keys, "keys"],
				["点心谱", m.pages.book, "book"],
				["行头", m.pages.closet, "closet"],
				["成就", m.wall.open, "wall"],
				["战绩", m.wall.stats, "wall"],
				["再回点心谱", m.pages.book, "book"],
				["再回标题", m.pages._back, "title"],
				["切磋", m.versus, "versus"],
				["切磋换页签", func(): m.spar._turn(2), "versus"],
				["流水席", m.pages.feast, "feast"],
				["又回标题", m.title.bind(true), "title"],
			]:
				await bare.call(q[0], q[1], q[2])
			await via.call("标题进夜市", m.market, "market")
			await bare.call("夜市里翻点心谱", m.pages.book, "book")
			await bare.call("翻完回夜市", m.pages._back, "market")
			var twice := func():
				m._go_solo()
				m.title(true)  # 圈正合着，后点的不算
				m._esc()
				m._tap_hand()
			await via.call("开打，连着乱按", twice, "fight")
			await until(func(): return m.stage.state == "fight")
			m._pause()
			await process_frame
			var quit := func():
				m._resume()
				m.stage.state = "off"
				m._home()
			await via.call("暂停里不打了", quit, "market")
			ok.append(["退出来没停着", not paused and not m.paused])
			await via.call("故事", func(): m.story.play("join1", m.market), "story")
			m.story.skip()  # 先停在“入伙了”那张卡上
			await via.call("故事演完", m.story._done, "market")
			await via.call("学打", m.lesson, "fight")
			await via.call("不学了", m._leave_lesson, "title")
			m._resize()
			ok.append(["转屏不放圈", open.call()])
			show(ok)
		"hands":  # 手指怎么翻译成走和打：不抖、不抢、不误开炮，松手停得住
			show(hands(false))
			show(hands(true))
		"secret":  # 老秘技和后厨：键盘、手柄、划屏都按得出来；开着开关玩的不进存档，关掉就回来
			var ok := []
			var feed := func(keys: Array, pad := false) -> void:
				for k in keys:
					var e: InputEvent
					if pad:
						e = InputEventJoypadButton.new()
						e.button_index = k
					else:
						e = InputEventKey.new()
						e.physical_keycode = k
					e.pressed = true
					root.push_input(e)
					await process_frame
			var arrow := {
				u = KEY_UP, d = KEY_DOWN, l = KEY_LEFT, r = KEY_RIGHT, b = KEY_B, a = KEY_A
			}
			var pads := {
				u = JOY_BUTTON_DPAD_UP,
				d = JOY_BUTTON_DPAD_DOWN,
				l = JOY_BUTTON_DPAD_LEFT,
				r = JOY_BUTTON_DPAD_RIGHT,
				b = JOY_BUTTON_B,
				a = JOY_BUTTON_A
			}
			var way := func(s: String, by: Dictionary) -> Array:
				return Array(s.split("")).map(func(c): return by[c])
			m.title()
			await feed.call(way.call("ududlrlrab", arrow))
			ok.append(["按错了不开", m.screen == "title"])
			await feed.call(way.call("uudududlrlrbaba", arrow))
			ok.append(["上下上下左右左右BABA，前面多按几下也认", m.screen == "cook"])
			m.title()
			await feed.call(way.call("uuddlrlrba", arrow))
			ok.append(["上上下下左右左右BA 也行", m.screen == "cook"])
			m.title()
			await feed.call(way.call("ududlrlrbaba", pads), true)
			ok.append(["手柄也行", m.screen == "cook"])
			m.title()
			var to := {u = Vector2.UP, d = Vector2.DOWN, l = Vector2.LEFT, r = Vector2.RIGHT}
			for c in "ududlrlr":
				for on in [true, false]:
					var e := InputEventScreenTouch.new()
					e.index = 7  # 网页里手指的编号不从零数起
					e.position = Vector2(500, 400) + (Vector2.ZERO if on else to[c] * 120)
					e.pressed = on
					root.push_input(e)
					await process_frame
			var word: Array = m.secret.row.get_children().map(func(b): return b.text)
			ok.append(["手机上划对了，冒出 BABA", word == ["B", "A", "B", "A"]])
			for i in 4:
				m.secret.row.get_child(i).pressed.emit()
				await process_frame
			ok.append(["点完就进后厨", m.screen == "cook"])
			m.title()
			await feed.call(way.call("ududlrlr", arrow))
			for i in secs(5):
				await process_frame
			ok.append(["半天没动静就收起来", m.secret.got == "" and not is_instance_valid(m.secret.row)])
			save.wipe()
			save.d.map = {"0-0": 3}
			save.d.coin = 12
			save.d.at = "0-1"
			var before: String = save.pack()
			for id in m.secret.PERKS:
				m.secret._flip(true, id)
			ok.append(["摊子点心全开", save.open(7, 4) and save.has_char(7) and save.d.coin > 9000])
			ok.append(["备份出去的还是真进度", save.pack() == before])
			for s in [["duel", 0], ["spar", 1]]:
				m.at = Vector2i(5, 2)
				if s[1]:
					save.d.versus = 3
					save.d.duo = 0
					m._go_duo()
				else:
					m._go_solo()
				m.skip = true
				await until(func(): return m.stage.state == "fight", 10)
				var b: Sim.Blob = m.stage.sim.blobs[0]
				for i in 3:
					await process_frame
				ok.append(["开局就快撑爆", b.fat > 0.7 and m.stage.sim.blobs[1].fat > 0.7])
				b.m = 900.0
				for i in secs(3.4):
					await process_frame
				var fine: bool = not b.dead and b.over == 0 and b.heat == 1
				ok.append(["撑不爆，火候满着", fine])
				for i in secs(40):
					if m.screen == "result":
						break
					if m.stage.state == "fight":
						m.stage.sim.blobs[1].lives = 1
						m.stage.sim.blobs[1].m = 900.0
					await process_frame
				ok.append(["打完了", m.screen == "result"])
			save.d.fps = true
			m.secret._off()
			save.d.fps = false
			ok.append(["关掉就回到原来的进度", save.pack() == before and save.real.is_empty()])
			ok.append(["图鉴、战绩也没多记", save.num("rounds") == 0 and save.d.coin == 12])
			m.secret._flip(true, "rich")
			save.wipe()
			ok.append(["开着后厨清空存档，清的是真的", save.d.coin == 0 and save.tricks.is_empty()])
			show(ok)
		"hints":  # 对局里的提示：排队、看够才算、教两场；比分和命变了要炸一圈
			var ok := []
			var open_up := func():
				save.d.duo = 3
				save.d.versus = 1
				m._go_duo()
				m.skip = true
				await until(func(): return m.stage.state == "fight", 20)
				m._say("", 0.0)
				m.line = []
				for i in 2:
					m.stage.brains[i] = Puppet.new(
						{move = Vector2.ZERO, aim = Vector2.UP, hold = false}
					)
			var says := func(k: String) -> bool:
				return m.hud.hint == Lang.t("tip." + k) and m.hud.hint_t > 0
			save.d.seen = {learn = true, open = true, scale = true}
			await open_up.call()
			m._hint("wave")
			ok.append(["提示亮出来了", says.call("wave") and not save.d.seen.has("wave")])
			await create_timer(0.5).timeout
			m._hint("dish")
			ok.append(["后来的排队，不顶掉前一条", says.call("wave")])
			await until(func(): return says.call("dish"), 8)
			ok.append(["前一条看够了，轮到下一条", says.call("dish")])
			ok.append(["看够了才记下，教过一场", save.d.seen.get("wave") is int])
			m._hint("fury_tilt")
			ok.append(["火烧眉毛的插队", says.call("fury_tilt")])
			await until(func(): return says.call("dish"), 9)
			ok.append(["被插队的回头接着说", says.call("dish")])
			m._hint("wave")
			ok.append(["一场只说一回", not says.call("wave")])
			await open_up.call()
			m._hint("wave")
			ok.append(["第二场再说一回", says.call("wave")])
			await create_timer(3.0).timeout
			ok.append(["两场以后算教完", save.d.seen.get("wave") is bool])
			await open_up.call()
			m._hint("wave")
			ok.append(["教完就不说了", not says.call("wave")])
			m.hud._pops = []
			m.stage.sim.score[0] += 1
			m.hud.wins = m.stage.sim.score
			await create_timer(0.15).timeout
			ok.append(["得分那一下有动静", m.hud._pops.size() > 0])
			for r in ok:
				print("过   " if r[1] else "没过 ", r[0])
			code = 0 if ok.all(func(r): return r[1]) else 1
		"versus":  # 切磋页：点什么人都不抖；六种玩法都打得完，流水席花样够多，全屏键到处都有
			var ok := []
			save.d.versus = 2
			save.d.duo = 0
			m.versus()
			await create_timer(0.8).timeout
			var faces := func() -> Array:
				return m.root.find_children("*", "Node2D", true, false).filter(
					func(v): return v is BlobView
				)
			var shook := 0.0
			var looked := 0
			for q in [["rival", 1], ["cpu3", 1], ["bun", 2], ["p13", 2], ["p15", 2], ["table", 3]]:
				for b in m.root.find_children("*", "Button", true, false):
					if b.get_meta("k", "") == q[0]:
						b.pressed.emit()
						break
				ok.append(["翻到第 %d 个签" % q[1], m.spar.tab == q[1]])
				for i in secs(0.34):
					await process_frame
					for v in faces.call():
						if v.has_meta("r") and v.ch.id == save.look(save.d.p2).id:  # 对面那个一直没换
							looked += 1
							shook = maxf(shook, absf(v.rd / v.get_meta("r") - 1))
			ok.append(["没换的那个一动不动（%.3f）" % shook, shook < 0.03 and looked > 30])
			ok.append(["选的都记住了", save.d.versus == 3 and save.d.p1 == 5])
			for f in [
				m.versus, m.market, m.pages.feast, m.pages.book, m.pages.options, m.wall.show
			]:
				f.call()
				var key: Array = m.root.find_children("*", "Button", true, false).filter(
					func(b): return b.get_meta("k", "") == "full"
				)
				ok.append(["%s 页有全屏键" % m.screen, key.size() == 1])
			var seen := {}
			for sd in 12:
				var run := Feast.open(sd % 8, sd * 77 + 1)
				var kinds := []
				for n in 10:
					run.n = n
					var t := Feast.table(run)
					kinds.append("boss" if t.boss else t.mode)
					seen[kinds[-1]] = 1
				for n in 9:
					if kinds[n] == kinds[n + 1]:
						ok.append(["第 %d 桌和下一桌玩的一样：%s" % [n + 1, kinds[n]], false])
				ok.append(["十桌里有 %d 种" % sd, kinds.count("ball") <= 2 and kinds.count("boss") == 2])
			ok.append(["流水席九种玩法都轮得到", seen.size() == 9])
			for sd in 8:  # 加了注，没有对手的那两样也得更难
				var run := Feast.open(sd, sd * 31 + 2)
				run.n = 2
				var t0 := Feast.table(run)
				run.bet = true
				var t1 := Feast.table(run)
				ok.append(["加注不换玩法和场地", t0.mode == t1.mode and t0.arena == t1.arena])
				var a0: Dictionary = t0.o
				var b0: Dictionary = t1.o
				var sum := func(o: Dictionary) -> float:
					if o.has("serve"):
						return o.serve.need
					var all := 0.0
					for w in o.waves:
						for k in w:
							all += w[k] * Horde.COST[k]
					return all
				if sum.call(b0) <= sum.call(a0) or a0.mode != b0.mode:
					ok.append(["加注没变难：%s" % a0.mode, false])
			show(ok)
		"rules":  # 炮弹的规矩，八个角色一条条对：和“操作”里“规则”那一页写的得是一回事
			var ok := []
			var still := {move = Vector2.ZERO, aim = Vector2.RIGHT, hold = false}
			for who in 8:
				var id: String = Data.chars[who].id
				var most := 3 if id == "qingtuan" else 0 if id == "shoutao" else 1  # 能弹几次
				var fresh := func() -> Sim:
					var s := Sim.new()
					s.setup(0, [who, 0], false, 5)
					s.calm = true
					s.rest = 0.0
					s.doughs.clear()
					s.blobs[0].pos = Vector2(500, 450)
					s.blobs[1].pos = Vector2(1500, 80)
					return s
				# 朝墙打：弹几次才落地，落地以后还伤不伤人
				var s: Sim = fresh.call()
				var b := s.blobs[0]
				b.aim = Vector2(-1, 0.55).normalized()
				var before := b.m
				s.shoot(b, 0.9)
				ok.append(["%s 开炮，自己变瘦" % id, b.m < before - 10])
				var d: Sim.Dough = s.doughs[0]
				var walls := 0
				var hot := []
				b.pos = Vector2(1500, 800)
				while d.hot and s.t < 9:
					s.step(1 / 120.0, [still, still])
					for e in s.events:
						if e.k == "wall" and d.bounced > walls:
							walls = d.bounced
							hot.append(d.hot)
					s.events.clear()
				ok.append(
					[
						"%s 弹 %d 次，再撞就落地 %s" % [id, most, hot],
						(
							hot.is_empty()
							if most == 0
							else (
								hot.size() <= most + 1
								and hot[0]
								and (hot.size() <= most or not hot[-1])
							)
						)
					]
				)
				# 举锅盖的：小炮正面弹开，蓄满的谁都打得穿
				for full in [false, true]:
					var h := Sim.new()
					h.setup(0, [who], false, 5, [{}, {}], {mode = "wave", waves = []})
					h.rest = 0.0
					h.doughs.clear()
					var g := Horde.spawn(h, "gai", Vector2(900, 450))
					g.came = true
					g.aim = Vector2.LEFT
					h.blobs[0].pos = Vector2(600, 450)
					h.blobs[0].aim = Vector2.RIGHT
					h.shoot(h.blobs[0], 1.0 if full else 0.1)
					var was := g.m
					for i in 90:
						h.step(1 / 120.0, [still])
						if g.dead or g.m > was:
							break
					ok.append(
						[
							"%s %s锅盖" % [id, "蓄满打穿" if full else "小炮打不穿"],
							(g.dead or g.m > was) == (full or id == "shoutao")  # 从头顶砸的不管锅盖
						]
					)
				if id == "shoutao":  # 抛出去的回不来
					continue
				# 弹回来打到自己：都长胖，青团是吃回去；都接不住
				s = fresh.call()
				b = s.blobs[0]
				b.aim = Vector2.LEFT
				b.pos = Vector2(260, 450)
				s.shoot(b, 0.9)
				d = s.doughs[1 if b.ch.shot == "triple" else 0]
				before = b.m
				var got := ""
				while got == "" and s.t < 5:
					b.pos = Vector2(260, 450)  # 离墙近，回来时还飞得快
					b.vel = Vector2.ZERO
					b.gape = 0.2
					s.step(1 / 120.0, [still, still])
					for e in s.events:
						if e.k in ["hit", "eat", "catch"] and e.b == 0:
							got = e.k
					s.events.clear()
				ok.append(
					[
						"%s 自己的炮弹回来：%s" % [id, got],
						got == ("eat" if id == "qingtuan" else "hit") and b.m > before
					]
				)
			ok.append_array(_kinds())
			var s := Sim.new()
			s.setup(0, [0, 1], false, 5)
			s.rest = 0.0
			s.doughs.clear()
			var b := s.blobs[0]
			var f := s.blobs[1]
			var cold := s.add_dough(b.pos, 8.0)
			var before := b.m
			s.step(1 / 120.0, [still, still])
			ok.append(
				[
					"地上的吃了长肉，不算挨打",
					(
						b.m > before
						and s.events.any(func(e): return e.k == "eat")
						and not s.doughs.has(cold)
					)
				]
			)
			s.shoot(f, 0.6)
			var slow: float = s.doughs[-1].vel.length()
			f.m = 100.0
			f.caught = true
			f.ammo = 14.0
			s.shoot(f, 0.6)
			ok.append(
				["接住再还回去的更快、更重", s.doughs[-1].vel.length() > slow * 1.15 and s.doughs[-1].back]
			)
			show(ok)
		"gold":  # 掌柜的金炮、对打、滚锅的蒸汽，没子弹了怎么办，分身不留在台上
			var ok := []
			var still := {move = Vector2.ZERO, aim = Vector2.RIGHT, hold = false}
			var boss: Dictionary = Data.street[4].nodes[3].duplicate(true)
			boss.merge({mode = "duel", boss = true, fury_k = 1.0}, true)  # 只看金炮，别老冲来冲去
			var hits := {}  # 站着挨、空手接、收炮接，各挨了几克，他晕了几回
			for how in ["stand", "catch", "tuck"]:
				var s := Sim.new()
				s.setup(0, [0, 5], false, 5, [{}, {}], boss)
				var dazed := 0
				var n := 0
				var fat := 0.0
				while n < 6 and s.t < 120:
					var b := s.blobs[0]
					b.m = 100.0
					s.blobs[1].m = 100.0
					s.raged = true
					var act := still.duplicate()
					act.aim = s.blobs[1].pos - b.pos
					var near := INF
					for d in s.doughs:
						if d.gold and d.hot and not d.back:
							near = minf(near, Brain._eta(b, d))
					if how == "catch":
						act.hold = near < 0.1 or b.caught and b.charge < 0.9
					elif how == "tuck":
						act.hold = not b.tucked and not (b.caught and b.charge >= 0.9)
						act.tuck = near < 0.12
					s.step(1 / 60.0, [act, still])
					fat = maxf(fat, b.m - 100)
					for e in s.events:
						n += int(e.k == "golden")
						dazed += int(e.k == "daze")
					s.events.clear()
				hits[how] = [fat, dazed]
			var mean := 0  # 火候满着接住金炮，先还回去，不放绝活；汤圆滚着撞上，也算还回去。撞墙弹回来误伤自己是正常的，不算
			var sent := 0
			for who in [0, 1, 3]:
				var s := Sim.new()
				s.setup(0, [who, 5], false, 5, [{}, {}], boss)
				s.fury_t = INF
				while sent < 3 * (1 + [0, 1, 3].find(who)) and s.t < 60:
					var b := s.blobs[0]
					b.m = 100.0
					s.blobs[1].m = 100.0
					b.heat = 1.0
					var act := still.duplicate()
					act.aim = s.blobs[1].pos - b.pos
					for d in s.doughs:
						if d.gold and d.hot and not d.back and Brain._eta(b, d) < 0.1:
							act.hold = true
							if who == 1:
								b.ult_t = 0.3
					act.hold = act.hold or b.caught and b.charge < 1
					s.step(1 / 60.0, [act, still])
					for e in s.events:
						mean += int(e.k == "hit" and e.b == 0 and e.by == 0 and e.bounced == 0)
						sent += int(e.k == "daze")
					s.events.clear()
			ok.append(
				["火候满着接金炮，还得回去，不会掉头追自己（还了 %d 回，追了 %d 回）" % [sent, mean], sent == 9 and mean == 0]
			)
			ok.append(["金炮站着躲不掉 %s" % str(hits.stand), hits.stand[0] > 8 and hits.stand[1] == 0])
			ok.append(["空手接住还回去，他会晕 %s" % str(hits.catch), hits.catch[1] >= 3])
			ok.append(["收炮接也行 %s" % str(hits.tuck), hits.tuck[1] >= 3])
			for port in [false, true]:  # 对打：站着不接就输，两个会接的也打得完
				var s := Sim.new()
				s.setup(0, [0, 1], port, 3, [{}, {}], {mode = "rally", goals = Rally.WIN})
				var c := Brain.new(1, 0.5, 4)
				while not s.over and s.t < 300:
					s.step(1 / 60.0, [still, c.act(s, 1 / 60.0)])
					s.events.clear()
				ok.append(["对打站着不接就输（%d 秒）" % s.t, s.over and s.winner == 1])
				s = Sim.new()
				s.setup(0, [0, 1], port, 3, [{}, {}], {mode = "rally", goals = Rally.WIN})
				var bs := [Brain.new(0, 0.8, 9), Brain.new(1, 0.8, 4)]
				while not s.over and s.t < 400:
					s.step(1 / 60.0, bs.map(func(q): return q.act(s, 1 / 60.0)))
					s.events.clear()
				ok.append(["两个会接的也打得完（%d 秒）" % s.t, s.over])
				# 自己打出去的弹回来碰到自己，穿过去；天上也不掉配料
				s = Sim.new()
				s.setup(0, [0, 1], port, 3, [{}, {}], {mode = "rally", dishes = true})
				var lost := 0
				var ate := 0
				while s.t < 40 and not s.over:
					var act := still.duplicate()
					var b := s.blobs[0]
					act.aim = s.gate(900, 890) - s.gate(800, 450)
					for d in s.doughs:
						if d.own == 0:
							b.pos = d.pos
					s.step(1 / 60.0, [act, still])
					lost += s.dishes.size()
					for e in s.events:
						ate += int(e.k == "deal")
						ate -= int(e.k == "point")
					s.events.clear()
				ok.append(["对打时自己的球碰不掉，也不掉配料", lost == 0 and absi(ate) <= 1])
			var out := 0  # 滚锅：站在正中间，不停往汤里倒
			var won := 0
			var dry := 0.0
			for i in 8:
				var s := Sim.new()
				var pair := [i, 2]
				s.setup(8, pair, i % 2 == 1, i * 17 + 3, [{}, {}], {mode = "ring", goals = 3})
				var c := Brain.new(1, 0.5, i)
				var quiet := 0.0
				while not s.over and s.t < 300:
					var b := s.blobs[0]
					var home := s.size * 0.5 - b.pos
					var act := {
						move = Vector2.ZERO if home.length() < 60 else home.normalized(),
						aim = b.pos - s.blobs[1].pos,
						hold = fmod(s.t, 1.0) < 0.85 and b.m > 45
					}
					s.step(1 / 60.0, [act, c.act(s, 1 / 60.0)])
					quiet += 1 / 60.0
					for e in s.events:
						if e.k == "shoot" and e.b == 1 or e.k == "point":
							quiet = 0.0
						out += int(e.k == "vent")
					dry = maxf(dry, quiet)
					s.events.clear()
				won += int(s.winner == 0)
			ok.append(["滚锅站中间倒汤赢不了（8 场赢 %d，蒸汽 %d 回）" % [won, out], won <= 2 and out > 8])
			ok.append(["他不会一直干站着（最久 %.0f 秒没开炮）" % dry, dry < 12])
			for i in 7 * PER:
				save.d.map["%d-%d" % [i / PER, i % PER]] = 1
			m.at = Vector2i(6, 3)
			m._go_solo()
			m.skip = true
			await until(func(): return m.stage.state == "fight", 10)
			m.stage.sim.fury_t = 0.0
			var twins := await until(func(): return m.stage.fakes.size() > 0, 15)
			m.at = Vector2i(0, 0)
			m._go_solo()
			m.skip = true
			await until(func(): return m.stage.state == "fight", 10)
			await process_frame
			var on: Array = m.stage.actors.get_children().filter(func(v): return v is BlobView)
			ok.append(["影子掌柜的分身没跟到下一局", twins and on.size() == 2])
			show(ok)
		"games":  # 三种新玩法的死角：传不完的炮仗、光站着也能赢的秤、撑爆不算掉锅里
			var ok := []
			var s := Sim.new()
			s.setup(0, [0, 1], false, 3, [{}, {}], {mode = "bomb", goals = 3})
			while not s.over and s.t < 200:  # 两个人脸贴脸，你一下我一下
				var acts := []
				for b in s.blobs:
					var to: Vector2 = s.blobs[1 - b.id].pos - b.pos
					acts.append(
						{move = to.limit_length(1), aim = to.normalized(), hold = b.charge < 0}
					)
				s.step(1 / 60.0, acts)
				s.events.clear()
			ok.append(["贴着传，炮仗也会炸（%d 秒）" % s.t, s.over])
			var won := 0
			for i in 12:
				s = Sim.new()
				s.setup(i % 8, [i % 8, (i * 3 + 1) % 8], false, i + 1, [{}, {}], {mode = "scale"})
				var c := Brain.new(1, 1.0, i)
				while not s.over and s.t < 300:
					var idle := {move = Vector2.ZERO, aim = Vector2.RIGHT, hold = false}
					s.step(1 / 60.0, [idle, c.act(s, 1 / 60.0)])
					s.events.clear()
				won += int(s.winner == 0)
			ok.append(["压秤站着不动赢不了狠的（12 场赢 %d）" % won, won <= 3])
			s = Sim.new()
			s.setup(
				0, [0], false, 1, [{}], {mode = "serve", serve = {need = 9, live = 1, wait = 20}}
			)
			var cat := Horde.spawn(s, "mao", Vector2(400, 300))
			cat.m = cat.limit + 1
			s.step(1 / 60.0, [{move = Vector2.ZERO, aim = Vector2.RIGHT, hold = false}])
			ok.append(["熏饱了的馋猫会走", cat.dead])
			var ui: Variant = ui_kit()
			for l in ["zh", "en"]:
				Lang.use(l)
				for k in ["how.scale", "how.bomb", "how.ring"]:
					var n: int = ui.lines(Lang.t(k), 30, 412).size()
					ok.append(["切磋页写得下 %s（%s，%d 行）" % [k, l, n], n <= 3])
			Lang.use("zh")
			save.d.versus = 4
			for k in [5, 4]:  # 滚锅、传炮仗：对手和自己都是撑爆的
				for loser in [1, 0]:
					save.d.n = {}
					save.d.duo = k
					m._go_duo()
					m.skip = true
					await until(func(): return m.stage.state == "fight")
					m.stage.brains[1] = null
					var q: Sim = m.stage.sim
					var full := func():
						if q.rest <= 0 and not q.blobs[loser].dead:
							if q.bomb.size():
								q.bomb.t = 9.0
							q.lid = Games.LID if q.lid > 0 else q.lid
							q.blobs[loser].m = 900
						return m.screen == "result"
					await until(full)
					var name: String = m.DUO[k]
					ok.append(
						["%s 撑爆的不算掉锅里、炸了" % name, save.num("dunks") == 0 and q.slips == [0, 0]]
					)
					ok.append(["%s 结果说的是撑爆" % name, m._popped()])
			save.d.n = {}
			save.d.duo = 5
			m._go_duo()
			m.skip = true
			await until(func(): return m.stage.state == "fight")
			s = m.stage.sim
			s.t = 20.0
			s.score = [0, 2]
			m.stage.stats.t = 20.0
			m.stage.stats.ate_t = 18.0
			m.stage.stats.hurt = 3.0
			s.blobs[0].pos = s.size * 0.5 + Vector2(s.lid + 60, 0)
			await until(func(): return m.screen == "result")
			ok.append(["掉锅里不算自己吃撑的", save.num("greedy") == 0 and s.slips == [1, 0]])
			show(ok)
		"spar":  # 和电脑切磋：六种玩法、四档强弱，都收得了场。让中等电脑替真人打，看胜率。spar 局数 [只打第几种]
			for k in range(6) if a.size() < 3 else [int(a[2])]:
				for lv in [1, 2, 3, 4]:
					var won := 0
					var n := 0
					var got := 0
					save.d.duo = k
					save.d.versus = lv
					m.tally = [0, 0]
					m._go_duo()
					for i in int(a[1]):
						m.skip = true
						if not await until(func(): return m.stage.state == "fight"):
							print("开不了局")
							break
						var over := func():
							# 三局两胜，每一局开头都得把人换成电脑
							if m.stage.state == "fight" and not m.stage.brains[0]:
								m.stage.brains[0] = Brain.new(0, 0.4)
							m.skip = true
							return m.screen == "result"
						var end := await until(over, 500)
						n += 1
						won += int(end and m.last_result.w == 0)
						got += int(m.last_result.coin)
						if not end:
							print("打不完")
							break
						if i < int(a[1]) - 1:
							m._go_duo()
					print(
						(
							"%s 电脑%s：%d 局赢 %d，领 %d 铜板%s"
							% [
								m.DUO[k],
								["易", "中", "难", "狠"][lv - 1],
								n,
								won,
								got,
								"" if k != 2 else "，扛到第 %d 波" % m.log.wave,
							]
						)
					)
			m._home()
			print("回到切磋页：", m.screen == "versus")
		"fury":  # 八个掌柜挨个发飙：招出得来，中途转屏不乱，爆了以后收拾干净
			var ok := []
			for i in 7 * PER:
				save.d.map["%d-%d" % [i / PER, i % PER]] = 1
			for k in 8:
				m.at = Vector2i(k, 3)
				m._go_solo()
				m.skip = true
				await until(func(): return m.stage.state == "fight", 10)
				var s: Sim = m.stage.sim
				m.stage.brains[0] = Brain.new(0, 0.5)
				var seen := {}
				var watch := func(e: Dictionary): seen[e.k] = seen.get(e.k, 0) + 1
				m.stage.event.connect(watch)
				for b in s.blobs:  # 看招的时候谁都别爆
					b.limit = 9999.0
				s.fury_t = 0.0
				var cast := await until(func(): return seen.has("fury"), 15)
				await create_timer(0.5).timeout
				m.stage.turn()
				await create_timer(1.5).timeout
				m.stage.turn()
				s.fury_t = minf(s.fury_t, 0.1)  # 接着来第二回
				cast = cast and await until(func(): return seen.fury > 1, 15)
				await create_timer(1.0).timeout
				var inside := s.blobs.all(
					func(b): return Rect2(Vector2.ZERO, s.size).grow(9).has_point(b.pos)
				)
				ok.append(["%s 发飙了两回，人都还在桌上" % s.fury, cast and inside])
				s.blobs[0].m = 60.0
				s.blobs[0].limit = INF  # 他胖成那样，打来的一炮也大得离谱
				s.blobs[1].air = 0.0
				s.blobs[1].lives = 2  # 让他接着打，好看看收拾干净没有
				s.blobs[1].m = 99999.0
				seen.clear()
				var gone := func() -> bool:
					return seen.has("revive") or seen.has("split") or seen.has("burst")
				await until(gone, 15)
				await process_frame
				var left := s.props.size() + s.zones.filter(func(z): return z.has("goo")).size()
				left += s.posts.filter(func(p): return p.has("leg")).size()
				left += s.mobs.filter(func(q): return q.kind == "ying" and not q.dead).size()
				ok.append(["%s 爆了以后没留东西" % s.fury, left == 0 and s.tilt == Vector2.ZERO])
				m.stage.event.disconnect(watch)
				m.stage.state = "off"
				m.market()
			for r in ok:
				print("过   " if r[1] else "没过 ", r[0])
		"abuse":  # 各种不按套路：亮相里转屏、退出、暂停、连点
			var ok := []
			m.at = Vector2i.ZERO
			m._go_solo()
			await create_timer(0.3).timeout
			m._resize()
			ok.append(["亮相时转屏仍会开打", await until(func(): return m.stage.state == "fight", 6.7)])
			m._pause()
			await create_timer(0.5).timeout
			m._resize()
			m._resume()
			ok.append(["暂停中转屏再继续", not paused and m.stage.state == "fight"])
			m._pause()
			m._resume()
			m.stage.state = "off"
			m.market()
			await create_timer(3.5).timeout
			ok.append(
				[
					"退出后回到地图，不会偷偷开打",
					m.screen == "market" and not m.ctl.enabled and not m.stage.visible
				]
			)
			m._go_solo()
			await create_timer(0.2).timeout
			m.market()
			await create_timer(3.5).timeout
			ok.append(["亮相时退出", m.screen == "market" and not m.ctl.enabled])
			m._go_solo()
			await create_timer(0.5).timeout
			m._pause()
			await create_timer(3.0).timeout
			ok.append(["亮相时暂停会停住", m.stage.state == "intro" and paused])
			m._resume()
			ok.append(["继续后照样开打", await until(func(): return m.stage.state == "fight", 6.7)])
			for i in 12:
				m._go_solo()
			await create_timer(3.4).timeout
			ok.append(["连点开打只开一局", m.stage.state == "fight" and m.round_no == 1])
			m.stage.sim.blobs[0].m = 400.0
			await until(func(): return m.stage.state == "ko", 5)
			m._resize()
			ok.append(["爆的瞬间转屏", await until(func(): return m.screen == "result", 15)])
			for k in 6:  # 六种双人玩法，中途转屏、把人撑爆
				save.d.duo = k
				m._go_duo()
				m.skip = true
				await until(func(): return m.stage.state == "fight")
				m._resize()
				m.stage.sim.blobs[1].m = 400.0
				await create_timer(1.6).timeout
				m._resize()
				m.stage.turn()
				m.stage.turn()
				m.stage.sim.blobs[0].m = 400.0
				ok.append(
					[
						"双人玩法 %d 撑爆两个都能收场或接着打" % k,
						await until(
							func(): return m.screen == "result" or m.stage.state == "fight", 20
						),
					]
				)
				m.stage.state = "off"
				m.versus()
			for i in 7 * PER:
				save.d.map["%d-%d" % [i / PER, i % PER]] = 1
			for k in 8 * PER:  # 每一关都能开，一上来就把自己撑爆，也能收场
				save.d.map["%d-%d" % [k / PER, k % PER]] = 1
				m.at = Vector2i(k / PER, k % PER)
				m._go_solo()
				m.skip = true
				var a1 := await until(func(): return m.stage.state == "fight", 10)
				m.stage.sim.blobs[0].lives = 1
				m.stage.sim.blobs[0].m = 900.0
				if m.stage.sim.bomb.size() or m.stage.sim.lid > 0:
					m.stage.sim.score = [0, 2]
				if m.stage.sim.scale.size():
					m.stage.sim.scale.at = -0.99
				if m.stage.sim.ball:
					m.stage.sim.score = [0, 2]
					m.stage.sim.ball.pos = m.stage.sim.gate(20, 450)
					m.stage.sim.ball.vel = m.stage.sim.gate(-600, 450) - m.stage.sim.gate(0, 450)
				var a2 := await until(func(): return m.screen == "result", 60)
				if not a1 or not a2:
					ok.append(["第 %d 关收不了场" % k, false])
			ok.append(["%d 关都开得了、输得掉" % (8 * PER), true])
			m.lesson()
			await create_timer(0.5).timeout
			m._resize()
			m.stage.sim.blobs[0].m = 900.0
			await until(func(): return m.stage.state == "ko", 6.7)
			ok.append(["教学里自己爆了会重来", await until(func(): return m.stage.state == "fight", 15)])
			m._leave_lesson()
			save.d.daily = {day = "2000-01-01", best = 9, run = {a = 1}}
			m.pages.feast()
			ok.append(["过了一天，今日席换新的", save.d.daily.best == 0 and save.d.daily.run.is_empty()])
			save.d.run = {}
			m.pages._sit(false)
			var before: Array = Feast.offers(save.d.run).map(func(x): return x.id)
			m.pages.feast()
			m.pages._sit(false)
			ok.append(["退出再进，三样配料不变", before == Feast.offers(save.d.run).map(func(x): return x.id)])
			var once := Feast.daily("2026-12-26")
			var again := Feast.daily("2026-12-26")
			ok.append(
				[
					"同一天的今日席人人一样",
					(
						str(Feast.table(once)) == str(Feast.table(again))
						and once.seed != Feast.daily("2026-12-27").seed
					)
				]
			)
			for id in m.story.S:
				m.story.play(id, m.market)
				m._resize()
				m.story.tap()
				m._resize()
				m.story.skip()
				m._resize()
				await create_timer(0.2).timeout
				if m.screen == "story":
					m.story._done()
				ok.append(["剧情 %s 转屏、跳过" % id, m.screen == "market"])
			save.d.seen.erase("join2")
			m.market()
			ok.append(["戏没看完就关掉，回来会补上", m.screen == "story" and m.story.id == "join2"])
			m.story.skip()
			m.story._done()
			ok.append(["补完接着走", m.screen == "market"])
			save.d.run = {
				seed = 5,
				who = 0,
				n = 4,
				picks = 5,
				adds = ["chili", "fire"],
				taken = {},
				day = "",
				pick = false,
				lost = 1,
				bet = false,
				more = 0,
			}
			m.pages.day = ""
			m.pages.fight()
			m.skip = true
			await until(func(): return m.stage.state == "fight", 10)
			m._pause()
			for b in m.pause_box.get_children():
				if b is Button and b.text == Lang.t("pause.give"):
					b.pressed.emit()
			await create_timer(2.5).timeout
			ok.append(
				[
					"流水席中途认输，照样被吃掉一样",
					(
						m.screen == "result"
						and save.d.run.adds == ["chili"]
						and save.d.run.taken.has("fire")
					)
				]
			)
			save.d.run = {
				seed = 5,
				who = 0,
				n = 0,
				picks = 1,
				adds = [],
				taken = {chili = 1},
				day = "",
				pick = false,
				lost = 1,
				bet = false,
				more = 0,
			}
			m.pages.day = ""
			m.pages.fight()
			m.skip = true
			await until(func(): return m.stage.state == "fight", 10)
			ok.append(["第一桌输了再战，对面还是电脑在打", m.stage.brains[1] != null])
			var t0 := today()
			save.d.daily = {
				day = t0,
				best = 0,
				run =
				{
					seed = 5,
					who = 0,
					n = 0,
					picks = 1,
					adds = ["chili"],
					taken = {},
					day = t0,
					pick = false,
					lost = 0,
					fight = true,
				},
			}
			m.pages._sit(true)
			ok.append(
				[
					"今日席打一半关掉，回来算输一桌",
					save.d.daily.run.get("taken", {}).has("chili") and m.screen == "fight"
				]
			)
			m.stage.state = "off"
			save.d.daily.run.fight = true
			m.pages._sit(true)
			ok.append(["再关一次就散席", save.d.daily.run.is_empty() and m.screen == "feast"])
			save.d.daily.best = 7
			save.d.daily.trace = "ooxo"
			save.d.daily.who = 3
			ok.append(
				[
					"战绩那段话写得出来",
					(
						m.pages.brag().contains(Data.chars[3].name)
						and m.pages.brag().contains("7")
						and m.pages.brag().contains("🥟🥟💥🥟")
						and m.pages.brag().contains(Data.SITE)
					)
				]
			)
			m.host = "crazy"
			ok.append(["放在游戏平台上，战绩不带网址", not "http" in m.pages.brag()])
			m.host = ""
			m.at = Vector2i(4, 1)
			save.d.spicy = false
			m._go_solo()
			m.skip = true
			await until(func(): return m.stage.state == "fight", 10)
			m.stage.sim.blobs[0].m = 400.0
			await until(func(): return m.screen == "result", 30)
			ok.append(["上菜时自己爆了，不赖客人", m._popped() and texts().has(Lang.t("end.popped"))])
			for i in 8 * PER:  # 找一关抢丸子
				if Data.street[i / PER].nodes[i % PER].t == "ball":
					m.at = Vector2i(i / PER, i % PER)
			m._go_solo()
			m.skip = true
			await until(func(): return m.stage.state == "fight", 10)
			var sm: Sim = m.stage.sim
			sm.ball.pos = sm.size * Vector2(0.5, 0.1)
			sm.ball.vel = Vector2.ZERO
			ok.append(
				[
					"抢丸子时自动瞄丸子",
					m.ctl.auto(sm, 0).dot((sm.ball.pos - sm.blobs[0].pos).normalized()) > 0.98
				]
			)
			m.stage.state = "off"
			save.d.map = {}
			save.d.seen = {learn = true}
			m._first(m.market)
			ok.append(["先学过再进夜市，照样先看开场", m.screen == "story"])
			m.story.skip()
			m.story._done()
			ok.append(["看完接着进夜市", m.screen == "market"])
			save.d.seen = {}
			m.host = "crazy"
			m._first(m.market)
			ok.append(["CrazyGames 上点一下就学打", m.mode == "learn" and m.screen == "fight"])
			m._leave_lesson()
			ok.append(["学完再看开场", m.screen == "story"])
			m.story.skip()
			m.story._done()
			ok.append(["看完也进夜市", m.screen == "market"])
			m.host = ""
			var died := 0
			for k in 6:  # 接完炮就撒手：保命那一步不能被上一步的炮打死
				m.lesson()
				await until(func(): return m.stage.state == "fight", 5)
				m.study._go(m.study.STEPS.find("tuck"))
				await create_timer(1.2 + k * 0.35).timeout
				m.study.rest = 0.9
				await until(func(): return m.study.at() == "over", 3.3)
				var was: Sim = m.stage.sim
				await create_timer(2.2).timeout
				died += int(was.blobs[0].dead or m.stage.sim != was)
				m._leave_lesson()
			ok.append(["保命那步不会一上来就爆（%d/6）" % died, died == 0])
			save.d.n.duo = 0
			save.d.duo = 0
			m._go_duo()
			m.skip = true
			await until(func(): return m.stage.state == "fight", 10)
			ok.append(["双人头一回两边都有说明", m.hud.hint2.size() == 2 and m.hud.hint_t > 0])
			show(ok)
	quit(code)


func today() -> String:
	return root.get_node("/root/Save").today()


func texts() -> Array:
	return m.root.find_children("*", "Label", true, false).map(func(l): return l.text)


class Puppet:
	extends Brain
	var o: Dictionary

	func _init(x: Dictionary) -> void:
		super(0, 0.0)
		o = x

	func act(_s: Sim, _dt: float) -> Dictionary:
		return o


# 真往盘上写几回：坏了、写到一半、旧版的，都得读得回来。用的是另一个文件名，不碰玩家的存档
func _files() -> Array:
	var ok := []
	var p := "user://test_save.cfg"
	var all := [p, p + ".new", p + ".old"]
	var clear := func():
		for f in all:
			DirAccess.remove_absolute(f)
	var text := func(f, s):
		var o := FileAccess.open(f, FileAccess.WRITE)
		o.store_string(s)
		o.close()
	var half := func(f):
		var s := FileAccess.get_file_as_string(f)
		text.call(f, s.left(s.length() / 2))
	var was: String = save.path
	clear.call()
	save.path = p
	save.disk = true
	save.load_all()
	for v in [100, 200]:
		save.d.coin = v
		save.put()
	save.load_all()
	ok.append(["存了读得回来", save.d.coin == 200 and save.no == 2])
	half.call(p)
	save.load_all()
	ok.append(["正本坏了用上一本", save.d.coin == 100 and save.no == 1])
	save.d.coin = 300
	save.put()
	DirAccess.rename_absolute(p, p + ".new")
	save.load_all()
	ok.append(["换本换到一半也认得", save.d.coin == 300])
	clear.call()
	save.put()
	half.call(p)
	save.load_all()
	ok.append(["只剩半本，能捡几项算几项", save.d.coin == 300])
	clear.call()
	text.call(p, '[s]\n\ncoin=70\nmap={\n"0-0": 7\n}\nlite=true\n')
	save.load_all()
	ok.append(["旧版的存档照读", save.d.coin == 70 and save.stars() == 3 and save.d.pic == 0])
	var mine: String = save.pack()
	save.wipe()
	ok.append(["清空了还留着上一份", save.d.coin == 0 and save.d.was == mine and save.d.pic == 0])
	save.wipe()
	ok.append(["连清两回也不丢", save.d.was == mine])
	save.unpack("看我的：\n" + mine.left(40) + "\n " + mine.substr(40) + "\n从手机发送")
	ok.append(["换得回来，折了行、夹了字也认", save.d.coin == 70 and save.stars() == 3])
	save.d.map = {}
	for i in 8:
		save.d.map["%d-0" % i] = 7
		save.d.map["%d-1" % i] = 7
	ok.append(["攒多了提醒备份，只提一回", save.nag() and not save.nag()])
	clear.call()
	save.disk = false
	save.path = was
	return ok


# 八种炮各自的脾气，和点心谱里写的得是一回事
func _kinds() -> Array:
	var ok := []
	var still := {move = Vector2.ZERO, aim = Vector2.ZERO, hold = false}
	var both := [still, still]
	# 空台面，我在左边，他在右边，都站着
	var table := func(who: int, arena := 0) -> Sim:
		var s := Sim.new()
		s.setup(arena, [who, 0], false, 5)
		s.calm = true
		s.rest = 0.0
		s.doughs.clear()
		s.posts.clear()
		s.blobs[0].pos = Vector2(400, 450)
		s.blobs[1].pos = Vector2(1100, 450)
		s.blobs[0].aim = Vector2.RIGHT
		return s
	# 打一炮，走到打中或者落地。返回 [打中没有, 他胖了多少, 走过的路]
	var fire := func(s: Sim, c: float) -> Array:
		var f := s.blobs[1]
		var was := f.m
		s.shoot(s.blobs[0], c)
		var d: Sim.Dough = s.doughs[-1] if s.blobs[0].ch.shot != "triple" else s.doughs[1]
		var way := [d.pos]
		var t0 := s.t
		while s.t < t0 + 3 and d.hot and f.m == was and s.doughs.has(d):
			s.step(1 / 120.0, both)
			way.append(d.pos)
		return [f.m > was, f.m - was, way]
	for who in 8:
		var got: Array = fire.call(table.call(who), 0.8)
		ok.append(["%s 正对着打得中" % Data.chars[who].id, got[0]])
	# 汤圆：站着打是直的，跑着打拐个弯，还是打得中；挡在正中间的木桩绕得过去
	var s: Sim = table.call(1)
	var got: Array = fire.call(s, 0.6)
	ok.append(["汤圆站着打是直的", got[2].all(func(p): return absf(p.y - 450) < 2)])
	for side in [-1, 1]:
		s = table.call(1)
		s.posts.append({pos = Vector2(750, 450), r = 58.0, k = 0.75, hit = 0.0})
		s.blobs[0].vel = Vector2(0, 420 * side)
		got = fire.call(s, 0.6)
		var far := 0.0
		for p in got[2]:
			far = maxf(far, (p.y - 450) * side)
		ok.append(
			["汤圆往%s跑着打，绕过木桩打中，偏出去 %.0f" % ["下" if side > 0 else "上", far], got[0] and far > 60]
		)
		s = table.call(0)
		s.posts.append({pos = Vector2(750, 450), r = 58.0, k = 0.75, hit = 0.0})
		ok.append(["白团子绕不过去", not fire.call(s, 0.6)[0]])
	# 肉包：旁边的被汤推开
	s = Sim.new()
	s.setup(0, [2], false, 5, [{}, {}], {mode = "wave", waves = []})
	s.rest = 0.0
	s.doughs.clear()
	s.blobs[0].pos = Vector2(400, 450)
	s.blobs[0].aim = Vector2.RIGHT
	var mobs := []
	for y in [450, 370, 750]:
		var q := Horde.spawn(s, "gao" if y == 450 else "xiao", Vector2(800, y))
		q.came = true
		q.limit = 400
		mobs.append(q)
	var was := mobs.map(func(q): return q.m)
	s.shoot(s.blobs[0], 0.9)
	var soup := false
	for i in 90:
		s.step(1 / 120.0, [still])
		soup = soup or s.events.any(func(e): return e.k == "soup")
	ok.append(["肉包溅一圈：挨着的也胖一点，远的没事", soup and mobs[1].m > was[1] and mobs[2].m == was[2]])
	# 青团：弹一次多撑人一截
	var b: Sim.Blob = table.call(4).blobs[0]
	var k := range(5).map(func(n): return Sim.banked(b, n))
	ok.append(["青团越弹越撑人 %s" % [k], k[1] < k[2] and k[2] < k[3] and k[3] == k[4]])
	# 麻球：撞墙崩芝麻，肉没有凭空多出来
	s = table.call(5)
	s.blobs[0].aim = Vector2.UP
	var sum := func(q: Sim) -> float:
		var m := q.blobs[0].m
		for d in q.doughs:
			m += d.m
		return m
	var all: float = sum.call(s)
	s.shoot(s.blobs[0], 0.8)
	var most := 0
	for i in 60:
		s.step(1 / 120.0, both)
		most = maxi(most, s.doughs.filter(func(d): return d.look == Shots.SEED).size())
	ok.append(["麻球撞墙崩 %d 粒" % most, most >= 2 and sum.call(s) < all * 1.06])
	# 榴莲：一路粘上，越滚越重，地上的没了
	s = table.call(6)
	for i in 4:
		s.add_dough(Vector2(560 + i * 90, 450 + 18 * (i % 2)), 4.0)
	s.shoot(s.blobs[0], 0.5)
	var ball: Sim.Dough = s.doughs[-1]
	var m0 := ball.m
	for i in 45:
		s.step(1 / 120.0, both)
	ok.append(
		[
			"榴莲粘了 %d 块，%.0f 克滚到 %.0f 克" % [ball.load, m0, ball.m],
			ball.load == 4 and ball.m > m0 + 10 and s.doughs.size() <= 1
		]
	)
	# 寿桃：越过木桩砸中；抛着的时候碰不到人；看准了也接得住
	s = table.call(7)
	s.posts.append({pos = Vector2(750, 450), r = 58.0, k = 0.75, hit = 0.0})
	ok.append(["寿桃越过木桩砸中", fire.call(s, 0.6)[0]])
	s = table.call(7)
	s.shoot(s.blobs[0], 0.6)
	var f := s.blobs[1]
	var held := false
	for i in 200:
		var d: Sim.Dough = s.doughs[0] if s.doughs.size() else null
		if d and d.fly > 0 and Brain._incoming(s, f) == d and Brain._eta(f, d) < 0.08:
			f.gape = maxf(f.gape, 0.05)
		s.step(1 / 120.0, both)
		held = held or s.events.any(func(e): return e.k == "catch" and e.b == 1)
	ok.append(["寿桃落下来那一下接得住", held])
	# 飞到一半屏幕转了个方向，还是砸在他身上
	for who in [1, 7]:
		s = table.call(who)
		s.blobs[0].vel = Vector2(0, 420)
		s.shoot(s.blobs[0], 0.6)
		s.blobs[0].vel = Vector2.ZERO
		was = [s.blobs[1].m]
		for i in 200:
			if i == 25:
				s.turn()
			s.step(1 / 120.0, both)
		ok.append(["%s 飞到一半转屏，照样打中" % Data.chars[who].id, s.blobs[1].m > was[0]])
	# 还回去的金炮谁打都是直的
	for who in [1, 7]:
		s = table.call(who)
		s.blobs[0].golden = true
		s.blobs[0].vel = Vector2(0, 420)
		s.shoot(s.blobs[0], 0.6)
		var d := s.doughs[0]
		ok.append(["%s 还金炮是直的" % Data.chars[who].id, d.fly == 0 and d.curl == 0 and d.gold])
	return ok

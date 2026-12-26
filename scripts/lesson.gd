class_name Lesson
extends RefCounted
# 边玩边学：走、打、捡、接、吐、绝活、撑爆。每一步都要真做到才往下走，做错了就再来，不会输。

class Dummy extends Brain: # 陪练：站着，或者隔一会儿慢慢吐一炮
	var lob := false
	var gap := 1.2
	func act(s: Sim, dt: float) -> Dictionary:
		var b := s.blobs[me]; var f := s.foe(b); var to := f.pos - b.pos; gap -= dt
		var hold := lob and gap <= 0
		if hold and b.charge >= .6: hold = false; gap = 1.7
		return { move = Vector2.ZERO, aim = to, hold = hold, mum = true }

var m: Node
var step := -1
var n := 0
var rest := 0.0
var foe: Dummy
var late := 0.0                  # 刚挨了一炮：这时才按就是按晚了
var beat := 0                    # 接炮那步连着挨了几下

func _init(main: Node) -> void: m = main

func start() -> void:
	m.stage.quiet = false; m.stage.start({ arena = 0, chars = [0, 2], ai = [-1.0, 0.0], portrait = m.port(), calm = true, hats = [Save.d.hat, ""] })
	foe = Dummy.new(1, 0); m.stage.brains[1] = foe; m.stage.go(); m.ctl.enabled = true; _go(maxi(step, 0))

func _touch() -> bool: return m.ctl.touch_used or DisplayServer.is_touchscreen_available()

func _text() -> Array:
	var t := _touch(); var g: bool = m.ctl.pad_used; var l := "右" if Save.d.swap else "左"; var r := "左" if Save.d.swap else "右"
	return [["推左摇杆，走进圈里" if g else "%s手按住屏幕，拖着走进圈里" % l if t else "按 WASD 走进圈里", 3], ["按住 A 鼓劲，松手开炮" if g else "%s手按住鼓劲，松手开炮" % r if t else "鼠标指着他，按住鼓劲，松开就打", 2], ["打出去的是你身上的肉，捡回来", 4],
		["光圈缩到身上那一下按住，接住他的炮", 2], ["你要爆了！快开炮，把肉吐出去", 1], ["火候条满了！鼓到底再松手，放绝活", 1], ["他快撑爆了，送他一炮", 1]][step]

func _go(k: int) -> void:
	step = k; n = 0; rest = 0; late = 0; beat = 0; var s: Sim = m.stage.sim; var a := s.blobs[0]; var b := s.blobs[1]; m.stage.marks.clear(); foe.lob = false; b.limit = b.ch.limit
	match step:
		0: for p in [Vector2(520, 220), Vector2(420, 690), Vector2(760, 450)]: m.stage.marks.append(p if not s.portrait else Vector2(p.y, 1600 - p.x))
		2: a.m = minf(a.m, 62)
		3: foe.lob = true; foe.gap = 1.6; a.window = .24
		4: a.m = a.limit + 3; a.hold_t = 2.6; b.m = minf(b.m, 80)
		5:
			a.m = 100; a.heat = 1.0; b.m = 60; for i in 7: s.add_dough(a.pos + Vector2.from_angle(TAU * i / 7) * 210, 6.0, 300.0)
		6: a.heat = 0.0; s.doughs.assign(s.doughs.filter(func(d): return not d.hot)); a.m = minf(a.m, 110); b.over = 0.0; b.m = b.limit * .93; b.pos = s.P(1180, 450) if not s.portrait else Vector2(450, 420)
	var t := _text(); m.hud.task = { s = t[0], n = 0, need = t[1] }

func event(e: Dictionary) -> void: # 舞台把每件事都告诉我一声
	match step:
		1: if e.k == "hit" and e.b == 1 and e.by == 0: _tick() if e.m > 9 else m.stage.fx.say(m.stage.sim.blobs[1].pos - Vector2(0, 130), "鼓久一点！", Color("ffd84d"), 46)
		2: if e.k == "eat" and e.b == 0: _tick()
		3:
			if e.k == "catch" and e.b == 0: _tick()
			elif e.k == "hit" and e.b == 0: # 早了、晚了、没按，说的话不一样；老接不住就放宽一点
				var a: Sim.Blob = m.stage.sim.blobs[0]; var early := a.charge >= 0 or a.idle < .5; beat += 1; late = 0.0 if early else .45; _tell("再等等，别按太早" if early else "光圈贴到身上，马上按住"); if beat >= 3: a.window = minf(.42, .24 + .06 * (beat - 2))
			elif e.k == "charge" and e.b == 0 and late > 0: late = 0; _tell("早一点点就接住了")
		4: if e.k == "saved" and e.b == 0: _tick()
		5:
			if e.k == "ult" and e.b == 0: _tick(); rest = 2.2
			elif e.k == "shoot" and e.b == 0 and n == 0: m.stage.fx.say(m.stage.sim.blobs[0].pos - Vector2(0, 130), "鼓到底再松！", Color("ffd84d"), 46)

func _tell(s: String) -> void: m.stage.fx.say(m.stage.sim.blobs[0].pos - Vector2(0, 205), s, Color("ffd84d"), 46, 1.5)

func _tick() -> void:
	n += 1; m.hud.task.n = n; Snd.play("full", 1.0 + n * .12)
	if n >= m.hud.task.need and rest <= 0: rest = .9; Snd.play("saved")

func tick(dt: float) -> void:
	var s: Sim = m.stage.sim
	if m.stage.state != "fight": return
	m.stage._back() # 画面为了顺滑把人往前挪过一点，先放回原处，不然下面摆的位置会被它盖掉
	var a := s.blobs[0]; var b := s.blobs[1]; late -= dt; m.hud.task.s = _text()[0]
	if step == 4 or step == 3 and rest > 0: s.doughs.assign(s.doughs.filter(func(d): return not d.hot or d.own != 1)) # 学保命时，上一步还在飞的炮不算
	if rest > 0:
		rest -= dt
		if rest <= 0: _go(step + 1)
		return
	match step:
		0:
			for i in range(m.stage.marks.size() - 1, -1, -1): if a.pos.distance_to(m.stage.marks[i]) < 66 + a.r() * .4: m.stage.marks.remove_at(i); _tick()
		2: if s.doughs.filter(func(d): return not d.hot).size() < 3: s.add_dough(s.P(s.rng.randf_range(300, 900), s.rng.randf_range(180, 720)) if not s.portrait else Vector2(s.rng.randf_range(180, 720), s.rng.randf_range(700, 1300)), 8.0, 500.0)
		3, 5, 6: if a.m > 135: a.m -= dt * 40
	if step == 5: a.heat = 1.0 if n == 0 else a.heat
	if step != 6 and b.m > 112: b.m = minf(b.m - dt * 60, 130) # 没教到最后一步，先不许他爆
	if step in [1, 5, 6]: if a.m < 45: a.m += dt * 12
	if step == 6 and b.fat < .85: b.m += dt * 10

func over(w: int) -> bool: # 撑爆他就毕业；自己爆了就从这一步重来
	if w == 0 and step >= 4: return true
	start(); return false

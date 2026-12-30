class_name Hud
extends Control

# 两根体重条、局数、摇杆。体重条的长度就是皮能撑多大，憋回去一次就短一截。

const TIPS := {
	hit = 5,
	fat = 4,
	over = 3,
	empty = 4,
	catch = 4,
	tuck = 6,
	heat = 6,
	wave = 5,
	serve = 5,
	ball = 5,
	scale = 6,
	bomb = 6,
	ring = 6,
	rally = 7,
	gold = 6,
	cat = 5,
	rush = 4,
	big = 5,
	picky = 6,
	dish = 4,
	lob = 5,
	split = 4,
	revive = 4,
	fury_guard = 5,
	fury_tilt = 5,
	fury_legs = 5,
	fury_goo = 5,
	fury_dash = 5,
	fury_shed = 5,
	fury_twins = 5,
	fury_noodle = 5,
}  # 哪些提示、各亮几秒，说什么在 lang/text.txt 的 tip.

const SHOWN := 1.25  # 教学里新的一步，先在画面中间亮相这么久，再挪到边上去

var stage: Stage
var ctl: Controls
var wins := [0, 0]
var need := 2
var names := ["", ""]
var duo := false
var show_m := [100.0, 100.0]
var show_l := [170.0, 170.0]
var hint := ""
var hint_t := 0.0
var hint2 := []  # 双人头一回：两边各看各的键
var clock := 0  # 限时的小目标是几秒，0 就是没有
var up := false  # 横屏时自己走到底边，提示条就挪到上面去
var touch_help := 0.0
var task := {}  # 教学里正在做的事
var demo := -1  # 教学里比划给人看的手势：0 走，1 打，2 收，3 拖着瞄，-1 没有
var demo_to := Vector2.UP
var adds := [{}, {}]  # 流水席两边各带了什么配料
var time := 0.0
# 分三层：底板和名字画在一张图上，变了才重画，平时一次贴完；体重条和摇杆每帧画，但都合成一次；体重数字变了才写。
var base := Control.new()
var board := SubViewport.new()
var paint := Control.new()
var used: Array[Rect2] = []  # 图上哪几块有东西，只贴这几块
var bars := Control.new()
var nums := Control.new()
var word := Control.new()  # “收”上面的字。只描一回，跟着圈挪
var tip := Control.new()  # 冒出来的提示，靠整体透明度淡掉
var flames := [Control.new(), Control.new()]  # 技能条头上的火苗牌：没满是暗的，满了亮起来，一跳一跳
var kb := 0
var kn := 0
var said := ""
var count: int:
	get:
		return stage.sim.blobs.size() if stage.sim else 0
var lives := 0  # 掌柜还剩几条命
var ping := -1  # 联机时来回要多少毫秒，由 main.gd 写在左下角，别的地方都有玩法要用
var show_h := [0.0, 0.0]  # 火候
var lit := [-1, -1]  # 火苗牌画成什么样了：0 暗着，1 到 3 是亮着的三张火

var card := Control.new()  # 教学里说该做什么的牌子
var coach := Control.new()  # 教学里画在人旁边的按键：眼睛都盯着人，不看边上
var card_t := 99.0  # 牌子亮相多久了
var coaching := false
var holding := false  # 这一步是按住再松开，按键底下画一根会涨的条

var _poke := 99.0  # 牌子多久以前抖过一下
var _heard := true
var _pop := 1.0  # 对局里的提示条蹦出来多久了
var _dock := Vector2.ZERO  # 牌子在边上的位置，人走到那儿了会慢慢让开
var _card_w := 0.0
var _card_k := 0
var _coach_k := 0
var _was := [[0, 0], 0, 0]  # 上回看到的比分、掌柜的命、客人还能气走几位。变了就在那儿炸一圈
var _pops := []  # [在哪, 什么颜色, 多久了]
var _owe := 0.0


func _ready() -> void:
	Ink.use(bars)
	board.transparent_bg = true
	board.set("disable_3d", true)
	board.render_target_update_mode = SubViewport.UPDATE_DISABLED
	board.add_child(paint)
	add_child(board)
	base.material = Ink.lay
	base.draw.connect(_base)
	paint.draw.connect(_paint)
	bars.draw.connect(_bars)
	nums.draw.connect(_nums)
	tip.draw.connect(_tip)
	word.draw.connect(_word)
	for i in 2:
		flames[i].draw.connect(_flame.bind(i))
		flames[i].hide()
	card.draw.connect(_card)
	coach.draw.connect(_coach)
	card.hide()
	coach.hide()
	for n in [base, bars] + flames + [nums, word, tip, coach, card]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(n)


func _off() -> bool:
	return stage.sim == null or stage.cfg.get("demo", false)


func _process(dt: float) -> void:
	time += dt
	hint_t = maxf(0, hint_t - dt)
	touch_help = maxf(0, touch_help - dt)
	if not is_visible_in_tree() or _off():
		return
	_teach(dt)
	# 高帧率时隔帧算一次，两帧的时间一起走。暂停时舞台不动，spare 停在哪都有可能，就不看它
	_owe += dt
	if stage.spare == 1 and stage.can_process():
		return
	dt = _owe
	_owe = 0
	var s := stage.sim
	var bs := s.blobs
	var key := []
	for i in count:
		show_m[i] = lerpf(
			show_m[i],
			bs[i].m if not bs[i].dead or stage.state == "kill" else 0.0,
			1 - exp(-10 * dt)
		)
		show_l[i] = lerpf(show_l[i], bs[i].limit, 1 - exp(-6 * dt))
		show_h[i] = lerpf(show_h[i], bs[i].heat, 1 - exp(-9 * dt))
		key.append_array(
			[
				roundi(show_m[i]),
				roundi(show_l[i]),
				bs[i].over > 0 and _blink(),
				bs[i].heat >= 1 and _slow()
			]
		)
	if Games.scored(s):
		wins = s.score
		need = s.goals
	elif s.raging:
		lives = bs[1].lives if not bs[1].dead else 0
	if clock > 0:
		key.append(mini(ceili(stage.stats.t), 999))
	_changed(dt)
	if size.x > size.y:
		var lo := 0.0
		var hi := 1.0
		for i in count:
			if not bs[i].dead and (i == stage.me or duo):
				var y := bs[i].pos.y / s.size.y
				lo = maxf(lo, y)
				hi = minf(hi, y)
		if lo > 0.74 and hi > 0.32:
			up = true
		elif lo < 0.5 or hi < 0.24:
			up = false
	var a := hash(
		[
			size,
			ctl.unit,
			Lang.code(),
			global_position,
			_dense(),
			wins,
			names,
			need,
			duo,
			adds,
			task.get("at", ""),
			lives,
			_goal(),
			count,
		]
	)
	if a != kb:
		kb = a
		kn = 0
		word.queue_redraw()
		_redo()
	key.append(touch_help > 0 and ctl.touches.is_empty())
	var b := hash(key)
	if b != kn:
		kn = b
		nums.queue_redraw()
	word.hide()
	bars.queue_redraw()
	_burn()
	tip.modulate.a = minf(1, hint_t * 3) if task.is_empty() else 0.0
	tip.visible = tip.modulate.a > 0
	if tip.visible and said != hint + str(size, up, hint2):
		said = hint + str(size, up, hint2)
		_pop = 0.0
		tip.queue_redraw()
	if _pop < 0.3:  # 蹦一下，眼角也能瞥见
		_pop += dt
		var u := minf(1, _pop / 0.3)
		tip.scale = Vector2.ONE * (lerpf(0.7, 1, 1 - pow(1 - u, 3)) + 0.1 * sin(PI * u))


# 比分涨了、掌柜掉了一条命、气走一位客人：那个小图标炸一圈，不然没人发现它变了
func _changed(dt: float) -> void:
	for a in _pops:
		a[2] += dt
	_pops = _pops.filter(func(a): return a[2] < 0.7)
	var g := _goal()
	var hearts: int = g[2] if g.size() else 0
	var now := [wins.duplicate(), lives, hearts]
	if now == _was:
		return
	if not stage.state in ["fight", "kill", "ko"]:  # 刚开场，不算变
		_was = now
		return
	var q := _sides()
	for i in mini(count, 2):
		var gone: bool = i == 1 and lives < _was[1]
		var up: bool = wins[i] > _was[0][i]
		if not gone and not up:
			continue
		var o: Vector2 = q[i][0]
		var s := -1.0 if q[i][2] else 1.0
		var dots: int = _was[1] if gone else need
		var z := UI.fit(names[i], 36, q[i][1] - 40 * dots - 20 - (130 if q[i][1] > 420 else 0))
		var at: float = UI.wide(names[i], z) + 30
		at += lives * 44.0 + 4 if gone else (wins[i] - 1) * 38.0
		_pops.append([q[i][3] * (o + Vector2(s * at, 19)), UI.RED if gone else UI.YOLK, 0.0])
	if hearts < _was[2] and g[3] > 0:
		var v := size
		var w: float = maxf(UI.wide(g[0], 50), 210) + 60
		var x: float = v.x - 26 - w / 2 + (hearts - (g[3] - 1) * 0.5) * 50
		_pops.append([Vector2(x, 98), UI.RED, 0.0])
	_was = now


# 技能条有多长。火苗牌压在它的头上
func _heat_w(w: float) -> float:
	return minf(w, 360.0) if w > 420 else w - 44  # 窄屏上中间还有一块表，短一截让开它


# 火苗牌各就各位。暗着的时候画一次就放着，亮了才轮着换三张火
func _burn() -> void:
	var q := _sides()
	var small := duo and size.y > size.x  # 面对面坐时条贴着屏幕边，牌子大了会切掉
	for i in 2:
		var n: Control = flames[i]
		n.visible = i < count
		if not n.visible:
			continue
		var o: Vector2 = q[i][0]
		var s := -1.0 if q[i][2] else 1.0
		var tr: Transform2D = q[i][3]
		var on: bool = stage.sim.blobs[i].heat >= 1
		n.position = tr * (o + Vector2(s * (_heat_w(q[i][1]) - 4), 92 if small else 98))
		n.rotation = tr.get_rotation() + (0.1 * sin(time * 7) if on else 0.0)
		n.scale = (
			Vector2.ONE * (0.72 if small else 1.0) * (1.08 + 0.12 * sin(time * 9) if on else 1.0)
		)
		var look := 1 + int(time * 9) % 3 if on else 0
		if look != lit[i]:
			lit[i] = look
			n.queue_redraw()


func _flame(i: int) -> void:
	var n: Control = flames[i]
	if lit[i] > 0:
		Bits.put(n, "aura%d" % (lit[i] - 1), Vector2.ZERO, 0.4)
	Bits.put(n, "things_badge%d" % int(lit[i] > 0), Vector2.ZERO, 0.52)
	Bits.put(
		n,
		"things_add_fire",
		Vector2(0, 1),
		0.6,
		Color.WHITE if lit[i] > 0 else Color(0.72, 0.62, 0.58, 0.75)
	)


# ---- 教学的牌子 ----
# 新的一步：牌子从中间蹦出来，停一会儿，再挪到边上
func deal() -> void:
	card_t = 0.0
	_poke = 99.0
	_heard = false


# 原地抖一下：做到了一次，或者半天没动静
func nudge() -> void:
	_poke = 0.0


func _teach(dt: float) -> void:
	card.visible = not task.is_empty()
	coach.visible = card.visible and coaching and card_t > SHOWN
	if not card.visible:
		return
	card_t += dt
	_poke += dt
	if not _heard and card_t > 0.05:
		_heard = true
		Snd.play("toss")
	var port := size.y > size.x
	var k := hash([task, size, Lang.code()])
	if k != _card_k:
		_card_k = k
		card.queue_redraw()
	var to := Vector2(size.x / 2, 226.0 if up or port else size.y - 88.0)
	_dock = to if _dock == Vector2.ZERO or card_t < SHOWN else _dock.lerp(to, 1 - exp(-9 * dt))
	var go := smoothstep(SHOWN, SHOWN + 0.35, card_t)
	var t := minf(1, card_t / 0.24)
	var z := lerpf(clampf((size.x - 50) / maxf(1, _card_w), 1, 1.45), 1, go)
	z *= lerpf(0.4, 1, 1 - pow(1 - t, 3)) + 0.16 * sin(PI * t)
	if _poke < 0.4:
		z *= 1 + 0.14 * sin(PI * _poke / 0.4)
	card.scale = Vector2.ONE * z
	card.modulate.a = minf(1, card_t / 0.08)
	card.position = Vector2(size.x / 2, size.y * (0.46 if port else 0.37)).lerp(_dock, go)
	if not coach.visible:
		return
	k = hash([task.keys, Lang.code()])
	if k != _coach_k:
		_coach_k = k
		coach.queue_redraw()
	var w := stage.world.get_global_transform()
	var r: float = stage.views[0].rd * w.get_scale().y
	var at: Vector2 = w * stage.views[0].position - global_position
	coach.position = at + Vector2(0, r + 74 if at.y < size.y * 0.6 else -r - 130)
	coach.scale = Vector2.ONE * (0.88 if holding and _press() > 0 else 1.0 + 0.05 * sin(time * 5))


# 比划着按住：涨到几成了，0 是松着
func _press() -> float:
	var t := fmod(time, 1.9)
	return clampf(t / 1.0, 0.01, 1) if t < 1.15 else 0.0


func _card() -> void:
	if task.is_empty():
		return
	var kw := Keys.wide(task.keys, 66) + 18 if task.keys.size() else 0.0
	var dots: float = task.need * 44 + 16
	var sz := UI.fit(task.s, 48 if size.x > size.y else 42, size.x - 112 - dots - kw)
	var tw := UI.wide(task.s, sz)
	var w := tw + 86 + dots + kw
	_card_w = w
	var done: bool = task.n >= task.need
	card.draw_style_box(
		UI.box(Color("a9da74") if done else UI.YOLK, 30, 7), Rect2(-w / 2, -47, w, 96)
	)
	if kw > 0:
		Keys.draw(card, task.keys, Vector2(-w / 2 + 34, -4), 66)
	card.draw_string(
		UI.font,
		Vector2(-w / 2 + 38 + kw, sz * 0.36 - 3),
		task.s,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		sz,
		UI.INK
	)
	# 做到几次了
	card.draw_style_box(UI.plate(24), Rect2(w / 2 - dots - 24, -30, dots, 54))
	for k in task.need:
		var p := Vector2(w / 2 - 54 - (task.need - 1 - k) * 44, -3)
		Bits.put(card, "things_pip%d" % int(k < task.n), p, 0.36)


func _coach() -> void:
	if task.is_empty() or task.keys.is_empty():
		return
	Keys.draw(coach, task.keys, Vector2(-Keys.wide(task.keys, 96) / 2, 0), 96)


func _blink() -> bool:
	return fmod(time, 0.16) < 0.08


func _slow() -> bool:
	return fmod(time, 0.5) < 0.25


# 这一场要干什么，写在右上角：[大字, 小字, 几颗心, 共几颗]
func _goal() -> Array:
	var s := stage.sim
	if s.serve.size():
		return [
			Lang.t("hud.served", [s.serve.done, s.serve.need]),
			"",
			s.serve.hearts - s.serve.miss,
			s.serve.hearts,
		]
	if s.endless:
		return [Lang.t("hud.wave", maxi(1, s.wave)), "", 0, 0]
	if s.waves.size() and s.hunt and stage.mode == "wave":
		return [
			Lang.t("hud.waves", [maxi(1, s.wave), s.waves.size()]),
			(
				Lang.t("hud.left", s.mobs.size() + s.queue.size())
				if s.mobs.size() + s.queue.size()
				else Lang.t("hud.coming")
			),
			0,
			0,
		]
	return []


# 每边的条：起点、多宽、往哪边长。两人面对面坐时，上面那条倒过来给对面的人看
func _sides() -> Array:
	var v := size
	if v.y > v.x and duo:
		return [
			[Vector2(40, v.y - 116), v.x - 80, false, Transform2D()],
			[Vector2(40, 0), v.x - 80, false, Transform2D(PI, Vector2(v.x, 116))],
		]
	if v.y > v.x:
		return [
			[Vector2(36, 26), v.x * 0.5 - 100, false, Transform2D()],
			[Vector2(v.x - 36, 26), v.x * 0.5 - 100, true, Transform2D()],
		]
	return [
		[Vector2(44, 20), v.x * 0.5 - 130, false, Transform2D()],
		[Vector2(v.x - 44, 20), v.x * 0.5 - 130, true, Transform2D()],
	]


func _tint(i: int) -> Color:
	if stage.sim.blobs[i].over > 0:
		return Color.WHITE if _blink() else Color("ff3a22")
	var f := clampf(show_m[i] / show_l[i], 0, 1)
	return Color("fff1d6").lerp(Color("ffb52e"), smoothstep(0.5, 0.75, f)).lerp(
		Color("ff3a22"), smoothstep(0.75, 0.97, f)
	)


# 记下这块有东西，留一圈给描边和投影
func _use(r: Rect2, tr := Transform2D()) -> void:
	r = (tr * r).grow(16).intersection(Rect2(Vector2.ZERO, size))
	var i := 0
	while i < used.size():  # 挨着的并成一块，叠着贴会发暗
		if used[i].intersects(r):
			r = r.merge(used[i])
			used.remove_at(i)
			i = 0
		else:
			i += 1
	used.append(r)


# 一个逻辑单位是屏幕上几个点
func _dense() -> Vector2:
	var w := get_window()
	if w.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT:  # 电脑上选了流畅，见 main.gd 的 _sharp
		return Vector2.ONE
	return Vector2(w.size) / get_viewport_rect().size


# 换了内容：图和屏幕一样大，点对点画，字才不会糊
func _redo() -> void:
	var k := _dense()
	var o := global_position * k
	board.size = Vector2i((size * k).ceil()) + Vector2i.ONE
	board.oversampling_override = k.x
	board.canvas_transform = Transform2D(0, k, 0, o - o.floor())
	board.render_target_update_mode = SubViewport.UPDATE_ONCE
	paint.queue_redraw()


func _base() -> void:
	if _off():
		return
	var k := _dense()
	var o := global_position * k
	for r in used:
		var a := (r.position * k).floor()
		var b := Rect2(a, (r.end * k).ceil() - a)
		base.draw_texture_rect_region(
			board.get_texture(), Rect2((o.floor() + a) / k - global_position, b.size / k), b
		)


func _paint() -> void:
	used.clear()
	base.queue_redraw()
	if _off():
		return
	var v := size
	var port := v.y > v.x
	var q := _sides()
	for i in count:
		var o: Vector2 = q[i][0]
		var w: float = q[i][1]
		var rev: bool = q[i][2]
		var s := -1.0 if rev else 1.0
		paint.draw_set_transform_matrix(q[i][3])
		var plate := UI.plate()
		var box := Rect2(
			o.x - 18 if not rev else o.x - w - 18, o.y - 14, w + 36, 130.0 if w > 420 else 170.0
		)
		paint.draw_style_box(plate, box)
		_use(box, q[i][3])
		var dots: int = (lives if i == 1 else 0) if stage.sim.raging else maxi(0, need)
		var nz := UI.fit(names[i], 36, w - 40 * dots - 20 - (130 if w > 420 else 0))
		UI.text(paint, Vector2(o.x, o.y + 32), names[i], nz, UI.PAPER, 1 if rev else -1)
		var nx: float = o.x + s * (UI.wide(names[i], nz) + 30)
		if stage.sim.raging:
			for k in lives if i == 1 else 0:
				_heart(paint, Vector2(nx + s * (k * 44 + 4), o.y + 19), 20, true)
		elif need > 0:
			for k in need:  # 空着的也描一圈，看得出一共要几分
				var p := Vector2(nx + s * k * 38, o.y + 19)
				if k < wins[i]:
					Bits.put(paint, "things_pip1", p, 0.4)
				else:
					paint.draw_arc(p, 12, 0, TAU, 28, Color("c9a58c"), 4, true)
	paint.draw_set_transform(Vector2.ZERO)
	var g := _goal()
	if not g.is_empty():  # 右上角：这一场的进度。一起扛时放中间
		var mid := count > 1
		var z := 50
		var w: float = (
			maxf(UI.font.get_string_size(g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z).x, 210) + 60
		)
		var x := v.x - 26 - w if not mid else v.x / 2 - w / 2
		var y := 6.0 if not mid else 124.0 if not port else v.y / 2 - 40
		var plate := UI.plate()
		if mid and port:
			paint.draw_style_box(plate, Rect2(10, v.y / 2 - 28, 150, 56))
			_use(Rect2(10, v.y / 2 - 28, 150, 56))
			UI.text(paint, Vector2(85, v.y / 2 + 13), g[0], 34, UI.YOLK, 0, 0.28, 136)
		if not mid or not port:
			var box := Rect2(x, y, w, 122.0 if g[1] != "" or g[3] > 0 else 76.0)
			paint.draw_style_box(plate, box)
			_use(box)
			UI.text(paint, Vector2(x + w / 2, y + 54), g[0], z, UI.YOLK)
			UI.text(paint, Vector2(x + w / 2, y + 104), g[1], 32, UI.PAPER)
		for k in g[3]:
			_heart(paint, Vector2(x + w / 2 + (k - (g[3] - 1) * 0.5) * 50, y + 92), 19, k < g[2])
	for i in count:  # 配料排在体重条下面，叠了几层就标几
		var x := (44.0 if i == 0 else v.x - 44.0) if not port else (36.0 if i == 0 else v.x - 36.0)
		var y := 162.0 if not port else 214.0
		var s := 1.0 if i == 0 else -1.0
		var k := 0
		for id in adds[i]:
			var p := Vector2(x + s * (22 + (k % 7) * 50), y + (k / 7) * 52)
			Art.add(paint, id, p, 21)
			if adds[i][id] > 1:
				UI.text(paint, p + Vector2(17, 24), str(adds[i][id]), 26, UI.YOLK)
			k += 1
		if k:
			var a := x + s * 22
			var b := a + s * 50 * (mini(k, 7) - 1)
			_use(Rect2(minf(a, b) - 26, y - 26, absf(b - a) + 52, 52 * ((k + 6) / 7) + 16))
	if not task.is_empty():  # 第几步，一共几步：写在“跳过”底下
		var nth := Vector2(v.x - 64, 412.0 if port else 286.0)
		UI.text(paint, nth, task.at, 36, UI.YOLK, 0)
		_use(Rect2(nth - Vector2(60, 44), Vector2(120, 62)))


func _heart(n: CanvasItem, p: Vector2, r: float, on: bool) -> void:
	Bits.put(n, "things_heart%d" % int(on), p, (r + 6) / 48)


# 手该按在哪：位置、写什么、是不是朝着对面那位
func _spots() -> Array:
	if duo:
		var out := []
		for i in 2:
			for far in 2:
				var at: Vector2 = ctl.home(i)
				if far:
					at.x += size.x * (0.25 if size.x > size.y else 0.5 - i)
				out.append(
					[
						at - position,
						Lang.t(["hud.move", "hud.fire"][far]),
						i == 1 and size.y > size.x
					]
				)
		return out
	var at := Vector2(size.x * (0.78 if ctl.swap else 0.22), size.y - 190)
	return [
		[ctl.home(0) - position if ctl.pinned(0) else at, Lang.t("hud.move"), false],
		[Vector2(size.x * (0.22 if ctl.swap else 0.78), size.y - 190), Lang.t("hud.fire"), false],
	]


func _bars() -> void:
	if _off():
		return
	var q := _sides()
	var n := bars
	for i in count:
		var o: Vector2 = q[i][0]
		var w: float = q[i][1]
		var rev: bool = q[i][2]
		var h := 32.0
		var y := o.y + 46
		var full: float = w * minf(1, show_l[i] / 212.0)
		var on := maxf(h, full * clampf(show_m[i] / show_l[i], 0, 1))
		n.draw_set_transform_matrix(q[i][3])
		Ink.pill(n, Rect2(o.x - 6 if not rev else o.x - full - 6, y - 6, full + 12, h + 12), UI.INK)
		Ink.pill(n, Rect2(o.x if not rev else o.x - full, y, full, h), Color("6b3a2c"))
		Ink.pill(n, Rect2(o.x if not rev else o.x - on, y, on, h), _tint(i))
		Ink.pill(
			n, Rect2(o.x + 8 if not rev else o.x - on + 8, y + 6, on - 16, 6), Color(1, 1, 1, 0.45)
		)
		var hw := _heat_w(w)
		var hy := y + h + 11
		var f: float = show_h[i]
		var ho := maxf(20, hw * f)
		Ink.pill(n, Rect2(o.x - 4 if not rev else o.x - hw - 4, hy - 4, hw + 8, 28), UI.INK)
		Ink.pill(n, Rect2(o.x if not rev else o.x - hw, hy, hw, 20), Color("6b3a2c"))
		if f > 0.02:
			var x := o.x if not rev else o.x - ho
			Ink.pill(
				n,
				Rect2(x, hy, ho, 20),
				(
					(Color("fff3c8") if _slow() else Color("ff8a1f"))
					if stage.sim.blobs[i].heat >= 1
					else Color("ff8a1f").lerp(Color("ffc23d"), f)
				)
			)
			if ho > 30:
				Ink.pill(n, Rect2(x + 7, hy + 4, ho - 14, 4), Color(1, 1, 1, 0.45))
	n.draw_set_transform(Vector2.ZERO)
	for a in _pops:
		var u: float = a[2] / 0.7
		Ink.ring(n, a[0], 16 + 58 * u, 13 * (1 - u) + 3, Color(UI.INK, 0.8 * (1 - u)))
		Ink.ring(n, a[0], 16 + 58 * u, 9 * (1 - u) + 1, Color(a[1], 1 - u))
		if u < 0.35:
			Ink.dot(n, a[0], 26 * (1 - u), Color(1, 1, 1, 0.9 - 2.4 * u))
	# 钉住的摇杆一直在那，手指按上去才变亮
	if ctl.stick_mode == Controls.FIXED and stage.state in ["intro", "fight"] and ctl.by_hand:
		for i in 2:
			if ctl.pinned(i) and ctl.stick(i) == null:
				var at := ctl.home(i) - position
				Ink.dot(n, at, ctl.ring, Color(0.24, 0.09, 0.07, 0.16))
				Ink.ring(n, at, ctl.ring, 5, Color(1, 1, 1, 0.6))
				Ink.dot(n, at, ctl.ring * 0.44, Color(1, 1, 1, 0.55))
	for k in ctl.touches:
		var t: Dictionary = ctl.touches[k]
		var at: Vector2 = t.start - position
		var to: Vector2 = t.pos - position
		var hot := _hot_hand(t.side)
		var c := Color("ff9a1f") if hot else Color.WHITE
		Ink.dot(n, at, ctl.ring, Color(c, 0.4 if hot else 0.26))
		if hot:
			Ink.ring(n, at, ctl.ring + 5 + 5 * sin(time * 9), 16, Color(UI.INK, 0.6))
			Ink.ring(n, at, ctl.ring + 5 + 5 * sin(time * 9), 9, c)
		else:
			Ink.ring(n, at, ctl.ring, 5, Color(c, 0.7))
		Ink.dot(n, at + (to - at).limit_length(ctl.ring), ctl.ring * 0.44, Color(c, 0.85))
	if touch_help > 0 and ctl.touches.is_empty():
		var a := minf(1, touch_help) * (0.75 + 0.25 * sin(time * 5))
		for s in _spots():
			Ink.dot(n, s[0], ctl.ring, Color(1, 1, 1, 0.22 * a))
			Ink.ring(n, s[0], ctl.ring, 6, Color(1, 1, 1, 0.8 * a))
	_tuck_spot(n)
	if demo >= 0:
		_gesture(n, _spots()[mini(demo, 1)][0])
	if coach.visible and holding:
		var at := coach.position + Vector2(-66, 58)
		var up := _press()
		Ink.pill(n, Rect2(at - Vector2(5, 5), Vector2(142, 26)), UI.INK)
		if up > 0:
			Ink.pill(n, Rect2(at, Vector2(maxf(16, 132 * up), 16)), UI.YOLK)


# 蓄着力时，开炮那根手指上方冒出来的“收”。有炮飞来就亮成蓝的
func _tuck_spot(n: Control) -> void:
	var at := ctl.tuck_spot()
	if at == Vector2.INF or stage.state != "fight":
		return
	var b := stage.sim.blobs[stage.me]
	if not stage.sim.can_tuck(b):
		return
	var a := clampf((b.charge - Sim.TUCK) * 8, 0, 1)
	var d := Brain._incoming(stage.sim, b, 0.42)
	var near := d != null and d.m > 3
	_tuck_dot(n, at - position, near, a)


func _tuck_dot(n: Control, at: Vector2, near: bool, a: float) -> void:
	var r := Controls.TUCK_R * ctl.unit * (1.0 + (0.07 * sin(time * 22) if near else 0.0))
	Ink.dot(n, at, r + 7, Color(UI.INK, (0.9 if near else 0.4) * a))
	Ink.dot(n, at, r, Color(Color("8fe3ff") if near else UI.PAPER, (1.0 if near else 0.6) * a))
	word.position = at
	word.modulate.a = a
	word.show()


func _word() -> void:
	var s := Lang.t("hud.tuck")
	var w := Controls.TUCK_R * ctl.unit
	var z := UI.fit(s, roundi(w * 1.05), w * 1.6)
	UI.text(word, Vector2(0, z * 0.36), s, z, UI.INK, 0, 0.0)


# 这根手指管开炮，而且绝活已经满了：这一炮蓄到底就是绝活
func _hot_hand(side: int) -> bool:
	var who := side
	if not duo:
		who = stage.me if side == 1 else -1
	elif ctl.both:
		who = side - 2
	return who >= 0 and who < count and stage.sim.blobs[who].heat >= 1


# 一只手自己比划：走是按住了拖出去，打是按住蓄满再松开，收是按住了推到“收”上
func _gesture(n: Control, at: Vector2) -> void:
	var t := fmod(time, 2.4) / 2.4
	var on := smoothstep(0.0, 0.14, t) * (1 - smoothstep(0.74, 0.82, t))  # 按下去了没有
	var a := smoothstep(0.0, 0.08, t) * (1 - smoothstep(0.9, 1.0, t))
	var go := smoothstep(0.2, 0.5, t)
	var tip := at
	Ink.dot(n, at, ctl.ring, Color(0.24, 0.09, 0.07, 0.3 * a))
	Ink.ring(n, at, ctl.ring, 5, Color(1, 1, 1, (0.35 + 0.5 * on) * a))
	if demo == 0:
		tip += demo_to * ctl.ring * go
		Ink.dot(n, tip, ctl.ring * 0.44, Color(1, 1, 1, 0.85 * on * a))
	elif demo == 3:
		var up := smoothstep(0.16, 0.7, t)
		tip += demo_to * ctl.ring * smoothstep(0.24, 0.46, t)
		Ink.dot(n, tip, ctl.ring * 0.44, Color(1, 1, 1, 0.7 * on * a))
		if t < 0.76:
			Ink.arc(n, at, ctl.ring + 18, 12, -PI / 2, TAU * up - PI / 2, Color(UI.YOLK, a))
		else:
			var k := (t - 0.76) / 0.24
			var go2 := at + demo_to * (ctl.ring + 40 + 90 * k)
			Ink.dot(n, go2, 16 * (1 - k), Color(UI.YOLK, a))
	elif demo == 2:
		var up := ctl.tuck_from(at + position) - position - at
		tip += up * smoothstep(0.48, 0.58, t)
		Ink.arc(
			n,
			at,
			ctl.ring + 18,
			12,
			-PI / 2,
			TAU * smoothstep(0.16, 0.5, t) - PI / 2,
			Color(UI.YOLK, a * float(t < 0.56))
		)
		_tuck_dot(n, at + up, t > 0.56, a)
	else:
		var up := smoothstep(0.16, 0.7, t)
		if t < 0.76:
			Ink.arc(n, at, ctl.ring + 18, 12, -PI / 2, TAU * up - PI / 2, Color(UI.YOLK, a))
		else:  # 松手，炮出去了
			var k := (t - 0.76) / 0.24
			Ink.ring(n, at, ctl.ring + 18 + 50 * k, 12 * (1 - k), Color(UI.YOLK, a))
	var x := -1.0 if at.x < size.x * 0.5 else 1.0
	var lift := (1 - on) * 26
	n.draw_set_transform(tip + Vector2(x * lift, lift), -0.4 * x, Vector2(x, 1))
	for z in [[7, UI.INK], [0, UI.PAPER]]:
		var g: float = z[0]
		var c := Color(z[1], a)
		for r in [
			Rect2(-21, -8, 42, 128),
			Rect2(17, 56, 38, 66),
			Rect2(49, 64, 36, 62),
			Rect2(-21, 78, 106, 84),
		]:
			Ink.pill(n, r.grow(g), c)
	n.draw_set_transform(Vector2.ZERO)


func _nums() -> void:
	if _off():
		return
	if stage.fx.warm > 0:  # 亮相时先把数字描好，免得打着打着才一个一个描
		for z in [36, 32]:
			UI.text(nums, Vector2(0, -999), Lang.glyphs("hud.") + "0123456789", z, Color.WHITE)
	var q := _sides()
	for i in count:  # 窄屏上名字和体重挤一行会叠，体重挪到条下面
		var o: Vector2 = q[i][0]
		var w: float = q[i][1]
		var rev: bool = q[i][2]
		var s := -1.0 if rev else 1.0
		var full: float = w * minf(1, show_l[i] / 212.0)
		nums.draw_set_transform_matrix(q[i][3])
		UI.text(
			nums,
			Vector2(o.x + s * full, o.y + 32) if w > 420 else Vector2(o.x, o.y + 142),
			Lang.t("hud.gram", roundi(show_m[i])),
			32,
			_tint(i),
			(-1 if rev else 1) if w > 420 else (1 if rev else -1)
		)
		if stage.sim.blobs[i].heat >= 1:
			UI.text(
				nums,
				(
					Vector2(o.x + s * (_heat_w(w) + 40), o.y + 113)
					if w > 420
					else Vector2(o.x + s * (_heat_w(w) - 26), o.y + 142)
				),
				Lang.t("hud.special"),
				36,
				Color("fff3c8") if _slow() else Color("ff9a2f"),
				(1 if rev else -1) if w > 420 else (-1 if rev else 1)
			)
	nums.draw_set_transform(Vector2.ZERO)
	if clock > 0:  # 暂停键底下的表：再过几秒，“几秒内赢下”那颗星就没了
		var left := maxi(0, clock - ceili(stage.stats.t))
		var hurry := left > 0 and left <= 10
		var on := hurry and left % 2 == 0
		var box := Rect2(size.x / 2 - 70, 114, 140, 50)
		nums.draw_style_box(UI.box(UI.YOLK, 22, 0) if on else UI.plate(22), box)
		UI.star(nums, box.position + Vector2(33, 25), 17, left > 0)
		UI.text(
			nums,
			Vector2(size.x / 2 + 20, 151),
			Lang.t("hud.sec", left) if left > 0 else "--",
			36,
			UI.INK if on else Color("a58a78") if left == 0 else UI.YOLK if hurry else UI.PAPER,
			0,
			0.0 if on else 0.28,
			78
		)
	if touch_help > 0 and ctl.touches.is_empty():
		for s in _spots():
			nums.draw_set_transform(s[0], PI if s[2] else 0.0)
			UI.text(nums, Vector2(0, 20), s[1], 58, Color.WHITE, 0, 0.2, 142)
		nums.draw_set_transform(Vector2.ZERO)


func _tip() -> void:
	var v := size
	var both := duo and v.y > v.x
	var y := (
		v.y - 190.0
		if both
		else (
			(
				v.y * 0.43  # 别挡着碗
				if stage.mode == "ball"
				else 246.0 if adds[0].size() + adds[1].size() == 0 else 330.0
			)
			if v.y > v.x
			else (v.y - 60 if not up else 226.0) if stage.mode != "serve" else v.y * 0.56
		)
	)
	if y < 260 and _goal().size():  # 那儿写着第几波、还剩几位客人，往下让一让
		y += 66
	tip.pivot_offset = v / 2 if both or hint2.size() else Vector2(v.x / 2, y - 16)
	var sz := UI.fit(hint, 46, v.x - 110)
	var w := UI.wide(hint, sz) + 80
	if hint2.size():  # 两边各写各的：面对面坐的朝着自己，并排坐的分左右
		for i in 2:
			var s: String = hint2[mini(i, hint2.size() - 1)]
			var z := UI.fit(s, 40, (v.x if both else v.x / 2) - 90)
			w = UI.wide(s, z) + 64
			var c := v.x / 2 if both else v.x * (0.25 + 0.5 * i)
			tip.draw_set_transform_matrix(Transform2D(PI, v) if both and i else Transform2D())
			tip.draw_style_box(UI.box(UI.YOLK, 30, 5), Rect2(c - w / 2, y - 54, w, 80))
			tip.draw_string(
				UI.font, Vector2(c - w / 2 + 32, y - 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, UI.INK
			)
		tip.draw_set_transform(Vector2.ZERO)
		return
	for i in 2 if both else 1:  # 面对面坐，两头各写一遍
		if i:
			tip.draw_set_transform_matrix(Transform2D(PI, v))
		tip.draw_style_box(UI.box(UI.YOLK, 30, 5), Rect2(v.x / 2 - w / 2, y - 56, w, 84))
		tip.draw_string(
			UI.font,
			Vector2(v.x / 2 - w / 2 + 40, y),
			hint,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			sz,
			UI.INK
		)
	tip.draw_set_transform(Vector2.ZERO)

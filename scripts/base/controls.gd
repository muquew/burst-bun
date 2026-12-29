class_name Controls
extends Node

# 键鼠、手柄、触屏，全部翻译成 {move, aim, hold, tuck}。tuck 是蓄着力时收炮

# 走位的摇杆：钉在一处、手指按哪就在哪、手指拖远了底座跟着走
enum { FIXED, HERE, FOLLOW }

const KEYS := [[KEY_W, KEY_S, KEY_A, KEY_D], [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]]
# 摇杆的远近都按手指真实的大小算（一格约六分之一毫米，网页里是一个像素），大屏小屏、横着竖着，手感都一样
const RING := 52.0  # 摇杆多大
const FULL := 36.0  # 推出去这么远就是全速
const DEAD := 9.0  # 推不到这么远不算动：手指放着不动也会抖
const LEASH := 56.0  # 手指拖出了圈，底座就跟上来
const AIM := 22.0  # 打的那只手拖出这么远才算自己瞄准。按着蓄力时拇指总会滚一点，近了还是自动瞄
const TUCK_FAR := 92.0  # “收”离开炮那根手指按下的地方多远。比 LEASH 远得多，自己瞄准时碰不着
const TUCK_R := 27.0  # “收”多大
const ASSIST := 0.15  # 自己瞄的方向和对手差不到这么多，就替他瞄准
const SPOT := [0.16, 0.74, 0.25, 0.86]  # 钉住时在哪：横屏的横竖、竖屏的横竖，各占屏幕几分之几

var duo := false
var both := false  # 同屏两个人时，每人两根手指：一根走一根打，和单人一样
var portrait := false
var swap := false  # 左撇子：左右两只手对调
var stick_mode := FOLLOW
var spot: Array = SPOT
# 手指编号 -> {side, start, pos, at, on}。at 是按下的地方，on 是推过死区没有。
# side 单人时 0 走 1 打；双人时 0、1 是两个人，双指时 2、3 是他俩打的那只手
var touches := {}
var touch_used := false
var mouse := Vector2.ZERO
var mouse_down := false
var mouse_tuck := false  # 鼠标右键
var enabled := false
var down := {}  # 正按着的键 -> 第几个按下的
var pad_used := false  # 最近在用手柄，教学里说手柄的话
var by_hand := false  # 说“用手指按”还是“按哪个键”。带触屏的笔记本两样都行，看最近用的是哪样
var auto_aim := false  # 只用键盘或手柄时自动瞄准
var spaced := false  # 上一步还按着空格
var own := false  # 这一炮是自己瞄的，还是替他瞄的。教学要看
var unit := 1.9:  # 一格等于画面里多少，见 main.gd 的 _measure
	set(v):
		unit = clampf(v, 1.0, 4.0)
		ring = maxf(74.0, RING * unit)
var ring := RING * 1.9  # 摇杆画多大

var _nth := 0
var _touch_ms := -9999  # 上一次碰屏幕的时间
var _spare := {}  # 按着但没在管事的手指：编号 → 位置
var _trail := [[], []]  # 打的那只手最近十分之一秒拖到过哪：[[时刻, 离底座多远], …]
# 刚按过的收炮键。点一下比一帧还快，松开了也要算数，读过一回就清。-1 是右键，-2 是拇指
var _quick := {}
var _can_tuck := false  # “收”亮着没有


func _ready() -> void:
	by_hand = (
		bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches"))
		if OS.has_feature("web")
		else DisplayServer.is_touchscreen_available()
	)


# 键盘不清：换局、转屏时手还按着，接着走
func reset() -> void:
	touches.clear()
	_spare.clear()
	mouse_down = false
	mouse_tuck = false
	_quick.clear()


# 窗口真的切走了，才当作全松开
func let_go() -> void:
	reset()
	down.clear()


func side_of(p: Vector2) -> int:
	var v := get_viewport().get_visible_rect().size
	if not duo:
		return int(p.x >= v.x * 0.5) if not swap else int(p.x < v.x * 0.5)
	var s := int(p.y <= v.y * 0.5) if portrait else int(p.x >= v.x * 0.5)
	if both:  # 各自那半边再分左右，左走右打。对面坐的那位左右是反的
		var right := p.x >= v.x * 0.5 if portrait else fposmod(p.x, v.x * 0.5) >= v.x * 0.25
		if right != (portrait and s == 1):
			s += 2
	return s


# 抬手一定要收到：就算抬起时手指正压在按钮上，也不能留下一根“幽灵手指”
func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch:
		pad_used = false
	if e is InputEventScreenTouch:
		by_hand = true
	elif e is InputEventKey or e is InputEventMouseButton and not _echo(e):
		by_hand = false
	if e is InputEventKey:  # 自己记，不问引擎：焦点闪一下引擎就全忘了；按住时的连发也算按着，丢了能自己接回来
		var k: int = e.physical_keycode if e.physical_keycode else e.keycode
		if not e.pressed:
			down.erase(k)
		elif not down.has(k):
			_nth += 1
			down[k] = _nth
			_quick[k] = true
	if e is InputEventScreenTouch:
		if e.pressed:  # 编号会重复用。上回没收到抬手的话，旧的那根还占着位子
			touches.erase(e.index)
			_spare.erase(e.index)
		_ghosts(e.index)
		if not e.pressed:
			var t: Dictionary = touches.get(e.index, {})
			if t and _over(t, e.position):  # 推到“收”上就抬手，还没来得及读
				_quick[-2] = true
			touches.erase(e.index)
			_spare.erase(e.index)
			_pass_on()
			_touch_ms = Time.get_ticks_msec()


# 系统手势、来电会把手指“吃掉”，抬起来也不告诉我们，人就自己一直走。每次有手指动静，问一下网页还有哪几根按着
func _ghosts(but: int) -> void:
	if not OS.has_feature("web") or touches.size() + _spare.size() == 0:
		return
	var l := str(JavaScriptBridge.eval("window.burstFingers?burstFingers():'?'"))
	if l == "?":
		return
	var live := l.split(",")
	for box in [touches, _spare]:
		for k in box.keys():
			if k != but and not str(k) in live:
				box.erase(k)


# 浏览器会给手指的每一次点按、拖动再补发一份鼠标的，不能因此当成换了鼠标
func _echo(e: InputEvent) -> bool:
	return (
		e.device == InputEvent.DEVICE_ID_EMULATION
		or not touches.is_empty()
		or Time.get_ticks_msec() - _touch_ms < 800
	)


func _unhandled_input(e: InputEvent) -> void:
	if get_tree().paused:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_press(e.index, e.position)
	elif e is InputEventScreenDrag:
		_touch_ms = Time.get_ticks_msec()
		touch_used = true
		if _spare.has(e.index):
			if duo:
				_spare[e.index] = e.position
				_pass_on()
			# 手掌边搁在屏幕上也算一根手指，单人时它真挪动了、那只手又空着，才让它管事
			elif _spare[e.index].distance_to(e.position) > AIM * unit:
				if stick(side_of(e.position)) == null:
					_press(e.index, e.position)
			return
		if not touches.has(e.index):  # 倒计时时就按着、或者中途换过屏幕方向：手指一动就接上
			if stick(side_of(e.position)) == null:
				_press(e.index, e.position)
			return
		var t: Dictionary = touches[e.index]
		if _over(t, e.position):
			t.cross = true
		t.pos = e.position
		var v: Vector2 = t.pos - t.start
		# 瞄准那只手的底座一直跟着，免得拖出界
		if stick_mode == FOLLOW or not _walks(t.side):
			t.start = t.pos - v.limit_length(LEASH * unit)
	elif e is InputEventMouse and not _echo(e):
		mouse = e.position
		auto_aim = false
		touch_used = false
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			mouse_down = e.pressed and enabled
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
			mouse_tuck = e.pressed and enabled
			if e.pressed:
				_quick[-1] = true


func _press(id: int, at: Vector2) -> void:
	var s := side_of(at)
	touch_used = true
	_touch_ms = Time.get_ticks_msec()
	if _can_tuck and tuck_spot().distance_to(at) < TUCK_R * unit * 1.2:  # 拿另一根手指去点“收”
		_quick[-2] = true
		_spare[id] = at
		return
	var t: Variant = stick(s)
	if t != null:
		if duo:
			# 同屏两个人时，同一边有两根手指，靠中线的那根多半是对方按过界的，不理它
			if _deep(at) < _deep(t.pos):
				_spare[id] = at
				return
		else:
			s = _share(s, at, t)
			if s < 0:
				_spare[id] = at
				return
	# 同一边以新按下的为准
	for k in touches.keys():
		if touches[k].side == s:
			_spare[k] = touches[k].pos
			touches.erase(k)
	_spare.erase(id)
	touches[id] = {side = s, start = home(s) if pinned(s) else at, pos = at, at = at, on = false}


# 单人时两根手指按在了同一边（竖着拿手机，拇指常常越过中线）：一根走、一根打，不能互相抢。
# 返回新按的这根该管哪样，-1 是不管事。t 是这一边原来那根
func _share(s: int, at: Vector2, t: Dictionary) -> int:
	if stick(1 - s) != null:  # 两只手都有活干了，多出来的是手掌边
		return -1
	var far := _deep(at) - _deep(t.at)
	var near := _deep(t.at) < get_viewport().get_visible_rect().size.x * 0.12
	if side_of(t.at) != s or far > ring and near:  # 原来那根是从对面按过来的，各归各位
		var from: Vector2 = home(1 - s) if pinned(1 - s) else t.pos
		t.merge({side = 1 - s, start = from, on = false}, true)
		return s
	return 1 - s if far < -ring else -1  # 靠外的多半是手掌边


# 换手：原来那根抬起来了，同一边还按着的另一根马上接上，不用等它动。
# 对面自己那边没有手指、这根又紧挨着中线，那就是对方按过界的，不接
func _pass_on() -> void:
	var v := get_viewport().get_visible_rect().size
	for id in _spare.keys() if duo else []:
		var at: Vector2 = _spare[id]
		var s := side_of(at)
		if stick(s) != null:
			continue
		var busy := touches.values().any(func(t): return t.side % 2 != s % 2)
		if busy or _deep(at) > (v.y if portrait else v.x) * 0.15:
			_press(id, at)


# “收”在哪。没按着就是 INF
func tuck_spot() -> Vector2:
	var t: Variant = null if duo else stick(1)
	return tuck_from(t.at) if t != null else Vector2.INF


# 开炮的手指按在 at，“收”就在旁边一截，拇指一推就到。对手多半在哪边就避开哪边，免得瞄准时碰着：
# 横屏在上面（太靠上放不下就放下面），竖屏在靠中间那一侧
func tuck_from(at: Vector2) -> Vector2:
	var v := get_viewport().get_visible_rect().size
	var far := TUCK_FAR * unit
	var side := TUCK_R * unit + 12
	var to := Vector2(0, -far if at.y > far + side + 90 else far)
	if portrait:
		var left := at.x < v.x * 0.5
		to = Vector2(far if left else -far, 0).rotated(-0.4 if left else 0.4)
	return (at + to).clamp(Vector2(side, side), v - Vector2(side, side))


# 离中线多远。单人是左右手之间那条，双人是两个人之间那条
func _deep(p: Vector2) -> float:
	var v := get_viewport().get_visible_rect().size
	return absf(p.y - v.y * 0.5) if portrait and duo else absf(p.x - v.x * 0.5)


# 这一边的手指管不管走路
func _walks(s: int) -> bool:
	return s < 2 if duo else s == 0


# 这一边的摇杆是不是钉在原地
func pinned(s: int) -> bool:
	return stick_mode == FIXED and _walks(s)


# 钉住时的位置。双人时一边一个，面对面坐就各在自己跟前
func home(s: int) -> Vector2:
	var v := get_viewport().get_visible_rect().size
	if duo and portrait:
		var x := (0.25 if s == 0 else 0.75) if both else 0.5
		return Vector2(v.x * x, v.y - 330.0 if s == 0 else 330.0)
	var k := 2 if v.y > v.x else 0
	var p := Vector2(v.x * spot[k], v.y * spot[k + 1])
	if duo and both:
		return Vector2(v.x * (0.125 + s * 0.5), p.y)
	return Vector2(v.x - p.x, p.y) if (s == 1 if duo else swap) else p


func stick(s: int) -> Variant:
	for k in touches:
		if touches[k].side == s:
			return touches[k]
	return null


# 左右（或上下）一起按着时听后按的那个。换方向时两根手指总会重叠一下，互相抵消的话人就会顿住
func _axis(a: int, b: int) -> float:
	return signf(down.get(b, 0) - down.get(a, 0))


func _keys(i: int) -> Vector2:
	var k: Array = KEYS[i]
	return Vector2(_axis(k[2], k[3]), _axis(k[0], k[1]))


func _pad(d: int) -> Dictionary:
	if not Input.get_connected_joypads().has(d):
		return {}
	var l := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
	var r := Vector2(
		Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)
	)
	return {
		move = l if l.length() > 0.2 else Vector2.ZERO,
		aim = r if r.length() > 0.35 else Vector2.ZERO,
		hold =
		(
			Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.4
			or Input.is_joy_button_pressed(d, JOY_BUTTON_A)
			or Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER)
		),
		tuck =
		(
			Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.4
			or Input.is_joy_button_pressed(d, JOY_BUTTON_B)
			or Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER)
		),
	}


func auto(s: Sim, i: int) -> Vector2:
	var b := s.blobs[i]
	var f := s.mark(b)
	var d := f.pos.distance_to(b.pos)
	var speed := Sim.SHOT_V * (1.12 - 0.36 * maxf(b.charge, 0))
	var to: Vector2 = f.pos + f.vel * d / speed * 0.55 - b.pos
	return to.normalized()


func read(i: int, s: Sim, world: Transform2D) -> Dictionary:
	var out := {move = Vector2.ZERO, aim = Vector2.ZERO, hold = false, tuck = false}
	if not enabled:
		_quick.clear()
		_can_tuck = false
		return out
	var b := s.blobs[i]
	_can_tuck = not duo and s.can_tuck(b)
	if duo:
		out.move = _keys(i)
		out.aim = auto(s, i)
		out.hold = (
			down.has(KEY_SPACE) or down.has(KEY_F)
			if i == 0
			else down.has(KEY_ENTER) or down.has(KEY_KP_0) or down.has(KEY_SLASH)
		)
		out.tuck = _hit(KEY_E) if i == 0 else _hit(KEY_PERIOD) or _hit(KEY_KP_PERIOD)
		var pads := Input.get_connected_joypads()
		var d := i if pads.size() > 1 else (0 if i == 1 and pads.size() == 1 else -1)
		if d >= 0:
			_mix(out, _pad(pads[d]))
		var t: Variant = stick(i)
		if t != null:  # 一根手指就够：按住走，松手打
			out.move = _walk(t)
			out.hold = not both
		if both:
			_shot(out, i, stick(i + 2), b)
		return out
	out.move = (_keys(0) + _keys(1)).limit_length(1)
	out.tuck = _hit(KEY_E) or _hit(KEY_SHIFT) or _hit(-1) or _hit(-2)
	if touch_used:
		var l: Variant = stick(0)
		var r: Variant = stick(1)
		if l != null:
			out.move = _walk(l)
		out.aim = auto(s, i)
		# 手指推到“收”上：不算瞄准，底座挪过来，接住以后从这儿重新拖
		if r != null and _on_tuck(r, b):
			out.tuck = true
			r.start = r.pos
			_trail[i].clear()
		_shot(out, i, r, b)
		out.hold = out.hold or down.has(KEY_SPACE)  # 触屏外接键盘的，点过屏幕以后空格照样能用
	else:
		var space := down.has(KEY_SPACE)
		if space or spaced:  # 松开空格的那一下，手碰到鼠标也不算自己瞄
			auto_aim = true
		spaced = space
		out.aim = auto(s, i) if auto_aim else world.affine_inverse() * mouse - b.pos
		own = not auto_aim
		out.hold = mouse_down or space
	var pads := Input.get_connected_joypads()
	if pads.size():
		var p := _pad(pads[0])
		if p.move != Vector2.ZERO or p.aim != Vector2.ZERO or p.hold:
			auto_aim = true
			pad_used = true
		if pad_used:
			own = p.aim != Vector2.ZERO
		_mix(out, p)
	return out


# 开炮那根手指从原来的地方挪到 to，有没有碰着“收”。甩得快的，两下之间能跨过整个圈，所以看的是这一段
func _over(t: Dictionary, to: Vector2) -> bool:
	if duo or t.side != 1 or t.has("tuck") or t.has("skip"):
		return false
	var at := tuck_from(t.at)
	return Geometry2D.get_closest_point_to_segment(at, t.pos, to).distance_to(at) < TUCK_R * unit


# 开炮那根手指推到“收”上没有。推上去了，出来得多退一截才算离开，不然拇指一抖又收一回；
# “收”还没亮出来就已经在那儿的，是在瞄准，等它离开过再说
func _on_tuck(r: Dictionary, b: Sim.Blob) -> bool:
	var wide := 1.6 if r.has("tuck") else 1.0
	var on: bool = r.pos.distance_to(tuck_spot()) < TUCK_R * unit * wide
	var by: bool = r.get("cross", false)
	r.erase("cross")
	if not on:
		r.erase("tuck")
		r.erase("skip")
	if not on and not by:
		return false
	if b.charge < Sim.TUCK and not r.has("tuck"):
		if on:
			r.skip = true
		return false
	if r.has("skip"):
		return false
	if on:
		r.tuck = true
	return true


# 这个键按着没有，或者刚点过一下
func _hit(k: int) -> bool:
	var tap: bool = _quick.get(k, false)
	_quick.erase(k)
	return tap or (mouse_tuck if k == -1 else down.has(k))


# 提示里该说哪一种的话
func way() -> String:
	return "pad" if pad_used else "hand" if by_hand else "key"


# 走的那只手推了多少。推过死区才起步，起步以后缩回来一些也不停，免得在边上一走一停
func _walk(t: Dictionary) -> Vector2:
	var v: Vector2 = (t.pos - t.start) / unit
	var l := v.length()
	t.on = l > (DEAD * 0.6 if t.on else DEAD)
	if not t.on:
		return Vector2.ZERO
	return v / l * clampf(remap(l, 0, FULL, 0.2, 1), 0, 1)


# 打的那只手：按住蓄力。不拖就自动瞄，拖了就听手指的，松手那一下也还算
func _shot(out: Dictionary, i: int, t: Variant, b: Sim.Blob) -> void:
	var trail: Array = _trail[i]
	var now := Time.get_ticks_msec()
	var v := Vector2.ZERO
	if t != null:
		out.hold = true
		v = (t.pos - t.start) / unit
		t.on = v.length() > (AIM * 0.65 if t.on else AIM)
		if not t.on:
			v = Vector2.ZERO
		trail.append([now, v])
		while now - trail[0][0] > 100:
			trail.pop_front()
	elif trail.size() and b.charge >= 0:
		# 抬手时指头会滚一下，方向就偏了，所以用抬手前一刻的。真是一甩就放的，才用最后那下
		v = trail[-1][1]
		for q in trail:
			if now - q[0] >= 50 and q[1].distance_to(v) < 16:
				v = q[1]
		trail.clear()
	else:
		trail.clear()
	own = v != Vector2.ZERO
	if v == Vector2.ZERO:
		return
	var best: Vector2 = out.aim
	out.aim = best if absf(v.angle_to(best)) < ASSIST else v


func _mix(o: Dictionary, p: Dictionary) -> void:
	if p.is_empty():
		return
	if p.move != Vector2.ZERO:
		o.move = p.move
	if p.aim != Vector2.ZERO:
		o.aim = p.aim
	o.hold = o.hold or p.hold
	o.tuck = o.tuck or p.tuck

class_name Controls
extends Node

# 键鼠、手柄、触屏，全部翻译成 {move, aim, hold}。

# 走位的摇杆：钉在一处、手指按哪就在哪、手指拖远了底座跟着走
enum { FIXED, HERE, FOLLOW }

const KEYS := [[KEY_W, KEY_S, KEY_A, KEY_D], [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]]
const STICK := 74.0
const SPOT := [0.16, 0.74, 0.25, 0.86]  # 钉住时在哪：横屏的横竖、竖屏的横竖，各占屏幕几分之几

var duo := false
var both := false  # 同屏两个人时，每人两根手指：一根走一根打，和单人一样
var portrait := false
var swap := false  # 左撇子：左右两只手对调
var stick_mode := FOLLOW
var spot: Array = SPOT
# 手指编号 -> {side, start, pos}。side 单人时 0 走 1 打；双人时 0、1 是两个人，双指时 2、3 是他俩打的那只手
var touches := {}
var touch_used := false
var mouse := Vector2.ZERO
var mouse_down := false
var enabled := false
var down := {}  # 正按着的键 -> 第几个按下的
var pad_used := false  # 最近在用手柄，教学里说手柄的话
var by_hand := false  # 说“用手指按”还是“按哪个键”。带触屏的笔记本两样都行，看最近用的是哪样
var auto_aim := false  # 只用键盘或手柄时自动瞄准

var _nth := 0
var _touch_ms := -9999  # 上一次碰屏幕的时间
var _spare := {}  # 同屏双人时，按着但没在管事的手指：编号 → 位置
var _last_aim := [Vector2.ZERO, Vector2.ZERO]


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
	if e is InputEventScreenTouch and not e.pressed:
		touches.erase(e.index)
		_spare.erase(e.index)
		_pass_on()
		_touch_ms = Time.get_ticks_msec()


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
			_spare[e.index] = e.position
			_pass_on()
			return
		if not touches.has(e.index):  # 倒计时时就按着、或者中途换过屏幕方向：手指一动就接上
			if stick(side_of(e.position)) == null:
				_press(e.index, e.position)
			return
		var t: Dictionary = touches[e.index]
		t.pos = e.position
		var v: Vector2 = t.pos - t.start
		# 瞄准那只手的底座一直跟着，免得拖出界
		if (stick_mode == FOLLOW or not _walks(t.side)) and v.length() > STICK * 1.35:
			t.start = t.pos - v.normalized() * STICK * 1.35
	elif e is InputEventMouse and not _echo(e):
		mouse = e.position
		auto_aim = false
		touch_used = false
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			mouse_down = e.pressed and enabled


func _press(id: int, at: Vector2) -> void:
	var s := side_of(at)
	touch_used = true
	_touch_ms = Time.get_ticks_msec()
	# 同屏两个人时，同一边有两根手指，靠中线的那根多半是对方按过界的，不理它
	var t: Variant = stick(s)
	if duo and t != null and _deep(at) < _deep(t.pos):
		_spare[id] = at
		return
	# 同一边以新按下的为准
	for k in touches.keys():
		if touches[k].side == s:
			if duo:
				_spare[k] = touches[k].pos
			touches.erase(k)
	_spare.erase(id)
	touches[id] = {side = s, start = home(s) if pinned(s) else at, pos = at}


# 换手：原来那根抬起来了，同一边还按着的另一根马上接上，不用等它动。
# 对面自己那边没有手指、这根又紧挨着中线，那就是对方按过界的，不接
func _pass_on() -> void:
	var v := get_viewport().get_visible_rect().size
	for id in _spare.keys():
		var at: Vector2 = _spare[id]
		var s := side_of(at)
		if stick(s) != null:
			continue
		var busy := touches.values().any(func(t): return t.side % 2 != s % 2)
		if busy or _deep(at) > (v.y if portrait else v.x) * 0.15:
			_press(id, at)


# 离两人之间那条中线多远
func _deep(p: Vector2) -> float:
	var v := get_viewport().get_visible_rect().size
	return absf(p.y - v.y * 0.5) if portrait else absf(p.x - v.x * 0.5)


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
	}


func auto(s: Sim, i: int) -> Vector2:
	var b := s.blobs[i]
	var f := s.mark(b)
	var d := f.pos.distance_to(b.pos)
	var speed := Sim.SHOT_V * (1.12 - 0.36 * maxf(b.charge, 0))
	var to: Vector2 = f.pos + f.vel * d / speed * 0.55 - b.pos
	return to.normalized()


func read(i: int, s: Sim, world: Transform2D) -> Dictionary:
	var out := {move = Vector2.ZERO, aim = Vector2.ZERO, hold = false}
	if not enabled:
		return out
	var b := s.blobs[i]
	if duo:
		out.move = _keys(i)
		out.aim = auto(s, i)
		out.hold = (
			down.has(KEY_SPACE) or down.has(KEY_F)
			if i == 0
			else down.has(KEY_ENTER) or down.has(KEY_KP_0) or down.has(KEY_SLASH)
		)
		var pads := Input.get_connected_joypads()
		var d := i if pads.size() > 1 else (0 if i == 1 and pads.size() == 1 else -1)
		if d >= 0:
			_mix(out, _pad(pads[d]))
		var t: Variant = stick(i)
		if t != null:  # 一根手指就够：按住走，松手打
			var v: Vector2 = t.pos - t.start
			out.move = (v / STICK).limit_length(1) if v.length() > 10 else Vector2.ZERO
			out.hold = not both
		if both:
			_shot(out, i, stick(i + 2), b)
		return out
	out.move = (_keys(0) + _keys(1)).limit_length(1)
	if touch_used:
		var l: Variant = stick(0)
		var r: Variant = stick(1)
		if l != null:
			var v: Vector2 = l.pos - l.start
			if v.length() > 8:
				out.move = (v / STICK).limit_length(1)
		out.aim = auto(s, i)
		_shot(out, i, r, b)
		out.hold = out.hold or down.has(KEY_SPACE)  # 触屏外接键盘的，点过屏幕以后空格照样能用
	else:
		var space := down.has(KEY_SPACE)
		if space:
			auto_aim = true
		out.aim = auto(s, i) if auto_aim else world.affine_inverse() * mouse - b.pos
		out.hold = mouse_down or space
	var pads := Input.get_connected_joypads()
	if pads.size():
		var p := _pad(pads[0])
		if p.move != Vector2.ZERO or p.aim != Vector2.ZERO or p.hold:
			auto_aim = true
			pad_used = true
		_mix(out, p)
	return out


# 打的那只手：按住蓄力。不拖就自动瞄，拖了就听手指的，松手那一下也还算
func _shot(out: Dictionary, i: int, t: Variant, b: Sim.Blob) -> void:
	if t != null:
		var v: Vector2 = t.pos - t.start
		out.hold = true
		_last_aim[i] = v if v.length() > 18 else Vector2.ZERO
		if _last_aim[i] != Vector2.ZERO:
			out.aim = v
		return
	if b.charge >= 0 and _last_aim[i] != Vector2.ZERO:
		out.aim = _last_aim[i]
	_last_aim[i] = Vector2.ZERO


func _mix(o: Dictionary, p: Dictionary) -> void:
	if p.is_empty():
		return
	if p.move != Vector2.ZERO:
		o.move = p.move
	if p.aim != Vector2.ZERO:
		o.aim = p.aim
	o.hold = o.hold or p.hold

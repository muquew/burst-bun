class_name Street
extends Control

# 夜市：天、月亮、屋顶、八个摊子、石板路、灯笼、热气。标题、地图、故事和其他菜单都站在它前面。
# 房子、摊子、石板路是画好的图（tools/art），靠挪位置出远近；热气、萤火用 Ink 一次画完。
# 街景一层叠一层，最费画的时间。菜单里压得很暗，就先画到一张小图（pane）上，隔几帧才重画一次；
# 没有显卡的机器（weak）在标题和地图上也这么办，只是图不缩小。

const SKY := [Color("150d2e"), Color("3a1846"), Color("8f3440"), Color("e0803c")]
const ROOF := Vector2(1500, 470)  # 一排房子多大，左右接得上
const PAVE := Vector2(960, 620)
const DK := Color("3a1712")
const SHADE := 0.8  # 菜单背后压多暗
const HALF := 372.0  # 摊子半边有多宽，屏幕外留够这么多才许收起来
const PACE := 0.08  # 标题上街往后退，一秒走过多少个摊子

var kind := ""  # title 标题 / map 地图 / story 故事 / menu 别的菜单（压暗）
var base := "title"  # 菜单背后是哪条街：从标题来的还是标题那条，从地图来的还是地图那条，进出都不跳
var cam := 0.0  # 站在第几个摊子前，可以是小数
var to := 0.0
var gap := 700.0
var gy := 500.0  # 摊子落地的那条线
var k := 1.0  # 摊子多大
var time := 0.0
var wide := true
var low := 0.0  # 屏幕底下有多高不能用（手机的横条）
var far := Control.new()
var stars := Control.new()
var roofs: Array[Control] = [Control.new(), Control.new()]
var next := 0  # 下一个要读的摊子图，一帧读一张，开场才不会顿一下
var ground := Control.new()
var strings := Control.new()  # 摊子后面那串灯笼：绳子一层，灯笼一层
var lamps := Control.new()
var near := Control.new()  # 标题上最靠前的那串
var row := Control.new()
var glow := Control.new()
var live := Control.new()
var veil := ColorRect.new()
var back := Control.new()  # 从天到摊子底下的光
var pane := SubViewport.new()
var film := TextureRect.new()  # 摆 pane 里画好的那张
var weak := false
var pace := 0.0  # 正走多快，慢慢起步
var first := 0  # 眼前这八个位置从几号起，走过一个摊子才变，变了重画一次光
var rest := 0.0  # 再过多久重画一次 pane
var stalls: Array = []  # {node, back, front, keeper}
var folk: Array = []  # 标题上坐成一排的八个 / 故事里的演员
var folk_n := Control.new()
var shots: Array = []  # 标题上他们互相吐着玩
var fire: Array = []  # 结局的烟花
var gap_t := 1.0
var walker: BlobView  # 地图上走路的那个
var walk_to := Vector2.ZERO
var walk_pos := Vector2.ZERO
var strip: Control  # 跟着街一起挪的按钮
var party := false
var away: Array = []  # 这几个摊的掌柜不在摊上（演戏去了）


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	veil.color = Color(0.13, 0.03, 0.07, 0)
	for n in [film, back, live, near, veil, folk_n]:
		n.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(n)
	for n in [far, stars, roofs[0], roofs[1], strings, lamps, ground, row, glow]:
		n.mouse_filter = MOUSE_FILTER_IGNORE
		back.add_child(n)
	pane.disable_3d = true
	pane.size_2d_override_stretch = true
	pane.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(pane)
	film.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	film.texture = pane.get_texture()
	far.draw.connect(_far)
	Bits.use(far)
	stars.draw.connect(_stars)
	for i in 2:
		roofs[i].draw.connect(_roofs.bind(roofs[i], i))
		roofs[i].texture_repeat = TEXTURE_REPEAT_ENABLED
		Bits.use(roofs[i])
	ground.texture_repeat = TEXTURE_REPEAT_ENABLED
	Bits.use(ground)
	ground.draw.connect(_ground)
	live.draw.connect(_live)
	for q in [[strings, lamps, 0], [live, near, 1]]:
		q[1].draw.connect(_hang.bind(q[1], q[2]))
		Bits.use(q[1])
	strings.draw.connect(_string.bind(strings, 0))
	glow.draw.connect(_glow)


func _ready() -> void:
	Ink.use(live)
	Ink.use(glow)
	Ink.use(strings)
	Ink.use(stars)
	for i in 8:
		var stall: Dictionary = Data.street[i]
		var n := Control.new()
		# 摊子得挂在 Node2D 上：Control 只要自己那个点出了屏幕，引擎就整个不画，一大半摊子会突然没了
		var a := Node2D.new()
		var b := Node2D.new()
		var v := BlobView.new().init(
			(
				Data.chars[stall.who]
				if stall.who >= 0
				else Data.twin(Data.chars[0], Color("2a1a3a"), 0.72)
			)
		)
		n.mouse_filter = MOUSE_FILTER_IGNORE
		n.add_child(a)
		n.add_child(v)
		n.add_child(b)
		row.add_child(n)
		v.position = Vector2(0, -196)
		v.rd = 62
		v.aim = Vector2(0, 0.3)
		for q in [a, b]:
			Bits.use(q)
		a.draw.connect(func(): Bits.put(a, "stall%d_back" % i, Vector2.ZERO))
		b.draw.connect(_front.bind(b, i))
		stalls.append({node = n, back = a, front = b, keeper = v})


# 按屏幕大小摆一遍
func lay(sz: Vector2) -> void:
	size = sz
	wide = sz.x >= sz.y
	gap = 760.0 if wide else sz.x
	for n in [
		back, far, stars, roofs[0], roofs[1], strings, lamps, ground, row, glow, live, near, folk_n
	]:
		n.size = sz
	veil.size = sz
	film.size = sz
	# 引擎看一层在不在屏幕里，只看它的 size。这几层会往左挪出去老远，得按画了多宽来报，不然整层就不画了
	ground.size.x += PAVE.x
	glow.size.x += gap * 8
	for i in 2:
		roofs[i].size.x += _roof(i)
	_shoot()
	_spot()


func _spot() -> void:
	match _view():
		"map":
			# 摊子和关卡都摆在底下那张卡的上头，屏幕矮就跟着缩
			if wide:
				gy = minf(size.y - low - 387, 622)
				k = clampf((gy - 40) / 485, 0.8, 1.2)
			else:
				gy = minf(size.y * 0.5, size.y - low - 794)
				k = 1.42 * clampf(gy / 760, 0.7, 1)
		"title":
			k = 1.0 if wide else 1.3
			gy = (
				minf(size.y * 0.6, size.y - low - 356)
				if wide
				else minf(size.y * 0.475, size.y - low - 788)
			)
		_:
			k = 1.0 if wide else 1.4
			gy = size.y * 0.6 if wide else size.y * 0.5
	for i in 8:
		stalls[i].node.position.y = gy
		stalls[i].node.scale = Vector2(k, k)
	for n in [far, stars, roofs[0], roofs[1], ground, glow]:
		n.queue_redraw()
	for q in stalls:
		q.front.queue_redraw()
	if kind == "title" and folk.size():
		seats()
	_step(0)


# 哪些层画到小图上，图多大
func _shoot() -> void:
	var dim := kind == "menu" and veil.color.a >= SHADE  # 全暗下来再换成小图，换早了看得出糊一下
	var on := dim or weak
	film.visible = on
	if on:
		var px := Vector2(get_window().size) if is_inside_tree() else size
		pane.size = Vector2i(
			(size * minf(1, px.x / size.x) * (0.5 if dim else 1.0)).max(Vector2(8, 8))
		)
		pane.size_2d_override = Vector2i(size)
	for q in [[back, on], [live, dim], [near, dim], [veil, dim]]:
		var n: Control = q[0]
		var home: Node = pane if q[1] else self
		if n.get_parent() != home:
			n.get_parent().remove_child(n)
			home.add_child(n)
	if not on:
		move_child(back, 0)
	if not dim:
		move_child(near, -1)
		move_child(veil, -1)
	move_child(folk_n, -1)
	rest = 0


# 这台机器画不动，往后省着画
func tired() -> void:
	if not weak:
		weak = true
		_shoot()


# now 是圈正黑着，不用慢慢暗
func show_as(s: String, now := false) -> void:
	now = now or not visible
	visible = s != ""
	if s == kind:
		return
	var was := _loops()
	kind = s
	if s in ["title", "map"]:
		base = s
	if s == "":
		return
	if now:
		veil.color.a = SHADE if s == "menu" else 0.0
	_shoot()
	if _loops():
		if Bits.late and not was:  # 先下到的就是头三摊
			cam = 1.0
	elif was:  # 一直往一头走，走出去多少圈都有，换回第一圈里的那个位置
		cam = fposmod(cam + 0.5, 8.0) - 0.5
	live.visible = true
	near.visible = _view() == "title"
	folk_n.visible = s in ["title", "story"]
	_spot()
	refresh()
	if s != "story":
		away = []
		cast(range(8) if s == "title" else [])
		party = false


# 哪些摊子亮着灯
func refresh() -> void:
	var r := Save.reached()
	for i in 8:
		var stall: Dictionary = stalls[i]
		var on := i <= r or _view() != "map"
		stall.tone = Color.WHITE if on else Color(0.34, 0.28, 0.46)
		stall.node.modulate = stall.tone
		stall.on = on
		stall.won = i < r
		stall.keeper.tint(Color.WHITE if on else Color(0.2, 0.14, 0.28))
		stall.won = stall.won and _view() == "map"
	for q in stalls:
		q.front.queue_redraw()
	glow.queue_redraw()


# 标题和菜单背后，八个摊子首尾相接，一直走下去
func _loops() -> bool:
	return _view() == "title"


func _view() -> String:
	return base if kind == "menu" else kind


# 第 i 个摊子这会儿排在第几个位置上
func _slot(i: int) -> int:
	return first + posmod(i - first, 8) if _loops() else i


func go(i: float, now := false) -> void:
	to = i
	if now:
		cam = i
		_step(0)


# ---- 演员 ----
func cast(who: Array) -> void:
	for v in folk:
		v.queue_free()
	folk.clear()
	shots.clear()
	for w in who:
		folk.append(actor(w))
	if who.size():
		seats()


func actor(w: int) -> BlobView:
	var v := BlobView.new().init(
		Save.look(w) if w >= 0 else Data.twin(Data.chars[0], Color("2a1a3a"), 0.72)
	)
	v.set_meta("w", w)
	v.set_meta("m", 100.0)
	v.set_meta("hop", 0.0)
	v.set_meta("R", 70.0)
	folk_n.add_child(v)
	return v


# 标题上八个排开，竖屏排两排
func seats() -> void:
	var n := folk.size()
	for i in n:
		var v: BlobView = folk[i]
		var p: Vector2
		if wide:
			var u := minf(size.x / 9.2, 200.0)
			p = Vector2(size.x / 2 + (i - (n - 1) * 0.5) * u, gy + 58 + 26 * (i % 2))
			v.set_meta("R", 66.0)
		else:
			var u := size.x / 4.5
			p = Vector2(
				size.x / 2 + (i % 4 - 1.5) * u + (22 if i < 4 else -22), gy + 50 + 146 * (i / 4)
			)
			v.set_meta("R", 70.0)
		v.position = p
		v.set_meta("p", p)


# 地图上的自己，站在按钮前面，所以挂在 strip 上
func hero(v: Dictionary, hat: String, at: Vector2) -> void:
	if not is_instance_valid(walker) or absf(walk_pos.x - at.x) > gap * 1.6:
		walk_pos = at
	walker = BlobView.new().init(v)
	walker.hat = hat
	walker.rd = 46
	strip.add_child(walker)
	walker.position = walk_pos
	walk_to = at


# 第 s 摊第 n 关的盘子在街上的位置
func node_at(s: int, n: int) -> Vector2:
	var u := 128.0 if wide else minf(148, (size.x - 160) / 4)
	return Vector2(
		size.x / 2 + s * gap + (n - 2) * u, gy + (78.0 if wide else 150.0) + (10 if n % 2 else -10)
	)


# 放一朵烟花
func boom(p: Vector2) -> void:
	var c: Color = [
		Color("ffd84d"), Color("ff6a4a"), Color("8fe3ff"), Color("ff9fd0"), Color("9be37a")
	][randi() % 5]
	var n := 48
	var u := randf_range(0.9, 1.5)
	Snd.play("bang", randf_range(0.85, 1.2), -7)
	for i in n:
		var a := TAU * i / n
		fire.append(
			[
				p,
				(
					Vector2.from_angle(a)
					* u
					* (randf_range(400, 470) if i % 2 else randf_range(200, 300))
				),
				1.6,
				c if i % 2 else c.lightened(0.5)
			]
		)


func _process(dt: float) -> void:
	if not visible:
		return
	_step(minf(dt, 0.05))


func _step(dt: float) -> void:
	time += dt
	if _loops():
		# 省着画的时候就不挪了，隔几帧才画一次，挪起来会一顿一顿。后几摊还没下到，也先别挪过去
		pace = move_toward(pace, 0.0 if weak or Bits.late else PACE, dt * 0.05)
		cam += pace * dt
		to = cam
	else:
		cam = lerpf(cam, to, 1 - exp(-6 * dt))
		if absf(cam - to) < 0.001:
			cam = to
	var x := -cam * gap
	row.position.x = x
	var now := roundi(cam) - 4 if _loops() else 0
	if now != first:
		first = now
		glow.queue_redraw()
	glow.position.x = x + first * gap
	ground.position.x = fposmod(x, PAVE.x) - PAVE.x
	for i in 2:
		var w := _roof(i)
		roofs[i].position.x = fposmod(x * (0.3 if i else 0.16), w) - w
	far.position.x = 0
	if is_instance_valid(strip):
		strip.position.x = x + strip.get_meta("x0", 0.0)
	for i in 8:
		var stall: Dictionary = stalls[i]
		var see := absf(_slot(i) - cam) * gap < size.x * 0.5 + HALF * k
		stall.node.position.x = size.x / 2 + _slot(i) * gap
		stall.node.visible = see and Bits.has("stall%d" % i)
		if _view() == "map" and see:  # 旁边的摊子压暗一点，站着的这个才显眼，压在上头的按钮也看得清
			var dim := 1.0 - 0.45 * minf(1, absf(i - cam))
			stall.node.modulate = Color(stall.tone.r * dim, stall.tone.g * dim, stall.tone.b * dim)
		stall.keeper.visible = _view() != "title" and not i in away
		if see and dt > 0:
			var v: BlobView = stall.keeper
			v.joy = 1.0 if stall.get("won", false) else 0.0
			v.hop = absf(sin(time * 5 + i)) * 9 if v.joy > 0 else 0.0
			v.animate(dt, 64)
	if is_instance_valid(walker) and walker.is_inside_tree() and dt > 0:
		var d := walk_to - walker.position
		var l := d.length()
		var sp := maxf(420.0, l * 3.2)
		if l > 4:
			walker.vel = d / l * sp
			walker.position += d / l * minf(l, sp * dt)
			walker.hop = absf(sin(time * 13)) * 26
			walker.aim = Vector2(signf(d.x), 0.2)
		else:
			walker.vel = Vector2.ZERO
			walker.hop = absf(sin(time * 3)) * 4
			walker.aim = Vector2(0, 0.3)
		walk_pos = walker.position
		walker.animate(dt, 46.0 if wide else 58.0)
	if folk_n.visible and dt > 0:
		_folk(dt)
	for f in fire:
		f[2] -= dt
		f[1] = f[1] * exp(-1.7 * dt) + Vector2(0, 80 * dt)
		f[0] += f[1] * dt
	if fire.size():
		fire = fire.filter(func(f): return f[2] > 0)
	if party:
		gap_t -= dt
		if gap_t <= 0:
			gap_t = randf_range(0.25, 0.7)
			boom(Vector2(randf_range(0.08, 0.92) * size.x, randf_range(0.08, 0.34) * size.y))
	var want := SHADE if kind == "menu" else 0.0
	if veil.color.a != want:  # 进菜单慢慢暗下来，出去慢慢亮
		veil.color.a = move_toward(veil.color.a, want, dt * SHADE / 0.2)
		if veil.color.a == want:
			_shoot()
	veil.visible = veil.color.a > 0
	rest -= dt
	if film.visible and rest > 0 and (kind in ["title", "menu"] or cam == to):
		if live.get_parent() == self:
			live.queue_redraw()
	else:
		rest = 0.16 if weak else 1 / 40.0  # 再慢，街景挪起来就看得出一顿一顿
		if film.visible:
			pane.render_target_update_mode = SubViewport.UPDATE_ONCE
		live.queue_redraw()
		strings.queue_redraw()
		lamps.queue_redraw()
	if near.visible:
		near.queue_redraw()
	if next < 8 and dt > 0 and Bits.has("stall%d" % next):
		Bits.tex("stall%d" % next)
		next += 1


func _folk(dt: float) -> void:
	if kind == "title":  # 时不时有人吐一口面团给另一个
		gap_t -= dt
		if gap_t <= 0 and folk.size() > 1:
			gap_t = randf_range(0.5, 1.3)
			var a := randi() % folk.size()
			var b := (a + 1 + randi() % (folk.size() - 1)) % folk.size()
			var v: BlobView = folk[a]
			if v.get_meta("m") > 70:
				v.spit = 1
				v.kick(Vector2.UP, 2)
				v.set_meta("m", v.get_meta("m") - 14.0)
				shots.append([a, b, 0.0])
				v.aim = Vector2(signf(folk[b].position.x - v.position.x), 0.1)
		for q in shots:
			q[2] += dt * 1.5
			if q[2] >= 1:
				var v: BlobView = folk[q[1]]
				v.set_meta("m", minf(172, v.get_meta("m") + 14))
				v.kick(Vector2.DOWN, 3)
				v.gulp = 1
				v.set_meta("hop", 1.0)
		shots = shots.filter(func(q): return q[2] < 1)
	for v in folk:
		var m: float = v.get_meta("m")
		var h: float = v.get_meta("hop")
		h = maxf(0, h - dt * 2.6)
		v.set_meta("hop", h)
		if kind == "title":
			v.set_meta("m", lerpf(m, 100, 1 - exp(-0.12 * dt)))
		v.fat = clampf((m - 100) / 80, 0, 1)
		v.hop = (
			sin(h * PI) * 40
			if v.joy <= 0
			else maxf(sin(h * PI) * 40, absf(sin(time * 6 + v.position.x)) * 22)
		)
		v.animate(dt, v.get_meta("R") * pow(m / 100, 0.8))


# ---- 会动的 ----
func _live() -> void:
	var n := live
	var w := size.x
	if _view() == "title":
		_string(live, 1)
	for i in 8:  # 摊子上的热气
		var far_off := (_slot(i) - cam) * gap
		if absf(far_off) > w * 0.5 + 300 or not stalls[i].get("on", true):
			continue
		var o := Vector2(size.x / 2 + far_off, gy)
		var x := [-150, 150, 0, 150, -150, 150, 140, 0][i] as float
		if i in [3, 4]:
			continue
		for j in 5:
			var t := fposmod(time * 0.28 + j * 0.2 + i * 0.13, 1.0)
			var r := (18 + 46 * t) * k
			Ink.put(
				n,
				Rect2(
					o + Vector2(x + sin(time + j * 2) * 14, -205 - t * 150) * k - Vector2(r, r),
					Vector2(r, r) * 2
				),
				Ink.SOFT,
				Color(1, 0.95, 0.88, 0.5 * sin(t * PI))
			)
	for q in shots:  # 空中的面团
		var a: BlobView = folk[q[0]]
		var b: BlobView = folk[q[1]]
		var t: float = q[2]
		var p := a.position.lerp(b.position, t) - Vector2(0, sin(t * PI) * 190 + 20)
		Ink.put(n, Rect2(p - Vector2(24, 24), Vector2(48, 48)), Ink.DOUGH, a.ch.skin)
	for i in 14:
		var t := time * (0.12 + 0.02 * (i % 5)) + i * 7.7
		var p := Vector2(
			fposmod(sin(t) * 300 + i * 173.0 - cam * gap * 1.1, w),
			gy * (0.45 + 0.5 * fposmod(i * 0.37, 1.0)) + sin(t * 2.3) * 40
		)
		var a := 0.35 + 0.35 * sin(time * 2 + i)
		Ink.put(n, Rect2(p - Vector2(12, 12), Vector2(24, 24)), Ink.SOFT, Color(1, 0.85, 0.4, a))
		Ink.dot(n, p, 2.6, Color(1, 0.95, 0.7, a))
	for f in fire:
		var a := clampf(f[2], 0, 1)
		Ink.line(n, f[0], f[0] - f[1] * 0.13, 6 * a + 1, Color(f[3], a))
		Ink.dot(n, f[0], 7 * a, Color(f[3].lightened(0.4), a))


# 一串灯笼：0 远的，1 近的，近的走得快。给出每一盏挂在哪、哪种颜色
func _each(g: int) -> Array:
	var par := 0.55 if g == 0 else 1.18
	var step := 250.0 if g == 0 else 380.0
	var y0 := (0.12 if g == 0 else -0.03) * size.y
	var drop := (54.0 if g == 0 else 30.0) * (1.0 if wide else 1.15)
	var off := fposmod(-cam * gap * par, step)
	var base := int(floorf(cam * gap * par / step))
	var out := []
	for i in range(-1, int(size.x / step) + 2):
		out.append([Vector2(off + i * step, y0), step, drop, i, posmod(i + base, 2)])
	return out


func _string(n: Control, g: int) -> void:
	for q in _each(g):
		var a: Vector2 = q[0]
		for j in 6:
			var u := j / 6.0
			var v := (j + 1) / 6.0
			Ink.line(
				n,
				a + Vector2(q[1] * u, q[2] * 4 * u * (1 - u)),
				a + Vector2(q[1] * v, q[2] * 4 * v * (1 - v)),
				4.0 if g else 2.6,
				Color("2a1020")
			)
		var r := (46.0 if g else 30.0) * (1.0 if wide else 1.15)
		Ink.put(
			n,
			Rect2(a + Vector2(q[1] * 0.5 - r * 3.2, q[2] - r * 1.8), Vector2(r, r) * 6.4),
			Ink.SOFT,
			Color(Color("ff8a5a") if q[4] else Color("ffd07a"), 0.32)
		)


func _hang(n: Control, g: int) -> void:
	for q in _each(g):
		n.draw_set_transform(
			q[0] + Vector2(q[1] * 0.5, q[2]), sin(time * 1.1 + q[3] * 1.7 + g) * 0.09
		)
		var s := (46.0 if g else 30.0) * (1.0 if wide else 1.15) / 44.0
		Bits.put(n, "lamp%d" % (1 - q[4]), Vector2(0, 66 * s), s)
	n.draw_set_transform(Vector2.ZERO)


# 摊子底下的光
func _glow() -> void:
	for i in 8:
		if stalls[i].get("on", true):
			var o := Vector2(size.x / 2 + (_slot(i) - first) * gap, gy)
			Ink.put(
				glow,
				Rect2(o + Vector2(-460, -40) * k, Vector2(920, 260) * k),
				Ink.SOFT,
				Color(1, 0.66, 0.28, 0.5)
			)
			Ink.put(
				glow,
				Rect2(o + Vector2(-420, -470) * k, Vector2(840, 620) * k),
				Ink.SOFT,
				Color(1, 0.6, 0.3, 0.34)
			)


# ---- 不动的，只画一次 ----
func _far() -> void:
	var w := size.x
	var h := gy + 10
	var ys := [0.0, h * 0.42, h * 0.8, h]
	for i in 3:
		far.draw_polygon(
			PackedVector2Array(
				[Vector2(0, ys[i]), Vector2(w, ys[i]), Vector2(w, ys[i + 1]), Vector2(0, ys[i + 1])]
			),
			PackedColorArray([SKY[i], SKY[i], SKY[i + 1], SKY[i + 1]])
		)
	var m := Vector2(w * 0.83, h * 0.27) if wide else Vector2(w * 0.78, h * 0.16)
	far.draw_texture_rect(Bits.tex("moon"), Rect2(m - Vector2(146, 146), Vector2(292, 292)), false)


func _stars() -> void:
	var w := size.x
	var h := gy + 10
	var n := stars
	var g := RandomNumberGenerator.new()
	g.seed = 4
	for i in 60:
		var p := Vector2(g.randf() * w, g.randf() * h * 0.6)
		var c := Color(1, 0.95, 0.8, g.randf_range(0.3, 0.9))
		if i % 6:
			Ink.dot(n, p, g.randf_range(1.2, 3), c)
		else:  # 几颗大的，画成十字星
			var r := g.randf_range(6, 11)
			for k in 4:
				var d := Vector2.from_angle(k * PI / 4 + 0.1) * r * (1.0 if k % 2 == 0 else 0.42)
				Ink.line(n, p - d, p + d, 2.4, c)


# 一排房子多宽，走过这么远就从头接上
func _roof(near: int) -> float:
	return ROOF.x * (1.0 if near else 1.12) * (1.0 if wide else 1.3)


# 远处两排房子，一排远一排近，走起来有前有后
func _roofs(n: Control, near: int) -> void:
	var u := _roof(near) / ROOF.x
	var w := size.x + ROOF.x * u
	n.draw_texture_rect_region(
		Bits.tex("roof_near" if near else "roof_far"),
		Rect2(0, gy + 14 - ROOF.y * u, w, ROOF.y * u),
		Rect2(0, 0, w / u * 0.9, ROOF.y * 0.9),
		Color.WHITE,
		false,
		false
	)


# 石板路，一块 PAVE.x 宽，循环着挪
func _ground() -> void:
	var n := ground
	var w := size.x + PAVE.x
	var h := size.y - gy
	n.draw_texture_rect_region(
		Bits.tex("pave"),
		Rect2(0, gy, w, minf(h, PAVE.y)),
		Rect2(0, 0, w * 0.9, minf(h, PAVE.y) * 0.9),
		Color.WHITE,
		false,
		false
	)
	var dk := Color("2c1018")
	if h > PAVE.y:
		n.draw_rect(Rect2(0, gy + PAVE.y - 1, w, h - PAVE.y + 1), dk)
	var y := gy + minf(h, PAVE.y)
	n.draw_polygon(
		PackedVector2Array(
			[Vector2(0, gy + h * 0.2), Vector2(w, gy + h * 0.2), Vector2(w, y), Vector2(0, y)]
		),
		PackedColorArray([Color(dk, 0), Color(dk, 0), Color(dk, 0.85), Color(dk, 0.85)])
	)
	n.draw_rect(Rect2(0, gy, w, 7), DK)


# 图是画好的，招牌上的字跟着语言走，所以现写
func _front(n: Node2D, i: int) -> void:
	var stall: Dictionary = Data.street[i]
	var top := _view() == "title"  # 标题页不画招牌，免得跟大字打架
	var b: Array = BitsMap.AT["stall%d_front" % i]
	var r: Rect2 = b[1]
	var cut: float = maxf(0, b[2].y - 434) if top else 0.0
	n.draw_texture_rect_region(
		Bits.tex(b[0]),
		Rect2(Vector2(0, cut) - b[2], r.size / b[3] - Vector2(0, cut)),
		Rect2(r.position + Vector2(0, cut * b[3]), r.size - Vector2(0, cut * b[3])),
		Color.WHITE,
		false,
		false
	)
	UI.text(
		n,
		Vector2(0, -58),
		(
			Data.chars[stall.who].name
			if stall.who >= 0
			else Lang.t("word.shadow") if Save.got(i, Data.BOSS) else "?"
		),
		40,
		UI.PAPER,
		0,
		0.2,
		220
	)
	if top:
		return
	UI.text(n, Vector2(0, -436), stall.name, 56, UI.YOLK, 0, 0.16, 250)
	if stalls[i].get("won", false):
		n.draw_set_transform(Vector2(196, -424), 0.18)
		n.draw_style_box(UI.box(Color("4f9d4a"), 14, 0), Rect2(-66, -32, 132, 60))
		UI.text(
			n,
			Vector2(0, 11),
			Lang.t("stall.joined" if stall.who >= 0 else "stall.friends"),
			34,
			UI.PAPER,
			0,
			0.1,
			110
		)
		n.draw_set_transform(Vector2.ZERO)

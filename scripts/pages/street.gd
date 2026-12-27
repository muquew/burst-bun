class_name Street
extends Control

# 夜市：天、月亮、屋顶、八个摊子、石板路、灯笼、热气。标题、地图、故事和其他菜单都站在它前面。
# 不动的东西只画一次，靠挪位置出远近；会动的（灯笼、热气、萤火）用 Ink 一次画完。

const SKY := [Color("150d2e"), Color("3a1846"), Color("8f3440"), Color("e0803c")]
const FC := Vector2(720, 530)  # 一个摊子正面多大，落地点在 (360, 515)，图上放大 FZ 倍
const FO := Vector2(360, 515)
const FZ := 1.3
const DK := Color("3a1712")

var kind := ""  # title 标题 / map 地图 / story 故事 / menu 别的菜单（压暗）
var cam := 0.0  # 站在第几个摊子前，可以是小数
var to := 0.0
var gap := 700.0
var gy := 500.0  # 摊子落地的那条线
var k := 1.0  # 摊子多大
var time := 0.0
var wide := true
var far := Control.new()
var stars := Control.new()
var sheet := SubViewport.new()  # 八个摊子的正面画成一张图，之后只贴图
var shown := -1  # 图上现在画的是哪几摊已入伙
var roofs := Control.new()
var ground := Control.new()
var lamps := Control.new()  # 摊子后面那串灯笼
var row := Control.new()
var glow := Control.new()
var live := Control.new()
var veil := ColorRect.new()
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
	for n in [far, stars, roofs, lamps, ground, row, glow, live, veil, folk_n]:
		n.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(n)
	far.draw.connect(_far)
	stars.draw.connect(_stars)
	roofs.draw.connect(_roofs)
	ground.draw.connect(_ground)
	live.draw.connect(_live)
	lamps.draw.connect(_string.bind(lamps, 0))
	glow.draw.connect(_glow)


func _ready() -> void:
	Ink.use(live)
	Ink.use(glow)
	Ink.use(lamps)
	Ink.use(stars)
	sheet.size = Vector2i(FC * FZ) * Vector2i(4, 2)
	sheet.transparent_bg = true
	sheet.set("disable_3d", true)
	sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sheet)
	for i in 8:
		var stall: Dictionary = Data.street[i]
		var n := Control.new()
		var a := Control.new()
		var b := Control.new()
		var v := BlobView.new().init(
			(
				Data.chars[stall.who]
				if stall.who >= 0
				else Data.twin(Data.chars[0], Color("2a1a3a"), 0.72)
			)
		)
		for q in [n, a, b]:
			q.mouse_filter = MOUSE_FILTER_IGNORE
		n.add_child(a)
		n.add_child(v)
		n.add_child(b)
		row.add_child(n)
		v.position = Vector2(0, -196)
		v.rd = 62
		v.aim = Vector2(0, 0.3)
		# 标题页不画招牌，免得跟大字打架
		a.draw.connect(_back.bind(a, i))
		b.material = Ink.lay
		b.draw.connect(
			func():
				var top := Vector2(0, 81 if kind == "title" else 0)
				b.draw_texture_rect_region(
					sheet.get_texture(),
					Rect2(top - FO, FC - top),
					Rect2(
						Vector2(i % 4, i / 4) * Vector2(Vector2i(FC * FZ)) + top * FZ,
						(FC - top) * FZ
					)
				)
		)
		var f := Control.new()
		f.mouse_filter = MOUSE_FILTER_IGNORE
		f.position = Vector2(i % 4, i / 4) * Vector2(Vector2i(FC * FZ)) + FO * FZ
		f.scale = Vector2(FZ, FZ)
		f.draw.connect(_front.bind(f, i))
		sheet.add_child(f)
		stalls.append({node = n, back = a, front = b, keeper = v})


# 按屏幕大小摆一遍
func lay(sz: Vector2) -> void:
	size = sz
	wide = sz.x >= sz.y
	gap = 760.0 if wide else sz.x
	for n in [far, stars, roofs, lamps, ground, row, glow, live, folk_n, veil]:
		n.size = sz
	_spot()


func _spot() -> void:
	match kind:
		"map":
			k = 0.96 if wide else 1.42
			gy = 505.0 if wide else size.y * 0.5
		"title":
			k = 1.0 if wide else 1.3
			gy = size.y * 0.6 if wide else size.y * 0.475
		"story":
			k = 1.0 if wide else 1.4
			gy = size.y * 0.6 if wide else size.y * 0.5
		_:
			k = 1.05 if wide else 1.45
			gy = size.y * 0.72
	for i in 8:
		stalls[i].node.position = Vector2(size.x / 2 + i * gap, gy)
		stalls[i].node.scale = Vector2(k, k)
	for n in [far, stars, roofs, ground, glow]:
		n.queue_redraw()
	for q in stalls:
		q.front.queue_redraw()
	if kind == "title" and folk.size():
		seats()
	_step(0)


func show_as(s: String) -> void:
	visible = s != ""
	if s == kind:
		return
	kind = s
	if s == "":
		return
	veil.color = Color(0.13, 0.03, 0.07, 0.8 if s == "menu" else 0.0)
	live.visible = true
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
		var on := i <= r or kind != "map"
		stall.node.modulate = Color.WHITE if on else Color(0.34, 0.28, 0.46)
		stall.on = on
		stall.won = i < r
		stall.keeper.tint(Color.WHITE if on else Color(0.2, 0.14, 0.28))
		stall.won = stall.won and kind == "map"
	var key := 0
	for i in 8:
		if stalls[i].won:
			key |= 1 << i
	if key != shown:
		shown = key
		sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
		for f in sheet.get_children():
			f.queue_redraw()
	glow.queue_redraw()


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
	var u := 158.0 if wide else 200.0
	return Vector2(
		size.x / 2 + s * gap + (n - 1.5) * u,
		gy + (78.0 if wide else 150.0) + (10 if n % 2 else -10)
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
	if kind == "title" or kind == "menu":
		to = 3.5 + 3.2 * sin(time * 0.05)
		cam = to
	else:
		cam = lerpf(cam, to, 1 - exp(-6 * dt))
		if absf(cam - to) < 0.001:
			cam = to
	var x := -cam * gap
	row.position.x = x
	glow.position.x = x
	ground.position.x = fposmod(x, 240.0) - 240.0
	roofs.position.x = -cam * gap * 0.28
	far.position.x = 0
	if is_instance_valid(strip):
		strip.position.x = x + strip.get_meta("x0", 0.0)
	for i in 8:
		var stall: Dictionary = stalls[i]
		var see := absf(i - cam) * gap < size.x * 0.5 + 330 * k
		stall.node.visible = see
		stall.keeper.visible = kind != "title" and not i in away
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
	live.queue_redraw()
	lamps.queue_redraw()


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
	if kind == "title":
		_string(live, 1)
	for i in 8:  # 摊子上的热气
		if absf(i - cam) * gap > w * 0.5 + 300 or not stalls[i].get("on", true):
			continue
		var o := Vector2(size.x / 2 + (i - cam) * gap, gy)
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


# 一串灯笼：0 远的，1 近的，近的走得快
func _string(n: Control, g: int) -> void:
	var par := 0.55 if g == 0 else 1.18
	var step := 250.0 if g == 0 else 380.0
	var y0 := (0.12 if g == 0 else -0.03) * size.y
	var s := 0.66 if g == 0 else 1.0
	var u := 1.0 if wide else 1.15
	var off := fposmod(-cam * gap * par, step)
	var base := int(floorf(cam * gap * par / step))
	for i in range(-1, int(size.x / step) + 2):
		var x := off + i * step
		var drop := (54.0 if g == 0 else 30.0) * u
		var sway := sin(time * 1.1 + i * 1.7 + g) * 0.09
		for j in 6:
			var a := Vector2(x + step * j / 6.0, y0 + drop * 4 * (j / 6.0) * (1 - j / 6.0))
			var b := Vector2(
				x + step * (j + 1) / 6.0, y0 + drop * 4 * ((j + 1) / 6.0) * (1 - (j + 1) / 6.0)
			)
			Ink.line(n, a, b, 4 * s, Color("2a1020"))
		_lantern(
			n,
			Vector2(x + step * 0.5, y0 + drop),
			46 * s * u,
			sway,
			Color("ff5a34") if posmod(i + base, 2) else Color("ffb02e")
		)


func _lantern(n: Control, p: Vector2, r: float, a: float, c: Color) -> void:
	Ink.put(
		n,
		Rect2(p + Vector2(-r * 3.2, -r * 2.2), Vector2(r, r) * 6.4),
		Ink.SOFT,
		Color(c.lightened(0.2), 0.30)
	)
	n.draw_set_transform(p, a)
	var dk := Color("3a1220")
	Ink.put(n, Rect2(-2, 0, 4, r * 0.5), Ink.BOX, dk)
	Ink.put(n, Rect2(-r, r * 0.42, r * 2, r * 1.66), Ink.DOT, dk)
	Ink.put(n, Rect2(-r * 0.9, r * 0.5, r * 1.8, r * 1.5), Ink.DOT, c)
	Ink.put(n, Rect2(-r * 0.52, r * 0.5, r * 1.04, r * 1.5), Ink.DOT, c.lightened(0.22))
	Ink.put(n, Rect2(-r * 0.2, r * 0.52, r * 0.4, r * 1.46), Ink.DOT, c.lightened(0.5))
	for y in [0.42, 1.88]:
		Ink.put(n, Rect2(-r * 0.42, r * y, r * 0.84, r * 0.22), Ink.BOX, Color("ffcf5a"))
	for j in 3:
		Ink.put(n, Rect2((j - 1) * r * 0.2 - 1.5, r * 2.1, 3, r * 0.7), Ink.BOX, Color("ffcf5a"))
	n.draw_set_transform(Vector2.ZERO)


# 摊子底下的光
func _glow() -> void:
	for i in 8:
		if stalls[i].get("on", true):
			var o := Vector2(size.x / 2 + i * gap, gy)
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


func _stars() -> void:
	var w := size.x
	var h := gy + 10
	var n := stars
	var g := RandomNumberGenerator.new()
	g.seed = 4
	for i in 60:
		Ink.dot(
			n,
			Vector2(g.randf() * w, g.randf() * h * 0.6),
			g.randf_range(1.2, 3),
			Color(1, 0.95, 0.8, g.randf_range(0.3, 0.9))
		)
	var m := Vector2(w * 0.83, h * 0.27) if wide else Vector2(w * 0.78, h * 0.16)
	var r := 74.0
	for i in 5:
		Ink.dot(n, m, r + 90 - i * 18, Color(1, 0.85, 0.55, 0.045))
	for q in [
		[0, 0, r, "ffe9b0"],
		[-20, -14, 15, "f5d692"],
		[24, 20, 22, "f5d692"],
		[14, -34, 9, "f5d692"],
	]:
		Ink.dot(n, m + Vector2(q[0], q[1]), q[2], Color(q[3]))


class Heap:  # 把一大堆平涂的方块和多边形攒成一次画
	var p := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func rect(r: Rect2, q: Color) -> void:
		_put(
			PackedVector2Array(
				[r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			),
			PackedInt32Array([0, 1, 2, 0, 2, 3]),
			q
		)

	func poly(a: PackedVector2Array, q: Color) -> void:
		_put(a, Geometry2D.triangulate_polygon(a), q)

	func _put(a: PackedVector2Array, t: PackedInt32Array, q: Color) -> void:
		var o := p.size()
		p.append_array(a)
		for k in a.size():
			c.append(q)
		for k in t:
			i.append(o + k)

	func draw(n: CanvasItem) -> void:
		RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), i, p, c)


# 远处一排翘檐，窗子亮着
func _roofs() -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 11
	var span := size.x + 8 * gap * 0.28 + 400
	var n := Heap.new()
	for lay_i in 2:
		var x := -300.0
		var c: Color = [Color("4a1c40"), Color("2c1230")][lay_i]
		while x < span:
			var w := g.randf_range(190, 340)
			var h := g.randf_range(120, 260) * (1.0 if lay_i else 1.5) * (1.0 if wide else 1.35)
			var y := gy - h
			n.rect(Rect2(x + 18, y, w - 36, h + 20), c)
			for t in 1 + g.randi() % 2:  # 屋顶，两头翘起来
				var ry := y - t * 58
				var rw := w * (1 - t * 0.28)
				var cx := x + w / 2
				var a := PackedVector2Array()
				for i in 13:
					var u := i / 12.0 * 2 - 1
					a.append(Vector2(cx + u * rw * 0.62, ry - pow(absf(u), 3) * 26 + 12))
				a.append(Vector2(cx + rw * 0.3, ry - 46))
				a.append(Vector2(cx - rw * 0.3, ry - 46))
				n.poly(a, c.darkened(0.18))
				n.rect(Rect2(cx - rw * 0.3, ry - 52, rw * 0.6, 9), c.lightened(0.08))
				if t > 0:
					n.rect(Rect2(cx - rw * 0.32, ry + 6, rw * 0.64, 54), c)
			for i in int((w - 70) / 46):
				for j in int(h / 60):
					if g.randf() < 0.55:
						n.rect(
							Rect2(x + 42 + i * 46, y + 34 + j * 58, 22, 30),
							Color(1, 0.72, 0.34, 0.75 if lay_i else 0.4)
						)
			x += w * g.randf_range(0.86, 1.1)
	n.draw(roofs)


# 石板路，一块 240 宽，循环着挪
func _ground() -> void:
	var n := ground
	var w := size.x + 480
	n.draw_polygon(
		PackedVector2Array(
			[Vector2(0, gy), Vector2(w, gy), Vector2(w, size.y), Vector2(0, size.y)]
		),
		PackedColorArray([Color("8a4630"), Color("8a4630"), Color("2c1018"), Color("2c1018")])
	)
	n.draw_rect(Rect2(0, gy, w, 8), Color("4a2020"))
	var y := gy + 8
	var r := 0
	var g := RandomNumberGenerator.new()
	g.seed = 2
	while y < size.y:
		var rh := 34.0 + r * 13
		n.draw_rect(Rect2(0, y + rh, w, 4), Color(0.12, 0.03, 0.05, 0.4))
		var x := -120.0 * (r % 2)
		while x < w:
			n.draw_rect(Rect2(x, y, 4, rh), Color(0.12, 0.03, 0.05, 0.35))
			x += 120
		for i in 2:
			for j in range(0, int(w / 240) + 1):
				n.draw_rect(
					Rect2(j * 240.0 + 120.0 * i - 120.0 * (r % 2) + 4, y, 116, rh),
					Color(1, 0.8, 0.6, [0.05, 0.0, 0.03, 0.07, 0.02][(r * 2 + i) % 5])
				)
		y += rh + 4
		r += 1


func _c(n: Control, p: Vector2, r: float, c: Color) -> void:
	n.draw_circle(p, r + 4, DK, true, -1, true)
	n.draw_circle(p, r, c, true, -1, true)


func _r(n: Control, r: Rect2, c: Color, rad := 8) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rad)
	s.set_border_width_all(5)
	s.border_color = DK
	s.corner_detail = 8
	n.draw_style_box(s, r)


func _e(n: Control, p: Vector2, r: Vector2, c: Color) -> void:
	n.draw_set_transform(p, 0, Vector2(1, r.y / r.x))
	n.draw_circle(Vector2.ZERO, r.x + 4, DK, true, -1, true)
	n.draw_circle(Vector2.ZERO, r.x, c, true, -1, true)
	n.draw_set_transform(Vector2.ZERO)


func _back(n: Control, i: int) -> void:
	for s in [-1, 1]:
		_r(n, Rect2(s * 268 - 12, -380, 24, 380), Color("7a4326"), 5)
	n.draw_rect(Rect2(-256, -360, 512, 330), Color("5a2618"))
	for j in 9:
		n.draw_rect(Rect2(-256 + j * 57, -360, 4, 330), Color("4a1c12"))
	n.draw_rect(Rect2(-256, -300, 512, 10), Color("8a4a2a"))
	var g := RandomNumberGenerator.new()
	g.seed = i
	for j in 7:
		if absf(j - 3) > 0.5:
			var c: Color = [Color("e8d9c0"), Data.street[i].cloth, Color("ffcf7a")][g.randi() % 3]
			var x := (j - 3) * 74.0
			n.draw_rect(Rect2(x - 17, -340, 34, 40), DK)
			n.draw_rect(Rect2(x - 13, -336, 26, 34), c)
			n.draw_rect(Rect2(x - 13, -326, 26, 8), c.darkened(0.25))


func _front(n: Control, i: int) -> void:
	var stall: Dictionary = Data.street[i]
	var c: Color = stall.cloth
	var won: bool = stalls[i].get("won", false)
	_r(n, Rect2(-280, -128, 560, 128), Color("a8622f"), 8)
	for j in 3:
		n.draw_rect(Rect2(-274, -96 + j * 32, 548, 3), Color(0, 0, 0, 0.16))
	var pts := PackedVector2Array(
		[
			Vector2(-190, -112),
			Vector2(190, -112),
			Vector2(176, -22),
			Vector2(0, -8),
			Vector2(-176, -22),
		]
	)
	n.draw_colored_polygon(pts, c)
	pts.append(pts[0])
	n.draw_polyline(pts, DK, 5, true)
	n.draw_polyline(
		PackedVector2Array([Vector2(-172, -36), Vector2(0, -22), Vector2(172, -36)]),
		UI.YOLK,
		5,
		true
	)
	UI.text(
		n,
		Vector2(0, -48),
		Data.chars[stall.who].name if stall.who >= 0 else "?",
		40,
		UI.PAPER,
		0,
		0.2,
		320
	)
	_r(n, Rect2(-298, -146, 596, 26), Color("d08a4a"), 8)
	_props(n, i)
	for j in 10:  # 条纹雨棚
		var x0 := -270 + j * 54.0
		var a := Vector2(x0 * 1.0, -430)
		var col := c if j % 2 == 0 else UI.PAPER
		var q := PackedVector2Array(
			[a, a + Vector2(54, 0), Vector2((x0 + 54) * 1.16, -338), Vector2(x0 * 1.16, -338)]
		)
		n.draw_colored_polygon(q, col)
		var mid := Vector2((x0 + 27) * 1.16, -338)
		n.draw_circle(mid, 31, DK, true, -1, true)
		n.draw_circle(mid + Vector2(0, -2), 27, col, true, -1, true)
		n.draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(x0 * 1.16 + 3, -350),
					Vector2((x0 + 54) * 1.16 - 3, -350),
					Vector2((x0 + 54) * 1.16 - 3, -338),
					Vector2(x0 * 1.16 + 3, -338)
				]
			),
			col
		)
	n.draw_polyline(
		PackedVector2Array(
			[Vector2(-313, -338), Vector2(-270, -430), Vector2(270, -430), Vector2(313, -338)]
		),
		DK,
		6,
		true
	)
	_r(n, Rect2(-160, -500, 320, 88), Color("7a1f1a"), 14)
	n.draw_rect(Rect2(-146, -488, 292, 64), Color("e8a83a"), false, 4)
	UI.text(n, Vector2(0, -438), stall.name, 58, UI.YOLK, 0, 0.16, 276)
	if won:
		n.draw_set_transform(Vector2(188, -440), 0.18)
		_r(n, Rect2(-62, -30, 124, 56), Color("4f9d4a"), 12)
		UI.text(
			n,
			Vector2(0, 12),
			Lang.t("stall.joined" if stall.who >= 0 else "stall.friends"),
			34,
			UI.PAPER,
			0,
			0.1,
			110
		)
		n.draw_set_transform(Vector2.ZERO)


func _props(n: Control, i: int) -> void:
	var y := -146.0
	match i:
		0:
			for s in [-1, 1]:
				for j in 3 if s < 0 else 2:
					var o := Vector2(s * 178, y - 20 - j * 34)
					_r(n, Rect2(o.x - 66, o.y - 14, 132, 34), Color("e0b46a"), 9)
					n.draw_rect(Rect2(o.x - 60, o.y + 4, 120, 5), Color("b5813c"))
					if j == (2 if s < 0 else 1):
						_e(n, o + Vector2(0, -16), Vector2(62, 14), Color("f2d49a"))
		1:
			_r(n, Rect2(84, y - 18, 176, 18), Color("d9a55c"), 5)
			for j in 3:
				_c(n, Vector2(120 + j * 46, y - 36), 20, UI.PAPER)
			_r(n, Rect2(-236, y - 74, 92, 56), Color("cfd8e0"), 6)
			_r(n, Rect2(-150, y - 68, 54, 18), Color("5a2618"), 6)
			_r(n, Rect2(-252, y - 18, 170, 18), Color("d9a55c"), 5)
		2:
			for s in [-1, 1]:
				var o := Vector2(s * 178, y - 10)
				_e(n, o, Vector2(84, 18), Color("b8602a"))
				for j in 3:
					_e(n, o + Vector2((j - 1) * 46, -14), Vector2(21, 9), Color("fffaf0"))
					_c(
						n,
						o + Vector2((j - 1) * 46, -28),
						12,
						[Color("d98a3d"), Color("e8486a"), Color("6f9f45")][j]
					)
		3:
			for s in [-1, 1]:
				for j in 3:
					var o := Vector2(s * 178 + (j - 1) * 50, y - 32 - (26 if j == 1 else 0))
					_r(
						n,
						Rect2(o.x - 27, o.y - 27, 54, 58),
						Color(
							[Color("8a5ac8"), Color("ff7aa8"), Color("6ac8a0")][(j + s + 1) % 3],
							0.9
						),
						14
					)
					n.draw_rect(Rect2(o.x - 16, o.y - 18, 10, 22), Color(1, 1, 1, 0.6))
					_c(n, o + Vector2(0, -32), 7, Color("e23b2e"))
		4:
			for s in [-1, 1]:
				var o := Vector2(s * 176, y - 34)
				_c(n, o + Vector2(0, -10), 46, Color("e8f6ff"))
				for j in 6:
					_c(
						n,
						o + Vector2((j % 3 - 1) * 26, -22 - (j / 3) * 22),
						9,
						[
							Color("ff5a7a"),
							Color("ffc62e"),
							Color("6fc04a"),
							Color("b5202a"),
							Color("fff"),
							Color("8a5ac8"),
						][j]
					)
					n.draw_colored_polygon(MobArt.arc_poly(o, 62, 0.0), DK)
					n.draw_colored_polygon(
						MobArt.arc_poly(o + Vector2(0, 2), 55, 0.0), Color("3a8fd0")
					)
		5:
			_r(n, Rect2(-280, y - 20, 560, 20), Color("8a9098"), 6)
			for j in 6:
				var o := Vector2(-236 + j * 94, y - 26)
				if absf(o.x) > 60:
					_e(
						n,
						o,
						Vector2(37, 11),
						[Color("e8486a"), Color("ffc62e"), Color("6fc04a")][j % 3]
					)
					_r(n, Rect2(o.x - 23, o.y - 30, 46, 24), Color("fffaf0"), 8)
					_r(
						n,
						Rect2(o.x - 25, o.y - 40, 50, 17),
						Color("ff7a4a") if j % 2 else Color("e9c45a"),
						7
					)
		6:
			for j in 5:
				n.draw_colored_polygon(
					PackedVector2Array(
						[
							Vector2(98 + j * 34, y),
							Vector2(130 + j * 34, y),
							Vector2(114 + j * 34, y - 46 - 14 * (j % 2))
						]
					),
					Color("ff7a1c") if j % 2 else Color("ffc62e")
				)
			n.draw_colored_polygon(MobArt.arc_poly(Vector2(176, y - 58), 84, 0.0), DK)
			n.draw_colored_polygon(MobArt.arc_poly(Vector2(176, y - 56), 74, 0.0), Color("4a4450"))
			_r(n, Rect2(246, y - 70, 44, 14), Color("7a4326"), 6)
			for j in 5:
				_c(
					n,
					Vector2(134 + j * 21, y - 64 - (j % 2) * 9),
					10,
					[Color("6fc04a"), Color("e8486a"), Color("ffc62e")][j % 3]
				)
			_r(n, Rect2(-250, y - 84, 44, 84), Color("8a2f1c"), 10)
			_r(n, Rect2(-190, y - 66, 44, 66), Color("3a2018"), 10)
			_r(n, Rect2(-130, y - 76, 38, 76), Color("d8a02a"), 10)
		7:
			for s in [-1, 1]:
				for q in [[-46, 0], [0, 0], [46, 0], [-23, -40], [23, -40], [0, -78]]:
					var o := Vector2(s * 178 + q[0], y - 28 + q[1])
					_c(n, o, 24, Color("ffc2b8"))
					n.draw_colored_polygon(
						PackedVector2Array(
							[o + Vector2(-9, -20), o + Vector2(0, -34), o + Vector2(9, -20)]
						),
						Color("ff6f7d")
					)
					n.draw_circle(
						o + Vector2(0, -8), 13, Color(1, 0.44, 0.49, 0.45), true, -1, true
					)

class_name Wall
extends RefCounted

# 成就墙和战绩。条目都在 feats.gd，这里只管摆。

const SUB := Color("ffd9a0")
const WOOD := Color("6b3a2c")

var m: Node
var pg: Pages
var group := 0
var nums := false  # 正看着战绩那一页


func _init(main: Node) -> void:
	m = main
	pg = main.pages


func show() -> void:
	m.page("wall")
	var view: Vector2 = m.view
	var p: bool = m.port()
	m.put(UI.icon("back", 92, func(): m.title(true)), Vector2(80, 80))
	for k in 2:
		var b := UI.btn(
			Lang.t(["wall.feats", "wall.stats"][k]),
			50,
			UI.YOLK if nums == (k == 1) else UI.PAPER,
			func():
				nums = k == 1
				show()
		)
		b.custom_minimum_size = Vector2(196, 100)
		m.put(b, Vector2(view.x / 2 + (k * 2 - 1) * 106 + (24 if p else 0), 80))
	m.chip(Vector2(view.x - 26, 80), str(Save.d.coin), "coin")
	if nums:
		_nums()
	else:
		_feats()


# ---------------- 成就 ----------------
func _feats() -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	var have: int = Save.d.feats.size()
	var due := Save.due()
	var c := Vector2(view.x / 2, 218 if not p else 226)
	_track(c, minf(view.x - 120, 1240), have)
	var gz := 38  # 八个组名一样大
	for g in 8:
		gz = mini(gz, UI.fit(Lang.t("group.%d" % g), 38, 82 if not p else 94))
	for g in 8:
		var of := Feats.list.filter(func(f): return f.g == g)
		var got := of.filter(func(f): return Save.d.feats.has(f.id)).size()
		var hot := due.any(func(f): return f.g == g)
		var b := UI.btn(
			"",
			38,
			UI.YOLK if g == group else UI.PAPER,
			func():
				group = g
				show()
		)
		b.custom_minimum_size = Vector2(188, 86) if not p else Vector2(200, 78)
		b.draw.connect(
			func():
				var y := b.size.y * 0.5 + 8
				UI.text(b, Vector2(20, y), Lang.t("group.%d" % g), gz, UI.INK, -1, 0)
				UI.text(
					b,
					Vector2(b.size.x - 22, y - 1),
					"%d/8" % got,
					28,
					Color("8a5a3a") if g != group else UI.INK,
					1,
					0
				)
				if hot:
					b.draw_circle(Vector2(b.size.x - 10, 8), 15, UI.INK, true, -1, true)
					b.draw_circle(Vector2(b.size.x - 10, 8), 11, UI.RED, true, -1, true)
		)
		m.put(
			b,
			(
				Vector2(view.x / 2 + (g - 3.5) * minf(195, (view.x - 30) / 8), 364)
				if not p
				else Vector2(view.x / 2 + (g % 4 - 1.5) * 212, 366 + (g / 4) * 92)
			)
		)
		if g == group:
			m.root.set_meta("main", b)
	var list := Feats.list.filter(func(f): return f.g == group)
	var x0 := 24.0 if not p else 20.0
	var w := (view.x - 36) * 0.5 if not p else view.x - 40.0
	var top := 420.0 if not p else 514.0
	var h := (view.y - top - 12) / 4 if not p else minf((view.y - top - 16) / 8, 150)
	for i in list.size():
		_card(
			list[i],
			(
				Rect2(x0 + (i % 2) * w, top + (i / 2) * h, w - 12, h - 12)
				if not p
				else Rect2(x0, top + i * h, w, h - 12)
			),
			i
		)


func _card(f: Dictionary, r: Rect2, i: int) -> void:
	var on: bool = Save.d.feats.has(f.id)
	var owe: bool = on and not Save.d.paid.has(f.id)
	var hide: bool = f.g == Feats.SECRET and not on
	var v := mini(Save.num(f.key), f.need)
	var b := Button.new()
	b.custom_minimum_size = r.size
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(
			k, UI.box(UI.YOLK if owe else UI.PAPER if on else WOOD, 28, 6, Vector2.ZERO)
		)
	b.disabled = not owe
	var cy := r.size.y * 0.5 - 3
	var radius := minf(46, r.size.y * 0.36)
	var fg := UI.INK if on else Color("e8c9a8")
	b.draw.connect(
		func():
			var x := 128.0
			var low := r.size.y < 116
			var room := b.size.x - x - (170.0 if not on and f.need > 1 else 130.0)
			UI.text(
				b,
				Vector2(x, cy - (2 if low else 8)),
				f.name if not hide else Lang.t("word.unknown"),
				40 if low else 44,
				fg,
				-1,
				0,
				room
			)
			UI.text(
				b,
				Vector2(x, cy + (33 if low else 34)),
				f.tip if not hide else f.hint,
				28 if low else 30,
				Color("7a4a38") if on else Color("c49a80"),
				-1,
				0,
				room
			)
			var e := b.size.x - 24
			if owe:
				var wide := UI.font.get_string_size(str(f.pay), HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
				UI.coin(b, Vector2(e - 34 - wide, cy + 2), 20)
				UI.text(b, Vector2(e, cy + 15), str(f.pay), 42, UI.INK, 1, 0)
			elif on:
				UI.star(b, Vector2(e - 24, cy + 2), 21, true)
			elif f.need > 1:
				UI.text(b, Vector2(e, cy - 10), "%d/%d" % [v, f.need], 30, Color("e8c9a8"), 1, 0)
				b.draw_rect(Rect2(e - 130, cy + 6, 130, 18), UI.INK)
				b.draw_rect(Rect2(e - 127, cy + 9, 124.0 * v / f.need, 12), UI.YOLK)
			else:
				var wide := UI.font.get_string_size(str(f.pay), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
				UI.coin(b, Vector2(e - 26 - wide, cy + 2), 14)
				UI.text(b, Vector2(e, cy + 12), str(f.pay), 30, Color("c49a80"), 1, 0)
	)
	UI.press(b)
	b.pressed.connect(_take)
	m.root.add_child(b)
	b.size = r.size
	b.position = r.position
	UI.badge(b, f.art, Vector2(66, cy), radius, on, hide)
	if owe:
		m.pop_in(b, 0.03 * i)
		m.root.set_meta("main", b)


# 点一下，这一组能领的全领了
func _take() -> void:
	var sum := 0
	for f in Save.due():
		if f.g == group:
			Save.claim(f)
			sum += f.pay
	Save.put()
	Snd.play("coin")
	Snd.play("gift")
	show()
	m.gifts()
	var l := UI.label("+%d" % sum, 60, UI.YOLK)
	m.put(l, Vector2(m.view.x - 110, 150))
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "position:y", l.position.y - 26, 0.9).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.7)


# 攒够几个，多一种爆法。点亮的可以换着用，点一下先炸给你看
func _track(c: Vector2, w: float, have: int) -> void:
	var n := Feats.BOOMS.size()
	var u := w / (n - 1)
	var at := 0.0
	var can := Feats.booms(have)
	var x0 := c.x - w * 0.5
	for i in n - 1:
		at += clampf(float(have - Feats.BOOMS[i]) / (Feats.BOOMS[i + 1] - Feats.BOOMS[i]), 0, 1)
	pg._draw(
		Vector2(c.x, c.y),
		Vector2(w, 20),
		func(q: Control):
			q.draw_rect(Rect2(-6, -2, w + 12, 24), UI.INK)
			q.draw_rect(Rect2(0, 4, w, 12), Color("8f5a3c"))
			q.draw_rect(Rect2(0, 4, u * at, 12), UI.YOLK)
	)
	for i in n:
		var on := i < can
		var use: bool = Save.d.boom == i
		var need: int = Feats.BOOMS[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 96)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(
				k, UI.box((UI.YOLK if use else UI.PAPER) if on else WOOD, 40, 4, Vector2.ZERO)
			)
		b.draw.connect(func(): _boom_icon(b, i, Vector2(48, 46), on))
		UI.press(b)
		m.put(b, Vector2(x0 + u * i, c.y))
		m.put(
			UI.label(
				Lang.t("boom.%d" % i) if on else Lang.t("wall.need", need),
				30,
				UI.YOLK if use else UI.PAPER if on else Color("d8a88a")
			),
			Vector2(x0 + u * i, c.y + 68),
			m.root,
			u - 8
		)
		b.pressed.connect(
			func():
				if not on:
					m.toast("", Lang.t("wall.boom", [need, Lang.t("boom.%d" % i)]))
					return
				Save.d.boom = i
				Save.put()
				show()
				_try(i)
		)
	m.put(
		UI.label("%d/64" % have, 40, UI.YOLK),
		Vector2(214, 80) if not m.port() else Vector2(190, 80)
	)


func _boom_icon(n: Control, k: int, c: Vector2, on: bool) -> void:
	if not on:
		UI.text(n, c + Vector2(0, 17), "?", 46, Color("a57a64"), 0, 0)
		return
	for j in 8:
		var v := Vector2.from_angle(TAU * j / 8 + 0.2)
		var q := c + v * (24 if j % 2 else 17)
		match k:
			0:
				n.draw_circle(q, 7 if j % 2 else 9, Color("a3242f"), true, -1, true)
			1:
				n.draw_circle(q, 8, UI.INK, true, -1, true)
				n.draw_circle(q, 6, Fx.PINK[j % 4], true, -1, true)
			2:
				if j % 2:
					UI.coin(n, q, 8)
			3:
				n.draw_circle(q, 9, UI.INK, true, -1, true)
				n.draw_circle(q, 7, Color("fffbe8") if j % 3 else Color("ffe08a"), true, -1, true)
			4:
				n.draw_circle(q, 10 if j % 2 else 6, Color("1d1a22"), true, -1, true)
			5:
				n.draw_line(c + v * 9, c + v * 28, Fx.LAMP[j % 6].darkened(0.12), 5)
			6:
				n.draw_circle(q, 9, UI.INK, true, -1, true)
				n.draw_circle(q, 7, Fx.LAMP[j % 6], true, -1, true)
	if k == 2:
		UI.coin(n, c, 13)
	elif k == 4:
		n.draw_rect(Rect2(c - Vector2(9, 9), Vector2(18, 18)), UI.RED)


# 拿一个团子炸给你看
func _try(k: int) -> void:
	var h := Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.root.add_child(h)
	h.size = m.view
	var pen := Node2D.new()
	var fx := Fx.new()
	var view: Vector2 = m.view
	fx.size = view
	fx.font = UI.font
	fx.canvas = pen
	Ink.use(pen)
	h.add_child(pen)
	h.add_child(fx)
	pen.draw.connect(
		func():
			fx.draw_splats(pen, 1.0)
			fx.draw_bits(pen)
	)
	var b := Sim.Blob.new()
	b.ch = Save.look(Save.d.who)
	b.pos = view * Vector2(0.5, 0.56)
	b.m = 150
	var v: BlobView = m._portrait(h, 0, b.pos, 90, b.ch)
	v.fat = 1.0
	v.ouch = 1
	Snd.play("over")
	var t := h.create_tween()
	t.tween_property(v, "scale", Vector2.ONE * 1.25, 0.4)
	t.tween_callback(
		func():
			v.queue_free()
			fx.pop(b, k)
			Snd.play("burst")
			if k == Fx.COIN:
				Snd.play("coin")
	)
	var burst := func(_x: float):
		fx.tick(h.get_process_delta_time())
		pen.queue_redraw()
	t.tween_method(burst, 0.0, 1.0, 2.6)
	t.tween_property(h, "modulate:a", 0.0, 0.3)
	t.tween_callback(h.queue_free)


# ---------------- 战绩 ----------------
func _nums() -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	var most := 0
	var mine: int = Save.d.who
	for w in Save.d.by:
		if Save.d.by[w][0] > most:
			most = Save.d.by[w][0]
			mine = w
	var c := Vector2(view.x * 0.19, 336) if not p else Vector2(212, 372)
	pg._draw(
		c + Vector2(0, 12), Vector2(380, 380), func(n: Control): m._basket(n, 160, true, false)
	)
	pg._face(mine, c, 108, Save.d.hat)
	m.put(
		UI.label(Data.chars[mine].name, 58, UI.YOLK),
		c + Vector2(0, 206) if not p else Vector2(640, 280)
	)
	var my: Array = Save.d.by.get(mine, [0, 0, 0])
	m.put(
		UI.label(Lang.t("wall.used", [my[0], my[1]]) if most else Lang.t("wall.none"), 38, SUB),
		c + Vector2(0, 290) if not p else Vector2(640, 378)
	)
	# 八个角色各打了多少
	var bar := Vector2(60, 790) if not p else Vector2(40, 610)
	var bw := view.x * 0.33 if not p else view.x - 80
	pg._draw(
		Vector2.ZERO,
		Vector2.ZERO,
		func(n: Control):
			for i in 8:
				var a: Array = Save.d.by.get(i, [0, 0, 0])
				var x := bar.x + bw * (i + 0.5) / 8
				var h: float = 74.0 * a[0] / maxi(1, most)
				n.draw_rect(Rect2(x - 19, bar.y - 77, 38, 80), Color(0.16, 0.05, 0.04, 0.5))
				n.draw_rect(
					Rect2(x - 16, bar.y - h, 32, h),
					UI.YOLK if i == mine and most else Color("e8b48a")
				)
	)
	for i in 8:
		var q := Vector2(bar.x + bw * (i + 0.5) / 8, bar.y + 36)
		var ok := Save.has_char(i)
		var v := pg._face(i, q, 24)
		if not ok:
			v.tint(Color(0.13, 0.06, 0.08))
	var t := Save.num("time")
	var hit := 100 * Save.num("landed") / maxi(1, Save.num("aimed"))
	var counts := [
		["rounds", "round"],
		["won", "round"],
		["wins", "time"],
		["pops", "piece"],
		["aim", ""],
		["catch", "shot"],
		["saves", "time"],
		["ult", "time"],
		["served", "plate"],
		["goals", "piece"],
		["earned", "coin"],
		["time", ""],
	]
	var left := counts.map(
		func(a):
			return [Lang.t("stat." + a[0]), Lang.t("unit." + a[1], Save.num(a[0])) if a[1] else ""]
	)
	left[4][1] = "%d%%" % hit if Save.num("aimed") else "—"
	left[11][1] = Lang.t("unit.min", t / 60) if t < 7200 else Lang.t("unit.hour", t / 3600.0)
	var bests := [
		["quick", Save.num("quick"), "sec"],
		["combo", Save.num("combo"), "piece"],
		["heavy", Save.num("heavy"), "gram"],
		["run", Save.d.best, "table"],
		["coop", Save.d.coop, "wave"],
		["catchs", Save.num("catchs"), "shot"],
	]
	var right := bests.map(
		func(a): return [Lang.t("stat." + a[0]), Lang.t("unit." + a[2], a[1]) if a[1] else "—"]
	)
	var x0 := view.x * 0.4 if not p else 30.0
	var w0 := view.x - x0 - 40 if not p else view.x - 60.0
	var y0 := 170.0 if not p else 720.0
	var u := w0 / 3
	var ch := 100.0 if not p else 122.0
	pg._draw(
		Vector2.ZERO,
		Vector2.ZERO,
		func(n: Control):
			n.draw_style_box(UI.box(UI.PAPER, 34, 8), Rect2(x0, y0, w0, ch * 4 + 24))
			n.draw_style_box(
				UI.box(Color("8f2417"), 34, 8), Rect2(x0, y0 + ch * 4 + 44, w0, ch * 2 + 34)
			)
			for i in left.size():
				var q := Vector2(x0 + u * (i % 3 + 0.5), y0 + 12 + ch * (i / 3))
				UI.text(n, q + Vector2(0, ch * 0.38), left[i][0], 30, Color("8a5a3a"), 0, 0, u - 16)
				UI.text(n, q + Vector2(0, ch * 0.82), left[i][1], 44, UI.INK, 0, 0, u - 16)
			for i in right.size():
				var q := Vector2(x0 + u * (i % 3 + 0.5), y0 + ch * 4 + 58 + ch * (i / 3))
				UI.text(n, q + Vector2(0, ch * 0.36), right[i][0], 30, SUB, 0, 0, u - 16)
				UI.text(n, q + Vector2(0, ch * 0.82), right[i][1], 46, UI.YOLK, 0, 0, u - 16)
	)

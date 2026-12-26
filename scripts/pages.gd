class_name Pages
extends RefCounted
# 流水席、行头、设置、对阵亮相。都往 main 的 root 上摆控件。

var m: Node
var day := ""                    # 正在吃哪一席："" 是流水席，不然是日期
var look := ""                   # 行头页正看着哪件
var sure := 0                    # 清空记录要点两次
const SUB := Color("ffd9a0")

func _init(main: Node) -> void: m = main

func _head(s: String, back: Callable) -> void:
	m.put(UI.icon("back", 92, back), Vector2(80, 80)); var w := UI.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 76).x; m.put(UI.label(s, int(76 * minf(1, (m.V.x - 300) / w)), UI.YOLK), Vector2(m.V.x / 2, 86))

func _draw(c: Vector2, sz: Vector2, f: Callable) -> Control:
	var n := Control.new(); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; n.size = sz; m.root.add_child(n); n.position = c - sz * .5; n.draw.connect(func(): f.call(n)); return n

func _face(who: int, at: Vector2, r: float, hat := "", r2 := 0.0) -> BlobView:
	var h := _draw(at, Vector2.ZERO, func(_n): pass); var v: BlobView = m._portrait(h, who, Vector2.ZERO, r); v.hat = hat; v.fat = r2; return v

func _bag(at: Vector2, adds: Dictionary, r := 24.0) -> void:
	_draw(at, Vector2(10, 10), func(n: Control):
		var i := 0; var w := adds.size()
		for id in adds:
			var p := Vector2(5 + (i - (w - 1) * .5) * r * 2.4, 5); Art.add(n, id, p, r)
			if adds[id] > 1: UI.text(n, p + Vector2(r * .8, r * 1.1), str(adds[id]), int(r * 1.2), UI.YOLK)
			i += 1)

# ---------------- 流水席 ----------------
func run() -> Dictionary: return Save.d.run if day == "" else Save.d.daily.get("run", {})

func _today() -> Dictionary: # 换了一天就换新席
	var t := Save.today()
	if Save.d.daily.get("day", "") != t: Save.d.daily = { day = t, best = 0, run = {} }
	return Save.d.daily

func feast() -> void:
	m.page("feast"); _head("流水席", func(): m.title(true)); var V: Vector2 = m.V; var p: bool = m.port(); _today()
	m.put(UI.label("赢一桌，挑一样配料。输一桌，被他吃掉一样", 38, SUB), Vector2(V.x / 2, 168))
	for k in 2:
		var c := Vector2(V.x / 2, V.y * (.34 if k == 0 else .74) + 20) if p else Vector2(V.x / 2 + (k * 2 - 1) * minf(V.x * .235, 420), V.y * .57); var sz := Vector2(minf(V.x - 70, 800), V.y * .37) if p else Vector2(minf(V.x * .45, 780), V.y * .7)
		var today := k == 1; var r: Dictionary = Save.d.daily.run if today else Save.d.run; var on: bool = not r.is_empty(); var t := Save.today()
		_draw(c, sz, func(n: Control): n.draw_style_box(UI.box(Color("8f2417") if not today else Color("2f6b57"), 40, 8), Rect2(Vector2.ZERO, sz)))
		var y := c.y - sz.y * .5; var best: int = Save.d.daily.best if today else Save.d.best
		m.put(UI.label("今日席" if today else "随便吃", 58, UI.YOLK), Vector2(c.x, y + 58))
		m.put(UI.label("%d 月 %d 日，今天人人同一席" % [int(t.substr(5, 2)), int(t.substr(8, 2))] if today else "想用谁就用谁", 32, UI.PAPER), Vector2(c.x, y + 112))
		var who: int = r.who if on else Feast.daily(t).who if today else Save.d.who
		var my := y + (258.0 if p else 246.0); _face(who, Vector2(c.x, my), 78, Save.d.hat)
		if not on and not today:
			for s in [-1, 1]: m.put(UI.icon("left" if s < 0 else "right", 88, func(): m.swap_who(s); feast()), Vector2(c.x + s * 190, my))
		if on: m.put(UI.label("第 %d 桌" % (r.n + 1), 44, UI.YOLK), Vector2(c.x, my + 112)); _bag(Vector2(c.x, my + 170), Feast.bag(r.adds))
		else: m.put(UI.label(Data.CHARS[who].name, 44), Vector2(c.x, my + 112))
		if best > 0: m.put(UI.label("最多 %d 桌" % best, 34, SUB), Vector2(c.x + sz.x * .5 - 120, y + 58) if not p else Vector2(c.x + sz.x * .5 - 120, y + 60))
		var go: Button = UI.btn("接着吃" if on else "开  席", 56, UI.YOLK, func(): _sit(today)); go.custom_minimum_size = Vector2(300, 118); m.put(go, Vector2(c.x + (0 if not on else 80), y + sz.y - 88))
		if on: var again := UI.btn("重开", 40, UI.PAPER, func(): _set_run({}, today); feast()); m.put(again, Vector2(c.x - 170, y + sz.y - 88))
		if k == 0: m.root.set_meta("main", go)

func _set_run(r: Dictionary, today: bool) -> void:
	if today: Save.d.daily.run = r
	else: Save.d.run = r
	Save.put()

func _sit(today: bool) -> void:
	var t := Save.today(); day = t if today else ""; _today()
	if run().is_empty(): _set_run(Feast.daily(t) if today else Feast.open(Save.d.who, randi()), today)
	if today and Save.d.n.get("last_day", "") != t: Save.d.n["last_day"] = t; Save.add("days"); Save.put()
	if run().pick: pick()
	else: fight()

func pick() -> void:
	if Feast.offers(run()).is_empty(): run().pick = false; Save.put(); fight(); return # 配料全拿满了，没得挑，直接开打
	m.page("pick"); var V: Vector2 = m.V; var p: bool = m.port(); var r := run(); var T := Feast.table(r); var mine := Feast.bag(r.adds)
	_head("开席前先挑一样" if r.n == 0 else "吃下 %d 桌，再挑一样" % r.n, feast); var first := true
	for i in 3:
		var of := Feast.offers(r); if i >= of.size(): break
		var a: Dictionary = of[i]; var sz := Vector2(780, 236) if p else Vector2(400, 420); var c := Vector2(V.x / 2, 290 + i * 258) if p else Vector2(V.x / 2 + (i - 1) * 440, 372)
		var b := Button.new(); b.custom_minimum_size = sz; for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, UI.box(UI.PAPER if k != "hover" else Color.WHITE, 36, 9))
		var have := int(mine.get(a.id, 0)); b.draw.connect(func():
			if p: Art.add(b, a.id, Vector2(124, 112), 78); UI.text(b, Vector2(236, 106), a.name, 58, UI.INK, -1, 0); UI.text(b, Vector2(236, 166), a.tip, 38, Color("7a4a38"), -1, 0)
			else: Art.add(b, a.id, Vector2(200, 142), 96); UI.text(b, Vector2(200, 308), a.name, 58, UI.INK, 0, 0); UI.text(b, Vector2(200, 362), a.tip, 34, Color("7a4a38"), 0, 0)
			if a.max > 1: for k in a.max: var q := Vector2(sz.x - 42 - k * 34, 40); b.draw_circle(q, 13, UI.INK, true, -1, true); b.draw_circle(q, 9, UI.YOLK if a.max - 1 - k <= have else Color("cdbb9f"), true, -1, true))
		UI.press(b); b.pressed.connect(func(): Snd.play("gift"); Feast.take(r, a.id); Save.put(); fight()); m.put(b, c); m.pop_in(b, .08 * i)
		if first: m.root.set_meta("main", b); first = false
	var y := V.y - 330.0 if p else V.y - 150.0; var x := V.x / 2 if p else V.x * .7; var ar: Dictionary = Data.ARENAS[T.arena]
	_face(T.who, Vector2(x - 250, y), 74, T.hat); m.put(UI.label("下一桌：%s%s" % [Data.CHARS[T.who].name, "（掌勺）" if T.boss else ""], 44, UI.YOLK), Vector2(x + 90, y - 42)); m.put(UI.label(ar.name, 34), Vector2(x + 90, y + 12)); _bag(Vector2(x + 90, y + 66), T.adds)
	if not mine.is_empty(): m.put(UI.label("我的配料", 34, SUB), Vector2(V.x / 2 if p else V.x * .26, (V.y - 150.0 if p else y - 42))); _bag(Vector2(V.x / 2 if p else V.x * .26, V.y - 88.0 if p else y + 24), mine, 26 if mine.size() < 11 else 20)

func fight() -> void:
	var r := run(); var T := Feast.table(r); m.mode = "run"
	m._match([r.who, T.who], T.arena, { ai = T.skill, adds = [Feast.bag(r.adds), T.adds], hats = [Save.d.hat, T.hat], boss = T.boss, need = 1 })

func done(w: int) -> void: # 一桌打完
	var r := run(); var L: Dictionary = m.last_result
	if w == 0:
		Feast.won(r); L.best = _best(r.n); Save.top("run", r.n)
	else:
		L.eaten = Feast.lost(r); L.n = r.n; L.by = m.chars[1]
		if L.eaten == "": _set_run({}, day != "")
	Save.put()

func _best(n: int) -> bool:
	if day != "": var was: int = Save.d.daily.best; Save.d.daily.best = maxi(was, n); return n > was
	var was: int = Save.d.best; Save.d.best = maxi(was, n); return n > was

# ---------------- 对阵亮相 ----------------
func vs(host: Control) -> void:
	var V: Vector2 = m.full; var p: bool = m.port(); var off := -Vector2(m.inset.x, m.inset.y); var o: Dictionary = m.opt
	for i in 2:
		var ch: Dictionary = Data.CHARS[m.chars[i]]; var g := Control.new(); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; host.add_child(g); g.size = V
		var col: Color = [Color("c9402a"), Color("2f5f7a")][i] if m.mode != "duo" else [Color("e08a1c"), Color("c9402a")][i]
		var a := PackedVector2Array(); var s := 90.0
		if p: a = PackedVector2Array([Vector2(0, V.y), Vector2(V.x, V.y), Vector2(V.x, V.y / 2 - s), Vector2(0, V.y / 2 + s)]) if i == 0 else PackedVector2Array([Vector2.ZERO, Vector2(V.x, 0), Vector2(V.x, V.y / 2 - s), Vector2(0, V.y / 2 + s)])
		else: a = PackedVector2Array([Vector2.ZERO, Vector2(V.x / 2 + s, 0), Vector2(V.x / 2 - s, V.y), Vector2(0, V.y)]) if i == 0 else PackedVector2Array([Vector2(V.x, 0), Vector2(V.x / 2 + s, 0), Vector2(V.x / 2 - s, V.y), Vector2(V.x, V.y)])
		g.draw.connect(func():
			g.draw_colored_polygon(a, col)
			for k in 12: var q := (Vector2(V.x * .5, V.y * (.8 if i == 0 else .2)) if p else Vector2(V.x * (.24 if i == 0 else .76), V.y * .47)); var an := TAU * k / 12; var t0 := Vector2.from_angle(an) * 900; var t1 := Vector2.from_angle(an + .2) * 900; var tri := Geometry2D.intersect_polygons(PackedVector2Array([q, q + t0, q + t1]), a); for t in tri: g.draw_colored_polygon(t, Color(1, 1, 1, .07))
			g.draw_line(a[2] if p else a[1], a[3] if p else a[2], UI.INK, 26); g.draw_line(a[2] if p else a[1], a[3] if p else a[2], UI.PAPER, 12))
		var c := Vector2(V.x * .5, V.y * (.77 if i == 0 else .2)) if p else Vector2(V.x * (.25 if i == 0 else .75), V.y * .42); var R := 170.0
		var v: BlobView = m._portrait(g, m.chars[i], c, R); v.hat = o.hats[i]; v.aim = Vector2(.55 if i == 0 else -.55, 0) if not p else Vector2(0, -.4 if i == 0 else .4)
		m.put(UI.label(ch.name, 92, UI.YOLK if i == 0 else UI.PAPER), c + Vector2(0, R + 84), g)
		if i == 1 and m.mode != "duo": m.put(UI.label("“%s”" % ch.line, 46, SUB), c + Vector2(0, R + 164), g)
		var bag: Dictionary = o.adds[i]
		if not bag.is_empty(): var n := Control.new(); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.add_child(n); n.position = c + Vector2(0, R + (226 if i == 1 else 164)); n.draw.connect(func(): var k := 0; for id in bag: Art.add(n, id, Vector2((k - (bag.size() - 1) * .5) * 62, 0), 26); k += 1)
		var from := (Vector2(0, V.y * .6) if p else Vector2(-V.x * .6, 0)) * (1 if i == 0 else -1); g.position = off + from; var t := g.create_tween(); t.tween_property(g, "position", off, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(1.25); t.tween_property(g, "position", off + from * 1.8, .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var b := UI.label("VS", 150, UI.YOLK); m.put(b, V * .5 + off, host); m.pop_in(b, .28); var t2 := b.create_tween(); t2.tween_interval(1.57); t2.tween_property(b, "scale", Vector2.ONE * .01, .15)

# ---------------- 行头 ----------------
func closet() -> void:
	m.page("closet"); _head("行头", func(): m.title(true)); var V: Vector2 = m.V; var p: bool = m.port(); if look == "": look = Save.d.hat
	var cols := 5; var cw := 160.0 if p else 158.0; var x0 := V.x / 2 - cw * (cols - 1) * .5 if p else V.x * .64 - cw * (cols - 1) * .5; var y0 := V.y * .5 if p else 230.0; var list := [""]
	for f in Data.FEATS: list.append(f.hat)
	var skin: Color = Data.CHARS[Save.d.who].skin
	for i in list.size():
		var id: String = list[i]; var own: bool = id == "" or Save.d.hats.has(id); var b := Button.new(); b.custom_minimum_size = Vector2(142, 142)
		for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, UI.box((UI.YOLK if id == Save.d.hat else UI.PAPER) if own else Color("6b3a2c"), 30, 6, Vector2.ZERO))
		var h := Node2D.new(); h.position = Vector2(71, 90); b.add_child(h); h.draw.connect(func():
			if not own: UI.text(h, Vector2(0, 2), "?", 70, Color("c49a80"), 0, 0); return
			h.draw_circle(Vector2.ZERO, 36, UI.INK, true, -1, true); h.draw_circle(Vector2.ZERO, 32, skin, true, -1, true)
			for k in [-1, 1]: h.draw_circle(Vector2(k * 11, -3), 4.5, UI.INK)
			h.draw_arc(Vector2(0, 5), 6, .2, PI - .2, 8, UI.INK, 3, true)
			if id != "": Art.hat(h, id, 34, 0.0))
		UI.press(b); b.pressed.connect(_try_hat.bind(id, own)); m.put(b, Vector2(x0 + cw * (i % cols), y0 + cw * (i / cols)))
		if id == Save.d.hat: m.root.set_meta("main", b)
	var c := Vector2(V.x / 2, V.y * .235) if p else Vector2(V.x * .2, V.y * .42); var R := 130.0; var see: bool = look == "" or Save.d.hats.has(look)
	_draw(c + Vector2(0, 14), Vector2(R * 3.2, R * 3.2), func(n: Control): m._basket(n, R * 1.42, true, false)); _face(Save.d.who, c, R * .86, look if see else Save.d.hat)
	var f := {}; for e in Data.FEATS: if e.hat == look: f = e
	var name: String = "不戴" if f.is_empty() else f.name if see else "还没到手"; var tip: String = "" if f.is_empty() else ("" if see else "%s（%d/%d）" % [f.tip, mini(Save.num(f.key), f.need), f.need] if f.need > 1 else f.tip)
	m.put(UI.label(name, 54, UI.YOLK if see else UI.PAPER), c + Vector2(0, R * 1.42 + 62)); if tip != "": m.put(UI.label(tip, 38, SUB), c + Vector2(0, R * 1.42 + 122))
	var line := "撑爆 %d 个    接住 %d 次    打了 %d 局" % [Save.num("wins"), Save.num("catch"), Save.num("rounds")]; m.put(UI.label(line, 36), Vector2(V.x / 2 if p else V.x * .64, V.y - 70.0 if p else V.y - 110.0))

func _try_hat(id: String, own: bool) -> void:
	look = id
	if own: Save.d.hat = id; Save.put(); Snd.play("eat")
	closet()

# ---------------- 设置 ----------------
func knobs(c: Vector2, w: float) -> float: # 几个开关，标题页和暂停时共用。返回占了多高
	var L := []; var touch := DisplayServer.is_touchscreen_available()
	L.append(UI.steps("音乐", 42, Save.d.mvol if Save.d.music else 0.0, func(v: float): Save.d.mvol = v; Save.d.music = v > 0; Save.put(); Snd.refresh()))
	L.append(UI.steps("音效", 42, Save.d.svol if Save.d.sfx else 0.0, func(v: float): Save.d.svol = v; Save.d.sfx = v > 0; Save.put(); Snd.play("hit")))
	L.append(UI.toggle("画面晃动", 42, Save.d.shake, func(o: bool): Save.d.shake = o; Save.put()))
	L.append(UI.toggle("流畅优先", 42, Save.d.lite, func(o: bool): Save.d.lite = o; Save.put(); m.apply_lite()))
	if touch or Input.get_connected_joypads().size(): L.append(UI.toggle("震动", 42, Save.d.buzz, func(o: bool): Save.d.buzz = o; Save.put(); if o: Input.vibrate_handheld(60, .7)))
	if touch: L.append(UI.toggle("左右手对调", 42, Save.d.swap, func(o: bool): Save.d.swap = o; Save.put(); m.ctl.swap = o))
	var cols := 2 if w > 940 else 1; var rows := ceili(L.size() / float(cols))
	for i in L.size(): m.put(L[i], c + Vector2((i % cols - (cols - 1) * .5) * 470, (i / cols - (rows - 1) * .5) * 104))
	return rows * 104.0

func options() -> void:
	m.page("options"); _head("设置", func(): m.title(true)); var V: Vector2 = m.V; var p: bool = m.port(); var h := knobs(Vector2(V.x / 2, V.y * .42), V.x); var y := V.y * .42 + h * .5 + 100
	var a := UI.btn("再学一遍", 46, UI.PAPER, func(): m.lesson()); var b := UI.btn("清空记录" if sure == 0 else "真的清空？", 46, UI.PAPER if sure == 0 else UI.RED, func():
		if sure == 0: sure = 1
		else: sure = 0; Save.wipe(); m.pick = 0; look = ""; m.toast("", "记录清空了")
		options())
	for k in [a, b]: k.custom_minimum_size = Vector2(300, 104)
	m.put(a, Vector2(V.x / 2 - 170, y)); m.put(b, Vector2(V.x / 2 + 170, y)); if m._can_full(): m.put(UI.icon("full", 92, m._full), Vector2(V.x - 80, 80))
	m.put(UI.label("字体：站酷快乐体    用 Godot 做的", 28, Color("c49a80")), Vector2(V.x / 2, V.y - 50))

class_name Pages
extends RefCounted
# 流水席、行头、设置、对阵亮相。都往 main 的 root 上摆控件。

var m: Node
var day := ""                    # 正在吃哪一席："" 是流水席，不然是日期
var look := ""                   # 行头页正看着哪件
var see := -1                    # 点心谱翻到谁
var from := ""                   # 从哪页翻进点心谱的
var note := ""                   # 流水席那页临时要说的一句
var sure := 0                    # 清空记录要点两次
const SUB := Color("ffd9a0")

func _init(main: Node) -> void: m = main

func _head(s: String, back: Callable) -> void:
	m.put(UI.icon("back", 92, back), Vector2(80, 80)); m.put(UI.label(s, 76, UI.YOLK), Vector2(m.V.x / 2, 86), m.root, m.V.x - 300)

func _draw(c: Vector2, sz: Vector2, f: Callable) -> Control:
	var n := Control.new(); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; n.size = sz; m.root.add_child(n); n.position = c - sz * .5; n.draw.connect(func(): f.call(n)); return n

func _face(who: int, at: Vector2, r: float, hat := "", r2 := 0.0, ch := {}) -> BlobView:
	var h := _draw(at, Vector2.ZERO, func(_n): pass); var v: BlobView = m._portrait(h, who, Vector2.ZERO, r, ch); v.hat = hat; v.fat = r2; return v

func _bag(at: Vector2, adds: Dictionary, r := 24.0, most := 9999.0) -> void:
	r = minf(r, most / maxf(1, adds.size() * 2.4))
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
	m.page("feast"); _head(Lang.t("title.feast"), func(): m.title(true)); var V: Vector2 = m.V; var p: bool = m.port(); _today()
	m.put(UI.label(note if note != "" else Lang.t("feast.how"), 38, SUB if note == "" else UI.YOLK), Vector2(V.x / 2, 168)); note = ""
	for k in 2:
		var c := Vector2(V.x / 2, V.y * (.34 if k == 0 else .74) + 20) if p else Vector2(V.x / 2 + (k * 2 - 1) * minf(V.x * .235, 420), V.y * .57); var sz := Vector2(minf(V.x - 70, 800), V.y * .37) if p else Vector2(minf(V.x * .45, 780), V.y * .7)
		var today := k == 1; var r: Dictionary = Save.d.daily.run if today else Save.d.run; var on: bool = not r.is_empty(); var t := Save.today()
		_draw(c, sz, func(n: Control): n.draw_style_box(UI.box(Color("8f2417") if not today else Color("2f6b57"), 40, 8), Rect2(Vector2.ZERO, sz)))
		var y := c.y - sz.y * .5; var best: int = Save.d.daily.best if today else Save.d.best
		m.put(UI.label(Lang.t("feast.daily" if today else "feast.free"), 58, UI.YOLK), Vector2(c.x, y + 58))
		m.put(UI.label(Lang.t("feast.daily.sub", date(t)) if today else Lang.t("feast.free.sub"), 32, UI.PAPER), Vector2(c.x, y + 112), m.root, sz.x - 40)
		var who: int = r.who if on else Feast.daily(t).who if today else Save.d.who
		var my := y + (247.0 if p else 246.0); _face(who, Vector2(c.x, my), 78, Save.d.hat)
		if not on and not today:
			for s in [-1, 1]: m.put(UI.icon("left" if s < 0 else "right", 88, func(): m.swap_who(s); feast()), Vector2(c.x + s * 190, my))
		if on: m.put(UI.label(Lang.t("feast.table", r.n + 1), 44, UI.YOLK), Vector2(c.x, my + 112)); _bag(Vector2(c.x, my + (158 if p else 168)), Feast.bag(r.adds), 24.0, sz.x - 50)
		else: m.put(UI.label(Data.CHARS[who].name, 44), Vector2(c.x, my + 112))
		if best > 0: m.put(UI.label(Lang.t("feast.best", best), 34, SUB), Vector2(c.x + sz.x * .5 - 114, y + 58), m.root, 190)
		var go: Button = UI.btn(Lang.t("feast.go_on" if on else "feast.start"), 56, UI.YOLK, func(): _sit(today)); go.custom_minimum_size = Vector2(300, 118); var brag := today and not on and best > 0; m.put(go, Vector2(c.x + (0 if not on and not brag else 95), y + sz.y - 88))
		if on: _again(Vector2(c.x - 170, y + sz.y - 88), today)
		elif brag: var s := share_btn(38); s.custom_minimum_size = Vector2(190, 96); m.put(s, Vector2(c.x - 165, y + sz.y - 88))
		if k == 0: m.root.set_meta("main", go)

func _again(at: Vector2, today: bool) -> void: # 重开要点两下：一整席呢
	var b := UI.btn(Lang.t("feast.redo"), 40, UI.PAPER, func(): pass); b.custom_minimum_size = Vector2(170, 96); m.put(b, at)
	b.pressed.connect(func(): if not b.has_meta("sure"): b.set_meta("sure", 1); b.text = Lang.t("feast.redo.sure"); UI.snug(b, 0) else: _set_run({}, today); feast())

# ---------------- 今日席的战绩，复制出去给朋友比 ----------------
func brag() -> String:
	var D: Dictionary = Save.d.daily; var t: String = D.day; var s: String = D.get("trace", "")
	return Lang.t("feast.brag", [date(t), Data.CHARS[int(D.get("who", 0))].name, D.best]) + "\n%s\n%s" % [s.replace("o", "🥟").replace("x", "💥"), Data.SITE]

static func date(t: String) -> String: return Lang.t("date.%d" % int(t.substr(5, 2)), int(t.substr(8, 2)))

func share_btn(sz: int) -> Button:
	var b := UI.btn(Lang.t("feast.copy"), sz, UI.PAPER, func(): pass)
	b.pressed.connect(func(): var ok: bool = await _copy(brag()); if is_instance_valid(b): b.text = Lang.t("word.copied" if ok else "feast.nocopy"); UI.snug(b, 0))
	return b

func _set_run(r: Dictionary, today: bool) -> void:
	if today: Save.d.daily.run = r
	else: Save.d.run = r
	Save.put()

func _sit(today: bool) -> void:
	var t := Save.today(); day = t if today else ""; _today()
	if run().is_empty(): _set_run(Feast.daily(t) if today else Feast.open(Save.d.who, randi()), today)
	if today and run().get("fight", false): # 人人同一席，中途关掉再来也得算数，不然没法比
		var r := run(); var e := Feast.lost(r); r.fight = false; r.trace = r.get("trace", "") + "x"
		if e == "": _set_run({}, true); note = Lang.t("feast.over"); feast(); return
		fight(); m._say(Lang.t("feast.left", Data.add_of(e).name), 7.0); return
	if run().pick: pick()
	else: fight()

func pick() -> void:
	if Feast.offers(run()).is_empty(): run().pick = false; Save.put(); fight(); return # 配料全拿满了，没得挑，直接开打
	m.page("pick"); var V: Vector2 = m.V; var p: bool = m.port(); var r := run(); var T := Feast.table(r); var mine := Feast.bag(r.adds)
	_head(Lang.t("pick.first") if r.n == 0 else Lang.t("pick.more", r.n), feast); var first := true
	for i in 3:
		var of := Feast.offers(r); if i >= of.size(): break
		var a: Dictionary = of[i]; var sz := Vector2(780, 236) if p else Vector2(400, 420); var c := Vector2(V.x / 2, 290 + i * 258) if p else Vector2(V.x / 2 + (i - 1) * 440, 372)
		var b := Button.new(); b.custom_minimum_size = sz; for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, UI.box(UI.PAPER if k != "hover" else Color.WHITE, 36, 9))
		var have := int(mine.get(a.id, 0)); b.draw.connect(func():
			if p: Art.add(b, a.id, Vector2(124, 112), 78); UI.text(b, Vector2(236, 106), a.name, 58, UI.INK, -1, 0, 430); UI.text(b, Vector2(236, 166), a.tip, 38, Color("7a4a38"), -1, 0, 500)
			else: Art.add(b, a.id, Vector2(200, 142), 96); UI.text(b, Vector2(200, 308), a.name, 58, UI.INK, 0, 0, 350); UI.text(b, Vector2(200, 362), a.tip, 34, Color("7a4a38"), 0, 0, 364)
			if a.max > 1: for k in a.max: var q := Vector2(sz.x - 42 - k * 34, 40); b.draw_circle(q, 13, UI.INK, true, -1, true); b.draw_circle(q, 9, UI.YOLK if a.max - 1 - k <= have else Color("cdbb9f"), true, -1, true))
		UI.press(b); b.pressed.connect(func(): Snd.play("gift"); Feast.take(r, a.id); Save.put(); fight()); m.put(b, c); m.pop_in(b, .08 * i)
		if first: m.root.set_meta("main", b); first = false
	var y := V.y - 330.0 if p else V.y - 150.0; var x := V.x / 2 if p else V.x * .7; var ar: Dictionary = Data.ARENAS[T.arena]
	if T.mode == "wave": m.art_icon(m.root, "wave", Vector2(x - 250, y), 74)
	else: _face(T.who, Vector2(x - 250, y), 74, T.hat, 0.0, Data.CHARS[T.who])
	m.put(UI.label(Lang.t("pick.next", Lang.t("pick.wave") if T.mode == "wave" else Lang.t("pick.boss", Data.CHARS[T.who].name) if T.boss else Data.CHARS[T.who].name), 44, UI.YOLK), Vector2(x + 90, y - 42), m.root, 500); m.put(UI.label(ar.name, 34), Vector2(x + 90, y + 12)); _bag(Vector2(x + 90, y + 66), T.adds)
	if not mine.is_empty(): m.put(UI.label(Lang.t("pick.mine"), 34, SUB), Vector2(V.x / 2 if p else V.x * .26, (V.y - 150.0 if p else y - 42))); _bag(Vector2(V.x / 2 if p else V.x * .26, V.y - 88.0 if p else y + 24), mine, 26 if mine.size() < 11 else 20)

func fight() -> void:
	var r := run(); var T := Feast.table(r); m.mode = "run"; r.fight = true; Save.put()
	var wave: bool = T.mode == "wave"; m._match([r.who] if wave else [r.who, T.who], T.arena, { ai = maxf(.02, T.skill), adds = [Feast.bag(r.adds), T.adds], hats = [Save.d.hat, T.hat], looks = [Save.look(r.who)], song = "wave" if wave else "boss" if T.boss else "", o = { mode = T.mode, boss = T.boss, waves = T.waves, tough = T.tough, dishes = r.n > 1, limit = T.limit, rush = T.rush } })

func done(w: int) -> void: # 一桌打完
	var r := run(); var L: Dictionary = m.last_result; r.fight = false; r.trace = r.get("trace", "") + ("o" if w == 0 else "x")
	if w == 0:
		var t := Save.today(); if day != "" and Save.d.n.get("last_day", "") != t: Save.d.n["last_day"] = t; Save.add("days") # 吃下一桌才算来过
		Feast.won(r); L.best = _best(r.n); Save.top("run" if day == "" else "dayrun", r.n); L.coin = 6 + r.n
	else:
		L.eaten = Feast.lost(r); L.n = r.n; L.by = m.chars[1] if m.chars.size() > 1 else -1
		if L.eaten == "": _set_run({}, day != "")
	if day != "" and r.n == int(Save.d.daily.best): Save.d.daily.trace = r.trace; Save.d.daily.who = r.who
	Save.put()

func _best(n: int) -> bool:
	if day != "": var was: int = Save.d.daily.best; Save.d.daily.best = maxi(was, n); return n > was
	var was: int = Save.d.best; Save.d.best = maxi(was, n); return n > was

# ---------------- 对阵亮相 ----------------
func vs(host: Control) -> void:
	var V: Vector2 = m.full; var p: bool = m.port(); var off := -Vector2(m.inset.x, m.inset.y); var o: Dictionary = m.opt
	for i in 2:
		var ch: Dictionary = m.stage.sim.blobs[i].ch; var g := Control.new(); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; host.add_child(g); g.size = V
		var col: Color = [Color("c9402a"), Color("2f5f7a")][i] if m.mode != "duo" else [Color("e08a1c"), Color("c9402a")][i]
		var a := PackedVector2Array(); var s := 90.0
		if p: a = PackedVector2Array([Vector2(0, V.y), Vector2(V.x, V.y), Vector2(V.x, V.y / 2 - s), Vector2(0, V.y / 2 + s)]) if i == 0 else PackedVector2Array([Vector2.ZERO, Vector2(V.x, 0), Vector2(V.x, V.y / 2 - s), Vector2(0, V.y / 2 + s)])
		else: a = PackedVector2Array([Vector2.ZERO, Vector2(V.x / 2 + s, 0), Vector2(V.x / 2 - s, V.y), Vector2(0, V.y)]) if i == 0 else PackedVector2Array([Vector2(V.x, 0), Vector2(V.x / 2 + s, 0), Vector2(V.x / 2 - s, V.y), Vector2(V.x, V.y)])
		g.draw.connect(func():
			g.draw_colored_polygon(a, col)
			for k in 12: var q := (Vector2(V.x * .5, V.y * (.8 if i == 0 else .2)) if p else Vector2(V.x * (.24 if i == 0 else .76), V.y * .47)); var an := TAU * k / 12; var t0 := Vector2.from_angle(an) * 900; var t1 := Vector2.from_angle(an + .2) * 900; var tri := Geometry2D.intersect_polygons(PackedVector2Array([q, q + t0, q + t1]), a); for t in tri: g.draw_colored_polygon(t, Color(1, 1, 1, .07))
			g.draw_line(a[2] if p else a[1], a[3] if p else a[2], UI.INK, 26); g.draw_line(a[2] if p else a[1], a[3] if p else a[2], UI.PAPER, 12))
		var c := Vector2(V.x * .5, V.y * (.77 if i == 0 else .2 if not m.facing() else .23)) if p else Vector2(V.x * (.25 if i == 0 else .75), V.y * .42); var R := 170.0 if not p else 150.0
		var v: BlobView = BlobView.new().init(ch); v.rd = R * .8; v.set_meta("r", R); g.add_child(v); v.position = c; m._live.append(v); v.hat = o.hats[i]; v.aim = Vector2(.55 if i == 0 else -.55, 0) if not p else Vector2(0, -.4 if i == 0 else .4)
		var over: bool = i == 1 and m.facing(); var half := V.x * .42 if not p else V.x - 60; var nl := UI.label(m.hud.names[i], 92, UI.YOLK if i == 0 else UI.PAPER); m.put(nl, c + Vector2(0, R + 84) * (-1 if over else 1), g, half); if over: nl.pivot_offset = nl.size / 2; nl.rotation = PI; v.rotation = PI; v.aim = Vector2(0, -.4)
		if i == 1 and m.mode != "duo": m.put(UI.label(Lang.t("word.quote", Lang.t("vs.shadow") if o.shadow else Lang.t("vs.pal") if o.pal else ch.line), 46, SUB), c + Vector2(0, R + 164), g, half)
		var bag: Dictionary = o.adds[i]
		if not bag.is_empty(): var n := Control.new(); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.add_child(n); n.position = c + Vector2(0, R + (226 if i == 1 else 164)); n.draw.connect(func(): var k := 0; for id in bag: Art.add(n, id, Vector2((k - (bag.size() - 1) * .5) * 62, 0), 26); k += 1)
		var from := (Vector2(0, V.y * .6) if p else Vector2(-V.x * .6, 0)) * (1 if i == 0 else -1); g.position = off + from; var t := g.create_tween(); t.tween_property(g, "position", off, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(1.25); t.tween_property(g, "position", off + from * 1.8, .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var ball: bool = o.o.get("mode", "") == "ball"; var rule: String = Lang.t("rule." + o.o.rule) if o.o.get("rule", "") != "" else ""
	if rule != "" or ball: var n := UI.label(rule if rule != "" else Lang.t("vs.three"), 54, Color("9be37a")); m.put(n, V * .5 + off + (Vector2(0, 130) if not p else Vector2(0, 118)), host); m.pop_in(n, .4)
	var b := UI.label(Lang.t("kind.ball" if ball else "vs.vs"), 150, UI.YOLK); m.put(b, V * .5 + off, host, 0.0 if p else 430.0); m.pop_in(b, .28); var t2 := b.create_tween(); t2.tween_interval(1.57); t2.tween_property(b, "scale", Vector2.ONE * .01, .15)

func brief(host: Control) -> void: # 没有对手的关：一块大牌子写清楚要干什么
	var V: Vector2 = m.full; var p: bool = m.port(); var off := -Vector2(m.inset.x, m.inset.y); var o: Dictionary = m.opt.o; var coop: bool = o.get("coop", false); var g := Control.new(); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; host.add_child(g); g.size = V; var h := 560.0 if not p else 760.0; var tone: Color = Data.STREET[m.at.x].cloth if m.mode == "solo" else Color("c9402a")
	g.draw.connect(func(): g.draw_rect(Rect2(Vector2.ZERO, V), Color(.1, .02, .04, .5)); g.draw_rect(Rect2(0, V.y / 2 - h / 2 - 16, V.x, h + 32), UI.INK); g.draw_rect(Rect2(0, V.y / 2 - h / 2, V.x, h), UI.YOLK); g.draw_rect(Rect2(0, V.y / 2 - h / 2 + 14, V.x, h - 28), tone); for k in 14: g.draw_colored_polygon(PackedVector2Array([Vector2(k * 200 - 200, V.y / 2 + h / 2 - 14), Vector2(k * 200 - 110, V.y / 2 + h / 2 - 14), Vector2(k * 200 + 90, V.y / 2 - h / 2 + 14), Vector2(k * 200, V.y / 2 - h / 2 + 14)]), Color(1, 1, 1, .05)))
	var c := V / 2
	if coop and m.facing(): # 面对面坐，两头各写一遍
		m.art_icon(g, o.mode, c, 80)
		for i in 2: var half := Control.new(); half.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.add_child(half); half.position = c; half.rotation = PI * i; m.put(UI.label(Lang.t("versus.coop"), 130, UI.YOLK), Vector2(0, 170), half); m.put(UI.label(Lang.t("versus.coop.how"), 40), Vector2(0, 284), half)
	else: m.art_icon(g, o.mode, c + Vector2(0, -h / 2 + 118), 92); m.put(UI.label(Lang.t("kind." + o.mode if not coop else "versus.coop"), 150, UI.YOLK), c + Vector2(0, -h / 2 + 270), g); m.put(UI.label(Lang.t("how." + o.mode if not coop else "versus.coop.how"), 50 if not p else 40), c + Vector2(0, -h / 2 + 390), g)
	if m.mode == "solo": var L: Dictionary = Data.STREET[m.at.x].nodes[m.at.y]; m.put(UI.label(Lang.t("goal.both", [Data.goal(L.goals[0]), Data.goal(L.goals[1])]), 40, SUB), c + Vector2(0, -h / 2 + 474), g)
	g.position = off + Vector2(V.x, 0); var t := g.create_tween(); t.tween_property(g, "position", off, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(1.55); t.tween_property(g, "position", off - Vector2(V.x, 0), .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

# ---------------- 点心谱：八个角色，本事、绝活、花色 ----------------
func book() -> void:
	if m.screen in ["title", "market"]: from = m.screen; see = Save.d.who
	m.page("book"); _head(Lang.t("title.book"), _back); var V: Vector2 = m.V; var p: bool = m.port(); see = clampi(see, 0, 7); var own := Save.has_char(see); var ch: Dictionary = Save.look(see)
	m.chip(Vector2(V.x - 26, 80), str(Save.d.coin), "coin")
	for i in 8: # 左边（竖屏在上面）八张脸
		var ok := Save.has_char(i); var b := Button.new(); b.custom_minimum_size = Vector2(168, 158) if not p else Vector2(196, 158)
		for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, UI.box(UI.YOLK if i == see else UI.PAPER if ok else Color("6b3a2c"), 30, 6, Vector2.ZERO))
		b.draw.connect(func():
			if not ok:
				var at := range(8).filter(func(q: int): return Data.STREET[q].who == i)
				var tone := Color("a57a64") if i != see else UI.INK; UI.text(b, Vector2(b.size.x / 2, 92), "?", 78, tone, 0, 0); UI.text(b, Vector2(b.size.x / 2, 136), Lang.t("book.stall", at[0] + 1), 28, tone.lightened(.15) if i != see else tone, 0, 0, b.size.x - 24)
			elif i == Save.d.who: UI.text(b, Vector2(b.size.x / 2, 138), Lang.t("book.using"), 26, UI.INK, 0, 0))
		UI.press(b); b.pressed.connect(func(): see = i; Snd.play("eat"); book()); m.put(b, Vector2(120 + (i % 2) * 182, 236 + (i / 2) * 172) if not p else Vector2(V.x / 2 + (i % 4 - 1.5) * 210, 246 + (i / 4) * 172))
		if ok: var v: BlobView = m._portrait(b, i, b.custom_minimum_size * .5 + Vector2(0, 2 if i != Save.d.who else -20), 46 if i != Save.d.who else 40)
		if i == see: m.root.set_meta("main", b)
	var c := Vector2(630, 370) if not p else Vector2(236, 760); var R := 118.0; _draw(c + Vector2(0, 12), Vector2(R * 3.2, R * 3.2), func(n: Control): m._basket(n, R * 1.42, true, false)); var big := _face(see, c, R * .92, Save.d.hat if own else "")
	if not own: big.tint(Color(.13, .06, .08))
	var x := 850.0 if not p else 440.0; var y := 190.0 if not p else 590.0; var info := _draw(Vector2.ZERO, Vector2.ZERO, func(n: Control):
		if not own:
			var s := 0; for k in 8: if Data.STREET[k].who == see: s = k
			UI.text(n, Vector2(x, y + 60), Lang.t("word.unknown"), 76, UI.YOLK, -1); UI.text(n, Vector2(x, y + 130), Lang.t("book.owner", Data.STREET[s].name), 44, UI.PAPER, -1); UI.text(n, Vector2(x, y + 190), Lang.t("book.how"), 38, SUB, -1, .28, V.x - x - 30); return
		var nz := UI.fit(ch.name, 76, V.x - x - 40); var nw := UI.wide(ch.name, nz); UI.text(n, Vector2(x, y + 60), ch.name, nz, UI.YOLK, -1); var beside: bool = V.x - x - nw - 60 > UI.wide(ch.fill, 36) * .8; UI.text(n, Vector2(x + 26 + nw, y + 58) if beside else Vector2(x, y - 14), ch.fill, 36, SUB, -1, .28, V.x - x - nw - 60 if beside else V.x - x - 40)
		UI.text(n, Vector2(x, y + 116), ch.tip, 36 if not p else 32, UI.PAPER, -1, .28, V.x - x - 30)
		var bars := [[Lang.t("book.skin"), clampf((ch.limit - 145) / 42, .1, 1)], [Lang.t("book.speed"), clampf((ch.speed - .75) / .48, .1, 1)], [Lang.t("book.power"), { heavy = 1.0, triple = .78, bounce = .66 }.get(ch.shot, .6)]]
		for k in 3: var q := Vector2(x, y + 172 + k * 50); UI.text(n, q, bars[k][0], 34, SUB, -1, .28, 84); n.draw_rect(Rect2(q + Vector2(92, -26), Vector2(308, 28)), UI.INK); n.draw_rect(Rect2(q + Vector2(97, -21), Vector2(298 * bars[k][1], 18)), UI.YOLK))
	info.position = Vector2.ZERO
	if own: # 重看他的那段故事
		var tale := ("join6" if int(Save.d.wear[0]) == 4 else "open") if see == 0 else "end" if see == 7 else ""; if tale == "": for q in 7: if Data.STREET[q].who == see: tale = "join%d" % q
		m.put(UI.icon("tale", 88, func(): m.story.play(tale, book, true)), c + Vector2(-R, R) * 1.12)
		var uy := y + 372 if not p else 1010.0; var ux := x if not p else 60.0; _draw(Vector2.ZERO, Vector2.ZERO, func(n: Control): n.draw_style_box(UI.box(Color("8f2417"), 26, 5), Rect2(ux - 20, uy - 58, V.x - ux - 30, 118)); UI.text(n, Vector2(ux + 10, uy - 6), Lang.t("ult.name", ch.ult), 44, UI.YOLK, -1); UI.text(n, Vector2(ux + 10, uy + 40), ch.ultt, 34, UI.PAPER, -1, .28, V.x - ux - 70))
		var sy := uy + 150; var L: Array = Data.SKINS[see]; var n := 0; for k in L.size(): if k < 4 or Save.own_skin(see, k): n += 1
		var u := minf(172, (V.x - ux - 40) / n)
		for k in n: # 花色
			var q: Array = L[k]; var has := Save.own_skin(see, k); var on: bool = int(Save.d.wear[see]) == k; var b := Button.new(); b.custom_minimum_size = Vector2(u - 12, 164); for z in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(z, UI.box(UI.YOLK if on else UI.PAPER, 26, 5, Vector2.ZERO))
			var L2 := Data.look(see, k); b.draw.connect(func():
				var o := Vector2(b.size.x / 2, 50); b.draw_circle(o, 35, UI.INK, true, -1, true); b.draw_circle(o, 30, L2.skin, true, -1, true); b.draw_circle(o + Vector2(0, 4), 13, L2.fillc, true, -1, true); UI.text(b, Vector2(b.size.x / 2, 112), Lang.t("flavor.%d.%d" % [see, k]), 30, UI.INK, 0, 0, b.size.x - 10)
				if not has: UI.coin(b, Vector2(b.size.x / 2 - 30, 133), 12); UI.text(b, Vector2(b.size.x / 2 - 10, 144), str(q[3]), 28, Color("a34a1c") if Save.d.coin >= q[3] else Color("a08a7a"), -1, 0))
			UI.press(b); b.pressed.connect(_skin.bind(see, k)); m.put(b, Vector2(ux + u * (k + .5) - 16, sy + 20))
	var by := V.y - 84.0 if not p else V.y - 100.0; var use := UI.btn(Lang.t("book.use" if Save.d.who != see else "book.used"), 50, UI.YOLK if Save.d.who != see else UI.LEAF, func(): Save.d.who = see; Save.put(); Snd.play("gift"); book()); use.custom_minimum_size = Vector2(236, 112); var hat := UI.btn(Lang.t("book.hats"), 50, UI.PAPER, func(): look = ""; closet()); hat.custom_minimum_size = Vector2(190, 112)
	if own: m.put(use, Vector2(c.x - (110 if not p else -70), by if not p else by)); m.put(hat, Vector2(c.x + 112 if not p else V.x - 180, by))

func _back() -> void:
	if from == "market": m.market()
	else: m.title(true)

func _skin(who: int, k: int) -> void: # 换花色；没有的先买
	if not Save.own_skin(who, k):
		var price := Data.price(who, k)
		if Save.d.coin < price: Snd.play("empty"); m.toast("", Lang.t("book.short", price - Save.d.coin)); return
		Save.d.coin -= price; var l: Array = Save.d.skins.get(who, []); l.append(k); Save.d.skins[who] = l; Snd.play("coin")
	Save.d.wear[who] = k; Save.put(); Snd.play("gift"); book(); m.gifts()

# ---------------- 行头 ----------------
func closet() -> void:
	m.page("closet"); _head(Lang.t("book.hats"), book); var V: Vector2 = m.V; var p: bool = m.port(); if look == "": look = Save.d.hat
	var cols := 5; var cw := 160.0 if p else 158.0; var x0 := V.x / 2 - cw * (cols - 1) * .5 if p else V.x * .64 - cw * (cols - 1) * .5; var y0 := V.y * .5 if p else 214.0; var list := [""]
	for f in Data.FEATS: list.append(f.hat)
	var skin: Color = Save.look(Save.d.who).skin
	for i in list.size():
		var id: String = list[i]; var own: bool = id == "" or Save.d.hats.has(id); var b := Button.new(); b.custom_minimum_size = Vector2(142, 142)
		for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, UI.box((UI.YOLK if id == Save.d.hat else UI.PAPER) if own else Color("6b3a2c"), 30, 6, Vector2.ZERO))
		var h := Node2D.new(); h.position = Vector2(71, 90); b.add_child(h); h.draw.connect(func():
			if not own:
				var e: Dictionary = Data.FEATS[i - 1]; var v := mini(Save.num(e.key), e.need); UI.text(h, Vector2(0, -6), "?", 58, Color("c49a80"), 0, 0)
				if e.need > 1: h.draw_rect(Rect2(-46, 14, 92, 16), UI.INK); h.draw_rect(Rect2(-43, 17, 86.0 * v / e.need, 10), UI.YOLK)
				return
			h.draw_circle(Vector2.ZERO, 36, UI.INK, true, -1, true); h.draw_circle(Vector2.ZERO, 32, skin, true, -1, true)
			for k in [-1, 1]: h.draw_circle(Vector2(k * 11, -3), 4.5, UI.INK)
			h.draw_arc(Vector2(0, 5), 6, .2, PI - .2, 8, UI.INK, 3, true)
			if id != "": Art.hat(h, id, 34, 0.0))
		UI.press(b); b.pressed.connect(_try_hat.bind(id, own)); m.put(b, Vector2(x0 + cw * (i % cols), y0 + cw * (i / cols)))
		if id == Save.d.hat: m.root.set_meta("main", b)
	var c := Vector2(V.x / 2, V.y * .235) if p else Vector2(V.x * .2, V.y * .42); var R := 130.0; var see: bool = look == "" or Save.d.hats.has(look)
	_draw(c + Vector2(0, 14), Vector2(R * 3.2, R * 3.2), func(n: Control): m._basket(n, R * 1.42, true, false)); _face(Save.d.who, c, R * .86, look if see else Save.d.hat)
	var f := {}; for e in Data.FEATS: if e.hat == look: f = e
	var name: String = Lang.t("hat.none") if f.is_empty() else f.name if see else Lang.t("hat.locked"); var tip: String = "" if f.is_empty() else ("" if see else Lang.t("hat.progress", [f.tip, mini(Save.num(f.key), f.need), f.need]) if f.need > 1 else f.tip)
	m.put(UI.label(name, 54, UI.YOLK if see else UI.PAPER), c + Vector2(0, R * 1.42 + 62)); if tip != "": m.put(UI.label(tip, 38, SUB), c + Vector2(0, R * 1.42 + 122), m.root, V.x * .38 if not p else 0.0)
	var line := Lang.t("closet.line", [Save.num("wins"), Save.num("catch"), Save.num("rounds")]); m.put(UI.label(line, 36), Vector2(V.x / 2 if p else V.x * .64, V.y - 70.0 if p else V.y - 62.0))

func _try_hat(id: String, own: bool) -> void:
	look = id
	if own: Save.d.hat = id; Save.put(); Snd.play("eat")
	closet()

# ---------------- 设置 ----------------
func knobs(c: Vector2, w: float) -> float: # 几个开关，标题页和暂停时共用。返回占了多高
	var L := []; var touch := DisplayServer.is_touchscreen_available()
	L.append(UI.steps(Lang.t("set.music"), 42, Save.d.mvol if Save.d.music else 0.0, func(v: float): Save.d.mvol = v; Save.d.music = v > 0; Save.put(); Snd.refresh()))
	L.append(UI.steps(Lang.t("set.sfx"), 42, Save.d.svol if Save.d.sfx else 0.0, func(v: float): Save.d.svol = v; Save.d.sfx = v > 0; Save.put(); Snd.play("hit")))
	L.append(UI.toggle(Lang.t("set.shake"), 42, Save.d.shake, func(o: bool): Save.d.shake = o; Save.put()))
	L.append(UI.toggle(Lang.t("set.lite"), 42, Save.d.lite, func(o: bool): Save.d.lite = o; Save.put(); m.apply_lite()))
	L.append(UI.toggle(Lang.t("set.fps"), 42, Save.d.fps, func(o: bool): Save.d.fps = o; Save.put(); m.meter()))
	if touch or Input.get_connected_joypads().size(): L.append(UI.toggle(Lang.t("set.buzz"), 42, Save.d.buzz, func(o: bool): Save.d.buzz = o; Save.put(); if o: Input.vibrate_handheld(60, .7)))
	if touch: L.append(UI.toggle(Lang.t("set.swap"), 42, Save.d.swap, func(o: bool): Save.d.swap = o; Save.put(); m.ctl.swap = o))
	var cols := 2 if w > 940 else 1; var rows := ceili(L.size() / float(cols)) + 1; var gap := 104.0 if cols == 1 else 95.0
	for i in L.size(): m.put(L[i], c + Vector2((i % cols - (cols - 1) * .5) * 470, (i / cols - (rows - 1) * .5) * gap))
	var hz: float = m.screen_hz(); var caps: Array = m.CAPS; var end := c + Vector2(0, (rows - 1) * .5 * gap)
	m.put(UI.pick(Lang.t("set.cap"), 42, 900 if cols == 2 else minf(860, w - 30), caps.map(func(n: int): return str(n) if n else Lang.t("set.cap.auto")), maxi(0, caps.find(int(Save.d.cap))), func(i: int): return caps[i] > hz * 1.05, func(i: int): m.cap_to(caps[i])), end)
	m.put(UI.label(Lang.t("set.cap.top", roundi(hz)), 28, SUB), end + Vector2(0, 64)); return rows * gap + 40

func options() -> void:
	m.page("options"); _head(Lang.t("set.title"), func(): m.title(true)); var V: Vector2 = m.V; var p: bool = m.port(); var c0 := V.y * (.52 if not p else .47); var h := knobs(Vector2(V.x / 2, c0), V.x); var y := c0 + h * .5 + (64 if not p else 110)
	m.put(UI.pick("语言 Language", 42, 900 if V.x > 940 else minf(860, V.x - 30), Array(Lang.codes).map(func(k: String): return Lang.rows["lang.name"][Lang.codes.find(k)]), Lang.now, func(_i: int): return false, func(i: int): m.speak(Lang.codes[i]); options(), 330.0), Vector2(V.x / 2, c0 - h * .5 - 34))
	var a := UI.btn(Lang.t("set.learn"), 46, UI.PAPER, func(): m.lesson()); var c := UI.btn(Lang.t("set.move"), 46, UI.PAPER, move); var b := UI.btn(Lang.t("set.wipe" if sure == 0 else "set.wipe.sure"), 46, UI.PAPER if sure == 0 else UI.RED, func():
		if sure == 0: sure = 1
		else: sure = 0; Save.wipe(); m.at = Vector2i.ZERO; look = ""; m.toast("", Lang.t("set.wiped"))
		options())
	var l := [a, c, b]; for k in 3: l[k].custom_minimum_size = Vector2(270, 104); m.put(l[k], Vector2(V.x / 2 + (k - 1) * 288, y))
	if m._can_full(): m.put(UI.icon("full", 92, m._full), Vector2(V.x - 80, 80))
	m.put(UI.label(credit(p), 28, Color("c49a80")), Vector2(V.x / 2, V.y - (34 if not p else 56)))

static func credit(tall: bool) -> String: return Lang.t("set.credit") if tall else Lang.t("set.credit").replace("\n", "    ") # 横屏够宽，摆成一行，免得压到按钮

# ---------------- 存档搬家：换手机、换浏览器，进度带着走 ----------------
var code := ""                   # 贴进来、等着确认的那串
func move() -> void:
	m.page("move"); _head(Lang.t("set.move"), func(): code = ""; options()); var V: Vector2 = m.V; var p: bool = m.port(); var y := V.y * (.3 if not p else .26)
	if code != "":
		var o := Save.peek(code); m.put(UI.label(Lang.t("move.theirs", [o.stars, o.feats, o.coin]), 42 if not p else 36), Vector2(V.x / 2, y)); m.put(UI.label(Lang.t("move.mine", [Save.stars() + Save.stars(true), Save.d.feats.size(), Save.d.coin]), 42 if not p else 36, SUB), Vector2(V.x / 2, y + 80)); m.put(UI.label(Lang.t("move.warn"), 38, UI.YOLK), Vector2(V.x / 2, y + 190))
		var no := UI.btn(Lang.t("move.no"), 52, UI.PAPER, func(): code = ""; move()); var yes := UI.btn(Lang.t("move.yes"), 52, UI.YOLK, func(): Save.unpack(code); code = ""; m.at = Save.at(); look = ""; m.apply_all(); m.toast("", Lang.t("move.done")); m.title())
		for q in [[no, -1], [yes, 1]]: q[0].custom_minimum_size = Vector2(300, 122); m.put(q[0], Vector2(V.x / 2 + q[1] * 170, y + 330))
		m.root.set_meta("main", no); return
	m.put(UI.label(Lang.t("move.how"), 42 if not p else 38, SUB), Vector2(V.x / 2, y)); var a := UI.btn(Lang.t("move.copy"), 52, UI.YOLK, func(): pass); var b := UI.btn(Lang.t("move.paste"), 52, UI.PAPER, func(): pass)
	for k in [a, b]: k.custom_minimum_size = Vector2(520, 128)
	m.put(a, Vector2(V.x / 2, y + 200)); m.put(b, Vector2(V.x / 2, y + 360)); m.root.set_meta("main", a)
	a.pressed.connect(func():
		var s := Save.pack(); var ok: bool = await _copy(s)
		if is_instance_valid(a) and ok: a.text = Lang.t("word.copied")
		if not ok and m.screen == "move": await _ask(s))
	b.pressed.connect(func():
		var s: String = await _paste()
		if m.screen != "move" or s == "": return
		if Save.peek(s).is_empty(): Snd.play("empty"); m.toast("", Lang.t("move.bad")); return
		code = s; move())

func _copy(s: String) -> bool:
	if not OS.has_feature("web"): DisplayServer.clipboard_set(s); return true
	JavaScriptBridge.eval("burstCopy(%s)" % JSON.stringify(s)); await m.get_tree().create_timer(.35).timeout; return bool(JavaScriptBridge.eval("!!window.burstCopied"))

func _paste() -> String: # 网页上弹个框让人贴；手机和电脑版直接读剪贴板
	if not OS.has_feature("web"): return DisplayServer.clipboard_get()
	return await _ask("")

func _ask(s: String) -> String:
	JavaScriptBridge.eval("burstAsk(%s)" % JSON.stringify(s))
	while m.screen == "move" and int(JavaScriptBridge.eval("window.burstAsking?1:0")) == 1: await m.get_tree().create_timer(.15).timeout
	if m.screen != "move": JavaScriptBridge.eval("window.burstShut&&burstShut()"); return ""
	return str(JavaScriptBridge.eval("window.burstAnswer||''"))

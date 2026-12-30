class_name Pages
extends RefCounted

# 流水席、点心谱、行头、设置、对阵亮相。都往 main 的 root 上摆控件。

const SUB := Color("ffd9a0")
const TABS := ["title.book", "book.hats", "wall.feats", "wall.stats"]

var m: Node
var day := ""  # 正在吃哪一席："" 是流水席，不然是日期
var look := ""  # 行头页正看着哪件
var see := -1  # 点心谱翻到谁
var from := ""  # 从哪页翻进收藏的
var note := ""  # 流水席那页临时要说的一句
var sure := 0  # 清空记录要点两次
var code := ""  # 贴进来、等着确认的那串


func _init(main: Node) -> void:
	m = main


# 顶上一排：返回、标题、铜板、全屏。返回右边还剩到哪
func _head(s: String, back: Callable) -> float:
	m.put(UI.icon("back", 92, back), Vector2(80, 80))
	var right := top_right(false)
	var c: float = m.view.x / 2
	var room := right - 170
	if c + minf(UI.wide(s, 76), room) * 0.5 + 26 > right:  # 右上角占得多，标题往左让一让
		c = (140 + right) / 2
	m.put(UI.label(s, 76, UI.YOLK), Vector2(c, 86 if m.port() else 76), m.root, room)
	return right


# 右上角的全屏和铜板，返回左边还剩到哪
func top_right(coin: bool) -> float:
	var x: float = m.corner(false, coin)
	return x - m.chip(Vector2(x, 80), str(Save.d.coin), "coin") if coin else x


# 收藏：点心谱、行头、成就、战绩，顶上一排页签来回翻。on 是正看着的那页
func tabs(on: int) -> void:
	m.put(UI.icon("back", 92, _back), Vector2(80, 80))
	var p: bool = m.port()
	var right := top_right(true)
	var w: float = (m.view.x - 28.0) / 4 if p else minf(222, (right - 146) / 4)
	var c := Vector2(m.view.x / 2, 206) if p else Vector2(minf(m.view.x / 2, right - w * 2), 80)
	if p:
		var room := right - 146
		m.put(
			UI.label(Lang.t("title.shelf.bare"), 70, UI.YOLK),
			Vector2(140 + room / 2, 86),
			m.root,
			room
		)
	var go := [book, closet, m.wall.open, m.wall.stats]
	var all := []
	for i in 4:
		var b := UI.btn(Lang.t(TABS[i]), 46, UI.YOLK if i == on else UI.PAPER, go[i])
		b.custom_minimum_size = Vector2(w - 12, 98)
		b.set_meta("tab", i == on)
		all.append(b)
		if i == 2:
			b.draw.connect(
				func():
					if Save.due().size():
						Bits.put(b, "things_pip3", Vector2(b.size.x - 8, 10), 0.36)
			)
	UI.even(all)
	for i in 4:
		m.put(all[i], c + Vector2((i - 1.5) * w, 0))
	m.root.set_meta("main", all[on])


func _draw(c: Vector2, sz: Vector2, f: Callable) -> Control:
	var n := Control.new()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.size = sz
	m.root.add_child(n)
	n.position = c - sz * 0.5
	n.draw.connect(func(): f.call(n))
	return n


func _face(who: int, at: Vector2, r: float, hat := "", r2 := 0.0, ch := {}) -> BlobView:
	var h := _draw(at, Vector2.ZERO, func(_n): pass)
	var v: BlobView = m._portrait(h, who, Vector2.ZERO, r, ch)
	v.hat = hat
	v.fat = r2
	return v


func _bag(at: Vector2, adds: Dictionary, r := 24.0, most := 9999.0) -> void:
	r = minf(r, most / maxf(1, adds.size() * 2.4))
	_draw(
		at,
		Vector2(10, 10),
		func(n: Control):
			var i := 0
			var w := adds.size()
			for id in adds:
				var p := Vector2(5 + (i - (w - 1) * 0.5) * r * 2.4, 5)
				Art.add(n, id, p, r)
				if adds[id] > 1:
					UI.text(n, p + Vector2(r * 0.8, r * 1.1), str(adds[id]), int(r * 1.2), UI.YOLK)
				i += 1
	)


# ---------------- 流水席 ----------------
func run() -> Dictionary:
	return Save.d.run if day == "" else Save.d.daily.get("run", {})


# 换了一天就换新席
func _today() -> Dictionary:
	var t := Save.today()
	if Save.d.daily.get("day", "") != t:
		Save.d.daily = {day = t, best = 0, run = {}}
	return Save.d.daily


func feast() -> void:
	if m.screen == "result" and m.later(feast):
		return
	m.page("feast")
	_head(Lang.t("title.feast"), func(): m.title(true))
	var view: Vector2 = m.view
	var p: bool = m.port()
	_today()
	m.put(
		UI.label(note if note != "" else Lang.t("feast.how"), 38, SUB if note == "" else UI.YOLK),
		Vector2(view.x / 2, 168)
	)
	note = ""
	for k in 2:
		var c := (
			Vector2(view.x / 2, view.y * (0.34 if k == 0 else 0.74) + 20)
			if p
			else Vector2(view.x / 2 + (k * 2 - 1) * minf(view.x * 0.235, 420), (view.y + 194) / 2)
		)
		var sz := (
			Vector2(minf(view.x - 70, 800), view.y * 0.37)
			if p
			else Vector2(minf(view.x * 0.45, 780), minf(view.y - 266, 720))
		)
		var today := k == 1
		var r: Dictionary = Save.d.daily.run if today else Save.d.run
		var on: bool = not r.is_empty()
		var t := Save.today()
		_draw(
			c,
			sz,
			func(n: Control):
				n.draw_style_box(
					UI.box(Color("8f2417") if not today else Color("2f6b57"), 40, 8),
					Rect2(Vector2.ZERO, sz)
				)
		)
		var y := c.y - sz.y * 0.5
		var best: int = Save.d.daily.best if today else Save.d.best
		m.put(
			UI.label(Lang.t("feast.daily" if today else "feast.free"), 58, UI.YOLK),
			Vector2(c.x, y + 58)
		)
		m.put(
			UI.label(
				Lang.t("feast.daily.sub", date(t)) if today else Lang.t("feast.free.sub"),
				32,
				UI.PAPER
			),
			Vector2(c.x, y + 112),
			m.root,
			sz.x - 40
		)
		var who: int = r.who if on else Feast.daily(t).who if today else Save.d.who
		var my := y + (247.0 if p else 236.0)
		_face(who, Vector2(c.x, my), 78, Save.d.hat)
		if not on and not today:
			for s in [-1, 1]:
				var flip := func():
					m.swap_who(s)
					feast()
				m.put(UI.icon("left" if s < 0 else "right", 88, flip), Vector2(c.x + s * 190, my))
		if on:
			m.put(UI.label(Lang.t("feast.table", r.n + 1), 44, UI.YOLK), Vector2(c.x, my + 112))
			_bag(Vector2(c.x, my + 158), Feast.bag(r.adds), 24.0, sz.x - 50)
		else:
			m.put(UI.label(Data.chars[who].name, 44), Vector2(c.x, my + 112))
		if best > 0:
			m.put(
				UI.label(Lang.t("feast.best", best), 34, SUB),
				Vector2(c.x + sz.x * 0.5 - 114, y + 58),
				m.root,
				190
			)
		var go: Button = UI.btn(
			Lang.t("feast.go_on" if on else "feast.start"), 56, UI.YOLK, func(): _sit(today)
		)
		go.custom_minimum_size = Vector2(300, 118)
		var brag := today and not on and best > 0
		m.put(go, Vector2(c.x + (0 if not on and not brag else 95), y + sz.y - 82))
		if on:
			_again(Vector2(c.x - 170, y + sz.y - 82), today)
		elif brag:
			var s := share_btn(38)
			s.custom_minimum_size = Vector2(190, 96)
			m.put(s, Vector2(c.x - 165, y + sz.y - 82))
		if k == 0:
			m.root.set_meta("main", go)


# 重开要点两下：一整席呢
func _again(at: Vector2, today: bool) -> void:
	var b := UI.btn(Lang.t("feast.redo"), 40, UI.PAPER, func(): pass)
	b.custom_minimum_size = Vector2(170, 96)
	m.put(b, at)
	b.pressed.connect(
		func():
			if not b.has_meta("sure"):
				b.set_meta("sure", 1)
				b.text = Lang.t("feast.redo.sure")
				UI.snug(b, 0)
			else:
				_set_run({}, today)
				feast()
	)


# ---------------- 今日席的战绩，复制出去给朋友比 ----------------
func brag() -> String:
	var daily: Dictionary = Save.d.daily
	var t: String = daily.day
	var s: String = daily.get("trace", "")
	return (
		Lang.t("feast.brag", [date(t), Data.chars[int(daily.get("who", 0))].name, daily.best])
		+ "\n"
		+ s.replace("o", "🥟").replace("x", "💥")
		+ ("" if m.host else "\n" + Data.SITE)
	)


static func date(t: String) -> String:
	return Lang.t("date.%d" % int(t.substr(5, 2)), int(t.substr(8, 2)))


func share_btn(sz: int) -> Button:
	var b := UI.btn(Lang.t("feast.copy"), sz, UI.PAPER, func(): pass)
	b.pressed.connect(
		func():
			var ok: bool = await _copy(brag())
			if is_instance_valid(b):
				b.text = Lang.t("word.copied" if ok else "feast.nocopy")
				UI.snug(b, 0)
	)
	return b


func _set_run(r: Dictionary, today: bool) -> void:
	if today:
		Save.d.daily.run = r
	else:
		Save.d.run = r
	Save.put()


func _sit(today: bool) -> void:
	var t := Save.today()
	day = t if today else ""
	_today()
	if run().is_empty():
		_set_run(Feast.daily(t) if today else Feast.open(Save.d.who, randi()), today)
	if today and run().get("fight", false):  # 人人同一席，中途关掉再来也得算数，不然没法比
		var r := run()
		var e := Feast.lost(r)
		r.fight = false
		r.trace = r.get("trace", "") + "x"
		if e == "":
			_set_run({}, true)
			note = Lang.t("feast.over")
			feast()
			return
		Save.put()  # 台面可能还没下到，等着的时候再刷新，不能又输一桌
		fight(Lang.t("feast.left", Data.add_of(e).name))
		return
	if run().pick:
		pick()
	else:
		fight()


func pick() -> void:
	if m.screen == "result" and m.later(pick):
		return
	# 配料全拿满了，没得挑，直接开打
	if Feast.offers(run()).is_empty():
		run().pick = false
		Save.put()
		fight()
		return
	m.page("pick")
	var view: Vector2 = m.view
	var p: bool = m.port()
	var r := run()
	var table := Feast.table(r)
	var mine := Feast.bag(r.adds)
	_head(
		(
			Lang.t("pick.first")
			if r.n == 0
			else Lang.t("pick.bonus") if r.more > 0 else Lang.t("pick.more", r.n)
		),
		feast
	)
	var first := true
	for i in 3:
		var of := Feast.offers(r)
		if i >= of.size():
			break
		var a: Dictionary = of[i]
		var sz := Vector2(780, 236) if p else Vector2(400, 420)
		var c := (
			Vector2(view.x / 2, 290 + i * 258)
			if p
			else Vector2(view.x / 2 + (i - 1) * 440, maxf(368, (view.y - 70) / 2))
		)
		var b := Button.new()
		b.custom_minimum_size = sz
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(
				k, UI.box(UI.PAPER if k != "hover" else Color.WHITE, 36, 9)
			)
		var have := int(mine.get(a.id, 0))
		b.draw.connect(
			func():
				if p:
					Art.add(b, a.id, Vector2(124, 112), 78)
					UI.text(b, Vector2(236, 106), a.name, 58, UI.INK, -1, 0, 430)
					UI.para(b, Vector2(236, 166), a.tip, 38, Color("7a4a38"), -1, 0, 500)
				else:
					Art.add(b, a.id, Vector2(200, 142), 96)
					UI.text(b, Vector2(200, 308), a.name, 58, UI.INK, 0, 0, 350)
					UI.para(b, Vector2(200, 362), a.tip, 34, Color("7a4a38"), 0, 0, 364)
				if a.max > 1:
					for k in a.max:
						var q := Vector2(sz.x - 42 - k * 34, 40)
						Bits.put(b, "things_pip%d" % (1 if a.max - 1 - k <= have else 2), q, 0.29)
		)
		UI.press(b)
		b.pressed.connect(
			func():
				Snd.play("gift")
				Feast.take(r, a.id)
				Save.put()
				if r.pick:  # 上一桌加了注，还能再挑一样
					pick()
				else:
					fight()
		)
		m.put(b, c)
		m.pop_in(b, 0.08 * i)
		if first:
			m.root.set_meta("main", b)
			first = false
	# 下一桌写在一块木牌上。横屏从左到右一条：我的配料、下一桌、加注
	var y := view.y - 392.0 if p else view.y - 110.0
	var wide := (1480.0 if not mine.is_empty() else 1200.0) if not p else view.x - 60
	var plank := Vector2(wide, 292 if p else 172)
	_draw(
		Vector2(view.x / 2, y + (46 if p else 0)),
		plank,
		func(n: Control): n.draw_style_box(UI.box(UI.WOOD, 36, 7), Rect2(Vector2.ZERO, plank))
	)
	var left := (view.x - wide) / 2
	_next(table, r, Vector2(view.x / 2 if p else left + (640 if not mine.is_empty() else 350), y))
	if not mine.is_empty():
		var at := Vector2(view.x / 2, view.y - 158) if p else Vector2(left + 158, y - 40)
		m.put(UI.label(Lang.t("pick.mine"), 34, SUB), at, m.root, 280)
		_bag(at + Vector2(0, 70), mine, 26 if mine.size() < 11 else 20, view.x - 60 if p else 280.0)


# 下一桌是什么：玩法、对手、场地、他带的配料，还有要不要加注
func _next(table: Dictionary, r: Dictionary, at: Vector2) -> void:
	var foe: String = Data.rival(table.who, r.who)
	var kind := Lang.t("kind." + table.mode)
	var name := kind
	if table.boss:
		name = (
			Lang.t("pick.boss", foe)
			if not table.shadow
			else Lang.t("node.shadow", Data.chars[r.who].name)
		)
	elif table.mode == "duel":
		name = foe
	elif not table.mode in ["wave", "serve"]:
		name = Lang.t("pick.game", [kind, foe])
	if table.mode in ["duel", "boss"]:
		var look: Dictionary = Data.chars[table.who]
		if table.who == r.who:
			look = Data.twin(look)
		var v := _face(table.who, at - Vector2(250, 0), 74, table.hat, 0.0, look)
		if table.shadow:
			v.tint(Color(0.35, 0.28, 0.5))
	else:
		m.art_icon(m.root, table.mode, at - Vector2(250, 0), 74)
	var p: bool = m.port()
	m.put(UI.label(Lang.t("pick.next", name), 44, UI.YOLK), at + Vector2(90, -46), m.root, 480)
	var rule: String = table.o.get("rule", "")
	var place: String = Data.arenas[8 if table.mode == "ring" else table.arena].name
	m.put(
		UI.label(place if rule == "" else Lang.t("pick.rule", [place, Lang.t("rule." + rule)]), 34),
		at + Vector2(90, 5),
		m.root,
		480
	)
	if not table.mode in ["wave", "serve"]:  # 那两样没有对手
		_bag(at + Vector2(90, 54), table.adds)
	var bet := UI.btn(
		Lang.t("pick.bet.on" if r.bet else "pick.bet"),
		34,
		UI.RED if r.bet else UI.PAPER,
		func():
			r.bet = not r.bet
			Save.put()
			pick()
	)
	bet.custom_minimum_size = Vector2(470, 84)
	m.put(bet, at + (Vector2(90, 130) if p else Vector2(582, 0)))


func fight(say := "") -> void:
	var r := run()
	var table := Feast.table(r)
	m.mode = "run"
	var alone: bool = table.mode in ["wave", "serve"]
	(
		m
		. _match(
			[r.who] if alone else [r.who, table.who],
			table.arena,
			{
				ai = table.skill,
				adds = [Feast.bag(r.adds), table.adds],
				hats = [Save.d.hat, table.hat],
				looks = [Save.look(r.who)],
				shadow = table.shadow,
				song = "boss" if table.boss else m.SONG.get(table.mode, ""),
				o = table.o,
				say = say,
			}
		)
	)


# 一桌打完
func done(w: int) -> void:
	var r := run()
	var res: Dictionary = m.last_result
	r.fight = false
	Save.top("adds", r.adds.size())
	r.trace = r.get("trace", "") + ("o" if w == 0 else "x")
	if w == 0:
		# 吃下一桌才算来过
		var t := Save.today()
		if day != "" and Save.d.n.get("last_day", "") != t:
			Save.d.n["last_day"] = t
			Save.add("days")
		if r.bet:
			Save.add("bets")
		Feast.won(r)
		res.best = _best(r.n)
		Save.top("run" if day == "" else "dayrun", r.n)
		res.coin = 6 + r.n
	else:
		res.eaten = Feast.lost(r)
		res.n = r.n
		res.by = m.chars[1] if m.chars.size() > 1 else -1
		if res.eaten == "":
			_set_run({}, day != "")
	if day != "" and r.n == int(Save.d.daily.best):
		Save.d.daily.trace = r.trace
		Save.d.daily.who = r.who
	Save.put()


func _best(n: int) -> bool:
	if day != "":
		var was: int = Save.d.daily.best
		Save.d.daily.best = maxi(was, n)
		return n > was
	var was: int = Save.d.best
	Save.d.best = maxi(was, n)
	return n > was


# ---------------- 对阵亮相 ----------------
func vs(host: Control) -> void:
	var view: Vector2 = m.full
	var p: bool = m.port()
	var off := -Vector2(m.inset.x, m.inset.y)
	var o: Dictionary = m.opt
	for i in 2:
		var ch: Dictionary = m.stage.sim.blobs[i].ch
		var g := Control.new()
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(g)
		g.size = view
		var col: Color = (
			[Color("c9402a"), Color("2f5f7a")][i]
			if m.mode != "duo"
			else [Color("e08a1c"), Color("c9402a")][i]
		)
		var a := PackedVector2Array()
		var s := 90.0
		if p:
			a = (
				PackedVector2Array(
					[
						Vector2(0, view.y),
						Vector2(view.x, view.y),
						Vector2(view.x, view.y / 2 - s),
						Vector2(0, view.y / 2 + s),
					]
				)
				if i == 0
				else PackedVector2Array(
					[
						Vector2.ZERO,
						Vector2(view.x, 0),
						Vector2(view.x, view.y / 2 - s),
						Vector2(0, view.y / 2 + s),
					]
				)
			)
		else:
			a = (
				PackedVector2Array(
					[
						Vector2.ZERO,
						Vector2(view.x / 2 + s, 0),
						Vector2(view.x / 2 - s, view.y),
						Vector2(0, view.y),
					]
				)
				if i == 0
				else PackedVector2Array(
					[
						Vector2(view.x, 0),
						Vector2(view.x / 2 + s, 0),
						Vector2(view.x / 2 - s, view.y),
						Vector2(view.x, view.y),
					]
				)
			)
		g.draw.connect(
			func():
				g.draw_colored_polygon(a, col)
				for k in 12:
					var q := (
						Vector2(view.x * 0.5, view.y * (0.8 if i == 0 else 0.2))
						if p
						else Vector2(view.x * (0.24 if i == 0 else 0.76), view.y * 0.47)
					)
					var an := TAU * k / 12
					var t0 := Vector2.from_angle(an) * 900
					var t1 := Vector2.from_angle(an + 0.2) * 900
					var tri := Geometry2D.intersect_polygons(
						PackedVector2Array([q, q + t0, q + t1]), a
					)
					for t in tri:
						g.draw_colored_polygon(t, Color(1, 1, 1, 0.07))
				g.draw_line(a[2] if p else a[1], a[3] if p else a[2], UI.INK, 26)
				g.draw_line(a[2] if p else a[1], a[3] if p else a[2], UI.PAPER, 12)
		)
		var c := (
			Vector2(view.x * 0.5, view.y * (0.77 if i == 0 else 0.2 if not m.facing() else 0.23))
			if p
			else Vector2(view.x * (0.25 if i == 0 else 0.75), view.y * 0.42)
		)
		var radius := 170.0 if not p else 150.0
		var v: BlobView = BlobView.new().init(ch)
		v.rd = radius * 0.8
		v.set_meta("r", radius)
		g.add_child(v)
		v.position = c
		m._live.append(v)
		v.hat = o.hats[i]
		v.aim = (
			Vector2(0.55 if i == 0 else -0.55, 0) if not p else Vector2(0, -0.4 if i == 0 else 0.4)
		)
		var over: bool = i == 1 and m.facing()
		var half := view.x * 0.42 if not p else view.x - 60
		var nl := UI.label(m.hud.names[i], 92, UI.YOLK if i == m.stage.me else UI.PAPER)
		m.put(nl, c + Vector2(0, radius + 84) * (-1 if over else 1), g, half)
		if over:
			nl.pivot_offset = nl.size / 2
			nl.rotation = PI
			v.rotation = PI
			v.aim = Vector2(0, -0.4)
		if i == 1 and not m.mode in ["duo", "net"]:
			m.put(
				UI.label(
					Lang.t(
						"word.quote",
						Lang.t("vs.shadow") if o.shadow else Lang.t("vs.pal") if o.pal else ch.line
					),
					46,
					SUB
				),
				c + Vector2(0, radius + 164),
				g,
				half
			)
		var bag: Dictionary = o.adds[i]
		if not bag.is_empty():
			var n := Control.new()
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			g.add_child(n)
			n.position = c + Vector2(0, radius + (226 if i == 1 else 164))
			n.draw.connect(
				func():
					var k := 0
					for id in bag:
						Art.add(n, id, Vector2((k - (bag.size() - 1) * 0.5) * 62, 0), 26)
						k += 1
			)
		var from := (
			(Vector2(0, view.y * 0.6) if p else Vector2(-view.x * 0.6, 0)) * (1 if i == 0 else -1)
		)
		g.position = off + from
		var t := g.create_tween()
		t.tween_property(g, "position", off, 0.32).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)
		t.tween_interval(stay() - 0.55)
		var leave := t.tween_property(g, "position", off + from * 1.8, 0.22)
		leave.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var kind: String = o.o.get("mode", "duel")
	var rule: String = Lang.t("rule." + o.o.rule) if o.o.get("rule", "") != "" else ""
	if kind != "duel":  # 不是对打的，得说清楚怎么算赢
		rule = Lang.t("how." + kind)
	if rule != "":
		# 写在牌子上：底下红一半蓝一半，光写字看不清
		var n := UI.note(rule, 50 if not p else 46, view.x - (240 if not p else 40), false)
		var low := 140.0 if kind == "duel" else view.y * 0.5 - 74  # 长的写在底下，别压着名字
		m.put(n, view * 0.5 + off + Vector2(0, low if not p else 156.0), host)
		m.pop_in(n, 0.4)
	var b := UI.label(Lang.t("kind." + kind if kind != "duel" else "vs.vs"), 150, UI.YOLK)
	m.put(b, view * 0.5 + off, host, 0.0 if p else 430.0)
	m.pop_in(b, 0.28)
	var t2 := b.create_tween()
	t2.tween_interval(stay() - 0.23)
	t2.tween_property(b, "scale", Vector2.ONE * 0.01, 0.15)


# 亮相停多久：没见过的玩法多留一会儿，好把规矩看完
func stay() -> float:
	var kind: String = m.opt.o.get("mode", "duel")
	if kind in ["wave", "serve"] or m.opt.o.get("coop", false):
		return 2.2 if Save.d.seen.has("serve" if kind == "serve" else "wave") else 3.2
	return 1.8 if kind == "duel" else 2.4 if Save.d.seen.has(kind) else 3.4


# 没有对手的关：一块大牌子写清楚要干什么
func brief(host: Control) -> void:
	var view: Vector2 = m.full
	var p: bool = m.port()
	var off := -Vector2(m.inset.x, m.inset.y)
	var o: Dictionary = m.opt.o
	var coop: bool = o.get("coop", false)
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(g)
	g.size = view
	var h := 580.0 if not p else 760.0
	var tone: Color = Data.street[m.at.x].cloth if m.mode == "solo" else Color("c9402a")
	g.draw.connect(
		func():
			g.draw_rect(Rect2(Vector2.ZERO, view), Color(0.1, 0.02, 0.04, 0.5))
			g.draw_rect(Rect2(0, view.y / 2 - h / 2 - 16, view.x, h + 32), UI.INK)
			g.draw_rect(Rect2(0, view.y / 2 - h / 2, view.x, h), UI.YOLK)
			g.draw_rect(Rect2(0, view.y / 2 - h / 2 + 14, view.x, h - 28), tone)
			for k in 14:
				g.draw_colored_polygon(
					PackedVector2Array(
						[
							Vector2(k * 200 - 200, view.y / 2 + h / 2 - 14),
							Vector2(k * 200 - 110, view.y / 2 + h / 2 - 14),
							Vector2(k * 200 + 90, view.y / 2 - h / 2 + 14),
							Vector2(k * 200, view.y / 2 - h / 2 + 14)
						]
					),
					Color(1, 1, 1, 0.05)
				)
	)
	var c := view / 2
	if coop and m.facing():  # 面对面坐，两头各写一遍
		m.art_icon(g, o.mode, c, 80)
		for i in 2:
			var half := Control.new()
			half.mouse_filter = Control.MOUSE_FILTER_IGNORE
			g.add_child(half)
			half.position = c
			half.rotation = PI * i
			m.put(UI.label(Lang.t("versus.coop"), 130, UI.YOLK), Vector2(0, 170), half)
			m.put(UI.label(Lang.t("versus.coop.how"), 40), Vector2(0, 284), half)
	else:
		m.art_icon(g, o.mode, c + Vector2(0, -h / 2 + 118), 92)
		m.put(
			UI.label(Lang.t("kind." + o.mode if not coop else "versus.coop"), 150, UI.YOLK),
			c + Vector2(0, -h / 2 + 270),
			g
		)
		m.put(
			UI.note(
				Lang.t("how." + o.mode if not coop else "versus.coop.how"), 50, view.x - 60, false
			),
			c + Vector2(0, -h / 2 + (410 if not p else 428)),
			g
		)
	if m.mode == "solo":
		var level: Dictionary = Data.street[m.at.x].nodes[m.at.y]
		m.put(
			UI.label(
				Lang.t("goal.both", [Data.goal(level.goals[0]), Data.goal(level.goals[1])]),
				42 if not p else 40,
				Color("ffe9b0")
			),
			c + Vector2(0, -h / 2 + (500 if not p else 570)),
			g
		)
	g.position = off + Vector2(view.x, 0)
	var t := g.create_tween()
	t.tween_property(g, "position", off, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(stay() - 0.55)
	var leave := t.tween_property(g, "position", off - Vector2(view.x, 0), 0.22)
	leave.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


# ---------------- 点心谱：八个角色，本事、绝活、花色 ----------------
func book() -> void:
	if m.screen in ["title", "market"]:
		from = m.screen
		see = Save.d.who
	m.page("book")
	tabs(0)
	var view: Vector2 = m.view
	var p: bool = m.port()
	var dy := 104.0 if p else 0.0  # 竖屏多一排页签
	see = clampi(see, 0, 7)
	# 屏幕比书大，就把书摆在当中
	var off := Vector2(view.x - (900 if p else 1700), 0 if p else view.y - 900)
	off = off.max(Vector2.ZERO) * 0.5
	var edge := view.x - off.x
	var own := Save.has_char(see)
	var ch: Dictionary = Save.look(see)
	for i in 8:  # 左边（竖屏在上面）八张脸
		var ok := Save.has_char(i)
		var b := Button.new()
		b.set_meta("lane", "who")
		b.custom_minimum_size = Vector2(168, 158) if not p else Vector2(196, 158)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(
				k,
				UI.box(
					UI.YOLK if i == see else UI.PAPER if ok else Color("6b3a2c"),
					30,
					6,
					Vector2.ZERO
				)
			)
		b.draw.connect(
			func():
				if not ok:
					var at := range(8).filter(func(q: int): return Data.street[q].who == i)
					var tone := Color("a57a64") if i != see else UI.INK
					UI.text(b, Vector2(b.size.x / 2, 92), "?", 78, tone, 0, 0)
					UI.text(
						b,
						Vector2(b.size.x / 2, 136),
						Lang.t("book.stall", at[0] + 1),
						28,
						tone.lightened(0.15) if i != see else tone,
						0,
						0,
						b.size.x - 24
					)
				elif i == Save.d.who:
					UI.text(b, Vector2(b.size.x / 2, 138), Lang.t("book.using"), 26, UI.INK, 0, 0)
		)
		UI.press(b)
		b.pressed.connect(
			func():
				see = i
				Snd.play("eat")
				book()
		)
		m.put(
			b,
			(
				off + Vector2(120 + (i % 2) * 182, 236 + (i / 2) * 172)
				if not p
				else Vector2(view.x / 2 + (i % 4 - 1.5) * 210, 246 + dy + (i / 4) * 172)
			)
		)
		if ok:
			m._portrait(
				b,
				i,
				b.custom_minimum_size * 0.5 + Vector2(0, 2 if i != Save.d.who else -20),
				46 if i != Save.d.who else 40
			)
		if i == see:
			m.root.set_meta("main", b)
	var c := off + Vector2(612, 370) if not p else Vector2(off.x + 236, 760 + dy)
	var radius := 118.0
	_draw(
		c + Vector2(0, 12),
		Vector2(radius * 3.2, radius * 3.2),
		func(n: Control): m._basket(n, radius * 1.42, true, false)
	)
	var big := _face(see, c, radius * 0.92, Save.d.hat if own else "")
	if not own:
		big.tint(Color(0.13, 0.06, 0.08))
	var x := off.x + (860 if not p else 440)
	var y := off.y + 190.0 if not p else 590.0 + dy
	var info := _draw(
		Vector2.ZERO,
		Vector2.ZERO,
		func(n: Control):
			if not own:
				var s := 0
				for k in 8:
					if Data.street[k].who == see:
						s = k
				UI.text(n, Vector2(x, y + 60), Lang.t("word.unknown"), 76, UI.YOLK, -1)
				UI.text(
					n,
					Vector2(x, y + 130),
					Lang.t("book.owner", Data.street[s].name),
					44,
					UI.PAPER,
					-1
				)
				UI.text(
					n, Vector2(x, y + 190), Lang.t("book.how"), 38, SUB, -1, 0.28, edge - x - 30
				)
				return
			var nz := UI.fit(ch.name, 76, edge - x - 40)
			var nw := UI.wide(ch.name, nz)
			UI.text(n, Vector2(x, y + 60), ch.name, nz, UI.YOLK, -1)
			var beside: bool = edge - x - nw - 60 > UI.wide(ch.fill, 36) * 0.8
			UI.text(
				n,
				Vector2(x + 26 + nw, y + 58) if beside else Vector2(x, y - 14),
				ch.fill,
				36,
				SUB,
				-1,
				0.28,
				edge - x - nw - 60 if beside else edge - x - 40
			)
			var tz := 36 if not p else 32
			var two := UI.lines(ch.tip, tz, edge - x - 30).size() > 1
			UI.para(
				n,
				Vector2(x, y + (116 if not two else 115)),
				ch.tip,
				tz,
				UI.PAPER,
				-1,
				0.28,
				edge - x - 30
			)
			var bars := [
				[Lang.t("book.skin"), clampf((ch.limit - 145) / 42, 0.1, 1)],
				[Lang.t("book.speed"), clampf((ch.speed - 0.75) / 0.48, 0.1, 1)],
				[
					Lang.t("book.power"),
					{splash = 1.0, triple = 0.78, snow = 0.8, bounce = 0.66}.get(ch.shot, 0.6),
				],
			]
			for k in 3:
				var q := Vector2(x, y + (172 if not two else 190) + k * 50)
				UI.text(n, q, bars[k][0], 34, SUB, -1, 0.28, 84)
				UI.gauge(n, Rect2(q + Vector2(92, -26), Vector2(308, 28)), bars[k][1])
	)
	info.position = Vector2.ZERO
	if own:  # 他的炮长什么样
		var card := Vector2(236, 142) if not p else Vector2(420, 190)
		var spot := Vector2(x + 556, y + 214) if not p else Vector2(view.x / 2, 1404 + dy)
		_draw(
			spot,
			card,
			func(n: Control): n.draw_style_box(UI.box(UI.PAPER, 30, 6), Rect2(Vector2.ZERO, card))
		)
		var pic := _draw(
			spot,
			card,
			func(n: Control):
				var k := 1.1 if not p else 1.6
				var far := 0.25 if see in ShotsArt.TAILS else 0.12 if see == 1 else 0.0
				var at := card * 0.5 + Vector2(card.x * far, 0)
				if see in ShotsArt.TAILS:
					Bits.put(n, "shots_tail%d" % see, at, k)
				Bits.put(n, "shots_%d" % see, at, k if see != 3 else k * 1.3)
		)
		Bits.use(pic)
	if own:  # 重看他的那段故事
		var tale := (
			("join6" if int(Save.d.wear[0]) == 4 else "open")
			if see == 0
			else "end" if see == 7 else ""
		)
		if tale == "":
			for q in 7:
				if Data.street[q].who == see:
					tale = "join%d" % q
		m.put(
			UI.icon("tale", 88, func(): m.story.play(tale, book, true)),
			c + Vector2(-radius, radius) * 1.12
		)
		var uy := y + 372 if not p else 1010.0 + dy
		var ux := x if not p else off.x + 60
		_draw(
			Vector2.ZERO,
			Vector2.ZERO,
			func(n: Control):
				n.draw_style_box(
					UI.box(Color("8f2417"), 26, 5), Rect2(ux - 20, uy - 58, edge - ux - 30, 118)
				)
				UI.text(n, Vector2(ux + 10, uy - 6), Lang.t("ult.name", ch.ult), 44, UI.YOLK, -1)
				UI.text(
					n, Vector2(ux + 10, uy + 40), ch.ultt, 34, UI.PAPER, -1, 0.28, edge - ux - 70
				)
		)
		var sy := uy + 150
		var skins: Array = Data.skins[see]
		var n := 0
		for k in skins.size():
			if k < 4 or Save.own_skin(see, k):
				n += 1
		var u := minf(172, (edge - ux - 40) / n)
		for k in n:  # 花色
			var q: Array = skins[k]
			var has := Save.own_skin(see, k)
			var on: bool = int(Save.d.wear[see]) == k
			var b := Button.new()
			b.custom_minimum_size = Vector2(u - 12, 164)
			for z in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(
					z, UI.box(UI.YOLK if on else UI.PAPER, 26, 5, Vector2.ZERO)
				)
			var worn := Data.look(see, k)
			b.draw.connect(
				func():
					var o := Vector2(b.size.x / 2, 50)
					Art.bun(b, o, 33, worn.skin, false)
					Bits.put(b, "things_bun", o + Vector2(0, 5), 0.25, worn.fillc)
					UI.text(
						b,
						Vector2(b.size.x / 2, 112),
						Lang.t("flavor.%d.%d" % [see, k]),
						30,
						UI.INK,
						0,
						0,
						b.size.x - 10
					)
					if not has:
						UI.coin(b, Vector2(b.size.x / 2 - 30, 133), 12)
						UI.text(
							b,
							Vector2(b.size.x / 2 - 10, 144),
							str(q[3]),
							28,
							Color("a34a1c") if Save.d.coin >= q[3] else Color("a08a7a"),
							-1,
							0
						)
			)
			UI.press(b)
			b.pressed.connect(_skin.bind(see, k))
			m.put(b, Vector2(ux + u * (k + 0.5) - 16, sy + 20))
	var by := off.y + 732.0 if not p else view.y - 100.0
	var use := UI.btn(
		Lang.t("book.use" if Save.d.who != see else "book.used"),
		50,
		UI.YOLK if Save.d.who != see else UI.LEAF,
		func():
			Save.d.who = see
			Save.put()
			Snd.play("gift")
			book()
	)
	use.custom_minimum_size = Vector2(280, 112)
	if own:
		m.put(use, Vector2(c.x if not p else view.x / 2, by))


func _back() -> void:
	if from == "market":
		m.market()
	else:
		m.title(true)


# 换花色；没有的先买
func _skin(who: int, k: int) -> void:
	if not Save.own_skin(who, k):
		var price := Data.price(who, k)
		if Save.d.coin < price:
			Snd.play("empty")
			m.toast("", Lang.t("book.short", price - Save.d.coin))
			return
		Save.d.coin -= price
		var l: Array = Save.d.skins.get(who, [])
		l.append(k)
		Save.d.skins[who] = l
		Snd.play("coin")
	Save.d.wear[who] = k
	Save.put()
	Snd.play("gift")
	book()
	m.gifts()


# ---------------- 行头 ----------------
func closet() -> void:
	if m.screen != "closet":
		look = ""
	m.page("closet")
	tabs(1)
	var view: Vector2 = m.view
	var p: bool = m.port()
	if look == "":
		look = Save.d.hat
	var cols := 6
	var cw := minf(150, (view.x - 30) / cols) if p else 138.0
	var side := cw - 14
	# 横屏：左边一个人、右边一柜子，两样合起来摆在当中
	var x0 := view.x / 2 - (cw * (cols - 1) * 0.5 if p else 88.0)
	var top := maxf(view.y * 0.27, 470)
	var y0 := maxf(view.y * 0.54, top + 440) if p else 236.0 + maxf(0, view.y - 900) * 0.4
	var list := [""]
	for f in Data.feats:
		list.append(f.hat)
	for i in list.size():
		var id: String = list[i]
		var own: bool = id == "" or Save.d.hats.has(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(side, side)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(
				k,
				UI.box(
					(UI.YOLK if id == Save.d.hat else UI.PAPER) if own else Color("6b3a2c"),
					30,
					6,
					Vector2.ZERO
				)
			)
		var h := Node2D.new()
		h.position = Vector2(side * 0.5, side * 0.63)
		b.add_child(h)
		h.draw.connect(
			func():
				if not own:
					var e: Dictionary = Data.feats[i - 1]
					var v := mini(Save.num(e.key), e.need)
					if Feats.hidden(e.hat):
						UI.text(h, Vector2(0, 6), "?", 58, Color("c49a80"), 0, 0)
					else:
						Art.ghost(h, e.hat, Vector2(0, -side * 0.2), side * 0.6)
					if e.need > 1:
						UI.gauge(h, Rect2(-42, side * 0.12, 84, 18), float(v) / e.need)
					return
		)
		if own:  # 自己的角色戴给你看
			var v := BlobView.new().init(Save.look(Save.d.who))
			v.hat = id
			v.rd = side * 0.235
			v.aim = Vector2(0, 0.3)
			b.add_child(v)
			v.position = Vector2(side * 0.5, side * 0.62)
			v.animate(0, v.rd)
		UI.press(b)
		b.pressed.connect(_try_hat.bind(id, own))
		m.put(b, Vector2(x0 + cw * (i % cols), y0 + cw * (i / cols)))
		if id == Save.d.hat:
			m.root.set_meta("main", b)
	var c := Vector2(view.x / 2, top) if p else Vector2(view.x / 2 - 450, y0 + 170)
	var radius := 130.0
	var see: bool = look == "" or Save.d.hats.has(look)
	_draw(
		c + Vector2(0, 14),
		Vector2(radius * 3.2, radius * 3.2),
		func(n: Control): m._basket(n, radius * 1.42, true, false)
	)
	_face(Save.d.who, c, radius * 0.86, look if see or not Feats.hidden(look) else Save.d.hat)
	var f := {}
	for e in Data.feats:
		if e.hat == look:
			f = e
	var name: String = (
		Lang.t("hat.none") if f.is_empty() else f.name if see else Lang.t("hat.locked")
	)
	var tip: String = (
		""
		if f.is_empty()
		else (
			""
			if see
			else (
				Feats.hint_of(look)
				if Feats.hidden(look)
				else (
					Lang.t("hat.progress", [f.tip, mini(Save.num(f.key), f.need), f.need])
					if f.need > 1
					else f.tip
				)
			)
		)
	)
	m.put(UI.label(name, 54, UI.YOLK if see else UI.PAPER), c + Vector2(0, radius * 1.42 + 62))
	if tip != "":
		m.put(
			UI.label(tip, 38, SUB),
			c + Vector2(0, radius * 1.42 + 122),
			m.root,
			560.0 if not p else 0.0
		)


func _try_hat(id: String, own: bool) -> void:
	look = id
	if own:
		Save.d.hat = id
		Save.put()
		Snd.play("eat")
	closet()


# ---------------- 设置 ----------------
# 设置那一栏多宽。手机横着时多一排摇杆，要宽些才写得下
func _span(w: float) -> float:
	if w <= 940:
		return minf(860, w - 30)
	return clampf(w - 60, 900, 1200) if DisplayServer.is_touchscreen_available() else 900.0


# 几个开关，标题页和暂停时共用。返回占了多高
func knobs(c: Vector2, w: float) -> float:
	var knob := []
	var touch := DisplayServer.is_touchscreen_available()
	var set_music := func(v: float):
		Save.d.mvol = v
		Save.d.music = v > 0
		Save.put()
		Snd.refresh()
	knob.append(UI.steps(Lang.t("set.music"), 42, Save.d.mvol if Save.d.music else 0.0, set_music))
	var set_sound := func(v: float):
		Save.d.svol = v
		Save.d.sfx = v > 0
		Save.put()
		Snd.play("hit")
	knob.append(UI.steps(Lang.t("set.sfx"), 42, Save.d.svol if Save.d.sfx else 0.0, set_sound))
	var set_shake := func(o: bool):
		Save.d.shake = o
		Save.put()
	knob.append(UI.toggle(Lang.t("set.shake"), 42, Save.d.shake, set_shake))
	var set_fps := func(o: bool):
		Save.d.fps = o
		Save.put()
		m.meter()
	knob.append(UI.toggle(Lang.t("set.fps"), 42, Save.d.fps, set_fps))
	if touch or Input.get_connected_joypads().size():
		var set_buzz := func(o: bool):
			Save.d.buzz = o
			Save.put()
			if o:
				Input.vibrate_handheld(60, 0.7)
		knob.append(UI.toggle(Lang.t("set.buzz"), 42, Save.d.buzz, set_buzz))
	if touch:
		var set_swap := func(o: bool):
			Save.d.swap = o
			Save.put()
			m.ctl.swap = o
		knob.append(UI.toggle(Lang.t("set.swap"), 42, Save.d.swap, set_swap))
	var cols := 2 if w > 860 else 1
	var pair := w > 940  # 几选一的那两条并不并排
	var wide := _span(w)
	var never := func(_i: int): return false
	var set_pic := func(i: int):
		Save.d.pic = i
		Save.put()
		m.apply_pic()
	var set_stick := func(i: int):
		Save.d.stick = i
		Save.put()
		m.ctl.stick_mode = i
		if i != Controls.FIXED:
			m.toast("", Lang.t("set.stick.%s.how" % ("here" if i == Controls.HERE else "follow")))
		elif m.paused:
			m.toast("", Lang.t("set.stick.fixed.how"))
		else:  # 钉在哪，自己摆
			place()
	var words := func(k: String, ids: Array) -> Array:
		return ids.map(func(id: String): return Lang.t("set.%s.%s" % [k, id]))
	# 两组几选一：横屏并排，竖屏各占一行
	var trio := []
	var pics: Array = words.call("pic", ["low", "mid", "high"])
	var side := wide * 0.5 - 20 if cols == 2 else 430.0
	var half := side if pair and touch else wide
	trio.append(UI.pick(Lang.t("set.pic"), 42, half, pics, Save.d.pic, never, set_pic, 158.0))
	if touch:
		var ways: Array = words.call("stick", ["fixed", "here", "follow"])
		trio.append(
			UI.pick(Lang.t("set.stick"), 42, half, ways, Save.d.stick, never, set_stick, 158.0)
		)
	var top := ceili(knob.size() / float(cols))
	var rows := top + (1 if pair else trio.size()) + 1
	var gap := 90.0 if pair else 104.0
	var spot := func(i: int, row: int, n: int) -> Vector2:
		return c + Vector2((i % n - (n - 1) * 0.5) * (side + 40), (row - (rows - 1) * 0.5) * gap)
	for i in knob.size():
		knob[i].custom_minimum_size.x = side
		m.put(knob[i], spot.call(i, i / cols, cols))
	for i in trio.size():
		m.put(trio[i], spot.call(i, top + (0 if pair else i), trio.size() if pair else 1))
	var hz: float = m.screen_hz()
	var caps: Array = m.CAPS
	var end := c + Vector2(0, (rows - 1) * 0.5 * gap)
	m.put(
		UI.pick(
			Lang.t("set.cap"),
			42,
			wide,
			caps.map(func(n: int): return str(n) if n else Lang.t("set.cap.auto")),
			maxi(0, caps.find(int(Save.d.cap))),
			func(i: int): return caps[i] > hz * 1.05,
			func(i: int): m.cap_to(caps[i])
		),
		end
	)
	m.put(UI.label(Lang.t("set.cap.top", roundi(hz)), 28, SUB), end + Vector2(0, 64))
	return rows * gap + 40


# 摇杆钉在哪：在真会出现的地方拖着摆，横屏竖屏各记各的
func place() -> void:
	m.page("place")
	var view: Vector2 = m.view
	var p: bool = m.port()
	_head(Lang.t("place.title"), options)
	var how := UI.label(Lang.t("place.how"), 42, SUB)
	m.put(how, Vector2(view.x / 2, view.y * 0.2), m.root, view.x - 40)
	var pad := Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.root.add_child(pad)
	m.root.move_child(pad, 0)
	var k := 2 if p else 0
	var full: Vector2 = m.full
	m.ctl.duo = false
	m.ctl.spot = Save.d.spot
	pad.draw.connect(
		func():
			var at: Vector2 = m.ctl.home(0) - pad.global_position
			pad.draw_circle(at, m.ctl.ring, Color(1, 1, 1, 0.3), true, -1, true)
			pad.draw_arc(at, m.ctl.ring, 0, TAU, 64, Color(1, 1, 1, 0.8), 5, true)
			pad.draw_circle(at, m.ctl.ring * 0.44, Color(1, 1, 1, 0.9), true, -1, true)
	)
	pad.gui_input.connect(
		func(e: InputEvent):
			if e is InputEventMouseButton and not e.pressed:
				Save.put()
				return
			if e is InputEventMouseMotion and not e.button_mask & MOUSE_BUTTON_MASK_LEFT:
				return
			if not e is InputEventMouse:
				return
			var at: Vector2 = pad.global_position + e.position
			if m.ctl.swap:
				at.x = full.x - at.x
			var edge: float = m.ctl.ring + 12.0
			# 对调后横着是从右边量的，留边也看右边
			var rim: float = m.inset.z if m.ctl.swap else m.inset.x
			at.x = clampf(at.x, edge + rim, full.x * 0.5 - edge)
			at.y = clampf(at.y, full.y * 0.4, full.y - edge - m.inset.w)
			Save.d.spot[k] = at.x / full.x
			Save.d.spot[k + 1] = at.y / full.y
			pad.queue_redraw()
	)
	var again := UI.btn(
		Lang.t("place.reset"),
		46,
		UI.PAPER,
		func():
			for i in [k, k + 1]:
				Save.d.spot[i] = Controls.SPOT[i]
			Save.put()
			pad.queue_redraw()
	)
	var done := UI.btn(Lang.t("place.done"), 46, UI.YOLK, options)
	# 两个键躲开能摆的那半边，免得盖住摇杆
	var y := view.y * (0.29 if p else 0.36)
	var x := view.x * (0.5 if p else 0.25 if m.ctl.swap else 0.75)
	for a in [[again, -150], [done, 150]]:
		a[0].custom_minimum_size = Vector2(270, 104)
		m.put(a[0], Vector2(x + a[1], y))
	m.root.set_meta("main", done)


func options() -> void:
	m.page("options")
	_head(Lang.t("set.title"), func(): m.title(true))
	var view: Vector2 = m.view
	var p: bool = m.port()
	var c0 := view.y * 0.47 if p else view.y * 0.5 + 33
	var h := knobs(Vector2(view.x / 2, c0), view.x)
	var y := c0 + h * 0.5 + (84 if not p else 110)
	var choose := func(i: int):
		m.speak(Lang.codes[i])
		options()
	var tongue := UI.pick(
		"语言 Language",
		42,
		_span(view.x),
		Array(Lang.codes).map(func(k: String): return Lang.rows["lang.name"][Lang.codes.find(k)]),
		Lang.now,
		func(_i: int): return false,
		choose,
		330.0
	)
	m.put(tongue, Vector2(view.x / 2, c0 - h * 0.5 - 34))
	m.root.set_meta("main", tongue)  # 一进来停在头一项，别停在“返回”上
	var c := UI.btn(Lang.t("set.move"), 46, UI.PAPER, move)
	var b := UI.btn(
		Lang.t("set.wipe" if sure == 0 else "set.wipe.sure"),
		46,
		UI.PAPER if sure == 0 else UI.RED,
		func():
			if sure == 0:
				sure = 1
			else:
				sure = 0
				Save.wipe()
				m.at = Vector2i.ZERO
				look = ""
				m.toast("", Lang.t("set.wiped"))
			options()
	)
	for k in 2:
		var d: Button = [c, b][k]
		d.custom_minimum_size = Vector2(400 if p else 330, 104)
		m.put(d, Vector2(view.x / 2 + (k - 0.5) * (d.custom_minimum_size.x + 18), y))


# ---------------- 存档搬家：换手机、换浏览器，进度带着走 ----------------
func move() -> void:
	m.page("move")
	_head(
		Lang.t("set.move"),
		func():
			code = ""
			options()
	)
	var view: Vector2 = m.view
	var p: bool = m.port()
	var y := view.y * (0.3 if not p else 0.26)
	if code != "":
		var o := Save.peek(code)
		var from := "move.last" if code == Save.d.was else "move.theirs"
		m.put(
			UI.label(Lang.t(from, [o.stars, o.feats, o.coin]), 42 if not p else 36),
			Vector2(view.x / 2, y)
		)
		var mine := Save.peek(Save.pack())  # 开着后厨时，手里的是草稿，得报真的那份
		m.put(
			UI.label(
				Lang.t("move.mine", [mine.stars, mine.feats, mine.coin]), 42 if not p else 36, SUB
			),
			Vector2(view.x / 2, y + 80)
		)
		if Save.any():
			m.put(UI.label(Lang.t("move.warn"), 38, UI.YOLK), Vector2(view.x / 2, y + 190))
		var no := UI.btn(
			Lang.t("move.no"),
			52,
			UI.PAPER,
			func():
				code = ""
				move()
		)
		var yes := UI.btn(
			Lang.t("move.yes"),
			52,
			UI.YOLK,
			func():
				Save.unpack(code)
				code = ""
				m.at = Save.at()
				look = ""
				m.apply_all()
				m.toast("", Lang.t("move.done"))
				m.title()
		)
		for q in [[no, -1], [yes, 1]]:
			q[0].custom_minimum_size = Vector2(300, 122)
			m.put(q[0], Vector2(view.x / 2 + q[1] * 170, y + 330))
		m.root.set_meta("main", no)
		return
	var how := Lang.t("move.cloud" if Save.cloud else "move.how")
	m.put(UI.label(how, 42 if not p else 38, SUB), Vector2(view.x / 2, y))
	var web := OS.has_feature("web")
	var a := UI.btn(Lang.t("move.copy"), 50, UI.YOLK, func(): pass)
	var f := UI.btn(Lang.t("move.file"), 50, UI.YOLK, func(): pass)
	var b := UI.btn(Lang.t("move.paste"), 50, UI.PAPER, func(): pass)
	var c := UI.btn(
		Lang.t("move.was"),
		50,
		UI.PAPER,
		func():
			code = Save.d.was
			move()
	)
	# 手机版、电脑版的存档本来就是个文件，不会被浏览器清掉，不用再存一个。
	# 嵌在别人页面里时，浏览器多半不让下载
	var all := [a, f, b, c]
	if not web or not JavaScriptBridge.eval("self===top"):
		all.erase(f)
	if Save.peek(Save.d.was).is_empty():
		all.erase(c)
	for k in all.size():
		all[k].custom_minimum_size = Vector2(460, 122)
		var at := Vector2(view.x / 2, y + 190 + k * 146)
		if not p:
			var last: bool = k == all.size() - 1 and k % 2 == 0
			at = Vector2(view.x / 2 + (0 if last else k % 2 * 500 - 250), y + 180 + k / 2 * 146)
		m.put(all[k], at)
	m.root.set_meta("main", a)
	if web and not Save.cloud:
		var firm := int(JavaScriptBridge.eval("window.burstFirm||0"))
		m.put(
			UI.label(
				Lang.t(
					["move.loose", "move.firm", "move.ios"][firm] if not Save.loose else "move.none"
				),
				34,
				Color("c49a80") if not Save.loose else UI.YOLK
			),
			Vector2(view.x / 2, view.y - (70 if not p else 110))
		)
	a.pressed.connect(
		func():
			var s := Save.pack()
			var ok: bool = await _copy(s)
			_hold()
			if ok and is_instance_valid(a):
				a.text = Lang.t("word.copied")
			if not ok and m.screen == "move":
				await _ask(s)
	)
	f.pressed.connect(
		func():
			var n := Lang.t("move.name", [Save.today()]) + ".txt"
			JavaScriptBridge.eval(
				"burstFile(%s,%s)" % [JSON.stringify(n), JSON.stringify(Save.pack())]
			)
			while m.screen == "move" and not JavaScriptBridge.eval("window.burstSaved||0"):
				await m.get_tree().create_timer(0.15).timeout
			if int(JavaScriptBridge.eval("window.burstSaved||0")) != 1:
				return
			_hold()
			if is_instance_valid(f):
				f.text = Lang.t("move.filed")
	)
	b.pressed.connect(
		func():
			var s: String = await _paste()
			if m.screen != "move" or s == "":
				return
			if Save.peek(s).is_empty():
				Snd.play("empty")
				m.toast("", Lang.t("move.bad"))
				return
			code = s
			move()
	)


# 备份过了：记下来，顺便再请浏览器别清掉
func _hold() -> void:
	Save.kept()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("burstHold()")


func _copy(s: String) -> bool:
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(s)
		return true
	JavaScriptBridge.eval("burstCopy(%s)" % JSON.stringify(s))
	await m.get_tree().create_timer(0.35).timeout
	return bool(JavaScriptBridge.eval("!!window.burstCopied"))


# 网页上弹个框让人贴；手机和电脑版直接读剪贴板
func _paste() -> String:
	if not OS.has_feature("web"):
		return DisplayServer.clipboard_get()
	return await _ask("")


func _ask(s: String) -> String:
	JavaScriptBridge.eval("burstAsk(%s)" % JSON.stringify(s))
	m.ctl.let_go()  # 用键盘按开的话，松手那一下在弹框里，游戏听不见
	while m.screen == "move" and int(JavaScriptBridge.eval("window.burstAsking?1:0")) == 1:
		await m.get_tree().create_timer(0.15).timeout
	if m.screen != "move":
		JavaScriptBridge.eval("window.burstShut&&burstShut()")
		return ""
	return str(JavaScriptBridge.eval("window.burstAnswer||''"))

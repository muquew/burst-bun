class_name Versus
extends RefCounted

# 切磋页：玩法、对手、点心、场地各占一页，上面四个签来回翻，每个签底下写着现在选的是什么。
# 右下角随时能开打，不用一页页翻完。

const TABS := ["mode", "rival", "bun", "table"]
const ORDER := [0, 6, 1, 3, 4, 5, 2]  # 玩法摆出来的先后，数字是 main.DUO 里的第几个
const NET := 9  # 联机
const SUB := Color("ffd9a0")
const SOFT := Color("7a4a38")

var m: Node
var pg: Pages
var tab := 0
var bump := -1  # 刚给谁换了点心，就让谁蹦一下


func _init(main: Node) -> void:
	m = main
	pg = main.pages


func show() -> void:
	m.page("versus")
	var view: Vector2 = m.view
	var p: bool = m.port()
	m.put(UI.icon("back", 92, func(): m.title(true)), Vector2(80, 80))
	var right: float = m.corner()
	if p:
		m.put(UI.label(Lang.t("title.versus"), 76, UI.YOLK), Vector2(view.x / 2, 86))
	var w := 206.0 if p else minf(290, (right - 176) / 4)
	var mid := view.x / 2 if p else minf(view.x / 2, right - w * 2 - 18)
	for i in 4:
		_tab(
			i, Vector2(mid + (i - 1.5) * (w + (8 if p else 12)), 216 if p else 80), Vector2(w, 116)
		)
	var at := Vector2(40, 298) if p else Vector2(60, 166)
	var tip := _tip()
	var foot := 186.0 if not p else 340.0 if tip != "" else 220.0
	var room := Rect2(at, Vector2(view.x - at.x * 2, view.y - at.y - foot))
	[_modes, _rivals, _buns, _tables][tab].call(room)
	if tip != "":
		var l := UI.label(tip, 36, SUB)
		if p:
			m.put(l, Vector2(view.x / 2, view.y - 258), m.root, view.x - 80)
		else:
			m.put(l, Vector2((view.x - 400) / 2, view.y - 98), m.root, view.x - 500)
	var go := UI.btn(Lang.t("market.fight"), 72, UI.YOLK, m._go_duo)
	go.custom_minimum_size = Vector2(460 if p else 360, 136)
	m.put(go, Vector2(view.x / 2 if p else view.x - 220, view.y - (112 if p else 98)))
	m.root.set_meta("main", go)
	bump = -1


func _pick(k: String, v: Variant) -> void:
	Save.d[k] = v
	Save.put()
	show()


func _friend() -> bool:
	return Save.d.versus == 0


func _coop() -> bool:
	return m.DUO[Save.d.duo] == "coop"


# 锅里那关只在锅上打，别处没有盖子
func _pot() -> bool:
	return m.DUO[Save.d.duo] == "ring"


func _tab(i: int, c: Vector2, sz: Vector2) -> void:
	var now: String
	match i:
		0:
			now = Lang.t("versus." + m.DUO[Save.d.duo])
		1:
			now = Lang.t("versus.%d" % Save.d.versus)
		2:
			now = ""  # 画两张脸，比写两个名字好认
		3:
			now = (
				Lang.t("arena.pot")
				if _pot()
				else Lang.t("arena.any") if Save.d.arena < 0 else Data.arenas[Save.d.arena].name
			)
	var k: String = "mate" if i == 1 and _coop() else TABS[i]
	var name := Lang.t("versus.tab." + k)
	var on := i == tab
	var draw := func(b: Button):
		var x := sz.x / 2
		UI.text(b, Vector2(x, 44), name, 32, SOFT if not on else UI.INK, 0, 0, sz.x - 30)
		UI.text(b, Vector2(x, 88), now, 42, UI.INK, 0, 0, sz.x - 26)
	var b := _card(TABS[i], c, sz, on, func(): _turn(i), draw)
	b.set_meta("tab", on)
	if i == 2:
		for q in 2:
			_mini(b, _skin(q), Vector2(sz.x / 2 + (q * 2 - 1) * 34, 73), 23)


# 第 i 个人现在长什么样。两边选了同一种，第二个换个颜色，和对局里一样
func _skin(i: int) -> Dictionary:
	var l := Save.look(Save.d["p%d" % (i + 1)])
	return Data.twin(l) if i == 1 and Save.d.p1 == Save.d.p2 else l


# 不会动的小脸
func _mini(b: Control, skin: Dictionary, at: Vector2, r: float) -> void:
	var v := BlobView.new().init(skin)
	v.rd = r
	v.aim = Vector2(0, 0.3)
	b.add_child(v)
	v.position = at
	v.animate(0, r)


func _turn(i: int) -> void:
	tab = i
	show()


# 一张能点的卡片，里面画什么由 draw 说了算
# id 是给测试认按钮用的
func _card(id: String, c: Vector2, sz: Vector2, on: bool, tap: Callable, draw: Callable) -> Button:
	var b := UI.btn("", 30, UI.YOLK if on else UI.PAPER, tap)
	b.set_meta("k", id)
	b.custom_minimum_size = sz
	Bits.use(b)
	b.draw.connect(draw.bind(b))
	m.put(b, c)
	return b


# 把一块地方分成 cols 列、rows 行，返回第 k 格的中心
func _cell(room: Rect2, k: int, cols: int, sz: Vector2, gap: float, n: int) -> Vector2:
	var rows := ceili(float(n) / cols)
	var row := k / cols
	var here := cols if row < rows - 1 else n - cols * (rows - 1)
	return (
		room.get_center()
		+ Vector2(
			(k % cols - (here - 1) * 0.5) * (sz.x + gap), (row - (rows - 1) * 0.5) * (sz.y + gap)
		)
	)


# 长条的卡片图在左、字在右；方一点的，说明写在图和名字底下，用得上整张卡的宽
func _line(b: Button, sz: Vector2, art: String, name: String, note: String) -> void:
	if sz.x < sz.y * 3:
		Bits.put(b, "things_node_" + art, Vector2(74, 72), 0.8)
		UI.text(b, Vector2(140, 88), name, 50, UI.INK, -1, 0, sz.x - 170)
		var z := 30 if UI.lines(note, 30, sz.x - 60).size() < 3 else 26
		UI.para(b, Vector2(32, (sz.y + 134) * 0.5 - (30 - z)), note, z, SOFT, -1, 0, sz.x - 60)
		return
	var r := minf(sz.y * 0.34, 64)
	Bits.put(b, "things_node_" + art, Vector2(r + 34, sz.y / 2 - 4), r / 62)
	var x := r * 2 + 62
	var room := sz.x - x - 24
	if sz.y < 150:  # 矮的一行，名字在左、玩法在右
		UI.text(b, Vector2(x, sz.y * 0.5 + 14), name, 50, UI.INK, -1, 0, 236)
		UI.para(b, Vector2(x + 254, sz.y * 0.5 + 7), note, 30, SOFT, -1, 0, room - 254)
		return
	var two := 14 if UI.lines(note, 32, room).size() > 1 else 0
	UI.text(b, Vector2(x, sz.y * 0.5 - 12 - two), name, 50, UI.INK, -1, 0, room)
	UI.para(b, Vector2(x, sz.y * 0.5 + (34 if two else 40)), note, 32, SOFT, -1, 0, room)


func _modes(room: Rect2) -> void:
	var p: bool = m.port()
	var cols := 1 if p else 4
	var gap := 18.0 if not p else 14.0
	var n := ORDER.size()
	var rows := ceili(float(n) / cols)
	var wide := (room.size.x - gap * (cols - 1)) / cols
	# 平板上一格窄，玩法要折三四行，就高一点
	var tall := 240.0 if p or wide > 460 else 300.0
	var sz := Vector2(wide, minf((room.size.y - gap * (rows - 1)) / rows, tall))
	for i in n:
		var k: int = ORDER[i]
		var id: String = m.DUO[k]
		var how := Lang.t(("versus.%s.how" if id in ["duel", "ball", "coop"] else "how.%s") % id)
		_card(
			id,
			_cell(room, i, cols, sz, gap, n),
			sz,
			Save.d.duo == k,
			_pick.bind("duo", k),
			func(b: Button): _line(b, sz, id, Lang.t("versus." + id), how)
		)


func _rivals(room: Rect2) -> void:
	var p: bool = m.port()
	var fingers: bool = m.ctl.by_hand and _friend()
	if fingers:  # 和朋友挤一块屏幕：一根手指连走带打，还是一手走一手打
		room.size.y -= 120
		var h := UI.btn(
			Lang.t("versus.two" if Save.d.two else "versus.one"),
			42,
			UI.LEAF if Save.d.two else UI.PAPER,
			func(): _pick("two", not Save.d.two)
		)
		h.custom_minimum_size = Vector2(460, 96)
		m.put(h, Vector2(room.get_center().x, room.end.y + 66))
	var l := [0, 1, 2, 3, 4]
	if Net.can(m.host):  # 联机挨着“朋友”放，点了直接去开房
		l.insert(1, NET)
	var n := l.size()
	var cols := 1 if p else n
	var gap := 18.0
	var sz := (
		Vector2(room.size.x, minf((room.size.y - gap * (n - 1)) / n, 180))
		if p
		else Vector2((room.size.x - gap * (n - 1)) / n, minf(room.size.y, 420))
	)
	for k in n:
		var i: int = l[k]
		var name := Lang.t("versus.%d" % i)
		var why := Lang.t("versus.%d.note" % i)
		var icon: String = {0: "friend", NET: "net"}.get(i, "cpu")
		var draw := func(b: Button):
			var c := Vector2(sz.x / 2, sz.y * 0.3)
			if p:
				_line(b, sz, icon, name, why)
				c = Vector2(sz.x - 34, sz.y * 0.5 - 36)
			else:
				Bits.put(b, "things_node_" + icon, c, 1.25)
				UI.text(b, Vector2(c.x, sz.y * 0.71), name, 46, UI.INK, 0, 0, sz.x - 30)
				UI.para(b, Vector2(c.x, sz.y * 0.83), why, 28, SOFT, 0, 0, sz.x - 36)
				c = Vector2(sz.x / 2 + (i - 1) * 19, sz.y * 0.535)
			for j in i % NET:  # 几根辣椒，就有多难打
				Bits.put(b, "things_add_chili", c - Vector2(j * 38, 0), 0.36)
		var tap: Callable = _rival.bind(i) if i != NET else m.room.enter.bind(show)
		_card("cpu%d" % i, _cell(room, k, cols, sz, gap, n), sz, Save.d.versus == i, tap, draw)


func _rival(i: int) -> void:
	m.tally = [0, 0]
	_pick("versus", i)


func _buns(room: Rect2) -> void:
	var p: bool = m.port()
	for i in 2:
		var r := Rect2(room.position, room.size * (Vector2(1, 0.5) if p else Vector2(0.5, 1)))
		# 竖着拿时我在下面，和坐的位置一样
		var second := i == 0 if p else i == 1
		if second:
			r.position += Vector2(0, r.size.y) if p else Vector2(r.size.x, 0)
		_bun(i, r.grow_individual(minf(0, 440 - r.size.x / 2), 0, minf(0, 440 - r.size.x / 2), 0))


# 一个人的那半：左边大图，右边八个头像随便挑
func _bun(i: int, room: Rect2) -> void:
	var key := "p1" if i == 0 else "p2"
	var who: int = Save.d[key]
	var ch: Dictionary = Data.chars[who]
	var c := Vector2(room.position.x + 168, room.get_center().y + 12)
	var r := 104.0
	var h := pg._draw(
		c, Vector2(r * 3, r * 3), func(n: Control): m._basket(n, r * 1.42, true, false)
	)
	h.position.y = c.y - r * 1.42 - 14
	var v: BlobView = m._portrait(h, who, Vector2(r * 1.5, r * 1.42 + 14), r * 0.82, _skin(i))
	v.hat = Save.d["h%d" % (i + 1)]
	if bump == i:
		v.rd *= 0.8
	m.put(UI.label(_seat(i), 40, UI.YOLK), c - Vector2(0, r * 1.42 + 38), m.root, 330)
	if Save.d.hats.size():
		var dress := func():
			m._next_hat("h%d" % (i + 1))
			show()
		m.put(UI.icon("hat", 80, dress), c + Vector2(r * 1.16, r * 1.1))
	var x := room.position.x + 344
	var w := room.end.x - x - 6
	var y := room.get_center().y
	pg._draw(
		Vector2(x + w / 2, y),
		Vector2(w, 300),
		func(n: Control):
			UI.text(n, Vector2(0, -12), ch.name, 52, UI.PAPER, -1, 0.28, w)
			UI.para(n, Vector2(0, 54), Lang.t("ult.line", [ch.ult, ch.ultt]), 30, SUB, -1, 0.28, w)
	)
	var d := minf(w / 4, 124)
	for k in 8:
		var pick := func():
			bump = i
			_pick(key, k)
		var b := _card(
			"%s%d" % [key, k],
			Vector2(x + d * (k % 4 + 0.5), y - 44 + d * (0.5 + k / 4)),
			Vector2(d - 12, d - 12),
			k == who,
			pick,
			func(_b): pass
		)
		b.set_meta("lane", key)
		_mini(b, Save.look(k), Vector2(d - 12, d - 16) * 0.5, d * 0.29)


func _seat(i: int) -> String:
	if not _friend():
		if i == 0:
			return Lang.t("word.you")
		return Lang.t("versus.tab.mate" if _coop() else "versus.tab.rival")
	return Lang.t(
		"versus." + (["near", "far"] if m.port() and m.ctl.by_hand else ["left", "right"])[i]
	)


func _tables(room: Rect2) -> void:
	if _pot():
		_table(8, room.get_center(), Vector2(640, 440), true)
		return
	var p: bool = m.port()
	var cols := 3 if p else 5
	var gap := 18.0
	var w := (room.size.x - gap * (cols - 1)) / cols
	var sz := Vector2(w, w * 0.583 + 62)
	for i in 9:
		_table(i - 1 if i else -1, _cell(room, i, cols, sz, gap, 9), sz, Save.d.arena == i - 1)


func _table(k: int, c: Vector2, sz: Vector2, on: bool) -> void:
	var name: String = Lang.t("arena.any") if k < 0 else Data.arenas[k].name
	var pic := Rect2(20, 18, sz.x - 40, sz.y - 90)
	var draw := func(b: Button):
		b.draw_rect(pic.grow(4), UI.INK)
		if not Bits.has("arenas"):
			b.draw_rect(pic, Color("8a5f45"))
		for q in 4 if k < 0 else 1:
			var a: Rect2 = BitsMap.AT["arenas_%d" % (k if k >= 0 else q * 2)][1]
			var to := pic
			if k < 0:  # 随机：四张各露一条
				to = Rect2(
					pic.position + Vector2(pic.size.x * q / 4, 0), pic.size * Vector2(0.25, 1)
				)
				a = Rect2(a.position + Vector2(a.size.x * 0.1, 0), a.size * Vector2(0.25, 1))
			b.draw_texture_rect_region(Bits.tex("arenas"), to, a)
		if k < 0:
			UI.text(b, pic.get_center() + Vector2(0, 38), "?", 110, UI.YOLK)
		UI.text(b, Vector2(sz.x / 2, sz.y - 32), name, 38, UI.INK, 0, 0, sz.x - 24)
	var tap := func():
		if k < 8:
			_pick("arena", k)
	_card("arena%d" % k, c, sz, on, tap, draw)


# 底下那句话：跟着翻到的那页走
func _tip() -> String:
	match tab:
		0:
			if _coop() and Save.d.coop > 0:
				return Lang.t("versus.best", Save.d.coop)
		1, 2:
			if _friend():
				return "\n".join(
					[0, 1].map(func(i): return Lang.t("versus.who", [_seat(i), _keys(i)]))
				)
		3:
			if _pot():
				return Lang.t("versus.pot")
			return Lang.t("arena.any.note") if Save.d.arena < 0 else Data.arenas[Save.d.arena].note
	return ""


# 两个人各按哪几个键
func _keys(i: int) -> String:
	if not m.ctl.by_hand:
		return Lang.t(["versus.keys_l", "versus.keys_r"][i])
	return Lang.t("versus.touch2" if Save.d.two else "versus.touch1")

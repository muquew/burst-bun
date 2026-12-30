class_name Keys
extends RefCounted

# 怎么玩：电脑、手机、手柄各一张，再加一张炮弹的规矩，从标题和暂停里都能翻开。教学里提示按哪个键的小图也从这儿出。

const DEVS := ["key", "hand", "pad"]
const TABS := ["key", "hand", "pad", "rule"]
# 每一行：说的是哪件事，左边画哪几个键。空的一格是“或者”
const ROWS := {
	key =
	[
		["move", ["wasd", "", "arrows"]],
		["fire", ["mouse1"]],
		["auto", ["Space"]],
		["drop", ["mouse2", "", "E"]],
		["catch", ["mouse1", "", "Space"]],
		["tuck", ["mouse2", "", "E"]],
		["ult", ["mouse1", "", "Space"]],
		["stop", ["Esc", "", "P"]],
	],
	hand =
	[
		["move", ["drag"]],
		["fire", ["press"]],
		["aim", ["pull"]],
		["drop", ["slide"]],
		["catch", ["press"]],
		["tuck", ["slide"]],
		["ult", ["press"]],
		["stop", ["pause"]],
	],
	pad =
	[
		["move", ["L"]],
		["fire", ["A", "", "RT"]],
		["aim", ["R"]],
		["drop", ["B", "", "LT"]],
		["catch", ["A", "", "RT"]],
		["tuck", ["B", "", "LT"]],
		["ult", ["A", "", "RT"]],
		["stop", ["Start"]],
	],
	rule =  # 炮弹怎么算。改了 sim.gd 的规矩，这一页和 tests/play.gd 的 rules 都得跟着改
	[
		["meat", ["d_shot"]],
		["land", ["d_hit"]],
		["wall", ["d_wall"]],
		["self", ["d_self"]],
		["floor", ["d_floor"]],
		["send", ["d_back"]],
		["gold", ["d_gold"]],
		["rare", ["d_three"]],
	],
}
const SUB := Color("ffd9a0")
const GREY := Color("7a4a38")

var m: Node
var dev := ""


func _init(main: Node) -> void:
	m = main


# back 是点“回去”以后去哪。摆在 m.root 上：暂停时那是盖在台面上的一层
func show(back: Callable) -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	if dev == "":
		dev = m.ctl.way()
	var right: float = m.pages._head(Lang.t("keys.title"), back)
	var top := 206.0 if p else 190.0
	var w := minf(264.0, (view.x - 40) / 4 - 12)
	for i in TABS.size():
		var id: String = TABS[i]
		var go := func():
			dev = id
			m.show_keys()
		var b := UI.btn(Lang.t("keys." + id), 46, UI.YOLK if dev == id else UI.PAPER, go)
		b.custom_minimum_size = Vector2(w, 98)
		b.set_meta("tab", dev == id)
		m.put(b, Vector2(view.x / 2 + (i - 1.5) * (w + 14), top))
		if dev == id:
			m.root.set_meta("main", b)
	var rows: Array = ROWS[dev]
	var cols := 1 if p else 2
	var n := ceili(rows.size() / float(cols))
	var foot := 96.0 if dev == "key" else 40.0
	if not m.paused and m.net.state == Net.OFF:  # 正打着、正联着机，就不能再学一遍
		var b := UI.btn(Lang.t("set.learn"), 46, UI.LEAF, func(): m.lesson())
		b.custom_minimum_size = Vector2(300 if p else 224, 98)
		if p:
			foot += 112
		m.put(b, Vector2(view.x / 2, view.y - foot + 52) if p else Vector2(right - 126, 80))
	var room := view.y - top - 74 - foot
	var gap := minf(room / n, 172.0)
	var sz := Vector2(minf(view.x - 44, 840) if p else minf((view.x - 80) / 2, 930), gap - 14)
	var y0 := top + 74 + (room - gap * n) * (0.3 if p else 0.5) + gap * 0.5
	for i in rows.size():
		var at := Vector2(view.x / 2, y0 + i % n * gap)
		if cols > 1:
			at.x += (i / n * 2 - 1) * (sz.x * 0.5 + 10)
		m.pages._draw(at, sz, func(c: Control): _row(c, sz, rows[i]))
	if dev == "key":
		var s := Lang.t("keys.duo")
		m.put(
			UI.label(s if p else s.replace("\n", "    "), 30, SUB), Vector2(view.x / 2, view.y - 50)
		)


func _row(n: Control, sz: Vector2, row: Array) -> void:
	n.draw_style_box(UI.box(UI.PAPER, 28, 5), Rect2(Vector2.ZERO, sz))
	var left := minf(sz.x * 0.33, 236.0)
	var h := minf(sz.y * 0.66, 92.0)
	var l: Array = row[1]
	var w := wide(l, h)
	if w > left - 24:
		h *= (left - 24) / w
		w = wide(l, h)
	draw(n, l, Vector2(left * 0.5 + 8 - w * 0.5, sz.y * 0.5 - 3), h)
	var x := left + 18
	var most := sz.x - x - 24
	# 各设备说法一样的只写一条；左右手对调了，说法也得跟着换
	var id := "keys.%s.%s" % [row[0], dev]
	if m.ctl.swap and dev == "hand" and Lang.has("keys.%s.hand2" % row[0]):
		id = "keys.%s.hand2" % row[0]
	var s := Lang.t(id if Lang.has(id) else "keys.%s.all" % row[0])
	var z := 32
	var lines := UI.lines(s, z, most).size()
	while z > 22 and lines * z * 1.15 > sz.y - 74:
		z -= 1
		lines = UI.lines(s, z, most).size()
	var all := 44.0 + lines * z * 1.15
	var y := sz.y * 0.5 - 3 - all * 0.5
	UI.text(n, Vector2(x, y + 36), Lang.t("keys." + row[0]), 40, UI.INK, -1, 0, most)
	UI.para(n, Vector2(x, y + 44 + lines * z * 0.575 + z * 0.36), s, z, GREY, -1, 0, most)


# ---------------- 键的小图 ----------------
# 一排键有多宽
static func wide(l: Array, h: float) -> float:
	var w := 0.0
	for id in l:
		w += _one(id, h) + h * 0.1
	return w - h * 0.1


static func _one(id: String, h: float) -> float:
	var k := 0.0
	match id:
		"":
			k = 0.3
		"wasd", "arrows":
			k = 1.46
		"mouse1", "mouse2":
			k = 0.72
		"L", "R", "pause", "A", "B":
			k = 0.92
		"drag", "press", "pull", "slide", "d_shot", "d_hit", "d_wall", "d_self", "d_floor", "d_back":
			k = 2.2
		"d_gold", "d_three":
			k = 2.2
		"Space":
			k = 1.7
	return h * k if k else maxf(h * 0.8, UI.wide(id, int(h * 0.42)) + h * 0.42)


# 从 at 起往右画一排，at 是左边中间
static func draw(n: CanvasItem, l: Array, at: Vector2, h: float) -> void:
	for id in l:
		var w := _one(id, h)
		_glyph(n, id, at + Vector2(w * 0.5, 0), w, h)
		at.x += w + h * 0.1


static func _cap(n: CanvasItem, c: Vector2, sz: Vector2, s: String, r := 0.24) -> void:
	var k := minf(sz.x, sz.y)
	var b := UI.box(Color.WHITE, int(k * r), int(k * 0.1), Vector2.ZERO)
	b.edge = maxf(3.0, k * 0.055)
	b.plain = true
	n.draw_style_box(b, Rect2(c - sz * 0.5, sz))
	UI.key(n, c - Vector2(0, k * 0.05), s, int(k * 0.5), sz.x - k * 0.24)


static func _tri(n: CanvasItem, c: Vector2, d: Vector2, r: float, col := UI.INK) -> void:
	var o := d.orthogonal()
	n.draw_colored_polygon(
		PackedVector2Array([c + d * r, c - d * r * 0.7 + o * r, c - d * r * 0.7 - o * r]), col
	)


static func _glyph(n: CanvasItem, id: String, c: Vector2, w: float, h: float) -> void:
	match id:
		"":
			UI.text(n, c + Vector2(0, h * 0.13), "/", int(h * 0.36), GREY, 0, 0)
		"wasd", "arrows":
			var k := h * 0.47
			var at := [Vector2(0, -0.5), Vector2(-1, 0.5), Vector2(0, 0.5), Vector2(1, 0.5)]
			var to := [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]
			for i in 4:
				var q: Vector2 = c + at[i] * k * 1.03
				_cap(n, q, Vector2(k, k), "WASD"[i] if id == "wasd" else "")
				if id == "arrows":
					_tri(n, q - Vector2(0, k * 0.05), to[i], k * 0.17)
		"mouse1", "mouse2":
			Bits.put(n, "things_" + id, c, h / 116)
		"L", "R":
			Bits.put(n, "things_stick", c, h / 112)
			UI.key(n, c - Vector2(1, h * 0.01), id, int(h * 0.36))
		"A", "B":
			var b := UI.box(Color("8fd06a") if id == "A" else Color("ff8a6e"), int(h * 0.44), 5)
			b.edge = maxf(3.0, h * 0.05)
			b.plain = true
			n.draw_style_box(b, Rect2(c - Vector2(h, h) * 0.44, Vector2(h, h) * 0.88))
			UI.key(n, c - Vector2(0, h * 0.02), id, int(h * 0.46))
		"pause":
			UI._icon(n, "pause", c, h * 0.42)
		"drag", "press", "pull", "slide":
			_thumb(n, id, c, h)
		"d_shot", "d_hit", "d_wall", "d_self", "d_floor", "d_back", "d_gold", "d_three":
			_rule(n, id, c, h)
		"Space":
			_cap(n, c, Vector2(w, h * 0.62), Lang.t("keys.space"))
		_:
			_cap(n, c, Vector2(w, h * 0.72), id)


# 手指头：按住、按住了拖、推到“收”上
static func _thumb(n: CanvasItem, id: String, c: Vector2, h: float) -> void:
	var r := h * 0.33
	var a := c + Vector2(0 if id == "press" else -h * 0.52, 0)
	var b := a + Vector2(0 if id == "press" else h * (0.42 if id != "slide" else 1.05), 0)
	n.draw_circle(a, r, Color(UI.INK, 0.16), true, -1, true)
	n.draw_arc(a, r, 0, TAU, 40, UI.INK, h * 0.045, true)
	if id == "slide":
		n.draw_circle(b, r, UI.INK, true, -1, true)
		n.draw_circle(b, r * 0.86, Color("8fe3ff"), true, -1, true)
		var s := Lang.t("hud.tuck")
		var z := UI.fit(s, int(h * 0.36), r * 1.6)
		UI.text(n, b + Vector2(0, z * 0.36 - h * 0.1), s, z, UI.INK, 0, 0)
	if id != "press":
		var x := a.x + r + h * 0.05
		var to := b.x - (r if id == "slide" else -h * 0.42) - h * 0.05
		n.draw_line(Vector2(x, a.y), Vector2(to - h * 0.1, a.y), GREY, h * 0.06, true)
		_tri(n, Vector2(to - h * 0.08, a.y), Vector2.RIGHT, h * 0.1, GREY)
	var tip := b + (Vector2(h * 0.2, h * 0.16) if id == "slide" else Vector2(0, h * 0.02))
	Bits.put(n, "things_hand", tip, h / (250 if id == "slide" else 210), Color.WHITE)


# 炮弹规矩的小图：左边是我，右边是他，虚线是炮走过的路
static func _rule(n: CanvasItem, id: String, c: Vector2, h: float) -> void:
	var l := c - Vector2(h * 0.78, -h * 0.14)
	var r := c + Vector2(h * 0.78, h * 0.14)
	var me := Color("fffaf0")
	var foe := Color("ff9fc4")
	match id:
		"d_shot":
			_bun(n, l, h * 0.3, me)
			_bun(n, c + Vector2(h * 0.1, h * 0.02), h * 0.2, me, false)
			_path(n, [c + Vector2(h * 0.42, 0), c + Vector2(h * 0.95, -h * 0.02)], h)
		"d_hit":
			_path(n, [l, c + Vector2(h * 0.02, h * 0.06)], h)
			_bun(n, c + Vector2(h * 0.16, h * 0.08), h * 0.13, me, false)
			_bun(n, r - Vector2(h * 0.08, h * 0.12), h * 0.44, foe)
		"d_wall":
			n.draw_line(c + Vector2(-h, -h * 0.4), c + Vector2(h, -h * 0.4), UI.INK, h * 0.07)
			_path(n, [l, c - Vector2(h * 0.1, h * 0.3), r], h)
			_bun(n, r, h * 0.14, me, false)
		"d_self":
			n.draw_line(
				c + Vector2(h * 0.95, -h * 0.4), c + Vector2(h * 0.95, h * 0.45), UI.INK, h * 0.07
			)
			_path(
				n,
				[
					c + Vector2(-h * 0.3, -h * 0.2),
					c + Vector2(h * 0.86, 0),
					l + Vector2(h * 0.4, h * 0.1)
				],
				h
			)
			_bun(n, l, h * 0.38, me)
		"d_floor":
			_bun(n, l, h * 0.3, me)
			for q in [Vector2(-0.12, 0.2), Vector2(0.18, 0.3), Vector2(0.02, 0.02)]:
				_bun(n, c + q * h, h * 0.12, me, false)
			_bun(n, r, h * 0.3, foe)
		"d_back":
			_path(n, [l, r - Vector2(h * 0.4, 0)], h, Color("4db4e6"))
			_bun(n, l, h * 0.34, me)
			_bun(n, c + Vector2(h * 0.34, 0.02), h * 0.22, foe, false)
			_bun(n, r + Vector2(h * 0.05, 0), h * 0.26, foe)
		"d_gold":
			_path(
				n,
				[r, c - Vector2(-h * 0.2, h * 0.34), c - Vector2(h * 0.3, h * 0.2)],
				h,
				Color("e0a21c")
			)
			_bun(n, c - Vector2(h * 0.3, h * 0.14), h * 0.22, Color("ffcf3a"), false)
			_bun(n, l, h * 0.28, me)
			_bun(n, r, h * 0.34, foe)
		"d_three":
			_bun(n, l, h * 0.3, Color("c98a4a"))
			for k in 3:
				_bun(n, c + Vector2(h * 0.35, (k - 1) * h * 0.3), h * 0.14, Color("c98a4a"), false)


# 一团面，face 就是带脸的
static func _bun(n: CanvasItem, p: Vector2, r: float, c: Color, face := true) -> void:
	n.draw_circle(p, r, UI.INK, true, -1, true)
	n.draw_circle(p, r * 0.84, c, true, -1, true)
	if face:
		for k in [-1, 1]:
			n.draw_circle(p + Vector2(k * r * 0.32, -r * 0.06), r * 0.11, UI.INK, true, -1, true)


static func _path(n: CanvasItem, l: Array, h: float, col := GREY) -> void:
	for i in l.size() - 1:
		n.draw_dashed_line(l[i], l[i + 1], col, h * 0.055, h * 0.12, true, true)

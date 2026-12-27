class_name Story
extends RefCounted
# 开场、入伙、结局。一句一句点着看，随时能跳过。演员站在夜市前面，说话的那个蹦一下。

const N := -9  # 旁白
# 每句：[谁说, 这时候发生什么]。说的话在 lang/text.txt 里：story.<哪段>.<第几句>
const S := {
	open =
	[
		[N, {dark = true, pot = true, cam = 0}],
		[0, {enter = [0], lid = true}],
		[N, {card = true}],
		[0, {card = true}],
		[0, {joy = 0, light = true}],
		[N, {pan = 6}],
		[0, {joy = 0, pan = 0}],
	],
	join0 = [[1, {}], [0, {}], [1, {joy = 1}]],
	join1 = [[2, {}], [0, {}], [2, {joy = 2}]],
	join2 = [[3, {}], [0, {}], [3, {}], [0, {joy = 3}]],
	join3 = [[4, {}], [0, {}], [4, {joy = 4}]],
	join4 = [[5, {}], [0, {}], [5, {joy = 5}]],
	join5 = [[6, {}], [0, {}], [6, {joy = 6}]],
	join6 = [[-1, {}], [0, {}], [-1, {}], [0, {joy = -1}]],
	end =
	[
		[7, {}],
		[7, {}],
		[0, {}],
		[7, {}],
		[0, {enter = [1, 2, 3, 4, 5, 6, -1], joy = 0}],
		[1, {party = true, joy = 1}],
		[7, {joy = 7}],
		[N, {all = true}],
	],
	hot =
	[
		[7, {}],
		[0, {}],
		[7, {joy = 7}],
		[0, {enter = [1, 2, 3, 4, 5, 6, -1], party = true, joy = 0}],
		[N, {all = true}],
	],
}
const PITCH := {0: 1.15, 1: 1.45, 2: 0.72, 3: 1.0, 4: 0.92, 5: 1.3, 6: 0.8, 7: 0.62, -1: 0.9}

var m: Node
var id := ""
var again := false  # 从点心谱里点进来重看的
var i := 0
var then: Callable
var card := false  # 演完了，正在亮结尾那张卡
var who := {}  # 场上的人
var said := 0.0  # 这句说出来几个字
var words := ""
var lab: Label
var blip := 0.0
var letter := 0.0  # 帖子落到哪儿了
var pot := false
var lid := 0.0
var dark := false
var prop: Control


func _init(main: Node) -> void:
	m = main


func play(what: String, go: Callable, re := false) -> void:
	id = what
	again = re
	then = go
	i = -1
	card = false
	who.clear()
	letter = 0
	pot = false
	lid = 0
	dark = false
	m.page("story")
	m.street.show_as("story")
	m.street.cast([])
	m.street.party = false
	Snd.music("story")
	if id != "open":
		m.street.go(7.0 if _feast() else float(id.substr(4)), true)
		for w in [0, S[id][0][0] if S[id][0][0] != 0 else S[id][1][0]]:
			_enter(w, true)
	_next()


# 收尾是一大桌人的那两段
func _feast() -> bool:
	return id in ["end", "hot"]


func _line() -> Array:
	return S[id][i]


func _text() -> String:
	return Lang.t("story.%s.%d" % [id, i])


# 站位：自己在左，别人在右，后来的站后排
func _at(w: int) -> Vector2:
	var view: Vector2 = m.full
	var gy: float = m.street.gy
	var p: bool = m.port()
	var y := gy + (110.0 if not p else 210.0)
	var few: bool = who.size() <= 2 or id == "open"
	if w == 0:
		return Vector2(view.x * (0.27 if p else 0.33 if few else 0.3), y)
	if few:
		return Vector2(view.x * (0.67 if not p else 0.73), y)
	if w == 7:
		return Vector2(view.x * (0.71 if not p else 0.73), y)
	var k := [1, 2, 3, 6, -1, 4, 5].find(w)
	if not p:
		return Vector2(
			view.x * [0.055, 0.165, 0.415, 0.505, 0.595, 0.835, 0.935][k],
			gy + (130.0 if k < 2 or k > 4 else 50.0)
		)
	return Vector2(
		view.x * [0.13, 0.38, 0.62, 0.5, 0.87, 0.13, 0.87][k],
		gy + [40.0, 40.0, 40.0, 225.0, 40.0, 380.0, 380.0][k]
	)


# 蒸笼离白团子多远
func _side() -> float:
	return 0.17 if not m.port() else 0.36


func _enter(w: int, now := false) -> void:
	var v: BlobView = m.street.actor(w)
	m.street.folk.append(v)
	who[w] = v
	v.set_meta("R", 118.0 if not m.port() else 104.0)
	if who.size() > 2:
		v.set_meta("R", 74.0)
	var to := _at(w)
	v.position = to
	v.set_meta("hop", 1.0)
	if now:
		return
	var t := v.create_tween()
	if not pot:
		var side := 0.7 if to.x > m.full.x / 2 else -0.7
		var walk := t.tween_property(v, "position", to, 0.5)
		walk.from(to + Vector2(m.full.x * side, 0)).set_trans(Tween.TRANS_SINE)
		return
	# 从笼里蹦出来：弓着身子窜高，翻一圈落到边上
	var up := to + Vector2(m.full.x * _side(), -40.0 if not m.port() else 40.0)
	v.z_index = 1
	var leap := func(u: float):
		v.position = up.lerp(to, u) - Vector2(0, sin(u * PI) * 330 + 60 * (1 - u))
		v.scale = Vector2.ONE * minf(1, 0.35 + u * 1.6)
		v.rotation = -TAU * smoothstep(0.15, 0.95, u)
	t.tween_method(leap, 0.0, 1.0, 0.85)
	t.tween_callback(
		func():
			v.rotation = 0
			v.z_index = 0
			v.set_meta("hop", 1.0)
			Snd.play("land")
	)


func _next() -> void:
	i += 1
	if i >= S[id].size():
		_finish()
		return
	var d: Dictionary = _line()[1]
	pot = d.get("pot", pot)
	dark = (dark or d.get("dark", false)) and not d.has("light")
	if d.has("cam"):
		m.street.go(d.cam, true)
	if d.has("pan"):
		m.street.go(d.pan)
	if d.has("lid"):
		lid = 0.001
		Snd.play("go", 0.8)
		m.puff = 0.8
	for w in d.get("enter", []):
		_enter(w)
	var aside := func(k: int):
		return (
			Data.street[k].who in who and k < 7 or k == 7 and who.has(7) or k == 6 and who.has(-1)
		)
	m.street.away = (range(8) if dark else range(8).filter(aside))
	if d.has("light"):
		Snd.play("fire")
		pot = false
	if d.has("card") and letter <= 0:
		letter = 0.001
		Snd.play("back", 0.7)
	if not d.has("card"):
		letter = 0
	if d.get("party", false):
		m.street.party = true
		Snd.music("party")
	for w in who:
		who[w].joy = 1.0 if d.has("all") else 0.0
	if d.has("joy") and who.has(d.joy):
		who[d.joy].joy = 1.0
	if who.has(_line()[0]):
		who[_line()[0]].set_meta("hop", 1.0)
	said = 0
	words = _fold(_text())
	show()


# 太长就折行。中文折在标点后面，英文折在空格上，每行尽量一样长
func _fold(t: String) -> String:
	var most: float = m.view.x - (278.0 if m.port() else 508.0)
	var w := UI.wide(t, 50)
	if w <= most:
		return t
	if not Lang.cjk():
		var mid := -1  # 正好能在一句话的末尾断开，就在那儿断
		for k in t.length() - 1:
			if (
				t[k] in ".?!,"
				and t[k + 1] == " "
				and UI.wide(t.left(k + 1), 50) <= most
				and UI.wide(t.substr(k + 2), 50) <= most
				and absi(k - t.length() / 2) < absi(mid - t.length() / 2)
			):
				mid = k
		if mid > 0:
			return t.left(mid + 1) + "\n" + t.substr(mid + 2)
		var rows := ceili(w / most)
		var cap := w / rows
		var out := ""
		while true:
			var line := ""
			out = ""
			for q in t.split(" "):
				if line != "" and UI.wide(line + " " + q, 50) > cap:
					out += line + "\n"
					line = q
				else:
					line += (" " if line != "" else "") + q
			out += line
			if out.count("\n") < rows or cap > most:
				return out
			cap += 20
	var best := -1
	for k in t.length() - 1:
		if (
			t[k] in "，。？！…"
			and not t[k + 1] in "，。？！…”"
			and absi(k - t.length() / 2) < absi(best - t.length() / 2)
		):
			best = k
	return t if best < 0 else t.left(best + 1) + "\n" + t.substr(best + 1)


# 摆这一句。转屏时也走这里
func show() -> void:
	if not card:
		words = _fold(_text())
	m._clear()
	var view: Vector2 = m.view
	var p: bool = m.port()
	m.street.veil.color = Color(0.05, 0.01, 0.08, 0.6 if dark else 0.0)
	for w in who:
		if not who[w].has_meta("in"):
			who[w].position = _at(w)
	var hit := Button.new()
	hit.focus_mode = Control.FOCUS_NONE
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		hit.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	m.root.add_child(hit)
	hit.size = m.full
	hit.position = -Vector2(m.inset.x, m.inset.y)
	hit.pressed.connect(tap)
	hit.disabled = card
	m.hand = null
	m.root.set_meta("main", hit)
	prop = Control.new()
	prop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.root.add_child(prop)
	prop.position = hit.position
	prop.draw.connect(_prop)
	if card:
		_card()
		return
	var w: int = _line()[0]
	var off := Vector2(m.inset.x, m.inset.y)
	var sz := 50 if p else 48
	var lines := words.split("\n")
	var tw := 0.0
	for q in lines:
		tw = maxf(tw, UI.font.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
	var rows := lines.size()
	var bw := tw + 88
	var bh := rows * sz * 1.32 + 54
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.root.add_child(box)
	box.size = Vector2(bw, bh)
	if w == N:
		box.position = Vector2(
			view.x / 2 - bw / 2,
			view.y - bh - (30 if not p else 190) if not m.street.party else view.y * 0.1
		)
	else:
		var a := _at(w) - off
		box.position = Vector2(
			clampf(a.x - bw / 2, 20, view.x - bw - 20), a.y - (290 if not p else 270) - bh
		)
	var tip := _at(w).x - off.x - box.position.x if w != N else 0.0
	box.draw.connect(
		func():
			var b := UI.box(
				UI.PAPER if w != N else Color(0.16, 0.05, 0.05, 0.86), 34, 6 if w != N else 0
			)
			if w == N:
				b.border_color = Color("e8a83a")
			box.draw_style_box(b, Rect2(Vector2.ZERO, box.size))
			if w != N:
				var x := clampf(tip, 60, bw - 60)
				box.draw_colored_polygon(
					PackedVector2Array(
						[Vector2(x - 26, bh - 14), Vector2(x + 26, bh - 14), Vector2(x, bh + 40)]
					),
					UI.INK
				)
				box.draw_colored_polygon(
					PackedVector2Array(
						[Vector2(x - 17, bh - 14), Vector2(x + 17, bh - 14), Vector2(x, bh + 24)]
					),
					UI.PAPER
				)
	)
	lab = UI.label(words, sz, UI.INK if w != N else UI.PAPER, false)
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(lab)
	lab.size = Vector2(bw, bh)
	lab.position = Vector2.ZERO
	lab.visible_characters = int(said)
	m.put(UI.icon("skip", 92, skip), Vector2(view.x - 80, 80))
	if i == 0:
		m.pop_in(box)


func _prop() -> void:
	var view: Vector2 = m.full
	if pot:  # 那只蒸笼
		var o := _at(0) + Vector2(view.x * _side(), -20 if not m.port() else 60)
		var r := 190.0
		for k in 2:
			var y := o.y + 30 - k * 60
			prop.draw_style_box(UI.box(Color("e0b46a"), 20, 0), Rect2(o.x - r, y, r * 2, 66))
			prop.draw_rect(Rect2(o.x - r + 8, y + 40, r * 2 - 16, 8), Color("b5813c"))
		if lid < 1:
			prop.draw_set_transform(
				o + Vector2(lid * 420, -34 - sin(lid * PI) * 300 + lid * 130), lid * 5
			)
			prop.draw_colored_polygon(MobArt.arc_poly(Vector2.ZERO, r * 1.02), UI.INK)
			prop.draw_colored_polygon(MobArt.arc_poly(Vector2(0, -6), r * 0.95), Color("f2d49a"))
			for k in 5:
				prop.draw_arc(
					Vector2(0, -6), r * (0.2 + k * 0.16), PI, TAU, 24, Color("d6ab63"), 5, true
				)
			prop.draw_circle(Vector2(0, -r), 22, UI.INK, true, -1, true)
			prop.draw_circle(Vector2(0, -r), 15, Color("b5813c"), true, -1, true)
			prop.draw_set_transform(Vector2.ZERO)
	if m.street.party:
		_table()
	if letter > 0:  # 红帖子
		var t := minf(1, letter)
		var e := 1 - pow(1 - t, 3)
		var o := Vector2(
			view.x * (0.5 if m.port() else 0.74) + sin(t * 9) * (1 - t) * 160,
			lerpf(-200, view.y * (0.2 if m.port() else 0.4), e)
		)
		prop.draw_set_transform(o, sin(t * 7) * 0.3 * (1 - t) - 0.05)
		prop.draw_style_box(UI.box(Color("c4202a"), 16, 6), Rect2(-120, -160, 240, 320))
		prop.draw_rect(Rect2(-100, -140, 200, 274), Color("ffcf5a"), false, 6)
		UI.text(prop, Vector2(0, -20), Lang.t("story.card.big"), 120, Color("ffcf5a"), 0, 0)
		UI.text(prop, Vector2(0, 96), Lang.t("story.card.small"), 90, Color("ffcf5a"), 0, 0, 176)
		prop.draw_set_transform(Vector2.ZERO)


# 寿宴那张大圆桌
func _table() -> void:
	var view: Vector2 = m.full
	var p: bool = m.port()
	var o := Vector2(view.x / 2, view.y - (6 if not p else 250))
	var half := Vector2(640, 150) if not p else Vector2(430, 150)
	var e := func(c: Vector2, q: Vector2, col: Color) -> void:
		prop.draw_set_transform(c, 0, Vector2(1, q.y / q.x))
		prop.draw_circle(Vector2.ZERO, q.x, col, true, -1, true)
		prop.draw_set_transform(Vector2.ZERO)
	e.call(o + Vector2(0, 26), half + Vector2(8, 8), UI.INK)
	e.call(o + Vector2(0, 18), half, Color("8f1f1a"))
	e.call(o, half + Vector2(4, 4), UI.INK)
	e.call(o, half, Color("c4302a"))
	e.call(o, half * 0.93, Color("d8453a"))
	e.call(o, half * 0.5, Color("b52a24"))
	for k in 9:  # 一圈菜
		var a := PI + (k + 0.5) * PI / 9 if not p else TAU * k / 9 + 0.2
		var c := o + Vector2(cos(a), sin(a)) * half * 0.72
		var u := 58.0 if not p else 50.0
		e.call(c + Vector2(0, 7), Vector2(u + 5, u * 0.42 + 5), UI.INK)
		e.call(c, Vector2(u, u * 0.42), UI.PAPER)
		e.call(
			c,
			Vector2(u * 0.74, u * 0.3),
			[Color("e2952a"), Color("6fa53f"), Color("b5432a")][k % 3]
		)
		for j in 3:
			var b := c + Vector2((j - 1) * u * 0.42, -10 - (10 if j == 1 else 0))
			prop.draw_circle(b, 17, UI.INK, true, -1, true)
			prop.draw_circle(
				b,
				13.5,
				[Color("fff4dc"), Color("ffb0b8"), Color("ffcf5a"), Color("8cc152")][(k + j) % 4],
				true,
				-1,
				true
			)
	var t := o + Vector2(0, -40 if not p else -30)
	prop.draw_style_box(UI.box(Color("e0b46a"), 18, 6), Rect2(t.x - 105, t.y - 24, 210, 64))
	for q in [[-60, -34], [0, -34], [60, -34], [-30, -76], [30, -76], [0, -116]]:
		var b := t + Vector2(q[0], q[1])
		prop.draw_circle(b, 36, UI.INK, true, -1, true)
		prop.draw_circle(b, 31, Color("ffd0c6"), true, -1, true)
		prop.draw_circle(b + Vector2(0, -12), 14, Color("ff8b95"), true, -1, true)


func tick(dt: float) -> void:
	if lid > 0 and lid < 1:
		lid = minf(1, lid + dt * 1.1)
		prop.queue_redraw()
	if letter > 0 and letter < 1:
		letter = minf(1, letter + dt * 0.8)
		prop.queue_redraw()
	if card or not is_instance_valid(lab) or said >= words.length():
		return
	said += dt * (24 if Lang.cjk() else 46)
	lab.visible_characters = int(said) if said < words.length() else -1
	blip -= dt
	if blip <= 0 and _line()[0] != N:
		blip = 0.085
		Snd.play("talk", PITCH[_line()[0]] * randf_range(0.92, 1.08))


func tap() -> void:
	if card or id == "":
		return
	if said < words.length() - 1:
		said = words.length()
		lab.visible_characters = -1
	else:
		Snd.play("click")
		_next()


func skip() -> void:
	if id == "":
		return
	if card:
		_done()
		return
	if id == "open":
		_done()
	else:
		i = S[id].size() - 1
		_finish()


# 入伙和结局最后有一张卡；开场没有
func _finish() -> void:
	if id == "open":
		_done()
		return
	card = true
	if _feast():
		m.street.party = true
		Snd.music("party")
		for w in [0, 7, 1, 2, 3, 4, 5, 6, -1]:
			if not who.has(w):
				_enter(w, true)
	for w in who:
		who[w].joy = 1.0
	if not _feast():
		Snd.play("win")
	show()


func _done() -> void:
	m.street.party = false
	m.street.cast([])
	who.clear()
	var go := then
	id = ""
	m.screen = ""
	go.call()


func _card() -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	var c := view / 2
	var a: Button
	if _feast():  # 完
		m.shade_bg(0.42)
		var h := UI.label(Lang.t("story.%s.title" % id), 170 if not p else 140, UI.YOLK)
		m.put(h, Vector2(c.x, view.y * (0.2 if not p else 0.16)))
		m.pop_in(h)
		m.put(
			UI.label(
				Lang.t(
					"story.sum",
					[
						Save.num("wins") + Save.num("pops"),
						Save.num("combo"),
						Save.num("catch"),
						Save.stars(id == "hot")
					]
				),
				44 if not p else 34
			),
			Vector2(c.x, view.y * (0.2 if not p else 0.16) + 140)
		)
		m.put(
			UI.label(Lang.t("story.%s.more" % id), 40, Color("ffd9a0")),
			Vector2(c.x, view.y * (0.2 if not p else 0.16) + 206)
		)
		a = UI.btn(Lang.t("story.bye" if not again else "word.back"), 56, UI.YOLK, _done)
		m.put(
			UI.label(Lang.t("story.thanks") + "    " + m.pages.credit(p), 28, UI.PAPER),
			Vector2(c.x, view.y - (26 if not p else 42))
		)
	else:
		m.shade_bg(0.8)
		var s := int(id.substr(4))
		var w: int = Data.street[s].who
		var ch: Dictionary = Data.chars[maxi(w, 0)]
		var rays := Control.new()
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.root.add_child(rays)
		var o := Vector2(c.x, view.y * (0.33 if not p else 0.34))
		rays.position = o
		rays.draw.connect(
			func():
				for k in 14:
					rays.draw_colored_polygon(
						PackedVector2Array(
							[
								Vector2.ZERO,
								Vector2.from_angle(TAU * k / 14) * 1100,
								Vector2.from_angle(TAU * (k + 0.5) / 14) * 1100
							]
						),
						Color(1, 0.75, 0.3, 0.13)
					)
		)
		var t := rays.create_tween().set_loops()
		t.tween_property(rays, "rotation", TAU, 40.0).from(0.0)
		var hold := Control.new()
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.root.add_child(hold)
		var v: BlobView = m._portrait(hold, maxi(w, 0), o, 150)
		v.joy = 1
		if w < 0:
			v.queue_free()
			v = BlobView.new().init(Data.look(0, 4))
			v.set_meta("r", 150.0)
			hold.add_child(v)
			v.position = o
			v.joy = 1
			m._live.append(v)
		var h := UI.label(
			Lang.t("story.joined", ch.name) if w >= 0 else Lang.t("story.shadow"), 104, UI.YOLK
		)
		m.put(h, Vector2(c.x, o.y + 235))
		m.pop_in(h, 0.1)
		if w >= 0:
			m.put(UI.label(ch.tip, 44), Vector2(c.x, o.y + 325))
			m.put(
				UI.label(Lang.t("ult.line", [ch.ult, ch.ultt]), 44, Color("ffd9a0")),
				Vector2(c.x, o.y + 388)
			)
		else:
			m.put(UI.label(Lang.t("story.shadow.skin"), 44), Vector2(c.x, o.y + 325))
			m.put(
				UI.label(Lang.t("story.shadow.where"), 40, Color("ffd9a0")), Vector2(c.x, o.y + 388)
			)
		a = UI.btn(Lang.t("story.go" if not again else "word.back"), 56, UI.YOLK, _done)
	a.custom_minimum_size = Vector2(400, 124)
	m.put(a, Vector2(c.x, view.y - (104 if not p else 200)))
	m.root.set_meta("main", a)

class_name UI

# 按钮、字、图标的统一样子：墨线描边，像点心铺的招牌。

const INK := Color("3a1712")
const PAPER := Color("fff1d6")
const YOLK := Color("ffb52e")
const RED := Color("d8371f")
const LEAF := Color("4f9d4a")

static var font := FontVariation.new()  # 里面的字体跟着语言换，拿着它的地方不用管
static var tiny: Variant = null  # 测试时给个字典，缩得看不清的字会记在里面（tests/play.gd 的 text）


# 换语言都从这儿走。中文用快乐体，英文用 Lilita One；一种里没有的字到另一种里找
static func speak(code: String) -> void:
	Lang.use(code)
	var f: Array = [load("res://assets/fonts/kuaile.ttf"), load("res://assets/fonts/lilita.ttf")]
	if not Lang.cjk():
		f.reverse()
	font.base_font = f[0]
	var spare: Array[Font] = [f[1]]
	font.fallbacks = spare
	Data.speak()
	Feats.speak()


static func wide(s: String, sz: int) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


# 一行要缩太小才放得下，就在中间的空格处折成两行
static func lines(s: String, sz: int, most: float) -> PackedStringArray:
	var best := PackedStringArray([s])
	if wide(s, sz) <= most * 1.15:
		return best
	var low := INF
	var at := s.find(" ")
	while at > 0:
		var w := maxf(wide(s.left(at), sz), wide(s.substr(at + 1), sz))
		if w < low:
			low = w
			best = [s.left(at), s.substr(at + 1)]
		at = s.find(" ", at + 1)
	return best


# 太长就缩到刚好放下
static func fit(s: String, sz: int, most: float) -> int:
	var w := wide(s, sz)
	if w <= most:
		return sz
	var z := maxi(12, int(sz * most / w))
	if tiny != null and (z < 24 or z < 40 and z < sz * 0.62):
		tiny[s] = "%d→%d" % [sz, z]
	return z


# 并排的几个按钮，字号跟最小的那个走
static func even(l: Array) -> void:
	var z := 999
	for b in l:
		z = mini(z, fit(b.text, b.get_meta("sz"), b.custom_minimum_size.x - 38))
	for b in l:
		b.set_meta("sz", z)


# 摆上去之前量一量：字比地方宽就缩小一点。定了宽度的按钮，按按钮的宽度算
static func snug(c: Control, most: float) -> void:
	if c is Label:
		var was: int = c.get_theme_font_size("font_size")
		var z := was
		for q in c.text.split("\n"):
			z = mini(z, fit(q, was, most))
		if z < was:
			c.add_theme_font_size_override("font_size", z)
			if c.get_theme_constant("outline_size") > 0:
				c.add_theme_constant_override("outline_size", int(z * 0.3))
	elif c is Button and c.text != "" and c.custom_minimum_size.x > 0:
		var z: int = c.get_meta("sz")
		var w: float = c.custom_minimum_size.x
		if wide(c.text, z) + 60 > w:
			for k in ["normal", "hover", "pressed", "disabled"]:
				var b: StyleBoxFlat = c.get_theme_stylebox(k)
				b.content_margin_left = 18
				b.content_margin_right = 18
		c.add_theme_font_size_override("font_size", fit(c.text, z, w - 38))


static func box(c: Color, r := 26, drop := 9, pad := Vector2(30, 14)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_border_width_all(6)
	s.border_color = INK
	s.border_width_bottom = 6 + drop
	s.corner_detail = 10
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y + drop
	return s


static func press(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(
		func():
			var t := b.create_tween()
			t.tween_property(b, "scale", Vector2(1.06, 0.9), 0.06)
	)
	b.button_up.connect(
		func():
			var t := b.create_tween()
			t.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			t.tween_property(b, "scale", Vector2.ONE, 0.5)
	)
	b.pressed.connect(func(): Snd.play("click"))


static func btn(text: String, sz: int, c: Color, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", sz)
	b.set_meta("sz", sz)
	var ink := PAPER if c.get_luminance() < 0.42 else INK
	for k in [
		"font_color",
		"font_hover_color",
		"font_pressed_color",
		"font_focus_color",
		"font_hover_pressed_color",
	]:
		b.add_theme_color_override(k, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, 0.45))
	b.add_theme_stylebox_override("normal", box(c))
	b.add_theme_stylebox_override("hover", box(c.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", box(c.darkened(0.08), 26, 3))
	b.add_theme_stylebox_override("disabled", box(c.lerp(Color("8a7a6c"), 0.6)))
	press(b)
	b.pressed.connect(f)
	return b


static func label(text: String, sz: int, c := PAPER, outline := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if outline:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", int(sz * 0.3))
	return l


# 图标按钮。看着多大不变，小屏上周围一圈也按得到
class Tap:
	extends Button

	func _has_point(p: Vector2) -> bool:
		return Rect2(Vector2.ZERO, size).grow(maxf(0, (124 - size.x) * 0.5)).has_point(p)


static func icon(kind: String, d: float, f: Callable) -> Button:
	var b := Tap.new()
	b.custom_minimum_size = Vector2(d, d)
	b.size = Vector2(d, d)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(
			k, box(PAPER if k != "hover" else Color.WHITE, int(d * 0.34), 5, Vector2.ZERO)
		)
	b.draw.connect(func(): _icon(b, b.get_meta("k", kind), Vector2(d * 0.5, d * 0.5 - 3), d * 0.5))
	b.set_meta("k", kind)
	press(b)
	b.pressed.connect(f)
	return b


# 开关：右边一颗灯
static func toggle(text: String, sz: int, on: bool, f: Callable) -> Button:
	var b := Button.new()
	b.set_meta("on", on)
	b.custom_minimum_size = Vector2(430, 84)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(
			k, box(PAPER if k != "hover" else Color.WHITE, 26, 5, Vector2(20, 8))
		)
	b.draw.connect(
		func():
			var o: bool = b.get_meta("on")
			var y := b.size.y * 0.5 - 3
			UI.text(b, Vector2(30, y + sz * 0.36), text, sz, INK, -1, 0, b.size.x - 148)
			var x := b.size.x - 74
			b.draw_style_box(_pill(LEAF if o else Color("b9a48c")), Rect2(x - 34, y - 20, 78, 40))
			b.draw_circle(Vector2(x + (22 if o else -12), y), 25, INK, true, -1, true)
			b.draw_circle(Vector2(x + (22 if o else -12), y), 20, Color.WHITE, true, -1, true)
	)
	press(b)
	b.pressed.connect(
		func():
			b.set_meta("on", not b.get_meta("on"))
			b.queue_redraw()
			f.call(b.get_meta("on"))
	)
	return b


static func _pill(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(20)
	s.set_border_width_all(4)
	s.border_color = INK
	return s


# 音量：五格，点哪格就到哪格；用键盘时按一下加一格
static func steps(text: String, sz: int, v: float, f: Callable) -> Button:
	var b := Button.new()
	b.set_meta("v", roundi(v * 5))
	b.custom_minimum_size = Vector2(430, 84)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(
			k, box(PAPER if k != "hover" else Color.WHITE, 26, 5, Vector2(20, 8))
		)
	b.draw.connect(
		func():
			var y := b.size.y * 0.5 - 3
			UI.text(b, Vector2(30, y + sz * 0.36), text, sz, INK, -1, 0, b.size.x - 270)
			for i in 5:
				var h := 14.0 + i * 7
				b.draw_rect(Rect2(b.size.x - 230 + i * 40 - 3, y + 24 - h - 3, 32, h + 6), INK)
				b.draw_rect(
					Rect2(b.size.x - 230 + i * 40, y + 24 - h, 26, h),
					YOLK if i < b.get_meta("v") else Color("cdbb9f")
				)
	)
	press(b)
	b.pressed.connect(
		func():
			var x := b.get_local_mouse_position().x - (b.size.x - 230)
			var was: int = b.get_meta("v")
			var to := (was + 1) % 6
			if b.has_meta("tap"):
				to = 0 if x < -4 else mini(5, int(x / 40) + 1)
				to = to - 1 if to == was and to == 1 else to
			b.remove_meta("tap")
			b.set_meta("v", to)
			b.queue_redraw()
			f.call(to / 5.0)
	)
	b.gui_input.connect(
		func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed:
				b.set_meta("tap", true)
	)
	return b


# 一排档位里挑一个。点哪格就是哪格；用键盘时按一下换到下一格。dim(i) 为真的那格画淡一点
static func pick(
	text: String, sz: int, w: float, names: Array, cur: int, dim: Callable, f: Callable, x0 := 146.0
) -> Button:
	var b := Button.new()
	b.set_meta("v", cur)
	b.set_meta("k", text)
	b.custom_minimum_size = Vector2(w, 84)
	var g := (w - x0 - 16) / names.size()
	var q := sz - 6  # 几格一样大，按最长的那个来
	for n in names:
		q = mini(q, fit(n, sz - 6, g - 14))
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, box(PAPER, 26, 5, Vector2(20, 8)))
	b.draw.connect(
		func():
			var y := b.size.y * 0.5 - 3
			UI.text(b, Vector2(30, y + sz * 0.36), text, sz, INK, -1, 0, x0 - 40)
			for i in names.size():
				var on: bool = i == b.get_meta("v")
				if on:
					b.draw_style_box(_pill(YOLK), Rect2(x0 + i * g, y - 28, g - 4, 56))
				UI.text(
					b,
					Vector2(x0 + (i + 0.5) * g - 2, y + q * 0.36),
					names[i],
					q,
					INK if on or not dim.call(i) else Color("b09a84"),
					0,
					0,
					g - 14
				)
	)
	press(b)
	b.pressed.connect(
		func():
			var x := b.get_local_mouse_position().x - x0
			var to: int = (int(b.get_meta("v")) + 1) % names.size()
			if b.has_meta("tap"):
				to = clampi(int(x / g), 0, names.size() - 1) if x > -20 else b.get_meta("v")
			b.remove_meta("tap")
			b.set_meta("v", to)
			b.queue_redraw()
			f.call(to)
	)
	b.gui_input.connect(
		func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed:
				b.set_meta("tap", true)
	)
	return b


static func _icon(n: CanvasItem, k: String, c: Vector2, r: float) -> void:
	var w := r * 0.15
	var off := k.ends_with("_off")
	var a := Color(INK, 0.4 if off else 1.0)
	match k.trim_suffix("_off"):
		"music":
			n.draw_circle(c + Vector2(-0.24, 0.3) * r, r * 0.17, a, true, -1, true)
			n.draw_circle(c + Vector2(0.3, 0.18) * r, r * 0.17, a, true, -1, true)
			n.draw_line(c + Vector2(-0.1, 0.28) * r, c + Vector2(-0.1, -0.36) * r, a, w)
			n.draw_line(c + Vector2(0.44, 0.16) * r, c + Vector2(0.44, -0.48) * r, a, w)
			n.draw_line(c + Vector2(-0.16, -0.34) * r, c + Vector2(0.5, -0.46) * r, a, w * 1.7)
		"sfx":
			n.draw_colored_polygon(
				PackedVector2Array(
					[
						c + Vector2(-0.46, -0.16) * r,
						c + Vector2(-0.22, -0.16) * r,
						c + Vector2(0.04, -0.42) * r,
						c + Vector2(0.04, 0.42) * r,
						c + Vector2(-0.22, 0.16) * r,
						c + Vector2(-0.46, 0.16) * r
					]
				),
				a
			)
			if not off:
				for i in 2:
					n.draw_arc(
						c + Vector2(0.06, 0) * r, r * (0.24 + i * 0.2), -0.8, 0.8, 12, a, w, true
					)
		"full":
			for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p: Vector2 = c + s * r * 0.4
				n.draw_polyline(
					PackedVector2Array(
						[p - Vector2(s.x * r * 0.28, 0), p, p - Vector2(0, s.y * r * 0.28)]
					),
					a,
					w
				)
		"pause":
			for s in [-1, 1]:
				n.draw_rect(Rect2(c + Vector2(s * 0.2 - 0.1, -0.36) * r, Vector2(0.2, 0.72) * r), a)
		"back", "left":
			n.draw_polyline(
				PackedVector2Array(
					[
						c + Vector2(0.16, -0.36) * r,
						c + Vector2(-0.2, 0) * r,
						c + Vector2(0.16, 0.36) * r
					]
				),
				a,
				w * 1.5,
				true
			)
		"info":
			n.draw_circle(c + Vector2(0, -0.34) * r, r * 0.13, a, true, -1, true)
			n.draw_line(c + Vector2(0, -0.08) * r, c + Vector2(0, 0.44) * r, a, r * 0.2)
			n.draw_line(c + Vector2(-0.17, -0.08) * r, c + Vector2(0.08, -0.08) * r, a, r * 0.14)
			n.draw_line(c + Vector2(-0.22, 0.44) * r, c + Vector2(0.22, 0.44) * r, a, r * 0.14)
		"gear":
			for i in 8:
				var q := Vector2.from_angle(TAU * i / 8)
				n.draw_line(c + q * r * 0.26, c + q * r * 0.52, a, r * 0.2)
			n.draw_circle(c, r * 0.37, a, true, -1, true)
			n.draw_circle(c, r * 0.16, PAPER, true, -1, true)
		"hat":
			n.draw_colored_polygon(
				PackedVector2Array(
					[
						c + Vector2(-0.42, 0.3) * r,
						c + Vector2(-0.48, -0.22) * r,
						c + Vector2(-0.2, 0.0) * r,
						c + Vector2(0, -0.42) * r,
						c + Vector2(0.2, 0.0) * r,
						c + Vector2(0.48, -0.22) * r,
						c + Vector2(0.42, 0.3) * r
					]
				),
				a
			)
			n.draw_rect(Rect2(c + Vector2(-0.42, 0.36) * r, Vector2(0.84, 0.1) * r), a)
		"book":
			n.draw_rect(Rect2(c + Vector2(-0.42, -0.4) * r, Vector2(0.84, 0.8) * r), a)
			n.draw_rect(Rect2(c + Vector2(-0.33, -0.31) * r, Vector2(0.66, 0.62) * r), PAPER)
			n.draw_circle(c + Vector2(0, 0.02) * r, r * 0.22, a, true, -1, true)
			n.draw_circle(c + Vector2(0, 0.02) * r, r * 0.14, YOLK, true, -1, true)
		"tale":
			n.draw_style_box(
				_pill(a), Rect2(c + Vector2(-0.44, -0.36) * r, Vector2(0.88, 0.58) * r)
			)
			n.draw_colored_polygon(
				PackedVector2Array(
					[
						c + Vector2(-0.2, 0.16) * r,
						c + Vector2(0.08, 0.16) * r,
						c + Vector2(-0.22, 0.46) * r
					]
				),
				a
			)
			for j in 3:
				n.draw_circle(
					c + Vector2((j - 1) * 0.22, -0.07) * r, r * 0.075, PAPER, true, -1, true
				)
		"medal":
			for g in [-1, 1]:
				n.draw_colored_polygon(
					PackedVector2Array(
						[
							c + Vector2(g * 0.06, 0.1) * r,
							c + Vector2(g * 0.34, 0.0) * r,
							c + Vector2(g * 0.4, 0.5) * r,
							c + Vector2(g * 0.22, 0.38) * r,
							c + Vector2(g * 0.08, 0.54) * r
						]
					),
					RED if not off else a
				)
			n.draw_circle(c + Vector2(0, -0.12) * r, r * 0.38, a, true, -1, true)
			n.draw_circle(c + Vector2(0, -0.12) * r, r * 0.28, YOLK, true, -1, true)
			star(n, c + Vector2(0, -0.12) * r, r * 0.13, true)
		"swap":
			for g in [-1, 1]:
				var q := c + Vector2(0, g * 0.2) * r
				n.draw_line(q + Vector2(-0.36, 0) * r, q + Vector2(0.36, 0) * r, a, w * 1.2)
				n.draw_polyline(
					PackedVector2Array(
						[
							q + Vector2(g * 0.16, -0.2) * r,
							q + Vector2(g * 0.4, 0) * r,
							q + Vector2(g * 0.16, 0.2) * r
						]
					),
					a,
					w * 1.2,
					true
				)
		"skip":
			for s in [-0.32, 0.06]:
				n.draw_polyline(
					PackedVector2Array(
						[
							c + Vector2(s, -0.32) * r,
							c + Vector2(s + 0.3, 0) * r,
							c + Vector2(s, 0.32) * r
						]
					),
					a,
					w * 1.3,
					true
				)
		"right":
			n.draw_polyline(
				PackedVector2Array(
					[
						c + Vector2(-0.16, -0.36) * r,
						c + Vector2(0.2, 0) * r,
						c + Vector2(-0.16, 0.36) * r
					]
				),
				a,
				w * 1.5,
				true
			)
	if off:
		n.draw_line(c + Vector2(-0.42, -0.42) * r, c + Vector2(0.42, 0.42) * r, RED, w * 1.3, true)


# 铜板
static func coin(n: CanvasItem, p: Vector2, r: float) -> void:
	n.draw_circle(p, r * 1.14, INK, true, -1, true)
	n.draw_circle(p, r, Color("ffc62e"), true, -1, true)
	n.draw_arc(p, r * 0.8, 0, TAU, 28, Color("c8801a"), r * 0.1, true)
	n.draw_rect(Rect2(p - Vector2(r, r) * 0.34, Vector2(r, r) * 0.68), INK)
	n.draw_rect(Rect2(p - Vector2(r, r) * 0.2, Vector2(r, r) * 0.4), Color("8a4a10"))


static func star(n: CanvasItem, p: Vector2, r: float, on: bool) -> void:
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 10:
		var v := Vector2.from_angle(-PI / 2 + PI * i / 5) * (r if i % 2 == 0 else r * 0.52)
		a.append(p + v * 1.3)
		b.append(p + v)
	n.draw_colored_polygon(a, INK)
	n.draw_colored_polygon(b, YOLK if on else Color("8b5a48"))
	if on:
		n.draw_circle(p + Vector2(-0.22, -0.26) * r, r * 0.13, Color(1, 1, 1, 0.8))


# align -1 左 0 中 1 右；most 是最多能占多宽
# 一段说明，最多两行，上下居中在 p
static func para(
	n: CanvasItem, p: Vector2, s: String, sz: int, c: Color, align: int, ol: float, most: float
) -> void:
	var a := lines(s, sz, most)
	var z := sz
	for q in a:
		z = mini(z, fit(q, sz, most))
	for i in a.size():
		text(n, p + Vector2(0, (i - (a.size() - 1) * 0.5) * z * 1.15), a[i], z, c, align, ol)


static func text(
	n: CanvasItem, p: Vector2, s: String, sz: int, c: Color, align := 0, ol := 0.28, most := 0.0
) -> void:
	if most > 0:
		sz = fit(s, sz, most)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var q := p - Vector2(w * (align + 1) * 0.5, 0)
	if ol > 0:
		n.draw_string_outline(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(sz * ol), INK)
	n.draw_string(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


# 成就的小牌子：一只盘子，里面画点什么。没到手的压暗
static func badge(p: Node, art: String, at: Vector2, r: float, on := true, hide := true) -> Node2D:
	# 戴帽子的那种，脸心得在原点上
	var n := Node2D.new()
	p.add_child(n)
	var low := r * 0.28 if art.begins_with("hat") else 0.0
	n.position = at + Vector2(0, low)
	n.draw.connect(func(): _badge(n, art, Vector2(0, -low), r, on or not hide))
	n.modulate = Color.WHITE if on or hide else Color(0.62, 0.5, 0.46)
	return n


static func _badge(n: Node2D, art: String, c: Vector2, r: float, on: bool) -> void:
	var a := art.split(":")
	n.draw_circle(c, r * 1.1, INK, true, -1, true)
	n.draw_circle(c, r, YOLK if on else Color("7d5a43"), true, -1, true)
	n.draw_circle(c, r * 0.84, Color("fff6e2") if on else Color("5a3a2c"), true, -1, true)
	if not on:
		text(n, c + Vector2(0, r * 0.36), "?", int(r * 1.05), Color("a57a64"), 0, 0)
		return
	match a[0]:
		"add":
			Art.add(n, a[1], c, r * 0.8, false)
		"coin":
			coin(n, c, r * 0.5)
		"star":
			star(n, c + Vector2(0, r * 0.04), r * 0.46, true)
		"medal":
			_icon(n, "medal", c + Vector2(0, r * 0.04), r * 1.1)
		"kind":
			_kind(n, int(a[1]), c, r)
		"who", "hat":
			var dish: Dictionary = (
				Data.chars[int(a[1])] if a[0] == "who" and int(a[1]) >= 0 else Data.chars[0]
			)
			var skin: Color = dish.skin if a[1] != "-1" else Color("5e4a72")
			var o := c + Vector2(0, r * 0.1) if a[0] == "who" else Vector2.ZERO
			var q := r * (0.56 if a[0] == "who" else 0.46)
			n.draw_circle(o, q * 1.12, INK, true, -1, true)
			n.draw_circle(o, q, skin, true, -1, true)
			for k in [-1, 1]:
				n.draw_circle(o + Vector2(k * 0.32, -0.06) * q, q * 0.12, INK)
			n.draw_arc(
				o + Vector2(0, 0.16) * q, q * 0.17, 0.2, PI - 0.2, 8, INK, maxf(1.5, q * 0.09), true
			)
			if a[0] == "hat":
				Art.hat(n, a[1], q, 0.0)


# 对打、群殴、上菜、抢丸子、掌柜
static func _kind(n: CanvasItem, k: int, c: Vector2, r: float) -> void:
	var bun := func(o: Vector2, q: float, s: Color) -> void:
		n.draw_circle(o, q + r * 0.06, INK, true, -1, true)
		n.draw_circle(o, q, s, true, -1, true)
		for j in [-1, 1]:
			n.draw_circle(o + Vector2(j * 0.34, -0.05) * q, q * 0.14, INK)
	match k:
		0:
			bun.call(c + Vector2(-0.3, 0.1) * r, r * 0.3, Color("fff6ea"))
			bun.call(c + Vector2(0.32, -0.04) * r, r * 0.38, Color("ffb3c7"))
		1:
			bun.call(c + Vector2(-0.34, 0.22) * r, r * 0.22, Color("e2a65c"))
			bun.call(c + Vector2(0.34, 0.22) * r, r * 0.22, Color("a9cf7f"))
			bun.call(c + Vector2(0, -0.18) * r, r * 0.28, Color("f5d879"))
		2:
			Art._e(
				n, c + Vector2(0, 0.14) * r, Vector2(0.62, 0.3) * r + Vector2.ONE * r * 0.07, INK
			)
			Art._e(n, c + Vector2(0, 0.14) * r, Vector2(0.62, 0.3) * r, Color.WHITE)
			for j in 3:
				bun.call(
					c + Vector2((j - 1) * 0.3, -0.02 - 0.12 * int(j == 1)) * r,
					r * 0.17,
					Color("fff0c8")
				)
		3:
			n.draw_circle(c, r * 0.5, INK, true, -1, true)
			n.draw_circle(c, r * 0.44, Color("d8691c"), true, -1, true)
			for j in 7:
				n.draw_circle(c + Vector2.from_angle(j * 0.9) * r * 0.26, r * 0.05, Color("fff0c8"))
		4:
			bun.call(c + Vector2(0, 0.14) * r, r * 0.42, Color("ff9db0"))
			n.draw_set_transform(c + Vector2(0, 0.14) * r)
			Art.hat(n, "crown", r * 0.42, 0.0)
			n.draw_set_transform(Vector2.ZERO)

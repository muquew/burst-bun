class_name UI

# 按钮、字、图标的统一样子：墨线描边，像点心铺的招牌。

const INK := Color("3a1712")
const PAPER := Color("fff1d6")
const YOLK := Color("ffb52e")
const RED := Color("d8371f")
const LEAF := Color("4f9d4a")
const SEA := Color("2670a6")
const WOOD := Color("4a231c")

static var font := FontVariation.new()  # 里面的字体跟着语言换，拿着它的地方不用管
static var caps := FontVariation.new()  # 键帽上的字母：快乐体的 B 认不出来，两种语言都先用英文那种
static var tiny: Variant = null  # 测试时给个字典，缩得看不清的字会记在里面（tests/play.gd 的 text）


# 换语言都从这儿走。中文用快乐体，英文用 Lilita One；一种里没有的字到另一种里找
static func speak(code: String) -> void:
	Lang.use(code)
	var f: Array = [load("res://assets/fonts/kuaile.ttf"), load("res://assets/fonts/lilita.ttf")]
	_mix(caps, f[1], f[0])
	if not Lang.cjk():
		f.reverse()
	_mix(font, f[0], f[1])
	Data.speak()
	Feats.speak()


static func _mix(to: FontVariation, a: Font, b: Font) -> void:
	var spare: Array[Font] = [b]
	to.base_font = a
	to.fallbacks = spare


static func wide(s: String, sz: int) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


# 一行要缩太小才放得下，就折行：英文在空格处折，中文在标点后头折。
# 先试着匀成两行，两行还不够再一行行往下排
static func lines(s: String, sz: int, most: float) -> PackedStringArray:
	var best := PackedStringArray([s])
	if wide(s, sz) <= most * 1.15:
		return best
	var cuts := []
	for i in range(1, s.length()):
		if s[i - 1] in " ，。、：；！？":
			cuts.append(i)
	var low := INF
	for at in cuts:
		var two := [s.left(at).strip_edges(), s.substr(at).strip_edges()]
		var w := maxf(wide(two[0], sz), wide(two[1], sz))
		if w < low:
			low = w
			best = two
	if low <= most * 1.15 or cuts.size() < 2:
		return best
	best = []
	var from := 0
	for i in cuts.size():
		var next: int = cuts[i + 1] if i + 1 < cuts.size() else s.length()
		if wide(s.substr(from, next - from).strip_edges(), sz) > most:
			best.append(s.substr(from, cuts[i] - from).strip_edges())
			from = cuts[i]
	best.append(s.substr(from).strip_edges())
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
		z = mini(z, fit(b.text, b.get_meta("sz"), b.custom_minimum_size.x - 56))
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
				var b: StyleBox = c.get_theme_stylebox(k)
				b.content_margin_left = 18
				b.content_margin_right = 18
		c.add_theme_font_size_override("font_size", fit(c.text, z, w - 38))


# 手画的框：底色、圆角、底下多厚、里头留多少边
static func box(c: Color, r := 26, drop := 9, pad := Vector2(30, 14)) -> Doodle:
	var s := Doodle.new()
	s.bg = c
	s.rad = r
	s.drop = drop
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y + drop
	return s


# 深色的小木牌，衬在字后头
static func plate(r := 22) -> Doodle:
	var s := box(WOOD, r, 0, Vector2.ZERO)
	s.edge = 4.0
	return s


# 一根进度条，f 是满了几成
static func gauge(n: CanvasItem, r: Rect2, f: float, c := YOLK) -> void:
	var s := box(Color("6b3a2c"), int(r.size.y * 0.5), 0, Vector2.ZERO)
	s.edge = 3.5
	s.plain = true
	n.draw_style_box(s, r)
	if f > 0:
		var q := r.grow(-3.5)
		q.size.x = maxf(q.size.y, q.size.x * minf(f, 1))
		var b := box(c, int(q.size.y * 0.5), 0, Vector2.ZERO)
		b.edge = 0
		b.plain = q.size.y < 14
		n.draw_style_box(b, q)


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


# 写着一句话的牌子。黄的是要紧的，木头色的是平常的。长了分行，再长就缩一缩
static func note(s: String, sz: int, most: float, hot := true) -> Control:
	var l := lines(s, sz, most - 90)
	var w := 0.0
	for x in l:
		sz = mini(sz, fit(x, sz, most - 90))
	for x in l:
		w = maxf(w, wide(x, sz))
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(w + 84, l.size() * sz * 1.28 + 42)
	c.draw.connect(
		func():
			c.draw_style_box(box(YOLK if hot else WOOD, 28, 6), Rect2(Vector2.ZERO, c.size))
			for i in l.size():
				var y := 18 + (i + 0.5) * sz * 1.28 + sz * 0.34
				text(c, Vector2(c.size.x / 2, y), l[i], sz, INK if hot else PAPER, 0, 0)
	)
	return c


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
			Bits.put(b, "things_bun", Vector2(x + (22 if o else -12), y), 0.4)
	)
	press(b)
	b.pressed.connect(
		func():
			b.set_meta("on", not b.get_meta("on"))
			b.queue_redraw()
			f.call(b.get_meta("on"))
	)
	return b


static func _pill(c: Color) -> Doodle:
	var s := box(c, 20, 0, Vector2.ZERO)
	s.edge = 4.0
	s.plain = true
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
				var s := _pill(YOLK if i < b.get_meta("v") else Color("cdbb9f"))
				s.rad = 7
				b.draw_style_box(s, Rect2(b.size.x - 230 + i * 40 - 4, y + 24 - h - 4, 34, h + 8))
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
	_nudge(b, 5, func(to: int): f.call(to / 5.0))
	b.gui_input.connect(
		func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed:
				b.set_meta("tap", true)
	)
	return b


# 键盘和手柄的左右键就地调一格。已经到头了就回 false，手往那边挪
static func _nudge(b: Button, most: int, f: Callable) -> void:
	b.set_meta(
		"nudge",
		func(d: int) -> bool:
			var to: int = b.get_meta("v") + d
			if to < 0 or to > most:
				return false
			Snd.play("tick", 1.0 + to * 0.08)
			b.set_meta("v", to)
			b.queue_redraw()
			f.call(to)
			return true
	)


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
	_nudge(b, names.size() - 1, f)
	b.gui_input.connect(
		func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed:
				b.set_meta("tap", true)
	)
	return b


static func _icon(n: CanvasItem, k: String, c: Vector2, r: float) -> void:
	var off := k.ends_with("_off")
	var id := k.trim_suffix("_off")
	if id == "back":
		id = "left"
	var s := r / 92
	if id == "cook":  # 后厨借厨师帽的画
		Bits.put(n, "things_hat_chef", c + Vector2(0, 178 * s), s * 1.5)
	elif off and id == "sfx":  # 关了声音，喇叭里也没有声
		Bits.put(n, "things_icon_sfx_off", c, s)
	elif id != "part":  # 下载的那个圈自己画，见 main 的 _ring
		Bits.put(n, "things_icon_" + id, c, s, Color(1, 1, 1, 0.45 if off else 1.0))
	if off:
		Bits.put(n, "things_icon_cross", c, s)


# 铜板
static func coin(n: CanvasItem, p: Vector2, r: float) -> void:
	Bits.put(n, "things_coin", p, r * 1.18 / 62)


static func star(n: CanvasItem, p: Vector2, r: float, on: bool) -> void:
	Bits.put(n, "things_star%d" % int(on), p, r * 1.42 / 64)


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


# 键帽上的字，写在 p 正中
static func key(n: CanvasItem, p: Vector2, s: String, sz: int, most := 0.0) -> void:
	var w := caps.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if most > 0 and w > most:
		sz = int(sz * most / w)
		w = most
	n.draw_string(caps, p + Vector2(-w * 0.5, sz * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, INK)


# 成就的小牌子：一只盘子，里面画点什么。没到手的压暗
static func badge(p: Node, art: String, at: Vector2, r: float, on := true, hide := true) -> Node2D:
	# 戴帽子的那种，脸心得在原点上
	var n := Node2D.new()
	p.add_child(n)
	var low := r * 0.28 if art.begins_with("hat") else 0.0
	n.position = at + Vector2(0, low)
	n.draw.connect(func(): _badge(n, art, Vector2(0, -low), r, on or not hide))
	var a := art.split(":")
	if (on or not hide) and (a[0] == "who" and int(a[1]) >= 0 or a[0] == "hat"):  # 有名有姓的，画本人
		var v := BlobView.new().init(Data.chars[int(a[1]) if a[0] == "who" else 0])
		v.hat = a[1] if a[0] == "hat" else ""
		v.rd = r * (0.46 if a[0] == "hat" else 0.56)
		v.aim = Vector2(0, 0.3)
		v.position = Vector2(0, 0.0 if a[0] == "hat" else r * 0.06)
		n.add_child(v)
		v.animate(0, v.rd)
	n.modulate = Color.WHITE if on or hide else Color(0.62, 0.5, 0.46)
	return n


static func _badge(n: Node2D, art: String, c: Vector2, r: float, on: bool) -> void:
	var a := art.split(":")
	Bits.put(n, "things_badge%d" % int(on), c, r * 1.1 / 65)
	if not on:
		text(n, c + Vector2(0, r * 0.36), "?", int(r * 1.05), Color("a57a64"), 0, 0)
		return
	match a[0]:
		"add":
			Art.add(n, a[1], c, r * 0.94, false)
		"coin":
			coin(n, c, r * 0.5)
		"star":
			star(n, c + Vector2(0, r * 0.04), r * 0.42, true)
		"medal":
			_icon(n, "medal", c + Vector2(0, r * 0.04), r * 1.1)
		"kind":
			Bits.put(n, "things_kind" + a[1], c, r / 59)
		"who":
			if int(a[1]) < 0:  # 影子掌柜
				Art.bun(n, c + Vector2(0, r * 0.06), r * 0.58, Color("5e4a72"))

class_name UI
# 按钮、字、图标的统一样子：墨线描边，像点心铺的招牌。

const INK := Color("3a1712")
const PAPER := Color("fff1d6")
const YOLK := Color("ffb52e")
const RED := Color("d8371f")
const LEAF := Color("4f9d4a")
static var font: Font

static func box(c: Color, r := 26, drop := 9, pad := Vector2(30, 14)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(6); s.border_color = INK; s.border_width_bottom = 6 + drop; s.corner_detail = 10
	s.content_margin_left = pad.x; s.content_margin_right = pad.x; s.content_margin_top = pad.y; s.content_margin_bottom = pad.y + drop; return s

static func press(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.resized.connect(func(): b.pivot_offset = b.size * .5)
	b.button_down.connect(func(): var t := b.create_tween(); t.tween_property(b, "scale", Vector2(1.06, .9), .06))
	b.button_up.connect(func(): var t := b.create_tween(); t.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); t.tween_property(b, "scale", Vector2.ONE, .5))
	b.pressed.connect(func(): Snd.play("click"))

static func btn(text: String, sz: int, c: Color, f: Callable) -> Button:
	var b := Button.new(); b.text = text; b.add_theme_font_override("font", font); b.add_theme_font_size_override("font_size", sz)
	var ink := PAPER if c.get_luminance() < .42 else INK
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, .45))
	b.add_theme_stylebox_override("normal", box(c)); b.add_theme_stylebox_override("hover", box(c.lightened(.12))); b.add_theme_stylebox_override("pressed", box(c.darkened(.08), 26, 3)); b.add_theme_stylebox_override("disabled", box(c.lerp(Color("8a7a6c"), .6)))
	press(b); b.pressed.connect(f); return b

static func label(text: String, sz: int, c := PAPER, outline := true) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if outline: l.add_theme_color_override("font_outline_color", INK); l.add_theme_constant_override("outline_size", int(sz * .3))
	return l

static func icon(kind: String, d: float, f: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(d, d); b.size = Vector2(d, d)
	for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, box(PAPER if k != "hover" else Color.WHITE, int(d * .34), 5, Vector2.ZERO))
	b.draw.connect(func(): _icon(b, b.get_meta("k", kind), Vector2(d * .5, d * .5 - 3), d * .5)); b.set_meta("k", kind); press(b); b.pressed.connect(f); return b

static func toggle(text: String, sz: int, on: bool, f: Callable) -> Button: # 开关：右边一颗灯
	var b := Button.new(); b.set_meta("on", on); b.custom_minimum_size = Vector2(430, 84)
	for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, box(PAPER if k != "hover" else Color.WHITE, 26, 5, Vector2(20, 8)))
	b.draw.connect(func(): var o: bool = b.get_meta("on"); var y := b.size.y * .5 - 3; UI.text(b, Vector2(30, y + sz * .36), text, sz, INK, -1, 0); var x := b.size.x - 74; b.draw_style_box(_pill(LEAF if o else Color("b9a48c")), Rect2(x - 34, y - 20, 78, 40)); b.draw_circle(Vector2(x + (22 if o else -12), y), 25, INK, true, -1, true); b.draw_circle(Vector2(x + (22 if o else -12), y), 20, Color.WHITE, true, -1, true))
	press(b); b.pressed.connect(func(): b.set_meta("on", not b.get_meta("on")); b.queue_redraw(); f.call(b.get_meta("on"))); return b

static func _pill(c: Color) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(20); s.set_border_width_all(4); s.border_color = INK; return s

static func steps(text: String, sz: int, v: float, f: Callable) -> Button: # 音量：五格，点哪格就到哪格；用键盘时按一下加一格
	var b := Button.new(); b.set_meta("v", roundi(v * 5)); b.custom_minimum_size = Vector2(430, 84)
	for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, box(PAPER if k != "hover" else Color.WHITE, 26, 5, Vector2(20, 8)))
	b.draw.connect(func():
		var y := b.size.y * .5 - 3; UI.text(b, Vector2(30, y + sz * .36), text, sz, INK, -1, 0)
		for i in 5: var h := 14.0 + i * 7; b.draw_rect(Rect2(b.size.x - 230 + i * 40 - 3, y + 24 - h - 3, 32, h + 6), INK); b.draw_rect(Rect2(b.size.x - 230 + i * 40, y + 24 - h, 26, h), YOLK if i < b.get_meta("v") else Color("cdbb9f")))
	press(b); b.pressed.connect(func():
		var x := b.get_local_mouse_position().x - (b.size.x - 230); var was: int = b.get_meta("v"); var to := (was + 1) % 6
		if b.has_meta("tap"): to = 0 if x < -4 else mini(5, int(x / 40) + 1); to = to - 1 if to == was and to == 1 else to
		b.remove_meta("tap"); b.set_meta("v", to); b.queue_redraw(); f.call(to / 5.0))
	b.gui_input.connect(func(e: InputEvent): if e is InputEventMouseButton and e.pressed: b.set_meta("tap", true))
	return b

static func _icon(n: Control, k: String, c: Vector2, r: float) -> void:
	var w := r * .15; var off := k.ends_with("_off"); var a := Color(INK, .4 if off else 1.0)
	match k.trim_suffix("_off"):
		"music":
			n.draw_circle(c + Vector2(-.24, .3) * r, r * .17, a, true, -1, true); n.draw_circle(c + Vector2(.3, .18) * r, r * .17, a, true, -1, true)
			n.draw_line(c + Vector2(-.1, .28) * r, c + Vector2(-.1, -.36) * r, a, w); n.draw_line(c + Vector2(.44, .16) * r, c + Vector2(.44, -.48) * r, a, w); n.draw_line(c + Vector2(-.16, -.34) * r, c + Vector2(.5, -.46) * r, a, w * 1.7)
		"sfx":
			n.draw_colored_polygon(PackedVector2Array([c + Vector2(-.46, -.16) * r, c + Vector2(-.22, -.16) * r, c + Vector2(.04, -.42) * r, c + Vector2(.04, .42) * r, c + Vector2(-.22, .16) * r, c + Vector2(-.46, .16) * r]), a)
			if not off:
				for i in 2: n.draw_arc(c + Vector2(.06, 0) * r, r * (.24 + i * .2), -.8, .8, 12, a, w, true)
		"full":
			for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: var p: Vector2 = c + s * r * .4; n.draw_polyline(PackedVector2Array([p - Vector2(s.x * r * .28, 0), p, p - Vector2(0, s.y * r * .28)]), a, w)
		"pause":
			for s in [-1, 1]: n.draw_rect(Rect2(c + Vector2(s * .2 - .1, -.36) * r, Vector2(.2, .72) * r), a)
		"back", "left": n.draw_polyline(PackedVector2Array([c + Vector2(.16, -.36) * r, c + Vector2(-.2, 0) * r, c + Vector2(.16, .36) * r]), a, w * 1.5, true)
		"gear":
			for i in 8: var q := Vector2.from_angle(TAU * i / 8); n.draw_line(c + q * r * .26, c + q * r * .52, a, r * .2)
			n.draw_circle(c, r * .37, a, true, -1, true); n.draw_circle(c, r * .16, PAPER, true, -1, true)
		"hat": n.draw_colored_polygon(PackedVector2Array([c + Vector2(-.42, .3) * r, c + Vector2(-.48, -.22) * r, c + Vector2(-.2, .0) * r, c + Vector2(0, -.42) * r, c + Vector2(.2, .0) * r, c + Vector2(.48, -.22) * r, c + Vector2(.42, .3) * r]), a); n.draw_rect(Rect2(c + Vector2(-.42, .36) * r, Vector2(.84, .1) * r), a)
		"book": n.draw_rect(Rect2(c + Vector2(-.42, -.4) * r, Vector2(.84, .8) * r), a); n.draw_rect(Rect2(c + Vector2(-.33, -.31) * r, Vector2(.66, .62) * r), PAPER); n.draw_circle(c + Vector2(0, .02) * r, r * .22, a, true, -1, true); n.draw_circle(c + Vector2(0, .02) * r, r * .14, YOLK, true, -1, true)
		"tale": n.draw_style_box(_pill(a), Rect2(c + Vector2(-.44, -.36) * r, Vector2(.88, .58) * r)); n.draw_colored_polygon(PackedVector2Array([c + Vector2(-.2, .16) * r, c + Vector2(.08, .16) * r, c + Vector2(-.22, .46) * r]), a); for j in 3: n.draw_circle(c + Vector2((j - 1) * .22, -.07) * r, r * .075, PAPER, true, -1, true)
		"skip":
			for s in [-.32, .06]: n.draw_polyline(PackedVector2Array([c + Vector2(s, -.32) * r, c + Vector2(s + .3, 0) * r, c + Vector2(s, .32) * r]), a, w * 1.3, true)
		"right": n.draw_polyline(PackedVector2Array([c + Vector2(-.16, -.36) * r, c + Vector2(.2, 0) * r, c + Vector2(-.16, .36) * r]), a, w * 1.5, true)
	if off: n.draw_line(c + Vector2(-.42, -.42) * r, c + Vector2(.42, .42) * r, RED, w * 1.3, true)

static func coin(n: CanvasItem, p: Vector2, r: float) -> void: # 铜板
	n.draw_circle(p, r * 1.14, INK, true, -1, true); n.draw_circle(p, r, Color("ffc62e"), true, -1, true); n.draw_arc(p, r * .8, 0, TAU, 28, Color("c8801a"), r * .1, true); n.draw_rect(Rect2(p - Vector2(r, r) * .34, Vector2(r, r) * .68), INK); n.draw_rect(Rect2(p - Vector2(r, r) * .2, Vector2(r, r) * .4), Color("8a4a10"))

static func star(n: CanvasItem, p: Vector2, r: float, on: bool) -> void:
	var a := PackedVector2Array(); var b := PackedVector2Array()
	for i in 10: var v := Vector2.from_angle(-PI / 2 + PI * i / 5) * (r if i % 2 == 0 else r * .52); a.append(p + v * 1.3); b.append(p + v)
	n.draw_colored_polygon(a, INK); n.draw_colored_polygon(b, YOLK if on else Color("8b5a48"))
	if on: n.draw_circle(p + Vector2(-.22, -.26) * r, r * .13, Color(1, 1, 1, .8))

static func text(n: CanvasItem, p: Vector2, s: String, sz: int, c: Color, align := 0, ol := .28) -> void: # align -1 左 0 中 1 右
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var q := p - Vector2(w * (align + 1) * .5, 0)
	if ol > 0: n.draw_string_outline(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(sz * ol), INK)
	n.draw_string(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

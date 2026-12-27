class_name Logo
extends Control
signal poked  # 被戳爆了

# 标题：中文是“撑”和“爆”，英文是 BURST 和 BUN。后面那个自己一直在憋，憋到顶就炸一下再长回来。
var t := 0.0
var bits: Array = []
var k := 1.0
var sz := 260.0
var crumbs := Node2D.new()
var jab := 0  # 这一轮被手指戳了几下
var hot_at := Vector2.ZERO  # 会爆的那个词在哪、多大
var hot_r := Vector2.ONE


func _ready() -> void:
	var a := Control.new()
	a.size = Vector2(sz * 2.9, sz * 1.1)
	a.position = a.size * -0.5
	add_child(a)
	a.gui_input.connect(
		func(e):
			if (
				e is InputEventMouseButton
				and e.pressed
				and e.button_index == 1
				and absf(e.position.x - a.size.x * 0.5 - hot_at.x) < hot_r.x
			):
				_jab()
	)
	Ink.use(crumbs)
	add_child(crumbs)
	crumbs.draw.connect(
		func():
			for b in bits:
				Ink.dot(crumbs, b[0], b[2] * minf(1, b[3] * 3) + 3, UI.INK)
				Ink.dot(crumbs, b[0], b[2] * minf(1, b[3] * 3), Color("ff7a2e"))
	)


# 戳一下胖一圈，四五下就爆
func _jab() -> void:
	jab += 1
	t += minf(0.75, 4.18 - fmod(t, 4.2)) if jab < 5 else 4.2 - fmod(t, 4.2) + 0.001
	k += 0.16
	Snd.play("hit", 0.8 + jab * 0.12)
	if jab >= 5:
		_bang()


func _bang() -> void:
	var mine := jab > 0
	jab = 0
	k = 0.3
	for i in 26 if not mine else 60:
		var a := randf() * TAU
		bits.append(
			[
				hot_at,
				Vector2.from_angle(a) * randf_range(200, 760 if not mine else 1300),
				randf_range(5, 16 if not mine else 24),
				randf_range(0.4, 0.9)
			]
		)
	if mine:
		Snd.play("burst")
		poked.emit()


func _process(dt: float) -> void:
	var was := fmod(t, 4.2)
	t += dt
	var now := fmod(t, 4.2)
	if now < was:
		_bang()
	var goal := 1.0 + 0.34 * pow(clampf((now - 1.2) / 3.0, 0, 1), 2)
	k = lerpf(k, goal, 1 - exp(-9 * dt))
	for b in bits:
		b[1] += Vector2(0, 1300) * dt
		b[0] += b[1] * dt
		b[3] -= dt
	bits = bits.filter(func(b): return b[3] > 0)
	queue_redraw()
	crumbs.queue_redraw()


func _glyph(s: String, at: Vector2, sc: Vector2, rot: float, c: Color) -> void:
	var f := UI.font
	var z := int(sz)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var p := Vector2(-w * 0.5, sz * 0.36)
	draw_set_transform(at + Vector2(0, sz * 0.05), rot, sc)
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(sz * 0.2), UI.INK)
	draw_set_transform(at, rot, sc)
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(sz * 0.2), UI.INK)
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(sz * 0.055), Color.WHITE)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var hot := clampf((k - 1) / 0.3, 0, 1)
	var j := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * hot * hot * 7
	# 两个词并排，合起来居中
	var a := Lang.t("title.cold")
	var b := Lang.t("title.hot")
	var wa := UI.wide(a, int(sz))
	var wb := UI.wide(b, int(sz))
	var u := minf(1, sz * 2.5 / (wa + wb))
	var gap := sz * (0.04 if a.length() == 1 else 0.11)
	var x := -(wa + wb) * u * 0.5
	hot_at = Vector2(x + (wa + wb * 0.5) * u + gap, 0)
	hot_r = Vector2(wb * u, sz * u) * 0.5
	_glyph(
		a,
		Vector2(x + wa * u * 0.5 - gap, 0),
		Vector2(1 + sin(t * 2) * 0.025, 1 - sin(t * 2) * 0.025) * u,
		-0.05,
		UI.PAPER
	)
	_glyph(b, hot_at + j, Vector2(k, k) * u, 0.05 + j.x * 0.004, UI.YOLK.lerp(Color("ff3f22"), hot))

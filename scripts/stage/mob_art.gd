class_name MobArt
extends SubViewport
# 小怪、盘子、丸子、小碟的图：开场画一次，之后每帧只贴图。一格 160，身子半径 60。
const C := 160.0
const ROW := {xiao = 0, dou = 1, pao = 2, gao = 3, gai = 4, tang = 5}
const INK := Color("2b1412")
var pen := Node2D.new()


func _init() -> void:
	size = Vector2i(int(C) * 5, int(C) * 9)
	transparent_bg = true
	set("disable_3d", true)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(pen)
	pen.draw.connect(_paint)


func _paint() -> void:
	for k in ROW:
		for f in 3:
			_mob(k, Vector2(f + 0.5, ROW[k] + 0.5) * C, f)
	_plate(Vector2(3.5, 0.5) * C)
	_lid(Vector2(3.5, 1.5) * C)
	_ball(Vector2(4, 3) * C)
	for i in Sim.DISH.size():
		Art.add(pen, Sim.DISH[i], Vector2(i + 0.5, 6.5) * C, 62)
	for i in 5:
		_icon(["duel", "wave", "serve", "ball", "boss"][i], Vector2(i + 0.5, 7.5) * C)
	_coin(Vector2(0.5, 8.5) * C)


func _c(p: Vector2, r: float, c: Color) -> void:
	pen.draw_circle(p, r, c, true, -1, true)


func _body(p: Vector2, r: float, c: Color) -> void:
	_c(p, r + 5, INK)
	_c(p, r, c.darkened(0.16))
	_c(p + Vector2(-3, -4), r * 0.9, c)
	_c(p + Vector2(-r * 0.34, -r * 0.42), r * 0.14, Color(1, 1, 1, 0.85))


# 0 平常 1 害怕 2 张嘴扑人
func _face(p: Vector2, f: int, k := 1.0) -> void:
	for s in [-1, 1]:
		var e := p + Vector2(s * 19, -4) * k
		if f == 1:
			_c(e, 12 * k, INK)
			_c(e, 9.5 * k, Color.WHITE)
			_c(e, 4 * k, INK)
		else:
			_c(e, 7 * k, INK)
			_c(e + Vector2(-2, -3) * k, 2.4 * k, Color.WHITE)
			# 凶巴巴的眉毛
			if f == 2 or f == 0:
				pen.draw_line(
					e + Vector2(-s * 9, -9) * k, e + Vector2(s * 8, -15) * k, INK, 5 * k, true
				)
		_c(p + Vector2(s * 32, 9) * k, 7 * k, Color(1, 0.35, 0.35, 0.4))
	if f == 2:
		_c(p + Vector2(0, 19) * k, 13 * k, INK)
		_c(p + Vector2(0, 24) * k, 7 * k, Color("e4555c"))
	elif f == 1:
		pen.draw_arc(p + Vector2(0, 26) * k, 9 * k, PI * 1.1, PI * 1.9, 8, INK, 5 * k, true)
	else:
		pen.draw_arc(p + Vector2(0, 11) * k, 8 * k, 0.3, PI - 0.3, 8, INK, 5 * k, true)


func _mob(k: String, o: Vector2, f: int) -> void:
	if k != "gao":
		for s in [-1, 1]:
			_c(o + Vector2(s * 24, 56), 14, INK)
			_c(o + Vector2(s * 24, 56), 10, Color("b99a7c"))
	match k:
		"xiao":
			_body(o, 58, Color("fbeedb"))
			for i in 7:
				var a := -PI / 2 + (i - 3) * 0.3
				pen.draw_line(
					o + Vector2(0, -58) + Vector2.from_angle(a) * 3,
					o + Vector2.from_angle(a) * 36,
					Color("d9bd98"),
					5,
					true
				)
			_c(o + Vector2(0, -57), 10, INK)
			_c(o + Vector2(0, -57), 7, Color("fbeedb"))
			_face(o + Vector2(0, 8), f)
		"dou":
			for q in [[Vector2(0, -26), 40], [Vector2(0, 22), 46]]:
				_c(o + q[0], q[1] + 5, INK)
			for q in [[Vector2(0, -26), 40], [Vector2(0, 22), 46]]:
				_c(o + q[0], q[1], Color("d8a35c"))
			for i in 5:
				for j in 6:
					if (i + j) % 2:
						_c(o + Vector2(i * 14 - 28, j * 15 - 40), 2.6, Color("a9743a"))
			_c(o + Vector2(-13, -40), 6, Color(1, 1, 1, 0.7))
			_face(o + Vector2(0, 14), f, 0.9)
			if f == 2:
				_c(o + Vector2(0, 32), 15, INK)
				_c(o + Vector2(0, 32), 10, Color("5d2119"))
		"pao":
			var w := 38.0
			pen.draw_style_box(
				_box(Color("e2281c"), 20), Rect2(o - Vector2(w, 50), Vector2(w * 2, 104))
			)
			for y in [-34.0, 38.0]:
				pen.draw_rect(
					Rect2(o + Vector2(-w + 4, y - 6), Vector2(w * 2 - 8, 11)), Color("ffc62e")
				)
			pen.draw_arc(o + Vector2(12, -52), 16, PI, TAU * 0.9, 10, INK, 7, true)
			pen.draw_line(
				o + Vector2(-22, -20), o + Vector2(-22, 22), Color(1, 1, 1, 0.35), 7, true
			)
			_face(o + Vector2(0, 2), f, 0.82)
		"gao":
			pen.draw_style_box(
				_box(Color("fff8ea"), 26), Rect2(o - Vector2(66, 48), Vector2(132, 100))
			)
			pen.draw_rect(Rect2(o + Vector2(-52, 34), Vector2(104, 8)), Color("e6d6bd"))
			_c(o + Vector2(0, -32), 9, Color("d8202a"))
			for s in [-1, 1]:
				_c(o + Vector2(s * 16, -32), 5, Color("d8202a"))
			_face(o + Vector2(0, 4), f, 1.1)
		"gai":
			_body(o, 56, Color("c9d8a0"))
			pen.draw_arc(o, 50, PI * 1.1, PI * 1.9, 16, Color("9db06a"), 8, true)
			_face(o + Vector2(0, 6), f)
		"tang":
			_body(o, 58, Color("ff9fbb"))
			pen.draw_colored_polygon(
				PackedVector2Array(
					[
						o + Vector2(-20, -54),
						o + Vector2(-4, -26),
						o + Vector2(8, -40),
						o + Vector2(22, -53),
						o + Vector2(0, -60)
					]
				),
				Color("2b2430")
			)
			_face(o + Vector2(0, 8), f)


func _box(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_border_width_all(6)
	s.border_color = INK
	s.corner_detail = 10
	return s


func _plate(o: Vector2) -> void:
	_c(o + Vector2(0, 5), 66, INK)
	_c(o, 64, Color("fffaf0"))
	pen.draw_arc(o, 54, 0, TAU, 48, Color("3a6fb5"), 5, true)
	_c(o, 45, Color("ece3d2"))
	pen.draw_arc(o, 40, 3.6, 4.6, 14, Color(1, 1, 1, 0.9), 5, true)


# 锅盖，正面朝右
func _lid(o: Vector2) -> void:
	pen.draw_set_transform(o, 0, Vector2(0.34, 1))
	_c(Vector2.ZERO, 72, INK)
	_c(Vector2.ZERO, 66, Color("9aa3ad"))
	_c(Vector2(-14, -10), 48, Color("c6ced6"))
	pen.draw_set_transform(Vector2.ZERO)
	_c(o + Vector2(22, 0), 13, INK)
	_c(o + Vector2(22, 0), 9, Color("5a3324"))


# 大肉丸，占两格宽
func _ball(o: Vector2) -> void:
	_c(o, 140, INK)
	_c(o, 132, Color("8a4526"))
	_c(o + Vector2(-10, -12), 118, Color("b0623a"))
	var g := RandomNumberGenerator.new()
	g.seed = 3
	for i in 46:
		var p := Vector2.from_angle(g.randf() * TAU) * sqrt(g.randf()) * 116
		_c(o + p, g.randf_range(4, 13), Color("7a3a20") if i % 2 else Color("cf8450"))
	for i in 9:
		var p := Vector2.from_angle(i * 2.4) * (30 + i * 9)
		pen.draw_line(o + p, o + p + Vector2.from_angle(i) * 18, Color("6fae4a"), 8, true)
	pen.draw_arc(o + Vector2(-8, -8), 96, 3.7, 4.6, 16, Color(1, 0.9, 0.8, 0.55), 13, true)


# 地图上每关是什么玩法
func _icon(k: String, o: Vector2) -> void:
	match k:
		"duel":
			for s in [-1, 1]:
				pen.draw_line(o + Vector2(-s * 38, 40), o + Vector2(s * 34, -42), INK, 24, true)
				pen.draw_line(
					o + Vector2(-s * 38, 40),
					o + Vector2(s * 34, -42),
					Color("e8b45a") if s > 0 else Color("d8371f"),
					13,
					true
				)
		"wave":
			for q in [[Vector2(-28, 14), 26], [Vector2(28, 14), 26], [Vector2(0, -20), 30]]:
				_body(o + q[0], q[1], Color("fbeedb"))
				for s in [-1, 1]:
					_c(o + q[0] + Vector2(s * 9, 0), 4, INK)
		"serve":
			_c(o + Vector2(0, 26), 0, INK)
			pen.draw_set_transform(o + Vector2(0, 26), 0, Vector2(1, 0.3))
			_c(Vector2.ZERO, 58, INK)
			_c(Vector2.ZERO, 51, Color("fffaf0"))
			pen.draw_set_transform(Vector2.ZERO)
			pen.draw_arc(o + Vector2(0, 16), 38, PI, TAU, 24, INK, 10, true)
			pen.draw_colored_polygon(arc_poly(o + Vector2(0, 16), 36), Color("ffb52e"))
			_c(o + Vector2(0, -28), 8, INK)
		"ball":
			pen.draw_colored_polygon(_bowl(o + Vector2(0, 6), 50), INK)
			pen.draw_colored_polygon(_bowl(o + Vector2(0, 8), 42), Color("3a6fb5"))
			_c(o + Vector2(0, -12), 29, INK)
			_c(o + Vector2(0, -12), 23, Color("b0623a"))
			_c(o + Vector2(-8, -20), 6, Color("e2a070"))
		"boss":
			var p := PackedVector2Array(
				[
					o + Vector2(-48, 34),
					o + Vector2(-54, -28),
					o + Vector2(-24, -4),
					o + Vector2(0, -46),
					o + Vector2(24, -4),
					o + Vector2(54, -28),
					o + Vector2(48, 34),
				]
			)
			pen.draw_colored_polygon(p, Color("ffc62e"))
			p.append(p[0])
			pen.draw_polyline(p, INK, 9, true)
			_c(o + Vector2(0, 14), 9, Color("d8202a"))


static func arc_poly(o: Vector2, r: float, from := PI) -> PackedVector2Array:
	var a := PackedVector2Array()
	for i in 17:
		a.append(o + Vector2.from_angle(from + PI * i / 16.0) * r)
	return a


func _bowl(o: Vector2, r: float) -> PackedVector2Array:
	return arc_poly(o, r, 0.0)


func _coin(o: Vector2) -> void:
	_c(o + Vector2(0, 4), 62, INK)
	_c(o, 60, Color("d8962a"))
	_c(o, 50, Color("ffc62e"))
	pen.draw_arc(o, 40, 3.5, 4.8, 12, Color(1, 1, 0.8, 0.9), 7, true)
	pen.draw_rect(Rect2(o - Vector2(17, 17), Vector2(34, 34)), INK)
	pen.draw_rect(Rect2(o - Vector2(11, 11), Vector2(22, 22)), Color("8a4a10"))


# ---- 贴图 ----
# r 是身子画多大
func cell(n: CanvasItem, x: int, y: int, p: Vector2, r: float, m := Color.WHITE, w := 1) -> void:
	var h := r * C / 120.0 * w
	n.draw_texture_rect_region(
		get_texture(),
		Rect2(p - Vector2(h, h), Vector2(h, h) * 2),
		Rect2(x * C, y * C, C * w, C * w),
		m
	)


func mob(n: CanvasItem, q: Sim.Mob, time: float) -> void:
	var r := q.r()
	var f := (
		1
		if q.fat > 0.55 or q.doom > 0
		else (
			2
			if (
				q.charge >= 0
				or q.fuse > 0
				or (
					q.kind in ["xiao", "tang"]
					and q.came
					and q.vel.length() > 60
					and fposmod(q.t + q.uid * 0.3, 2.2) < 0.7
				)
			)
			else 0
		)
	)
	var hop := absf(sin(q.t * 9 + q.uid)) * 7 * clampf(q.vel.length() / 150, 0, 1)
	var sq := 1 + 0.09 * sin(q.t * 18 + q.uid) * clampf(q.vel.length() / 150, 0, 1)
	var j := Vector2(sin(time * 61 + q.uid), cos(time * 53 + q.uid)) * 4 * q.fat
	if q.fuse > 0:
		sq = 1 + 0.16 * sin(time * 40)
	var m := Color(1, 1, 1).lerp(Color(1, 0.5, 0.42), q.fat * 0.8) * (1 + q.flash * 0.5)
	m.a = 1.0
	if q.kind == "tang" or q.fuse > 0 and fmod(time, 0.16) < 0.08:
		m = m * 1.0 if q.fuse <= 0 else Color(1.7, 1.3, 1)
	n.draw_set_transform(
		q.pos + j - Vector2(0, hop), clampf(q.vel.x / 900, -0.25, 0.25), Vector2(sq, 2 - sq)
	)
	cell(n, f, ROW[q.kind], Vector2.ZERO, r, m)
	n.draw_set_transform(Vector2.ZERO)
	if q.kind == "gai":
		n.draw_set_transform(q.pos + q.aim * r * 0.92 - Vector2(0, hop), q.aim.angle())
		cell(n, 3, 1, Vector2.ZERO, r * 0.95)
		n.draw_set_transform(Vector2.ZERO)

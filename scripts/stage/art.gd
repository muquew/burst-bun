class_name Art
# 手画的小东西：行头和配料。全用圆、线、多边形拼，不用贴图。
const INK := Color("2b1412")


static func _e(n: CanvasItem, p: Vector2, r: Vector2, c: Color, rot := 0.0) -> void:
	n.draw_set_transform(p, rot, Vector2(1, r.y / r.x))
	n.draw_circle(Vector2.ZERO, r.x, c, true, -1, true)
	n.draw_set_transform(Vector2.ZERO)


static func _poly(n: CanvasItem, pts: Array, at: Vector2, k: float, c: Color, w := 0.05) -> void:
	var q := PackedVector2Array()
	for p in pts:
		q.append(at + p * k)
	n.draw_colored_polygon(q, c)
	q.append(q[0])
	n.draw_polyline(q, INK, maxf(1.5, w * k), true)


# 戴在头上：o 是头顶那一点，R 是身体半径，t 用来轻轻晃
static func hat(n: CanvasItem, id: String, rad: float, t: float, face := Vector2.ZERO) -> void:
	var o := Vector2(0, -0.9) * rad
	var w := maxf(1.5, 0.05 * rad)
	var sw := sin(t * 2.4)
	match id:
		"chef":
			for p in [Vector2(-0.24, -0.42), Vector2(0.24, -0.42), Vector2(0, -0.54)]:
				n.draw_circle(o + p * rad, 0.24 * rad + w, INK, true, -1, true)
			for p in [Vector2(-0.24, -0.42), Vector2(0.24, -0.42), Vector2(0, -0.54)]:
				n.draw_circle(o + p * rad, 0.24 * rad, Color("fffaf0"), true, -1, true)
			_poly(
				n,
				[
					Vector2(-0.3, -0.34),
					Vector2(0.3, -0.34),
					Vector2(0.32, 0.06),
					Vector2(-0.32, 0.06),
				],
				o,
				rad,
				Color("fffaf0")
			)
			n.draw_rect(
				Rect2(o + Vector2(-0.28, -0.4) * rad, Vector2(0.56, 0.14) * rad), Color("fffaf0")
			)
			n.draw_line(
				o + Vector2(-0.3, -0.04) * rad,
				o + Vector2(0.3, -0.04) * rad,
				Color("d8371f"),
				w * 1.6
			)
		"flower":
			var c := o + Vector2(0.42, 0.12) * rad
			for i in 5:
				var a := TAU * i / 5 + sw * 0.1
				n.draw_circle(
					c + Vector2.from_angle(a) * 0.14 * rad,
					0.125 * rad + w * 0.8,
					INK,
					true,
					-1,
					true
				)
			for i in 5:
				var a := TAU * i / 5 + sw * 0.1
				n.draw_circle(
					c + Vector2.from_angle(a) * 0.14 * rad,
					0.125 * rad,
					Color("ff5470"),
					true,
					-1,
					true
				)
			n.draw_circle(c, 0.09 * rad, Color("ffd84d"), true, -1, true)
		"shades":
			var c := face + Vector2(0, -0.06) * rad
			for k in [-1, 1]:
				_poly(
					n,
					[
						Vector2(k * 0.04, -0.1),
						Vector2(k * 0.42, -0.13),
						Vector2(k * 0.39, 0.1),
						Vector2(k * 0.16, 0.14),
					],
					c,
					rad,
					Color("1a1622")
				)
				n.draw_line(
					c + Vector2(k * 0.13, -0.06) * rad,
					c + Vector2(k * 0.22, 0.06) * rad,
					Color(1, 1, 1, 0.5),
					w
				)
			n.draw_line(
				c + Vector2(-0.06, -0.09) * rad, c + Vector2(0.06, -0.09) * rad, INK, w * 1.6
			)
		"band":
			var p := PackedVector2Array()
			for i in 13:
				var a := lerpf(-PI * 0.86, -PI * 0.14, i / 12.0)
				p.append(Vector2(cos(a) * 0.97, sin(a) * 0.8 + 0.02) * rad)
			n.draw_polyline(p, INK, 0.2 * rad, true)
			n.draw_polyline(p, Color("e23b2e"), 0.13 * rad, true)
			n.draw_circle(Vector2(0, -0.78) * rad, 0.1 * rad, Color("fff3dc"), true, -1, true)
			n.draw_circle(Vector2(0, -0.78) * rad, 0.055 * rad, Color("e23b2e"), true, -1, true)
			for k in 2:
				var b := Vector2(0.86, -0.42) * rad
				n.draw_line(b, b + Vector2(0.3, -0.02 + k * 0.2 + sw * 0.05) * rad, INK, 0.13 * rad)
				n.draw_line(
					b,
					b + Vector2(0.28, -0.02 + k * 0.2 + sw * 0.05) * rad,
					Color("e23b2e"),
					0.07 * rad
				)
		"scarf":
			var p := PackedVector2Array()
			for i in 13:
				var a := lerpf(PI * 0.1, PI * 0.9, i / 12.0)
				p.append(Vector2(cos(a) * 0.95, sin(a) * 0.62 + 0.16) * rad)
			n.draw_polyline(p, INK, 0.28 * rad, true)
			n.draw_polyline(p, Color("3f8fd0"), 0.2 * rad, true)
			for i in range(1, 12, 2):
				n.draw_circle(p[i], 0.045 * rad, Color("fff3dc"))
			_poly(
				n,
				[
					Vector2(0.4, 0.62),
					Vector2(0.62, 0.56),
					Vector2(0.7 + sw * 0.03, 1.0),
					Vector2(0.46 + sw * 0.03, 1.04),
				],
				Vector2.ZERO,
				rad,
				Color("3f8fd0")
			)
		"duck":
			var c := o + Vector2(0, -0.16 + sw * 0.02) * rad
			_e(n, c, Vector2(0.3, 0.22) * rad + Vector2.ONE * w, INK)
			n.draw_circle(c + Vector2(0.16, -0.22) * rad, 0.17 * rad + w, INK, true, -1, true)
			_e(n, c, Vector2(0.3, 0.22) * rad, Color("ffd42e"))
			n.draw_circle(
				c + Vector2(0.16, -0.22) * rad, 0.17 * rad, Color("ffd42e"), true, -1, true
			)
			_poly(
				n,
				[Vector2(0.31, -0.27), Vector2(0.48, -0.21), Vector2(0.31, -0.15)],
				c,
				rad,
				Color("ff7a1f")
			)
			n.draw_circle(c + Vector2(0.2, -0.27) * rad, 0.035 * rad, INK)
			_e(n, c + Vector2(-0.08, 0.0) * rad, Vector2(0.13, 0.08) * rad, Color("f2b60d"), -0.3)
		"balloon":
			var c := o + Vector2(0.2 + sw * 0.08, -1.0) * rad
			var s := PackedVector2Array()
			for i in 9:
				var u := i / 8.0
				s.append(
					(
						o
						+ (
							Vector2(0.2 * u + sin(u * 5 + t * 3) * 0.04 + sw * 0.08 * u, -0.66 * u)
							* rad
						)
					)
				)
			n.draw_polyline(s, INK, maxf(1.5, 0.03 * rad), true)
			_e(n, c, Vector2(0.31, 0.36) * rad + Vector2.ONE * w, INK)
			_e(n, c, Vector2(0.31, 0.36) * rad, Color("ff4f5e"))
			_e(
				n,
				c + Vector2(-0.1, -0.14) * rad,
				Vector2(0.07, 0.1) * rad,
				Color(1, 1, 1, 0.7),
				0.4
			)
		"lid":
			_e(n, o + Vector2(0, 0.02) * rad, Vector2(0.62, 0.2) * rad + Vector2.ONE * w, INK)
			_e(n, o + Vector2(0, 0.02) * rad, Vector2(0.62, 0.2) * rad, Color("b57f3c"))
			_e(
				n,
				o + Vector2(0, -0.06) * rad,
				Vector2(0.56, 0.17) * rad + Vector2.ONE * w * 0.7,
				INK
			)
			_e(n, o + Vector2(0, -0.06) * rad, Vector2(0.56, 0.17) * rad, Color("e6bd78"))
			for i in 4:
				var x := -0.36 + 0.24 * i
				n.draw_line(
					o + Vector2(x, -0.17 + absf(x) * 0.12) * rad,
					o + Vector2(x, 0.06 - absf(x) * 0.1) * rad,
					Color("b98a48"),
					w * 0.7
				)
			n.draw_circle(o + Vector2(0, -0.26) * rad, 0.09 * rad + w, INK, true, -1, true)
			n.draw_circle(o + Vector2(0, -0.26) * rad, 0.09 * rad, Color("b57f3c"), true, -1, true)
		"ingot":
			_poly(
				n,
				[
					Vector2(-0.46, -0.3),
					Vector2(-0.2, -0.12),
					Vector2(0.2, -0.12),
					Vector2(0.46, -0.3),
					Vector2(0.3, 0.08),
					Vector2(-0.3, 0.08),
				],
				o,
				rad,
				Color("ffc62e")
			)
			_e(
				n,
				o + Vector2(0, -0.17) * rad,
				Vector2(0.23, 0.17) * rad + Vector2.ONE * w * 0.7,
				INK
			)
			_e(n, o + Vector2(0, -0.17) * rad, Vector2(0.23, 0.17) * rad, Color("ffdf6e"))
			_e(n, o + Vector2(-0.07, -0.23) * rad, Vector2(0.06, 0.04) * rad, Color.WHITE)
		"lantern":
			var c := o + Vector2(sw * 0.04, -0.34) * rad
			n.draw_line(
				c + Vector2(0, 0.28) * rad,
				c + Vector2(-sw * 0.05, 0.46) * rad,
				Color("ffc62e"),
				w * 1.6
			)
			_e(n, c, Vector2(0.36, 0.29) * rad + Vector2.ONE * w, INK)
			_e(n, c, Vector2(0.36, 0.29) * rad, Color("e8291c"))
			_e(n, c, Vector2(0.17, 0.29) * rad, Color("ff6a3a"))
			for k in [-1, 1]:
				n.draw_rect(
					Rect2(
						c + Vector2(-0.17, k * 0.29 - 0.05) * rad - Vector2.ONE * w * 0.5,
						Vector2(0.34, 0.1) * rad + Vector2.ONE * w
					),
					INK
				)
				n.draw_rect(
					Rect2(c + Vector2(-0.17, k * 0.29 - 0.05) * rad, Vector2(0.34, 0.1) * rad),
					Color("ffc62e")
				)
		"cracker":
			for i in 6:
				var c := (
					Vector2(0.6 + (0.09 if i % 2 else -0.09) + sw * 0.02 * i, -0.72 + i * 0.17)
					* rad
				)
				n.draw_set_transform(c, 0.5 if i % 2 else -0.5)
				n.draw_rect(
					Rect2(
						Vector2(-0.07, -0.13) * rad - Vector2.ONE * w * 0.6,
						Vector2(0.14, 0.26) * rad + Vector2.ONE * w * 1.2
					),
					INK
				)
				n.draw_rect(
					Rect2(Vector2(-0.07, -0.13) * rad, Vector2(0.14, 0.26) * rad), Color("e8291c")
				)
				n.draw_rect(
					Rect2(Vector2(-0.07, -0.13) * rad, Vector2(0.14, 0.05) * rad), Color("ffc62e")
				)
				n.draw_set_transform(Vector2.ZERO)
			var tip := Vector2(0.62 + sw * 0.1, 0.34) * rad
			for i in 5:
				n.draw_line(
					tip,
					tip + Vector2.from_angle(t * 9 + i * TAU / 5) * rad * randf_range(0.08, 0.17),
					Color("ffe25c"),
					w * 0.8
				)
		"scallion":
			for i in 3:
				var tip := o + Vector2((i - 1) * 0.26 + sw * 0.06, -0.78 + absf(i - 1) * 0.14) * rad
				var b := o + Vector2((i - 1) * 0.05, 0) * rad
				n.draw_line(b, tip, INK, 0.13 * rad)
				n.draw_line(b, tip, Color("4fa33a").lightened(0.12 * i), 0.075 * rad)
			n.draw_line(o + Vector2(0, 0.08) * rad, o + Vector2(0, -0.26) * rad, INK, 0.2 * rad)
			n.draw_line(
				o + Vector2(0, 0.06) * rad, o + Vector2(0, -0.25) * rad, Color("f6ffe8"), 0.13 * rad
			)
		"tanghulu":
			n.draw_line(o + Vector2(0.02, 0.1) * rad, o + Vector2(0.26, -1.14) * rad, INK, w * 2.6)
			n.draw_line(
				o + Vector2(0.02, 0.1) * rad,
				o + Vector2(0.255, -1.11) * rad,
				Color("e6bd78"),
				w * 1.3
			)
			for k in 3:
				var c := o + Vector2(0.075 + k * 0.06, -0.24 - k * 0.31) * rad
				n.draw_circle(c, 0.19 * rad + w, INK, true, -1, true)
				n.draw_circle(c, 0.19 * rad, Color("e2202c"), true, -1, true)
				n.draw_circle(
					c + Vector2(-0.06, -0.07) * rad,
					0.05 * rad,
					Color(1, 1, 1, 0.85),
					true,
					-1,
					true
				)
		"mill":  # 纸风车
			var c := o + Vector2(0, -0.62) * rad
			n.draw_line(o + Vector2(0, 0.08) * rad, c, INK, w * 2.6)
			n.draw_line(o + Vector2(0, 0.06) * rad, c, Color("e6bd78"), w * 1.3)
			for k in 4:
				var u := Vector2.from_angle(k * PI / 2 + 0.3)
				var v := u.orthogonal()
				_poly(
					n,
					[Vector2.ZERO, u * 0.46, u * 0.4 - v * 0.24, -v * 0.06],
					c,
					rad,
					[Color("ff4f5e"), Color("ffc62e"), Color("49b6e8"), Color("7cc14a")][k]
				)
			n.draw_circle(c, 0.07 * rad + w * 0.6, INK, true, -1, true)
			n.draw_circle(c, 0.07 * rad, Color("fff3dc"), true, -1, true)
		"horns":  # 龙角
			for s in [-1, 1]:
				_poly(
					n,
					[
						Vector2(s * 0.2, 0.1),
						Vector2(s * 0.3, -0.24),
						Vector2(s * 0.2, -0.5),
						Vector2(s * 0.38, -0.36),
						Vector2(s * 0.52, -0.78),
						Vector2(s * 0.56, -0.36),
						Vector2(s * 0.74, -0.44),
						Vector2(s * 0.54, -0.12),
						Vector2(s * 0.44, 0.16),
					],
					o,
					rad,
					Color("ffc62e")
				)
				n.draw_line(
					o + Vector2(s * 0.37, -0.02) * rad,
					o + Vector2(s * 0.48, -0.5) * rad,
					Color("fff0a8"),
					w * 0.9,
					true
				)
		"halo":  # 头顶一圈星星
			_e(n, o + Vector2(0, -0.26) * rad, Vector2(0.72, 0.2) * rad + Vector2.ONE * w, INK)
			_e(n, o + Vector2(0, -0.26) * rad, Vector2(0.72, 0.2) * rad, Color("ffc62e"))
			_e(
				n,
				o + Vector2(0, -0.26) * rad,
				Vector2(0.6, 0.12) * rad + Vector2.ONE * w * 0.4,
				INK
			)
			_e(n, o + Vector2(0, -0.26) * rad, Vector2(0.6, 0.12) * rad, Color("6a3a8a"))
			for q in [
				[-0.66, -0.3, 0.15],
				[-0.36, -0.46, 0.12],
				[0.36, -0.46, 0.12],
				[0.66, -0.3, 0.15],
				[0, -0.14, 0.21],
			]:
				var st := []
				for i in 10:
					st.append(
						(
							Vector2.from_angle(-PI / 2 + PI * i / 5)
							* (q[2] if i % 2 == 0 else q[2] * 0.5)
						)
					)
				_poly(n, st, o + Vector2(q[0], q[1]) * rad, rad, Color("ffe36a"))
		"wok":
			for s in [-1, 1]:
				n.draw_arc(
					o + Vector2(s * 0.74, 0.0) * rad, 0.12 * rad, 0, TAU, 20, INK, w * 2.2, true
				)
			var p: Array = [Vector2(-0.78, 0.06)]
			for i in 13:
				var a := PI + PI * i / 12.0
				p.append(Vector2(cos(a) * 0.7, sin(a) * 0.46))
			p.append(Vector2(0.78, 0.06))
			_poly(n, p, o, rad, Color("5a5560"))
			n.draw_arc(o, 0.44 * rad, PI * 1.15, PI * 1.42, 12, Color(1, 1, 1, 0.35), w * 1.6, true)
			n.draw_line(o + Vector2(-0.78, 0.06) * rad, o + Vector2(0.78, 0.06) * rad, INK, w * 2.2)
		"tiger":
			for k in [-1, 1]:
				n.draw_circle(
					o + Vector2(k * 0.46, 0.02) * rad, 0.17 * rad + w, INK, true, -1, true
				)
				n.draw_circle(
					o + Vector2(k * 0.46, 0.02) * rad, 0.17 * rad, Color("ffa01f"), true, -1, true
				)
				n.draw_circle(
					o + Vector2(k * 0.46, 0.02) * rad, 0.08 * rad, Color("fff3dc"), true, -1, true
				)
			var p := []
			for i in 15:
				var a := lerpf(-PI * 0.9, -PI * 0.1, i / 14.0)
				p.append(Vector2(cos(a) * 0.84, sin(a) * 0.98))
			p.append(Vector2(0.4, -0.54))
			p.append(Vector2(0, -0.62))
			p.append(Vector2(-0.4, -0.54))
			_poly(n, p, Vector2.ZERO, rad, Color("ffa01f"))
			for k in 3:
				n.draw_line(
					Vector2(-0.13 + abs(k - 1) * 0.03, -0.89 + k * 0.075) * rad,
					Vector2(0.13 - abs(k - 1) * 0.03, -0.89 + k * 0.075) * rad,
					INK,
					w * 0.9
				)
			n.draw_line(Vector2(0, -0.9) * rad, Vector2(0, -0.73) * rad, INK, w * 0.9)
		"crown":
			_poly(
				n,
				[
					Vector2(-0.4, 0.06),
					Vector2(-0.46, -0.36),
					Vector2(-0.2, -0.14),
					Vector2(0, -0.48),
					Vector2(0.2, -0.14),
					Vector2(0.46, -0.36),
					Vector2(0.4, 0.06),
				],
				o,
				rad,
				Color("ffc62e")
			)
			for p in [Vector2(-0.46, -0.38), Vector2(0, -0.5), Vector2(0.46, -0.38)]:
				n.draw_circle(o + p * rad, 0.075 * rad + w * 0.6, INK, true, -1, true)
				n.draw_circle(o + p * rad, 0.075 * rad, Color("ff4f5e"), true, -1, true)
			n.draw_circle(o + Vector2(0, -0.07) * rad, 0.07 * rad, Color("49b6e8"), true, -1, true)


# 有的点心头上（寿桃在底下）自己就长着东西
static func head(n: CanvasItem, id: String, rad: float) -> void:
	match id:
		"qingtuan", "shoutao":
			var g := Color("3f8a3a") if id == "shoutao" else Color("2f6b2e")
			var y := 0.93 if id == "shoutao" else -0.93
			for k in [-1, 1]:
				var b := Vector2(0, y * rad)
				var pts := PackedVector2Array()
				for i in 13:
					var t := i / 12.0
					pts.append(
						(
							b
							+ (
								Vector2(t * 0.62, sin(t * PI) * 0.17 - t * 0.1 * signf(-y))
								* rad
								* Vector2(k, 1)
							)
						)
					)
				for i in 13:
					var t := 1 - i / 12.0
					pts.append(
						(
							b
							+ (
								(Vector2(t * 0.62, -sin(t * PI) * 0.13 - t * 0.1 * signf(-y)))
								* rad
								* Vector2(k, 1)
							)
						)
					)
				n.draw_colored_polygon(pts, g)
				n.draw_line(
					b,
					b + Vector2(k * 0.58, -0.09 * signf(-y)) * rad,
					g.darkened(0.3),
					maxf(1.5, 0.025 * rad),
					true
				)
		"liulian":
			for i in 7:
				var a := -PI * 0.5 + (i - 3) * 0.36
				var b := Vector2.from_angle(a) * rad * 0.93
				var v := Vector2.from_angle(a)
				var s := v.orthogonal() * 0.11 * rad
				n.draw_colored_polygon(
					PackedVector2Array([b - s, b + v * 0.2 * rad, b + s]), Color("8a9a35")
				)
				n.draw_colored_polygon(
					PackedVector2Array([b - s, b + v * 0.2 * rad, b]), Color("a9b94c")
				)
		"takoyaki":
			var pts := PackedVector2Array()
			for i in 16:
				var t := i / 15.0
				pts.append(Vector2(0.02 + sin(t * 4.2) * 0.15 * t, -0.88 - t * 0.36) * rad)
			for i in 15:
				var w := lerpf(0.1, 0.035, i / 15.0) * rad
				n.draw_circle(pts[i], w, Color("7c2347"), true, -1, true)
			for i in 15:
				var w := lerpf(0.1, 0.035, i / 15.0) * rad
				n.draw_circle(pts[i], w * 0.74, Color("c44a72"), true, -1, true)
		"tangyuan":
			n.draw_arc(
				Vector2(-0.36, -0.52) * rad,
				0.13 * rad,
				PI * 0.95,
				PI * 1.5,
				10,
				Color(1, 1, 1, 0.85),
				0.06 * rad,
				true
			)


# 配料图标，画在半径 r 的小碟里
static func add(n: CanvasItem, id: String, c: Vector2, r: float, dish := true) -> void:
	if dish:
		_e(n, c + Vector2(0, r * 0.1), Vector2(r, r) * 1.04, INK)
		n.draw_circle(c, r, Color("fffaf0"), true, -1, true)
		n.draw_arc(c, r * 0.84, 0, TAU, 40, Color("3a6fb5"), r * 0.05, true)
	var b := func(p: Vector2, q: float, col: Color) -> void:
		n.draw_circle(c + p * r, q * r + r * 0.045, INK, true, -1, true)
		n.draw_circle(c + p * r, q * r, col, true, -1, true)
		n.draw_circle(
			c + (p - Vector2(0.3, 0.34) * q) * r, q * r * 0.2, Color(1, 1, 1, 0.75), true, -1, true
		)
	match id:
		"yeast":
			for p in [
				[-0.26, 0.2, 0.22],
				[0.24, 0.24, 0.27],
				[0, -0.2, 0.32],
				[0.36, -0.18, 0.13],
				[-0.4, -0.14, 0.12],
			]:
				b.call(Vector2(p[0], p[1]), p[2], Color("f3ddb0"))
		"chili":
			_poly(
				n,
				[
					Vector2(-0.42, -0.3),
					Vector2(-0.2, -0.44),
					Vector2(0.12, -0.2),
					Vector2(0.36, 0.16),
					Vector2(0.52, 0.5),
					Vector2(0.12, 0.36),
					Vector2(-0.24, 0.06),
				],
				c,
				r,
				Color("e8291c")
			)
			n.draw_line(
				c + Vector2(-0.34, -0.4) * r,
				c + Vector2(-0.52, -0.58) * r,
				Color("3f8a3a"),
				r * 0.13
			)
			n.draw_line(
				c + Vector2(-0.2, -0.22) * r,
				c + Vector2(0.2, 0.18) * r,
				Color(1, 1, 1, 0.55),
				r * 0.06
			)
		"fire":
			_poly(
				n,
				[
					Vector2(0, -0.62),
					Vector2(0.22, -0.26),
					Vector2(0.36, -0.36),
					Vector2(0.48, 0.1),
					Vector2(0.3, 0.5),
					Vector2(-0.3, 0.5),
					Vector2(-0.48, 0.1),
					Vector2(-0.3, -0.2),
					Vector2(-0.14, -0.1),
				],
				c,
				r,
				Color("ff5a1f")
			)
			_poly(
				n,
				[
					Vector2(0.02, -0.12),
					Vector2(0.24, 0.2),
					Vector2(0.14, 0.46),
					Vector2(-0.16, 0.46),
					Vector2(-0.22, 0.18),
				],
				c,
				r,
				Color("ffd23c"),
				0.03
			)
		"vinegar":
			_poly(
				n,
				[
					Vector2(-0.12, -0.62),
					Vector2(0.12, -0.62),
					Vector2(0.12, -0.3),
					Vector2(0.32, -0.08),
					Vector2(0.32, 0.54),
					Vector2(-0.32, 0.54),
					Vector2(-0.32, -0.08),
					Vector2(-0.12, -0.3),
				],
				c,
				r,
				Color("4a1f1a")
			)
			n.draw_rect(
				Rect2(c + Vector2(-0.24, 0.06) * r, Vector2(0.48, 0.3) * r), Color("ffd9a0")
			)
			n.draw_rect(
				Rect2(c + Vector2(-0.15, -0.68) * r, Vector2(0.3, 0.14) * r), Color("d8371f")
			)
		"leaven":
			b.call(Vector2(0, 0.1), 0.48, Color("d9b98a"))
			for p in [[-0.16, 0], [0.14, -0.08], [0.02, 0.22], [0.26, 0.2], [-0.24, 0.28]]:
				n.draw_circle(c + Vector2(p[0], p[1]) * r, r * 0.06, Color("a8814e"))
		"sugar":
			for p in [[-0.22, 0.16, 0.2], [0.24, 0.2, -0.3], [0.02, -0.24, 0.5]]:
				n.draw_set_transform(c + Vector2(p[0], p[1]) * r, p[2])
				n.draw_rect(Rect2(Vector2.ONE * -0.24 * r, Vector2.ONE * 0.48 * r), INK)
				n.draw_rect(Rect2(Vector2.ONE * -0.2 * r, Vector2.ONE * 0.4 * r), Color("dff4ff"))
				n.draw_rect(Rect2(Vector2.ONE * -0.2 * r, Vector2(0.4, 0.12) * r), Color.WHITE)
				n.draw_set_transform(Vector2.ZERO)
		"mint":
			for k in [-1, 1]:
				_poly(
					n,
					[
						Vector2(0, 0.4),
						Vector2(k * 0.34, 0.26),
						Vector2(k * 0.56, -0.2),
						Vector2(k * 0.3, -0.3),
						Vector2(k * 0.06, -0.02),
					],
					c,
					r,
					Color("49b36b")
				)
				n.draw_line(
					c + Vector2(k * 0.02, 0.34) * r,
					c + Vector2(k * 0.42, -0.14) * r,
					Color("2b7a45"),
					r * 0.04
				)
		"haw":
			n.draw_line(
				c + Vector2(-0.5, 0.56) * r, c + Vector2(0.5, -0.56) * r, Color("d9b070"), r * 0.08
			)
			for k in 3:
				b.call(Vector2(-0.28 + k * 0.28, 0.3 - k * 0.3), 0.22, Color("d8202a"))
		"lard":
			_poly(
				n,
				[
					Vector2(-0.46, -0.14),
					Vector2(-0.2, -0.36),
					Vector2(0.5, -0.36),
					Vector2(0.5, 0.16),
					Vector2(0.24, 0.4),
					Vector2(-0.46, 0.4),
				],
				c,
				r,
				Color("fff7e6")
			)
			n.draw_polyline(
				PackedVector2Array(
					[
						c + Vector2(-0.46, -0.14) * r,
						c + Vector2(0.24, -0.14) * r,
						c + Vector2(0.24, 0.4) * r
					]
				),
				INK,
				r * 0.05,
				true
			)
			n.draw_line(c + Vector2(0.24, -0.14) * r, c + Vector2(0.5, -0.36) * r, INK, r * 0.05)
		"tapioca":
			for p in [
				[-0.3, 0.22],
				[0.04, 0.32],
				[0.34, 0.14],
				[-0.16, -0.08],
				[0.2, -0.2],
				[-0.36, -0.28],
			]:
				b.call(Vector2(p[0], p[1]), 0.16, Color("5a3324"))
		"scallion":
			for k in 5:
				var p := c + Vector2.from_angle(k * 1.4) * r * (0.34 if k else 0.0)
				n.draw_circle(p, r * 0.19, INK, true, -1, true)
				n.draw_circle(p, r * 0.15, Color("5fb84a"), true, -1, true)
				n.draw_circle(p, r * 0.07, Color("e9ffd6"), true, -1, true)
		"sesame":
			for k in 9:
				_e(
					n,
					c + Vector2.from_angle(k * 2.4) * r * 0.2 * sqrt(k),
					Vector2(0.13, 0.08) * r,
					INK,
					k * 1.1
				)
				_e(
					n,
					c + Vector2.from_angle(k * 2.4) * r * 0.2 * sqrt(k),
					Vector2(0.1, 0.055) * r,
					Color("ffe9bd"),
					k * 1.1
				)
		"malt":
			_poly(
				n,
				[
					Vector2(0, -0.6),
					Vector2(0.3, -0.06),
					Vector2(0.36, 0.24),
					Vector2(0.18, 0.5),
					Vector2(-0.18, 0.5),
					Vector2(-0.36, 0.24),
					Vector2(-0.3, -0.06),
				],
				c,
				r,
				Color("e08a1c")
			)
			_e(n, c + Vector2(-0.12, 0.16) * r, Vector2(0.07, 0.14) * r, Color(1, 1, 1, 0.7), 0.2)
		"osmanthus":
			for j in 3:
				var q: Vector2 = [Vector2(-0.22, 0.18), Vector2(0.24, 0.14), Vector2(0, -0.26)][j]
				for k in 4:
					b.call(q + Vector2.from_angle(k * PI / 2 + j) * 0.13, 0.11, Color("ffb01f"))
					n.draw_circle(c + q * r, r * 0.05, Color("d86a10"))
		"pepper":
			for p in [[-0.26, 0.2], [0.24, 0.24], [0, -0.22]]:
				b.call(Vector2(p[0], p[1]), 0.23, Color("9c3527"))
				n.draw_arc(
					c + Vector2(p[0], p[1]) * r,
					r * 0.12,
					0.3,
					2.6,
					8,
					Color("f3d9a4"),
					r * 0.07,
					true
				)
		"shell":
			b.call(Vector2(0, 0.04), 0.5, Color("ff9fcb"))
			n.draw_arc(
				c + Vector2(0, 0.04) * r,
				r * 0.38,
				-2.7,
				-1.6,
				10,
				Color(1, 1, 1, 0.8),
				r * 0.07,
				true
			)
			n.draw_polyline(
				PackedVector2Array(
					[
						c + Vector2(0.1, 0.5) * r,
						c + Vector2(0.2, 0.3) * r,
						c + Vector2(0.06, 0.16) * r,
						c + Vector2(0.24, 0.02) * r
					]
				),
				INK,
				r * 0.05,
				true
			)

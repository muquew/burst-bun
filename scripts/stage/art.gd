class_name Art
# 手画的小东西：行头和配料。全用圆、线、多边形拼，不用贴图。
const INK := Color("2b1412")

static func _e(n: CanvasItem, p: Vector2, r: Vector2, c: Color, rot := 0.0) -> void:
	n.draw_set_transform(p, rot, Vector2(1, r.y / r.x)); n.draw_circle(Vector2.ZERO, r.x, c, true, -1, true); n.draw_set_transform(Vector2.ZERO)

static func _poly(n: CanvasItem, pts: Array, at: Vector2, k: float, c: Color, w := .05) -> void:
	var q := PackedVector2Array(); for p in pts: q.append(at + p * k)
	n.draw_colored_polygon(q, c); q.append(q[0]); n.draw_polyline(q, INK, maxf(1.5, w * k), true)

# 戴在头上：o 是头顶那一点，R 是身体半径，t 用来轻轻晃
static func hat(n: CanvasItem, id: String, R: float, t: float, face := Vector2.ZERO) -> void:
	var o := Vector2(0, -.9) * R; var w := maxf(1.5, .05 * R); var sw := sin(t * 2.4)
	match id:
		"chef":
			for p in [Vector2(-.24, -.42), Vector2(.24, -.42), Vector2(0, -.54)]: n.draw_circle(o + p * R, .24 * R + w, INK, true, -1, true)
			for p in [Vector2(-.24, -.42), Vector2(.24, -.42), Vector2(0, -.54)]: n.draw_circle(o + p * R, .24 * R, Color("fffaf0"), true, -1, true)
			_poly(n, [Vector2(-.3, -.34), Vector2(.3, -.34), Vector2(.32, .06), Vector2(-.32, .06)], o, R, Color("fffaf0")); n.draw_rect(Rect2(o + Vector2(-.28, -.4) * R, Vector2(.56, .14) * R), Color("fffaf0"))
			n.draw_line(o + Vector2(-.3, -.04) * R, o + Vector2(.3, -.04) * R, Color("d8371f"), w * 1.6)
		"flower":
			var c := o + Vector2(.42, .12) * R
			for i in 5: var a := TAU * i / 5 + sw * .1; n.draw_circle(c + Vector2.from_angle(a) * .14 * R, .125 * R + w * .8, INK, true, -1, true)
			for i in 5: var a := TAU * i / 5 + sw * .1; n.draw_circle(c + Vector2.from_angle(a) * .14 * R, .125 * R, Color("ff5470"), true, -1, true)
			n.draw_circle(c, .09 * R, Color("ffd84d"), true, -1, true)
		"shades":
			var c := face + Vector2(0, -.06) * R
			for k in [-1, 1]: _poly(n, [Vector2(k * .04, -.1), Vector2(k * .42, -.13), Vector2(k * .39, .1), Vector2(k * .16, .14)], c, R, Color("1a1622")); n.draw_line(c + Vector2(k * .13, -.06) * R, c + Vector2(k * .22, .06) * R, Color(1, 1, 1, .5), w)
			n.draw_line(c + Vector2(-.06, -.09) * R, c + Vector2(.06, -.09) * R, INK, w * 1.6)
		"band":
			var p := PackedVector2Array(); for i in 13: var a := lerpf(-PI * .86, -PI * .14, i / 12.0); p.append(Vector2(cos(a) * .97, sin(a) * .8 + .02) * R)
			n.draw_polyline(p, INK, .2 * R, true); n.draw_polyline(p, Color("e23b2e"), .13 * R, true); n.draw_circle(Vector2(0, -.78) * R, .1 * R, Color("fff3dc"), true, -1, true); n.draw_circle(Vector2(0, -.78) * R, .055 * R, Color("e23b2e"), true, -1, true)
			for k in 2: var b := Vector2(.86, -.42) * R; n.draw_line(b, b + Vector2(.3, -.02 + k * .2 + sw * .05) * R, INK, .13 * R); n.draw_line(b, b + Vector2(.28, -.02 + k * .2 + sw * .05) * R, Color("e23b2e"), .07 * R)
		"scarf":
			var p := PackedVector2Array(); for i in 13: var a := lerpf(PI * .1, PI * .9, i / 12.0); p.append(Vector2(cos(a) * .95, sin(a) * .62 + .16) * R)
			n.draw_polyline(p, INK, .28 * R, true); n.draw_polyline(p, Color("3f8fd0"), .2 * R, true)
			for i in range(1, 12, 2): n.draw_circle(p[i], .045 * R, Color("fff3dc"))
			_poly(n, [Vector2(.4, .62), Vector2(.62, .56), Vector2(.7 + sw * .03, 1.0), Vector2(.46 + sw * .03, 1.04)], Vector2.ZERO, R, Color("3f8fd0"))
		"duck":
			var c := o + Vector2(0, -.16 + sw * .02) * R; _e(n, c, Vector2(.3, .22) * R + Vector2.ONE * w, INK); n.draw_circle(c + Vector2(.16, -.22) * R, .17 * R + w, INK, true, -1, true); _e(n, c, Vector2(.3, .22) * R, Color("ffd42e")); n.draw_circle(c + Vector2(.16, -.22) * R, .17 * R, Color("ffd42e"), true, -1, true)
			_poly(n, [Vector2(.31, -.27), Vector2(.48, -.21), Vector2(.31, -.15)], c, R, Color("ff7a1f")); n.draw_circle(c + Vector2(.2, -.27) * R, .035 * R, INK); _e(n, c + Vector2(-.08, .0) * R, Vector2(.13, .08) * R, Color("f2b60d"), -.3)
		"balloon":
			var c := o + Vector2(.2 + sw * .08, -1.0) * R; var s := PackedVector2Array(); for i in 9: var u := i / 8.0; s.append(o + Vector2(.2 * u + sin(u * 5 + t * 3) * .04 + sw * .08 * u, -.66 * u) * R)
			n.draw_polyline(s, INK, maxf(1.5, .03 * R), true); _e(n, c, Vector2(.31, .36) * R + Vector2.ONE * w, INK); _e(n, c, Vector2(.31, .36) * R, Color("ff4f5e")); _e(n, c + Vector2(-.1, -.14) * R, Vector2(.07, .1) * R, Color(1, 1, 1, .7), .4)
		"lid":
			_e(n, o + Vector2(0, .02) * R, Vector2(.62, .2) * R + Vector2.ONE * w, INK); _e(n, o + Vector2(0, .02) * R, Vector2(.62, .2) * R, Color("b57f3c")); _e(n, o + Vector2(0, -.06) * R, Vector2(.56, .17) * R + Vector2.ONE * w * .7, INK); _e(n, o + Vector2(0, -.06) * R, Vector2(.56, .17) * R, Color("e6bd78"))
			for i in 4: var x := -.36 + .24 * i; n.draw_line(o + Vector2(x, -.17 + absf(x) * .12) * R, o + Vector2(x, .06 - absf(x) * .1) * R, Color("b98a48"), w * .7)
			n.draw_circle(o + Vector2(0, -.26) * R, .09 * R + w, INK, true, -1, true); n.draw_circle(o + Vector2(0, -.26) * R, .09 * R, Color("b57f3c"), true, -1, true)
		"ingot":
			_poly(n, [Vector2(-.46, -.3), Vector2(-.2, -.12), Vector2(.2, -.12), Vector2(.46, -.3), Vector2(.3, .08), Vector2(-.3, .08)], o, R, Color("ffc62e")); _e(n, o + Vector2(0, -.17) * R, Vector2(.23, .17) * R + Vector2.ONE * w * .7, INK); _e(n, o + Vector2(0, -.17) * R, Vector2(.23, .17) * R, Color("ffdf6e")); _e(n, o + Vector2(-.07, -.23) * R, Vector2(.06, .04) * R, Color.WHITE)
		"lantern":
			var c := o + Vector2(sw * .04, -.34) * R
			n.draw_line(c + Vector2(0, .28) * R, c + Vector2(-sw * .05, .46) * R, Color("ffc62e"), w * 1.6); _e(n, c, Vector2(.36, .29) * R + Vector2.ONE * w, INK); _e(n, c, Vector2(.36, .29) * R, Color("e8291c")); _e(n, c, Vector2(.17, .29) * R, Color("ff6a3a"))
			for k in [-1, 1]: n.draw_rect(Rect2(c + Vector2(-.17, k * .29 - .05) * R - Vector2.ONE * w * .5, Vector2(.34, .1) * R + Vector2.ONE * w), INK); n.draw_rect(Rect2(c + Vector2(-.17, k * .29 - .05) * R, Vector2(.34, .1) * R), Color("ffc62e"))
		"cracker":
			for i in 6:
				var c := Vector2(.6 + (.09 if i % 2 else -.09) + sw * .02 * i, -.72 + i * .17) * R; n.draw_set_transform(c, .5 if i % 2 else -.5); n.draw_rect(Rect2(Vector2(-.07, -.13) * R - Vector2.ONE * w * .6, Vector2(.14, .26) * R + Vector2.ONE * w * 1.2), INK); n.draw_rect(Rect2(Vector2(-.07, -.13) * R, Vector2(.14, .26) * R), Color("e8291c")); n.draw_rect(Rect2(Vector2(-.07, -.13) * R, Vector2(.14, .05) * R), Color("ffc62e")); n.draw_set_transform(Vector2.ZERO)
			var tip := Vector2(.62 + sw * .1, .34) * R; for i in 5: n.draw_line(tip, tip + Vector2.from_angle(t * 9 + i * TAU / 5) * R * randf_range(.08, .17), Color("ffe25c"), w * .8)
		"scallion":
			for i in 3: var tip := o + Vector2((i - 1) * .26 + sw * .06, -.78 + absf(i - 1) * .14) * R; var b := o + Vector2((i - 1) * .05, 0) * R; n.draw_line(b, tip, INK, .13 * R); n.draw_line(b, tip, Color("4fa33a").lightened(.12 * i), .075 * R)
			n.draw_line(o + Vector2(0, .08) * R, o + Vector2(0, -.26) * R, INK, .2 * R); n.draw_line(o + Vector2(0, .06) * R, o + Vector2(0, -.25) * R, Color("f6ffe8"), .13 * R)
		"tanghulu":
			n.draw_line(o + Vector2(.02, .1) * R, o + Vector2(.26, -1.14) * R, INK, w * 2.6); n.draw_line(o + Vector2(.02, .1) * R, o + Vector2(.255, -1.11) * R, Color("e6bd78"), w * 1.3)
			for k in 3: var c := o + Vector2(.075 + k * .06, -.24 - k * .31) * R; n.draw_circle(c, .19 * R + w, INK, true, -1, true); n.draw_circle(c, .19 * R, Color("e2202c"), true, -1, true); n.draw_circle(c + Vector2(-.06, -.07) * R, .05 * R, Color(1, 1, 1, .85), true, -1, true)
		"mill": # 纸风车
			var c := o + Vector2(0, -.62) * R; n.draw_line(o + Vector2(0, .08) * R, c, INK, w * 2.6); n.draw_line(o + Vector2(0, .06) * R, c, Color("e6bd78"), w * 1.3)
			for k in 4: var u := Vector2.from_angle(k * PI / 2 + .3); var v := u.orthogonal(); _poly(n, [Vector2.ZERO, u * .46, u * .4 - v * .24, -v * .06], c, R, [Color("ff4f5e"), Color("ffc62e"), Color("49b6e8"), Color("7cc14a")][k])
			n.draw_circle(c, .07 * R + w * .6, INK, true, -1, true); n.draw_circle(c, .07 * R, Color("fff3dc"), true, -1, true)
		"horns": # 龙角
			for s in [-1, 1]: _poly(n, [Vector2(s * .2, .1), Vector2(s * .3, -.24), Vector2(s * .2, -.5), Vector2(s * .38, -.36), Vector2(s * .52, -.78), Vector2(s * .56, -.36), Vector2(s * .74, -.44), Vector2(s * .54, -.12), Vector2(s * .44, .16)], o, R, Color("ffc62e")); n.draw_line(o + Vector2(s * .37, -.02) * R, o + Vector2(s * .48, -.5) * R, Color("fff0a8"), w * .9, true)
		"halo": # 头顶一圈星星
			_e(n, o + Vector2(0, -.26) * R, Vector2(.72, .2) * R + Vector2.ONE * w, INK); _e(n, o + Vector2(0, -.26) * R, Vector2(.72, .2) * R, Color("ffc62e")); _e(n, o + Vector2(0, -.26) * R, Vector2(.6, .12) * R + Vector2.ONE * w * .4, INK); _e(n, o + Vector2(0, -.26) * R, Vector2(.6, .12) * R, Color("6a3a8a"))
			for q in [[-.66, -.3, .15], [-.36, -.46, .12], [.36, -.46, .12], [.66, -.3, .15], [0, -.14, .21]]:
				var st := []
				for i in 10: st.append(Vector2.from_angle(-PI / 2 + PI * i / 5) * (q[2] if i % 2 == 0 else q[2] * .5))
				_poly(n, st, o + Vector2(q[0], q[1]) * R, R, Color("ffe36a"))
		"wok":
			for s in [-1, 1]: n.draw_arc(o + Vector2(s * .74, .0) * R, .12 * R, 0, TAU, 20, INK, w * 2.2, true)
			var p: Array = [Vector2(-.78, .06)]; for i in 13: var a := PI + PI * i / 12.0; p.append(Vector2(cos(a) * .7, sin(a) * .46))
			p.append(Vector2(.78, .06)); _poly(n, p, o, R, Color("5a5560")); n.draw_arc(o, .44 * R, PI * 1.15, PI * 1.42, 12, Color(1, 1, 1, .35), w * 1.6, true); n.draw_line(o + Vector2(-.78, .06) * R, o + Vector2(.78, .06) * R, INK, w * 2.2)
		"tiger":
			for k in [-1, 1]: n.draw_circle(o + Vector2(k * .46, .02) * R, .17 * R + w, INK, true, -1, true); n.draw_circle(o + Vector2(k * .46, .02) * R, .17 * R, Color("ffa01f"), true, -1, true); n.draw_circle(o + Vector2(k * .46, .02) * R, .08 * R, Color("fff3dc"), true, -1, true)
			var p := []; for i in 15: var a := lerpf(-PI * .9, -PI * .1, i / 14.0); p.append(Vector2(cos(a) * .84, sin(a) * .98))
			p.append(Vector2(.4, -.54)); p.append(Vector2(0, -.62)); p.append(Vector2(-.4, -.54)); _poly(n, p, Vector2.ZERO, R, Color("ffa01f"))
			for k in 3: n.draw_line(Vector2(-.13 + abs(k - 1) * .03, -.89 + k * .075) * R, Vector2(.13 - abs(k - 1) * .03, -.89 + k * .075) * R, INK, w * .9)
			n.draw_line(Vector2(0, -.9) * R, Vector2(0, -.73) * R, INK, w * .9)
		"crown":
			_poly(n, [Vector2(-.4, .06), Vector2(-.46, -.36), Vector2(-.2, -.14), Vector2(0, -.48), Vector2(.2, -.14), Vector2(.46, -.36), Vector2(.4, .06)], o, R, Color("ffc62e"))
			for p in [Vector2(-.46, -.38), Vector2(0, -.5), Vector2(.46, -.38)]: n.draw_circle(o + p * R, .075 * R + w * .6, INK, true, -1, true); n.draw_circle(o + p * R, .075 * R, Color("ff4f5e"), true, -1, true)
			n.draw_circle(o + Vector2(0, -.07) * R, .07 * R, Color("49b6e8"), true, -1, true)

# 有的点心头上（寿桃在底下）自己就长着东西
static func head(n: CanvasItem, id: String, R: float) -> void:
	match id:
		"qingtuan", "shoutao":
			var g := Color("3f8a3a") if id == "shoutao" else Color("2f6b2e"); var y := .93 if id == "shoutao" else -.93
			for k in [-1, 1]:
				var b := Vector2(0, y * R); var pts := PackedVector2Array()
				for i in 13:
					var t := i / 12.0; pts.append(b + (Vector2(t * .62, sin(t * PI) * .17 - t * .1 * signf(-y))).rotated(0) * R * Vector2(k, 1))
				for i in 13:
					var t := 1 - i / 12.0; pts.append(b + (Vector2(t * .62, -sin(t * PI) * .13 - t * .1 * signf(-y))) * R * Vector2(k, 1))
				n.draw_colored_polygon(pts, g); n.draw_line(b, b + Vector2(k * .58, -.09 * signf(-y)) * R, g.darkened(.3), maxf(1.5, .025 * R), true)
		"liulian":
			for i in 7:
				var a := -PI * .5 + (i - 3) * .36; var b := Vector2.from_angle(a) * R * .93; var v := Vector2.from_angle(a); var s := v.orthogonal() * .11 * R; n.draw_colored_polygon(PackedVector2Array([b - s, b + v * .2 * R, b + s]), Color("8a9a35")); n.draw_colored_polygon(PackedVector2Array([b - s, b + v * .2 * R, b]), Color("a9b94c"))
		"takoyaki":
			var pts := PackedVector2Array(); for i in 16:
				var t := i / 15.0; pts.append(Vector2(.02 + sin(t * 4.2) * .15 * t, -.88 - t * .36) * R)
			for i in 15: var w := lerpf(.1, .035, i / 15.0) * R; n.draw_circle(pts[i], w, Color("7c2347"), true, -1, true)
			for i in 15: var w := lerpf(.1, .035, i / 15.0) * R; n.draw_circle(pts[i], w * .74, Color("c44a72"), true, -1, true)
		"tangyuan":
			n.draw_arc(Vector2(-.36, -.52) * R, .13 * R, PI * .95, PI * 1.5, 10, Color(1, 1, 1, .85), .06 * R, true)

# 配料图标，画在半径 r 的小碟里
static func add(n: CanvasItem, id: String, c: Vector2, r: float, dish := true) -> void:
	if dish: _e(n, c + Vector2(0, r * .1), Vector2(r, r) * 1.04, INK); n.draw_circle(c, r, Color("fffaf0"), true, -1, true); n.draw_arc(c, r * .84, 0, TAU, 40, Color("3a6fb5"), r * .05, true)
	var b := func(p: Vector2, q: float, col: Color) -> void: n.draw_circle(c + p * r, q * r + r * .045, INK, true, -1, true); n.draw_circle(c + p * r, q * r, col, true, -1, true); n.draw_circle(c + (p - Vector2(.3, .34) * q) * r, q * r * .2, Color(1, 1, 1, .75), true, -1, true)
	match id:
		"yeast": for p in [[-.26, .2, .22], [.24, .24, .27], [0, -.2, .32], [.36, -.18, .13], [-.4, -.14, .12]]: b.call(Vector2(p[0], p[1]), p[2], Color("f3ddb0"))
		"chili": _poly(n, [Vector2(-.42, -.3), Vector2(-.2, -.44), Vector2(.12, -.2), Vector2(.36, .16), Vector2(.52, .5), Vector2(.12, .36), Vector2(-.24, .06)], c, r, Color("e8291c")); n.draw_line(c + Vector2(-.34, -.4) * r, c + Vector2(-.52, -.58) * r, Color("3f8a3a"), r * .13); n.draw_line(c + Vector2(-.2, -.22) * r, c + Vector2(.2, .18) * r, Color(1, 1, 1, .55), r * .06)
		"fire": _poly(n, [Vector2(0, -.62), Vector2(.22, -.26), Vector2(.36, -.36), Vector2(.48, .1), Vector2(.3, .5), Vector2(-.3, .5), Vector2(-.48, .1), Vector2(-.3, -.2), Vector2(-.14, -.1)], c, r, Color("ff5a1f")); _poly(n, [Vector2(.02, -.12), Vector2(.24, .2), Vector2(.14, .46), Vector2(-.16, .46), Vector2(-.22, .18)], c, r, Color("ffd23c"), .03)
		"vinegar": _poly(n, [Vector2(-.12, -.62), Vector2(.12, -.62), Vector2(.12, -.3), Vector2(.32, -.08), Vector2(.32, .54), Vector2(-.32, .54), Vector2(-.32, -.08), Vector2(-.12, -.3)], c, r, Color("4a1f1a")); n.draw_rect(Rect2(c + Vector2(-.24, .06) * r, Vector2(.48, .3) * r), Color("ffd9a0")); n.draw_rect(Rect2(c + Vector2(-.15, -.68) * r, Vector2(.3, .14) * r), Color("d8371f"))
		"leaven": b.call(Vector2(0, .1), .48, Color("d9b98a")); for p in [[-.16, 0], [.14, -.08], [.02, .22], [.26, .2], [-.24, .28]]: n.draw_circle(c + Vector2(p[0], p[1]) * r, r * .06, Color("a8814e"))
		"sugar": for p in [[-.22, .16, .2], [.24, .2, -.3], [.02, -.24, .5]]: n.draw_set_transform(c + Vector2(p[0], p[1]) * r, p[2]); n.draw_rect(Rect2(Vector2.ONE * -.24 * r, Vector2.ONE * .48 * r), INK); n.draw_rect(Rect2(Vector2.ONE * -.2 * r, Vector2.ONE * .4 * r), Color("dff4ff")); n.draw_rect(Rect2(Vector2.ONE * -.2 * r, Vector2(.4, .12) * r), Color.WHITE); n.draw_set_transform(Vector2.ZERO)
		"mint": for k in [-1, 1]: _poly(n, [Vector2(0, .4), Vector2(k * .34, .26), Vector2(k * .56, -.2), Vector2(k * .3, -.3), Vector2(k * .06, -.02)], c, r, Color("49b36b")); n.draw_line(c + Vector2(k * .02, .34) * r, c + Vector2(k * .42, -.14) * r, Color("2b7a45"), r * .04)
		"haw": n.draw_line(c + Vector2(-.5, .56) * r, c + Vector2(.5, -.56) * r, Color("d9b070"), r * .08); for k in 3: b.call(Vector2(-.28 + k * .28, .3 - k * .3), .22, Color("d8202a"))
		"lard": _poly(n, [Vector2(-.46, -.14), Vector2(-.2, -.36), Vector2(.5, -.36), Vector2(.5, .16), Vector2(.24, .4), Vector2(-.46, .4)], c, r, Color("fff7e6")); n.draw_polyline(PackedVector2Array([c + Vector2(-.46, -.14) * r, c + Vector2(.24, -.14) * r, c + Vector2(.24, .4) * r]), INK, r * .05, true); n.draw_line(c + Vector2(.24, -.14) * r, c + Vector2(.5, -.36) * r, INK, r * .05)
		"tapioca": for p in [[-.3, .22], [.04, .32], [.34, .14], [-.16, -.08], [.2, -.2], [-.36, -.28]]: b.call(Vector2(p[0], p[1]), .16, Color("5a3324"))
		"scallion": for k in 5: var p := c + Vector2.from_angle(k * 1.4) * r * (.34 if k else 0.0); n.draw_circle(p, r * .19, INK, true, -1, true); n.draw_circle(p, r * .15, Color("5fb84a"), true, -1, true); n.draw_circle(p, r * .07, Color("e9ffd6"), true, -1, true)
		"sesame": for k in 9: _e(n, c + Vector2.from_angle(k * 2.4) * r * .2 * sqrt(k), Vector2(.13, .08) * r, INK, k * 1.1); _e(n, c + Vector2.from_angle(k * 2.4) * r * .2 * sqrt(k), Vector2(.1, .055) * r, Color("ffe9bd"), k * 1.1)
		"malt": _poly(n, [Vector2(0, -.6), Vector2(.3, -.06), Vector2(.36, .24), Vector2(.18, .5), Vector2(-.18, .5), Vector2(-.36, .24), Vector2(-.3, -.06)], c, r, Color("e08a1c")); _e(n, c + Vector2(-.12, .16) * r, Vector2(.07, .14) * r, Color(1, 1, 1, .7), .2)
		"osmanthus": for j in 3: var q: Vector2 = [Vector2(-.22, .18), Vector2(.24, .14), Vector2(0, -.26)][j]; for k in 4: b.call(q + Vector2.from_angle(k * PI / 2 + j) * .13, .11, Color("ffb01f")); n.draw_circle(c + q * r, r * .05, Color("d86a10"))
		"pepper": for p in [[-.26, .2], [.24, .24], [0, -.22]]: b.call(Vector2(p[0], p[1]), .23, Color("9c3527")); n.draw_arc(c + Vector2(p[0], p[1]) * r, r * .12, .3, 2.6, 8, Color("f3d9a4"), r * .07, true)
		"shell": b.call(Vector2(0, .04), .5, Color("ff9fcb")); n.draw_arc(c + Vector2(0, .04) * r, r * .38, -2.7, -1.6, 10, Color(1, 1, 1, .8), r * .07, true); n.draw_polyline(PackedVector2Array([c + Vector2(.1, .5) * r, c + Vector2(.2, .3) * r, c + Vector2(.06, .16) * r, c + Vector2(.24, .02) * r]), INK, r * .05, true)

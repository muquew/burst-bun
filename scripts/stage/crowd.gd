class_name Crowd
extends Node2D

# 围着看热闹的小点心，和桌上的碗碟。只是热闹，不碰规则。
# 小点心先画成一张小图（每种皮 × 每种表情一格），之后每帧只贴图，几十个也不费劲。

enum { LEFT, MID, RIGHT, SHUT, CHEER }

const SKIN := ["fff6ea", "ffb3c7", "f6dfb8", "a9cf7f", "e2a65c", "f5d879", "ffc2b8", "e8e3ff"]
const CELL := 104.0

var folk: Array = []
var props := Node2D.new()
var pen := Node2D.new()
var sheet := SubViewport.new()
var size := Vector2(1600, 900)
var hype := 0.0
var time := 0.0
var look := Vector2.ZERO
var kind := 0
var under := Node2D.new()  # 影子不动，画一次就够
var both := false  # 面对面坐时上下两头都是体重条
var rest := false  # 这一帧不用重画，见 Stage.spare


func _init() -> void:
	add_child(props)
	props.draw.connect(_props)
	add_child(under)
	under.show_behind_parent = true
	props.show_behind_parent = true
	under.draw.connect(
		func():
			for f in folk:
				Ink.put(
					under,
					Rect2(f.p + Vector2(4 - f.r * 1.2, f.r * 0.4), Vector2(f.r * 2.4, f.r)),
					Ink.SOFT,
					Color(0.12, 0.03, 0.02, 0.55)
				)
	)
	sheet.size = Vector2i(int(CELL) * 8, int(CELL) * 5 + 340)
	sheet.transparent_bg = true
	sheet.set("disable_3d", true)
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	sheet.add_child(pen)
	pen.draw.connect(
		func():
			for c in 8:
				for f in 5:
					_one_face(pen, Vector2(c + 0.5, f + 0.56) * CELL, c, f)
			var y := CELL * 5 + 126
			_bowl(
				Vector2(126, y),
				Color("fffaf0"),
				[
					Color("8a3a16"),
					Color("c9d86a"),
					Color("7a4a1c"),
					Color("b5202a"),
					Color("3a2018"),
					Color("ffb54a"),
					Color("d8480f"),
					Color("e8c25a"),
				][kind]
			)
			_bowl(Vector2(380, y), Color("fff1d6"), Color("4a1f1a"))
			_bowl(Vector2(634, y), Color("fff1d6"), Color("f3ddb0"))
			_sticks(Vector2(180, y + 160))
	)


func _one_face(n: Node2D, o: Vector2, i: int, f: int) -> void:
	var ink := Color("3a1712")
	var r := 40.0
	var c := Color(SKIN[i])
	n.draw_circle(o, r + 5, ink, true, -1, true)
	n.draw_circle(o, r, c.darkened(0.12), true, -1, true)
	n.draw_circle(o + Vector2(-3, -4), r * 0.88, c, true, -1, true)
	n.draw_circle(o + Vector2(-13, -17), 5, Color(1, 1, 1, 0.8), true, -1, true)
	if i % 3 == 0:
		n.draw_circle(o - Vector2(0, r * 0.93), r * 0.16, Color("e23b2e"), true, -1, true)
	elif i % 3 == 2:
		for k in 3:
			n.draw_line(
				o + Vector2((k - 1) * r * 0.28, -r * 0.9),
				o + Vector2((k - 1) * r * 0.12, -r * 0.56),
				c.darkened(0.32),
				4,
				true
			)
	var e := o + Vector2((f - 1) * r * 0.2 if f < 3 else 0.0, r * 0.04)
	for k in [-1, 1]:
		var q := e + Vector2(k * r * 0.3, -r * 0.06)
		if f >= SHUT:
			n.draw_arc(q + Vector2(0, r * 0.06), r * 0.13, PI * 1.1, PI * 1.9, 8, ink, 4, true)
		else:
			n.draw_circle(q, r * 0.11, ink, true, -1, true)
		n.draw_circle(e + Vector2(k * r * 0.52, r * 0.14), r * 0.1, Color(1, 0.45, 0.45, 0.35))
	if f == CHEER:
		n.draw_circle(e + Vector2(0, r * 0.3), r * 0.19, Color("a3242f"), true, -1, true)
	else:
		n.draw_arc(e + Vector2(0, r * 0.16), r * 0.12, 0.3, PI - 0.3, 8, ink, 3.5, true)


# 体重条后面不坐人
func seat(s: Vector2, k: int, sd: int, two := false) -> void:
	size = s
	kind = k
	both = two
	folk.clear()
	var g := RandomNumberGenerator.new()
	g.seed = sd
	var wide := s.x > s.y
	var n := 11 if wide else 6
	var m := 6 if wide else 11
	for i in n:
		if g.randf() < 0.86 and (wide or not both):
			folk.append(
				_one(
					g,
					Vector2(
						s.x * (i + 0.5) / n + g.randf_range(-22, 22),
						s.y + 104 + g.randf_range(0, 22)
					)
				)
			)
	for i in m:
		if g.randf() < 0.9:
			folk.append(
				_one(
					g,
					Vector2(
						-104 - g.randf_range(0, 60), s.y * (i + 0.5) / m + g.randf_range(-22, 22)
					)
				)
			)
		if g.randf() < 0.9:
			folk.append(
				_one(
					g,
					Vector2(
						s.x + 104 + g.randf_range(0, 60),
						s.y * (i + 0.5) / m + g.randf_range(-22, 22)
					)
				)
			)
	folk.sort_custom(func(a, b): return a.p.y < b.p.y)
	props.queue_redraw()
	under.queue_redraw()
	pen.queue_redraw()
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _one(g: RandomNumberGenerator, p: Vector2) -> Dictionary:
	return {
		p = p,
		r = g.randf_range(27, 37),
		c = g.randi() % 8,
		ph = g.randf() * TAU,
		b = g.randf_range(0, 5),
	}


func cheer(k: float) -> void:
	hype = minf(1.6, hype + k)


func tick(dt: float, at: Vector2) -> void:
	time += dt
	hype = maxf(0, hype - dt * (0.5 + hype * 0.5))
	look = at
	if not rest:
		queue_redraw()


func _draw() -> void:
	var tex := sheet.get_texture()
	for f in folk:
		var hop := absf(sin(time * (2.0 + 6.5 * minf(hype, 1)) + f.ph)) * (3 + 26 * minf(hype, 1.2))
		var sq := 1.0 + 0.05 * sin(time * 3 + f.ph)
		var u: float = f.r * CELL / 40.0
		var d: float = look.x - f.p.x
		var face := (
			CHEER
			if hype > 0.35
			else (
				SHUT
				if fposmod(time + f.b, 4.2) < 0.12
				else MID if absf(d) < 260 else RIGHT if d > 0 else LEFT
			)
		)
		draw_texture_rect_region(
			tex,
			Rect2(f.p.x - u * sq * 0.5, f.p.y - hop - u * (2 - sq) * 0.56, u * sq, u * (2 - sq)),
			Rect2(f.c * CELL, face * CELL, CELL, CELL)
		)


func _bowl(p: Vector2, rim: Color, inn: Color) -> void:
	var r := 100.0
	pen.draw_circle(p + Vector2(8, 16), r + 3, Color(0, 0, 0, 0.22))
	pen.draw_circle(p, r + 5, Color("3a1712"), true, -1, true)
	pen.draw_circle(p, r, rim, true, -1, true)
	pen.draw_arc(p, r * 0.87, 0, TAU, 48, Color("3a6fb5"), r * 0.05, true)
	pen.draw_circle(p, r * 0.74, inn.darkened(0.3), true, -1, true)
	pen.draw_circle(p + Vector2(0, r * 0.04), r * 0.7, inn, true, -1, true)
	pen.draw_arc(p, r * 0.55, 3.6, 4.5, 12, Color(1, 1, 1, 0.4), r * 0.07, true)


func _sticks(p: Vector2) -> void:
	pen.draw_line(p + Vector2(-160, 12), p + Vector2(160, 10), Color(0, 0, 0, 0.2), 16)
	pen.draw_line(p - Vector2(164, 0), p + Vector2(164, 0), Color("3a1712"), 18, true)
	pen.draw_line(p - Vector2(160, 0), p + Vector2(160, 0), Color("c4362a"), 10, true)
	pen.draw_line(p + Vector2(-160, -2), p + Vector2(-90, -2), Color("ffcf5a"), 6, true)


# 四周摆的碗筷，屏幕够宽才看得全
func _props() -> void:
	var s := size
	var tex := sheet.get_texture()
	var y := CELL * 5
	for q in [
		[Vector2(-215, -30), 96, 0],
		[Vector2(s.x + 225, s.y - 40), 112, 0],
		[Vector2(s.x + 230, 60), 62, 1],
		[Vector2(-235, s.y + 10), 70, 2],
		[Vector2(s.x - 60, s.y + 260), 96, 0],
	]:
		var u: float = q[1] * 2.52
		props.draw_texture_rect_region(
			tex, Rect2(q[0] - Vector2(u, u) * 0.5, Vector2(u, u)), Rect2(q[2] * 254, y, 252, 252)
		)
	for q in [
		[Vector2(-255, s.y * 0.36), 1.45],
		[Vector2(s.x + 262, s.y * 0.52), 1.68],
		[Vector2(s.x * 0.36, s.y + 268), -0.08],
	]:
		for k in 2:
			props.draw_set_transform(q[0] + Vector2(k * 26, k * 6), q[1] + k * 0.07)
			props.draw_texture_rect_region(
				tex, Rect2(-176, -24, 352, 52), Rect2(4, y + 262, 352, 52)
			)
	props.draw_set_transform(Vector2.ZERO)

class_name Fx
extends Node2D
# 粒子、飞溅、飘字。数组加 _draw，够用也够快。

var parts: Array = []
var cap := 420                # 流畅优先时少放点
var rings: Array = []
var texts: Array = []
var eyes: Array = []          # 爆掉以后滚出来的两只眼珠
var decals: Node2D
var splats: Array = []
var font: Font
var size := Vector2(1600, 900)

func p(pos: Vector2, vel: Vector2, r: float, c: Color, life: float, kind := 0, grav := 0.0, drag := 2.0) -> void:
	if parts.size() < cap: parts.append([pos, vel, r, c, life, life, kind, grav, drag, randf() * TAU, randf_range(-9, 9)])

func burst_dots(pos: Vector2, dir: Vector2, n: int, sp: float, c: Color, spread := .6, r := 7.0, life := .5) -> void:
	for i in n: p(pos, dir.rotated(randfn(0, spread)) * sp * randf_range(.3, 1.1), r * randf_range(.5, 1.3), c.lightened(randf() * .15), life * randf_range(.6, 1.3))

func ring(pos: Vector2, r0: float, r1: float, c: Color, life := .4, w := 10.0) -> void: rings.append([pos, r0, r1, c, life, life, w])

func say(pos: Vector2, s: String, c: Color, sz := 40, life := .9) -> void:
	if not s.begins_with("+"): # 几句话挤在一处时往上摞，别互相压着
		for i in range(texts.size() - 1, -1, -1):
			var q: Array = texts[i]
			if not q[1].begins_with("+") and absf(q[0].x - pos.x) < 190 and absf(q[0].y - pos.y) < 52: pos.y = q[0].y - 54 if q[0].y > 170 else q[0].y + 54
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * .5 + 20; texts.append([Vector2(clampf(pos.x, w, size.x - w), clampf(pos.y, sz + 50.0 * life, size.y - 20)), s, c, sz, life, life])

# 黏糊糊的一摊：圆头的瓣、尖的谷，像真溅上去的
static func goo(r: float) -> PackedVector2Array:
	var n := randi_range(8, 12); var out := PackedVector2Array(); var ph := randf() * TAU
	for k in n:
		var ln := (randf_range(.92, 1.08) if randf() < .6 else randf_range(1.15, 1.45)) if r > 13 or r <= 1 else randf_range(.95, 1.05)
		for i in 7:
			var u := i / 7.0; var bump := pow(sin(PI * u), .55); out.append(Vector2.from_angle(ph + TAU * (k + u) / n) * r * lerpf(.8, ln, bump))
	return out

func splat(pos: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array(); var o := goo(r)
	for v in o: pts.append(pos + v)
	splats.append([pts, c, pos, r])
	if splats.size() > 160: splats.pop_front()
	decals.queue_redraw()

func clear_all() -> void: parts.clear(); rings.clear(); texts.clear(); eyes.clear(); splats.clear(); decals.queue_redraw()

func draw_decals() -> void:
	for s in splats: decals.draw_colored_polygon(s[0], s[1].darkened(.32))
	for s in splats:
		var q := PackedVector2Array(); for v in s[0]: q.append(s[2] + (v - s[2]) * .88 - Vector2(1.5, 2.5))
		decals.draw_colored_polygon(q, s[1])
	for s in splats:
		if s[3] > 14: decals.draw_circle(s[2] - Vector2(.3, .38) * s[3], s[3] * .13, Color(1, 1, 1, .4))

func pop(b: Sim.Blob) -> void:
	var c: Color = b.ch.fillc; var R := b.r()
	for i in 34:
		var a := randf() * TAU; var d := R * (.2 + pow(randf(), 1.6) * 4.6); splat((b.pos + Vector2.from_angle(a) * d).clamp(Vector2.ONE * 8, size - Vector2.ONE * 8), randf_range(9, 46) * (1.25 - d / R * .15), c.lightened(randf_range(-.05, .1)))
	splat(b.pos, R * .95, c)
	for i in 110: p(b.pos + Vector2.from_angle(randf() * TAU) * R * randf() * .7, Vector2.from_angle(randf() * TAU) * randf_range(250, 1500), randf_range(5, 21), c.lightened(randf() * .2), randf_range(.5, 1.25), 0, 900.0, 1.6)
	for i in 26: p(b.pos + Vector2.from_angle(TAU * i / 26) * R * .8, Vector2.from_angle(TAU * i / 26 + randf() * .2) * randf_range(420, 1050), randf_range(15, 34), b.ch.skin, randf_range(.9, 1.7), 1, 500.0, 1.7)
	ring(b.pos, R * .5, R * 6, Color(1, 1, 1, .9), .5, 34); ring(b.pos, R * .3, R * 4, Color(c, .9), .7, 24)
	for k in [-1, 1]: eyes.append([b.pos + Vector2(k * R * .3, -10), Vector2(k * randf_range(160, 330), randf_range(-420, -230)), R * .17, 0.0, 0.0, randf() * TAU])

func tick(dt: float) -> void:
	var k := []
	for a in parts:
		a[4] -= dt
		if a[4] <= 0: continue
		a[1] = a[1] * exp(-a[8] * dt) + Vector2(0, a[7] * dt); a[0] += a[1] * dt; a[9] += a[10] * dt; k.append(a)
	parts = k; k = []
	for a in rings: a[4] -= dt; if a[4] > 0: k.append(a)
	rings = k; k = []
	for a in texts: a[4] -= dt; a[0].y -= 60 * dt; if a[4] > 0: k.append(a)
	texts = k
	for e in eyes: # 眼珠：弹两下再滚走
		e[4] += 1500 * dt; e[3] -= e[4] * dt; 
		if e[3] < 0: e[3] = 0; e[4] = -absf(e[4]) * .55 if absf(e[4]) > 120 else 0.0
		e[1] *= exp(-1.1 * dt); e[0] += e[1] * dt; e[5] += e[1].x * dt * .03
		if e[0].x < 30 or e[0].x > size.x - 30: e[1].x *= -1
		if e[0].y < 30 or e[0].y > size.y - 30: e[1].y *= -1
		e[0] = e[0].clamp(Vector2(30, 30), size - Vector2(30, 30))
	queue_redraw()

func _draw() -> void:
	for a in rings: var t: float = 1.0 - a[4] / a[5]; var e := 1 - pow(1 - t, 3); draw_arc(a[0], lerpf(a[1], a[2], e), 0, TAU, 48, Color(a[3], a[3].a * (1 - t)), a[6] * (1 - t) + 1, true)
	for a in parts:
		var t: float = a[4] / a[5]; var r: float = a[2] * minf(1, t * 2.2)
		if a[6] == 0: draw_circle(a[0], r, a[3].darkened(.4)); draw_circle(a[0] - Vector2.ONE * r * .1, r * .8, a[3])
		elif a[6] == 1: # 皮的碎片
			var n := Vector2.from_angle(a[9]); var s := n.orthogonal(); var fl := cos(a[9] * 1.7); fl = signf(fl + .001) * maxf(absf(fl), .22); var sc: Color = a[3].darkened(.12 + .18 * absf(fl)); draw_primitive(PackedVector2Array([a[0] - n * r, a[0] - n * r * .2 + s * r * .55 * fl, a[0] + n * r + s * r * .15, a[0] + n * r * .2 - s * r * .5 * fl]), PackedColorArray([sc, sc, sc, sc]), PackedVector2Array())
		else: draw_circle(a[0], r * (2 - t), Color(a[3], a[3].a * t * .6))
	for e in eyes:
		draw_circle(e[0] + Vector2(3, 6), e[2] * .9, Color(0, 0, 0, .28)); var q: Vector2 = e[0] - Vector2(0, e[3]); draw_circle(q, e[2] + 2.5, Color("2b1412"), true, -1, true); draw_circle(q, e[2], Color.WHITE, true, -1, true); draw_circle(q + Vector2.from_angle(e[5]) * e[2] * .45, e[2] * .42, Color("2b1412"), true, -1, true)
	for a in texts:
		var t: float = a[4] / a[5]; var s: float = a[3] * (1.0 + .5 * maxf(0, t - .8) * 5); var w := font.get_string_size(a[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(s)).x; var q: Vector2 = a[0] - Vector2(w / 2, 0)
		var al := minf(1, t * 3); draw_string_outline(font, q, a[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(s), int(s * .28), Color(.2, .05, .04, al)); draw_string(font, q, a[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(s), Color(a[2], al))

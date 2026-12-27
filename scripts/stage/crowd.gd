class_name Crowd
extends Node2D

# 围着看热闹的小点心，和桌上的碗碟。只是热闹，不碰规则。
# 都是画好的图（tools/art/bits.py），每帧只贴图，几十个也不费劲。

enum { LEFT, MID, RIGHT, SHUT, CHEER }

# 每张台面边上摆什么：六样碗碟，头两样大
const DISH := [
	["bowl0", "noodle", "sauce", "nuts", "buns", "tea"],
	["buns", "bowl0", "nuts", "sauce", "noodle", "sauce"],
	["noodle", "buns", "tea", "sauce", "bowl0", "nuts"],
	["bowl0", "buns", "tea", "nuts", "bowl0", "sauce"],
	["buns", "noodle", "sauce", "tea", "noodle", "nuts"],
	["bowl0", "buns", "nuts", "tea", "buns", "tea"],
	["noodle", "bowl0", "sauce", "nuts", "buns", "sauce"],
	["buns", "noodle", "tea", "sauce", "bowl0", "nuts"],
	["noodle", "sauce", "bowl0", "nuts", "noodle", "tea"],
]

var folk: Array = []
var props := Node2D.new()
var size := Vector2(1600, 900)
var hype := 0.0
var time := 0.0
var look := Vector2.ZERO
var kind := 0
var under := Node2D.new()  # 影子不动，画一次就够
var both := false  # 面对面坐时上下两头都是体重条
var rest := false  # 这一帧不用重画，见 Stage.spare


func _init() -> void:
	for n in [under, props]:
		n.show_behind_parent = true
		add_child(n)
	props.draw.connect(_props)
	under.draw.connect(
		func():
			for f in folk:
				Ink.put(
					under,
					Rect2(f.p + Vector2(4 - f.r * 1.2, f.r * 0.4), Vector2(f.r * 2.4, f.r)),
					Ink.SOFT,
					Color(0.12, 0.03, 0.02, 0.55)
				)
			for q in _dishes():
				var r: float = q[1] * 1.22
				Ink.put(
					under,
					Rect2(q[0] + Vector2(10 - r, 20 - r), Vector2(r, r) * 2),
					Ink.SOFT,
					Color(0.12, 0.03, 0.02, 0.6)
				)
	)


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
	var full := _dishes()  # 碗碟占着的地方不坐人
	folk = folk.filter(func(f): return full.all(func(q): return f.p.distance_to(q[0]) > f.r + q[1]))
	folk.sort_custom(func(a, b): return a.p.y < b.p.y)
	props.queue_redraw()
	under.queue_redraw()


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
	for f in folk:
		var hop := absf(sin(time * (2.0 + 6.5 * minf(hype, 1)) + f.ph)) * (3 + 26 * minf(hype, 1.2))
		var sq := 1.0 + 0.05 * sin(time * 3 + f.ph)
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
		Bits.put(
			self,
			"folk%d%d" % [f.c, face],
			f.p - Vector2(0, hop),
			f.r / 40.0,
			Color.WHITE,
			Vector2(sq, 2 - sq)
		)


# 四周摆的碗碟：在哪、多大、是什么。屏幕够宽才看得全
func _dishes() -> Array:
	var s := size
	var d: Array = DISH[kind]
	if s.x > s.y:
		return [
			[Vector2(-226, -26), 104.0, d[0]],
			[Vector2(s.x + 236, s.y - 30), 116.0, d[1]],
			[Vector2(s.x + 236, 48), 62.0, d[2]],
			[Vector2(-240, s.y + 6), 74.0, d[3]],
			[Vector2(s.x - 60, s.y + 262), 100.0, d[4]],
			[Vector2(s.x + 262, 214), 54.0, d[5]],
		]
	return [
		[Vector2(-224, 40), 96.0, d[0]],
		[Vector2(s.x + 226, s.y - 120), 104.0, d[1]],
		[Vector2(s.x + 214, 180), 60.0, d[2]],
		[Vector2(-226, s.y - 190), 70.0, d[3]],
	]


func _props() -> void:
	var s := size
	for q in _dishes():
		Bits.put(props, q[2], q[0], q[1] / 100)
	for q in [
		[Vector2(-262, s.y * 0.40), 1.45],
		[Vector2(s.x + 268, s.y * 0.60), 1.68],
		[Vector2(s.x * 0.36, s.y + 268), -0.08],
	]:
		Bits.spin(props, "chop", q[0], q[1])
	if s.x > s.y:
		Bits.put(props, "pot", Vector2(-300, s.y * 0.72), 0.86)
